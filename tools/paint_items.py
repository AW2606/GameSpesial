"""Ikon benda kuning & halaman catatan resolusi tinggi (rancangan ulang).
Digambar 4x lalu diperkecil ke 64x64 (dipakai dengan skala 0.5 → 32 px dunia, tampak halus).
    python tools/paint_items.py
Keluaran: art/painted/items/<id>.png
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "painted", "items")
S = 4
N = 64 * S
Y = (255, 210, 63)
YL = (255, 241, 168)
YD = (232, 160, 20)
INK = (90, 60, 40)


def new():
    return Image.new("RGBA", (N, N), (0, 0, 0, 0))


def finish(im, name):
    # bayangan lembut + tepi tinta
    a = im.split()[3]
    sh = Image.new("RGBA", im.size, (40, 25, 50, 0))
    sh.putalpha(a.filter(ImageFilter.GaussianBlur(6)).point(lambda v: int(v * 0.35)))
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.alpha_composite(sh, (6, 10))
    base.alpha_composite(im)
    base = base.resize((64, 64), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    base.save(os.path.join(OUT, name + ".png"))
    print("tulis", name)


def shaded_ellipse(d, box, col, light=YL, dark=YD):
    x0, y0, x1, y1 = box
    d.ellipse(box, fill=dark)
    d.ellipse((x0 + (x1 - x0) * 0.04, y0, x1 - (x1 - x0) * 0.1, y1 - (y1 - y0) * 0.12), fill=col)
    d.ellipse((x0 + (x1 - x0) * 0.18, y0 + (y1 - y0) * 0.12, x0 + (x1 - x0) * 0.45, y0 + (y1 - y0) * 0.35), fill=light)


def page():
    """Halaman catatan yang hilang: kertas putih terang, tepi tinta tebal, selotip merah muda & bintang
    supaya langsung menonjol dari latar lukis yang pastel."""
    im = new()
    d = ImageDraw.Draw(im)
    pts = [(46, 40), (206, 24), (220, 216), (56, 232)]
    # lingkar cahaya jingga di belakang
    d.ellipse((6, 6, 250, 250), fill=(255, 150, 60, 70))
    d.polygon([(x + 8, y + 8) for x, y in pts], fill=(120, 40, 70))
    d.polygon(pts, fill=(255, 253, 244))
    for k in range(6):
        y = 82 + k * 24
        d.line([(66, y + 2), (208, y - 6)], fill=(110, 150, 235), width=4)
    d.line([(86, 34), (94, 228)], fill=(245, 80, 110), width=4)
    for k in range(4):
        y = 86 + k * 24
        d.line([(104, y), (104 + 60 + (k * 23) % 40, y - 3)], fill=(50, 40, 90), width=6)
    d.polygon(pts, outline=(70, 30, 60), width=9)
    # selotip merah muda menyala
    d.polygon([(100, 14), (168, 6), (172, 38), (104, 46)], fill=(255, 90, 140, 235))
    # bintang kecil kuning di pojok
    import math as _m
    star = []
    for i in range(10):
        a = -_m.pi / 2 + i * _m.pi / 5
        r = 34 if i % 2 == 0 else 14
        star.append((206 + r * _m.cos(a), 208 + r * _m.sin(a)))
    d.polygon(star, fill=(255, 205, 40), outline=(150, 70, 20))
    finish(im, "page")


def flower(name="bunga_kuning"):
    im = new()
    d = ImageDraw.Draw(im)
    d.line([(128, 140), (124, 236)], fill=(90, 150, 90), width=10)
    d.ellipse((126, 180, 176, 204), fill=(110, 170, 100))
    for k in range(6):
        a = k * math.tau / 6 - math.pi / 2
        cx, cy = 128 + 46 * math.cos(a), 100 + 46 * math.sin(a)
        shaded_ellipse(d, (cx - 32, cy - 30, cx + 32, cy + 30), Y)
    d.ellipse((102, 74, 154, 126), fill=(235, 140, 60))
    d.ellipse((112, 82, 132, 100), fill=(250, 190, 110))
    finish(im, name)


def sock():
    im = new()
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((90, 30, 160, 170), 24, fill=YD)
    d.rounded_rectangle((94, 30, 152, 166), 22, fill=Y)
    d.rounded_rectangle((60, 130, 160, 200), 34, fill=YD)
    d.rounded_rectangle((62, 128, 156, 194), 32, fill=Y)
    d.rectangle((90, 30, 160, 56), fill=YL)
    for k in range(4):
        d.line([(96 + k * 16, 32), (96 + k * 16, 54)], fill=YD, width=4)
    d.ellipse((70, 150, 96, 172), fill=YL)
    finish(im, "kaus_kaki_kuning")


def pencil():
    im = new()
    d = ImageDraw.Draw(im)
    a = math.radians(-35)
    def rot(x, y):
        return (128 + x * math.cos(a) - y * math.sin(a), 128 + x * math.sin(a) + y * math.cos(a))
    d.polygon([rot(-90, -16), rot(60, -16), rot(60, 16), rot(-90, 16)], fill=Y)
    d.polygon([rot(-90, -16), rot(60, -16), rot(60, -4), rot(-90, -4)], fill=YL)
    d.polygon([rot(60, -16), rot(100, 0), rot(60, 16)], fill=(240, 210, 170))
    d.polygon([rot(88, -5), rot(100, 0), rot(88, 5)], fill=(60, 50, 70))
    d.polygon([rot(-110, -16), rot(-90, -16), rot(-90, 16), rot(-110, 16)], fill=(240, 150, 160))
    finish(im, "pensil_kuning")


def kite():
    im = new()
    d = ImageDraw.Draw(im)
    d.polygon([(128, 20), (200, 100), (128, 200), (56, 100)], fill=YD)
    d.polygon([(128, 26), (192, 100), (128, 100)], fill=YL)
    d.polygon([(128, 26), (64, 100), (128, 100)], fill=Y)
    d.polygon([(64, 100), (128, 194), (128, 100)], fill=Y)
    d.line([(128, 20), (128, 200)], fill=(200, 130, 30), width=4)
    d.line([(56, 100), (200, 100)], fill=(200, 130, 30), width=4)
    d.line([(128, 200), (110, 236), (140, 250)], fill=(120, 100, 140), width=4)
    for (x, y) in [(112, 226), (130, 244)]:
        d.polygon([(x, y), (x + 14, y - 8), (x + 10, y + 8)], fill=(240, 150, 160))
    finish(im, "layang_layang_kuning")


def tape():
    im = new()
    d = ImageDraw.Draw(im)
    d.ellipse((40, 40, 216, 216), fill=YD)
    d.ellipse((46, 40, 210, 204), fill=Y)
    d.ellipse((94, 94, 162, 162), fill=(250, 240, 220))
    d.ellipse((102, 102, 154, 154), fill=(0, 0, 0, 0))
    d.polygon([(200, 140), (250, 150), (248, 180), (196, 168)], fill=Y)
    d.ellipse((70, 60, 120, 96), fill=YL)
    finish(im, "selotip_kuning")


def window_flower():
    im = new()
    d = ImageDraw.Draw(im)
    d.polygon([(76, 160), (180, 160), (166, 230), (90, 230)], fill=(200, 120, 90))
    d.rectangle((70, 150, 186, 166), fill=(220, 140, 105))
    for (x, y) in [(100, 90), (150, 80), (126, 60)]:
        d.line([(x, y + 20), (128, 156)], fill=(90, 150, 90), width=6)
        for k in range(5):
            a = k * math.tau / 5
            shaded_ellipse(d, (x + 20 * math.cos(a) - 16, y + 20 * math.sin(a) - 15, x + 20 * math.cos(a) + 16, y + 20 * math.sin(a) + 15), Y)
        d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(235, 140, 60))
    finish(im, "bunga_di_jendela")


def ribbon():
    im = new()
    d = ImageDraw.Draw(im)
    d.polygon([(128, 128), (40, 70), (50, 190)], fill=YD)
    d.polygon([(128, 128), (216, 70), (206, 190)], fill=YD)
    d.polygon([(128, 128), (46, 80), (56, 176)], fill=Y)
    d.polygon([(128, 128), (210, 80), (200, 176)], fill=Y)
    d.polygon([(118, 130), (90, 240), (114, 226), (126, 246), (140, 136)], fill=Y)
    d.ellipse((108, 108, 148, 148), fill=YD)
    d.ellipse((112, 110, 140, 140), fill=YL)
    finish(im, "pita_kuning")


def keychain():
    im = new()
    d = ImageDraw.Draw(im)
    d.ellipse((96, 16, 160, 80), outline=(170, 170, 190), width=10)
    d.line([(128, 76), (128, 110)], fill=(170, 170, 190), width=6)
    # boneka rajut kecil: bulatan kuning dengan tekstur rajutan
    shaded_ellipse(d, (64, 100, 192, 228), Y)
    for k in range(7):
        y = 116 + k * 15
        d.arc((70, y - 30, 186, y + 30), 20, 160, fill=YD, width=3)
    d.ellipse((100, 150, 114, 166), fill=(60, 40, 50))
    d.ellipse((142, 150, 156, 166), fill=(60, 40, 50))
    d.ellipse((88, 172, 108, 184), fill=(250, 150, 140))
    d.ellipse((148, 172, 168, 184), fill=(250, 150, 140))
    finish(im, "gantungan_kunci_rajut_kuning")


def balloon():
    im = new()
    d = ImageDraw.Draw(im)
    d.line([(128, 190), (120, 220), (134, 250)], fill=(150, 140, 170), width=4)
    shaded_ellipse(d, (66, 20, 190, 180), Y)
    d.polygon([(118, 176), (138, 176), (128, 192)], fill=YD)
    finish(im, "balon_kuning")


def paper_star():
    im = new()
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = 104 if i % 2 == 0 else 44
        pts.append((128 + r * math.cos(a), 134 + r * math.sin(a)))
    d.polygon(pts, fill=YD)
    inner = [(128 + (x - 128) * 0.92, 134 + (y - 134) * 0.92 - 4) for x, y in pts]
    d.polygon(inner, fill=Y)
    for i in range(0, 10, 2):
        d.line([(128, 130), inner[i]], fill=YL, width=5)
    finish(im, "bintang_kertas_kuning")


if __name__ == "__main__":
    page()
    flower()
    sock()
    pencil()
    kite()
    tape()
    window_flower()
    ribbon()
    keychain()
    balloon()
    paper_star()
