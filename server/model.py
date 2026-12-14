# pembungkus model: wake word, whisper (ASR), NLU
# semuanya dimuat sekali waktu server nyala, dipakai bareng semua koneksi
import json, os, re
from collections import deque

import numpy as np

import config
from text_norm import normalize, muat_kamus, terapkan_kamus, koreksi_wake


class WakeWord:
    # openWakeWord (embedding) + MLP hasil Wakeword.ipynb, ambang 0.91, rata-rata 5 jendela
    def __init__(self, folder):
        import joblib
        import openwakeword.utils as owu
        _siapkan_owu()
        cfg = json.loads((folder / "config.json").read_text())
        self.clf = joblib.load(folder / "hicook_mlp.joblib")
        self.ambang = cfg["threshold"]
        self.k = cfg.get("rata2_jendela", 5)
        self.win = cfg["win"]
        self._owu = owu

    def baru(self):
        # tiap koneksi punya penampung fitur sendiri
        return {"fitur": self._owu.AudioFeatures(inference_framework="onnx", ncpu=1),
                "skor": deque(maxlen=self.k)}

    def cek(self, st, pcm16):
        # dipanggil tiap potongan 100 ms, balikin skor rata-rata beberapa jendela terakhir
        f = st["fitur"]
        f(pcm16)
        x = f.get_features(self.win).reshape(1, -1)   # 16 embedding terakhir (~1,3 detik)
        st["skor"].append(float(self.clf.predict_proba(x)[0, 1]))
        if len(st["skor"]) < st["skor"].maxlen:
            return 0.0
        return float(np.mean(st["skor"]))

    def reset(self, st):
        st["skor"].clear()


def _siapkan_owu():
    # openWakeWord butuh 2 model kecil (melspectrogram + embedding, versi onnx).
    # diunduh sendiri pakai batas waktu, soalnya download_models bawaannya bisa nyangkut selamanya
    import openwakeword
    import requests
    for m in openwakeword.FEATURE_MODELS.values():
        tujuan = m["model_path"].replace(".tflite", ".onnx")
        if os.path.exists(tujuan) and os.path.getsize(tujuan) > 0:
            continue
        url = m["download_url"].replace(".tflite", ".onnx")
        os.makedirs(os.path.dirname(tujuan), exist_ok=True)
        for coba in range(3):
            try:
                print(f"unduh {os.path.basename(tujuan)} (percobaan {coba + 1})")
                r = requests.get(url, timeout=30)
                r.raise_for_status()
                with open(tujuan + ".part", "wb") as f:
                    f.write(r.content)
                os.replace(tujuan + ".part", tujuan)
                break
            except Exception as e:
                print("  gagal:", e)
        else:
            raise RuntimeError(f"gagal unduh {url}, cek internet lalu jalankan ulang")


class ASR:
    OPS = dict(language="id", task="transcribe", beam_size=1, temperature=0.0,
               condition_on_previous_text=False, without_timestamps=True, vad_filter=False)

    def __init__(self, folder):
        from faster_whisper import WhisperModel
        from faster_whisper.vad import get_speech_timestamps, VadOptions
        self.m = WhisperModel(str(folder), device=config.WHISPER_DEVICE,
                              compute_type=config.WHISPER_COMPUTE,
                              cpu_threads=config.WHISPER_THREADS, num_workers=1)
        self._vad = get_speech_timestamps
        self._vad_ops = VadOptions(threshold=0.5, min_silence_duration_ms=300, speech_pad_ms=100)
        self.kamus = muat_kamus(config.KAMUS_CSV) if config.KAMUS_CSV.exists() else {}
        self.transkrip(np.zeros(config.SR, np.float32))  # pemanasan

    def transkrip(self, x):
        seg, _ = self.m.transcribe(x, **self.OPS)
        return koreksi_wake(terapkan_kamus(normalize(" ".join(s.text for s in seg)), self.kamus))

    def suara(self, x):
        # potongan yang ada suaranya (detik), pakai VAD Silero bawaan faster-whisper
        return [(t["start"] / config.SR, t["end"] / config.SR) for t in self._vad(x, self._vad_ops)]


