# ngukur kecepatan IndoBERT (intent + slot) di laptop ini, tanpa server
#   python ukur_nlu.py
import statistics, time

import torch

import config
from dialog_manager import NLU

KALIMAT = ["carikan resep rendang", "bacakan bahannya", "oke mulai masak ya", "terus abis itu apa",
           "pasang timer lima menit", "aku mau masak nasi goreng dong", "timer sisa berapa",
           "buat empat porsi", "ulangi langkahnya", "simpan resep ini"]


def ukur(device, threads=None):
    if threads:
        torch.set_num_threads(threads)
    nlu = NLU(config.NLU_DIR, config.NLU_DIR / "dataset_intent_hicook_final.csv", device=device)
    for k in KALIMAT[:3]:
        nlu.prediksi(k)                                    # pemanasan
    waktu = []
    for _ in range(3):
        for k in KALIMAT:
            t = time.perf_counter()
            nlu.prediksi(k)
            waktu.append((time.perf_counter() - t) * 1000)
    waktu.sort()
    nama = f"{device}" + (f", {threads} thread" if threads else "")
    print(f"{nama:<16} median {statistics.median(waktu):6.0f} ms   p90 {waktu[int(len(waktu) * .9)]:6.0f} ms"
          f"   maks {waktu[-1]:6.0f} ms")
    del nlu


if __name__ == "__main__":
    print(f"torch {torch.__version__}, thread bawaan: {torch.get_num_threads()}\n")
    if torch.backends.mps.is_available():
        ukur("mps")
    ukur("cpu")
    ukur("cpu", 4)
    ukur("cpu", 2)
