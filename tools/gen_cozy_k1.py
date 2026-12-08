"""
Generator aset HD-2.5D Cozy & Clean untuk Kenangan 1 (Takdir yang Tak Menyapa).
Gaya: Cute, clean, sinematik hangat dengan aksen palet kuning-keemasan,
serta arsitektur akurat landmark kampus ITERA (Gerbang ITERA, Embung A, Gedung E,
GKU 1, Lab Tapis, dan Asrama TB2).

Jalankan: python tools/gen_cozy_k1.py
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_K1 = os.path.join(ROOT, "art", "cozy3d", "k1")
OUT_CH = os.path.join(ROOT, "art", "cozy3d", "chars")
FONT_NUNITO = os.path.join(ROOT, "fonts", "Nunito-Variable.ttf")
FONT_KALAM = os.path.join(ROOT, "fonts", "Kalam-Bold.ttf")

os.makedirs(OUT_K1, exist_ok=True)
os.makedirs(OUT_CH, exist_ok=True)


def hex_c(h: str, a: int = 255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp_c(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(len(c1)))


def new_img(w: int, h: int, fill=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), fill)


def down_aa(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    return img.resize((target_w, target_h), Image.Resampling.LANCZOS)


def save_k1(name: str, img: Image.Image):
    img.save(os.path.join(OUT_K1, name))


def save_char(name: str, img: Image.Image):
    img.save(os.path.join(OUT_CH, name))


def get_font(path: str, size: int, weight: int = 700):
    f = ImageFont.truetype(path, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def grad_v(w: int, h: int, stops):
    img = new_img(w, h)
    d = ImageDraw.Draw(img)
    for y in range(h):
        yf = y / max(1, h - 1)
        i = 0
        while i < len(stops) - 2 and yf > stops[i + 1][0]:
            i += 1
        y0, c0 = stops[i]
        y1, c1 = stops[i + 1]
        t = (yf - y0) / max(1e-5, y1 - y0)
        d.line([(0, y), (w - 1, y)], fill=lerp_c(c0, c1, t))
    return img


def soft_cloud(img: Image.Image, cx: int, cy: int, rx: int, ry: int, col_hi, col_sh):
    d = ImageDraw.Draw(img)
    blobs = [
        (cx - rx * 0.55, cy + ry * 0.2, rx * 0.45, ry * 0.72),
        (cx + rx * 0.55, cy + ry * 0.22, rx * 0.42, ry * 0.68),
        (cx - rx * 0.15, cy - ry * 0.25, rx * 0.55, ry * 0.85),
        (cx + rx * 0.2, cy - ry * 0.1, rx * 0.48, ry * 0.78),
        (cx, cy + ry * 0.28, rx * 0.9, ry * 0.52),
    ]
    for bx, by, brx, bry in blobs:
        d.ellipse([bx - brx, by - bry + 4, bx + brx, by + bry + 4], fill=col_sh)
    for bx, by, brx, bry in blobs:
        d.ellipse([bx - brx, by - bry, bx + brx, by + bry], fill=col_hi)


# =========================================================================
# 1. KARAKTER CUTE & CLEAN (2x supersampled)
# =========================================================================

def make_kuning_sheet():
    # 6 frames x 128x128 = 768x128
    W, H = 128, 128
    SS = 2
    sheet = new_img(W * 6, H)

    outline = hex_c("#B86E1A")
    shade = hex_c("#F2A81D")
    base = hex_c("#FFE15A")
    cream = hex_c("#FFF7B2")
    eye = hex_c("#331E2E")
    cheek = hex_c("#FF8E8E", 170)
    mouth = hex_c("#A64B38")
    foot = hex_c("#E89218")

    for f in range(6):
        fr = new_img(W * SS, H * SS)
        d = ImageDraw.Draw(fr)
        sq = 0.0
        bob = 0.0
        fl = 0.0
        fr_y = 0.0
        tuft_lean = 0.0
        if f == 1:
            sq = 4.0
        elif f == 2:
            bob = -6.0
            fl = -6.0
            fr_y = 3.0
            tuft_lean = -6.0
        elif f == 3:
            bob = -6.0
            fl = 3.0
            fr_y = -6.0
            tuft_lean = -4.0
        elif f == 4:
            bob = -14.0
            sq = -6.0
            tuft_lean = -12.0
        elif f == 5:
            bob = -5.0
            sq = 2.0

        cx = 128.0
        cy = 152.0 + bob + sq * 0.4
        rx = 66.0 + sq
        ry = 58.0 - sq

        # soft shadow under Kuning (subtle)
        d.ellipse([cx - rx * 0.85, 224, cx + rx * 0.85, 240], fill=hex_c("#3B2D18", 45))

        # stubby mochi feet (bottom around y=236 -> 118 in 128px frame)
        d.ellipse([cx - 38, 214 + fl, cx - 12, 236 + fl], fill=foot, outline=outline, width=4)
        d.ellipse([cx + 12, 214 + fr_y, cx + 38, 236 + fr_y], fill=foot, outline=outline, width=4)

        # plump inkdrop body
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=shade, outline=outline, width=5)
        d.ellipse([cx - rx + 4, cy - ry + 2, cx + rx - 4, cy + ry - 12], fill=base)

        # curved inkdrop tuft (top)
        tx = cx + tuft_lean
        ty = cy - ry + 6
        tuft_pts = [
            (tx - 16, ty + 8),
            (tx - 8, ty - 24),
            (tx + 14, ty - 34),
            (tx + 22, ty - 22),
            (tx + 14, ty + 8),
        ]
        d.polygon(tuft_pts, fill=base, outline=outline)
        d.line([tuft_pts[0], tuft_pts[1], tuft_pts[2], tuft_pts[3], tuft_pts[4]], fill=outline, width=5, joint="curve")
        d.polygon([(tx - 12, ty + 6), (tx - 5, ty - 18), (tx + 12, ty - 27), (tx + 16, ty - 18), (tx + 10, ty + 8)], fill=base)

        # glossy highlight crescent
        d.ellipse([cx - rx + 18, cy - ry + 14, cx - rx + 48, cy - ry + 34], fill=cream)
        d.ellipse([cx - rx + 52, cy - ry + 16, cx - rx + 64, cy - ry + 26], fill=hex_c("#FFFFFF", 220))

        # rosy cheeks
        d.ellipse([cx - 46, cy + 4, cx - 26, cy + 18], fill=cheek)
        d.ellipse([cx + 26, cy + 4, cx + 46, cy + 18], fill=cheek)

        # big sparkling cute eyes & mouth
        ey = cy - 6
        if f == 5:  # happy ^^
            for sx in (-24, 24):
                d.arc([cx + sx - 12, ey - 10, cx + sx + 12, ey + 14], 200, 340, fill=eye, width=6)
            d.chord([cx - 10, ey + 8, cx + 10, ey + 26], 0, 180, fill=mouth)
        else:
            for sx in (-24, 24):
                d.ellipse([cx + sx - 9, ey - 12, cx + sx + 9, ey + 11], fill=eye)
                d.ellipse([cx + sx - 5, ey - 8, cx + sx + 1, ey - 1], fill=hex_c("#FFFFFF"))
                d.ellipse([cx + sx + 2, ey + 2, cx + sx + 6, ey + 6], fill=hex_c("#FFFFFF", 210))
            # cute 'w' smile
            d.arc([cx - 12, ey + 6, cx, ey + 18], 10, 170, fill=mouth, width=4)
            d.arc([cx, ey + 6, cx + 12, ey + 18], 10, 170, fill=mouth, width=4)

        sheet.paste(down_aa(fr, W, H), (f * W, 0))
    save_char("kuning_sheet.png", sheet)


def _draw_cozy_person(
    body=hex_c("#26294A"),
    shade=hex_c("#1B1E38"),
    rim=hex_c("#FFE49E"),
    shirt=hex_c("#383E6B"),
    skirt=False,
    hijab=False,
    backpack=False,
    stride=0,
    wave=False,
    suitcase=False,
    phone_glow=False,
    laptop_glow=False,
    sit=False,
):
    W, H = 192, 256
    SS = 2
    fr = new_img(W * SS, H * SS)
    d = ImageDraw.Draw(fr)
    cx = W
    foot_y = 502

    if sit:
        hip_y = 394
        d.rounded_rectangle([cx - 22, hip_y - 6, cx + 44, hip_y + 20], radius=10, fill=body)
        d.rounded_rectangle([cx + 22, hip_y, cx + 46, foot_y - 10], radius=10, fill=shade)
        d.ellipse([cx + 22, foot_y - 18, cx + 58, foot_y], fill=shade)
    else:
        hip_y = 324
        lx = cx - 14 + stride * 24
        rx = cx + 14 - stride * 24
        if skirt:
            d.polygon([(cx - 28, hip_y - 10), (cx + 28, hip_y - 10), (cx + 42 + stride * 4, 456), (cx - 42 + stride * 4, 456)], fill=body)
            d.line([(cx - 38 + stride * 4, 456), (cx + 38 + stride * 4, 456)], fill=rim, width=3)
            d.line([(cx - 12, 448), (lx, foot_y - 8)], fill=shade, width=16)
            d.line([(cx + 12, 448), (rx, foot_y - 8)], fill=body, width=16)
        else:
            d.line([(cx - 12, hip_y), (lx, foot_y - 10)], fill=shade, width=18)
            d.line([(cx + 12, hip_y), (rx, foot_y - 10)], fill=body, width=18)
        d.ellipse([lx - 10, foot_y - 16, lx + 20, foot_y], fill=shade)
        d.ellipse([rx - 10, foot_y - 16, rx + 24, foot_y], fill=body)
        d.arc([rx - 8, foot_y - 16, rx + 24, foot_y], 280, 355, fill=rim, width=3)

    sh_y = 212 if not sit else 274
    # torso (soft rounded cozy jacket/shirt)
    d.polygon([(cx - 30, sh_y), (cx + 30, sh_y), (cx + 26, hip_y + 8), (cx - 26, hip_y + 8)], fill=shirt)
    d.ellipse([cx - 32, sh_y - 6, cx + 32, sh_y + 24], fill=shirt)
    d.line([(cx + 28, sh_y + 6), (cx + 26, hip_y + 2)], fill=rim, width=4)
    d.arc([cx - 32, sh_y - 6, cx + 32, sh_y + 24], 210, 345, fill=rim, width=4)

    if backpack:
        d.rounded_rectangle([cx - 60, sh_y + 8, cx - 26, hip_y - 8], radius=14, fill=hex_c("#383E6B"), outline=shade, width=3)
        # butter-yellow / warm honey backpack accent
        d.rounded_rectangle([cx - 56, sh_y + 18, cx - 44, sh_y + 62], radius=5, fill=hex_c("#FFD45C"))
        d.line([(cx - 26, sh_y + 8), (cx - 6, sh_y + 34)], fill=hex_c("#FFD45C"), width=6)

    # arms
    if wave:
        d.line([(cx + 24, sh_y + 16), (cx + 58, sh_y - 42)], fill=shirt, width=15)
        d.ellipse([cx + 48, sh_y - 58, cx + 68, sh_y - 38], fill=rim)
        # books held on front
        d.rounded_rectangle([cx - 10, sh_y + 38, cx + 32, sh_y + 76], radius=5, fill=hex_c("#FFE18A"), outline=hex_c("#6B5344"), width=3)
    elif suitcase:
        d.line([(cx - 20, sh_y + 20), (cx - 62, hip_y + 26)], fill=shirt, width=14)
        d.rounded_rectangle([cx - 110, hip_y + 24, cx - 52, foot_y - 14], radius=10, fill=hex_c("#F5D882"), outline=hex_c("#9C6B30"), width=4)
        d.ellipse([cx - 98, foot_y - 16, cx - 84, foot_y], fill=shade)
        d.ellipse([cx - 72, foot_y - 16, cx - 58, foot_y], fill=shade)
    elif phone_glow:
        d.line([(cx + 18, sh_y + 20), (cx + 46, sh_y + 44)], fill=shirt, width=14)
        d.rounded_rectangle([cx + 42, sh_y + 16, cx + 60, sh_y + 48], radius=4, fill=hex_c("#FFF0B8"), outline=hex_c("#6B82B8"), width=2)
    elif laptop_glow:
        d.line([(cx + 16, sh_y + 20), (cx + 44, sh_y + 52)], fill=shirt, width=14)
        d.polygon([(cx + 46, sh_y + 54), (cx + 76, sh_y + 54), (cx + 84, sh_y + 14), (cx + 54, sh_y + 14)], fill=hex_c("#BEEBFF"), outline=hex_c("#384A70"), width=3)
    else:
        sw = stride * 18
        d.line([(cx + 18, sh_y + 16), (cx + 26 + sw, hip_y + 18)], fill=shirt, width=14)

    # head & hair
    hy = sh_y - 44
    d.rectangle([cx - 10, sh_y - 18, cx + 10, sh_y + 4], fill=body)
    if hijab:
        d.ellipse([cx - 34, hy - 34, cx + 34, hy + 34], fill=body)
        d.polygon([(cx - 34, hy + 10), (cx + 34, hy + 10), (cx + 40, sh_y + 40), (cx - 40, sh_y + 40)], fill=body)
        d.arc([cx - 34, hy - 34, cx + 34, hy + 34], 235, 35, fill=rim, width=4)
    else:
        d.ellipse([cx - 28, hy - 28, cx + 28, hy + 28], fill=body)
        # cute soft rounded hair silhouette
        d.ellipse([cx - 34, hy - 38, cx + 26, hy + 4], fill=shade)
        d.ellipse([cx - 8, hy - 42, cx + 32, hy - 8], fill=shade)
        d.arc([cx - 30, hy - 36, cx + 32, hy + 24], 260, 35, fill=rim, width=4)
    return down_aa(fr, W, H)


def make_character_sheets():
    # Adwa (5 frames)
    adwa = new_img(192 * 5, 256)
    adwa.paste(_draw_cozy_person(backpack=True, stride=0), (0, 0))
    adwa.paste(_draw_cozy_person(backpack=True, stride=1), (192, 0))
    adwa.paste(_draw_cozy_person(backpack=True, stride=-1), (384, 0))
    adwa.paste(_draw_cozy_person(backpack=False, stride=1, suitcase=True), (576, 0))
    adwa.paste(_draw_cozy_person(backpack=True, stride=0, phone_glow=True, rim=hex_c("#FFE8A6")), (768, 0))
    save_char("adwa_sheet.png", adwa)

    # Kakak tingkat (2 frames)
    kakak = new_img(192 * 2, 256)
    kakak.paste(_draw_cozy_person(shirt=hex_c("#3C3866"), skirt=True, hijab=True, wave=False), (0, 0))
    kakak.paste(_draw_cozy_person(shirt=hex_c("#3C3866"), skirt=True, hijab=True, wave=True), (192, 0))
    save_char("kakak_sheet.png", kakak)

    # Roommate (3 frames)
    rm = new_img(192 * 3, 256)
    rm.paste(_draw_cozy_person(shirt=hex_c("#343F6E"), rim=hex_c("#FFE6A0"), stride=0), (0, 0))
    rm.paste(_draw_cozy_person(shirt=hex_c("#343F6E"), rim=hex_c("#FFE6A0"), stride=1), (192, 0))
    rm.paste(_draw_cozy_person(shirt=hex_c("#2B3660"), rim=hex_c("#BCEBFF"), sit=True, laptop_glow=True), (384, 0))
    save_char("roommate_sheet.png", rm)


# =========================================================================
# 2. TEKSTUR PERMUKAAN BERSIH (TANPA GARIS DINDING)
# =========================================================================

def make_clean_surfaces():
    rng = random.Random(404)

    # Asphalt boulevard clean (256x256, 1 white dashed line in center)
    road = new_img(256, 256, hex_c("#464A62"))
    d = ImageDraw.Draw(road)
    for _ in range(280):
        x, y = rng.randint(0, 255), rng.randint(0, 255)
        d.ellipse([x, y, x + 2, y + 2], fill=hex_c("#3D4157") if rng.random() < 0.5 else hex_c("#525772"))
    d.rounded_rectangle([18, 122, 108, 134], radius=3, fill=hex_c("#FFF8E6"))
    d.rounded_rectangle([146, 122, 236, 134], radius=3, fill=hex_c("#FFF8E6"))
    save_k1("asphalt_clean.png", road)

    # ITERA black-and-white striped boulevard curb (256x64)
    curb = new_img(256, 64, hex_c("#F5F2EB"))
    dc = ImageDraw.Draw(curb)
    for i in range(4):
        col = hex_c("#F7F4EC") if i % 2 == 0 else hex_c("#3A3F54")
        dc.rectangle([i * 64, 0, (i + 1) * 64 - 1, 63], fill=col)
    dc.line([(0, 2), (255, 2)], fill=hex_c("#FFFFFF", 160), width=3)
    save_k1("curb_itera.png", curb)

    # Sidewalk cream conblock (128x128)
    sw = new_img(128, 128, hex_c("#E2D6C5"))
    ds = ImageDraw.Draw(sw)
    for y in range(0, 128, 32):
        ds.line([(0, y), (127, y)], fill=hex_c("#C8B9A6"), width=2)
        off = 32 if (y // 32) % 2 else 0
        for x in range(off, 128, 64):
            ds.line([(x, y), (x, y + 31)], fill=hex_c("#C8B9A6"), width=2)
    save_k1("sidewalk_cream.png", sw)

    # Sunny pastel meadow grass with tiny yellow wildflowers (128x128)
    gr = new_img(128, 128, hex_c("#6AA36F"))
    dg = ImageDraw.Draw(gr)
    for _ in range(180):
        x, y = rng.randint(0, 124), rng.randint(0, 124)
        dg.ellipse([x, y, x + 5, y + 3], fill=hex_c("#7DB87B") if rng.random() < 0.55 else hex_c("#598D61"))
    for fx, fy in [(22, 26), (78, 44), (42, 92), (104, 102)]:
        dg.ellipse([fx - 3, fy - 3, fx + 3, fy + 3], fill=hex_c("#FFE868"))
        dg.point((fx, fy), fill=hex_c("#F29E24"))
    save_k1("grass_sunny.png", gr)

    # Smooth vanilla cream dorm plaster (NO horizontal stripes!)
    pc = new_img(128, 128, hex_c("#EFE0CA"))
    dpc = ImageDraw.Draw(pc)
    for _ in range(90):
        x, y = rng.randint(0, 127), rng.randint(0, 127)
        dpc.ellipse([x, y, x + 2, y + 2], fill=hex_c("#E8D6BC", 110))
    save_k1("plaster_cream.png", pc)

    # Smooth cozy twilight-lavender night room plaster (NO stripes!)
    pn = new_img(128, 128, hex_c("#3E3B68"))
    dpn = ImageDraw.Draw(pn)
    for _ in range(90):
        x, y = rng.randint(0, 127), rng.randint(0, 127)
        dpn.ellipse([x, y, x + 2, y + 2], fill=hex_c("#36335E", 120))
    save_k1("plaster_night.png", pn)

    # Warm apricot-cream floor tile
    tw = new_img(128, 128, hex_c("#E2CEBC"))
    dtw = ImageDraw.Draw(tw)
    dtw.rectangle([0, 0, 127, 127], outline=hex_c("#C8B09E"), width=2)
    dtw.line([(64, 0), (64, 127)], fill=hex_c("#C8B09E"), width=2)
    dtw.line([(0, 64), (127, 64)], fill=hex_c("#C8B09E"), width=2)
    save_k1("tile_warm.png", tw)

    # Night room floor tile (cozy slate-blue)
    tn = new_img(128, 128, hex_c("#4C5488"))
    dtn = ImageDraw.Draw(tn)
    dtn.rectangle([0, 0, 127, 127], outline=hex_c("#39406E"), width=2)
    dtn.line([(64, 0), (64, 127)], fill=hex_c("#39406E"), width=2)
    dtn.line([(0, 64), (127, 64)], fill=hex_c("#39406E"), width=2)
    save_k1("tile_night.png", tn)

    # Honey wood grain
    wd = new_img(128, 128, hex_c("#C98E5B"))
    dwd = ImageDraw.Draw(wd)
    for y in range(6, 128, 14):
        dwd.line([(0, y), (127, y)], fill=hex_c("#B87D4B"), width=2)
    save_k1("wood_honey.png", wd)

    # Soft ceiling
    ce = new_img(128, 128, hex_c("#DFD5CA"))
    dce = ImageDraw.Draw(ce)
    dce.rectangle([0, 0, 127, 127], outline=hex_c("#C9BDB2"), width=2)
    save_k1("ceiling_soft.png", ce)

    # Chocolate terracotta hipped roof tiles for TB2
    rf = new_img(128, 128, hex_c("#69463B"))
    drf = ImageDraw.Draw(rf)
    for y in range(0, 128, 16):
        drf.line([(0, y), (127, y)], fill=hex_c("#4F332B"), width=2)
    for x in range(0, 128, 24):
        drf.line([(x, 0), (x, 127)], fill=hex_c("#5A3B31"), width=2)
    save_k1("roof_brown.png", rf)

    # Textured grey natural stone cladding for TB2 corner pilasters
    st = new_img(128, 128, hex_c("#7E808A"))
    dst = ImageDraw.Draw(st)
    for y in range(0, 128, 20):
        dst.line([(0, y), (127, y)], fill=hex_c("#646670"), width=2)
        off = 22 if (y // 20) % 2 else 0
        for x in range(off, 128, 44):
            dst.line([(x, y), (x, y + 19)], fill=hex_c("#646670"), width=2)
    save_k1("stone_pilaster.png", st)


# =========================================================================
# 3. ARSITEKTUR RESMI KAMPUS ITERA (LAMPUNG)
# =========================================================================

def make_itera_landmarks():
    # A. Gerbang ITERA lintel (640x96): putih bersih + tulisan tegas "INSTITUT TEKNOLOGI SUMATERA"
    gl = new_img(640, 96, hex_c("#FAF6EE"))
    d = ImageDraw.Draw(gl)
    d.rectangle([0, 0, 639, 95], fill=hex_c("#FAF6EE"), outline=hex_c("#D8D0C2"), width=3)
    d.rectangle([0, 78, 639, 95], fill=hex_c("#E6DEC8"))
    d.rectangle([0, 0, 639, 8], fill=hex_c("#FFFFFF"))
    f_gate = get_font(FONT_NUNITO, 33, 800)
    txt = "INSTITUT TEKNOLOGI SUMATERA"
    tw = d.textlength(txt, font=f_gate)
    d.text(((640 - tw) / 2 + 2, 24), txt, font=f_gate, fill=hex_c("#C8C0B4"))
    d.text(((640 - tw) / 2, 22), txt, font=f_gate, fill=hex_c("#FFFFFF"))
    # subtle warm dark outline on letters so white 3D letters read against bright sky
    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 2)]:
        d.text(((640 - tw) / 2 + dx, 22 + dy), txt, font=f_gate, fill=hex_c("#8E877E", 110))
    d.text(((640 - tw) / 2, 22), txt, font=f_gate, fill=hex_c("#3C425E"))
    save_k1("itera_gate_lintel.png", gl)

    # B. Golden curved ITERA crest emblem atop gate parapet (128x96)
    em = new_img(128, 96)
    de = ImageDraw.Draw(em)
    de.arc([16, 18, 112, 92], 195, 345, fill=hex_c("#E8A82E"), width=12)
    de.arc([24, 28, 104, 88], 200, 340, fill=hex_c("#FFE16B"), width=6)
    de.polygon([(64, 8), (74, 34), (64, 28), (54, 34)], fill=hex_c("#FFD44C"), outline=hex_c("#C8841E"))
    save_k1("itera_emblem_gold.png", em)

    # C. 2-story 5x5 white structural grid over dark reflective glass (256x256)
    gh = new_img(256, 256, hex_c("#364860"))
    dgh = ImageDraw.Draw(gh)
    # glass sky sheen
    for y in range(256):
        dgh.line([(0, y), (255, y)], fill=lerp_c(hex_c("#587898"), hex_c("#2B3A4E"), y / 255.0))
    # 5x5 white concrete mullions
    for i in range(6):
        p = int(i * 255 / 5)
        dgh.rectangle([p - 5, 0, p + 5, 255], fill=hex_c("#F7F3EA"))
        dgh.rectangle([0, p - 5, 255, p + 5], fill=hex_c("#F7F3EA"))
    # slatted lower row
    for y in range(208, 250, 7):
        dgh.line([(8, y), (248, y)], fill=hex_c("#D8D2C5"), width=3)
    save_k1("itera_gatehouse_grid.png", gh)

    # D. Central vertical white lattice screen (128x256)
    lt = new_img(128, 256)
    dlt = ImageDraw.Draw(lt)
    dlt.rectangle([0, 0, 127, 255], outline=hex_c("#FAF6EE"), width=6)
    for x in range(12, 124, 16):
        dlt.rectangle([x, 6, x + 5, 249], fill=hex_c("#F2EDE3"))
    for y in range(40, 240, 48):
        dlt.rectangle([6, y, 121, y + 4], fill=hex_c("#E6DFD2"))
    save_k1("itera_lattice.png", lt)

    # E. Gedung E ITERA (512x256): 3-story white modernist, slanted end frames & central louver portal
    ge = new_img(512, 256)
    gee = new_img(512, 256)
    dge = ImageDraw.Draw(ge)
    dgee = ImageDraw.Draw(gee)
    # dark reflective curtain wall glass body
    dge.polygon([(38, 28), (474, 28), (496, 255), (16, 255)], fill=hex_c("#3C5675"))
    # warm reflected window panels
    for row in (52, 118, 184):
        for col in range(52, 456, 36):
            if 185 <= col <= 305:
                continue
            lit = (row + col) % 7 == 0
            c = hex_c("#FFE8A6") if lit else hex_c("#6386AD")
            dge.rectangle([col, row, col + 28, row + 46], fill=c, outline=hex_c("#D8DFE8"), width=2)
            if lit:
                dgee.rectangle([col, row, col + 28, row + 46], fill=hex_c("#FFD978"))
    # outward-leaning slanted white concrete end frames & roof overhang
    dge.polygon([(12, 255), (38, 16), (62, 16), (36, 255)], fill=hex_c("#FAF6EE"), outline=hex_c("#D5CEC2"))
    dge.polygon([(476, 255), (450, 16), (474, 16), (500, 255)], fill=hex_c("#FAF6EE"), outline=hex_c("#D5CEC2"))
    dge.rectangle([28, 12, 484, 34], fill=hex_c("#FFFFFF"), outline=hex_c("#D5CEC2"))
    # floor bands
    for fy in (102, 168):
        dge.rectangle([32, fy, 480, fy + 10], fill=hex_c("#F4EFE6"))
    # iconic tilted white trapezoidal central entrance portal with dark-grey horizontal louvers
    dge.polygon([(176, 255), (196, 22), (316, 22), (336, 255)], fill=hex_c("#FAF6EE"), outline=hex_c("#CFC8BC"), width=3)
    dge.polygon([(198, 198), (212, 46), (300, 46), (314, 198)], fill=hex_c("#3A4252"))
    for ly in range(54, 194, 10):
        dge.line([(204, ly), (308, ly)], fill=hex_c("#6D788C"), width=4)
    # ground canopy & warm entrance glass
    dge.rectangle([168, 200, 344, 214], fill=hex_c("#FFFFFF"), outline=hex_c("#CFC8BC"))
    dge.rectangle([206, 214, 306, 255], fill=hex_c("#FFEBB0"))
    dgee.rectangle([206, 214, 306, 255], fill=hex_c("#FFE088"))
    save_k1("gedung_e_facade.png", ge)
    save_k1("gedung_e_emissive.png", gee)

    # F. GKU 1 ITERA (512x256): 4 lantai krem-putih, koridor terbuka railing putih, tulisan merah GEDUNG KULIAH UMUM 1
    gk = new_img(512, 256, hex_c("#F6EFE3"))
    gke = new_img(512, 256)
    dgk = ImageDraw.Draw(gk)
    dgke = ImageDraw.Draw(gke)
    # overhanging white roof fascia + red lettering
    dgk.rectangle([0, 0, 511, 34], fill=hex_c("#FFFFFF"), outline=hex_c("#D4CCC0"), width=2)
    f_gku = get_font(FONT_NUNITO, 17, 800)
    dgk.text((130, 8), "GEDUNG KULIAH UMUM 1", font=f_gku, fill=hex_c("#D43B3B"))
    # blue-white-gold ITERA emblem circle
    dgk.ellipse([98, 6, 120, 28], fill=hex_c("#264C96"), outline=hex_c("#FFD44C"), width=2)
    # 4 floors with open horizontal walkways + vertical piers
    for fl_idx in range(4):
        y0 = 40 + fl_idx * 52
        # recessed glass corridor wall
        dgk.rectangle([18, y0 + 4, 494, y0 + 36], fill=hex_c("#586E8A"))
        for wx in range(28, 480, 34):
            lit = (wx + fl_idx * 17) % 5 == 0
            wcol = hex_c("#FFE79E") if lit else hex_c("#7996B8")
            dgk.rectangle([wx, y0 + 6, wx + 22, y0 + 28], fill=wcol, outline=hex_c("#3C4C64"))
            if lit:
                dgke.rectangle([wx, y0 + 6, wx + 22, y0 + 28], fill=hex_c("#FFD972"))
        # open walkway slab & white horizontal railings on floors 2-4
        dgk.rectangle([8, y0 + 36, 504, y0 + 48], fill=hex_c("#EAE2D4"), outline=hex_c("#C8BEB0"))
        if fl_idx < 3:
            dgk.line([(16, y0 + 24), (496, y0 + 24)], fill=hex_c("#FFFFFF"), width=2)
            dgk.line([(16, y0 + 30), (496, y0 + 30)], fill=hex_c("#FFFFFF"), width=2)
    # vertical structural piers
    for px in (10, 166, 336, 492):
        dgk.rectangle([px, 34, px + 14, 255], fill=hex_c("#FAF6EE"), outline=hex_c("#D2C9BA"))
    save_k1("gku1_facade.png", gk)
    save_k1("gku1_emissive.png", gke)

    # G. Gedung Lab Tapis Accent Wing (320x256)
    lb = new_img(320, 256, hex_c("#F7F3EA"))
    lbe = new_img(320, 256)
    dlb = ImageDraw.Draw(lb)
    dlbe = ImageDraw.Draw(lbe)
    dlb.rectangle([0, 0, 319, 26], fill=hex_c("#FFFFFF"), outline=hex_c("#D2C9BA"), width=2)
    # glass windows left
    for ry in (42, 108, 174):
        for rx in (18, 66, 114):
            dlb.rectangle([rx, ry, rx + 36, ry + 42], fill=hex_c("#5F7FA6"), outline=hex_c("#3D4E68"), width=2)
    # iconic Lampung Tapis geometric diamond panel on right half (gold/yellow, charcoal, cream, coral)
    dlb.rectangle([168, 34, 306, 240], fill=hex_c("#3C4052"))
    cols_tp = [hex_c("#FFE066"), hex_c("#FAF6EE"), hex_c("#F08A5D"), hex_c("#F9C74F")]
    for row in range(6):
        for col in range(4):
            dx = 186 + col * 32
            dy = 52 + row * 32
            c = cols_tp[(row + col) % len(cols_tp)]
            dlb.polygon([(dx, dy - 13), (dx + 13, dy), (dx, dy + 13), (dx - 13, dy)], fill=c)
            if (row + col) % 4 == 0:
                dlbe.polygon([(dx, dy - 6), (dx + 6, dy), (dx, dy + 6), (dx - 6, dy)], fill=hex_c("#FFE88A"))
    save_k1("lab_tapis_facade.png", lb)
    save_k1("lab_tapis_emissive.png", lbe)

    # H. Embung A ITERA shoreline sign (256x80)
    es = new_img(256, 80)
    des = ImageDraw.Draw(es)
    des.rounded_rectangle([12, 50, 244, 78], radius=4, fill=hex_c("#DDD6CA"), outline=hex_c("#A69E92"), width=2)
    for bx in (42, 86, 130, 174, 214):
        des.rectangle([bx - 3, 40, bx + 3, 52], fill=hex_c("#2B2F3C"))
    f_emb = get_font(FONT_NUNITO, 36, 900)
    et = "EMBUNG A"
    etw = des.textlength(et, font=f_emb)
    des.text(((256 - etw) / 2 + 2, 10), et, font=f_emb, fill=hex_c("#7A1A1A"))
    des.text(((256 - etw) / 2, 8), et, font=f_emb, fill=hex_c("#E63946"))
    save_k1("embung_sign.png", es)

    # I. Asrama TB2 ITERA (512x448): 5 lantai krem-beige, pita lantai coklat-terakota, pilaster batu abu, tulisan TB 2
    tb = new_img(512, 448, hex_c("#F2E2CC"))
    tbe = new_img(512, 448)
    dtb = ImageDraw.Draw(tb)
    dtbe = ImageDraw.Draw(tbe)
    # 5 floors
    floor_h = 84
    for fl in range(5):
        y0 = 16 + fl * floor_h
        # chocolate-terracotta horizontal floor band
        dtb.rectangle([0, y0 + floor_h - 14, 511, y0 + floor_h - 1], fill=hex_c("#9C5B46"))
        dtb.line([(0, y0 + floor_h - 14), (511, y0 + floor_h - 14)], fill=hex_c("#C27E66"), width=2)
        if fl < 4:
            # paired window bays
            for bx in (68, 150, 276, 358):
                dtb.rectangle([bx, y0 + 14, bx + 62, y0 + 54], fill=hex_c("#8E5240"), outline=hex_c("#6B3B2E"), width=2)
                for sub in (bx + 4, bx + 34):
                    lit = (bx + fl * 13 + sub) % 3 != 0
                    col = hex_c("#FFE89C") if lit else hex_c("#697B98")
                    dtb.rectangle([sub, y0 + 18, sub + 24, y0 + 50], fill=col)
                    if lit:
                        dtbe.rectangle([sub, y0 + 18, sub + 24, y0 + 50], fill=hex_c("#FFD468"))
        else:
            # ground floor warm inviting entrance & lobby windows
            for bx in (68, 358):
                dtb.rectangle([bx, y0 + 14, bx + 62, y0 + 54], fill=hex_c("#FFE8A6"), outline=hex_c("#8E5240"), width=3)
                dtbe.rectangle([bx, y0 + 14, bx + 62, y0 + 54], fill=hex_c("#FFD670"))
            # warm glass lobby doors center
            dtb.rectangle([196, y0 + 10, 316, y0 + 82], fill=hex_c("#5C3D34"), outline=hex_c("#FAF0E0"), width=3)
            dtb.rectangle([204, y0 + 16, 308, y0 + 82], fill=hex_c("#FFF0B8"))
            dtbe.rectangle([204, y0 + 16, 308, y0 + 82], fill=hex_c("#FFE088"))
            dtb.line([(256, y0 + 16), (256, y0 + 82)], fill=hex_c("#6B483D"), width=4)

    # stone-clad corner & stairwell vertical pilasters
    for px0, pw in [(0, 44), (228, 34), (464, 48)]:
        dtb.rectangle([px0, 0, px0 + pw, 447], fill=hex_c("#8E909A"), outline=hex_c("#686A74"), width=2)
        for sy in range(0, 448, 22):
            dtb.line([(px0 + 2, sy), (px0 + pw - 2, sy)], fill=hex_c("#70727C"), width=2)
    # open stairwell railing bars on middle stairwell
    for ry in range(44, 410, 84):
        dtb.rectangle([232, ry, 258, ry + 42], fill=hex_c("#3C465E"))
        dtb.line([(232, ry + 18), (258, ry + 18)], fill=hex_c("#E8DFD2"), width=3)

    # bold "TB 2" lettering high on upper-right wall panel (authentic placement!)
    f_tb = get_font(FONT_NUNITO, 30, 900)
    dtb.rounded_rectangle([404, 16, 464, 54], radius=5, fill=hex_c("#FFF6E6"), outline=hex_c("#9C5B46"), width=2)
    dtb.text((412, 18), "TB 2", font=f_tb, fill=hex_c("#3C354C"))
    save_k1("tb2_facade.png", tb)
    save_k1("tb2_emissive.png", tbe)


# =========================================================================
# 4. LANGIT HALUS & KOTA MALAM
# =========================================================================

def make_skies():
    # Morning sky: soft sky-blue -> peach -> warm butter-yellow horizon
    sky_m = grad_v(640, 360, [
        (0.0, hex_c("#7BBDF0")),
        (0.42, hex_c("#B4D7F5")),
        (0.75, hex_c("#FFE8C6")),
        (1.0, hex_c("#FFF5C8")),
    ])
    for cx, cy, rx, ry in [(110, 92, 68, 22), (320, 64, 86, 26), (530, 108, 72, 22)]:
        soft_cloud(sky_m, cx, cy, rx, ry, hex_c("#FFFDF6", 225), hex_c("#EBD4D8", 160))
    save_k1("sky_morning.png", sky_m)

    # Rain afternoon dreamy pastel Shinkai blue
    sky_r = grad_v(640, 360, [
        (0.0, hex_c("#3A4F7C")),
        (0.45, hex_c("#5874A4")),
        (0.8, hex_c("#7D9BC2")),
        (1.0, hex_c("#A6BDD8")),
    ])
    for cx, cy, rx, ry in [(120, 74, 110, 30), (350, 56, 130, 34), (540, 88, 96, 26)]:
        soft_cloud(sky_r, cx, cy, rx, ry, hex_c("#8CA4C8", 140), hex_c("#34466E", 140))
    save_k1("sky_rain.png", sky_r)

    # Night sky with smooth glowing cream-gold moon & gentle stars
    sky_n = grad_v(640, 360, [
        (0.0, hex_c("#121B42")),
        (0.5, hex_c("#1E2C62")),
        (0.85, hex_c("#2E407E")),
        (1.0, hex_c("#405494")),
    ])
    rng = random.Random(1412)
    d = ImageDraw.Draw(sky_n)
    for _ in range(95):
        sx, sy = rng.randint(6, 634), rng.randint(6, 240)
        r = 2 if rng.random() < 0.25 else 1
        col = hex_c("#FFF4BE", 220) if rng.random() < 0.55 else hex_c("#DDF0FF", 210)
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=col)

    # smooth luminous moon + soft halo
    halo = new_img(640, 360)
    dh = ImageDraw.Draw(halo)
    mx, my, mr = 474, 102, 42
    dh.ellipse([mx - mr - 32, my - mr - 32, mx + mr + 32, my + mr + 32], fill=hex_c("#FFEFA8", 75))
    halo = halo.filter(ImageFilter.GaussianBlur(18))
    sky_n = Image.alpha_composite(sky_n, halo)
    dm = ImageDraw.Draw(sky_n)
    dm.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=hex_c("#FFF7D6"))
    dm.ellipse([mx - mr + 14, my - mr + 10, mx - mr + 30, my - mr + 24], fill=hex_c("#F4E7B6", 150))
    dm.ellipse([mx + 8, my + 8, mx + 26, my + 24], fill=hex_c("#F4E7B6", 130))
    save_k1("sky_night_moon.png", sky_n)

    # City skyline (640x220)
    w, h = 640, 220
    alb = new_img(w, h)
    emi = new_img(w, h)
    da = ImageDraw.Draw(alb)
    de = ImageDraw.Draw(emi)
    rng = random.Random(88)
    x = 0
    while x < w:
        bw = rng.randint(34, 68)
        bh = rng.randint(65, 185)
        col = hex_c("#1E2854") if rng.random() < 0.5 else hex_c("#263366")
        da.rectangle([x, h - bh, x + bw - 4, h], fill=col)
        for wy in range(h - bh + 12, h - 14, 14):
            for wx in range(x + 8, x + bw - 12, 10):
                if rng.random() < 0.44:
                    wc = hex_c("#FFE27A") if rng.random() < 0.72 else hex_c("#A6EAFF")
                    da.rectangle([wx, wy, wx + 4, wy + 7], fill=wc)
                    de.rectangle([wx, wy, wx + 4, wy + 7], fill=wc)
        x += bw
    save_k1("city_skyline.png", alb)
    save_k1("city_skyline_emissive.png", emi)


# =========================================================================
# 5. PROPS CUTE, POHON, INTERIORS & COLLECTIBLES (2x supersampled)
# =========================================================================

def make_nature_and_campus_props():
    # Tree A & B (fluffy Ghibli-style with warm yellow-green highlights)
    for name, w, h, c_sh, c_mid, c_hi in [
        ("tree_sunny_a.png", 256, 320, hex_c("#3C7058"), hex_c("#589669"), hex_c("#A9D876")),
        ("tree_sunny_b.png", 256, 300, hex_c("#447864"), hex_c("#68A674"), hex_c("#C8E47E")),
    ]:
        tr = new_img(w * 2, h * 2)
        d = ImageDraw.Draw(tr)
        # smooth curved trunk
        d.polygon([(w - 18, h * 2), (w + 18, h * 2), (w + 10, h), (w - 10, h)], fill=hex_c("#6E4E46"))
        blobs = [(w, 165, 118), (w - 86, 210, 78), (w + 86, 210, 78), (w - 50, 112, 82), (w + 52, 118, 76)]
        for bx, by, br in blobs:
            d.ellipse([bx - br, by - br, bx + br, by + br], fill=c_sh)
        for bx, by, br in blobs:
            d.ellipse([bx - br + 6, by - br - 8, bx + br - 6, by + br - 14], fill=c_mid)
        for bx, by, br in [(w - 48, 96, 52), (w + 42, 108, 46), (w - 82, 186, 42)]:
            d.ellipse([bx - br, by - br, bx + br, by + br], fill=c_hi)
        save_k1(name, down_aa(tr, w, h))

    # ITERA roadside palm tree (220x340)
    pm = new_img(440, 680)
    dp = ImageDraw.Draw(pm)
    dp.polygon([(204, 680), (236, 680), (228, 175), (212, 175)], fill=hex_c("#7D6B62"))
    for ang_deg in (-155, -125, -45, -15, 20, 160):
        rad = math.radians(ang_deg)
        ex = 220 + math.cos(rad) * 165
        ey = 175 + math.sin(rad) * 90 + 42
        dp.line([(220, 175), (220 + math.cos(rad) * 90, 175 + math.sin(rad) * 35), (ex, ey)], fill=hex_c("#5CA062"), width=24, joint="curve")
        dp.line([(220, 172), (220 + math.cos(rad) * 85, 172 + math.sin(rad) * 32)], fill=hex_c("#AEE076"), width=10)
    save_k1("palm_itera.png", down_aa(pm, 220, 340))

    # Cute foreground bush with yellow blossoms (220x120)
    bu = new_img(440, 240)
    db = ImageDraw.Draw(bu)
    for bx, by, br in [(110, 170, 74), (220, 145, 90), (330, 170, 74)]:
        db.ellipse([bx - br, by - br, bx + br, by + br], fill=hex_c("#2C4C4E"))
        db.ellipse([bx - br + 8, by - br - 8, bx + br - 8, by + br - 12], fill=hex_c("#3C6862"))
    for fx, fy in [(100, 145), (195, 115), (265, 130), (340, 155)]:
        db.ellipse([fx - 9, fy - 9, fx + 9, fy + 9], fill=hex_c("#FFE668"))
    save_k1("bush_cute.png", down_aa(bu, 220, 120))

    # Sleek modern campus lamp (96x320)
    lp = new_img(192, 640)
    dl = ImageDraw.Draw(lp)
    dl.rectangle([88, 72, 104, 639], fill=hex_c("#3B425C"))
    dl.rounded_rectangle([76, 598, 116, 639], radius=8, fill=hex_c("#4E5678"))
    dl.ellipse([66, 20, 126, 80], fill=hex_c("#FFF2B8"), outline=hex_c("#3B425C"), width=5)
    save_k1("lamp_campus.png", down_aa(lp, 96, 320))

    # Cozy wooden bench (192x128)
    bn = new_img(384, 256)
    dbn = ImageDraw.Draw(bn)
    dbn.rounded_rectangle([32, 160, 52, 255], radius=4, fill=hex_c("#4A3F52"))
    dbn.rounded_rectangle([332, 160, 352, 255], radius=4, fill=hex_c("#4A3F52"))
    dbn.rounded_rectangle([14, 132, 370, 162], radius=8, fill=hex_c("#C88A58"), outline=hex_c("#75482B"), width=5)
    dbn.rounded_rectangle([24, 54, 360, 88], radius=8, fill=hex_c("#D99B66"), outline=hex_c("#75482B"), width=5)
    dbn.rounded_rectangle([24, 94, 360, 124], radius=8, fill=hex_c("#C88A58"), outline=hex_c("#75482B"), width=5)
    save_k1("bench_cozy.png", down_aa(bn, 192, 128))

    # Signpost & crisp boards
    sp = new_img(128, 512)
    dsp = ImageDraw.Draw(sp)
    dsp.rounded_rectangle([54, 24, 74, 511], radius=6, fill=hex_c("#8E7B74"), outline=hex_c("#524542"), width=4)
    save_k1("sign_post.png", down_aa(sp, 64, 256))

    f_sb = get_font(FONT_NUNITO, 42, 800)
    for idx, label in [(0, "???"), (1, "← TB 2"), (2, "TB 2 →")]:
        sb = new_img(384, 144)
        dsb = ImageDraw.Draw(sb)
        fill_c = hex_c("#FFF4D2") if idx == 2 else hex_c("#F4E8D4")
        dsb.rounded_rectangle([8, 8, 375, 135], radius=22, fill=fill_c, outline=hex_c("#9C6B3E"), width=7)
        tw = dsb.textlength(label, font=f_sb)
        col_t = hex_c("#C86428") if idx == 2 else hex_c("#564A6B")
        dsb.text(((384 - tw) / 2, 46), label, font=f_sb, fill=col_t)
        save_k1(f"sign_board_{idx}.png", down_aa(sb, 192, 72))

    # Cute rolling suitcase (112x144)
    sc = new_img(224, 288)
    dsc = ImageDraw.Draw(sc)
    dsc.rounded_rectangle([86, 16, 138, 72], radius=10, outline=hex_c("#4B4263"), width=10)
    dsc.rounded_rectangle([32, 62, 192, 252], radius=24, fill=hex_c("#F6D678"), outline=hex_c("#9C6A2E"), width=7)
    dsc.rounded_rectangle([54, 92, 170, 224], radius=14, outline=hex_c("#D4A13E"), width=5)
    dsc.ellipse([48, 250, 76, 278], fill=hex_c("#3C3850"))
    dsc.ellipse([148, 250, 176, 278], fill=hex_c("#3C3850"))
    save_k1("suitcase.png", down_aa(sc, 112, 144))

    # Clean honey plank (256x56)
    pl = new_img(512, 112)
    dpl = ImageDraw.Draw(pl)
    dpl.rounded_rectangle([4, 4, 507, 107], radius=12, fill=hex_c("#D29660"), outline=hex_c("#7D4E2B"), width=6)
    dpl.line([(28, 36), (480, 36)], fill=hex_c("#E2AD78"), width=6)
    dpl.line([(44, 72), (460, 72)], fill=hex_c("#B87B49"), width=5)
    save_k1("plank.png", down_aa(pl, 256, 56))

    # Cute sunny yellow flowerbed (256x96)
    fb = new_img(512, 192)
    dfb = ImageDraw.Draw(fb)
    dfb.rounded_rectangle([14, 118, 498, 188], radius=12, fill=hex_c("#A6684E"), outline=hex_c("#633A2E"), width=6)
    for fx in range(52, 470, 58):
        dfb.line([(fx, 118), (fx, 56)], fill=hex_c("#56965E"), width=8)
        dfb.ellipse([fx - 20, 24, fx + 20, 64], fill=hex_c("#FFE658"))
        dfb.ellipse([fx - 8, 36, fx + 8, 52], fill=hex_c("#F29224"))
    save_k1("flowerbed_yellow.png", down_aa(fb, 256, 96))


def make_dorm_and_night_props():
    # Corridor door (144x256)
    dr = new_img(288, 512)
    ddr = ImageDraw.Draw(dr)
    ddr.rounded_rectangle([6, 6, 281, 505], radius=10, fill=hex_c("#B57C56"), outline=hex_c("#6B442E"), width=8)
    ddr.rounded_rectangle([38, 42, 250, 210], radius=8, fill=hex_c("#9E6846"), outline=hex_c("#CFA078"), width=4)
    ddr.rounded_rectangle([38, 252, 250, 466], radius=8, fill=hex_c("#9E6846"), outline=hex_c("#CFA078"), width=4)
    ddr.ellipse([222, 238, 244, 260], fill=hex_c("#FFE178"))
    ddr.rounded_rectangle([104, 88, 184, 118], radius=6, fill=hex_c("#FFF6E2"))
    save_k1("corridor_door.png", down_aa(dr, 144, 256))

    # Corridor window (192x192) + emissive
    cw = new_img(384, 384)
    cwe = new_img(384, 384)
    dc = ImageDraw.Draw(cw)
    dce = ImageDraw.Draw(cwe)
    dc.rounded_rectangle([4, 4, 379, 379], radius=12, fill=hex_c("#FFF6EA"), outline=hex_c("#B89E8E"), width=8)
    for y in range(24, 360):
        c = lerp_c(hex_c("#A6C4EE"), hex_c("#FFE4A8"), (y - 24) / 336.0)
        dc.line([(24, y), (359, y)], fill=c)
        dce.line([(24, y), (359, y)], fill=lerp_c(hex_c("#7CA4DC"), hex_c("#FFD27E"), (y - 24) / 336.0))
    dc.rectangle([186, 24, 198, 359], fill=hex_c("#FFF6EA"))
    dc.rectangle([24, 186, 359, 198], fill=hex_c("#FFF6EA"))
    dce.rectangle([186, 24, 198, 359], fill=(0, 0, 0, 255))
    dce.rectangle([24, 186, 359, 198], fill=(0, 0, 0, 255))
    save_k1("corridor_window.png", down_aa(cw, 192, 192))
    save_k1("corridor_window_emissive.png", down_aa(cwe, 192, 192))

    # Bulletin board, mailboxes, shoe rack, laundry, potted plant
    bb = new_img(384, 256)
    dbb = ImageDraw.Draw(bb)
    dbb.rounded_rectangle([6, 6, 377, 249], radius=12, fill=hex_c("#D29A6A"), outline=hex_c("#8A5B3A"), width=10)
    for px0, py0, pc in [(46, 42, "#FFE875"), (132, 54, "#B8E8FF"), (234, 40, "#FFD0DC"), (76, 146, "#FFF7DE"), (210, 138, "#D4F5B8")]:
        dbb.rounded_rectangle([px0, py0, px0 + 64, py0 + 64], radius=6, fill=hex_c(pc), outline=hex_c("#B59E8A"), width=3)
    save_k1("bulletin_board.png", down_aa(bb, 192, 128))

    mb = new_img(384, 288)
    dmb = ImageDraw.Draw(mb)
    dmb.rounded_rectangle([6, 6, 377, 281], radius=12, fill=hex_c("#959EB8"), outline=hex_c("#5E6680"), width=8)
    for y in range(28, 256, 60):
        for x in range(28, 352, 84):
            dmb.rounded_rectangle([x, y, x + 64, y + 46], radius=6, fill=hex_c("#B8C2DC"), outline=hex_c("#6E7794"), width=3)
            dmb.rectangle([x + 18, y + 16, x + 46, y + 22], fill=hex_c("#4C546E"))
    save_k1("mailbox_grid.png", down_aa(mb, 192, 144))

    sr = new_img(384, 192)
    dsr = ImageDraw.Draw(sr)
    dsr.rounded_rectangle([12, 24, 372, 184], radius=8, outline=hex_c("#8E5B3A"), width=10)
    dsr.line([(16, 102), (368, 102)], fill=hex_c("#B87E56"), width=10)
    for sx, sc in [(48, "#5670A8"), (144, "#D66E74"), (248, "#FAF4E8")]:
        dsr.rounded_rectangle([sx, 54, sx + 58, 92], radius=10, fill=hex_c(sc))
        dsr.rounded_rectangle([sx + 16, 132, sx + 74, 170], radius=10, fill=hex_c(sc))
    save_k1("shoe_rack.png", down_aa(sr, 192, 96))

    ll = new_img(512, 256)
    dll = ImageDraw.Draw(ll)
    dll.line([(0, 28), (511, 46)], fill=hex_c("#7D6B7E"), width=6)
    for cx0, cw0, ch0, cc in [(64, 84, 132, "#A6CEEE"), (204, 84, 118, "#FFD0DC"), (348, 84, 140, "#FFF09E")]:
        dll.rounded_rectangle([cx0, 42, cx0 + cw0, 42 + ch0], radius=10, fill=hex_c(cc), outline=hex_c("#7C6C78"), width=4)
    save_k1("laundry_line.png", down_aa(ll, 256, 128))

    pp = new_img(192, 288)
    dpp = ImageDraw.Draw(pp)
    dpp.polygon([(46, 190), (146, 190), (132, 282), (60, 282)], fill=hex_c("#C86E4E"), outline=hex_c("#7E3E2A"), width=5)
    dpp.rounded_rectangle([38, 174, 154, 198], radius=6, fill=hex_c("#DC8262"), outline=hex_c("#7E3E2A"), width=5)
    for lx, ly, rx, ry in [(96, 108, 28, 70), (62, 124, 34, 52), (130, 124, 34, 52)]:
        dpp.ellipse([lx - rx, ly - ry, lx + rx, ly + ry], fill=hex_c("#68AC6E"), outline=hex_c("#3E7048"), width=4)
    save_k1("potted_plant.png", down_aa(pp, 96, 144))

    # ---- Part B Night Room ----
    nw = new_img(512, 512)
    nwe = new_img(512, 512)
    dnw = ImageDraw.Draw(nw)
    dnwe = ImageDraw.Draw(nwe)
    dnw.rounded_rectangle([4, 4, 507, 507], radius=14, fill=hex_c("#636B9E"), outline=hex_c("#2B3158"), width=12)
    for y in range(28, 484):
        c = lerp_c(hex_c("#1E2C5E"), hex_c("#435A9C"), (y - 28) / 456.0)
        dnw.line([(28, y), (483, y)], fill=c)
        dnwe.line([(28, y), (483, y)], fill=lerp_c(hex_c("#182858"), hex_c("#385496"), (y - 28) / 456.0))
    # moon & warm city dots
    dnw.ellipse([326, 78, 398, 150], fill=hex_c("#FFF6CF"))
    dnwe.ellipse([326, 78, 398, 150], fill=hex_c("#FFEFA8"))
    for sx, sy in [(88, 92), (170, 134), (132, 210), (424, 190)]:
        dnw.ellipse([sx - 4, sy - 4, sx + 4, sy + 4], fill=hex_c("#FFF6CC"))
        dnwe.ellipse([sx - 4, sy - 4, sx + 4, sy + 4], fill=hex_c("#FFF6CC"))
    for bx, bh in [(40, 110), (140, 145), (270, 98), (380, 132)]:
        dnw.rectangle([bx, 484 - bh, bx + 86, 484], fill=hex_c("#1C224A"))
        for wx in range(bx + 18, bx + 72, 24):
            dnw.rectangle([wx, 484 - bh + 28, wx + 12, 484 - bh + 44], fill=hex_c("#FFE278"))
            dnwe.rectangle([wx, 484 - bh + 28, wx + 12, 484 - bh + 44], fill=hex_c("#FFE278"))
    dnw.rectangle([250, 28, 262, 483], fill=hex_c("#636B9E"))
    dnw.rectangle([28, 250, 483, 262], fill=hex_c("#636B9E"))
    dnwe.rectangle([250, 28, 262, 483], fill=(0, 0, 0, 255))
    dnwe.rectangle([28, 250, 483, 262], fill=(0, 0, 0, 255))
    save_k1("night_window.png", down_aa(nw, 256, 256))
    save_k1("night_window_emissive.png", down_aa(nwe, 256, 256))

    # Fairy lights string (512x64) + emissive
    fl = new_img(1024, 128)
    fle = new_img(1024, 128)
    dfl = ImageDraw.Draw(fl)
    dfle = ImageDraw.Draw(fle)
    pts = []
    for i in range(65):
        t = i / 64.0
        x = t * 1023
        y = 18 + abs(math.sin(t * math.pi * 3.0)) * 52
        pts.append((x, y))
    dfl.line(pts, fill=hex_c("#4C5482"), width=4)
    for i in range(4, 64, 5):
        bx, by = pts[i]
        dfl.ellipse([bx - 10, by, bx + 10, by + 22], fill=hex_c("#FFE875"))
        dfle.ellipse([bx - 10, by, bx + 10, by + 22], fill=hex_c("#FFE258"))
    save_k1("fairy_lights.png", down_aa(fl, 512, 64))
    save_k1("fairy_lights_emissive.png", down_aa(fle, 512, 64))

    # Bed cozy (256x128)
    bd = new_img(512, 256)
    dbd = ImageDraw.Draw(bd)
    dbd.rounded_rectangle([16, 134, 496, 250], radius=16, fill=hex_c("#B87E52"), outline=hex_c("#6B4228"), width=7)
    dbd.rounded_rectangle([16, 54, 48, 250], radius=12, fill=hex_c("#A66C42"), outline=hex_c("#6B4228"), width=6)
    dbd.rounded_rectangle([42, 74, 492, 146], radius=22, fill=hex_c("#7CA2E0"), outline=hex_c("#4C669E"), width=6)
    dbd.rounded_rectangle([240, 72, 494, 152], radius=22, fill=hex_c("#FFE688"), outline=hex_c("#C89B38"), width=6)
    dbd.rounded_rectangle([54, 54, 148, 102], radius=18, fill=hex_c("#FFFDF6"), outline=hex_c("#C8C2BA"), width=5)
    save_k1("bed_cozy.png", down_aa(bd, 256, 128))

    # Wardrobe (160x300)
    wd = new_img(320, 600)
    dwd = ImageDraw.Draw(wd)
    dwd.rounded_rectangle([6, 6, 313, 593], radius=16, fill=hex_c("#8E644C"), outline=hex_c("#523629"), width=8)
    dwd.line([(160, 20), (160, 578)], fill=hex_c("#523629"), width=6)
    dwd.ellipse([134, 272, 148, 304], fill=hex_c("#FFE178"))
    dwd.ellipse([172, 272, 186, 304], fill=hex_c("#FFE178"))
    save_k1("wardrobe_cozy.png", down_aa(wd, 160, 300))

    # AC unit + emissive
    ac = new_img(384, 144)
    ace = new_img(384, 144)
    dac = ImageDraw.Draw(ac)
    dace = ImageDraw.Draw(ace)
    dac.rounded_rectangle([8, 8, 375, 135], radius=18, fill=hex_c("#DCE2F0"), outline=hex_c("#7E88A6"), width=6)
    dac.line([(32, 104), (350, 104)], fill=hex_c("#565E7C"), width=8)
    dac.ellipse([324, 42, 340, 58], fill=hex_c("#78FF9C"))
    dace.ellipse([324, 42, 340, 58], fill=hex_c("#78FF9C"))
    save_k1("ac_unit.png", down_aa(ac, 192, 72))
    save_k1("ac_unit_emissive.png", down_aa(ace, 192, 72))

    # Calendar (96x112)
    ca = new_img(192, 224)
    dca = ImageDraw.Draw(ca)
    dca.rounded_rectangle([8, 8, 183, 215], radius=12, fill=hex_c("#FFF8EC"), outline=hex_c("#B8A494"), width=5)
    dca.rounded_rectangle([8, 8, 183, 54], radius=12, fill=hex_c("#EE6C72"))
    for y in range(78, 198, 28):
        for x in range(32, 164, 30):
            dca.ellipse([x - 4, y - 4, x + 4, y + 4], fill=hex_c("#686284"))
    dca.ellipse([110, 94, 138, 122], outline=hex_c("#EE4E56"), width=5)
    save_k1("wall_calendar.png", down_aa(ca, 96, 112))

    # Suitcase open, small room items, laptop, desk lamp
    so = new_img(320, 192)
    dso = ImageDraw.Draw(so)
    dso.rounded_rectangle([14, 86, 304, 186], radius=18, fill=hex_c("#F2D06B"), outline=hex_c("#9C6A2E"), width=7)
    dso.polygon([(14, 86), (112, 16), (206, 16), (132, 86)], fill=hex_c("#FFE699"), outline=hex_c("#9C6A2E"), width=6)
    dso.rounded_rectangle([136, 98, 276, 152], radius=8, fill=hex_c("#FFF6DE"))
    save_k1("suitcase_open.png", down_aa(so, 160, 96))

    pf = new_img(128, 144)
    dpf = ImageDraw.Draw(pf)
    dpf.rounded_rectangle([12, 12, 115, 131], radius=10, fill=hex_c("#E8B458"), outline=hex_c("#7D5224"), width=6)
    dpf.rectangle([28, 28, 99, 115], fill=hex_c("#AED0F2"))
    dpf.ellipse([40, 60, 62, 115], fill=hex_c("#3C385C"))
    dpf.ellipse([66, 68, 88, 115], fill=hex_c("#584D7A"))
    save_k1("photo_frame.png", down_aa(pf, 64, 72))

    nb = new_img(128, 128)
    dnb = ImageDraw.Draw(nb)
    dnb.rounded_rectangle([14, 20, 114, 114], radius=10, fill=hex_c("#FFE066"), outline=hex_c("#9C6E24"), width=6)
    dnb.line([(32, 20), (32, 114)], fill=hex_c("#B86B32"), width=8)
    save_k1("notebook.png", down_aa(nb, 64, 64))

    mg = new_img(112, 128)
    dmg = ImageDraw.Draw(mg)
    dmg.arc([68, 44, 102, 92], 270, 90, fill=hex_c("#FFF8EB"), width=10)
    dmg.rounded_rectangle([16, 26, 82, 112], radius=14, fill=hex_c("#FFF8EB"), outline=hex_c("#9C8272"), width=6)
    dmg.ellipse([24, 30, 74, 46], fill=hex_c("#754832"))
    save_k1("mug.png", down_aa(mg, 56, 64))

    lp = new_img(192, 144)
    lpe = new_img(192, 144)
    dlp = ImageDraw.Draw(lp)
    dlpe = ImageDraw.Draw(lpe)
    dlp.polygon([(14, 128), (112, 128), (128, 104), (30, 104)], fill=hex_c("#6B7499"))
    dlp.polygon([(112, 112), (168, 112), (178, 22), (122, 22)], fill=hex_c("#B6ECFF"), outline=hex_c("#3E4A6E"), width=6)
    dlpe.polygon([(120, 104), (162, 104), (170, 30), (128, 30)], fill=hex_c("#A6E8FF"))
    save_k1("laptop_glow.png", down_aa(lp, 96, 72))
    save_k1("laptop_glow_emissive.png", down_aa(lpe, 96, 72))

    dl = new_img(160, 192)
    dle = new_img(160, 192)
    ddl = ImageDraw.Draw(dl)
    ddle = ImageDraw.Draw(dle)
    ddl.rounded_rectangle([42, 158, 118, 184], radius=8, fill=hex_c("#E2B458"), outline=hex_c("#7D5624"), width=5)
    ddl.line([(80, 158), (110, 80), (68, 42)], fill=hex_c("#D29E48"), width=12, joint="curve")
    ddl.polygon([(22, 68), (94, 68), (78, 22), (38, 22)], fill=hex_c("#FFF0A6"), outline=hex_c("#9C6E24"), width=5)
    ddle.polygon([(28, 64), (88, 64), (74, 34), (42, 34)], fill=hex_c("#FFE882"))
    save_k1("desk_lamp.png", down_aa(dl, 80, 96))
    save_k1("desk_lamp_emissive.png", down_aa(dle, 80, 96))


def make_rain_balcony_and_collectibles():
    # Sleek clean balcony iron railing (256x140)
    br = new_img(512, 280)
    dbr = ImageDraw.Draw(br)
    dbr.rounded_rectangle([0, 10, 511, 26], radius=6, fill=hex_c("#6E7BB8"), outline=hex_c("#262D54"), width=4)
    dbr.rectangle([0, 248, 511, 266], fill=hex_c("#343C6E"))
    for x in range(28, 512, 64):
        dbr.rectangle([x - 4, 24, x + 4, 260], fill=hex_c("#4B558E"))
        dbr.line([(x - 2, 24), (x - 2, 258)], fill=hex_c("#8E9CD4"), width=2)
    save_k1("balcony_rail.png", down_aa(br, 256, 140))

    # Terracotta pot (96x96)
    pt = new_img(192, 192)
    dpt = ImageDraw.Draw(pt)
    dpt.polygon([(24, 42), (168, 42), (144, 184), (48, 184)], fill=hex_c("#C86B4E"), outline=hex_c("#753828"), width=6)
    dpt.rounded_rectangle([16, 16, 176, 52], radius=10, fill=hex_c("#DC7F62"), outline=hex_c("#753828"), width=6)
    save_k1("terracotta_pot.png", down_aa(pt, 96, 96))

    # Cute flowers (bud & vibrant yellow bloom)
    for name, col_p, col_c in [
        ("flower_bud.png", hex_c("#6B7CA8"), hex_c("#4C5B82")),
        ("flower_yellow.png", hex_c("#FFE85C"), hex_c("#FF9E24")),
    ]:
        fl = new_img(128, 160)
        dfl = ImageDraw.Draw(fl)
        dfl.line([(64, 156), (64, 62)], fill=hex_c("#58A262"), width=10)
        dfl.ellipse([28, 96, 66, 122], fill=hex_c("#68B872"))
        for i in range(6):
            a = i * math.tau / 6.0
            px0, py0 = 64 + math.cos(a) * 18, 52 + math.sin(a) * 18
            dfl.ellipse([px0 - 16, py0 - 16, px0 + 16, py0 + 16], fill=col_p)
        dfl.ellipse([50, 38, 78, 66], fill=col_c)
        save_k1(name, down_aa(fl, 64, 80))

    # Open cream notebook (96x64)
    no = new_img(192, 128)
    dno = ImageDraw.Draw(no)
    dno.rounded_rectangle([8, 22, 184, 114], radius=10, fill=hex_c("#9E7458"), outline=hex_c("#5E3E2A"), width=5)
    dno.polygon([(16, 16), (92, 30), (92, 102), (16, 88)], fill=hex_c("#FFFBF0"))
    dno.polygon([(100, 30), (176, 16), (176, 88), (100, 102)], fill=hex_c("#F6E9D2"))
    dno.line([(30, 46), (76, 54)], fill=hex_c("#A69688"), width=4)
    dno.line([(114, 54), (162, 46)], fill=hex_c("#A69688"), width=4)
    save_k1("notebook_open.png", down_aa(no, 96, 64))

    # Crystal raindrop (48x72)
    rd = new_img(96, 144)
    drd = ImageDraw.Draw(rd)
    drd.polygon([(48, 8), (82, 82), (48, 128), (14, 82)], fill=hex_c("#BCEEFF"), outline=hex_c("#64B2E8"), width=5)
    drd.ellipse([14, 58, 82, 130], fill=hex_c("#98E0FF"))
    drd.ellipse([26, 68, 42, 92], fill=hex_c("#FFFFFF", 220))
    save_k1("raindrop_crystal.png", down_aa(rd, 48, 72))

    # Collectibles (72x80)
    pg = new_img(144, 160)
    dpg = ImageDraw.Draw(pg)
    dpg.rounded_rectangle([24, 16, 118, 142], radius=10, fill=hex_c("#FFFBF0"), outline=hex_c("#D6A86E"), width=6)
    for y in (48, 72, 96):
        dpg.line([(40, y), (102, y)], fill=hex_c("#A89684"), width=5)
    save_k1("page_collectible.png", down_aa(pg, 72, 80))

    bk = new_img(144, 160)
    dbk = ImageDraw.Draw(bk)
    dbk.line([(72, 148), (72, 62)], fill=hex_c("#5CA664"), width=10)
    for i in range(6):
        a = i * math.tau / 6.0
        px0, py0 = 72 + math.cos(a) * 20, 52 + math.sin(a) * 20
        dbk.ellipse([px0 - 16, py0 - 16, px0 + 16, py0 + 16], fill=hex_c("#FFE858"))
    dbk.ellipse([58, 38, 86, 66], fill=hex_c("#F29224"))
    save_k1("bunga_kuning.png", down_aa(bk, 72, 80))

    kk = new_img(144, 160)
    dkk = ImageDraw.Draw(kk)
    dkk.polygon([(44, 24), (88, 24), (88, 96), (120, 112), (112, 136), (44, 118)], fill=hex_c("#FFE158"), outline=hex_c("#B8741E"), width=6)
    dkk.line([(46, 42), (86, 42)], fill=hex_c("#FFF8C8"), width=8)
    save_k1("kaus_kaki_kuning.png", down_aa(kk, 72, 80))


def main():
    make_kuning_sheet()
    make_character_sheets()
    make_clean_surfaces()
    make_itera_landmarks()
    make_skies()
    make_nature_and_campus_props()
    make_dorm_and_night_props()
    make_rain_balcony_and_collectibles()
    print("Generated cozy3d K1 assets in:", OUT_K1, "and", OUT_CH)


if __name__ == "__main__":
    main()
