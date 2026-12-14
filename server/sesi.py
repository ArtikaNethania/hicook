# satu sesi = satu koneksi WebSocket dari app
# alur suara: (wake word) -> dengar -> parsial tiap potongan -> final -> NLU -> dialog manager -> jawaban
import asyncio, json, time, uuid
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import pandas as pd

import config
import catatan


# tiap model punya satu thread tetap. PyTorch (apalagi MPS) jadi lambat banget kalau
# tiap pemanggilan pindah-pindah thread kayak asyncio.to_thread biasa
_THREAD = {"nlu": ThreadPoolExecutor(1, "nlu"), "asr": ThreadPoolExecutor(1, "asr"),
           "ww": ThreadPoolExecutor(1, "ww")}


async def _jalan(nama, fungsi, *args):
    return await asyncio.get_running_loop().run_in_executor(_THREAD[nama], fungsi, *args)


class Sesi:
    def __init__(self, ws, model, dm, peserta=""):
        self.ws, self.m, self.dm = ws, model, dm
        self.id = time.strftime("%m%d_%H%M%S_") + uuid.uuid4().hex[:4]
        self.peserta = peserta
        self.mode = None             # "wakeword" atau "tekan"
        self.status = "diam"         # diam / tunggu_wake / dengar
        self.hp_bicara = False       # antara tts_mulai dan tts_selesai, audio diabaikan
        self.nomor = 0
        self.ww_state = model["ww"].baru() if "ww" in model else None
        self._reset_ucapan()
        self._log_tunda = None       # baris log yang nunggu tts_mulai

    def _reset_ucapan(self):
        self.buf = np.zeros(0, np.float32)
        self.t_mulai_dengar = None   # perf_counter waktu mulai dengar
        self.t_wake = None
        self.wake_ms = None
        self.parsial_pertama_ms = None
        self.terakhir_proses = 0.0   # panjang buffer (detik) waktu terakhir ditranskrip
        self.teks_parsial = ""

    async def kirim(self, **pesan):
        await self.ws.send_text(json.dumps(pesan, ensure_ascii=False, default=_ke_json))

    # ---------- pesan JSON dari app ----------
    async def pesan_json(self, d):
        tipe = d.get("type")
        if tipe == "mulai":
            self.mode = d.get("mode", "tekan")
            if self.mode == "wakeword" and self.ww_state is None:
                await self.kirim(type="error", pesan="Wake word belum aktif di server, pakai tombol dulu ya.")
                self.mode = "tekan"
            self._mulai_dengar() if self.mode == "tekan" else self._tunggu_wake()
        elif tipe == "berhenti":
            self.status = "diam"
            self._reset_ucapan()
        elif tipe == "teks":
            await self.giliran(d.get("teks", ""), sumber="ketik")
        elif tipe == "perintah":
            await self.perintah(d.get("intent", "lainnya"), d.get("slots", []))
        elif tipe == "tts_mulai":
            self.hp_bicara = True
            if self._log_tunda:
                b, t_akhir = self._log_tunda
                b["tts_mulai_ms"] = catatan.ms(t_akhir)
                catatan.tulis(b)
                self._log_tunda = None
        elif tipe == "tts_selesai":
            self.hp_bicara = False
        elif tipe == "reset":
            self.dm.reset()
        elif tipe == "timer_tambah":
            # tombol "Tambah 30 detik" di layar timer, biar timer di dialog manager ikut nambah
            t = self.dm.timer
            if t:
                sisa = int(self.dm._sisa_timer()) + int(d.get("detik", 30))
                self.dm.timer = {"total": sisa, "mulai": self.dm.jam(),
                                 "jeda_sisa": sisa if t["jeda_sisa"] is not None else None}
            await self.kirim(type="timer_ditambah", detik=int(d.get("detik", 30)))
        elif tipe == "buka_resep_lokal":
            # resep yang cuma ada di app (6 resep pilihan berfoto), dimasukin ke dialog manager sesi ini aja
            r = d.get("resep") or {}
            rid = str(r.get("id") or f"LOKAL_{abs(hash(r.get('judul', ''))) % 10000}")
            baris = {"id": rid, "judul": r.get("judul", "Resep"), "judul_norm": str(r.get("judul", "")).lower(),
                     "kategori": r.get("kategori", ""), "loves": 0, "url": "",
                     "bahan": list(r.get("bahan", [])), "langkah": list(r.get("langkah", []))}
            self.dm.resep.loc[rid] = pd.Series(baris)
            self.dm._pilih_resep(rid)
            self.dm.porsi = d.get("porsi", self.dm.porsi)
            await self.kirim(type="resep_dibuka", id=rid)
        elif tipe == "buka_resep":
            # resep dibuka lewat tombol di app, kasih tahu dialog manager biar "mulai masak",
            # "lanjut", "berapa porsi" dst nyambung ke resep yang sama
            rid = d.get("id")
            if rid in self.dm.resep.index:
                self.dm._pilih_resep(rid)
                self.dm.porsi = d.get("porsi", self.dm.porsi)
                if d.get("langkah") is not None:
                    self.dm.langkah = int(d["langkah"])
                await self.kirim(type="resep_dibuka", id=rid)
            else:
                await self.kirim(type="error", pesan=f"resep {rid} nggak ada di server")
        else:
            await self.kirim(type="error", pesan=f"type '{tipe}' nggak dikenal")

    def _tunggu_wake(self):
        self.status = "tunggu_wake"
        self._reset_ucapan()
        if self.ww_state:
            self.m["ww"].reset(self.ww_state)

    def _mulai_dengar(self):
        self.status = "dengar"
        self._reset_ucapan()
        self.t_mulai_dengar = time.perf_counter()
        self._panaskan_nlu()

    def _panaskan_nlu(self, teks="carikan resep"):
        # thread IndoBERT yang lama nganggur jadi lambat (di M1 bisa dipindah ke core hemat daya),
        # jadi dipanasin sekali selagi user masih ngomong, biar pas final udah siap
        asyncio.get_running_loop().create_task(_jalan("nlu", self.m["nlu"].prediksi, teks))

    def _selesai_dengar(self):
        # mode wakeword balik nunggu "Hi Cook", mode tekan berhenti
        self._tunggu_wake() if self.mode == "wakeword" else setattr(self, "status", "diam")

    # ---------- audio biner dari app (PCM 16-bit mono 16 kHz) ----------
    async def audio(self, data):
        if self.hp_bicara or self.status == "diam":
            return
        pcm16 = np.frombuffer(data, np.int16)
        if self.status == "tunggu_wake":
            # wake word dinilai per 100 ms. kalau audionya datang numpuk (server lagi sibuk), dipecah lagi
            for i in range(0, len(pcm16), 1600):
                skor = await _jalan("ww", self.m["ww"].cek, self.ww_state, pcm16[i:i + 1600])
                if skor >= self.m["ww"].ambang:
                    t = time.perf_counter()
                    self._mulai_dengar()
                    self.t_wake = t
                    await self.kirim(type="wake", skor=round(skor, 3))
                    self.wake_ms = catatan.ms(t)
                    sisa = pcm16[i + 1600:]
                    if len(sisa):  # yang diucapin langsung abis "Hi Cook" jangan kebuang
                        self.buf = sisa.astype(np.float32) / 32768
                    return
            return
        if "asr" not in self.m:
            await self.kirim(type="error", pesan="ASR belum aktif di server, pakai Ketik saja dulu ya.")
            self.status = "diam"
            return
        self.buf = np.concatenate([self.buf, pcm16.astype(np.float32) / 32768])
        durasi = len(self.buf) / config.SR
        if durasi - self.terakhir_proses >= config.POTONGAN_PARSIAL:
            self.terakhir_proses = durasi
            await self._proses_dengar(durasi)

    async def _proses_dengar(self, durasi):
        asr = self.m["asr"]
        ts = await _jalan("asr", asr.suara, self.buf)
        if not ts:
            if durasi >= config.TUNGGU_BICARA:          # ga ada yang ngomong
                await self.kirim(type="final", teks="", intent=None, skor=0, slots=[])
                self._selesai_dengar()
            return
        mulai, akhir = ts[0][0], ts[-1][1]
        final = durasi - akhir >= config.DIAM_AKHIR or durasi >= config.MAKS_UCAPAN
        awal = int(max(0.0, mulai - 0.2) * config.SR)
        t0 = time.perf_counter()
        teks = await _jalan("asr", asr.transkrip, self.buf[awal:])
        asr_ms = catatan.ms(t0)
        if not final:
            if teks and teks != self.teks_parsial:
                self.teks_parsial = teks
                if self.parsial_pertama_ms is None:
                    # dari mulai ngomong (menurut VAD) sampai parsial pertama kekirim
                    self.parsial_pertama_ms = round((durasi - mulai) * 1000 + asr_ms)
                    self._panaskan_nlu(teks)
                await self.kirim(type="parsial", teks=teks.replace("hi cook", "HiCook"))  # tulisan di layar aja, NLU tetap pakai teks asli
            return
        rekaman = self.buf.copy()
        meta = dict(wake_ms=self.wake_ms, parsial_pertama_ms=self.parsial_pertama_ms)
        # waktu "selesai ngomong" = sekarang dikurangi jeda diam yang udah lewat
        t_akhir = time.perf_counter() - asr_ms / 1000 - (durasi - akhir)
        self._selesai_dengar()
        await self.giliran(teks, sumber="suara", asr_ms=asr_ms, rekaman=rekaman, t_akhir=t_akhir, meta=meta)

    # ---------- satu giliran: teks -> NLU -> dialog manager ----------
    async def giliran(self, teks, sumber, asr_ms=None, rekaman=None, t_akhir=None, meta=None):
        t_akhir = t_akhir or time.perf_counter()
        t0 = time.perf_counter()
        intent, skor, slots = await _jalan("nlu", self.m["nlu"].prediksi, teks)
        nlu_ms = catatan.ms(t0)
        await self.kirim(type="final", teks=teks.replace("hi cook", "HiCook"), intent=intent, skor=round(skor, 3), slots=slots)
        t1 = time.perf_counter()
        j = self.dm.proses(intent, slots, teks, skor)
        dm_ms = catatan.ms(t1)
        await self._kirim_jawaban(j, t_akhir, dict(asr_ms=asr_ms, nlu_ms=nlu_ms, dm_ms=dm_ms))
        self._catat(j, t_akhir, sumber=sumber, teks_whisper=teks, intent=intent, skor=round(skor, 3),
                    slots=slots, asr_ms=asr_ms, nlu_ms=nlu_ms, dm_ms=dm_ms, rekaman=rekaman, **(meta or {}))

    async def perintah(self, intent, slots):
        # tombol di layar juga lewat dialog manager, biar state-nya sama kayak suara
        t_akhir = time.perf_counter()
        slots = [tuple(s) for s in slots]
        j = self.dm.proses(intent, slots, "", 1.0)
        dm_ms = catatan.ms(t_akhir)
        await self._kirim_jawaban(j, t_akhir, dict(dm_ms=dm_ms))
        self._catat(j, t_akhir, sumber="tombol", intent=intent, skor=1.0, slots=slots, dm_ms=dm_ms)

    async def _kirim_jawaban(self, j, t_akhir, latensi):
        latensi = {k: v for k, v in latensi.items() if v is not None}
        latensi["respons_ms"] = catatan.ms(t_akhir)
        await self.kirim(type="jawaban", latensi=latensi, **j)

    def _catat(self, j, t_akhir, rekaman=None, **kol):
        self.nomor += 1
        b = dict(sesi=self.id, peserta=self.peserta, tampil=j["tampil"], aksi=j.get("aksi"),
                 respons_ms=catatan.ms(t_akhir), **kol)
        if rekaman is not None and len(rekaman):
            b["audio_file"] = catatan.simpan_audio(self.id, self.nomor, rekaman)
        # tunggu pesan tts_mulai dari HP biar tts_mulai_ms ikut kecatat
        if self._log_tunda:
            catatan.tulis(self._log_tunda[0])
        self._log_tunda = (b, t_akhir)

    def tutup(self):
        if self._log_tunda:
            catatan.tulis(self._log_tunda[0])
            self._log_tunda = None


def _ke_json(x):
    # angka numpy/pandas dari dialog manager biar bisa dikirim sebagai JSON
    if hasattr(x, "item"):
        return x.item()
    if hasattr(x, "tolist"):
        return x.tolist()
    return str(x)
