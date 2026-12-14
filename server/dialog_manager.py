# dialog manager hicook
# teks dari whisper -> NLU (intent + slot) -> DialogManager -> jawaban
# jawaban: tampil (buat layar), ucap (buat TTS), aksi (buat app, misal timer)
import re, time
from functools import lru_cache
import numpy as np, pandas as pd
from rapidfuzz import fuzz
from text_norm import normalize, angka_ke_kata

PORSI_DASAR = 2   # di dataset cookpad ga ada info porsi, jadi anggap 2
AMBANG_YAKIN = 0.3  # kalau skor intent di bawah ini, minta user ulang

PENGISI = {"eh", "nah", "oke", "sip", "coba", "ya", "dong", "deh", "nih", "please", "sekarang",
           "yuk", "ayo", "tolong", "oh", "aduh", "wah", "hmm", "lho", "kok"}

# angka & durasi
_KECIL = {"nol": 0, "satu": 1, "dua": 2, "tiga": 3, "empat": 4, "lima": 5, "enam": 6,
          "tujuh": 7, "delapan": 8, "sembilan": 9, "sepuluh": 10, "sebelas": 11, "seratus": 100}
_UNIT = {"jam": 3600, "menit": 60, "detik": 1}


def kata_ke_angka(teks):
    # "lima belas" -> 15, "empat puluh lima" -> 45, "satu setengah" -> 1.5
    total, cur, ada = 0, 0, False
    for w in normalize(teks).split():
        if w in _KECIL: cur += _KECIL[w]; ada = True
        elif w == "belas": total += cur + 10; cur = 0
        elif w == "puluh": total += (cur or 1) * 10; cur = 0
        elif w == "ratus": total += (cur or 1) * 100; cur = 0
        elif w == "setengah": cur += 0.5; ada = True
        elif w == "seperempat": cur += 0.25; ada = True
    return (total + cur) if ada else None


def durasi_ke_detik(teks):
    # "lima belas menit" -> 900, "setengah jam" -> 1800
    total, buf = 0, []
    for w in normalize(teks).split():
        if w in _UNIT:
            n = kata_ke_angka(" ".join(buf))
            total += (1 if n is None else n) * _UNIT[w]; buf = []
        else:
            buf.append(w)
    if total == 0 and buf:  # cuma angka doang, anggap menit
        n = kata_ke_angka(" ".join(buf))
        total = n * 60 if n else 0
    return int(total) or None


def detik_ke_kata(s):
    s = int(round(s)); j, s = divmod(s, 3600); m, d = divmod(s, 60)
    bagian = [f"{angka_ke_kata(x)} {u}" for x, u in [(j, "jam"), (m, "menit"), (d, "detik")] if x]
    return " ".join(bagian) or "nol detik"


def durasi_dari_langkah(teks):
    # ambil waktu dari teks langkah, "rebus 10-15 menit" -> 900 (pakai yg besar)
    total = 0
    for a, b, u in re.findall(r"(\d+)\s*(?:-|sampai|s/d)?\s*(\d+)?\s*(jam|menit|mnt|detik|dtk)\b", teks.lower()):
        n = int(b or a); total += n * {"jam": 3600, "menit": 60, "mnt": 60, "detik": 1, "dtk": 1}[u]
    return total or None


# teks buat TTS, sama kayak di Resep.ipynb
SATUAN = {"sdm": "sendok makan", "sdt": "sendok teh", "gr": "gram", "grm": "gram", "kg": "kilogram",
          "ml": "mililiter", "ltr": "liter", "lt": "liter", "btr": "butir", "bh": "buah", "bj": "biji",
          "lbr": "lembar", "btg": "batang", "bks": "bungkus", "ptg": "potong", "mnt": "menit",
          "dtk": "detik", "cm": "sentimeter", "mm": "milimeter", "sct": "sachet", "sch": "sachet", "pcs": "buah",
          "bsr": "besar", "kcl": "kecil", "cup": "cangkir", "gls": "gelas"}
