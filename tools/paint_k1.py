"""Latar lukis K1 · Kampus pagi (gerbang ITERA → jalan kampus → asrama TB2).

Dunia logis 2600x360 (lihat scenes/memory_1/Campus.tscn), dilukis 2x.
Lapisan (scroll_scale): sky 0 · clouds 0.08 · far 0.22 · mid 0.5 · ground 1.0 · front 1.2
    python tools/paint_k1.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import painter as P  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "painted", "k1")
WORLD_W = 2600
VIEW_W = 640
S = 2   # skala lukisan


def layer_w(scroll):
    return int((VIEW_W + (WORLD_W - VIEW_W) * scroll) * S)


SKY = [(0.0, "#7FA6DE"), (0.45, "#B9C8EC"), (0.72, "#F4CDBF"), (0.9, "#FFE2BE"), (1.0, "#FFEFD2")]
HAZE = "#E9D8E4"
GROUND_Y = 300 * S          # permukaan tanah dunia


def sky_layer():
    c = P.sky(VIEW_W * S, 360 * S, SKY, sun=(260, 470, 520, "#FFE7B0"), seed=1)
    rays = P.light_rays(VIEW_W * S, 360 * S, (230, 420), 7, "#FFF1D6", alpha=0.10, seed=2, spread=1.2)
    P.over(c, rays)
    return c


def seamless_x(img, k):
    """Sambung mulus kiri-kanan untuk lapisan yang diulang (repeat): k piksel terakhir
    di-crossfade ke k piksel pertama lalu dibuang. Tanpa ini sambungan awan tampak sebagai garis tegak."""
    import numpy as np
    from PIL import Image
    a = np.asarray(img.convert("RGBA"), dtype=np.float32)
    w = a.shape[1]
    t = (np.arange(k, dtype=np.float32) / k)[None, :, None]
    a[:, :k] = a[:, w - k:] * (1 - t) + a[:, :k] * t
    return Image.fromarray(np.clip(a[:, : w - k], 0, 255).astype(np.uint8), "RGBA")


def clouds_layer():
    w = layer_w(0.08)
    c = P.clouds(w, 360 * S, 9, (60, 330), (240, 520), "#FFF6EE", "#C9B5D8", seed=3, alpha=0.8)
    c2 = P.clouds(w, 360 * S, 6, (300, 470), (160, 320), "#FFE9DA", "#D9B9C8", seed=4, alpha=0.55)
    P.over(c, c2)
    return seamless_x(c, 160 * S)


def far_layer():
    w = layer_w(0.22)
    h = 360 * S
    c = P.canvas(w, h)
    # bukit jauh bergelombang
    xs = np.arange(w, dtype=np.float32)
    ridge = 470 + 40 * np.sin(xs / 310.0) + 22 * np.sin(xs / 97.0 + 1.3)
    yy = np.arange(h, dtype=np.float32)[:, None]
    m = np.clip((yy - ridge[None, :]) * 0.6, 0, 1)
    P.paint(c, m, lambda y, x: np.stack([np.full_like(y, 0.62), np.full_like(y, 0.62), np.full_like(y, 0.78)], -1) * (1 - (y - 440) / 600)[..., None] + 0.12)
    # siluet gedung kampus jauh
    rng = np.random.default_rng(5)
    x = 40
    while x < w - 60:
        bw = int(rng.uniform(90, 220))
        bh = int(rng.uniform(80, 200))
        b = P.building(bw, bh, "#9C9CC0", "#D8C3D3", "#FFE2B0", seed=int(x), floors=max(2, bh // 50), windows_lit=0.15)
        P.over(c, b, x, 560 - bh + int(rng.uniform(-10, 10)))
        x += bw + int(rng.uniform(40, 200))
    P.haze(c, HAZE, 0.45)
    return c


def mid_layer():
    w = layer_w(0.5)
    h = 360 * S
    c = P.canvas(w, h)
    rng = np.random.default_rng(8)
    # barisan pohon tengah (hijau kebiruan, sisi kiri terkena cahaya pagi)
    x = -60
    while x < w:
        tw = int(rng.uniform(150, 260))
        th = int(tw * rng.uniform(1.2, 1.6))
        t = P.tree(tw, th, int(x) + 11, "#3E5E6E", "#9DC3A7", light_dir=(-0.8, -0.6), trunk="#3B3648")
        P.over(c, t, x, 600 - th)
        x += int(tw * rng.uniform(0.45, 0.8))
    # semak bawah
    bl = [(i * 37.0 + rng.uniform(-10, 10), 600 + rng.uniform(-8, 8), rng.uniform(30, 55)) for i in range(int(w / 37) + 2)]
    m = P.blob_cluster(w, h, bl, blur=2)
    P.paint(c, P.rough_edge(m, 9), lambda y, x: np.stack([np.full_like(y, 0.30), np.full_like(y, 0.45), np.full_like(y, 0.46)], -1))
    P.haze(c, HAZE, 0.18)
    P.vertical_fog(c, "#F1E2E6", 520, 640, 0.35)
    return c


def slab(w, h, top, bottom, edge="#FFF1DC", seed=0):
    """Balok batu/beton lukis: gradasi + tekstur + tepi atas terang + sisi kiri terkena cahaya."""
    c = P.canvas(w, h)
    rgb = P.gradient_v(h, w, [(0, top), (1, bottom)])
    rgb += (P.value_noise(w, h, 8, seed, 3)[..., None] - 0.5) * 0.06
    xx = np.linspace(0, 1, w, dtype=np.float32)[None, :, None]
    rgb = rgb + np.clip(0.18 - xx, 0, 1) * 0.6 * (P.hexc(edge)[:3] - rgb)
    c[..., :3] = rgb
    c[..., 3] = 1
    c[:3, :, :3] = P.hexc(edge)[:3]
    return c


def gate(c, x0):
    """Gerbang kampus: dua pilar batu, balok atas dengan papan nama, pagar rendah di kiri-kanan."""
    from PIL import Image, ImageDraw, ImageFont
    pw, ph = 66, 270
    for px in (x0, x0 + 540):
        P.over(c, slab(pw, ph, "#B7A9BE", "#6E6384", seed=px), px, GROUND_Y - ph)
        P.over(c, slab(pw + 16, 18, "#D9CCD6", "#8E809E", seed=px + 1), px - 8, GROUND_Y - ph - 12)
    beam = slab(680, 64, "#8E7FA3", "#5A5076", seed=x0 + 3)
    P.over(c, beam, x0 - 40, GROUND_Y - ph - 58)
    plate = P.canvas(500, 36, P.hexc("#F7EEDC"))
    im = Image.new("RGBA", (500, 36), (0, 0, 0, 0))
    font = ImageFont.truetype(os.path.join(ROOT, "fonts", "Nunito-Variable.ttf"), 22)
    d = ImageDraw.Draw(im)
    text = "INSTITUT TEKNOLOGI SUMATERA"
    tw = d.textlength(text, font=font)
    d.text(((500 - tw) / 2, 4), text, font=font, fill=(60, 52, 86, 255))
    P.over(plate, np.asarray(im, dtype=np.float32) / 255.0)
    P.over(c, plate, x0 + 50, GROUND_Y - ph - 44)
    # pagar rendah
    for side in (x0 - 360, x0 + 606):
        P.over(c, slab(360, 46, "#A898B4", "#6A5F80", seed=side), side, GROUND_Y - 46)
        for k in range(0, 360, 40):
            P.over(c, P.canvas(6, 60, P.hexc("#4E4668")), side + k + 14, GROUND_Y - 106)
        P.over(c, P.canvas(360, 5, P.hexc("#4E4668")), side, GROUND_Y - 104)


def ground_layer():
    w = WORLD_W * S
    h = 360 * S
    c = P.canvas(w, h)
    rng = np.random.default_rng(12)
    # pohon dekat di belakang jalan
    for x in list(range(900, 2300, 260)) + [120, 2500, 3900, 4400, 4800]:
        tw = int(rng.uniform(220, 320))
        th = int(tw * rng.uniform(1.4, 1.7))
        t = P.tree(tw, th, x, "#2F4A5A", "#B7D39E", light_dir=(-0.9, -0.5), trunk="#2E2A3C")
        P.over(c, t, int(x + rng.uniform(-40, 40)), GROUND_Y - th + 10)
    # gedung asrama TB2 (empat lantai, krem hangat, jendela menyala)
    side = slab(90, 400, "#8C7C8C", "#5C5068", seed=21)
    P.over(c, side, 5070, GROUND_Y - 400)
    tb2 = P.building(560, 400, "#D8C6BC", "#FFE6CC", "#FFD9A0", seed=22, floors=4, roof="#6E5E78", windows_lit=0.35)
    P.over(c, tb2, 4520, GROUND_Y - 400)
    P.over(c, slab(600, 22, "#9A879C", "#6E5E78", seed=23), 4500, GROUND_Y - 418)
    # kanopi & pintu masuk TB2 yang hangat
    P.over(c, slab(150, 16, "#F2E2D6", "#9A879C", seed=24), 4720, GROUND_Y - 130)
    door = P.canvas(84, 112, P.hexc("#4B3E56"))
    door[8:, 8:-8, :3] = P.hexc("#FFD9A0")[:3] * 0.92
    door[8:, 41:43, :3] = P.hexc("#4B3E56")[:3]
    P.over(c, door, 4753, GROUND_Y - 112)
    glow = P.radial(260, 400, 200, 200, 190) ** 2
    gl = P.canvas(400, 260)
    gl[..., :3] = P.hexc("#FFD9A0")[:3]
    gl[..., 3] = glow * 0.35
    P.over(c, gl, 4595, GROUND_Y - 200)
    # papan nama gedung
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new("RGBA", (120, 44), (247, 238, 220, 255))
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(os.path.join(ROOT, "fonts", "Nunito-Variable.ttf"), 30)
    d.text((22, 2), "TB2", font=font, fill=(60, 52, 86, 255))
    P.over(c, np.asarray(im, dtype=np.float32) / 255.0, 4735, GROUND_Y - 186)
    gate(c, 340)
    # jalan / tanah
    g = P.soft_ground(w, h - GROUND_Y, "#A497B8", "#5A5274", "#FFEBD6", seed=13, edge_px=8)
    P.over(c, g, 0, GROUND_Y)
    # sambungan paving halus
    for x in range(0, w, 110):
        P.over(c, P.canvas(2, 26, P.hexc("#7D7298", 0.45)), x, GROUND_Y + 8)
    P.over(c, P.canvas(w, 2, P.hexc("#7D7298", 0.35)), 0, GROUND_Y + 34)
    # rumput tepi di belakang jalan
    gs = P.grass_strip(w, 40, "#4C6B62", "#C6DDA0", seed=14, density=0.9, height_px=18)
    P.over(c, gs, 0, GROUND_Y - 36)
    return c


def front_layer():
    w = layer_w(1.2)
    h = 360 * S
    c = P.canvas(w, h)
    rng = np.random.default_rng(15)
    g = P.grass_strip(w, 90, "#2E3A48", "#9DB88E", seed=16, density=0.45, height_px=38)
    P.over(c, g, 0, h - 90)
    # bunga-bunga liar kecil di rumput depan
    for _ in range(int(w / 40)):
        x, y = rng.uniform(0, w), h - rng.uniform(10, 50)
        col = P.hexc(["#FFF4E0", "#F7C6D0", "#FFE08A"][rng.integers(0, 3)])
        r = rng.uniform(2.5, 4.5)
        m = P.radial(int(r * 2 + 2), int(r * 2 + 2), r + 1, r + 1, r) ** 0.4
        lay = P.canvas(m.shape[1], m.shape[0])
        lay[..., :3] = col[:3]
        lay[..., 3] = m
        P.over(c, lay, int(x), int(y))
    return c


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in [("sky", sky_layer), ("clouds", clouds_layer), ("far", far_layer), ("mid", mid_layer),
                     ("ground", ground_layer), ("front", front_layer)]:
        c = fn()
        P.save(c, os.path.join(OUT, name + ".png"))
        print("tulis", name, c.shape[1], "x", c.shape[0])


if __name__ == "__main__":
    main()
