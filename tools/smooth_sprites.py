"""Ubah sprite pixel lama menjadi versi halus resolusi 4x (gaya lukis lembut) — dipakai otomatis oleh
scenes/shared/Smooth.gd: setiap Sprite2D/TextureRect bertekstur res://art/sprites|bg|ui/... yang punya
padanan di res://art/smooth/... ditukar ke versi halus (skala 1/4, filter linear).
    python tools/smooth_sprites.py [berkas ...]
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC_DIRS = ["art/sprites", "art/bg"]
OUT = os.path.join(ROOT, "art", "smooth")
K = 4          # skala keluaran
UP = 8         # skala kerja


def smooth(im):
    a = np.asarray(im.convert("RGBA"), dtype=np.float32) / 255.0
    h, w = a.shape[:2]
    big = np.repeat(np.repeat(a, UP, 0), UP, 1)
    alpha = big[..., 3]
    # warna: premultiply → blur → unpremultiply (tepi tidak menghitam)
    pm = big[..., :3] * alpha[..., None]
    sig = UP * 0.42
    pmb = np.stack([ndimage.gaussian_filter(pm[..., i], sig) for i in range(3)], -1)
    ab = ndimage.gaussian_filter(alpha, sig)
    rgb = pmb / np.maximum(ab[..., None], 1e-4)
    # sedikit pertahankan detail asli (campur dengan versi blur ringan)
    pm2 = np.stack([ndimage.gaussian_filter(pm[..., i], UP * 0.2) for i in range(3)], -1)
    ab2 = ndimage.gaussian_filter(alpha, UP * 0.2)
    rgb2 = pm2 / np.maximum(ab2[..., None], 1e-4)
    rgb = rgb * 0.55 + rgb2 * 0.45
    # alfa: tepi bulat yang tegas (sigmoid di sekitar 0.5)
    na = np.clip((ab - 0.5) * 5.0 + 0.5, 0, 1)
    if alpha.min() > 0.99:
        na = np.ones_like(na)
    # tekstur kuas halus + cahaya dari atas
    rng = np.random.default_rng(w * 131 + h)
    n = ndimage.zoom(rng.random((h * UP // 24 + 3, w * UP // 24 + 3)).astype(np.float32), 24, order=3)[:h * UP, :w * UP]
    if n.shape != alpha.shape:
        n = np.pad(n, ((0, alpha.shape[0] - n.shape[0]), (0, alpha.shape[1] - n.shape[1])), mode="edge")
    rgb = rgb + (n[..., None] - 0.5) * 0.04
    yy = np.linspace(0.03, -0.03, h * UP, dtype=np.float32)[:, None, None]
    rgb = np.clip(rgb + yy, 0, 1)
    out = np.dstack([rgb, na])
    img = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
    return img.resize((w * K, h * K), Image.LANCZOS)


def run(paths):
    for p in paths:
        rel = os.path.relpath(p, os.path.join(ROOT, "art"))
        dst = os.path.join(OUT, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        im = Image.open(p)
        if im.width * im.height > 700 * 400 * 1.0 and "bg" not in rel:
            continue
        smooth(im).save(dst, optimize=True)
        print("halus", rel, im.size)


if __name__ == "__main__":
    if len(sys.argv) > 1:
        run(sys.argv[1:])
    else:
        ps = []
        for d in SRC_DIRS:
            for root, _, files in os.walk(os.path.join(ROOT, d)):
                ps += [os.path.join(root, f) for f in files if f.endswith(".png")]
        run(ps)
