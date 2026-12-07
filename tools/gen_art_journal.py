"""Aset buku harian (polesan sebelum M7): selotip washi, coretan kecil, serat kertas, meja kayu.

Semua digambar 2x lalu dipakai dengan filter linear dan skala 0.5 (tampak halus di layar 1280x720).
    python tools/gen_art_journal.py
Keluaran: art/ui/journal/*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "ui", "journal")
INK = (42, 36, 64)
YELLOW = (246, 205, 76)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name))
    print("tulis", name, img.size)


# ---------------------------------------------------------------- selotip washi

def tape(name, base, pattern, seed):
    rnd = random.Random(seed)
    w, h = 112, 30
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    # ujung sobek bergerigi (kiri dan kanan)
    left = [rnd.randint(0, 5) for _ in range(h)]
    right = [w - 1 - rnd.randint(0, 5) for _ in range(h)]
    for y in range(h):
        for x in range(left[y], right[y] + 1):
            r, g, b = base
            a = 196
            if pattern == "stripe" and ((x + y) // 6) % 2 == 0:
                r, g, b = [min(255, c + 22) for c in base]
            elif pattern == "dot" and ((x % 12 - 6) ** 2 + (y % 12 - 6) ** 2) < 6:
                r, g, b = [max(0, c - 40) for c in base]
                a = 220
            elif pattern == "grid" and (x % 10 == 0 or y % 10 == 0):
                r, g, b = [max(0, c - 26) for c in base]
            n = rnd.randint(-8, 8)
            # tepi atas/bawah sedikit lebih gelap (lipatan)
            if y < 2 or y > h - 3:
                n -= 14
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    save(img, name)


# ---------------------------------------------------------------- coretan

def sketch_line(d, pts, width, color, rnd, passes=2):
    for p in range(passes):
        jit = [(x + rnd.uniform(-0.8, 0.8), y + rnd.uniform(-0.8, 0.8)) for x, y in pts]
        d.line(jit, fill=color, width=width, joint="curve")


def doodle_kuning():
    """Setetes tinta kuning dengan dua mata titik (Kuning), digambar seperti coretan pulpen."""
    rnd = random.Random(7)
    s = 64
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(41):
        t = i / 40 * math.tau
        # tetesan: bawah bulat, atas meruncing sedikit
        r = 20 + 3 * math.cos(t)
        x = 32 + r * math.sin(t)
        y = 36 + r * -math.cos(t) * (1.0 + 0.25 * max(0.0, -math.cos(t)))
        pts.append((x, y))
    d.polygon(pts, fill=YELLOW + (255,))
    sketch_line(d, pts, 2, INK + (230,), rnd)
    for ex in (26, 38):
        d.ellipse((ex - 2, 33, ex + 2, 39), fill=INK + (255,))
    # pipi
    d.ellipse((19, 41, 24, 44), fill=(240, 150, 120, 150))
    d.ellipse((40, 41, 45, 44), fill=(240, 150, 120, 150))
    save(img, "doodle_kuning.png")


def doodle_star():
    rnd = random.Random(3)
    s = 48
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(11):
        a = -math.pi / 2 + i * math.pi / 5
        r = 18 if i % 2 == 0 else 8
        pts.append((24 + r * math.cos(a), 25 + r * math.sin(a)))
    sketch_line(d, pts, 2, INK + (200,), rnd)
    save(img, "doodle_star.png")


def doodle_flower():
    rnd = random.Random(5)
    s = 56
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    sketch_line(d, [(28, 30), (27, 40), (29, 52)], 2, INK + (190,), rnd)
    sketch_line(d, [(28, 44), (36, 40), (40, 42), (34, 46), (28, 45)], 2, INK + (170,), rnd, 1)
    for k in range(5):
        a = k * math.tau / 5 - math.pi / 2
        cx, cy = 28 + 9 * math.cos(a), 20 + 9 * math.sin(a)
        d.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), fill=YELLOW + (230,), outline=INK + (180,), width=2)
    d.ellipse((24, 16, 32, 24), fill=(232, 150, 80, 255))
    save(img, "doodle_flower.png")


def doodle_sparkle():
    rnd = random.Random(11)
    s = 40
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    sketch_line(d, [(20, 4), (20, 36)], 2, INK + (170,), rnd)
    sketch_line(d, [(4, 20), (36, 20)], 2, INK + (170,), rnd)
    sketch_line(d, [(10, 10), (30, 30)], 2, INK + (110,), rnd, 1)
    sketch_line(d, [(30, 10), (10, 30)], 2, INK + (110,), rnd, 1)
    save(img, "doodle_sparkle.png")


def doodle_swirl():
    rnd = random.Random(13)
    img = Image.new("RGBA", (120, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = [(4 + i * 2, 12 + 6 * math.sin(i * 0.32)) for i in range(57)]
    sketch_line(d, pts, 2, INK + (150,), rnd)
    save(img, "doodle_swirl.png")


# ---------------------------------------------------------------- serat kertas (abu-abu, bisa diulang)

def paper_grain():
    rnd = random.Random(21)
    s = 256
    img = Image.new("L", (s, s), 128)
    px = img.load()
    for y in range(s):
        for x in range(s):
            px[x, y] = 128 + rnd.randint(-10, 10)
    d = ImageDraw.Draw(img)
    # serat pendek
    for _ in range(420):
        x, y = rnd.uniform(0, s), rnd.uniform(0, s)
        a = rnd.uniform(0, math.pi)
        ln = rnd.uniform(3, 11)
        v = 128 + rnd.choice([-1, 1]) * rnd.randint(14, 26)
        for ox in (-s, 0, s):
            for oy in (-s, 0, s):
                d.line((x + ox, y + oy, x + ox + ln * math.cos(a), y + oy + ln * math.sin(a)), fill=v, width=1)
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    save(img, "paper_grain.png")


# ---------------------------------------------------------------- meja kayu (latar kartu bab)

def desk():
    rnd = random.Random(31)
    w, h = 640, 360
    img = Image.new("RGB", (w, h))
    px = img.load()
    base = (58, 38, 30)
    phase = [rnd.uniform(0, 6) for _ in range(6)]
    for y in range(h):
        # papan: garis sambungan tiap 90 px
        plank = y // 90
        sy = y % 90
        for x in range(w):
            g = math.sin(x * 0.018 + phase[plank % 6] + 3.0 * math.sin(y * 0.05 + plank)) * 0.5 + 0.5
            g2 = math.sin(x * 0.11 + y * 0.9 + plank * 7) * 0.5 + 0.5
            v = 0.82 + 0.16 * g + 0.04 * g2
            if sy < 1:
                v *= 0.55
            r, gg, b = [int(c * v) for c in base]
            px[x, y] = (r, gg, b)
    # cahaya lampu meja hangat dari kiri atas + vinyet
    glow = Image.new("L", (w, h), 0)
    gd = ImageDraw.Draw(glow)
    for i in range(60, 0, -1):
        r = i * 9
        gd.ellipse((150 - r, 40 - r, 150 + r, 40 + r), fill=int(255 * (1 - i / 60) ** 1.4))
    glow = glow.filter(ImageFilter.GaussianBlur(20))
    warm = Image.new("RGB", (w, h), (255, 196, 120))
    img = Image.composite(Image.blend(img, warm, 0.35), img, glow)
    vig = Image.new("L", (w, h), 0)
    vd = ImageDraw.Draw(vig)
    for i in range(40):
        vd.rectangle((i * 4, i * 3, w - i * 4, h - i * 3), outline=int(150 * (1 - i / 40) ** 2))
    vig = vig.filter(ImageFilter.GaussianBlur(24))
    img = Image.composite(Image.new("RGB", (w, h), (14, 9, 12)), img, vig)
    save(img, "desk.png")


if __name__ == "__main__":
    tape("tape_yellow.png", (247, 214, 110), "stripe", 1)
    tape("tape_pink.png", (240, 178, 188), "dot", 2)
    tape("tape_mint.png", (168, 214, 196), "grid", 3)
    tape("tape_blue.png", (170, 192, 232), "stripe", 4)
    doodle_kuning()
    doodle_star()
    doodle_flower()
    doodle_sparkle()
    doodle_swirl()
    paper_grain()
    desk()
