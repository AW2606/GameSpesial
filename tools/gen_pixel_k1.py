"""
Generator aset pixel-art 2.5D untuk Kenangan 1 (Takdir yang Tak Menyapa).
Gaya: @apixelart (Waneella / Kirokaze / KRM) — pixel art renyah dengan Bayer dithering,
klaster piksel ekspresif, detail arsitektural (AC, jendela, kisi-kisi, rambu),
serta peta *_emissive.png untuk sumber cahaya nyata di Godot 3D.

Jalankan: python tools/gen_pixel_k1.py
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_K1 = os.path.join(ROOT, "art", "pixel3d", "k1")
OUT_CH = os.path.join(ROOT, "art", "pixel3d", "chars")

os.makedirs(OUT_K1, exist_ok=True)
os.makedirs(OUT_CH, exist_ok=True)

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]

FONT3X5 = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"],
    "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "J": ["001", "001", "001", "101", "010"],
    "K": ["101", "101", "110", "101", "101"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"],
    "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"],
    "P": ["110", "101", "110", "100", "100"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"],
    "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"],
    "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"],
    "Z": ["111", "001", "010", "100", "111"],
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["110", "001", "010", "100", "111"],
    "3": ["110", "001", "010", "001", "110"],
    "8": ["111", "101", "111", "101", "111"],
    " ": ["000", "000", "000", "000", "000"],
    "-": ["000", "000", "111", "000", "000"],
    ".": ["000", "000", "000", "000", "010"],
}


def hex_c(h: str, a: int = 255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp_c(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(len(c1)))


def new_img(w: int, h: int, fill=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), fill)


def save_k1(name: str, img: Image.Image):
    img.save(os.path.join(OUT_K1, name))


def save_char(name: str, img: Image.Image):
    img.save(os.path.join(OUT_CH, name))


def draw_pixel_text(img: Image.Image, text: str, x0: int, y0: int, color, scale: int = 1, spacing: int = 1):
    px = img.load()
    w, h = img.size
    cx = x0
    for ch in text.upper():
        glyph = FONT3X5.get(ch, FONT3X5[" "])
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            px_x = cx + gx * scale + sx
                            px_y = y0 + gy * scale + sy
                            if 0 <= px_x < w and 0 <= px_y < h:
                                px[px_x, px_y] = color
        cx += (3 + spacing) * scale


def dither_gradient_v(w: int, h: int, stops):
    """stops: list of (y_frac, rgba). Produces crisp 4x4 Bayer-dithered vertical sky."""
    img = new_img(w, h)
    px = img.load()
    for y in range(h):
        yf = y / max(1, h - 1)
        # find band
        i = 0
        while i < len(stops) - 2 and yf > stops[i + 1][0]:
            i += 1
        y0, c0 = stops[i]
        y1, c1 = stops[i + 1]
        t = (yf - y0) / max(1e-5, y1 - y0)
        t = max(0.0, min(1.0, t))
        for x in range(w):
            b = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
            # stepped quantization + Bayer
            steps = 5.0
            q = math.floor(t * steps + b - 0.5) / steps
            q = max(0.0, min(1.0, q))
            px[x, y] = lerp_c(c0, c1, q)
    return img


def px_circle(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill, outline=None):
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill, outline=outline)


# =========================================================================
# 1. KARAKTER SPRITE SHEETS
# =========================================================================

def make_kuning_sheet():
    # 6 frames x 32x32 = 192x32: 0=idle1, 1=idle2, 2=walk1, 3=walk2, 4=jump, 5=happy
    img = new_img(192, 32)
    outline = hex_c("#6B3E14")
    shade = hex_c("#E89B14")
    base = hex_c("#FFD43B")
    hi = hex_c("#FFF5B8")
    eye = hex_c("#26162A")
    cheek = hex_c("#FF867E", 190)
    foot = hex_c("#D98218")

    for f in range(6):
        fr = new_img(32, 32)
        d = ImageDraw.Draw(fr)
        # frame transforms
        squish_y = 0
        bob_y = 0
        foot_l = 0
        foot_r = 0
        tuft_dx = 0
        if f == 1:
            squish_y = 1
        elif f == 2:
            bob_y = -1
            foot_l = -2
            foot_r = 1
            tuft_dx = -1
        elif f == 3:
            bob_y = -1
            foot_l = 1
            foot_r = -2
            tuft_dx = -1
        elif f == 4:
            bob_y = -2
            squish_y = -1
            tuft_dx = -2
        elif f == 5:
            bob_y = -1

        cy = 19 + bob_y + squish_y * 0.5
        rx = 9 + squish_y
        ry = 8 - squish_y

        # feet (bottom around y=28..29)
        if f != 4:
            d.ellipse([10, 26 + foot_l * 0.5, 14, 29 + foot_l * 0.5], fill=foot, outline=outline)
            d.ellipse([18, 26 + foot_r * 0.5, 22, 29 + foot_r * 0.5], fill=foot, outline=outline)
        else:
            d.ellipse([10, 27, 14, 30], fill=foot, outline=outline)
            d.ellipse([18, 27, 22, 30], fill=foot, outline=outline)

        # body silhouette with crisp dark amber outline
        d.ellipse([16 - rx - 1, cy - ry - 1, 16 + rx + 1, cy + ry + 1], fill=outline)
        d.ellipse([16 - rx, cy - ry, 16 + rx, cy + ry], fill=shade)
        d.ellipse([16 - rx + 1, cy - ry, 16 + rx - 1, cy + ry - 2], fill=base)

        # curved inkdrop tuft at top
        tx = 16 + tuft_dx
        ty = int(cy - ry)
        d.polygon([(tx - 3, ty + 1), (tx + 1, ty - 5), (tx + 4, ty - 3), (tx + 2, ty + 1)], fill=outline)
        d.polygon([(tx - 2, ty + 1), (tx + 1, ty - 4), (tx + 3, ty - 3), (tx + 1, ty + 1)], fill=base)
        d.point((tx + 2, ty - 4), fill=hi)

        # top-left highlight
        d.ellipse([16 - rx + 3, cy - ry + 2, 16 - rx + 7, cy - ry + 5], fill=hi)
        d.point((16 - rx + 8, cy - ry + 2), fill=hex_c("#FFFFFF"))

        # cheeks
        d.rectangle([10, int(cy + 1), 11, int(cy + 2)], fill=cheek)
        d.rectangle([21, int(cy + 1), 22, int(cy + 2)], fill=cheek)

        # eyes & mouth
        ey = int(cy - 1)
        if f == 5:  # happy ^^
            for sx in (12, 19):
                d.point((sx, ey), fill=eye)
                d.point((sx + 1, ey - 1), fill=eye)
                d.point((sx + 2, ey), fill=eye)
            d.rectangle([15, ey + 2, 17, ey + 3], fill=hex_c("#8E3B2E"))
        else:
            for sx in (12, 19):
                d.rectangle([sx, ey - 1, sx + 1, ey + 1], fill=eye)
                d.point((sx, ey - 1), fill=hex_c("#FFFFFF"))
            # tiny w mouth
            d.point((15, ey + 2), fill=hex_c("#8E3B2E"))
            d.point((17, ey + 2), fill=hex_c("#8E3B2E"))
            d.point((16, ey + 3), fill=hex_c("#8E3B2E"))

        img.paste(fr, (f * 32, 0))
    save_char("kuning_sheet.png", img)


def _draw_person_base(w=48, h=64, body=hex_c("#1E1B36"), shade=hex_c("#121024"),
                      rim=hex_c("#F5BE8B"), jacket=None, skirt=False, hijab=False,
                      backpack=False, stride=0, wave=False, suitcase=False,
                      phone_glow=False, laptop_glow=False, sit=False):
    fr = new_img(w, h)
    d = ImageDraw.Draw(fr)
    cx = 24
    foot_y = 63

    if sit:
        # seated legs + torso lower
        hip_y = 48
        # chair hint handled by scene; draw seated silhouette
        d.polygon([(cx - 4, hip_y), (cx + 7, hip_y), (cx + 8, hip_y + 12), (cx + 4, hip_y + 12), (cx + 4, hip_y + 4), (cx - 4, hip_y + 4)], fill=body)
        d.rectangle([cx + 4, hip_y + 11, cx + 10, hip_y + 13], fill=shade)
    else:
        hip_y = 40
        # legs (stride -1, 0, +1)
        lx = cx - 3 + stride * 4
        rx = cx + 2 - stride * 4
        if skirt:
            d.polygon([(cx - 5, hip_y - 2), (cx + 5, hip_y - 2), (cx + 7 + stride, 57), (cx - 7 + stride, 57)], fill=body)
            d.line([(cx - 6 + stride, 57), (cx + 6 + stride, 57)], fill=rim, width=1)
            d.rectangle([lx, 57, lx + 2, foot_y], fill=shade)
            d.rectangle([rx, 57, rx + 2, foot_y], fill=body)
        else:
            d.line([(cx - 2, hip_y), (lx, foot_y - 1)], fill=shade, width=3)
            d.line([(cx + 2, hip_y), (rx, foot_y - 1)], fill=body, width=3)
            d.rectangle([lx - 1, foot_y - 2, lx + 3, foot_y], fill=shade)
            d.rectangle([rx - 1, foot_y - 2, rx + 3, foot_y], fill=body)
            d.point((rx + 3, foot_y - 1), fill=rim)

    sh_y = 26 if not sit else 32
    # torso
    tcol = jacket if jacket else body
    d.polygon([(cx - 6, sh_y), (cx + 6, sh_y), (cx + 5, hip_y + 1), (cx - 5, hip_y + 1)], fill=tcol)
    # rim light on front/right edge & shoulder
    d.line([(cx + 5, sh_y), (cx + 5, hip_y)], fill=rim, width=1)
    d.line([(cx - 5, sh_y), (cx + 5, sh_y)], fill=rim, width=1)

    if backpack:
        # Adwa's backpack on left/back + warm orange strap accent
        d.rounded_rectangle([cx - 11, sh_y + 1, cx - 5, hip_y - 2], radius=2, fill=hex_c("#2B264A"), outline=shade)
        d.rectangle([cx - 11, sh_y + 3, cx - 9, sh_y + 9], fill=hex_c("#E8864A"))
        d.line([(cx - 6, sh_y + 1), (cx - 2, sh_y + 5)], fill=hex_c("#E8864A"), width=1)

    # arms
    if wave:
        # raised waving arm
        d.line([(cx + 5, sh_y + 2), (cx + 12, sh_y - 9)], fill=tcol, width=3)
        d.line([(cx + 12, sh_y - 9), (cx + 10, sh_y - 13)], fill=rim, width=2)
        # other arm holding books
        d.rectangle([cx - 2, sh_y + 6, cx + 6, sh_y + 13], fill=hex_c("#5B456B"), outline=rim)
    elif suitcase:
        # trailing suitcase held behind
        d.line([(cx - 4, sh_y + 3), (cx - 11, hip_y + 4)], fill=tcol, width=2)
        d.rectangle([cx - 19, hip_y + 5, cx - 9, foot_y - 2], fill=hex_c("#4B3F6B"), outline=hex_c("#D6A06E"))
        d.rectangle([cx - 17, foot_y - 1, cx - 15, foot_y], fill=hex_c("#98A4C4"))
        d.rectangle([cx - 12, foot_y - 1, cx - 10, foot_y], fill=hex_c("#98A4C4"))
    elif phone_glow:
        d.line([(cx + 3, sh_y + 3), (cx + 9, sh_y + 8)], fill=tcol, width=2)
        d.rectangle([cx + 8, sh_y + 3, cx + 11, sh_y + 8], fill=hex_c("#BCE6FF"))
        d.point((cx + 9, sh_y + 4), fill=hex_c("#FFFFFF"))
    elif laptop_glow:
        d.line([(cx + 3, sh_y + 3), (cx + 9, sh_y + 9)], fill=tcol, width=2)
        d.line([(cx + 8, sh_y + 2), (cx + 12, sh_y + 9)], fill=hex_c("#9CEBFF"), width=2)
        d.line([(cx + 6, sh_y + 9), (cx + 13, sh_y + 9)], fill=hex_c("#5C749E"), width=1)
    else:
        sw = stride * 3
        d.line([(cx + 3, sh_y + 2), (cx + 5 + sw, hip_y + 3)], fill=tcol, width=2)

    # head
    hy = sh_y - 8
    d.rectangle([cx - 2, sh_y - 3, cx + 2, sh_y], fill=body)
    if hijab:
        d.ellipse([cx - 6, hy - 6, cx + 6, hy + 6], fill=body)
        d.polygon([(cx - 6, hy + 2), (cx + 6, hy + 2), (cx + 7, sh_y + 7), (cx - 7, sh_y + 7)], fill=body)
        d.arc([cx - 6, hy - 6, cx + 6, hy + 6], 240, 30, fill=rim, width=1)
    else:
        d.ellipse([cx - 5, hy - 5, cx + 5, hy + 5], fill=body)
        # expressive messy hair tufts
        d.ellipse([cx - 6, hy - 7, cx + 4, hy], fill=shade)
        d.point((cx + 4, hy - 4), fill=rim)
        d.point((cx + 5, hy - 1), fill=rim)
        d.point((cx + 4, hy + 2), fill=rim)
    return fr


def make_character_sheets():
    # Adwa: 5 frames (idle, walk1, walk2, walk_suitcase, phone_write)
    adwa = new_img(240, 64)
    adwa.paste(_draw_person_base(backpack=True, stride=0, rim=hex_c("#FFD4A0")), (0, 0))
    adwa.paste(_draw_person_base(backpack=True, stride=1, rim=hex_c("#FFD4A0")), (48, 0))
    adwa.paste(_draw_person_base(backpack=True, stride=-1, rim=hex_c("#FFD4A0")), (96, 0))
    adwa.paste(_draw_person_base(backpack=False, stride=1, suitcase=True, rim=hex_c("#FFD4A0")), (144, 0))
    adwa.paste(_draw_person_base(backpack=True, stride=0, phone_glow=True, rim=hex_c("#B8ECFF")), (192, 0))
    save_char("adwa_sheet.png", adwa)

    # Kakak tingkat: 2 frames (idle, wave)
    kakak = new_img(96, 64)
    kakak.paste(_draw_person_base(jacket=hex_c("#2D2A4A"), skirt=True, hijab=True, wave=False), (0, 0))
    kakak.paste(_draw_person_base(jacket=hex_c("#2D2A4A"), skirt=True, hijab=True, wave=True), (48, 0))
    save_char("kakak_sheet.png", kakak)

    # Roommate: 3 frames (idle, walk, sit_laptop)
    rm = new_img(144, 64)
    rm.paste(_draw_person_base(body=hex_c("#1A1B33"), jacket=hex_c("#262B4A"), rim=hex_c("#95D9FF"), stride=0), (0, 0))
    rm.paste(_draw_person_base(body=hex_c("#1A1B33"), jacket=hex_c("#262B4A"), rim=hex_c("#95D9FF"), stride=1), (48, 0))
    rm.paste(_draw_person_base(body=hex_c("#14172E"), jacket=hex_c("#1E2544"), rim=hex_c("#8CEBFF"), sit=True, laptop_glow=True), (96, 0))
    save_char("roommate_sheet.png", rm)


# =========================================================================
# 2. SKIES & CITY BACKDROPS
# =========================================================================

def make_skies():
    # Morning campus sky (peach -> lavender -> soft indigo) + dithered pixel clouds
    sky_m = dither_gradient_v(320, 180, [
        (0.0, hex_c("#3C467A")),
        (0.35, hex_c("#6B6496")),
        (0.7, hex_c("#C88EA0")),
        (1.0, hex_c("#FFD2A8")),
    ])
    d = ImageDraw.Draw(sky_m)
    clouds = [(42, 46, 38, 10), (140, 32, 48, 12), (250, 56, 42, 10)]
    for cx, cy, cw, ch in clouds:
        d.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=4, fill=hex_c("#F4C4C8", 180))
        d.rounded_rectangle([cx + 6, cy - 4, cx + cw - 10, cy + ch - 3], radius=4, fill=hex_c("#FFE8D6", 200))
    save_k1("sky_morning.png", sky_m)

    # Rain afternoon overcast sky
    sky_r = dither_gradient_v(320, 180, [
        (0.0, hex_c("#1B233D")),
        (0.45, hex_c("#2D3A56")),
        (0.8, hex_c("#43526E")),
        (1.0, hex_c("#5B6B82")),
    ])
    d = ImageDraw.Draw(sky_r)
    for cx, cy, cw, ch in [(10, 28, 95, 16), (120, 18, 110, 18), (220, 36, 90, 15)]:
        d.rounded_rectangle([cx, cy, cx + cw, cy + ch], radius=6, fill=hex_c("#222B44", 190))
    save_k1("sky_rain.png", sky_r)

    # Night moon sky (KRM / @apixelart signature: giant glowing cyan-cream moon + stars)
    sky_n = dither_gradient_v(320, 180, [
        (0.0, hex_c("#090D20")),
        (0.5, hex_c("#12193A")),
        (0.85, hex_c("#1E2854")),
        (1.0, hex_c("#2D3668")),
    ])
    rng = random.Random(1412)
    px = sky_n.load()
    for _ in range(85):
        sx = rng.randint(2, 317)
        sy = rng.randint(2, 130)
        col = hex_c("#D8ECFF") if rng.random() < 0.7 else hex_c("#FFE6A8")
        px[sx, sy] = col
        if rng.random() < 0.15 and sx + 1 < 320 and sy + 1 < 180:
            px[sx + 1, sy] = hex_c("#8BB4E8", 180)
            px[sx - 1, sy] = hex_c("#8BB4E8", 180)
            px[sx, sy - 1] = hex_c("#8BB4E8", 180)
            px[sx, sy + 1] = hex_c("#8BB4E8", 180)
    # oversized glowing pixel moon
    mx, my, mr = 236, 52, 22
    for y in range(my - mr - 10, my + mr + 11):
        for x in range(mx - mr - 10, mx + mr + 11):
            if not (0 <= x < 320 and 0 <= y < 180):
                continue
            dist = math.hypot(x - mx, y - my)
            if dist <= mr:
                # subtle moon craters with Bayer dither
                crat = math.sin(x * 0.28) * math.cos(y * 0.31) + math.sin((x + y) * 0.17)
                b = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
                if dist > mr - 2:
                    px[x, y] = hex_c("#C8F0FF")
                elif crat + (b - 0.5) * 0.6 > 0.35:
                    px[x, y] = hex_c("#A6D4EA")
                else:
                    px[x, y] = hex_c("#E8F8FF")
            elif dist <= mr + 9:
                t = 1.0 - (dist - mr) / 9.0
                b = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
                if t * 0.65 > b:
                    px[x, y] = lerp_c(px[x, y], hex_c("#5CA8D6"), 0.55)
    save_k1("sky_night_moon.png", sky_n)


def make_city_skyline():
    w, h = 256, 96
    alb = new_img(w, h)
    emi = new_img(w, h)
    da = ImageDraw.Draw(alb)
    de = ImageDraw.Draw(emi)
    rng = random.Random(77)
    x = 0
    while x < w:
        bw = rng.randint(14, 30)
        bh = rng.randint(28, 84)
        col = hex_c("#141936") if rng.random() < 0.5 else hex_c("#1B2145")
        da.rectangle([x, h - bh, x + bw - 2, h], fill=col)
        # antenna
        if rng.random() < 0.35:
            ax = x + bw // 2
            da.line([(ax, h - bh), (ax, max(2, h - bh - 8))], fill=col, width=1)
            de.point((ax, max(2, h - bh - 8)), fill=hex_c("#FF6B6B"))
        # pixel windows
        for wy in range(h - bh + 5, h - 5, 6):
            for wx in range(x + 3, x + bw - 5, 4):
                if rng.random() < 0.42:
                    wc = hex_c("#FFD478") if rng.random() < 0.65 else hex_c("#7CE4FF")
                    da.rectangle([wx, wy, wx + 1, wy + 2], fill=wc)
                    de.rectangle([wx, wy, wx + 1, wy + 2], fill=wc)
        x += bw
    save_k1("city_skyline.png", alb)
    save_k1("city_skyline_emissive.png", emi)


# =========================================================================
# 3. CAMPUS ASSETS
# =========================================================================

def make_campus_assets():
    rng = random.Random(101)
    # asphalt road (64x64) - satu garis putus-putus bersih di tengah jalan
    road = new_img(64, 64, hex_c("#282A3B"))
    px = road.load()
    for y in range(64):
        for x in range(64):
            if rng.random() < 0.14:
                px[x, y] = hex_c("#202232")
            elif rng.random() < 0.08:
                px[x, y] = hex_c("#34364C")
    d = ImageDraw.Draw(road)
    d.rectangle([10, 31, 28, 33], fill=hex_c("#D8CAA4"))
    d.rectangle([42, 31, 60, 33], fill=hex_c("#D8CAA4"))
    save_k1("asphalt_road.png", road)

    # sidewalk tile (32x32)
    sw = new_img(32, 32, hex_c("#7D7A8C"))
    ds = ImageDraw.Draw(sw)
    for y in range(0, 32, 8):
        ds.line([(0, y), (31, y)], fill=hex_c("#585568"), width=1)
        off = 8 if (y // 8) % 2 else 0
        for x in range(off, 32, 16):
            ds.line([(x, y), (x, y + 7)], fill=hex_c("#585568"), width=1)
            ds.point((x + 1, y + 1), fill=hex_c("#9C98AA"))
    save_k1("sidewalk_tile.png", sw)

    # grass pixel (32x32)
    gr = new_img(32, 32, hex_c("#355248"))
    px = gr.load()
    for _ in range(90):
        gx, gy = rng.randint(0, 31), rng.randint(0, 31)
        px[gx, gy] = hex_c("#486E58") if rng.random() < 0.6 else hex_c("#263D36")
    save_k1("grass_pixel.png", gr)

    # gate pillar (48x128)
    gp = new_img(48, 128, hex_c("#5D586B"))
    dg = ImageDraw.Draw(gp)
    dg.rectangle([0, 0, 47, 127], fill=hex_c("#5D586B"), outline=hex_c("#383446"))
    dg.rectangle([6, 10, 41, 118], fill=hex_c("#6E687D"))
    # stone brick stripes + warm lamp trim
    for y in range(16, 120, 12):
        dg.line([(6, y), (41, y)], fill=hex_c("#4B4659"), width=1)
    dg.rectangle([2, 0, 45, 8], fill=hex_c("#8E869C"))
    dg.rectangle([16, 18, 31, 24], fill=hex_c("#E89B4E"))
    save_k1("gate_pillar.png", gp)

    # gate banner (160x32) - ITERA sign
    gb = new_img(160, 32, hex_c("#2C2942"))
    d = ImageDraw.Draw(gb)
    d.rectangle([0, 0, 159, 31], fill=hex_c("#2C2942"), outline=hex_c("#E8A44E"), width=2)
    d.rectangle([4, 4, 155, 27], outline=hex_c("#645E84"))
    draw_pixel_text(gb, "ITERA", 52, 8, hex_c("#FFF0C8"), scale=3, spacing=1)
    save_k1("gate_banner.png", gb)

    # campus wall + emissive (64x64)
    cw = new_img(64, 64, hex_c("#54526E"))
    cwe = new_img(64, 64)
    dcw = ImageDraw.Draw(cw)
    dcwe = ImageDraw.Draw(cwe)
    for y in range(0, 64, 8):
        dcw.line([(0, y), (63, y)], fill=hex_c("#43415A"))
    for wx, wy in [(8, 10), (36, 10), (8, 38), (36, 38)]:
        dcw.rectangle([wx, wy, wx + 18, wy + 18], fill=hex_c("#2A2842"), outline=hex_c("#8A86A6"))
        dcw.rectangle([wx + 2, wy + 2, wx + 16, wy + 16], fill=hex_c("#FFD48C"))
        dcwe.rectangle([wx + 2, wy + 2, wx + 16, wy + 16], fill=hex_c("#FFC266"))
        dcw.line([(wx + 9, wy + 2), (wx + 9, wy + 16)], fill=hex_c("#43415A"))
    # AC unit on wall
    dcw.rectangle([24, 30, 35, 37], fill=hex_c("#C8CEDE"), outline=hex_c("#586078"))
    dcw.rectangle([26, 32, 31, 35], fill=hex_c("#4B556B"))
    save_k1("campus_wall.png", cw)
    save_k1("campus_wall_emissive.png", cwe)

    # TB2 facade + emissive (96x128)
    tb = new_img(96, 128, hex_c("#4A4563"))
    tbe = new_img(96, 128)
    dt = ImageDraw.Draw(tb)
    dte = ImageDraw.Draw(tbe)
    for fy in (14, 46, 78):
        dt.line([(0, fy - 4), (95, fy - 4)], fill=hex_c("#34304B"), width=2)
        for fx in (10, 40, 70):
            dt.rectangle([fx, fy, fx + 16, fy + 20], fill=hex_c("#26223B"), outline=hex_c("#7E779A"))
            lit = (fx + fy) % 3 != 0
            if lit:
                dt.rectangle([fx + 2, fy + 2, fx + 14, fy + 18], fill=hex_c("#FFE08A"))
                dte.rectangle([fx + 2, fy + 2, fx + 14, fy + 18], fill=hex_c("#FFD060"))
            else:
                dt.rectangle([fx + 2, fy + 2, fx + 14, fy + 18], fill=hex_c("#384266"))
            dt.line([(fx + 8, fy + 2), (fx + 8, fy + 18)], fill=hex_c("#34304B"))
    # warm doorway bottom center
    dt.rectangle([34, 96, 62, 127], fill=hex_c("#251F36"), outline=hex_c("#B8A8C8"))
    dt.rectangle([37, 99, 59, 127], fill=hex_c("#FFE6A0"))
    dte.rectangle([37, 99, 59, 127], fill=hex_c("#FFD470"))
    save_k1("tb2_facade.png", tb)
    save_k1("tb2_facade_emissive.png", tbe)

    # TB2 sign (64x24)
    ts = new_img(64, 24, hex_c("#22253E"))
    tse = new_img(64, 24)
    d = ImageDraw.Draw(ts)
    de = ImageDraw.Draw(tse)
    d.rectangle([0, 0, 63, 23], fill=hex_c("#22253E"), outline=hex_c("#FFD26E"), width=1)
    draw_pixel_text(ts, "ASRAMA", 10, 4, hex_c("#FFE6A4"), scale=1, spacing=1)
    draw_pixel_text(ts, "TB2", 18, 12, hex_c("#FFF4CE"), scale=2, spacing=1)
    draw_pixel_text(tse, "ASRAMA", 10, 4, hex_c("#FFD26E"), scale=1, spacing=1)
    draw_pixel_text(tse, "TB2", 18, 12, hex_c("#FFE699"), scale=2, spacing=1)
    save_k1("tb2_sign.png", ts)
    save_k1("tb2_sign_emissive.png", tse)

    # Trees (tree_a 64x88, tree_b 64x80, bush_fg 64x40)
    for name, w, h, c_dark, c_mid, c_hi in [
        ("tree_a.png", 64, 88, hex_c("#1E383B"), hex_c("#2F5A4E"), hex_c("#5C8E66")),
        ("tree_b.png", 64, 80, hex_c("#243342"), hex_c("#3C5859"), hex_c("#74986C")),
    ]:
        tr = new_img(w, h)
        d = ImageDraw.Draw(tr)
        # trunk
        d.polygon([(28, h), (36, h), (34, h // 2), (30, h // 2)], fill=hex_c("#3B282B"))
        d.line([(33, h), (33, h // 2)], fill=hex_c("#583E3D"))
        # pixel foliage clusters
        blobs = [(32, 30, 22), (18, 36, 14), (46, 36, 14), (24, 20, 14), (40, 22, 13)]
        for bx, by, br in blobs:
            px_circle(d, bx, by, br, c_dark)
        for bx, by, br in blobs:
            px_circle(d, bx - 1, by - 3, br - 3, c_mid)
        for bx, by, br in [(24, 16, 9), (38, 18, 8), (16, 30, 8)]:
            px_circle(d, bx, by, br, c_hi)
        save_k1(name, tr)

    bush = new_img(64, 40)
    db = ImageDraw.Draw(bush)
    for bx, by, br in [(14, 28, 13), (32, 24, 16), (50, 28, 13)]:
        px_circle(db, bx, by, br, hex_c("#111424"))
        px_circle(db, bx - 1, by - 2, br - 3, hex_c("#1A2236"))
    save_k1("bush_fg.png", bush)

    # lamp post (24x96)
    lp = new_img(24, 96)
    dl = ImageDraw.Draw(lp)
    dl.rectangle([10, 16, 13, 95], fill=hex_c("#24273C"))
    dl.rectangle([8, 88, 15, 95], fill=hex_c("#383E5C"))
    dl.polygon([(6, 16), (17, 16), (14, 8), (9, 8)], fill=hex_c("#FFE89E"), outline=hex_c("#24273C"))
    dl.rectangle([7, 6, 16, 8], fill=hex_c("#383E5C"))
    save_k1("lamp_post.png", lp)

    # power pole (32x128)
    pp = new_img(32, 128)
    dp = ImageDraw.Draw(pp)
    dp.rectangle([14, 10, 17, 127], fill=hex_c("#2A2C40"))
    dp.rectangle([4, 18, 27, 21], fill=hex_c("#3A3D58"))
    dp.rectangle([6, 30, 25, 33], fill=hex_c("#3A3D58"))
    for ix in (6, 15, 24):
        dp.rectangle([ix, 15, ix + 1, 18], fill=hex_c("#8DA4C8"))
    save_k1("power_pole.png", pp)

    # bench pixel (48x32)
    bn = new_img(48, 32)
    dbn = ImageDraw.Draw(bn)
    dbn.rectangle([4, 20, 7, 31], fill=hex_c("#2C263B"))
    dbn.rectangle([40, 20, 43, 31], fill=hex_c("#2C263B"))
    dbn.rectangle([2, 16, 45, 20], fill=hex_c("#8E5B3E"), outline=hex_c("#472C22"))
    dbn.rectangle([4, 6, 43, 10], fill=hex_c("#A66D4A"), outline=hex_c("#472C22"))
    dbn.rectangle([4, 11, 43, 14], fill=hex_c("#8E5B3E"), outline=hex_c("#472C22"))
    save_k1("bench_pixel.png", bn)

    # sign post (16x80) & sign boards (48x18)
    sp = new_img(16, 80)
    dsp = ImageDraw.Draw(sp)
    dsp.rectangle([6, 6, 9, 79], fill=hex_c("#4E4B66"), outline=hex_c("#2A283A"))
    save_k1("sign_post.png", sp)

    for idx, label, arrow_dir in [(0, "2BT", -1), (1, "TB2", -1), (2, "TB2", 1)]:
        sb = new_img(48, 18)
        dsb = ImageDraw.Draw(sb)
        dsb.rounded_rectangle([1, 1, 46, 16], radius=2, fill=hex_c("#E8D6B4"), outline=hex_c("#4D3E3B"))
        if idx == 0:
            # upside down/confused look
            dsb.rectangle([3, 3, 44, 14], fill=hex_c("#D4B894"))
            draw_pixel_text(sb, "???", 14, 6, hex_c("#4E352E"), scale=1, spacing=2)
        else:
            draw_pixel_text(sb, label, 8 if arrow_dir > 0 else 18, 6, hex_c("#2E3856"), scale=1, spacing=1)
            ax = 34 if arrow_dir > 0 else 10
            dsb.line([(ax - 4 * arrow_dir, 8), (ax + 4 * arrow_dir, 8)], fill=hex_c("#D4622A"), width=2)
            dsb.point((ax + 2 * arrow_dir, 6), fill=hex_c("#D4622A"))
            dsb.point((ax + 2 * arrow_dir, 10), fill=hex_c("#D4622A"))
        save_k1(f"sign_board_{idx}.png", sb)

    # suitcase (28x36)
    sc = new_img(28, 36)
    dsc = ImageDraw.Draw(sc)
    dsc.rectangle([10, 2, 17, 9], outline=hex_c("#38324C"), width=2)
    dsc.rounded_rectangle([4, 9, 23, 31], radius=3, fill=hex_c("#584D7A"), outline=hex_c("#2A233D"))
    dsc.rectangle([7, 13, 20, 27], outline=hex_c("#8E7DB8"))
    dsc.rectangle([6, 31, 9, 35], fill=hex_c("#2A233D"))
    dsc.rectangle([18, 31, 21, 35], fill=hex_c("#2A233D"))
    save_k1("suitcase.png", sc)

    # plank (64x14)
    pl = new_img(64, 14, hex_c("#8B5A3C"))
    dpl = ImageDraw.Draw(pl)
    dpl.rectangle([0, 0, 63, 13], fill=hex_c("#9C6644"), outline=hex_c("#4A2E1F"))
    dpl.line([(2, 4), (60, 4)], fill=hex_c("#B87E56"))
    dpl.line([(4, 9), (58, 9)], fill=hex_c("#75482E"))
    save_k1("plank.png", pl)

    # flowerbed (64x24)
    fb = new_img(64, 24)
    dfb = ImageDraw.Draw(fb)
    dfb.rectangle([2, 14, 61, 23], fill=hex_c("#6B4436"), outline=hex_c("#3B241E"))
    for fx in range(8, 58, 9):
        dfb.line([(fx, 14), (fx, 6)], fill=hex_c("#47784C"), width=2)
        dfb.ellipse([fx - 3, 2, fx + 3, 7], fill=hex_c("#4EA458"))
    save_k1("flowerbed.png", fb)


# =========================================================================
# 4. DORM PART A & PART B ASSETS
# =========================================================================

def make_dorm_assets():
    rng = random.Random(202)
    # warm wall (64x64) - krem-hangat bertekstur sedang agar cahaya tetap kontras
    dw = new_img(64, 64, hex_c("#8E7B78"))
    ddw = ImageDraw.Draw(dw)
    ddw.rectangle([0, 56, 63, 63], fill=hex_c("#5A4B4E"))
    ddw.line([(0, 56), (63, 56)], fill=hex_c("#B5A09B"))
    for _ in range(48):
        ddw.point((rng.randint(0, 63), rng.randint(0, 54)), fill=hex_c("#7E6D6B"))
    save_k1("dorm_wall_warm.png", dw)

    # floor tile (32x32)
    ft = new_img(32, 32, hex_c("#7D7375"))
    dft = ImageDraw.Draw(ft)
    dft.rectangle([0, 0, 31, 31], outline=hex_c("#5C5358"))
    dft.line([(16, 0), (16, 31)], fill=hex_c("#5C5358"))
    dft.line([(0, 16), (31, 16)], fill=hex_c("#5C5358"))
    dft.point((2, 2), fill=hex_c("#A69B9D"))
    dft.point((18, 18), fill=hex_c("#A69B9D"))
    save_k1("dorm_floor_tile.png", ft)

    # ceiling (32x32)
    ce = new_img(32, 32, hex_c("#6E6576"))
    dce = ImageDraw.Draw(ce)
    dce.rectangle([0, 0, 31, 31], outline=hex_c("#524B5A"))
    save_k1("dorm_ceiling.png", ce)

    # stair step (32x16)
    st = new_img(32, 16, hex_c("#9D8276"))
    dst = ImageDraw.Draw(st)
    dst.rectangle([0, 0, 31, 3], fill=hex_c("#D9C0AE"))
    dst.rectangle([0, 4, 31, 15], fill=hex_c("#7C655D"))
    save_k1("stair_step.png", st)

    # corridor door (36x64)
    dr = new_img(36, 64, hex_c("#5E433A"))
    ddr = ImageDraw.Draw(dr)
    ddr.rectangle([0, 0, 35, 63], fill=hex_c("#785242"), outline=hex_c("#3C2722"), width=2)
    ddr.rectangle([5, 6, 30, 26], fill=hex_c("#634235"), outline=hex_c("#8F6755"))
    ddr.rectangle([5, 32, 30, 56], fill=hex_c("#634235"), outline=hex_c("#8F6755"))
    ddr.rectangle([26, 30, 29, 34], fill=hex_c("#F0C86E"))  # handle
    ddr.rectangle([13, 12, 22, 16], fill=hex_c("#E6D4B8"))  # room plate
    save_k1("corridor_door.png", dr)

    # corridor window + emissive (48x48)
    cw = new_img(48, 48, hex_c("#7E6D76"))
    cwe = new_img(48, 48)
    dc = ImageDraw.Draw(cw)
    dce = ImageDraw.Draw(cwe)
    dc.rectangle([0, 0, 47, 47], fill=hex_c("#E8DFD4"), outline=hex_c("#685A64"), width=2)
    # warm afternoon sunset pane
    for y in range(4, 44):
        c = lerp_c(hex_c("#9890C4"), hex_c("#FFD4A0"), (y - 4) / 40.0)
        dc.line([(4, y), (43, y)], fill=c)
        dce.line([(4, y), (43, y)], fill=lerp_c(hex_c("#585080"), hex_c("#FFB870"), (y - 4) / 40.0))
    dc.line([(24, 4), (24, 43)], fill=hex_c("#E8DFD4"), width=2)
    dc.line([(4, 24), (43, 24)], fill=hex_c("#E8DFD4"), width=2)
    dce.line([(24, 4), (24, 43)], fill=(0, 0, 0, 255), width=2)
    dce.line([(4, 24), (43, 24)], fill=(0, 0, 0, 255), width=2)
    save_k1("corridor_window.png", cw)
    save_k1("corridor_window_emissive.png", cwe)

    # bulletin board (48x32)
    bb = new_img(48, 32)
    dbb = ImageDraw.Draw(bb)
    dbb.rectangle([0, 0, 47, 31], fill=hex_c("#A27554"), outline=hex_c("#5C3D2E"), width=2)
    for px0, py0, pc in [(6, 6, "#FFE680"), (16, 8, "#A6E2FF"), (28, 5, "#FFC2D1"), (10, 18, "#FFF4DF"), (26, 17, "#C8F5A6")]:
        dbb.rectangle([px0, py0, px0 + 8, py0 + 8], fill=hex_c(pc), outline=hex_c("#7D6B5E"))
    save_k1("bulletin_board.png", bb)

    # mailbox grid (48x36)
    mb = new_img(48, 36, hex_c("#5A627A"))
    dmb = ImageDraw.Draw(mb)
    dmb.rectangle([0, 0, 47, 35], outline=hex_c("#34394A"), width=2)
    for y in range(4, 32, 7):
        for x in range(4, 44, 10):
            dmb.rectangle([x, y, x + 7, y + 5], fill=hex_c("#747E9C"), outline=hex_c("#3E4559"))
            dmb.line([(x + 2, y + 2), (x + 5, y + 2)], fill=hex_c("#262B3A"))
    save_k1("mailbox_grid.png", mb)

    # shoe rack (48x24)
    sr = new_img(48, 24)
    dsr = ImageDraw.Draw(sr)
    dsr.rectangle([2, 4, 45, 23], outline=hex_c("#4D352A"), width=2)
    dsr.line([(2, 13), (45, 13)], fill=hex_c("#7D5642"), width=2)
    for sx, sc in [(7, "#2E3A5E"), (18, "#8A4646"), (30, "#D8D2C6")]:
        dsr.rectangle([sx, 8, sx + 7, 12], fill=hex_c(sc))
        dsr.rectangle([sx + 2, 18, sx + 9, 22], fill=hex_c(sc))
    save_k1("shoe_rack.png", sr)

    # laundry line (64x32)
    ll = new_img(64, 32)
    dll = ImageDraw.Draw(ll)
    dll.line([(0, 4), (63, 7)], fill=hex_c("#4A445C"), width=1)
    dll.rectangle([8, 6, 18, 22], fill=hex_c("#7E9EC4"), outline=hex_c("#455878"))
    dll.rectangle([26, 7, 36, 20], fill=hex_c("#E8A2A2"), outline=hex_c("#784852"))
    dll.rectangle([44, 8, 54, 24], fill=hex_c("#95C49E"), outline=hex_c("#4B6E55"))
    save_k1("laundry_line.png", ll)

    # ---- PART B: Night Room (Waneella moody indigo) ----
    rw = new_img(64, 64, hex_c("#262544"))
    drw = ImageDraw.Draw(rw)
    drw.rectangle([0, 56, 63, 63], fill=hex_c("#18172E"))
    drw.line([(0, 56), (63, 56)], fill=hex_c("#3C3A68"))
    for _ in range(36):
        drw.point((rng.randint(0, 63), rng.randint(0, 54)), fill=hex_c("#201F3A"))
    save_k1("room_wall_night.png", rw)

    # night window + emissive (64x64)
    nw = new_img(64, 64)
    nwe = new_img(64, 64)
    dnw = ImageDraw.Draw(nw)
    dnwe = ImageDraw.Draw(nwe)
    dnw.rectangle([0, 0, 63, 63], fill=hex_c("#3C406B"), outline=hex_c("#1B1D38"), width=3)
    for y in range(4, 60):
        c = lerp_c(hex_c("#0E1432"), hex_c("#263564"), (y - 4) / 56.0)
        dnw.line([(4, y), (59, y)], fill=c)
        dnwe.line([(4, y), (59, y)], fill=lerp_c(hex_c("#121D48"), hex_c("#3A5896"), (y - 4) / 56.0))
    # moon & stars inside window
    px_circle(dnw, 44, 16, 6, hex_c("#E4F6FF"))
    px_circle(dnwe, 44, 16, 6, hex_c("#B8ECFF"))
    for sx, sy in [(14, 12), (24, 18), (18, 28), (52, 28)]:
        dnw.point((sx, sy), fill=hex_c("#D8F0FF"))
        dnwe.point((sx, sy), fill=hex_c("#D8F0FF"))
    # tiny city silhouette at window bottom
    dnw.rectangle([4, 46, 20, 59], fill=hex_c("#12142B"))
    dnw.rectangle([22, 40, 38, 59], fill=hex_c("#181B38"))
    dnw.rectangle([40, 48, 59, 59], fill=hex_c("#12142B"))
    for wx, wy in [(9, 50), (26, 45), (32, 50), (48, 52)]:
        dnw.rectangle([wx, wy, wx + 2, wy + 2], fill=hex_c("#FFD478"))
        dnwe.rectangle([wx, wy, wx + 2, wy + 2], fill=hex_c("#FFD478"))
    dnw.line([(32, 4), (32, 59)], fill=hex_c("#3C406B"), width=2)
    dnw.line([(4, 32), (59, 32)], fill=hex_c("#3C406B"), width=2)
    dnwe.line([(32, 4), (32, 59)], fill=(0, 0, 0, 255), width=2)
    dnwe.line([(4, 32), (59, 32)], fill=(0, 0, 0, 255), width=2)
    save_k1("night_window.png", nw)
    save_k1("night_window_emissive.png", nwe)

    # bed top & side
    bt = new_img(48, 32, hex_c("#3F4C7A"))
    dbt = ImageDraw.Draw(bt)
    dbt.rectangle([0, 0, 11, 31], fill=hex_c("#D8DCEB"), outline=hex_c("#6A749C"))
    dbt.rectangle([12, 0, 47, 31], fill=hex_c("#3A4875"), outline=hex_c("#22294A"))
    save_k1("bed_top.png", bt)

    bs = new_img(48, 24, hex_c("#3B2C38"))
    dbs = ImageDraw.Draw(bs)
    dbs.rectangle([0, 0, 47, 8], fill=hex_c("#48578A"), outline=hex_c("#262E52"))
    dbs.rectangle([2, 8, 45, 23], fill=hex_c("#4D3833"))
    save_k1("bed_side.png", bs)

    # desk wood (32x32)
    dw2 = new_img(32, 32, hex_c("#6E4A3A"))
    ddw2 = ImageDraw.Draw(dw2)
    ddw2.rectangle([0, 0, 31, 31], outline=hex_c("#452C22"))
    ddw2.line([(2, 8), (28, 8)], fill=hex_c("#8A5F4A"))
    ddw2.line([(4, 20), (26, 20)], fill=hex_c("#58382B"))
    save_k1("desk_wood.png", dw2)

    # wardrobe (40x80)
    wd = new_img(40, 80, hex_c("#3C2D3C"))
    dwd = ImageDraw.Draw(wd)
    dwd.rectangle([0, 0, 39, 79], outline=hex_c("#1E1624"), width=2)
    dwd.line([(20, 4), (20, 75)], fill=hex_c("#1E1624"), width=2)
    dwd.rectangle([15, 36, 17, 44], fill=hex_c("#D4A86A"))
    dwd.rectangle([23, 36, 25, 44], fill=hex_c("#D4A86A"))
    save_k1("wardrobe.png", wd)

    # AC unit + emissive (48x18)
    ac = new_img(48, 18)
    ace = new_img(48, 18)
    dac = ImageDraw.Draw(ac)
    dac.rounded_rectangle([1, 1, 46, 16], radius=2, fill=hex_c("#7E86A4"), outline=hex_c("#3D425C"))
    dac.line([(4, 13), (42, 13)], fill=hex_c("#32364E"), width=2)
    dac.point((41, 6), fill=hex_c("#5CFF8C"))
    ace.putpixel((41, 6), hex_c("#5CFF8C"))
    save_k1("ac_unit.png", ac)
    save_k1("ac_unit_emissive.png", ace)

    # wall calendar (24x28)
    cal = new_img(24, 28, hex_c("#E8DFD2"))
    dcal = ImageDraw.Draw(cal)
    dcal.rectangle([0, 0, 23, 6], fill=hex_c("#B85058"))
    for y in range(10, 25, 4):
        for x in range(4, 21, 4):
            dcal.point((x, y), fill=hex_c("#524C68"))
    dcal.rectangle([15, 13, 18, 16], outline=hex_c("#D94A4A"))
    save_k1("wall_calendar.png", cal)

    # suitcase_open (40x24)
    so = new_img(40, 24)
    dso = ImageDraw.Draw(so)
    dso.rectangle([2, 10, 37, 23], fill=hex_c("#4A3F6E"), outline=hex_c("#26203D"))
    dso.polygon([(2, 10), (14, 2), (24, 2), (16, 10)], fill=hex_c("#6A5B94"), outline=hex_c("#26203D"))
    dso.rectangle([16, 12, 34, 19], fill=hex_c("#D8C294"))
    save_k1("suitcase_open.png", so)

    # small room items (photo_frame 16x18, notebook 16x16, mug 14x16, laptop_glow 24x18, desk_lamp 20x24)
    pf = new_img(16, 18)
    dpf = ImageDraw.Draw(pf)
    dpf.rectangle([2, 2, 13, 16], fill=hex_c("#D4A86A"), outline=hex_c("#5A3E28"))
    dpf.rectangle([4, 4, 11, 13], fill=hex_c("#89A8C8"))
    dpf.rectangle([5, 8, 7, 13], fill=hex_c("#3C3858"))
    dpf.rectangle([8, 9, 10, 13], fill=hex_c("#4D4468"))
    save_k1("photo_frame.png", pf)

    nb = new_img(16, 16)
    dnb = ImageDraw.Draw(nb)
    dnb.rectangle([2, 3, 13, 14], fill=hex_c("#E8C468"), outline=hex_c("#6E4E24"))
    dnb.line([(4, 3), (4, 14)], fill=hex_c("#8C522E"), width=2)
    save_k1("notebook.png", nb)

    mg = new_img(14, 16)
    dmg = ImageDraw.Draw(mg)
    dmg.rectangle([2, 4, 10, 14], fill=hex_c("#F0E6D6"), outline=hex_c("#6B5A52"))
    dmg.rectangle([10, 6, 12, 11], outline=hex_c("#6B5A52"))
    dmg.rectangle([3, 5, 9, 7], fill=hex_c("#5A3828"))
    save_k1("mug.png", mg)

    lp = new_img(24, 18)
    lpe = new_img(24, 18)
    dlp = ImageDraw.Draw(lp)
    dlpe = ImageDraw.Draw(lpe)
    dlp.polygon([(2, 16), (14, 16), (16, 13), (4, 13)], fill=hex_c("#485074"))
    dlp.polygon([(14, 14), (21, 14), (22, 3), (15, 3)], fill=hex_c("#8CEBFF"), outline=hex_c("#2B324E"))
    dlpe.polygon([(15, 13), (20, 13), (21, 4), (16, 4)], fill=hex_c("#74DEFF"))
    save_k1("laptop_glow.png", lp)
    save_k1("laptop_glow_emissive.png", lpe)

    dl = new_img(20, 24)
    dle = new_img(20, 24)
    ddl = ImageDraw.Draw(dl)
    ddle = ImageDraw.Draw(dle)
    ddl.rectangle([6, 20, 14, 23], fill=hex_c("#4A4460"))
    ddl.line([(10, 20), (14, 10), (8, 5)], fill=hex_c("#665E7E"), width=2)
    ddl.polygon([(3, 8), (11, 8), (9, 3), (5, 3)], fill=hex_c("#FFD46E"), outline=hex_c("#4A4460"))
    ddle.rectangle([4, 6, 10, 8], fill=hex_c("#FFE688"))
    save_k1("desk_lamp.png", dl)
    save_k1("desk_lamp_emissive.png", dle)


# =========================================================================
# 5. RAIN, BALCONY & COLLECTIBLES
# =========================================================================

def make_rain_balcony_assets():
    # balcony tile (32x32)
    bt = new_img(32, 32, hex_c("#2D2B4C"))
    dbt = ImageDraw.Draw(bt)
    dbt.rectangle([0, 0, 31, 31], outline=hex_c("#1B1932"))
    dbt.line([(16, 0), (16, 31)], fill=hex_c("#1B1932"))
    dbt.line([(0, 16), (31, 16)], fill=hex_c("#1B1932"))
    dbt.point((2, 2), fill=hex_c("#484674"))
    save_k1("balcony_tile.png", bt)

    # balcony iron railing (64x40) - jeruji tipis agar tokoh di belakang tetap jelas
    br = new_img(64, 40)
    dbr = ImageDraw.Draw(br)
    dbr.rectangle([0, 3, 63, 5], fill=hex_c("#525A8E"), outline=hex_c("#181A32"))
    dbr.rectangle([0, 35, 63, 37], fill=hex_c("#242848"))
    for x in range(4, 64, 12):
        dbr.rectangle([x, 6, x + 1, 39], fill=hex_c("#2A3056"))
        dbr.line([(x, 6), (x, 38)], fill=hex_c("#606BA0"))
    save_k1("balcony_rail.png", br)

    # terracotta pot (24x24)
    pt = new_img(24, 24)
    dpt = ImageDraw.Draw(pt)
    dpt.polygon([(3, 5), (20, 5), (17, 23), (6, 23)], fill=hex_c("#8E4D3E"), outline=hex_c("#42211C"))
    dpt.rectangle([2, 2, 21, 6], fill=hex_c("#A85E4C"), outline=hex_c("#42211C"))
    save_k1("terracotta_pot.png", pt)

    # flower bud & flower yellow (16x20)
    for name, petal in [("flower_bud.png", hex_c("#4A5878")), ("flower_yellow.png", hex_c("#FFE05C"))]:
        fl = new_img(16, 20)
        dfl = ImageDraw.Draw(fl)
        dfl.line([(8, 19), (8, 8)], fill=hex_c("#3C6E4E"), width=2)
        dfl.ellipse([4, 12, 8, 15], fill=hex_c("#4A845C"))
        px_circle(dfl, 8, 6, 4, petal)
        if name == "flower_yellow.png":
            dfl.rectangle([7, 5, 9, 7], fill=hex_c("#FF9E2C"))
        save_k1(name, fl)

    # notebook open (24x16)
    no = new_img(24, 16)
    dno = ImageDraw.Draw(no)
    dno.rectangle([1, 3, 22, 14], fill=hex_c("#6B4E3E"))
    dno.polygon([(2, 2), (11, 4), (11, 13), (2, 11)], fill=hex_c("#FFF6E4"))
    dno.polygon([(12, 4), (21, 2), (21, 11), (12, 13)], fill=hex_c("#F4E6CE"))
    dno.line([(4, 6), (9, 7)], fill=hex_c("#8E7E74"))
    dno.line([(14, 7), (19, 6)], fill=hex_c("#8E7E74"))
    save_k1("notebook_open.png", no)

    # raindrop big (12x18)
    rd = new_img(12, 18)
    drd = ImageDraw.Draw(rd)
    drd.polygon([(6, 1), (10, 10), (6, 16), (2, 10)], fill=hex_c("#9CEBFF"))
    drd.ellipse([2, 8, 10, 16], fill=hex_c("#74C8F4"))
    drd.point((4, 10), fill=hex_c("#FFFFFF"))
    save_k1("raindrop_big.png", rd)

    # collectibles (18x20)
    pg = new_img(18, 20)
    dpg = ImageDraw.Draw(pg)
    dpg.rectangle([3, 2, 14, 17], fill=hex_c("#FFF6E0"), outline=hex_c("#C29064"))
    for y in (6, 9, 12):
        dpg.line([(5, y), (12, y)], fill=hex_c("#8C7A6B"))
    save_k1("page_collectible.png", pg)

    bk = new_img(18, 20)
    dbk = ImageDraw.Draw(bk)
    dbk.line([(9, 18), (9, 8)], fill=hex_c("#4C8854"), width=2)
    px_circle(dbk, 9, 6, 4, hex_c("#FFE04C"))
    dbk.rectangle([8, 5, 10, 7], fill=hex_c("#E8861C"))
    save_k1("bunga_kuning.png", bk)

    kk = new_img(18, 20)
    dkk = ImageDraw.Draw(kk)
    dkk.polygon([(6, 3), (11, 3), (11, 12), (15, 14), (14, 17), (6, 15)], fill=hex_c("#FFD43B"), outline=hex_c("#8C5618"))
    dkk.line([(6, 5), (11, 5)], fill=hex_c("#FFF4B0"))
    save_k1("kaus_kaki_kuning.png", kk)


def main():
    make_kuning_sheet()
    make_character_sheets()
    make_skies()
    make_city_skyline()
    make_campus_assets()
    make_dorm_assets()
    make_rain_balcony_assets()
    print("Generated pixel3d K1 assets in:", OUT_K1, "and", OUT_CH)


if __name__ == "__main__":
    main()
