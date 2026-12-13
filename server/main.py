# server hicook: jalanin dari folder server/ pakai
#   uvicorn main:app --host 0.0.0.0 --port 8000
# app (HP) nyambung ke ws://<ip-laptop>:8000/ws, data resep lewat http://<ip-laptop>:8000/resep
# thread yang nganggur langsung tidur, biar Whisper & IndoBERT ga rebutan CPU
# (harus diset sebelum torch / ctranslate2 diimport)
import os
os.environ.setdefault("OMP_WAIT_POLICY", "PASSIVE")
os.environ.setdefault("KMP_BLOCKTIME", "0")
# numpy/scikit-learn (dipakai wake word) cukup 1 thread, kalau ga thread BLAS-nya ikut rebutan CPU
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
os.environ.setdefault("VECLIB_MAXIMUM_THREADS", "1")

import asyncio, json, re
from contextlib import asynccontextmanager

import pandas as pd
from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware

import config
import model
from dialog_manager import DialogManager, PencariResep, PORSI_DASAR, skala_bahan
from sesi import Sesi, _THREAD

M = {}            # model yang dimuat sekali
STATUS = {}       # catatan model buat /status
RESEP = None      # DataFrame semua resep
PENCARI = None
FAVORIT = []      # bookmark, dipakai bareng sama dialog manager (suara) dan tombol (REST)


def muat_resep():
    if not config.RESEP_JSON.exists():
        raise SystemExit(f"resep_bersih.json belum ada di {config.RESEP_JSON}. Unduh dulu dari Drive ya.")
    r = pd.read_json(config.RESEP_JSON)
    kurang = {"id", "judul", "judul_norm", "kategori", "loves", "bahan", "langkah"} - set(r.columns)
    if kurang:
        raise SystemExit(f"resep_bersih.json kurang kolom {sorted(kurang)}. Pakai file dari Drive (Dataset HiCook/resep).")
    if "url" not in r.columns:
        r["url"] = ""
    return r


class DMBersama(DialogManager):
    # dialog manager per koneksi, tapi daftar favoritnya sama dengan yang di REST
    def reset(self):
        super().reset()
        self.favorit = FAVORIT


@asynccontextmanager
async def lifespan(app):
    global RESEP, PENCARI
    RESEP = muat_resep()
    PENCARI = PencariResep(RESEP)
    m, catatan = await asyncio.get_running_loop().run_in_executor(_THREAD["nlu"], model.muat_semua)
    M.update(m)
    STATUS.update(catatan, resep=len(RESEP))
    print("HiCook server siap:", json.dumps(STATUS, ensure_ascii=False))
    yield


app = FastAPI(title="HiCook", lifespan=lifespan)
# app versi web (flutter run -d chrome) jalan di port lain, jadi perlu izin CORS. server cuma di jaringan lokal
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.get("/status")
def status():
    return {"ok": True, **STATUS}


# ---------- resep ----------
def _ringkas(r):
    return {"id": r.id, "judul": r.judul, "kategori": r.kategori, "loves": int(r.loves),
            "jumlah_bahan": len(r.bahan), "jumlah_langkah": len(r.langkah)}


@app.get("/resep/rekomendasi")
def rekomendasi(n: int = 6):
    top = RESEP.sort_values("loves", ascending=False).head(n)
    return [_ringkas(r) for r in top.itertuples()]


@app.get("/resep")
def cari(q: str = "", kategori: str = "", n: int = 20):
    r = RESEP
    if kategori:
        r = r[r.kategori == kategori]
    if q:
        kata = PencariResep.bersihkan(q).split()
        cocok = r[r.judul_norm.apply(lambda j: all(re.search(rf"\b{re.escape(k)}", j) for k in kata))]
        if cocok.empty:
            # pencarian toleran yang sama kayak dialog manager (typo, salah dengar)
            rid = PENCARI.toleran(" ".join(kata))
            cocok = r[r.id == rid] if rid else cocok
        r = cocok
    return [_ringkas(x) for x in r.sort_values("loves", ascending=False).head(n).itertuples()]


