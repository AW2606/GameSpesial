"""Versi lukis dari lapisan latar umum (awan, kota jauh, pohon jauh/dekat, rumput depan, gedung asrama)
untuk keempat palet langit (0 senja · 1 pagi · 2 hujan · 3 malam). Ukuran 4x berkas aslinya di art/bg/
dan bisa disambung mendatar (repeat). Dipakai otomatis oleh scenes/shared/Smooth.gd.
    python tools/paint_palettes.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import painter as P  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
K = 4
W = 640 * K

PAL = {
    0: dict(far="#8E6E9E", far_lit="#F2B8A0", haze="#F3C2A8", tree_d="#4A3E66", tree_l="#F2B48E", trunk="#3A2E50",
            cloud_t="#FFE0C8", cloud_b="#D98FA0", grass_d="#3E3458", grass_l="#F0B080", win="#FFD08A", bld="#B88E9E",
            bld_lit="#FFD2B0"),
    1: dict(far="#9C9CC0", far_lit="#D8C3D3", haze="#E9D8E4", tree_d="#3E5E6E", tree_l="#9DC3A7", trunk="#3B3648",
            cloud_t="#FFF6EE", cloud_b="#C9B5D8", grass_d="#2E3A48", grass_l="#9DB88E", win="#FFE2B0", bld="#D8C6BC",
            bld_lit="#FFE6CC"),
    2: dict(far="#7A8098", far_lit="#A8B0C4", haze="#A8B0C4", tree_d="#34444F", tree_l="#7E9AA0", trunk="#2C3040",
            cloud_t="#C8CEDC", cloud_b="#7E8698", grass_d="#26303A", grass_l="#6E8A84", win="#E8D8A8", bld="#8E95A8",
            bld_lit="#B8BED0"),
    3: dict(far="#3A3C66", far_lit="#4E5288", haze="#2C2E56", tree_d="#1A1E3A", tree_l="#4A5A86", trunk="#141830",
            cloud_t="#5A5E92", cloud_b="#2C2E58", grass_d="#141830", grass_l="#3E4E78", win="#FFD58A", bld="#4A4A78",
            bld_lit="#6A6AA0"),
}


def tiled(h, draw):
    """Kanvas 3W, gambar elemen di tiga salinan, potong tengah → bisa disambung."""
    big = P.canvas(W * 3, h)
    for off in (0, W, 2 * W):
        draw(big, off)
    return big[:, W:2 * W].copy()


def seamless(big, blend=600):
    """Potong bagian tengah kanvas 3W dengan sambungan halus di tepi (untuk repeat)."""
    out = big[:, W:2 * W].copy()
    a = np.linspace(0, 1, blend, dtype=np.float32)[None, :, None]
    out[:, :blend] = big[:, 2 * W:2 * W + blend] * (1 - a) + big[:, W:W + blend] * a
    return out


def clouds(p):
    h = 140 * K
    return P.clouds(W, h, 7, (50 * K, 85 * K), (60 * K, 120 * K), p["cloud_t"], p["cloud_b"], seed=3, alpha=0.8, wrap=True)


def far_city(p, night=False):
    h = 200 * K
    rng = np.random.default_rng(5)
    items = []
    x = 0
    while x < W:
        bw = int(rng.uniform(60, 140) * K)
        bh = int(rng.uniform(60, 130) * K)
        items.append((x, bw, bh))
        x += bw + int(rng.uniform(10, 60) * K)

    def draw(c, off):
        for (x, bw, bh) in items:
            b = P.building(bw, bh, p["far"], p["far_lit"], p["win"], seed=x // 7 + 3, floors=max(2, bh // (40 * K) + 1),
                           windows_lit=0.45 if night else 0.12)
            P.over(c, b, off + x, h - bh)
    c = tiled(h, draw)
    P.haze(c, p["haze"], 0.4)
    return c


def tree_row(p, h, top, sizes, seed, dark, light, haze_amt):
    rng = np.random.default_rng(seed)
    items = []
    x = 0
    while x < W:
        tw = int(rng.uniform(*sizes) * K)
        th = int(tw * rng.uniform(1.1, 1.5))
        items.append((x, tw, th, int(rng.integers(0, 9999))))
        x += int(tw * rng.uniform(0.45, 0.75))

    def draw(c, off):
        for (x, tw, th, s) in items:
            t = P.tree(tw, th, s, dark, light, light_dir=(-0.8, -0.6), trunk=p["trunk"])
            P.over(c, t, off + x - tw // 2, h - th + int(6 * K))
    c = tiled(h, draw)
    if haze_amt:
        P.haze(c, p["haze"], haze_amt)
    return c


def grass_front(p):
    h = 44 * K
    g = P.grass_strip(W * 3, int(30 * K), p["grass_d"], p["grass_l"], seed=16, density=0.5, height_px=int(14 * K))
    c = P.canvas(W, h)
    P.over(c, g[:, W:2 * W], 0, h - int(30 * K))
    return c


def dorm_building(p, night):
    h = 250 * K
    c = P.canvas(W, h)
    b = P.building(int(560 * K), int(220 * K), p["bld"], p["bld_lit"], p["win"], seed=22, floors=4,
                   roof="#6E5E78", windows_lit=0.5 if night else 0.25)
    P.over(c, b, int(40 * K), h - int(220 * K))
    return c


def main():
    for pal, p in PAL.items():
        out = os.path.join(ROOT, "art", "painted", "pal%d" % pal)
        os.makedirs(out, exist_ok=True)
        night = pal == 3
        layers = {
            "clouds": clouds(p),
        }
        if "--clouds" in sys.argv:
            for n, c in layers.items():
                P.save(c, os.path.join(out, n + ".png"))
            continue
        layers.update({
            "far_city": far_city(p, night),
            "trees_far": tree_row(p, 170 * K, 125, (40, 70), 7, p["tree_d"], p["tree_l"], 0.35),
            "trees_near": tree_row(p, 260 * K, 174, (60, 100), 8, p["tree_d"], p["tree_l"], 0.1),
            "grass_front": grass_front(p),
            "dorm_building": dorm_building(p, night),
        })
        for n, c in layers.items():
            P.save(c, os.path.join(out, n + ".png"))
        print("palet", pal, "selesai")


if __name__ == "__main__":
    main()
