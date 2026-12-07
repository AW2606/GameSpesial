"""Aset sementara prosedural (GDD 15.1–15.2).

Jalankan dari folder proyek:  python tools/gen_art.py
Semua PNG ditulis terpisah per lapisan supaya bisa diperhalus manual di Pixelorama/Krita (GDD 15.3).
Palet dikunci ke GDD 7.3.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
W = 640


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


YELLOW = hexc("#FFD23F")
YELLOW_SH = hexc("#E9A800")
YELLOW_HI = hexc("#FFF1A8")
SIL = hexc("#0A0D1F")
RIM = hexc("#F6D592")


def out(rel, img):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("  ", rel, img.size)


# ------------------------------------------------------------------ Kuning

def kuning_body():
    """Tetesan tinta bulat 16x16: sedikit lebih lebar di bawah, sorotan kiri-atas, bayangan kanan-bawah."""
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = img.load()
    cx, cy = 7.5, 8.8
    for y in range(16):
        for x in range(16):
            dx = (x - cx)
            dy = (y - cy)
            # bentuk tetes: radius horizontal sedikit melebar di bawah
            rx = 6.6 + (0.5 if dy > 0 else 0.0)
            ry = 6.4
            d = (dx / rx) ** 2 + (dy / ry) ** 2
            if d <= 1.0:
                # pencahayaan dari kiri atas
                light = (-dx * 0.55 - dy * 0.8) / 6.5
                if d > 0.72 and (dx + dy) > 1.5:
                    c = YELLOW_SH
                elif light > 0.55 and d < 0.55:
                    c = YELLOW_HI
                else:
                    c = YELLOW
                px[x, y] = c
    # titik kilau kecil
    px[4, 5] = (255, 255, 255, 255)
    return img


def soft_dot(size=8):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / (size / 2)
            a = max(0.0, 1.0 - d) ** 1.4
            px[x, y] = (255, 255, 255, int(a * 255))
    return img


def glow(size=64):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = (size - 1) / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c) / (size / 2)
            a = max(0.0, 1.0 - d) ** 2.2
            px[x, y] = (255, 255, 255, int(a * 255))
    return img


# ------------------------------------------------------------------ objek kecil

def flower_stem():
    img = Image.new("RGBA", (7, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stem = hexc("#1E2A3C")
    d.line([(3, 4), (3, 11)], fill=stem)
    d.point([(2, 8), (4, 7), (1, 9), (5, 8)], fill=stem)
    return img


def flower_petals():
    """Putih keabu: diberi warna lewat modulate oleh YellowableNode."""
    img = Image.new("RGBA", (7, 7), (0, 0, 0, 0))
    px = img.load()
    for (x, y) in [(3, 1), (1, 3), (5, 3), (3, 5), (2, 2), (4, 2), (2, 4), (4, 4)]:
        px[x, y] = (235, 235, 245, 255)
    for (x, y) in [(3, 0), (0, 3), (6, 3), (3, 6)]:
        px[x, y] = (200, 200, 215, 255)
    px[3, 3] = (150, 120, 90, 255)
    return img


def lamp_post():
    img = Image.new("RGBA", (14, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 10, 7, 63], fill=SIL)
    d.rectangle([4, 60, 9, 63], fill=SIL)
    d.rectangle([3, 3, 10, 4], fill=SIL)      # atap lampu
    d.rectangle([4, 9, 9, 10], fill=SIL)      # dasar kaca
    d.line([(6, 11), (6, 59)], fill=hexc("#3A3556"))  # rim tipis
    return img


def lamp_glass():
    img = Image.new("RGBA", (6, 4), (240, 240, 250, 255))
    return img


def bench():
    img = Image.new("RGBA", (48, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 6, 47, 8], fill=SIL)        # dudukan
    d.rectangle([2, 0, 45, 2], fill=SIL)        # sandaran
    for x in (4, 42):
        d.rectangle([x, 0, x + 1, 19], fill=SIL)
    d.rectangle([2, 9, 3, 19], fill=SIL)
    d.rectangle([44, 9, 45, 19], fill=SIL)
    d.line([(0, 6), (47, 6)], fill=hexc("#B58A7E"))   # rim cahaya senja
    d.line([(2, 0), (45, 0)], fill=hexc("#8A6E7E"))
    return img


# ------------------------------------------------------------------ lapisan latar (tile horizontal 640)

def wrap_ellipse(d, cx, cy, rx, ry, fill):
    for off in (-W, 0, W):
        d.ellipse([cx - rx + off, cy - ry, cx + rx + off, cy + ry], fill=fill)


def clouds():
    rnd = random.Random(8)
    img = Image.new("RGBA", (W, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for _ in range(7):
        cx, cy = rnd.randint(0, W), rnd.randint(20, 110)
        length = rnd.randint(60, 150)
        col = rnd.choice([hexc("#A86E86", 70), hexc("#4E4A7E", 90), hexc("#E7A46E", 45)])
        for k in range(10):
            x = cx + (k / 9 - 0.5) * length
            rx = rnd.randint(14, 30)
            ry = rnd.randint(3, 6)
            wrap_ellipse(d, x, cy + rnd.randint(-2, 2), rx, ry, col)
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    return img


def far_city():
    """Siluet gedung kampus jauh dengan jendela redup."""
    rnd = random.Random(26)
    h = 200
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = hexc("#2E2D5E")
    win = hexc("#4E4A7E")
    x = 0
    while x < W:
        bw = rnd.randint(24, 70)
        bh = rnd.randint(30, 110)
        top = h - bh
        d.rectangle([x, top, x + bw, h], fill=col)
        if rnd.random() < 0.3:  # atap bertingkat
            d.rectangle([x + bw // 4, top - 10, x + bw * 3 // 4, top], fill=col)
        if rnd.random() < 0.2:  # menara antena
            d.line([(x + bw // 2, top - 10), (x + bw // 2, top - 26)], fill=col)
        for wy in range(top + 6, h - 6, 8):
            for wx in range(x + 4, x + bw - 4, 7):
                if rnd.random() < 0.18:
                    d.rectangle([wx, wy, wx + 2, wy + 2], fill=win)
        x += bw + rnd.randint(-6, 10)
    # kubah / gerbang kampus sebagai penanda
    d.ellipse([300, h - 140, 360, h - 80], fill=col)
    d.rectangle([300, h - 110, 360, h], fill=col)
    return img


def tree_cluster(d, cx, base, size, col, rnd, rim=None):
    trunk_h = size * 0.9
    for off in (-W, 0, W):
        d.rectangle([cx - 1 + off, base - trunk_h, cx + 1 + off, base], fill=col)
    blobs = []
    for _ in range(int(5 + size / 5)):
        bx = cx + rnd.uniform(-size * 0.55, size * 0.55)
        by = base - trunk_h - rnd.uniform(-size * 0.25, size * 0.55)
        br = rnd.uniform(size * 0.25, size * 0.45)
        blobs.append((bx, by, br))
    if rim:
        for bx, by, br in blobs:
            wrap_ellipse(d, bx - 1, by - 1, br, br, rim)
    for bx, by, br in blobs:
        wrap_ellipse(d, bx, by, br, br, col)


def trees_far():
    rnd = random.Random(3)
    h = 170
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = hexc("#20224A")
    x = 0
    while x < W:
        tree_cluster(d, x, h, rnd.randint(14, 26), col, rnd)
        x += rnd.randint(14, 30)
    d.rectangle([0, h - 18, W, h], fill=col)
    return img


def trees_near():
    rnd = random.Random(11)
    h = 260
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = hexc("#0F1230")
    rim = hexc("#A86E86")
    for cx in (40, 150, 330, 470, 600):
        tree_cluster(d, cx + rnd.randint(-15, 15), h, rnd.randint(34, 52), col, rnd, rim)
    return img


def grass_front():
    rnd = random.Random(5)
    h = 44
    img = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = hexc("#070915")
    for x in range(0, W, 2):
        bh = rnd.randint(4, 16) + (12 if rnd.random() < 0.06 else 0)
        lean = rnd.randint(-2, 2)
        for off in (-W, 0, W):
            d.line([(x + off, h), (x + lean + off, h - bh)], fill=col)
    d.rectangle([0, h - 6, W, h], fill=col)
    return img


def main():
    print("Membuat aset prosedural …")
    out("art/sprites/kuning_body.png", kuning_body())
    out("art/fx/dot.png", soft_dot(8))
    out("art/fx/glow.png", glow(64))
    out("art/sprites/flower_stem.png", flower_stem())
    out("art/sprites/flower_petals.png", flower_petals())
    out("art/sprites/lamp_post.png", lamp_post())
    out("art/sprites/lamp_glass.png", lamp_glass())
    out("art/sprites/bench.png", bench())
    out("art/bg/clouds.png", clouds())
    out("art/bg/far_city.png", far_city())
    out("art/bg/trees_far.png", trees_far())
    out("art/bg/trees_near.png", trees_near())
    out("art/bg/grass_front.png", grass_front())
    print("Selesai.")


if __name__ == "__main__":
    main()
