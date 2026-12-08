"""
Realistic painterly asset processor for Takdir yang Tak Menyapa (Kenangan 1).

1. Extracts clean alpha cutouts with zero magenta edge contamination from raw
   Studio Ghibli / Makoto Shinkai paintings in art/cozy3d/raw/.
2. Builds auto-detected warm window emissive maps (*_emissive.png).
3. Tonally balances skies to prevent white highlight clipping.
4. Upgrades seamless mid-value surfaces (asphalt, conblock sidewalk, grass,
   dorm plaster, wood, tile), crisp readable signboards, and novel Bab 1-2 props
   (welcome_banner.png, door_312.png).
5. Upgrades storybook-proportioned characters (kuning_sheet.png, adwa_sheet.png,
   kakak_sheet.png, roommate_sheet.png).
"""

import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(BASE, "art", "cozy3d", "raw")
K1_DIR = os.path.join(BASE, "art", "cozy3d", "k1")
CHAR_DIR = os.path.join(BASE, "art", "cozy3d", "chars")

os.makedirs(K1_DIR, exist_ok=True)
os.makedirs(CHAR_DIR, exist_ok=True)


def get_font(size: int, bold: bool = True):
    candidates = [
        r"C:\Windows\Fonts\segoeuib.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf",
        r"C:\Windows\Fonts\arialbd.ttf" if bold else r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\calibrib.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


# ---------------------------------------------------------------------------
# 1. Clean Magenta Chroma Key + Spill Decontamination
# ---------------------------------------------------------------------------

def cutout_magenta_clean(src_path: str, max_dim: int = 860, trim_bottom_px: int = 0) -> Image.Image:
    im = Image.open(src_path).convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    # Magenta dominance: high both R and B relative to G
    m_score = np.minimum(r, b) - g
    rb_diff = np.abs(r - b)

    # Identify magenta background and anti-aliased fringe
    is_mag_zone = (m_score > 14.0) & (rb_diff < 105.0)
    # Soft matte ramp across transition boundary
    alpha_new = np.where(
        is_mag_zone,
        1.0 - np.clip((m_score - 14.0) / 105.0, 0.0, 1.0),
        1.0,
    )
    # Force pure magenta core completely transparent
    alpha_new = np.where((m_score > 118.0) & (r > 125.0) & (b > 125.0), 0.0, alpha_new)

    # Remove tiny isolated 1px noise speckles in sky
    from PIL import ImageChops
    a_img = Image.fromarray(np.clip(alpha_new * 255.0, 0, 255).astype(np.uint8), mode="L")
    # Dilate-erode check only to detect outer edge band cleanly
    a_eroded = a_img.filter(ImageFilter.MinFilter(5))
    edge_band = np.array(a_img, dtype=np.float32) - np.array(a_eroded, dtype=np.float32)
    near_edge = (edge_band > 12.0) | (alpha_new < 0.98)

    # Color decontamination: remove pink/magenta spill on edge pixels
    r_out, g_out, b_out = r.copy(), g.copy(), b.copy()
    spill_mask = near_edge & (m_score > 4.0) & (rb_diff < 115.0) & (alpha_new > 0.01)
    # Un-mix against (255, 0, 255) using estimated alpha where sensible
    a_safe = np.clip(alpha_new, 0.22, 1.0)
    r_unmix = np.clip((r_out - (1.0 - a_safe) * 255.0) / a_safe, 0.0, 255.0)
    g_unmix = np.clip(g_out / a_safe, 0.0, 255.0)
    b_unmix = np.clip((b_out - (1.0 - a_safe) * 255.0) / a_safe, 0.0, 255.0)

    r_out = np.where(spill_mask, r_unmix, r_out)
    g_out = np.where(spill_mask, g_unmix, g_out)
    b_out = np.where(spill_mask, b_unmix, b_out)

    # Second spill suppression pass: eliminate both purple and inverse green fringe on AA edges
    rem_mag = np.minimum(r_out, b_out) - g_out
    rem_mask = near_edge & (rem_mag > 4.0) & (np.abs(r_out - b_out) < 85.0)
    neutral_rb = np.maximum(g_out, 0.5 * (r_out + b_out) - rem_mag * 0.95)
    r_out = np.where(rem_mask, np.minimum(r_out, neutral_rb + 2.0), r_out)
    b_out = np.where(rem_mask, np.minimum(b_out, neutral_rb + 2.0), b_out)

    # Guard against inverse green cast where (1-a)*255 subtraction lowered R/B slightly below G on white edges
    rb_avg = 0.5 * (r_out + b_out)
    green_cast = near_edge & (g_out > rb_avg + 5.0) & ((r > 180) | (b > 180)) & (np.abs(r - b) < 40.0)
    g_out = np.where(green_cast, rb_avg, g_out)

    out = np.stack([r_out, g_out, b_out, alpha_new * 255.0], axis=-1)
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGBA")

    # Crop tight to alpha > 14
    alpha_arr = np.array(res.split()[3])
    ys, xs = np.where(alpha_arr > 14)
    if len(xs) > 0 and len(ys) > 0:
        pad = 3
        x0 = max(0, int(xs.min()) - pad)
        y0 = max(0, int(ys.min()) - pad)
        x1 = min(res.width, int(xs.max()) + pad + 1)
        y1 = min(res.height - trim_bottom_px, int(ys.max()) + pad + 1)
        res = res.crop((x0, y0, x1, y1))

    # Resize cleanly keeping crisp RGBA
    w, h = res.size
    scale = min(1.0, float(max_dim) / float(max(w, h)))
    if scale < 1.0:
        nw = max(1, int(round(w * scale)))
        nh = max(1, int(round(h * scale)))
        # Premultiplied resize avoids halo ringing, then un-premultiply
        arr_p = np.array(res, dtype=np.float32)
        af = arr_p[:, :, 3:4] / 255.0
        arr_p[:, :, :3] *= af
        prem = Image.fromarray(np.clip(arr_p, 0, 255).astype(np.uint8), mode="RGBA").resize(
            (nw, nh), Image.LANCZOS
        )
        ap = np.array(prem, dtype=np.float32)
        a2 = np.clip(ap[:, :, 3:4] / 255.0, 1e-4, 1.0)
        ap[:, :, :3] = np.where(ap[:, :, 3:4] > 2, np.clip(ap[:, :, :3] / a2, 0, 255), 0)
        res = Image.fromarray(np.clip(ap, 0, 255).astype(np.uint8), mode="RGBA")

    return res


def extract_warm_emissive(im: Image.Image, thresh_warmth: float = 28.0) -> Image.Image:
    """Create a glowing amber/cream emissive map for warm interior windows."""
    arr = np.array(im, dtype=np.float32)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # Warm golden glow: high R and G, noticeably lower B, opaque pixel
    warmth = np.minimum(r, g * 1.06) - b * 1.18
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    mask = (a > 120.0) & (warmth > thresh_warmth) & (lum > 115.0) & (r > 155.0)
    strength = np.where(mask, np.clip((warmth - thresh_warmth) / 70.0, 0.0, 1.0), 0.0)

    out = np.zeros((im.height, im.width, 4), dtype=np.uint8)
    out[:, :, 0] = np.clip(r * strength, 0, 255).astype(np.uint8)
    out[:, :, 1] = np.clip(g * strength * 0.92, 0, 255).astype(np.uint8)
    out[:, :, 2] = np.clip(b * strength * 0.65, 0, 255).astype(np.uint8)
    out[:, :, 3] = 255
    glow = Image.fromarray(out, mode="RGBA").filter(ImageFilter.GaussianBlur(1.2))
    return glow


def harmonize_sky(src_path: str, dst_path: str, target_size=(960, 540),
                  brightness=0.92, contrast=0.95, saturation=0.96, warm_tint=(1.0, 0.99, 0.97)):
    im = Image.open(src_path).convert("RGB").resize(target_size, Image.LANCZOS)
    im = ImageEnhance.Brightness(im).enhance(brightness)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    im = ImageEnhance.Color(im).enhance(saturation)
    arr = np.array(im, dtype=np.float32)
    # Soft highlight rolloff so clouds retain cream texture instead of blowing to #FFFFFF
    arr[:, :, 0] *= warm_tint[0]
    arr[:, :, 1] *= warm_tint[1]
    arr[:, :, 2] *= warm_tint[2]
    # Soft-knee above 215
    over = np.maximum(0.0, arr - 215.0)
    arr = np.where(arr > 215.0, 215.0 + over * 0.52, arr)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").save(dst_path)


def variant_tree_cool(im: Image.Image) -> Image.Image:
    """Horizontally flipped, slightly deeper cool-emerald foliage variant."""
    flipped = im.transpose(Image.FLIP_LEFT_RIGHT)
    arr = np.array(flipped, dtype=np.float32)
    arr[:, :, 0] *= 0.90
    arr[:, :, 1] *= 0.96
    arr[:, :, 2] *= 1.06
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def build_hero_paintings():
    # Skies (balanced natural exposure)
    harmonize_sky(
        os.path.join(RAW_DIR, "sky_morning_raw.png"),
        os.path.join(K1_DIR, "sky_morning.png"),
        brightness=0.90, contrast=0.96, saturation=0.98, warm_tint=(1.0, 0.99, 0.97),
    )
    harmonize_sky(
        os.path.join(RAW_DIR, "sky_rain_raw.png"),
        os.path.join(K1_DIR, "sky_rain.png"),
        brightness=0.94, contrast=1.02, saturation=1.02, warm_tint=(0.98, 0.99, 1.02),
    )
    harmonize_sky(
        os.path.join(RAW_DIR, "sky_night_balcony_raw.png"),
        os.path.join(K1_DIR, "sky_night_moon.png"),
        brightness=0.96, contrast=1.04, saturation=1.03, warm_tint=(0.98, 0.99, 1.02),
    )

    # Buildings & trees
    gate = cutout_magenta_clean(os.path.join(RAW_DIR, "gate_itera_raw.png"), max_dim=880)
    gate.save(os.path.join(K1_DIR, "itera_gate_hero.png"))

    gedung_e = cutout_magenta_clean(os.path.join(RAW_DIR, "gedung_e_raw.png"), max_dim=840)
    gedung_e.save(os.path.join(K1_DIR, "gedung_e_hero.png"))
    extract_warm_emissive(gedung_e, thresh_warmth=36.0).save(
        os.path.join(K1_DIR, "gedung_e_hero_emissive.png")
    )

    gku1 = cutout_magenta_clean(os.path.join(RAW_DIR, "gku1_raw.png"), max_dim=880)
    gku1.save(os.path.join(K1_DIR, "gku1_hero.png"))
    extract_warm_emissive(gku1, thresh_warmth=38.0).save(
        os.path.join(K1_DIR, "gku1_hero_emissive.png")
    )

    tb2 = cutout_magenta_clean(os.path.join(RAW_DIR, "tb2_raw.png"), max_dim=880)
    tb2.save(os.path.join(K1_DIR, "tb2_hero.png"))
    extract_warm_emissive(tb2, thresh_warmth=24.0).save(
        os.path.join(K1_DIR, "tb2_hero_emissive.png")
    )

    tree_a = cutout_magenta_clean(os.path.join(RAW_DIR, "tree_campus_raw.png"), max_dim=540)
    tree_a.save(os.path.join(K1_DIR, "tree_campus_a.png"))
    variant_tree_cool(tree_a).save(os.path.join(K1_DIR, "tree_campus_b.png"))

    palm = cutout_magenta_clean(os.path.join(RAW_DIR, "palm_campus_raw.png"), max_dim=560)
    palm.save(os.path.join(K1_DIR, "palm_campus.png"))


# ---------------------------------------------------------------------------
# 2. Realistic Mid-Value Seamless Surfaces & Novel Bab 1-2 Props
# ---------------------------------------------------------------------------

def _seamless_noise(size: int, seed: int, scale: int = 8) -> np.ndarray:
    rng = np.random.default_rng(seed)
    small = rng.normal(0.0, 1.0, (scale, scale)).astype(np.float32)
    img = Image.fromarray(((small * 0.25 + 0.5) * 255).clip(0, 255).astype(np.uint8), "L")
    up = img.resize((size, size), Image.BICUBIC)
    return (np.array(up, dtype=np.float32) / 255.0 - 0.5) * 2.0


def build_seamless_surfaces():
    sz = 256

    # Asphalt road (#3E4658 mid-dark slate with natural mineral aggregate)
    n1 = _seamless_noise(sz, 11, 24)
    n2 = _seamless_noise(sz, 12, 64)
    rng = np.random.default_rng(13)
    speck = rng.normal(0.0, 4.5, (sz, sz))
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 62 + n1 * 7 + n2 * 4 + speck
    base[:, :, 1] = 70 + n1 * 7 + n2 * 4 + speck
    base[:, :, 2] = 86 + n1 * 8 + n2 * 5 + speck
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(os.path.join(K1_DIR, "asphalt_clean.png"))

    # Conblock / sandstone sidewalk (#B2A898 warm muted cream-grey, NOT blinding white)
    n1 = _seamless_noise(sz, 21, 16)
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 178 + n1 * 8
    base[:, :, 1] = 168 + n1 * 8
    base[:, :, 2] = 152 + n1 * 7
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    # Subtle conblock paver grid
    step = 32
    for y in range(0, sz, step):
        d.line([(0, y), (sz, y)], fill=(144, 134, 118), width=2)
        offset = 16 if (y // step) % 2 == 1 else 0
        for x in range(offset, sz, step):
            d.line([(x, y), (x, y + step)], fill=(144, 134, 118), width=1)
    img.save(os.path.join(K1_DIR, "sidewalk_cream.png"))

    # Rich meadow grass (#4C7644 painterly olive-emerald, zero lime glare)
    n1 = _seamless_noise(sz, 31, 12)
    n2 = _seamless_noise(sz, 32, 32)
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 76 + n1 * 11 + n2 * 6
    base[:, :, 1] = 118 + n1 * 14 + n2 * 7
    base[:, :, 2] = 68 + n1 * 9 + n2 * 4
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    r_py = random.Random(33)
    for _ in range(180):
        gx = r_py.randint(0, sz - 1)
        gy = r_py.randint(0, sz - 1)
        col = r_py.choice([(62, 102, 54), (92, 136, 74), (104, 146, 82), (56, 90, 48)])
        d.line([(gx, gy), (gx + r_py.randint(-2, 2), gy - r_py.randint(3, 6))], fill=col, width=1)
    img.save(os.path.join(K1_DIR, "grass_sunny.png"))

    # Warm sandstone plaster for TB2 daytime/corridor (#BAAC95 - mid value, zero stripes)
    n1 = _seamless_noise(sz, 41, 10)
    n2 = _seamless_noise(sz, 42, 28)
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 186 + n1 * 7 + n2 * 3
    base[:, :, 1] = 172 + n1 * 7 + n2 * 3
    base[:, :, 2] = 149 + n1 * 6 + n2 * 3
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(os.path.join(K1_DIR, "plaster_cream.png"))

    # Twilight-indigo plaster for Adwa's night dorm room & balcony (#535874)
    n1 = _seamless_noise(sz, 51, 12)
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 83 + n1 * 5
    base[:, :, 1] = 88 + n1 * 5
    base[:, :, 2] = 116 + n1 * 6
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).save(os.path.join(K1_DIR, "plaster_night.png"))

    # Cozy teak wood planks (#8E6340)
    n1 = _seamless_noise(sz, 61, 8)
    base = np.zeros((sz, sz, 3), dtype=np.float32)
    base[:, :, 0] = 142 + n1 * 12
    base[:, :, 1] = 99 + n1 * 9
    base[:, :, 2] = 64 + n1 * 6
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for y in range(0, sz, 32):
        d.line([(0, y), (sz, y)], fill=(104, 70, 42), width=2)
    img.save(os.path.join(K1_DIR, "wood_honey.png"))

    # Dorm corridor floor tiles (#AE9E89) and night room floor (#585B72)
    for name, c_base, c_grout in [
        ("tile_warm.png", (174, 158, 137), (144, 129, 110)),
        ("tile_night.png", (88, 91, 114), (69, 72, 92)),
    ]:
        n1 = _seamless_noise(sz, 71, 14)
        base = np.zeros((sz, sz, 3), dtype=np.float32)
        for ch in range(3):
            base[:, :, ch] = c_base[ch] + n1 * 6
        img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(img)
        for p in range(0, sz, 64):
            d.line([(0, p), (sz, p)], fill=c_grout, width=2)
            d.line([(p, 0), (p, sz)], fill=c_grout, width=2)
        img.save(os.path.join(K1_DIR, name))


def build_signboards_and_novel_props():
    # Crisp readable caramel-wood signboards (no white glare!)
    labels = [
        ("sign_board_0.png", "<-- GERBANG", "ASRAMA ???", (196, 86, 76)),
        ("sign_board_1.png", "<-- KANTIN", "GKU 1 -->", (192, 132, 42)),
        ("sign_board_2.png", "ASRAMA TB2 -->", "JALUR PEDESTRIAN", (56, 132, 74)),
    ]
    f_big = get_font(34, bold=True)
    f_sub = get_font(22, bold=True)
    for fname, line1, line2, accent in labels:
        im = Image.new("RGBA", (512, 240), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        # Outer warm walnut/teak frame
        d.rounded_rectangle([8, 8, 504, 232], radius=18, fill=(104, 72, 48, 255), outline=(66, 44, 28, 255), width=6)
        # Cream-parchment plaque (#EAE0CB — high readability, zero blowout!)
        d.rounded_rectangle([24, 24, 488, 216], radius=12, fill=(234, 224, 203, 255), outline=(176, 158, 128, 255), width=3)
        # Top accent bar
        d.rounded_rectangle([38, 36, 474, 48], radius=5, fill=accent + (255,))
        d.text((256, 98), line1, font=f_big, fill=(44, 34, 28, 255), anchor="mm")
        d.text((256, 162), line2, font=f_sub, fill=accent + (255,), anchor="mm")
        im.save(os.path.join(K1_DIR, fname))

    # Novel Bab 1 prop: Spanduk Besar Penyambutan Mahasiswa Baru ("SELAMAT DATANG MABA ITERA 2024")
    bw, bh = 512, 192
    banner = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    d = ImageDraw.Draw(banner)
    # Two teak poles
    d.rounded_rectangle([18, 12, 34, 190], radius=4, fill=(112, 78, 52, 255), outline=(66, 44, 28, 255), width=2)
    d.rounded_rectangle([478, 12, 494, 190], radius=4, fill=(112, 78, 52, 255), outline=(66, 44, 28, 255), width=2)
    # Hanging ropes
    d.line([(26, 28), (52, 42)], fill=(90, 72, 54, 255), width=3)
    d.line([(486, 28), (460, 42)], fill=(90, 72, 54, 255), width=3)
    # Banner cloth in warm cream + golden yellow ribbon & navy text
    d.rounded_rectangle([46, 30, 466, 134], radius=10, fill=(236, 224, 194, 255), outline=(188, 152, 72, 255), width=4)
    d.rectangle([50, 34, 462, 52], fill=(234, 188, 62, 255))
    d.rectangle([50, 114, 462, 130], fill=(42, 68, 108, 255))
    f_b1 = get_font(26, bold=True)
    f_b2 = get_font(17, bold=True)
    d.text((256, 78), "SELAMAT DATANG MABA", font=f_b1, fill=(36, 48, 76, 255), anchor="mm")
    d.text((256, 102), "ITERA  •  ANGKATAN 2024", font=f_b2, fill=(176, 112, 28, 255), anchor="mm")
    banner.save(os.path.join(K1_DIR, "welcome_banner.png"))

    # Novel Bab 1 prop: Kamar 3.12 wooden door
    dw, dh = 192, 320
    door = Image.new("RGBA", (dw, dh), (0, 0, 0, 0))
    d = ImageDraw.Draw(door)
    d.rounded_rectangle([10, 8, 182, 316], radius=6, fill=(118, 82, 54, 255), outline=(64, 44, 28, 255), width=4)
    d.rounded_rectangle([24, 22, 168, 312], radius=4, fill=(154, 108, 72, 255), outline=(88, 60, 38, 255), width=2)
    # Recessed panels
    d.rounded_rectangle([38, 38, 154, 138], radius=4, fill=(138, 96, 62, 255), outline=(104, 70, 44, 255), width=2)
    d.rounded_rectangle([38, 166, 154, 284], radius=4, fill=(138, 96, 62, 255), outline=(104, 70, 44, 255), width=2)
    # Brass nameplate 3.12
    d.rounded_rectangle([64, 70, 128, 104], radius=6, fill=(224, 184, 92, 255), outline=(144, 104, 34, 255), width=2)
    f_door = get_font(22, bold=True)
    d.text((96, 87), "3.12", font=f_door, fill=(56, 38, 20, 255), anchor="mm")
    # Handle
    d.ellipse([136, 174, 154, 192], fill=(224, 186, 94, 255), outline=(120, 88, 32, 255), width=2)
    door.save(os.path.join(K1_DIR, "door_312.png"))

    # Warm cream-stone sign post
    post = Image.new("RGBA", (64, 256), (0, 0, 0, 0))
    dp = ImageDraw.Draw(post)
    dp.rounded_rectangle([20, 8, 44, 252], radius=5, fill=(120, 88, 60, 255), outline=(72, 50, 32, 255), width=3)
    dp.ellipse([16, 4, 48, 20], fill=(228, 192, 92, 255), outline=(146, 114, 42, 255), width=2)
    post.save(os.path.join(K1_DIR, "sign_post.png"))


# ---------------------------------------------------------------------------
# 3. Upgraded Cute Storybook Characters (Female-Friendly Pastel + Crisp Lineart)
# ---------------------------------------------------------------------------

def draw_kuning_frame(cx: int, cy: int, squash_x: float, squash_y: float, step_phase: float,
                      blink: bool = False, happy: bool = False, jump: bool = False) -> Image.Image:
    """Cute chubby plush Nailong-inspired yellow companion with crisp Ghibli shading."""
    S = 4  # SSAA 4x for velvety antialiasing
    img = Image.new("RGBA", (128 * S, 128 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    CX, CY = cx * S, (cy - (8 if jump else 0)) * S
    ink = (76, 54, 28, 255)
    body_mid = (248, 212, 74, 255)
    body_hi = (255, 238, 144, 255)
    body_sh = (224, 168, 42, 255)
    belly = (254, 242, 186, 255)

    bw = int(34 * squash_x * S)
    bh = int(34 * squash_y * S)
    top_y = CY - bh * 2 + 10 * S

    # Little feet
    l_lift = max(0.0, math.sin(step_phase)) * 5 * S
    r_lift = max(0.0, -math.sin(step_phase)) * 5 * S
    d.ellipse([CX - 18 * S, CY - 14 * S - l_lift, CX - 4 * S, CY - l_lift], fill=body_sh, outline=ink, width=3 * S)
    d.ellipse([CX + 4 * S, CY - 14 * S - r_lift, CX + 18 * S, CY - r_lift], fill=body_sh, outline=ink, width=3 * S)

    # Cute sprout / soft curved dino-crest on head
    d.polygon([
        (CX - 5 * S, top_y + 6 * S),
        (CX + 2 * S, top_y - 16 * S),
        (CX + 11 * S, top_y + 5 * S),
    ], fill=body_hi, outline=ink, width=3 * S)

    # Main chubby teardrop body
    d.ellipse([CX - bw, top_y, CX + bw, CY - 6 * S], fill=body_mid, outline=ink, width=3 * S)
    # Soft upper-left highlight & warm belly patch
    d.ellipse([CX - int(bw * 0.68), top_y + 18 * S, CX + int(bw * 0.68), CY - 10 * S], fill=belly)
    d.ellipse([CX - int(bw * 0.58), top_y + 6 * S, CX + int(bw * 0.12), top_y + 24 * S], fill=body_hi)

    # Little stubby arms
    arm_wiggle = (-8 * S if jump else math.sin(step_phase) * 4 * S)
    d.ellipse([CX - bw - 8 * S, CY - 34 * S + arm_wiggle, CX - bw + 10 * S, CY - 20 * S + arm_wiggle], fill=body_mid, outline=ink, width=2 * S)
    d.ellipse([CX + bw - 10 * S, CY - 34 * S + arm_wiggle, CX + bw + 8 * S, CY - 20 * S + arm_wiggle], fill=body_mid, outline=ink, width=2 * S)

    # Expressive glossy eyes & soft peach-coral cheeks
    eye_y = top_y + int(bh * 0.72)
    for sx in (-1, 1):
        ex = CX + sx * 13 * S
        if happy or blink:
            d.arc([ex - 5 * S, eye_y - 2 * S, ex + 5 * S, eye_y + 4 * S], 180, 360, fill=ink, width=3 * S)
        else:
            d.ellipse([ex - 4.5 * S, eye_y - 5.5 * S, ex + 4.5 * S, eye_y + 5.5 * S], fill=(44, 34, 30, 255))
            d.ellipse([ex - 2.5 * S, eye_y - 4.0 * S, ex + 1.0 * S, eye_y - 0.5 * S], fill=(255, 255, 255, 255))
        bx = CX + sx * 20 * S
        d.ellipse([bx - 6 * S, eye_y + 5 * S, bx + 6 * S, eye_y + 11 * S], fill=(246, 152, 138, 175))

    # Tiny ":3" happy mouth
    my = eye_y + 7 * S
    d.arc([CX - 5 * S, my - 2 * S, CX, my + 4 * S], 0, 180, fill=ink, width=2 * S)
    d.arc([CX, my - 2 * S, CX + 5 * S, my + 4 * S], 0, 180, fill=ink, width=2 * S)

    return img.resize((128, 128), Image.LANCZOS)


def draw_human_frame(w: int, h: int, jacket_col, shirt_col, hair_col, pants_col,
                     step_phase: float, backpack: bool = False, lanyard_gold: bool = False,
                     luggage: bool = False, mug: bool = False, wave: bool = False,
                     phone_pose: bool = False, sit_pose: bool = False) -> Image.Image:
    # Draw cleanly in canonical 128x192 space then compose cleanly centered into w x h (160x256)
    cw, ch = 160, 256
    S = 3
    img = Image.new("RGBA", (cw * S, ch * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = (cw // 2) * S
    foot_y = (ch - 8) * S
    ink = (46, 38, 42, 255)
    skin = (242, 208, 182, 255)

    # Legs / trousers scaled nicely so figure height ~ 215px in 256px cell
    stride = 0.0 if (sit_pose or phone_pose) else math.sin(step_phase) * 12 * S
    leg_h = 62 * S if sit_pose else 78 * S
    torso_lift = 14 * S if sit_pose else 0
    for side, ox in ((-1, -stride), (1, stride)):
        lx = cx + side * 11 * S + ox * 0.45
        ly0 = foot_y - leg_h
        d.rounded_rectangle([lx - 8 * S, ly0, lx + 8 * S, foot_y - 5 * S], radius=5 * S, fill=pants_col, outline=ink, width=3 * S)
        d.rounded_rectangle([lx - 9 * S, foot_y - 12 * S, lx + 12 * S, foot_y], radius=5 * S, fill=(224, 218, 208, 255), outline=ink, width=3 * S)

    if luggage:
        sx0 = cx - 44 * S
        d.line([(sx0 + 13 * S, foot_y - 74 * S), (sx0 + 13 * S, foot_y - 46 * S)], fill=(120, 126, 138, 255), width=4 * S)
        d.rounded_rectangle([sx0, foot_y - 48 * S, sx0 + 26 * S, foot_y - 8 * S], radius=5 * S, fill=(92, 118, 148, 255), outline=ink, width=3 * S)
        d.ellipse([sx0 + 3 * S, foot_y - 9 * S, sx0 + 11 * S, foot_y - 1 * S], fill=(48, 48, 54, 255))
        d.ellipse([sx0 + 16 * S, foot_y - 9 * S, sx0 + 24 * S, foot_y - 1 * S], fill=(48, 48, 54, 255))

    if backpack:
        d.rounded_rectangle([cx - 30 * S, foot_y - 142 * S + torso_lift, cx - 10 * S, foot_y - 86 * S + torso_lift], radius=7 * S, fill=(166, 118, 66, 255), outline=ink, width=3 * S)

    # Torso (tailored jacket over shirt)
    ty0, ty1 = foot_y - 148 * S + torso_lift, foot_y - 72 * S + torso_lift
    d.polygon([
        (cx - 22 * S, ty0 + 6 * S),
        (cx - 13 * S, ty0),
        (cx + 13 * S, ty0),
        (cx + 22 * S, ty0 + 6 * S),
        (cx + 20 * S, ty1),
        (cx - 20 * S, ty1),
    ], fill=jacket_col, outline=ink, width=3 * S)
    d.polygon([(cx - 8 * S, ty0), (cx + 8 * S, ty0), (cx, ty0 + 30 * S)], fill=shirt_col)
    d.line([(cx - 9 * S, ty0 + 1 * S), (cx, ty0 + 21 * S), (cx + 9 * S, ty0 + 1 * S)], fill=ink, width=2 * S)
    if lanyard_gold:
        d.line([(cx - 6 * S, ty0 + 3 * S), (cx, ty0 + 32 * S), (cx + 6 * S, ty0 + 3 * S)], fill=(238, 190, 62, 255), width=4 * S)

    # Arms
    arm_sw = 0.0 if (sit_pose or phone_pose or wave) else math.sin(step_phase) * 8 * S
    d.polygon([
        (cx - 23 * S, ty0 + 6 * S), (cx - 17 * S, ty0 + 8 * S),
        (cx - 21 * S - arm_sw * 0.2, ty0 + 58 * S), (cx - 29 * S - arm_sw * 0.2, ty0 + 55 * S),
    ], fill=jacket_col, outline=ink, width=3 * S)
    d.ellipse([cx - 29 * S - arm_sw * 0.2, ty0 + 53 * S, cx - 20 * S - arm_sw * 0.2, ty0 + 62 * S], fill=skin, outline=ink, width=2 * S)

    if wave:
        # Raised friendly wave arm
        d.polygon([
            (cx + 18 * S, ty0 + 8 * S), (cx + 24 * S, ty0 + 12 * S),
            (cx + 38 * S, ty0 - 22 * S), (cx + 31 * S, ty0 - 26 * S),
        ], fill=jacket_col, outline=ink, width=3 * S)
        d.ellipse([cx + 29 * S, ty0 - 30 * S, cx + 39 * S, ty0 - 20 * S], fill=skin, outline=ink, width=2 * S)
    elif phone_pose:
        # Holding phone gently near cheek/chest
        d.polygon([
            (cx + 17 * S, ty0 + 8 * S), (cx + 23 * S, ty0 + 6 * S),
            (cx + 26 * S, ty0 + 34 * S), (cx + 16 * S, ty0 + 36 * S),
        ], fill=jacket_col, outline=ink, width=3 * S)
        d.rounded_rectangle([cx + 14 * S, ty0 + 16 * S, cx + 24 * S, ty0 + 32 * S], radius=2 * S, fill=(240, 242, 255, 255), outline=ink, width=2 * S)
    else:
        d.polygon([
            (cx + 17 * S, ty0 + 8 * S), (cx + 23 * S, ty0 + 6 * S),
            (cx + 29 * S + arm_sw * 0.2, ty0 + 55 * S), (cx + 21 * S + arm_sw * 0.2, ty0 + 58 * S),
        ], fill=jacket_col, outline=ink, width=3 * S)
        d.ellipse([cx + 20 * S + arm_sw * 0.2, ty0 + 53 * S, cx + 29 * S + arm_sw * 0.2, ty0 + 62 * S], fill=skin, outline=ink, width=2 * S)
        if mug:
            mx, my = cx + 28 * S, ty0 + 51 * S
            d.rounded_rectangle([mx - 6 * S, my - 8 * S, mx + 8 * S, my + 8 * S], radius=3 * S, fill=(228, 222, 212, 255), outline=ink, width=2 * S)

    # Head (~24% height, gentle anime proportion + layered bangs)
    hy0, hy1 = ty0 - 58 * S, ty0 + 3 * S
    d.ellipse([cx - 26 * S, hy0 - 4 * S, cx + 26 * S, hy1 - 10 * S], fill=hair_col, outline=ink, width=3 * S)
    d.ellipse([cx - 21 * S, hy0 + 6 * S, cx + 21 * S, hy1], fill=skin, outline=ink, width=3 * S)
    d.polygon([
        (cx - 23 * S, hy0 + 23 * S),
        (cx - 18 * S, hy0 + 12 * S),
        (cx - 12 * S, hy0 + 25 * S),
        (cx - 4 * S, hy0 + 14 * S),
        (cx + 4 * S, hy0 + 26 * S),
        (cx + 13 * S, hy0 + 15 * S),
        (cx + 20 * S, hy0 + 24 * S),
        (cx + 24 * S, hy0 + 19 * S),
        (cx + 20 * S, hy0 + 1 * S),
        (cx - 20 * S, hy0 + 1 * S),
    ], fill=hair_col)
    d.line([
        (cx - 21 * S, hy0 + 22 * S), (cx - 16 * S, hy0 + 13 * S),
        (cx - 11 * S, hy0 + 24 * S), (cx - 3 * S, hy0 + 14 * S),
        (cx + 5 * S, hy0 + 25 * S), (cx + 13 * S, hy0 + 16 * S),
        (cx + 20 * S, hy0 + 23 * S),
    ], fill=ink, width=2 * S)

    ey = hy0 + 32 * S
    for sx in (-1, 1):
        ex = cx + sx * 8.5 * S
        d.ellipse([ex - 3.3 * S, ey - 4.2 * S, ex + 3.3 * S, ey + 4.2 * S], fill=(42, 34, 34, 255))
        d.ellipse([ex - 1.6 * S, ey - 2.8 * S, ex + 0.9 * S, ey - 0.3 * S], fill=(255, 255, 255, 255))
        d.ellipse([cx + sx * 13 * S - 4 * S, ey + 5 * S, cx + sx * 13 * S + 4 * S, ey + 10 * S], fill=(238, 152, 138, 150))
    d.arc([cx - 4 * S, ey + 8 * S, cx + 4 * S, ey + 14 * S], 15, 165, fill=(138, 86, 72, 255), width=2 * S)

    return img.resize((w, h), Image.LANCZOS)


def build_characters():
    # Kuning 6 frames (768x128): 0 idle, 1 idle blink, 2 walk L, 3 walk R, 4 air jump, 5 happy
    k_frames = [
        draw_kuning_frame(64, 120, 1.0, 1.0, 0.0, False, False, False),
        draw_kuning_frame(64, 120, 1.02, 0.98, 0.0, True, False, False),
        draw_kuning_frame(64, 120, 0.96, 1.04, 1.4, False, False, False),
        draw_kuning_frame(64, 120, 0.96, 1.04, 4.5, False, False, False),
        draw_kuning_frame(64, 120, 0.92, 1.10, 2.5, False, False, True),
        draw_kuning_frame(64, 120, 1.05, 0.96, 0.0, False, True, False),
    ]
    sheet_k = Image.new("RGBA", (768, 128), (0, 0, 0, 0))
    for i, fr in enumerate(k_frames):
        sheet_k.paste(fr, (i * 128, 0))
    sheet_k.save(os.path.join(CHAR_DIR, "kuning_sheet.png"))

    # Adwa 5 frames (800x256): 0 idle, 1 walk A, 2 walk B, 3 suitcase walk, 4 phone/write
    sheet_a = Image.new("RGBA", (800, 256), (0, 0, 0, 0))
    a_configs = [
        dict(step_phase=0.0, backpack=True, luggage=False, phone_pose=False),
        dict(step_phase=1.2, backpack=True, luggage=False, phone_pose=False),
        dict(step_phase=4.4, backpack=True, luggage=False, phone_pose=False),
        dict(step_phase=2.2, backpack=True, luggage=True, phone_pose=False),
        dict(step_phase=0.0, backpack=True, luggage=False, phone_pose=True),
    ]
    for i, cfg in enumerate(a_configs):
        fr = draw_human_frame(
            160, 256,
            jacket_col=(68, 86, 118, 255),
            shirt_col=(236, 228, 210, 255),
            hair_col=(48, 40, 44, 255),
            pants_col=(52, 56, 72, 255),
            **cfg,
        )
        sheet_a.paste(fr, (i * 160, 0))
    sheet_a.save(os.path.join(CHAR_DIR, "adwa_sheet.png"))

    # Kakak Tingkat 2 frames (320x256): 0 idle, 1 friendly wave
    sheet_kk = Image.new("RGBA", (320, 256), (0, 0, 0, 0))
    for i, wv in enumerate([False, True]):
        fr = draw_human_frame(
            160, 256,
            jacket_col=(44, 62, 102, 255),
            shirt_col=(232, 224, 208, 255),
            hair_col=(52, 42, 40, 255),
            pants_col=(46, 48, 60, 255),
            step_phase=0.0,
            lanyard_gold=True,
            wave=wv,
        )
        sheet_kk.paste(fr, (i * 160, 0))
    sheet_kk.save(os.path.join(CHAR_DIR, "kakak_sheet.png"))

    # Roommate 3 frames (480x256): 0 walk A, 1 walk B, 2 sit typing/coffee
    sheet_rm = Image.new("RGBA", (480, 256), (0, 0, 0, 0))
    rm_configs = [
        dict(step_phase=1.0, mug=True, sit_pose=False),
        dict(step_phase=4.2, mug=True, sit_pose=False),
        dict(step_phase=0.0, mug=True, sit_pose=True),
    ]
    for i, cfg in enumerate(rm_configs):
        fr = draw_human_frame(
            160, 256,
            jacket_col=(92, 118, 104, 255),
            shirt_col=(218, 212, 198, 255),
            hair_col=(44, 38, 38, 255),
            pants_col=(56, 58, 72, 255),
            **cfg,
        )
        sheet_rm.paste(fr, (i * 160, 0))
    sheet_rm.save(os.path.join(CHAR_DIR, "roommate_sheet.png"))


def main():
    build_hero_paintings()
    build_seamless_surfaces()
    build_signboards_and_novel_props()
    build_characters()
    print("process_realistic_k1.py completed successfully!")


if __name__ == "__main__":
    main()
