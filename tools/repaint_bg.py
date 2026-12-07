"""Lukis ulang latar dalam ruangan lama (kelas, kamar, aula, ruang rapat, rumah) ke gaya lukis halus per palet.
Bahan: versi halus 4x dari tools/smooth_sprites.py. Proses: peta gradasi warna sesuai suasana (pagi/senja/malam),
pertahankan warna hangat lampu & jendela, pendar cahaya, tekstur kuas, vinyet. Hasil: art/painted/pal<N>/<nama>.png
(dipakai otomatis oleh autoload Smooth untuk scene dengan palet langit N).
    python tools/repaint_bg.py
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import painter as P  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
JOBS = {
    "classroom_bg": [1],
    "dorm_bg": [1, 3],
    "new_room_bg": [0, 3],
    "hall_bg": [1],
    "meeting_bg": [3],
    "house_bg": [0],
    "desk_night": [3],
}
RAMP = {
    0: ["#2E2342", "#6E5274", "#B98A9A", "#FFD4B4", "#FFF0DE"],
    1: ["#4A4466", "#8E83A8", "#C9B8D0", "#F4E4D8", "#FFF8EC"],
    3: ["#141230", "#2E2C5C", "#55528C", "#8E8CCC", "#D8DCFF"],
}
WARM = {0: "#FFC98A", 1: "#FFE2B0", 3: "#FFCF7E"}


def ramp(lum, stops):
    cols = np.array([P.hexc(c)[:3] for c in stops], dtype=np.float32)
    t = np.clip(lum, 0, 1) * (len(stops) - 1)
    i = np.clip(t.astype(int), 0, len(stops) - 2)
    f = (t - i)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def repaint(name, pal):
    from smooth_sprites import smooth
    src = os.path.join(ROOT, "art", "bg", name + ".png")
    a = np.asarray(Image.open(src).convert("RGBA"), dtype=np.float32) / 255.0
    rgb, alpha = a[..., :3], a[..., 3]
    lum = rgb @ np.array([0.3, 0.55, 0.15], dtype=np.float32)
    vis = alpha > 0.5
    lo, hi = (np.percentile(lum[vis], [1, 99.8]) if vis.any() else (0, 1))
    ln = np.clip((lum - lo) / max(hi - lo, 1e-3), 0, 1) ** 0.8
    mapped = ramp(ln * 0.85 + 0.1, RAMP[pal])
    sat = rgb.max(-1) - rgb.min(-1)
    keep = np.clip(sat * 2.0, 0, 0.6)[..., None]
    out = mapped * (1 - keep) + np.clip(rgb * 1.4 + 0.1, 0, 1) * keep
    flat = Image.fromarray((np.dstack([out, alpha]) * 255 + 0.5).astype(np.uint8), "RGBA")
    big = np.asarray(smooth(flat), dtype=np.float32) / 255.0
    h, w = big.shape[:2]
    # pendar di sekitar jendela (lubang transparan → langit) dan bidang terang (papan, layar)
    holes = ndimage.zoom((alpha < 0.5).astype(np.float32), 4, order=1)[:h, :w]
    bright = ndimage.zoom(np.clip((lum - 0.6) * 3, 0, 1), 4, order=1)[:h, :w]
    g = ndimage.gaussian_filter(np.maximum(holes * (alpha.mean() > 0.5), bright), w / 70.0)
    warm = P.hexc(WARM[pal])[:3]
    big[..., :3] = np.clip(big[..., :3] + g[..., None] * warm * 0.45, 0, 1)
    yy = np.linspace(0.05, -0.05, h, dtype=np.float32)[:, None]
    big[..., :3] = np.clip(big[..., :3] + yy[..., None], 0, 1)
    P.texturize(big, 0.025, seed=len(name) * 7 + pal, scale=40)
    if alpha.mean() > 0.9:
        P.vignette(big, 0.3, RAMP[pal][0])
    dst = os.path.join(ROOT, "art", "painted", "pal%d" % pal, name + ".png")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    P.save(big, dst)
    print("lukis ulang", name, "palet", pal)


if __name__ == "__main__":
    for n, pals in JOBS.items():
        for p in pals:
            repaint(n, p)