SINGKAT = {"yg": "yang", "dgn": "dengan", "dg": "dengan", "sdh": "sudah", "udh": "sudah", "tdk": "tidak",
           "gak": "tidak", "ga": "tidak", "utk": "untuk", "tuk": "untuk", "krn": "karena", "jd": "jadi",
           "kurleb": "kurang lebih", "kl": "kalau", "klo": "kalau", "kalo": "kalau", "bs": "bisa",
           "sblm": "sebelum", "stlh": "setelah", "sm": "sama", "dr": "dari", "tp": "tapi", "aja": "saja",
           "dlm": "dalam", "lg": "lagi", "bgt": "banget", "sy": "saya",
           "jk": "jika", "smp": "sampai", "spy": "supaya", "trs": "terus", "brp": "berapa", "kpd": "kepada", "lbh": "lebih", "dll": "dan lain lain", "dsb": "dan sebagainya", "tsb": "tersebut",
           "spt": "seperti", "sbg": "sebagai", "dpt": "dapat", "hrs": "harus", "bhn": "bahan", "pd": "pada",
           "bbrp": "beberapa", "sktr": "sekitar", "kmd": "kemudian", "mjd": "menjadi", "jml": "jumlah",
           "ckp": "cukup", "sdkt": "sedikit", "scukupnya": "secukupnya", "sckpnya": "secukupnya",
           "sckpnya": "secukupnya", "tmbh": "tambah", "mtg": "matang", "wkt": "waktu", "bwg": "bawang",
           "org": "orang", "dgnya": "dengannya", "tmbhkan": "tambahkan"}
PECAHAN = {"1/2": "setengah", "1/4": "seperempat", "3/4": "tiga perempat", "1/3": "sepertiga",
           "2/3": "dua pertiga", "½": "setengah", "¼": "seperempat", "¾": "tiga perempat"}


def bersih(t):
    t = str(t)
    t = re.sub(r"[^\x00-\x7FÀ-ɏ°½¼¾±×]", " ", t)
    t = re.sub(r"([A-Za-z])\1{2,}", r"\1", t)
    t = re.sub(r"([!?.,~])\1+", r"\1", t)
    return re.sub(r"\s+", " ", t).strip(" -~,")


def teks_tts(t):
    t = bersih(t).lower().replace("&", " dan ").replace("+", " tambah ")
    t = re.sub(r"\b([a-z]{2,})2(nya|ku|mu|an)?\b", r"\1-\1\2", t)
    t = re.sub(r"(\d)\s*°\s*c\b", r"\1 derajat celsius", t)
    t = t.replace("°", " derajat ").replace("±", " kurang lebih ").replace("×", " kali ")
    t = re.sub(r"(\d)\s*-\s*(\d)", r"\1 sampai \2", t)
    t = re.sub(r"(?<=\d)\.(?=\d{3}\b)", "", t)
    t = re.sub(r"(\d+),5\b", r"\1 setengah", t)
    t = re.sub(r"(\d+),(\d+)", r"\1 koma \2", t)
    for k, v in PECAHAN.items():
        t = re.sub(r"(\d+)\s+" + re.escape(k), r"\1 " + v, t)
        t = t.replace(k, " " + v + " ")
    t = re.sub(r"(\d+)/(\d+)", r"\1 per \2", t)
    t = re.sub(r"(?<=[a-z])\s*/\s*(?!atau\b)(?=[a-z])", " atau ", t)  # kambing/sapi -> kambing atau sapi (pecahan 1/2 sudah diurus di atas)
    t = re.sub(r"(\d)\s*(cm|mm)?\s*x\s*(?=\d)", lambda m: m.group(1) + " " + (m.group(2) or "") + " kali ", t)  # 2cmx2cm / 10 x 10 cm
    t = re.sub(r"(\d+)([a-z]+)", r"\1 \2", t)
    t = re.sub(r"\d+", lambda m: " " + angka_ke_kata(int(m.group())) + " ", t)
    t = re.sub(r"[^a-z\s.,?!-]", " ", t).replace("-", " ")
    kata = []
    for w in t.split():
        inti = w.strip(".,?!"); ekor = w[len(w.rstrip(".,?!")):]
        kata.append(SATUAN.get(inti, SINGKAT.get(inti, inti)) + ekor)
    t = re.sub(r"\s+([.,?!])", r"\1", " ".join(kata))
    return re.sub(r"\s+", " ", t).strip()


