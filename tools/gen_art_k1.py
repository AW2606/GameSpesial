"""Aset sementara prosedural untuk Pembuka + Kenangan 1 (GDD 14, 15).

Jalankan dari folder proyek:  python tools/gen_art_k1.py
Siluet digambar 4x lebih besar lalu dikecilkan dan diberi ambang supaya tepinya bersih seperti pixel art.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from gen_art import ROOT, hexc, out, SIL, RIM, YELLOW, YELLOW_SH, YELLOW_HI  # noqa: E402

S = 4  # supersampling
CREAM = hexc("#F7EEDC")
INK = hexc("#2A2440")
NAVY = hexc("#2B2850")
NAVY2 = hexc("#1B1E3A")
ROSE = hexc("#A86E86")
PATH_B = hexc("#B58A7E")


# ------------------------------------------------------------------ util siluet

def finalize(big, w, h, color=SIL, rim=hexc("#5A4E78"), rim_side="left"):
    """Kecilkan, ambang alfa, isi warna siluet, beri rim 1 px di sisi yang terkena cahaya."""
    small = big.resize((w, h), Image.BOX)
    px = small.load()
    mask = [[px[x, y][3] >= 110 for x in range(w)] for y in range(h)]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    o = img.load()
    for y in range(h):
        for x in range(w):
            if not mask[y][x]:
                continue
            o[x, y] = color
            if rim:
                dx = -1 if rim_side == "left" else 1
                nx = x + dx
                up = y - 1
                edge_side = nx < 0 or nx >= w or not mask[y][nx]
                edge_top = up < 0 or not mask[up][x]
                if edge_side or (edge_top and y < h * 0.45):
                    o[x, y] = rim
    return img


def limb(d, a, b, width, fill=(255, 255, 255, 255)):
    d.line([a, b], fill=fill, width=int(width))
    r = width / 2
    for p in (a, b):
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=fill)


def at(angle_deg, length, origin):
    a = math.radians(angle_deg)
    return (origin[0] + math.sin(a) * length, origin[1] + math.cos(a) * length)


def person(w, h, *, legs=(0, 0), arms=(0, 0), bob=0, head_dx=0, head_dy=0, hunch=0,
           backpack=True, hair="short", sit=False, arm_up=None, hijab=False, book=False,
           skirt=False, knee=(0, 0)):
    """Gambar satu frame siluet manusia menghadap kanan. Satuan dalam piksel frame (x S)."""
    big = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    W = (255, 255, 255, 255)
    k = S
    cx = w / 2
    ground = h - 0.5
    scale = h / 40.0
    hip_y = ground - (16 if not sit else 12) * scale + bob
    sh_y = hip_y - 13 * scale
    head_c = (cx + 0.6 + head_dx + hunch * 0.6, sh_y - 4.6 * scale + head_dy + hunch * 0.5)

    def P(p):
        return (p[0] * k, p[1] * k)

    # kaki
    leg_len = 16 * scale
    if sit:
        hip = (cx, hip_y)
        knee_p = (cx + 7 * scale, hip_y)
        for off in (-0.6, 0.6):
            limb(d, P((hip[0] + off, hip[1])), P((knee_p[0] + off, knee_p[1])), 2.8 * k, W)
            limb(d, P((knee_p[0] + off, knee_p[1])), P((knee_p[0] + off - 0.5, ground)), 2.6 * k, W)
            d.rectangle([P((knee_p[0] - 0.5, ground - 1.2)), P((knee_p[0] + 2.0, ground))], fill=W)
    elif skirt:
        # rok panjang: trapesium, kaki hanya terlihat sedikit di bawah
        sway = legs[0] * 0.05
        d.polygon([P((cx - 3.2, hip_y)), P((cx + 3.2, hip_y)),
                   P((cx + 5.0 + sway, ground - 1.2)), P((cx - 5.0 + sway, ground - 1.2))], fill=W)
        for ang in legs:
            foot = at(ang, leg_len, (cx, hip_y))
            d.rectangle([P((foot[0] - 1.2, ground - 1.4)), P((foot[0] + 1.6, ground))], fill=W)
    else:
        for i, ang in enumerate(legs):
            hip = (cx, hip_y)
            kn = at(ang + knee[i] * 0.5, leg_len * 0.52, hip)
            foot = at(ang - knee[i] * 0.4, leg_len * 0.5, kn)
            foot = (foot[0], min(foot[1], ground))
            limb(d, P(hip), P(kn), 2.9 * k, W)
            limb(d, P(kn), P(foot), 2.6 * k, W)
            d.rectangle([P((foot[0] - 1.0, foot[1] - 1.2)), P((foot[0] + 2.2, foot[1]))], fill=W)

    # badan
    top_w = 3.6 * scale
    bot_w = 3.0 * scale
    d.polygon([P((cx - top_w + hunch * 0.4, sh_y)), P((cx + top_w + hunch * 0.6, sh_y)),
               P((cx + bot_w, hip_y + 1)), P((cx - bot_w, hip_y + 1))], fill=W)
    if backpack:
        d.rounded_rectangle([P((cx - top_w - 3.2 + hunch * 0.3, sh_y + 0.8)),
                             P((cx - top_w + 1.0, sh_y + 10.5 * scale))], radius=2 * k, fill=W)
    # leher + kepala
    limb(d, P((cx + hunch * 0.5, sh_y + 0.5)), P((head_c[0] - 0.3, head_c[1] + 2.5)), 2.2 * k, W)
    r = 3.6 * scale
    if hijab:
        # kerudung panjang menutupi bahu (siluet lembut)
        d.ellipse([P((head_c[0] - r - 0.6, head_c[1] - r - 0.6)), P((head_c[0] + r + 0.4, head_c[1] + r + 0.4))], fill=W)
        d.polygon([P((head_c[0] - r - 0.8, head_c[1])), P((head_c[0] + r + 0.2, head_c[1])),
                   P((cx + top_w + 1.6, sh_y + 7 * scale)), P((cx - top_w - 1.8, sh_y + 7 * scale))], fill=W)
    else:
        d.ellipse([P((head_c[0] - r, head_c[1] - r)), P((head_c[0] + r, head_c[1] + r))], fill=W)
        if hair == "short":
            d.ellipse([P((head_c[0] - r - 0.4, head_c[1] - r - 0.5)), P((head_c[0] + r - 0.6, head_c[1] + 0.5))], fill=W)
        elif hair == "curly":
            for a in range(0, 360, 50):
                hx = head_c[0] + math.cos(math.radians(a)) * r * 0.9
                hy = head_c[1] - r * 0.35 + math.sin(math.radians(a)) * r * 0.75
                d.ellipse([P((hx - 1.4, hy - 1.4)), P((hx + 1.4, hy + 1.4))], fill=W)
        elif hair == "cap":
            d.chord([P((head_c[0] - r - 0.2, head_c[1] - r - 0.6)), P((head_c[0] + r + 0.2, head_c[1] + r))], 180, 360, fill=W)
            d.rectangle([P((head_c[0], head_c[1] - 1.0)), P((head_c[0] + r + 2.4, head_c[1] - 0.2))], fill=W)

    # lengan
    shoulder = (cx + 0.4 + hunch * 0.5, sh_y + 1.0)
    arm_len = 12 * scale
    if book:
        # memeluk buku di depan dada
        limb(d, P(shoulder), P((cx + 3.4, sh_y + 6.5)), 2.3 * k, W)
        d.rectangle([P((cx + 2.6, sh_y + 2.0)), P((cx + 5.6, sh_y + 9.5))], fill=W)
    elif arm_up is not None:
        # arm_up: titik tangan relatif terhadap kepala (telepon, melambai, menulis)
        hand = (head_c[0] + arm_up[0], head_c[1] + arm_up[1])
        elbow = ((shoulder[0] + hand[0]) / 2 + 2.2, (shoulder[1] + hand[1]) / 2 + 2.2)
        limb(d, P(shoulder), P(elbow), 2.3 * k, W)
        limb(d, P(elbow), P(hand), 2.1 * k, W)
        other = at(arms[1], arm_len, (shoulder[0] - 0.6, shoulder[1]))
        limb(d, P((shoulder[0] - 0.6, shoulder[1])), P(other), 2.2 * k, W)
    else:
        for ang in arms:
            hand = at(ang, arm_len, shoulder)
            limb(d, P(shoulder), P(hand), 2.2 * k, W)
    return big


def strip(frames, w, h, **fin):
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(finalize(f, w, h, **fin), (i * w, 0))
    return img


# ------------------------------------------------------------------ Adwa (24x40)

def adwa_sheets():
    W_, H_ = 24, 40
    sheets = {}
    sheets["idle"] = [person(W_, H_, legs=(-3, 4), arms=(-6, 8), bob=b) for b in (0, 0, 0.6, 0.6)]
    walk = []
    for i in range(8):
        t = i / 8 * math.tau
        s = math.sin(t)
        walk.append(person(W_, H_, legs=(s * 24, -s * 24), knee=(max(0, -s) * 30, max(0, s) * 30),
                           arms=(-s * 20, s * 20), bob=abs(math.cos(t)) * -0.8 + 0.4))
    sheets["walk"] = walk
    sheets["down"] = [person(W_, H_, legs=(-3, 4), arms=(-4, 6), head_dx=dx, head_dy=dy, hunch=hu)
                      for dx, dy, hu in ((0.6, 0.8, 0.6), (1.2, 1.8, 1.2), (1.6, 2.6, 1.8))]
    sheets["phone"] = [person(W_, H_, legs=(-3, 4), arms=(0, 6), arm_up=(1.5, 1.0), bob=b, head_dx=0.2) for b in (0, 0.5)]
    sheets["sit"] = [person(W_, H_, sit=True, arms=(25, 30), bob=b) for b in (0, 0.5)]
    sheets["write"] = [person(W_, H_, sit=True, arm_up=(6 + (i % 2), 9 + (i // 2)), arms=(0, 30), hunch=1.0, head_dy=0.8) for i in range(4)]
    sheets["turn"] = [person(W_, H_, legs=(-3, 4), arms=(-6, 8), head_dx=-dx) for dx in (0.6, 1.4, 2.0)]
    sheets["wave"] = [person(W_, H_, legs=(-3, 4), arms=(0, 6), arm_up=(4 + o, -6 - abs(o))) for o in (0, 1.5, 0, -1.5)]
    for name, frames in sheets.items():
        out(f"art/sprites/adwa_{name}.png", strip(frames, W_, H_))


# ------------------------------------------------------------------ NPC (22x38)

def npc_sheets():
    W_, H_ = 22, 38
    for key, hair, backpack in (("npc_a", "cap", False), ("npc_b", "curly", False), ("npc_c", "short", True)):
        idle = [person(W_, H_, legs=(-3, 4), arms=(-6, 8), bob=b, hair=hair, backpack=backpack) for b in (0, 0.6)]
        walk = []
        for i in range(6):
            t = i / 6 * math.tau
            s = math.sin(t)
            walk.append(person(W_, H_, legs=(s * 22, -s * 22), knee=(max(0, -s) * 28, max(0, s) * 28),
                               arms=(-s * 18, s * 18), bob=abs(math.cos(t)) * -0.8 + 0.4, hair=hair, backpack=backpack))
        out(f"art/sprites/{key}_idle.png", strip(idle, W_, H_))
        out(f"art/sprites/{key}_walk.png", strip(walk, W_, H_))
        sit = [person(W_, H_, sit=True, arm_up=(6 + (i % 2), 9), arms=(0, 30), hunch=1.0, hair=hair, backpack=False) for i in range(2)]
        out(f"art/sprites/{key}_sit.png", strip(sit, W_, H_))


# ------------------------------------------------------------------ properti

def rounded(size, radius, fill, outline=None):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(img).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=fill, outline=outline)
    return img


def suitcase():
    img = Image.new("RGBA", (16, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([7, 0, 8, 6], fill=NAVY2)            # gagang tarik
    d.rectangle([5, 0, 10, 1], fill=NAVY2)
    d.rounded_rectangle([1, 6, 14, 19], radius=2, fill=NAVY)
    d.line([(2, 7), (13, 7)], fill=PATH_B)           # rim
    d.line([(7, 8), (7, 18)], fill=NAVY2)
    d.ellipse([2, 18, 5, 21], fill=SIL)
    d.ellipse([10, 18, 13, 21], fill=SIL)
    return img


def cup():
    img = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = hexc("#C9BFB0")
    d.rectangle([0, 1, 5, 7], fill=c)
    d.rectangle([1, 1, 4, 1], fill=hexc("#4A3426"))  # kopi dingin
    d.rectangle([6, 2, 7, 5], fill=c)
    d.point([(6, 3), (6, 4)], fill=(0, 0, 0, 0))
    d.line([(0, 7), (5, 7)], fill=hexc("#9C8F80"))
    return img


def gate():
    """Gerbang kampus generik, tanpa tulisan atau logo."""
    w, h = 220, 130
    big = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    W = (255, 255, 255, 255)
    for x0 in (14, w - 40):
        d.rectangle([x0 * 2, 30 * 2, (x0 + 26) * 2, h * 2], fill=W)            # pilar
        d.rectangle([(x0 - 4) * 2, 24 * 2, (x0 + 30) * 2, 34 * 2], fill=W)     # kepala pilar
        d.rectangle([(x0 + 9) * 2, 12 * 2, (x0 + 17) * 2, 24 * 2], fill=W)     # lampu pilar
    d.arc([30 * 2, 8 * 2, (w - 30) * 2, 120 * 2], 200, 340, fill=W, width=14)  # lengkung
    d.rectangle([40 * 2, 44 * 2, (w - 40) * 2, 52 * 2], fill=W)              # balok
    img = finalize(big, w, h, color=SIL, rim=hexc("#8A7090"), rim_side="right")
    return img


def door():
    img = Image.new("RGBA", (22, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 21, 39], fill=hexc("#3A3556"))
    d.rectangle([2, 2, 19, 39], fill=NAVY)
    d.rectangle([15, 20, 17, 21], fill=hexc("#E9C46A"))   # gagang
    d.rectangle([8, 8, 13, 11], fill=hexc("#8A8AA8"))    # papan nomor polos
    return img


def clothesline():
    img = Image.new("RGBA", (120, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line([(0, 2), (119, 4)], fill=hexc("#6A6488"))
    rnd = random.Random(4)
    for x in (8, 30, 56, 96):
        c = rnd.choice([hexc("#4E4A7E"), hexc("#3A3556"), hexc("#5C5A86")])
        d.polygon([(x, 3), (x + 14, 3), (x + 16, 8), (x + 12, 8), (x + 12, 22), (x + 2, 22), (x + 2, 8), (x - 2, 8)], fill=c)
    return img


def bed():
    img = Image.new("RGBA", (70, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 3, 25], fill=NAVY2)
    d.rectangle([0, 10, 69, 16], fill=NAVY)
    d.rectangle([2, 6, 69, 10], fill=hexc("#5C5A86"))      # kasur
    d.rounded_rectangle([5, 3, 18, 8], radius=2, fill=hexc("#8A8AA8"))  # bantal
    d.rectangle([66, 10, 69, 25], fill=NAVY2)
    return img


def desk(width=260):
    img = Image.new("RGBA", (width, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, width - 1, 3], fill=hexc("#4E4A7E"))
    d.line([(0, 0), (width - 1, 0)], fill=PATH_B)
    for x in (2, width // 2 - 2, width - 6):
        d.rectangle([x, 4, x + 3, 31], fill=NAVY2)
    d.rectangle([6, 4, 60, 14], fill=NAVY)                 # laci
    d.rectangle([width - 64, 4, width - 8, 14], fill=NAVY)
    return img


def desk_lamp():
    img = Image.new("RGBA", (12, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 14, 9, 15], fill=NAVY2)
    d.line([(5, 14), (5, 6)], fill=NAVY2)
    d.line([(5, 6), (8, 3)], fill=NAVY2)
    d.polygon([(6, 0), (11, 3), (9, 6), (5, 3)], fill=hexc("#6A6488"))
    return img


def laptop_closed():
    img = Image.new("RGBA", (18, 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 1, 17, 3], fill=hexc("#8A8AA8"))
    d.line([(0, 1), (17, 1)], fill=hexc("#B8B8D0"))
    return img


def window_frame(w=48, h=44):
    """Bingkai jendela dengan kaca transparan (langit terlihat dari belakang)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    fr = hexc("#3A3556")
    d.rectangle([0, 0, w - 1, h - 1], outline=fr, width=3)
    d.line([(w // 2, 0), (w // 2, h - 1)], fill=fr, width=2)
    d.line([(0, h // 2), (w - 1, h // 2)], fill=fr, width=2)
    d.rectangle([-2, h - 3, w + 1, h], fill=hexc("#4E4A7E"))
    return img


def dorm_building(w=640, h=250, seed=9):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = hexc("#23244A")
    d.rectangle([60, 40, 580, h], fill=col)
    d.rectangle([40, 30, 600, 40], fill=col)
    win = hexc("#3B3A68")
    for fy in range(3):
        for wx in range(80, 560, 34):
            y = 60 + fy * 60
            d.rectangle([wx, y, wx + 16, y + 20], fill=win)
    # tangga luar / pintu masuk
    d.rectangle([300, h - 50, 340, h], fill=hexc("#16173A"))
    return img


def rain_streak():
    img = Image.new("RGBA", (2, 12), (0, 0, 0, 0))
    for y in range(12):
        img.putpixel((0, y), (215, 228, 255, int(255 * (y / 11) ** 1.2)))
    return img


def railing(w=640):
    img = Image.new("RGBA", (w, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w, 3], fill=SIL)
    d.line([(0, 0), (w, 0)], fill=hexc("#5A4E78"))
    for x in range(4, w, 14):
        d.rectangle([x, 3, x + 1, 46], fill=SIL)
    d.rectangle([0, 40, w, 46], fill=SIL)
    return img


def page_collectible():
    img = Image.new("RGBA", (10, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 1), (8, 0), (9, 11), (1, 11)], fill=CREAM)
    for y in (4, 6, 8):
        d.line([(2, y), (7, y)], fill=hexc("#9FB0CC"))
    d.polygon([(6, 0), (8, 0), (8, 2)], fill=hexc("#D8CCB4"))
    return img


def small_notebook():
    img = Image.new("RGBA", (14, 5), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 1, 13, 4], fill=hexc("#4E4A7E"))
    d.rectangle([1, 0, 12, 1], fill=CREAM)
    return img


def emote_note():
    """♪ (font naskah tidak punya glyph ini)."""
    img = Image.new("RGBA", (8, 10), (0, 0, 0, 0))
    px = img.load()
    c = CREAM
    for y in range(0, 7):
        px[5, y] = c
    px[6, 0] = c; px[7, 1] = c; px[7, 2] = c
    for (x, y) in [(2, 6), (3, 6), (4, 6), (1, 7), (2, 7), (3, 7), (4, 7), (5, 7), (2, 8), (3, 8), (4, 8)]:
        px[x, y] = c
    return img


def book_icon():
    img = Image.new("RGBA", (18, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 17, 15], radius=2, fill=hexc("#4E4A7E"))
    d.rectangle([3, 2, 15, 13], fill=CREAM)
    d.line([(3, 2), (3, 13)], fill=hexc("#A86E86"))
    for y in (5, 8, 11):
        d.line([(5, y), (13, y)], fill=hexc("#9FB0CC"))
    d.ellipse([11, 9, 15, 13], fill=YELLOW)
    return img


# ------------------------------------------------------------------ benda kuning (12x12)

def items():
    Y, S_, H = YELLOW, YELLOW_SH, YELLOW_HI
    res = {}

    def new():
        im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        return im, ImageDraw.Draw(im)

    im, d = new()  # bunga kuning
    d.line([(6, 7), (6, 11)], fill=hexc("#3E5A4A"))
    for a in range(0, 360, 60):
        x = 6 + math.cos(math.radians(a)) * 2.6
        y = 4.5 + math.sin(math.radians(a)) * 2.6
        d.ellipse([x - 1.6, y - 1.6, x + 1.6, y + 1.6], fill=Y)
    d.ellipse([4.8, 3.3, 7.2, 5.7], fill=hexc("#B5651D"))
    res["bunga_kuning"] = im

    im, d = new()  # kaus kaki
    d.polygon([(4, 0), (8, 0), (8, 7), (10, 9), (10, 11), (5, 11), (4, 9)], fill=Y)
    d.line([(4, 1), (8, 1)], fill=H)
    d.line([(4, 3), (8, 3)], fill=S_)
    res["kaus_kaki_kuning"] = im

    im, d = new()  # pensil
    d.polygon([(1, 10), (8, 3), (10, 5), (3, 12)], fill=Y)
    d.polygon([(1, 10), (3, 12), (0, 12)], fill=hexc("#E7C9A0"))
    d.line([(8, 3), (10, 5)], fill=hexc("#E39AA6"))
    res["pensil_kuning"] = im

    im, d = new()  # layang-layang
    d.polygon([(6, 0), (11, 5), (6, 10), (1, 5)], fill=Y)
    d.line([(6, 0), (6, 10)], fill=S_)
    d.line([(1, 5), (11, 5)], fill=S_)
    d.line([(6, 10), (8, 12)], fill=CREAM)
    res["layang_layang_kuning"] = im

    im, d = new()  # selotip
    d.ellipse([1, 1, 11, 11], fill=Y)
    d.ellipse([4, 4, 8, 8], fill=(0, 0, 0, 0))
    d.arc([1, 1, 11, 11], 200, 300, fill=H)
    res["selotip_kuning"] = im

    im, d = new()  # bunga di jendela (pot)
    d.rectangle([3, 8, 8, 11], fill=hexc("#A86E86"))
    for x in (3, 6, 8):
        d.ellipse([x - 1.8, 2, x + 1.8, 5.6], fill=Y)
    d.line([(5, 5), (5, 8)], fill=hexc("#3E5A4A"))
    res["bunga_di_jendela"] = im

    im, d = new()  # pita
    d.polygon([(6, 5), (1, 2), (1, 8)], fill=Y)
    d.polygon([(6, 5), (11, 2), (11, 8)], fill=Y)
    d.polygon([(5, 6), (3, 11), (5, 10)], fill=S_)
    d.polygon([(7, 6), (9, 11), (7, 10)], fill=S_)
    d.ellipse([5, 4, 7, 6], fill=H)
    res["pita_kuning"] = im

    im, d = new()  # gantungan kunci rajut
    d.ellipse([3, 0, 7, 4], outline=hexc("#C9BFB0"))
    d.ellipse([2, 4, 10, 12], fill=Y)
    for y in (6, 8, 10):
        d.line([(3, y), (9, y)], fill=S_)
    res["gantungan_kunci_rajut_kuning"] = im

    im, d = new()  # balon
    d.ellipse([2, 0, 10, 9], fill=Y)
    d.ellipse([3, 1, 5, 3], fill=H)
    d.line([(6, 9), (5, 12)], fill=CREAM)
    res["balon_kuning"] = im

    im, d = new()  # bintang kertas
    pts = []
    for i in range(10):
        r = 5.5 if i % 2 == 0 else 2.4
        a = math.radians(-90 + i * 36)
        pts.append((6 + math.cos(a) * r, 6.5 + math.sin(a) * r))
    d.polygon(pts, fill=Y)
    d.line([pts[0], (6, 6.5)], fill=H)
    res["bintang_kertas_kuning"] = im

    for k, v in res.items():
        out(f"art/sprites/items/{k}.png", v)


# ------------------------------------------------------------------ Pembuka: meja & buku catatan

def desk_night():
    w, h = 640, 130
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 30, w, h], fill=hexc("#14152E"))
    d.line([(0, 30), (w, 30)], fill=hexc("#5A4E78"))
    return img


def notebook_spread():
    w, h = 380, 210
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 4, w - 1, h - 1], radius=4, fill=hexc("#3A3556"))   # sampul
    d.rectangle([6, 0, w // 2 - 1, h - 8], fill=CREAM)
    d.rectangle([w // 2 + 1, 0, w - 7, h - 8], fill=CREAM)
    for y in range(26, h - 14, 16):
        d.line([(12, y), (w // 2 - 8, y)], fill=hexc("#C9D2E4"))
        d.line([(w // 2 + 8, y), (w - 13, y)], fill=hexc("#C9D2E4"))
    d.line([(26, 4), (26, h - 10)], fill=hexc("#E8B9C0"))
    # lipatan tengah
    for i in range(8):
        a = int(60 * (1 - i / 8))
        d.line([(w // 2 - i, 0), (w // 2 - i, h - 8)], fill=(40, 36, 60, a))
        d.line([(w // 2 + i, 0), (w // 2 + i, h - 8)], fill=(40, 36, 60, a))
    return img


def gate_sketch():
    """Sketsa pensil gerbang di halaman pertama: garis abu tipis, sedikit goyah."""
    w, h = 96, 76
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pen = (92, 96, 120, 230)
    rnd = random.Random(1)

    def wl(a, b):
        mx = (a[0] + b[0]) / 2 + rnd.uniform(-0.8, 0.8)
        my = (a[1] + b[1]) / 2 + rnd.uniform(-0.8, 0.8)
        d.line([a, (mx, my), b], fill=pen, width=1)

    for x0 in (8, 72):
        wl((x0, h - 1), (x0, 22)); wl((x0 + 14, h - 1), (x0 + 14, 22))
        wl((x0 - 2, 22), (x0 + 16, 22)); wl((x0 - 2, 17), (x0 + 16, 17))
        wl((x0 - 2, 17), (x0 - 2, 22)); wl((x0 + 16, 17), (x0 + 16, 22))
    d.arc([16, 2, 80, 70], 200, 340, fill=pen, width=1)
    wl((22, 30), (74, 30))
    # jalan setapak
    wl((22, h - 1), (36, 50)); wl((74, h - 1), (60, 50))
    return img


def pen():
    img = Image.new("RGBA", (6, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([1, 0, 4, 36], fill=hexc("#2B2850"))
    d.line([(1, 2), (1, 34)], fill=hexc("#5A4E78"))
    d.rectangle([2, 2, 3, 14], fill=hexc("#E9C46A"))   # klip
    d.polygon([(1, 36), (4, 36), (3, 44), (2, 44)], fill=hexc("#C9BFB0"))
    d.point([(2, 45)], fill=YELLOW)
    return img


def dorm_bg():
    """Dinding asrama TB2 1640x360. Lubang transparan = jendela (langit terlihat dari belakang).
    Tata letak harus cocok dengan scenes/memory_1/Dorm.tscn:
      Bagian A (0–820): tangga x120–296 (8 anak tangga, 22x12), lorong lantai y224, plafon y110.
      Bagian B (1000–1640): kamar, lantai y300, plafon y110.
    """
    w, h = 1640, 360
    img = Image.new("RGBA", (w, h), hexc("#0B0D1F"))
    d = ImageDraw.Draw(img)
    # bagian A
    d.rectangle([0, 110, 820, 360], fill=hexc("#232347"))          # dinding tangga
    d.rectangle([290, 110, 820, 224], fill=hexc("#2A2A50"))        # dinding lorong
    d.rectangle([290, 200, 820, 224], fill=hexc("#22224A"))        # lis bawah
    d.line([(290, 200), (820, 200)], fill=hexc("#3A3664"))
    d.rectangle([0, 96, 820, 110], fill=hexc("#16163A"))           # plafon
    d.rectangle([0, 0, 820, 96], fill=hexc("#0E1028"))
    # lampu plafon lorong (bulat redup)
    for x in (340, 520, 700):
        d.rectangle([x - 6, 110, x + 6, 113], fill=hexc("#6A6488"))
    windows_a = [(56, 150, 104, 214), (360, 132, 408, 186), (560, 132, 608, 186)]
    # bagian B — kamar
    d.rectangle([1000, 110, 1640, 360], fill=hexc("#2C284C"))
    d.rectangle([1000, 96, 1640, 110], fill=hexc("#17153A"))
    d.rectangle([1000, 0, 1640, 96], fill=hexc("#0E1028"))
    d.rectangle([1000, 286, 1640, 300], fill=hexc("#241F44"))       # plint
    d.rectangle([1112, 150, 1150, 196], fill=hexc("#4A4470"))      # poster polos
    d.rectangle([1116, 154, 1146, 192], fill=hexc("#5C5686"))
    d.rectangle([1500, 168, 1580, 171], fill=hexc("#3A3556"))      # rak
    for i, c in enumerate(["#4E4A7E", "#6A6488", "#3A3664", "#5C5A86", "#4A4470"]):
        d.rectangle([1506 + i * 8, 152 + (i % 2) * 3, 1512 + i * 8, 168], fill=hexc(c))
    windows_b = [(1296, 146, 1356, 206)]
    for (x0, y0, x1, y1) in windows_a + windows_b:
        d.rectangle([x0 - 3, y0 - 3, x1 + 3, y1 + 4], fill=hexc("#3A3556"))   # bingkai
        d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))                      # kaca = lubang
        mx, my = (x0 + x1) // 2, (y0 + y1) // 2
        d.rectangle([mx - 1, y0, mx, y1], fill=hexc("#3A3556"))
        d.rectangle([x0, my - 1, x1, my], fill=hexc("#3A3556"))
        d.rectangle([x0 - 5, y1 + 2, x1 + 5, y1 + 5], fill=hexc("#4E4A7E"))   # ambang
    return img


def main():
    print("Aset K1 …")
    out("art/bg/dorm_bg.png", dorm_bg())
    adwa_sheets()
    npc_sheets()
    out("art/sprites/suitcase.png", suitcase())
    out("art/sprites/cup.png", cup())
    out("art/sprites/gate.png", gate())
    out("art/sprites/door.png", door())
    out("art/sprites/clothesline.png", clothesline())
    out("art/sprites/bed.png", bed())
    out("art/sprites/desk_long.png", desk(260))
    out("art/sprites/desk_lamp.png", desk_lamp())
    out("art/sprites/laptop_closed.png", laptop_closed())
    out("art/sprites/window_frame.png", window_frame())
    out("art/bg/dorm_building.png", dorm_building())
    out("art/sprites/railing.png", railing())
    out("art/fx/rain_streak.png", rain_streak())
    out("art/sprites/page.png", page_collectible())
    out("art/sprites/notebook_small.png", small_notebook())
    out("art/ui/emote_note.png", emote_note())
    out("art/ui/book_icon.png", book_icon())
    items()
    out("art/bg/desk_night.png", desk_night())
    out("art/sprites/notebook_spread.png", notebook_spread())
    out("art/sprites/gate_sketch.png", gate_sketch())
    out("art/sprites/pen.png", pen())
    print("Selesai.")


if __name__ == "__main__":
    main()
