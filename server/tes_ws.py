# ngetes server tanpa app
#   python tes_ws.py                      -> ngobrol lewat ketikan (pesan "teks")
#   python tes_ws.py rekaman.wav          -> kirim file WAV per potongan 100 ms (mode tekan)
#   python tes_ws.py rekaman.wav --wake   -> sama, tapi mode wakeword (rekamannya harus ada "Hi Cook")
import asyncio, json, sys, time

import numpy as np
import websockets

URL = "ws://localhost:8000/ws"


def tampilkan(d):
    t = d["type"]
    if t == "parsial":
        print(f"  ...{d['teks']}")
    elif t == "final":
        print(f"  FINAL: {d['teks']!r}  [{d['intent']} {d['skor']}] {d['slots']}")
    elif t == "jawaban":
        print(f"  HiCook: {d['tampil']}\n  aksi  : {d['aksi']}\n  latensi: {d['latensi']}")
    else:
        print(" ", d)


async def ketik(url):
    async with websockets.connect(url) as ws:
        tampilkan(json.loads(await ws.recv()))
        while True:
            teks = await asyncio.to_thread(input, "\nKamu: ")
            if not teks.strip():
                break
            await ws.send(json.dumps({"type": "teks", "teks": teks}))
            while True:
                d = json.loads(await ws.recv())
                tampilkan(d)
                if d["type"] in ("jawaban", "error"):
                    break


async def kirim_wav(url, path, wake):
    import soundfile as sf
    from scipy.signal import resample_poly
    x, sr = sf.read(path, dtype="float32", always_2d=True)
    x = x.mean(axis=1)
    if sr != 16000:
        g = np.gcd(sr, 16000)
        x = resample_poly(x, 16000 // g, sr // g)
    x = np.concatenate([np.zeros(8000), x, np.zeros(16000)])     # jeda di awal & akhir
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes()
    async with websockets.connect(url) as ws:
        tampilkan(json.loads(await ws.recv()))
        await ws.send(json.dumps({"type": "mulai", "mode": "wakeword" if wake else "tekan"}))

        async def dengar():
            while True:
                d = json.loads(await ws.recv())
                tampilkan(d)
                if d["type"] in ("jawaban", "error") or (d["type"] == "final" and not d["teks"]):
                    return

        tugas = asyncio.create_task(dengar())
        t0 = time.perf_counter()
        for i in range(0, len(pcm), 3200):                       # 100 ms = 1600 sampel = 3200 byte
            if tugas.done():
                break
            await ws.send(pcm[i:i + 3200])
            await asyncio.sleep(max(0, t0 + (i // 3200 + 1) * 0.1 - time.perf_counter()))
        await asyncio.wait_for(tugas, 30)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    url = next((a.split("=", 1)[1] for a in sys.argv if a.startswith("--url=")), URL)
    if args:
        asyncio.run(kirim_wav(url, args[0], "--wake" in sys.argv))
    else:
        asyncio.run(ketik(url))
