# nyatet tiap giliran ngomong ke log/log_sesi.csv (+ rekamannya ke log/log_audio/)
# dipakai buat angka latency di laporan dan bahan analisis user testing
import csv, json, time
from datetime import datetime

import numpy as np

import config

KOLOM = ["waktu", "sesi", "peserta", "sumber", "teks_whisper", "intent", "skor", "slots",
         "tampil", "aksi", "wake_ms", "parsial_pertama_ms", "asr_ms", "nlu_ms", "dm_ms",
         "respons_ms", "tts_mulai_ms", "audio_file"]


def _siapkan():
    config.LOG_AUDIO.mkdir(parents=True, exist_ok=True)
    if not config.LOG_CSV.exists():
        with open(config.LOG_CSV, "w", newline="", encoding="utf-8") as f:
            csv.writer(f).writerow(KOLOM)


def simpan_audio(sesi, nomor, x):
    import soundfile as sf
    _siapkan()
    nama = f"{sesi}_{nomor:03d}.wav"
    sf.write(config.LOG_AUDIO / nama, np.asarray(x, np.float32), config.SR)
    return nama


def tulis(baris):
    _siapkan()
    b = dict(baris)
    b.setdefault("waktu", datetime.now().isoformat(timespec="seconds"))
    for k in ("slots", "aksi"):
        if k in b and not isinstance(b[k], str):
            b[k] = json.dumps(b[k], ensure_ascii=False, default=str)
    with open(config.LOG_CSV, "a", newline="", encoding="utf-8") as f:
        csv.DictWriter(f, KOLOM, extrasaction="ignore").writerow(b)


def ms(t0, t1=None):
    return round(((t1 or time.perf_counter()) - t0) * 1000)
