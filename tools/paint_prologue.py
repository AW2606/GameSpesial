"""Lukis ulang buku catatan terbuka & lampu meja di prolog.

Buku lama tampak seperti dua lembar kertas terpisah dengan celah hitam ("folder rusak").
Versi ini satu buku terbuka: sampul di belakang, tumpukan tepi kertas, halaman melengkung ke punggung buku,
bayangan lipatan di tengah, garis-garis buku tulis, margin merah.

Ukuran dunia tetap 380x210 (Kuning berjalan di dasar halaman, lantai y=255 di scene), jadi:
  art/smooth/sprites/notebook_spread.png  1520x840  (4x, dipakai otomatis oleh autoload Smooth)
  art/sprites/notebook_spread.png          380x210  (versi dasar)
  art/painted/items/desk_lamp_hd.png       160x224  (dipakai Prologue dengan skala 0.25 → 40x56 dunia)
Setelah menjalankan ini, jalankan juga tools/make_mobile_art.py.
    python tools/paint_prologue.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
W, H = 380, 210          # satuan dunia
SS = 8                   # piksel per satuan saat melukis (lalu diperkecil ke 4)
SPINE = 190.0
PAGE_OUT = 9.0           # tepi luar halaman (kiri) / 380-9 (kanan)


def top_edge(t):
    """t = 0 di punggung buku, 1 di tepi luar. Halaman melengkung turun ke lipatan."""
    return 5.0 + 8.0 * np.exp(-t * 5.0) - 1.2 * np.sin(np.clip(t, 0, 1) * math.pi) * 0.6


def bottom_edge(t):
    return 193.0 + 4.0 * np.exp(-t * 5.0) + 0.8 * np.sin(np.clip(t, 0, 1) * math.pi)


def smoothstep(a, b, x):
    k = np.clip((x - a) / (b - a), 0.0, 1.0)
    return k * k * (3 - 2 * k)


def notebook():
    w, h = W * SS, H * SS
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    X = (xs + 0.5) / SS
    Y = (ys + 0.5) / SS
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)
    rng = np.random.default_rng(7)

    def over(col, a):
        nonlocal rgb, alpha
        a = np.clip(a, 0, 1)[..., None]
        rgb = rgb * (1 - a) + np.asarray(col, np.float32) * a
        alpha[:] = alpha + a[..., 0] * (1 - alpha)

    # bayangan lembut di meja
    sh = np.clip(1 - np.abs(X - W / 2) / (W / 2 + 4), 0, 1) ** 0.4
    sh *= np.exp(-((Y - 203) / 6.0) ** 2)
    over((10, 8, 22), sh * 0.55)

    # sampul belakang (sedikit lebih besar dari halaman), sudut membulat
    cx0, cx1, cy0, cy1, r = 2.0, W - 2.0, 9.0, 203.0, 5.0
    dx = np.maximum(np.maximum(cx0 + r - X, X - (cx1 - r)), 0)
    dy = np.maximum(np.maximum(cy0 + r - Y, Y - (cy1 - r)), 0)
    cover = smoothstep(0.6, -0.6, np.sqrt(dx * dx + dy * dy) - r)
    cover_col = np.stack([0 * X + 58, 0 * X + 52, 0 * X + 92], -1)
    cover_col *= (0.85 + 0.15 * (1 - Y / H))[..., None]
    a = cover[..., None]
    rgb = rgb * (1 - a) + cover_col * a
    alpha = alpha + cover * (1 - alpha)

    # tumpukan tepi kertas (tebal buku) lalu halaman paling atas
    for layer in (3, 2, 1, 0):
        off = layer * 1.15
        for side in (-1, 1):
            if side < 0:
                t = (SPINE - X) / (SPINE - PAGE_OUT)
                inside_x = (X >= PAGE_OUT - off) & (X <= SPINE)
            else:
                t = (X - SPINE) / (SPINE - PAGE_OUT)
                inside_x = (X >= SPINE) & (X <= W - PAGE_OUT + off)
            t = np.clip(t, 0, 1.2)
            top = top_edge(t) + off * 0.35
            bot = bottom_edge(t) + off
            # tepi anti-alias
            m = smoothstep(-0.5, 0.5, Y - top) * smoothstep(0.5, -0.5, Y - bot)
            if side < 0:
                m *= smoothstep(-0.5, 0.5, X - (PAGE_OUT - off))
            else:
                m *= smoothstep(0.5, -0.5, X - (W - PAGE_OUT + off))
            m *= inside_x
            if layer > 0:
                shade = 0.80 - layer * 0.06
                over((226 * shade, 214 * shade, 196 * shade), m)
                continue
            # kertas: krem hangat, cahaya lampu dari kiri, gelap di lipatan
            base = np.stack([0 * X + 247, 0 * X + 240, 0 * X + 224], -1)
            light = 1.0 - 0.10 * (X / W) - 0.05 * (Y / H)
            gutter = 1.0 - 0.42 * np.exp(-t * 11.0) - 0.10 * np.exp(-t * 3.0)
            edge = 1.0 - 0.06 * smoothstep(0.85, 1.05, t)
            grain = 1.0 + (rng.random(X.shape, dtype=np.float32) - 0.5) * 0.035
            col = base * (light * gutter * edge * grain)[..., None]
            # garis buku tulis mengikuti lengkung halaman
            v = (Y - top) / np.maximum(bot - top, 1)
            row = v * 12.0
            frac = np.abs(row - np.round(row))
            lines = smoothstep(0.045, 0.0, frac) * (row > 1.2) * (row < 11.6)
            lines *= smoothstep(0.02, 0.12, t) * smoothstep(1.02, 0.95, t)
            col = col * (1 - lines[..., None] * 0.38) + np.array([120, 136, 196], np.float32) * lines[..., None] * 0.38
            if side < 0:
                mx = PAGE_OUT + 17.0
                margin = smoothstep(0.35, 0.0, np.abs(X - mx)) * (Y > top + 2) * (Y < bot - 2)
                col = col * (1 - margin[..., None] * 0.45) + np.array([214, 120, 130], np.float32) * margin[..., None] * 0.45
            a = m[..., None]
            rgb = rgb * (1 - a) + col * a
            alpha = alpha + m * (1 - alpha)

    # lipatan punggung buku: garis gelap tipis + kilau di kanannya
    crease = np.exp(-((X - SPINE) / 0.55) ** 2) * (Y > top_edge(0) - 1) * (Y < bottom_edge(0) + 1)
    rgb = rgb * (1 - crease[..., None] * 0.55)
    glint = np.exp(-((X - SPINE - 1.6) / 0.7) ** 2) * (Y > 14) * (Y < 190)
    rgb = rgb + glint[..., None] * 10

    img = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    im = Image.fromarray(img, "RGBA")
    big = im.resize((W * 4, H * 4), Image.LANCZOS)
    big.save(os.path.join(ROOT, "art/smooth/sprites/notebook_spread.png"))
    im.resize((W, H), Image.LANCZOS).save(os.path.join(ROOT, "art/sprites/notebook_spread.png"))
    print("tulis notebook_spread")


def lamp():
    # 40x56 satuan, dilukis 16 px/satuan lalu diperkecil ke 4 px/satuan
    S = 16
    w, h = 40 * S, 56 * S
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    X = (xs + 0.5) / S
    Y = (ys + 0.5) / S
    rgb = np.zeros((h, w, 3), np.float32)
    alpha = np.zeros((h, w), np.float32)

    def over(col, m):
        nonlocal rgb, alpha
        m = np.clip(m, 0, 1)
        col = np.asarray(col, np.float32)
        if col.ndim == 1:
            col = col[None, None, :]
        rgb = rgb * (1 - m[..., None]) + col * m[..., None]
        alpha = alpha + m * (1 - alpha)

    def seg(ax, ay, bx, by, r):
        px, py = X - ax, Y - ay
        vx, vy = bx - ax, by - ay
        k = np.clip((px * vx + py * vy) / (vx * vx + vy * vy), 0, 1)
        d = np.hypot(px - vx * k, py - vy * k)
        return smoothstep(0.35, -0.35, d - r)

    metal = (64, 60, 92)
    metal_l = (108, 102, 140)
    # alas
    base = smoothstep(0.4, -0.4, np.hypot((X - 13) / 9.0, (Y - 53.2) / 2.2) - 1)
    over(metal, base)
    over(metal_l, base * smoothstep(0.3, -0.3, Y - 52.4) * 0.6)
    # lengan dua ruas + sendi
    over(metal, seg(13, 52, 8, 30, 1.1))
    over(metal, seg(8, 30, 22, 14, 1.0))
    over(metal_l, seg(8.4, 30, 21.6, 14.4, 0.35) * 0.7)
    for jx, jy in ((8, 30), (13, 51.5)):
        over(metal_l, smoothstep(0.3, -0.3, np.hypot(X - jx, Y - jy) - 1.6))
    # kap lampu: kerucut miring mengarah ke kanan-bawah (ke buku)
    ang = math.radians(38)
    cx, cy = 26.0, 16.5
    u = (X - cx) * math.cos(ang) + (Y - cy) * math.sin(ang)       # sepanjang sumbu kap
    v = -(X - cx) * math.sin(ang) + (Y - cy) * math.cos(ang)
    half = 2.2 + (u + 6.0) * 0.55
    shade = (u > -6) & (u < 6)
    shade_m = smoothstep(0.4, -0.4, np.abs(v) - half) * smoothstep(-0.4, 0.4, u + 6) * smoothstep(0.4, -0.4, u - 6)
    shade_col = np.stack([0 * X + 92, 0 * X + 84, 0 * X + 128], -1) * (0.8 + 0.35 * np.clip(-v / 8.0, -1, 1))[..., None]
    over(shade_col, shade_m * shade)
    # bibir kap bersinar (cahaya hangat)
    rim = smoothstep(0.9, 0.0, np.abs(u - 5.6)) * smoothstep(0.4, -0.4, np.abs(v) - half)
    over((255, 226, 160), rim)
    bulb = smoothstep(0.4, -0.4, np.hypot(X - (cx + 6.6 * math.cos(ang)), Y - (cy + 6.6 * math.sin(ang))) - 1.6)
    over((255, 244, 214), bulb)

    img = np.dstack([np.clip(rgb, 0, 255), np.clip(alpha * 255, 0, 255)]).astype(np.uint8)
    im = Image.fromarray(img, "RGBA").resize((160, 224), Image.LANCZOS)
    im.save(os.path.join(ROOT, "art/painted/items/desk_lamp_hd.png"))
    print("tulis desk_lamp_hd")


if __name__ == "__main__":
    notebook()
    lamp()