@app.get("/resep/{rid}")
def detail(rid: str, porsi: int = PORSI_DASAR):
    hit = RESEP[RESEP.id == rid]
    if hit.empty:
        raise HTTPException(404, "resep nggak ketemu")
    r = hit.iloc[0]
    f = porsi / PORSI_DASAR
    return {"id": r.id, "judul": r.judul, "kategori": r.kategori, "loves": int(r.loves), "porsi": porsi,
            "bahan": [skala_bahan(b, f) for b in r.bahan], "langkah": list(r.langkah), "url": r.url,
            "favorit": r.id in FAVORIT}


@app.get("/resep-banyak")
def banyak(id: str = ""):
    # beberapa resep sekaligus (dipakai layar hasil suara), contoh /resep-banyak?id=R1,R2,R3
    ids = [i for i in id.split(",") if i]
    r = RESEP[RESEP.id.isin(ids)].set_index("id")
    return [_ringkas(r.loc[i].rename(i).to_frame().T.reset_index(names="id").iloc[0]) for i in ids if i in r.index]


# ---------- bookmark ----------
@app.get("/favorit")
def daftar_favorit():
    urut = {rid: i for i, rid in enumerate(FAVORIT)}
    r = RESEP[RESEP.id.isin(urut)].copy()
    r["_urut"] = r.id.map(urut)
    return [_ringkas(x) for x in r.sort_values("_urut").itertuples()]


@app.post("/favorit/{rid}")
def tambah_favorit(rid: str):
    if rid not in set(RESEP.id):
        raise HTTPException(404, "resep nggak ketemu")
    if rid not in FAVORIT:
        FAVORIT.append(rid)
    return {"ok": True, "favorit": FAVORIT}


@app.delete("/favorit/{rid}")
def hapus_favorit(rid: str):
    if rid in FAVORIT:
        FAVORIT.remove(rid)
    return {"ok": True, "favorit": FAVORIT}


# ---------- suara ----------
@app.websocket("/ws")
async def ws(websocket: WebSocket, peserta: str = ""):
    # peserta: kode user testing (P1-P5), dikirim app lewat ws://.../ws?peserta=P1
    await websocket.accept()
    s = Sesi(websocket, M, DMBersama(RESEP), peserta=peserta)
    await s.kirim(type="siap", sesi=s.id, **STATUS)

    # pesan dari app ditampung dulu di antrean. kalau Whisper lagi lambat (laptop yang CPU-nya pelan),
    # app tetap "kebaca" sama server, jadi koneksi ga diputus karena dikira macet (ping timeout)
    antrean = asyncio.Queue()

    async def terima():
        try:
            while True:
                pesan = await websocket.receive()
                await antrean.put(pesan)
                if pesan.get("type") == "websocket.disconnect":
                    return
        except (WebSocketDisconnect, RuntimeError):
            await antrean.put({"type": "websocket.disconnect"})

    penerima = asyncio.create_task(terima())
    tertunda = None
    try:
        while True:
            pesan, tertunda = tertunda or await antrean.get(), None
            if pesan.get("type") == "websocket.disconnect":
                break
            if pesan.get("bytes") is not None:
                # potongan audio yang udah numpuk diproses sekaligus, biar ga makin ketinggalan
                potongan = [pesan["bytes"]]
                while not antrean.empty():
                    p = antrean.get_nowait()
                    if p.get("bytes") is None:
                        tertunda = p
                        break
                    potongan.append(p["bytes"])
                await s.audio(b"".join(potongan))
            elif pesan.get("text"):
                try:
                    d = json.loads(pesan["text"])
                except json.JSONDecodeError:
                    await s.kirim(type="error", pesan="pesan bukan JSON")
                    continue
                await s.pesan_json(d)
    except WebSocketDisconnect:
        pass
    finally:
        penerima.cancel()
        s.tutup()