# skala takaran
_ANGKA_AWAL = re.compile(r"^\s*(\d+\s+\d+/\d+|\d+/\d+|\d+[.,]\d+|\d+)(\s*-\s*(\d+))?")


def _ke_float(s):
    s = s.strip().replace(",", ".")
    if " " in s:
        a, b = s.split(); return float(a) + _ke_float(b)
    if "/" in s:
        a, b = s.split("/"); return float(a) / float(b)
    return float(s)


def _format(x):
    x = round(x * 4) / 4
    utuh, sisa = int(x), round(x - int(x), 2)
    pec = {0.25: "1/4", 0.5: "1/2", 0.75: "3/4"}.get(sisa, "")
    if utuh and pec: return f"{utuh} {pec}"
    return pec or str(utuh if utuh else 0)


def skala_bahan(baris, faktor):
    # "1 1/2 gelas air" x2 -> "3 gelas air", kalau ga ada angka (garam secukupnya) ya biarin
    if abs(faktor - 1) < 1e-9: return baris
    m = _ANGKA_AWAL.match(baris)
    if not m: return baris
    baru = _format(_ke_float(m.group(1)) * faktor)
    if m.group(3): baru += "-" + _format(float(m.group(3)) * faktor)
    return baru + baris[m.end():]


# cari resep, sama kayak di Evaluasi_NLU
class PencariResep:
    def __init__(self, resep):
        self.r = resep.reset_index(drop=True)
        self.judul_kata = [j.split() for j in self.r.judul_norm]
        self.loves = self.r.loves.to_numpy()
        self.bahan_norm = [" | ".join(normalize(b) for b in xs) for xs in self.r.bahan]

    @staticmethod
    def bersihkan(q):
        return " ".join(re.sub(r"(nya|ku|mu)$", "", w) for w in normalize(q).split() if w not in PENGISI)

    @staticmethod
    def _mirip(a, b):
        r = fuzz.ratio(a, b)
        k = lambda w: re.sub(r"[aiueo]", "", w)
        if len(a) >= 3 and k(a) and k(a) == k(b): r = max(r, 95)
        return r

    @lru_cache(None)
    def persis(self, q):
        if not q: return None
        c = self.r[self.r.judul_norm.str.contains(rf"\b{re.escape(q)}\b", regex=True)]
        return None if c.empty else c.sort_values("loves", ascending=False).iloc[0].id

    @lru_cache(None)
    def toleran(self, q, batas=80):
        kq = q.split()
        if not kq: return None
        best, kunci_best = None, (-1, 0, 0)
        for i, j in enumerate(self.judul_kata):
            if not j: continue
            s = np.mean([max(self._mirip(a, b) for b in j) for a in kq])
            kunci = (round(s), -abs(len(j) - len(kq)), self.loves[i])
            if kunci > kunci_best: best, kunci_best = i, kunci
        return self.r.id.iloc[best] if kunci_best[0] >= batas else None

    def cari(self, makanan):
        q = self.bersihkan(makanan)
        return self.persis(q) or self.toleran(q)

    def cari_judul(self, makanan, n=3):
        # semua resep yang judulnya memuat nama masakan, paling disukai dulu. kalau ga ada yang persis, coba pencarian toleran
        q = self.bersihkan(makanan)
        if not q: return []
        c = self.r[self.r.judul_norm.str.contains(rf"\b{re.escape(q)}\b", regex=True)]
        if not c.empty:
            return list(c.sort_values("loves", ascending=False).id.head(n))
        rid = self.toleran(q)
        return [rid] if rid else []

    def cari_bahan(self, bahan, n=3):
        q = self.bersihkan(bahan)
        if not q: return []
        pola = re.compile(rf"\b{re.escape(q)}\b")
        idx = [i for i, b in enumerate(self.bahan_norm) if pola.search(b)]
        return list(self.r.iloc[idx].sort_values("loves", ascending=False).id.head(n))


