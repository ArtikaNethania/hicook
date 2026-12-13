# pengaturan server hicook
# semua file model ditaruh di folder data/ (diunduh dari Drive "Dataset HiCook", ga ikut ke GitHub)
import os
from pathlib import Path

ROOT = Path(__file__).parent
DATA = Path(os.getenv("HICOOK_DATA", ROOT / "data"))

RESEP_JSON = DATA / "resep" / "resep_bersih.json"
NLU_DIR = DATA / "nlu"                      # isi: model_intent/, model_slot/, dataset_intent_hicook_final.csv
WHISPER_DIR = DATA / "realtime" / "whisper_ft_ct2"
WAKEWORD_DIR = DATA / "wakeword_model"      # isi: hicook_mlp.joblib, config.json
KAMUS_CSV = DATA / "kamus_koreksi.csv"

LOG_DIR = ROOT / "log"
LOG_CSV = LOG_DIR / "log_sesi.csv"
LOG_AUDIO = LOG_DIR / "log_audio"

# matiin model yang belum diunduh / belum mau dipakai, contoh: HICOOK_ASR=0 uvicorn main:app
PAKAI_ASR = os.getenv("HICOOK_ASR", "1") == "1"
PAKAI_NLU = os.getenv("HICOOK_NLU", "1") == "1"
PAKAI_WAKEWORD = os.getenv("HICOOK_WAKEWORD", "1") == "1"

# whisper di mac M1 jalan di CPU, int8 paling cepat
WHISPER_DEVICE = os.getenv("HICOOK_WHISPER_DEVICE", "cpu")
WHISPER_COMPUTE = os.getenv("HICOOK_WHISPER_COMPUTE", "int8")
WHISPER_THREADS = int(os.getenv("HICOOK_WHISPER_THREADS", "4"))   # M1 punya 4 core performa
NLU_THREADS = int(os.getenv("HICOOK_NLU_THREADS", "2"))

SR = 16000
POTONGAN_PARSIAL = float(os.getenv("HICOOK_POTONGAN", "1.0"))  # detik antar transkrip parsial (GPU bisa 0.5)
DIAM_AKHIR = 0.6          # diam segini setelah ngomong = selesai
MAKS_UCAPAN = 12.0        # paling lama satu ucapan (detik)
TUNGGU_BICARA = 5.0       # habis wake / tombol, kalau 5 detik ga ngomong apa-apa, berhenti dengar