class NLURingan:
    # cadangan kalau model IndoBERT belum diunduh, cuma buat ngetes alur server
    POLA = [
        (r"\b(timer|waktu)\b.*\b(sisa|berapa)\b|\b(jeda|lanjutkan|batal|stop) ?timer\b|\btimer (dijeda|dilanjutkan|dibatalkan)\b", "kontrol_timer"),
        (r"\b(timer|alarm)\b", "set_timer"),
        (r"\bporsi\b", "ubah_porsi"),
        (r"\b(berikutnya|selanjutnya|lanjut|terus gimana)\b", "langkah_berikutnya"),
        (r"\bsebelum(nya)?\b", "langkah_sebelumnya"),
        (r"\bulang", "ulangi_langkah"),
        (r"\bmulai masak\b", "mulai_masak"),
        (r"\bberapa (banyak|gram|sendok)|\btakaran\b", "tanya_takaran"),
        (r"\bberapa lama\b", "tanya_durasi"),
        (r"\b(pakai|perlu|butuh)\b.*\b(nggak|ga|tidak|kah)\b", "tanya_bahan"),
        (r"\b(bacakan|bahannya|bahan apa)\b", "bacakan"),
        (r"\bvideo\b", "putar_video"),
        (r"\bsimpan\b", "simpan_resep"),
        (r"\bfavorit\b", "buka_favorit"),
        (r"\b(bagikan|kirim)\b", "bagikan_resep"),
        (r"\bberanda|layar utama\b", "ke_beranda"),
        (r"\b(keraskan|kecilkan|pelan|cepat|volume)\b", "atur_suara"),
        (r"^(stop|berhenti|diam)\b", "berhenti"),
        (r"\b(resep|carikan|cari|masak)\b", "cari_resep"),
    ]
    ANGKA = r"(satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh|setengah|\d+)"

    def prediksi(self, teks):
        t = normalize(teks)
        if not t:
            return "lainnya", 1.0, []
        for pola, intent in self.POLA:
            if re.search(pola, t):
                return intent, 0.9, self._slot(intent, t)
        return "lainnya", 0.5, []

    def _slot(self, intent, t):
        if intent in ("set_timer", "kontrol_timer"):
            m = re.search(self.ANGKA + r" (jam|menit|detik)", t)
            return [("durasi", m.group(0))] if m else []
        if intent == "ubah_porsi":
            m = re.search(self.ANGKA, t)
            return [("jumlah", m.group(0))] if m else []
        if intent in ("tanya_takaran", "tanya_bahan"):
            m = re.search(r"\b(?:pakai|perlu|butuh|takaran)\s+(\w+(?: \w+)?)", t) or re.search(r"^(\w+(?: \w+)?)", t)
            return [("bahan", m.group(1))] if m else []
        if intent in ("cari_resep", "putar_video"):
            m = re.search(r"\b(?:resep|carikan|cari|masak|video)\s+(?:resep\s+|masak\s+|cara masak\s+)?(.+)$", t)
            if m and m.group(1).strip():
                if m.group(1).startswith(("pakai ", "dari ")):
                    return [("bahan", m.group(1).split(" ", 1)[1])]
                return [("makanan", m.group(1).strip())]
        return []


def muat_semua():
    # balikin dict model yang berhasil dimuat + catatan buat /status
    m, catatan = {}, {}
    if config.PAKAI_NLU and (config.NLU_DIR / "model_intent").exists():
        import torch
        from dialog_manager import NLU
        torch.set_num_threads(config.NLU_THREADS)
        m["nlu"] = NLU(config.NLU_DIR, config.NLU_DIR / "dataset_intent_hicook_final.csv",
                       device=_device_nlu())
        for _ in range(3):                        # pemanasan, biar giliran pertama ga lambat
            m["nlu"].prediksi("carikan resep nasi goreng")
        catatan["nlu"] = f"IndoBERT ({m['nlu'].dev})"
    else:
        m["nlu"] = NLURingan()
        catatan["nlu"] = "ringan (aturan kata kunci)"
    if config.PAKAI_ASR and (config.WHISPER_DIR / "model.bin").exists():
        m["asr"] = ASR(config.WHISPER_DIR)
        catatan["asr"] = f"whisper finetune ({config.WHISPER_DEVICE}, {config.WHISPER_COMPUTE})"
    else:
        catatan["asr"] = "mati"
    if config.PAKAI_WAKEWORD and (config.WAKEWORD_DIR / "hicook_mlp.joblib").exists():
        try:
            m["ww"] = WakeWord(config.WAKEWORD_DIR)
            catatan["wakeword"] = f"aktif (ambang {m['ww'].ambang})"
        except Exception as e:  # misal model embedding gagal diunduh
            catatan["wakeword"] = f"gagal dimuat: {e}"
    else:
        catatan["wakeword"] = "mati"
    return m, catatan


def _device_nlu():
    # default CPU: di server, IndoBERT di CPU (2 thread) ~90-110 ms, di MPS malah ~250-360 ms
    # karena rebutan sama Whisper. ganti lewat HICOOK_NLU_DEVICE=mps / cuda kalau perlu
    return os.getenv("HICOOK_NLU_DEVICE", "cpu")
