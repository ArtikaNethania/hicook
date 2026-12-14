"""Normalisasi teks untuk Hi, Cook!

Aturan ini dipakai SAMA untuk: teks yang benar (ground truth), hasil Whisper,
dan masukan IndoBERT, supaya WER dan intent tidak salah hanya karena format.

Aturan: huruf kecil, tanpa tanda baca, tanda hubung jadi spasi,
angka jadi kata ("5 menit" -> "lima menit"), singkatan takaran dibuka.
"""
import re

_SATUAN = ["nol", "satu", "dua", "tiga", "empat", "lima", "enam", "tujuh",
           "delapan", "sembilan", "sepuluh", "sebelas"]
SINGKATAN = {"sdm": "sendok makan", "sdt": "sendok teh"}
PECAHAN = {"1/2": "setengah", "1/4": "seperempat", "3/4": "tiga perempat"}


def angka_ke_kata(n: int) -> str:
    if n < 12:
        return _SATUAN[n]
    if n < 20:
        return _SATUAN[n - 10] + " belas"
    if n < 100:
        p, s = divmod(n, 10)
        return _SATUAN[p] + " puluh" + (" " + _SATUAN[s] if s else "")
    if n < 200:
        return "seratus" + (" " + angka_ke_kata(n - 100) if n > 100 else "")
    if n < 1000:
        p, s = divmod(n, 100)
        return _SATUAN[p] + " ratus" + (" " + angka_ke_kata(s) if s else "")
    if n < 2000:
        return "seribu" + (" " + angka_ke_kata(n - 1000) if n > 1000 else "")
    if n < 1_000_000:
        p, s = divmod(n, 1000)
        return angka_ke_kata(p) + " ribu" + (" " + angka_ke_kata(s) if s else "")
    return " ".join(_SATUAN[int(c)] for c in str(n))


def normalize(teks) -> str:
    t = str(teks).lower()
    for k, v in PECAHAN.items():
        t = t.replace(k, f" {v} ")
    t = re.sub(r"(?<=\d)\.(?=\d{3}\b)", "", t)          # 1.000 -> 1000
    t = re.sub(r"(\d+),(\d+)", r"\1 koma \2", t)         # 1,5 -> 1 koma 5
    t = t.replace("-", " ")
    t = re.sub(r"\d+", lambda m: " " + angka_ke_kata(int(m.group())) + " ", t)
    t = re.sub(r"[^a-z\s]", " ", t)
    return " ".join(SINGKATAN.get(w, w) for w in t.split())


def potong_pengulangan(teks, n=3):
    """Potong halusinasi pengulangan: bila n kata pertama muncul lagi di dalam kalimat yang sama,
    buang bagian sejak kemunculan kedua. Hanya memakai hipotesis (tanpa melihat jawaban)."""
    t = str(teks).split()
    for j in range(n, len(t) - n + 1):
        if t[j:j + n] == t[:n]:
            return " ".join(t[:j])
    return " ".join(t)


def muat_kamus(path):
    """Baca CSV kamus koreksi (kolom: salah,benar). Frasa terpanjang diterapkan lebih dulu."""
    import csv
    pasangan = []
    with open(path, newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            a, b = normalize(r["salah"]), normalize(r["benar"])
            if a and a != b:
                pasangan.append((a, b))
    return sorted(set(pasangan), key=lambda x: -len(x[0]))


def terapkan_kamus(teks, kamus):
    """Ganti frasa salah -> benar pada teks yang sudah dinormalisasi (batas kata dijaga)."""
    t = " " + teks + " "
    for a, b in kamus:
        t = re.sub(rf"(?<=\s){re.escape(a)}(?=\s)", b, t)
    return " ".join(t.split())


_WAKE = re.compile(r"\b(?:hai|hi|hay|hei|hey|ai|ay|hae)\s*(?:kuk|kook|kuck|kuc|cuk|cook|kook|cuck|kuuk|kuke)\b")


def koreksi_wake(teks):
    """Whisper sering menulis "Hi Cook" sebagai "hai kuk" / "hi kook". Disatukan jadi "hi cook"."""
    return _WAKE.sub("hi cook", teks)


if __name__ == "__main__":
    for s in ["Pasang timer 5 menit.", "Tambahkan garam 2 sdt, gula 1 sdm!",
              "Cari resep Gado-gado", "Ubah jadi 4 porsi", "Tambah 45 detik",
              "Resep 1/2 ayam"]:
        print(f"{s!r} -> {normalize(s)!r}")
