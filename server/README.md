# Server HiCook

Server lokal yang jalanin semua model (wake word, Whisper, IndoBERT, dialog manager) di laptop. App di HP nyambung lewat WiFi yang sama, jadi ga pakai API cloud sama sekali.

- WebSocket suara: `ws://<ip-laptop>:8000/ws`
- REST resep: `http://<ip-laptop>:8000/resep`
- Cek status: `http://<ip-laptop>:8000/status`

Format pesan dan daftar aksi ada di dokumen *HiCook Mobile App: Framework & Format Pesan App–Server*.

## Isi folder

| File | Isi |
|---|---|
| `main.py` | FastAPI: endpoint resep, bookmark, dan WebSocket `/ws` |
| `sesi.py` | Alur satu koneksi: wake word → dengar → parsial → final → NLU → dialog manager → jawaban |
| `model.py` | Pembungkus wake word, Whisper, NLU. Ada juga NLU ringan (kata kunci) buat ngetes tanpa IndoBERT |
| `catatan.py` | Nyatet tiap giliran ke `log/log_sesi.csv` dan rekamannya ke `log/log_audio/` |
| `config.py` | Lokasi file model dan pengaturan (potongan parsial, jeda diam, dll.) |
| `dialog_manager.py`, `text_norm.py` | Sama persis dengan yang di Drive (`Dataset HiCook/dialog` dan `skrip`) |
| `tes_ws.py` | Ngetes server tanpa app, lewat ketikan atau file WAV |

## File model dari Drive

Unduh dari folder Drive **Dataset HiCook**, terus taruh di `server/data/` dengan susunan ini. Folder `data/` ga ikut ke GitHub (udah ada di `.gitignore`).

```
server/data/
├── resep/resep_bersih.json
├── nlu/
│   ├── model_intent/
│   ├── model_slot/
│   └── dataset_intent_hicook_final.csv
├── realtime/whisper_ft_ct2/
├── wakeword_model/
│   ├── hicook_mlp.joblib
│   └── config.json
└── kamus_koreksi.csv
```

Yang belum diunduh bakal otomatis dimatiin. Contohnya kalau baru ada `resep_bersih.json`, server tetap nyala pakai NLU ringan dan mode ketik.

## Jalanin di Mac

```bash
cd server
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install openwakeword --no-deps
uvicorn main:app --host 0.0.0.0 --port 8000
```

Tiap buka terminal baru, cukup `cd server`, `source .venv/bin/activate`, terus `uvicorn ...` lagi.

Di Mac M1, Whisper jalan di CPU (`int8`) dan IndoBERT di GPU Apple (`mps`). Transkrip parsial dikirim tiap 1 detik. Kalau laptopnya pakai GPU NVIDIA, bisa lebih cepat:

```bash
HICOOK_WHISPER_DEVICE=cuda HICOOK_WHISPER_COMPUTE=float16 HICOOK_POTONGAN=0.5 uvicorn main:app --host 0.0.0.0 --port 8000
```

Matiin model tertentu: `HICOOK_ASR=0`, `HICOOK_NLU=0`, `HICOOK_WAKEWORD=0`.

## Ngetes tanpa app

Di terminal kedua (server tetap jalan di terminal pertama):

```bash
source .venv/bin/activate
python tes_ws.py                  # ngobrol lewat ketikan
python tes_ws.py rekaman.wav      # kirim file WAV per 100 ms, kayak dari HP
python tes_ws.py rekaman.wav --wake
```

Rekaman tes bisa pakai file dari `data_siap/wav/` di Drive.

## Nyambung dari HP

1. Laptop dan HP harus di WiFi yang sama
2. Cek IP laptop: `ipconfig getifaddr en0` (Mac)
3. Masukin `IP:8000` di layar Pengaturan app
4. Kalau ga nyambung, cek firewall Mac (System Settings → Network → Firewall) dan izinkan Python