# dialog manager
URUTAN = {"pertama": 0, "kesatu": 0, "satu": 0, "kedua": 1, "dua": 1, "ketiga": 2, "tiga": 2}


class DialogManager:
    def __init__(self, resep, jam=time.time):
        self.resep = resep.set_index("id", drop=False)
        self.pencari = PencariResep(resep)
        self.jam = jam  # biar bisa dites tanpa nunggu beneran
        self.reset()

    def reset(self):
        self.aktif = None      # id resep yg lagi dibuka
        self.langkah = -1      # -1 berarti belum mulai
        self.porsi = PORSI_DASAR
        self.timer = None
        self.favorit = []
        self.menunggu = None   # lagi nunggu jawaban apa (makanan/durasi/pilihan/jumlah)
        self.pilihan = []

    def _r(self): return self.resep.loc[self.aktif]

    def _jawab(self, tampil, aksi=None, **data):
        return {"tampil": tampil, "ucap": teks_tts(re.sub(r"[;:]", ",", tampil)), "aksi": aksi, **data}

    def _pilih_resep(self, rid):
        self.aktif, self.langkah, self.porsi = rid, -1, PORSI_DASAR

    def _bahan(self):
        f = self.porsi / PORSI_DASAR
        return [skala_bahan(b, f) for b in self._r().bahan]

    def _butuh_resep(self, s):
        # kalau ada slot makanan, pindah ke resep itu. kalau belum ada resep sama sekali, tanya
        if s.get("makanan"):
            rid = self.pencari.cari(s["makanan"])
            if rid is None:
                return self._jawab(f"Maaf, resep {s['makanan']} nggak ketemu. Coba sebut masakan lain ya.")
            if rid != self.aktif: self._pilih_resep(rid)
        if self.aktif is None:
            self.menunggu = "makanan"
            return self._jawab("Belum ada resep yang dibuka. Mau masak apa?")
        return None

    def _baca_langkah(self):
        r = self._r(); n = len(r.langkah); i = self.langkah
        teks = f"Langkah {i + 1} dari {n}. {r.langkah[i]}"
        d = durasi_dari_langkah(r.langkah[i])
        if d and not self.timer:
            teks += f" Bilang pasang timer kalau mau aku hitungkan {detik_ke_kata(d)}."
        return self._jawab(teks, {"tipe": "tampil_langkah", "id": self.aktif, "langkah": i})

    def _sisa_timer(self):
        t = self.timer
        if t["jeda_sisa"] is not None: return t["jeda_sisa"]
        return max(0, t["total"] - (self.jam() - t["mulai"]))

    def _cocok_bahan(self, bahan):
        q = PencariResep.bersihkan(bahan)
        if not q: return []
        pola = re.compile(rf"\b{re.escape(q)}\b")
        return [b for b, asli in zip(self._bahan(), self._r().bahan) if pola.search(normalize(asli))]

    def proses(self, intent, slots, teks="", skor=1.0):
        s = {}
        for jenis, nilai in slots:
            s.setdefault(jenis, nilai)
        teks_n = normalize(teks)

        # cek dulu apa ini jawaban dari pertanyaan sebelumnya
        tunggu, self.menunggu = self.menunggu, None
        if tunggu == "pilihan":
            rid = self._ambil_pilihan(teks_n)
            if rid:
                self._pilih_resep(rid)
                return self._info_resep()
            if intent in ("lainnya", "cari_resep"):
                # bukan urutan -> daftarnya ga diulang, cukup diminta sebut urutannya lagi
                self.menunggu = "pilihan"
                return self._jawab("Sebut urutannya ya, misalnya yang pertama, kedua, atau ketiga.")
        if tunggu == "makanan" and not (s.get("makanan") or s.get("bahan")):
            # kalimat pendek dianggap nama masakan, tapi cuma kalau resepnya ketemu
            if intent == "cari_resep" or (intent == "lainnya" and len(teks_n.split()) <= 4 and self.pencari.cari(teks)):
                intent, s = "cari_resep", {"makanan": teks}
        # cuma nyebut nama masakan ("soto ayam") tanpa "cari resep" -> anggap nyari resep.
        # pakai pencarian persis aja biar kalimat lain ("terima kasih") ga nyasar jadi resep
        if (tunggu is None and intent == "lainnya" and self.langkah < 0 and len(teks_n.split()) <= 4
                and self.pencari.persis(self.pencari.bersihkan(teks))):
            intent, s = "cari_resep", {"makanan": teks}
        if tunggu == "durasi" and intent in ("lainnya", "set_timer", "kontrol_timer") and durasi_ke_detik(teks):
            intent, s = "set_timer", {"durasi": teks}
        if tunggu == "jumlah" and intent in ("lainnya", "ubah_porsi") and kata_ke_angka(teks):
            intent, s = "ubah_porsi", {"jumlah": teks}

        if skor < AMBANG_YAKIN and intent != "lainnya":
            return self._jawab("Maaf, aku kurang yakin maksudnya. Bisa diulang?")
        fungsi = getattr(self, "_" + intent, self._lainnya)
        return fungsi(s, teks_n)

    def _ambil_pilihan(self, teks_n):
        for w in teks_n.split():
            if w in URUTAN and URUTAN[w] < len(self.pilihan):
                return self.pilihan[URUTAN[w]]
        skor = [(fuzz.partial_ratio(normalize(self.resep.loc[i].judul_norm), teks_n), i) for i in self.pilihan]
        terbaik = max(skor, default=(0, None))
        return terbaik[1] if terbaik[0] >= 80 else None

    def _info_resep(self):
        r = self._r()
        return self._jawab(f"Ketemu resep {r.judul}. Ada {len(r.bahan)} bahan dan {len(r.langkah)} langkah. "
                           f"Mau aku bacakan bahannya atau langsung mulai masak?",
                           {"tipe": "tampil_resep", "id": self.aktif})

    # handler per intent
    def _tawarkan(self, ids):
        # beberapa resep -> sebut semuanya dan tanya mau yang mana. cuma satu -> langsung dibuka
        if len(ids) == 1:
            self._pilih_resep(ids[0])
            return self._info_resep()
        self.pilihan, self.menunggu = list(ids), "pilihan"
        # daftarnya tampil di layar (kartu resep), jadi cukup ditanya mau yang mana, ga perlu disebut satu-satu
        return self._jawab("Berikut menu yang tersedia. Kamu mau yang mana? "
                           "Sebut urutannya ya, misalnya yang pertama, kedua, atau ketiga.",
                           {"tipe": "tampil_pilihan", "id": list(ids)})

    def _cari_resep(self, s, t):
        if s.get("makanan"):
            ids = self.pencari.cari_judul(s["makanan"])
            if not ids:
                return self._jawab(f"Maaf, resep {s['makanan']} nggak ketemu. Coba sebut masakan lain ya.")
            return self._tawarkan(ids)
        if s.get("bahan"):
            ids = self.pencari.cari_bahan(s["bahan"])
            if not ids:
                return self._jawab(f"Maaf, aku nggak menemukan resep yang pakai {s['bahan']}.")
            return self._tawarkan(ids)
        self.menunggu = "makanan"
        return self._jawab("Mau cari resep apa?")

    def _bacakan(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if "langkah" in t.split():
            if self.langkah < 0: self.langkah = 0
            return self._baca_langkah()
        r = self._r()
        return self._jawab(f"Bahan {r.judul} untuk {self.porsi} porsi: " + "; ".join(self._bahan()) + ".",
                           {"tipe": "tampil_bahan", "id": self.aktif})

    def _mulai_masak(self, s, t):
        if (j := self._butuh_resep(s)): return j
        self.langkah = 0
        return self._baca_langkah()

    def _langkah_berikutnya(self, s, t):
        if (j := self._butuh_resep(s)): return j
        n = len(self._r().langkah)
        if self.langkah >= n - 1:
            return self._jawab("Itu tadi langkah terakhir. Masakanmu sudah jadi, selamat menikmati!",
                               {"tipe": "selesai_masak", "id": self.aktif})
        self.langkah += 1
        return self._baca_langkah()

    def _langkah_sebelumnya(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if self.langkah <= 0:
            self.langkah = 0
            j = self._baca_langkah(); j["tampil"] = "Ini sudah langkah pertama. " + j["tampil"]
            j["ucap"] = teks_tts(re.sub(r"[;:]", ",", j["tampil"])); return j
        self.langkah -= 1
        return self._baca_langkah()

    def _ulangi_langkah(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if self.langkah < 0:
            return self._jawab("Kita belum mulai masak. Bilang mulai masak untuk mulai dari langkah pertama.")
        return self._baca_langkah()

    def _tanya_bahan(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if not s.get("bahan"):
            return self._bacakan({}, "")
        cocok = self._cocok_bahan(s["bahan"])
        judul = self._r().judul
        if cocok:
            return self._jawab(f"Iya, resep {judul} pakai {s['bahan']}: {cocok[0]}.")
        return self._jawab(f"Nggak, resep {judul} nggak pakai {s['bahan']}.")

    def _tanya_takaran(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if not s.get("bahan"):
            return self._jawab("Takaran bahan yang mana?")
        cocok = self._cocok_bahan(s["bahan"])
        if not cocok:
            return self._jawab(f"Aku nggak menemukan {s['bahan']} di resep ini.")
        return self._jawab(f"Untuk {self.porsi} porsi: {cocok[0]}.")

    def _tanya_durasi(self, s, t):
        if (j := self._butuh_resep(s)): return j
        r = self._r()
        if 0 <= self.langkah and (d := durasi_dari_langkah(r.langkah[self.langkah])) and "total" not in t:
            return self._jawab(f"Langkah ini sekitar {detik_ke_kata(d)}.")
        total = sum(durasi_dari_langkah(x) or 0 for x in r.langkah)
        if not total:
            return self._jawab(f"Resep {r.judul} nggak mencantumkan lama memasaknya.")
        return self._jawab(f"Dari langkah-langkahnya, total waktu memasak {r.judul} sekitar {detik_ke_kata(total)}.")

    def _set_timer(self, s, t):
        d = durasi_ke_detik(s["durasi"]) if s.get("durasi") else None
        if d is None and self.aktif is not None and self.langkah >= 0:
            d = durasi_dari_langkah(self._r().langkah[self.langkah])
        if d is None:
            self.menunggu = "durasi"
            return self._jawab("Mau pasang timer berapa lama?")
        self.timer = {"total": d, "mulai": self.jam(), "jeda_sisa": None}
        return self._jawab(f"Oke, timer {detik_ke_kata(d)} dimulai.", {"tipe": "timer_mulai", "detik": d})

    def _kontrol_timer(self, s, t):
        w = set(t.split())
        if self.timer is None:
            # NLU kadang nebak kontrol_timer buat "pasang timer", jadi kalau bukan nanya/jeda/batal anggap pasang baru
            if not w & {"sisa", "berapa", "jeda", "dijeda", "pause", "lanjut", "lanjutkan", "batal", "batalkan", "hapus", "matikan"}:
                return self._set_timer(s, t)
            return self._jawab("Belum ada timer yang berjalan.")
        if "tambah" in w or "tambahkan" in w:
            d = durasi_ke_detik(s.get("durasi", "")) or 60
            sisa = int(self._sisa_timer() + d)
            self.timer = {"total": sisa, "mulai": self.jam(), "jeda_sisa": self.timer["jeda_sisa"] and sisa}
            return self._jawab(f"Oke, timer ditambah {detik_ke_kata(d)}. Sisa {detik_ke_kata(sisa)}.",
                               {"tipe": "timer_ubah", "detik": sisa})
        if w & {"batal", "batalkan", "hapus", "matikan"}:
            self.timer = None
            return self._jawab("Oke, timer dibatalkan.", {"tipe": "timer_batal"})
        if w & {"jeda", "dijeda", "pause", "tahan", "stop", "hentikan"}:
            self.timer["jeda_sisa"] = self._sisa_timer()
            return self._jawab(f"Timer dijeda. Sisa {detik_ke_kata(self.timer['jeda_sisa'])}.", {"tipe": "timer_jeda"})
        if w & {"lanjut", "lanjutkan", "jalankan", "teruskan"}:
            sisa = int(self._sisa_timer())
            self.timer = {"total": sisa, "mulai": self.jam(), "jeda_sisa": None}
            return self._jawab("Timer dilanjutkan.", {"tipe": "timer_lanjut", "detik": sisa})
        sisa = self._sisa_timer()
        if sisa <= 0:
            return self._jawab("Timernya sudah habis.")
        return self._jawab(f"Timer tinggal {detik_ke_kata(sisa)}.")

    def _ubah_porsi(self, s, t):
        n = kata_ke_angka(s["jumlah"]) if s.get("jumlah") else kata_ke_angka(t)
        if not n:
            self.menunggu = "jumlah"
            return self._jawab("Mau untuk berapa porsi?")
        self.porsi = n
        return self._jawab(f"Oke, takaran sekarang untuk {angka_ke_kata(int(n))} porsi.", {"tipe": "ubah_porsi", "porsi": n})

    def _atur_suara(self, s, t):
        w = set(t.split())
        if "maksimal" in w: return self._jawab("Oke, volume maksimal.", {"tipe": "volume", "arah": "maks"})
        if w & {"cepat", "percepat", "cepatkan", "cepetin"}:
            return self._jawab("Oke, aku bacakan lebih cepat.", {"tipe": "kecepatan", "arah": "naik"})
        if w & {"lambat", "perlambat", "lambatkan"} or (w & {"pelan", "pelankan"} and w & {"baca", "bacanya", "ngomong", "ngomongnya"}):
            return self._jawab("Oke, aku bacakan lebih pelan.", {"tipe": "kecepatan", "arah": "turun"})
        if w & {"pelan", "pelankan", "kecil", "kecilkan", "turun", "turunkan", "kurangi"}:
            return self._jawab("Oke, suaranya aku kecilkan.", {"tipe": "volume", "arah": "turun"})
        return self._jawab("Oke, suaranya aku keraskan.", {"tipe": "volume", "arah": "naik"})

    def _berhenti(self, s, t):
        return self._jawab("Oke.", {"tipe": "stop_bicara"})

    def _ke_beranda(self, s, t):
        return self._jawab("Oke, kembali ke beranda.", {"tipe": "buka_beranda"})

    def _buka_favorit(self, s, t):
        # resep lokal (6 resep pilihan) dari sesi lain ga ada di tabel sesi ini, dilewati
        ada = [i for i in self.favorit if i in self.resep.index]
        if not ada:
            return self._jawab("Daftar favoritmu masih kosong.", {"tipe": "buka_favorit", "id": []})
        nama = [self.resep.loc[i].judul for i in ada]
        return self._jawab("Resep favoritmu: " + ", ".join(nama) + ".", {"tipe": "buka_favorit", "id": ada})

    def _simpan_resep(self, s, t):
        if (j := self._butuh_resep(s)): return j
        if self.aktif not in self.favorit: self.favorit.append(self.aktif)
        return self._jawab(f"Resep {self._r().judul} sudah disimpan ke favorit.", {"tipe": "simpan_favorit", "id": self.aktif})

    def _bagikan_resep(self, s, t):
        if (j := self._butuh_resep(s)): return j
        r = self._r()
        return self._jawab(f"Oke, resep {r.judul} siap dibagikan.", {"tipe": "bagikan", "id": self.aktif, "url": r.url})

    def _putar_video(self, s, t):
        if s.get("makanan") and (rid := self.pencari.cari(s["makanan"])) and rid != self.aktif:
            self._pilih_resep(rid)   # sekalian buka resepnya biar bisa disimpan/dibagikan
        nama = s.get("makanan") or (self._r().judul if self.aktif else None)
        if not nama:
            self.menunggu = "makanan"
            return self._jawab("Video masakan apa?")
        return self._jawab(f"Oke, aku carikan video cara masak {nama}.", {"tipe": "putar_video", "kueri": f"resep {nama}"})

    def _lainnya(self, s, t):
        return self._jawab("Maaf, aku belum paham. Coba bilang misalnya carikan resep rendang, atau langkah berikutnya.")


# NLU sama TTS
class NLU:
    # load model_intent + model_slot dari NLU.ipynb
    def __init__(self, folder_nlu, dataset_csv, device=None):
        import torch
        from transformers import AutoTokenizer, AutoModelForSequenceClassification, AutoModelForTokenClassification
        self.torch = torch
        self.dev = device or ("cuda" if torch.cuda.is_available() else "cpu")
        self.ti = AutoTokenizer.from_pretrained(f"{folder_nlu}/model_intent")
        self.mi = AutoModelForSequenceClassification.from_pretrained(f"{folder_nlu}/model_intent").to(self.dev).eval()
        self.ts = AutoTokenizer.from_pretrained(f"{folder_nlu}/model_slot")
        self.ms = AutoModelForTokenClassification.from_pretrained(f"{folder_nlu}/model_slot").to(self.dev).eval()
        self.il = {int(k): v for k, v in self.mi.config.id2label.items()}
        data = pd.read_csv(dataset_csv).fillna("")
        self.sl = sorted({l for x in data.slots for l in x.split()})

    def prediksi(self, teks):
        torch = self.torch
        t = normalize(teks)
        if not t: return "lainnya", 1.0, []
        with torch.no_grad():
            p = self.mi(**self.ti(t, return_tensors="pt", truncation=True, max_length=32).to(self.dev)).logits[0].softmax(-1)
            words = t.split()
            enc = self.ts(words, is_split_into_words=True, return_tensors="pt", truncation=True, max_length=32)
            wid = enc.word_ids()
            out = self.ms(**enc.to(self.dev)).logits[0].argmax(-1).tolist()
        tags, prev = [], None
        for j, w in enumerate(wid):
            if w is not None and w != prev: tags.append(self.sl[out[j]])
            prev = w
        ent, cur = [], None
        for w, tg in zip(words, tags):
            if tg.startswith("B-"): ent.append([tg[2:], w]); cur = tg[2:]
            elif tg.startswith("I-") and cur == tg[2:]: ent[-1][1] += " " + w
            else: cur = None
        return self.il[int(p.argmax())], float(p.max()), [tuple(e) for e in ent]


class TTS:
    # MMS-TTS indo, jalan lokal
    def __init__(self, model="facebook/mms-tts-ind", device=None):
        import torch
        from transformers import VitsModel, AutoTokenizer
        self.torch = torch
        self.dev = device or ("cuda" if torch.cuda.is_available() else "cpu")
        self.tok = AutoTokenizer.from_pretrained(model)
        self.m = VitsModel.from_pretrained(model).to(self.dev).eval()
        self.sr = self.m.config.sampling_rate

    def kalimat(self, teks):
        return [k.strip() for k in re.split(r"(?<=[.?!])\s+", teks) if k.strip()]

    def bicara(self, teks):
        torch = self.torch; torch.manual_seed(0)
        with torch.no_grad():
            w = self.m(**self.tok(teks, return_tensors="pt").to(self.dev)).waveform[0]
        return w.float().cpu().numpy(), self.sr
