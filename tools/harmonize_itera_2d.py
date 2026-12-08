"""Selaraskan potongan landmark ITERA (art/cozy3d/k1/*_hero.png) ke gaya lukis cat air halus takdir-game.

Dipakai langsung oleh tools/paint_k1.py untuk Gerbang ITERA, Gedung E, GKU 1, dan Asrama TB2,
dan bila dijalankan sendiri menulis:
  - art/painted/pal2/dorm_building.png (2560x1000, dipakai otomatis Smooth.gd di RainMinigame)
  - art/painted/k1/tb4_balcony.png    (520x360, siluet TB4 di seberang balkon malam)

    python tools/harmonize_itera_2d.py
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
import painter as P  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
HERO_DIR = os.path.join(ROOT, "art", "cozy3d", "k1")


def _ramp(lum: np.ndarray, stops: list[str]) -> np.ndarray:
    cols = np.array([P.hexc(c)[:3] for c in stops], dtype=np.float32)
    t = np.clip(lum, 0.0, 1.0) * (len(stops) - 1)
    i = np.clip(t.astype(int), 0, len(stops) - 2)
    f = (t - i)[..., None]
    return cols[i] * (1.0 - f) + cols[i + 1] * f


def stylize_cutout(
    hero_filename: str,
    target_w: int,
    target_h: int,
    ramp_stops: list[str],
    haze_col: str | None = None,
    haze_amt: float = 0.0,
    keep_sat: float = 0.34,
    warm_glow_alpha: float = 0.0,
    blur_sigma: float = 0.65,
    tex_strength: float = 0.028,
    seed: int = 10,
) -> np.ndarray:
    """Ubah potongan PNG realistis menjadi aset cat air berbutir kertas lembut."""
    src_path = os.path.join(HERO_DIR, hero_filename)
    im = Image.open(src_path).convert("RGBA")
    # Resize premultiplied agar tepi bersih tanpa halo gelap/putih
    a_np = np.asarray(im, dtype=np.float32) / 255.0
    a_np[..., :3] *= a_np[..., 3:4]
    prem = Image.fromarray((np.clip(a_np, 0.0, 1.0) * 255.0).astype(np.uint8), "RGBA").resize(
        (target_w, target_h), Image.LANCZOS
    )
    arr = np.asarray(prem, dtype=np.float32) / 255.0
    alpha = arr[..., 3]
    safe_a = np.maximum(alpha[..., None], 1e-4)
    rgb = np.where(alpha[..., None] > 0.01, np.clip(arr[..., :3] / safe_a, 0.0, 1.0), 0.0)

    # Pelembutan garis tepi keras (cat air)
    if blur_sigma > 0.0:
        for ch in range(3):
            rgb[..., ch] = ndimage.gaussian_filter(rgb[..., ch], sigma=blur_sigma)

    lum = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    vis = alpha > 0.35
    lo, hi = (np.percentile(lum[vis], [2.0, 99.0]) if vis.any() else (0.0, 1.0))
    ln = np.clip((lum - lo) / max(hi - lo, 1e-3), 0.0, 1.0) ** 0.88
    mapped = _ramp(ln * 0.88 + 0.08, ramp_stops)

    # Pertahankan aksen warna penting secukupnya (kaca biru, lambang emas, jendela hangat, teks merah)
    sat = rgb.max(-1) - rgb.min(-1)
    keep = np.clip(sat * (keep_sat * 2.2), 0.0, keep_sat)[..., None]
    out_rgb = mapped * (1.0 - keep) + np.clip(rgb * 0.92 + 0.06, 0.0, 1.0) * keep

    # Tambah pendar lembut jendela hangat bila ada peta *_emissive.png
    em_path = os.path.join(HERO_DIR, hero_filename.replace(".png", "_emissive.png"))
    if warm_glow_alpha > 0.0 and os.path.exists(em_path):
        em_im = Image.open(em_path).convert("RGBA").resize((target_w, target_h), Image.LANCZOS)
        em = np.asarray(em_im, dtype=np.float32) / 255.0
        glow = ndimage.gaussian_filter(em[..., :3], sigma=(6.0, 6.0, 0.0))
        out_rgb = np.clip(out_rgb + glow * warm_glow_alpha, 0.0, 1.0)
        # Cerahkan inti jendela hangat
        warm_lum = glow @ np.array([0.5, 0.4, 0.1], dtype=np.float32)
        out_rgb = np.clip(out_rgb + P.hexc("#FFE49E")[:3] * warm_lum[..., None] * warm_glow_alpha * 0.5, 0.0, 1.0)

    res = np.dstack([out_rgb, alpha]).astype(np.float32)
    # Sedikit lembutkan pinggiran alpha (feather ~0.5px) agar menyatu di kanvas cat air
    res[..., 3] = np.clip(ndimage.gaussian_filter(res[..., 3], sigma=0.45), 0.0, 1.0)
    P.texturize(res, tex_strength, seed=seed, scale=28)

    if haze_col and haze_amt > 0.0:
        P.haze(res, haze_col, haze_amt)
    return res


def build_rain_dorm_building() -> None:
    """Bangun art/painted/pal2/dorm_building.png (2560x1000) untuk RainMinigame.tscn."""
    W, H = 2560, 1000
    c = P.canvas(W, H)
    # Palet senja hujan (sesuai RainMinigame CanvasModulate 0.82, 0.84, 0.94 & ParallaxSky palette 2)
    rain_ramp = ["#32385C", "#545D86", "#838BB4", "#B8BFD8", "#D9DFEE"]
    tb2 = stylize_cutout(
        "tb2_hero.png",
        target_w=1720,
        target_h=1020,
        ramp_stops=rain_ramp,
        haze_col="#6C77A6",
        haze_amt=0.22,
        keep_sat=0.38,
        warm_glow_alpha=0.95,
        blur_sigma=0.8,
        tex_strength=0.03,
        seed=202,
    )
    # Dudukkan Asrama TB2 tepat di tengah bawah kanvas 2560x1000
    P.over(c, tb2, (W - 1720) // 2, H - 1000)
    # Kabut hujan bagian bawah agar menyatu lembut dengan jalanan & pohon jauh
    P.vertical_fog(c, "#7D88B4", 650, 995, 0.28)
    dst = os.path.join(ROOT, "art", "painted", "pal2", "dorm_building.png")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    P.save(c, dst)
    print("tulis", dst, c.shape[1], "x", c.shape[0])


def build_balcony_tb4() -> None:
    """Bangun art/painted/k1/tb4_balcony.png (520x360) sebagai siluet TB4 seberang balkon malam."""
    W, H = 520, 360
    c = P.canvas(W, H)
    night_ramp = ["#161838", "#262854", "#3E4278", "#5E629C"]
    tb4 = stylize_cutout(
        "tb2_hero.png",
        target_w=480,
        target_h=330,
        ramp_stops=night_ramp,
        haze_col="#232854",
        haze_amt=0.30,
        keep_sat=0.26,
        warm_glow_alpha=0.85,
        blur_sigma=0.9,
        tex_strength=0.02,
        seed=404,
    )
    P.over(c, tb4, 20, 18)
    dst = os.path.join(ROOT, "art", "painted", "k1", "tb4_balcony.png")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    P.save(c, dst)
    print("tulis", dst, c.shape[1], "x", c.shape[0])


def build_far_city_palettes() -> None:
    """Bangun ulang art/painted/pal<N>/far_city.png (2560x800, wrap-safe) memakai siluet Gedung E, GKU 1, dan TB2/TB4 ITERA."""
    W, H = 2560, 800
    palettes = {
        0: {  # Senja lavender-persik (K3 EmptyPath, Home, NewRoom)
            "ramp": ["#2E2342", "#5D456A", "#9B738C", "#D6A89D", "#F4DEC8"],
            "haze": "#C79BA6",
            "haze_amt": 0.42,
            "warm": 0.35,
            "sat": 0.24,
        },
        1: {  # Siang pagi lembut (K2 Path, K4 March/Circle/WalkHome)
            "ramp": ["#5A5278", "#8B81A8", "#BFB2CF", "#E6D7D3", "#F8EFE6"],
            "haze": "#DDD4E4",
            "haze_amt": 0.50,
            "warm": 0.12,
            "sat": 0.22,
        },
        2: {  # Sore mendung hujan (RainMinigame)
            "ramp": ["#2F3658", "#505A82", "#7C86B0", "#AAB3CF", "#CFD6E6"],
            "haze": "#6C77A6",
            "haze_amt": 0.46,
            "warm": 0.30,
            "sat": 0.24,
        },
        3: {  # Malam berbintang (K5 Phone / Garden / Night far_city)
            "ramp": ["#141230", "#282856", "#464980", "#7377AD", "#9EA4D4"],
            "haze": "#1E214D",
            "haze_amt": 0.44,
            "warm": 0.72,
            "sat": 0.25,
        },
    }
    specs = [
        ("gedung_e_hero.png", 100, 740, 440, 11),
        ("gku1_hero.png", 980, 760, 420, 22),
        ("tb2_hero.png", 1840, 620, 420, 33),
    ]
    for pal, cfg in palettes.items():
        c = P.canvas(W, H)
        for fname, bx, bw, bh, sd in specs:
            bld = stylize_cutout(
                fname,
                target_w=bw,
                target_h=bh,
                ramp_stops=cfg["ramp"],
                haze_col=cfg["haze"],
                haze_amt=cfg["haze_amt"],
                keep_sat=cfg["sat"],
                warm_glow_alpha=cfg["warm"],
                blur_sigma=1.05,
                tex_strength=0.02,
                seed=sd + pal * 100,
            )
            P.over(c, bld, bx, H - bh + 18)
        P.vertical_fog(c, cfg["haze"], 540, 795, 0.32)
        dst = os.path.join(ROOT, "art", "painted", "pal%d" % pal, "far_city.png")
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        P.save(c, dst)
        print("tulis", dst, c.shape[1], "x", c.shape[0])


def main() -> None:
    build_rain_dorm_building()
    build_balcony_tb4()
    build_far_city_palettes()


if __name__ == "__main__":
    main()
