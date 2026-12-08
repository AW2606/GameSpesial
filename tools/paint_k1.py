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
import harmonize_itera_2d as H  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "painted", "k1")
WORLD_W = 2600
VIEW_W = 640
S = 2   # skala lukisan
MORNING_RAMP = ["#4A4466", "#83789C", "#BFB0CA", "#EAD8CC", "#F9EFE4"]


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
    a = img.copy() if isinstance(img, np.ndarray) else (np.asarray(img.convert("RGBA"), dtype=np.float32) / 255.0)
    w = a.shape[1]
    t = (np.arange(k, dtype=np.float32) / k)[None, :, None]
    a[:, :k] = a[:, w - k:] * (1 - t) + a[:, :k] * t
    return a[:, : w - k]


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
    # Gedung E & GKU 1 ITERA diselaraskan ke cat air kabut pagi sebelum pepohonan tengah
    gedung_e = H.stylize_cutout(
        "gedung_e_hero.png", 500, 280, MORNING_RAMP,
        haze_col=HAZE, haze_amt=0.40, keep_sat=0.34, blur_sigma=0.7, tex_strength=0.025, seed=81,
    )
    P.over(c, gedung_e, 760, 322)
    gku1 = H.stylize_cutout(
        "gku1_hero.png", 560, 300, MORNING_RAMP,
        haze_col=HAZE, haze_amt=0.36, keep_sat=0.36, blur_sigma=0.7, tex_strength=0.025, seed=82,
    )
    P.over(c, gku1, 1660, 302)
    rng = np.random.default_rng(8)
    # barisan pohon tengah (hijau kebiruan, sisi kiri terkena cahaya pagi)
    x = -60
    while x < w:
        tw = int(rng.uniform(150, 260))
        th = int(tw * rng.uniform(1.2, 1.6))
        if (790 <= x + tw * 0.5 <= 1220) or (1720 <= x + tw * 0.5 <= 2160):
            tw = int(tw * 0.72)
            th = int(th * 0.72)
        t = P.tree(tw, th, int(x) + 11, "#3E5E6E", "#9DC3A7", light_dir=(-0.8, -0.6), trunk="#3B3648")
        P.over(c, t, x, 600 - th)
        x += int(tw * rng.uniform(0.52, 0.85))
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
    """Gerbang Utama ITERA cat air (diselaraskan dari itera_gate_hero) + pagar batu rendah."""
    gt = H.stylize_cutout(
        "itera_gate_hero.png", 690, 340, MORNING_RAMP,
        haze_col=HAZE, haze_amt=0.08, keep_sat=0.40, blur_sigma=0.55, tex_strength=0.025, seed=18,
    )
    P.over(c, gt, x0 - 45, GROUND_Y - 336)
    # pagar rendah di sisi kiri & kanan gerbang
    for side in (x0 - 390, x0 + 640):
        P.over(c, slab(350, 42, "#B4A6BC", "#74698B", seed=side), side, GROUND_Y - 42)
        for k in range(0, 350, 40):
            P.over(c, P.canvas(6, 54, P.hexc("#585072")), side + k + 14, GROUND_Y - 96)
        P.over(c, P.canvas(350, 5, P.hexc("#585072")), side, GROUND_Y - 94)


def welcome_banner(c, cx):
    """Spanduk penyambutan mahasiswa baru bernuansa cat air (Novel Bab 1)."""
    from PIL import Image, ImageDraw, ImageFont
    w, h = 340, 160
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Tiang kayu lembut
    d.rounded_rectangle((14, 18, 24, 158), 3, fill=(134, 108, 100, 255))
    d.rounded_rectangle((w - 24, 18, w - 14, 158), 3, fill=(134, 108, 100, 255))
    d.line([(20, 32), (38, 42)], fill=(120, 98, 96, 255), width=2)
    d.line([(w - 20, 32), (w - 38, 42)], fill=(120, 98, 96, 255), width=2)
    # Kain spanduk krem + pita kuning pastel
    d.rounded_rectangle((36, 28, w - 36, 106), 8, fill=(246, 236, 218, 255), outline=(196, 168, 128, 255), width=3)
    d.rectangle((40, 32, w - 40, 44), fill=(244, 206, 108, 255))
    d.rectangle((40, 92, w - 40, 102), fill=(96, 106, 146, 255))
    f1 = ImageFont.truetype(os.path.join(ROOT, "fonts", "Nunito-Variable.ttf"), 17)
    f2 = ImageFont.truetype(os.path.join(ROOT, "fonts", "Nunito-Variable.ttf"), 12)
    t1, t2 = "SELAMAT DATANG MABA", "ITERA • ANGKATAN 2024"
    d.text(((w - d.textlength(t1, font=f1)) / 2, 50), t1, font=f1, fill=(68, 58, 92, 255))
    d.text(((w - d.textlength(t2, font=f2)) / 2, 72), t2, font=f2, fill=(156, 108, 72, 255))
    arr = np.asarray(im, dtype=np.float32) / 255.0
    P.texturize(arr, 0.02, seed=41)
    P.over(c, arr, cx - w // 2, GROUND_Y - 156)


def embung_a(c, x0, w):
    """Embung A ITERA di belakang jalan: pantulan air tenang + pagar biru-kuning lembut + tanda EMBUNG A."""
    from PIL import Image, ImageDraw, ImageFont
    pond_h = 84
    pond = P.canvas(w, pond_h)
    rgb = P.gradient_v(pond_h, w, [(0, "#8DA4CE"), (0.55, "#B8C4DF"), (1.0, "#EAD4CE")])
    rgb += (P.value_noise(w, pond_h, 12, 99, 2)[..., None] - 0.5) * 0.05
    pond[..., :3] = rgb
    pond[..., 3] = 0.88
    # Kilau riak horizontal tipis
    for ky in (18, 36, 56):
        pond[ky:ky + 2, 30:w - 40:14, :3] = np.clip(pond[ky:ky + 2, 30:w - 40:14, :3] + 0.12, 0, 1)
    P.over(c, pond, x0, GROUND_Y - 82)
    # Tanggul & pagar biru-kobalt lembut + rel kuning pastel khas Embung A
    P.over(c, slab(w + 16, 16, "#DCD0D2", "#9A8DA4", seed=105), x0 - 8, GROUND_Y - 40)
    for bx in range(x0 + 12, x0 + w - 8, 58):
        P.over(c, P.canvas(7, 36, P.hexc("#5872A8")), bx, GROUND_Y - 72)
    P.over(c, P.canvas(w, 4, P.hexc("#ECC868")), x0, GROUND_Y - 68)
    P.over(c, P.canvas(w, 4, P.hexc("#ECC868")), x0, GROUND_Y - 54)
    # Tanda kecil EMBUNG A
    im = Image.new("RGBA", (128, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((2, 2, 126, 32), 6, fill=(242, 228, 214, 240), outline=(146, 130, 148, 255), width=2)
    f = ImageFont.truetype(os.path.join(ROOT, "fonts", "Nunito-Variable.ttf"), 15)
    t = "EMBUNG A"
    d.text(((128 - d.textlength(t, font=f)) / 2, 7), t, font=f, fill=(176, 84, 88, 255))
    P.over(c, np.asarray(im, dtype=np.float32) / 255.0, x0 + 36, GROUND_Y - 74)


def ground_layer():
    w = WORLD_W * S
    h = 360 * S
    c = P.canvas(w, h)
    rng = np.random.default_rng(12)
    # pohon dekat di belakang jalan (mengelilingi gerbang, embung, dan asrama TB2)
    for x in [110, 1080, 1940, 2220, 2520, 3860, 4220]:
        tw = int(rng.uniform(220, 310))
        th = int(tw * rng.uniform(1.4, 1.7))
        t = P.tree(tw, th, x, "#2F4A5A", "#B7D39E", light_dir=(-0.9, -0.5), trunk="#2E2A3C")
        P.over(c, t, int(x + rng.uniform(-25, 25)), GROUND_Y - th + 10)
    # Asrama TB2 ITERA cat air (pusat pintu masuk tepat di x=4794 = 2*DOOR_X)
    tb2 = H.stylize_cutout(
        "tb2_hero.png", 660, 446, MORNING_RAMP,
        haze_col=HAZE, haze_amt=0.10, keep_sat=0.42, warm_glow_alpha=0.72, blur_sigma=0.6, tex_strength=0.025, seed=22,
    )
    P.over(c, tb2, 4464, GROUND_Y - 442)
    glow = P.radial(260, 400, 200, 200, 190) ** 2
    gl = P.canvas(400, 260)
    gl[..., :3] = P.hexc("#FFD9A0")[:3]
    gl[..., 3] = glow * 0.34
    P.over(c, gl, 4595, GROUND_Y - 195)
    gate(c, 340)
    welcome_banner(c, 1050)
    embung_a(c, 1280, 480)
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
