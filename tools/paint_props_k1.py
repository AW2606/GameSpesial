"""Properti interaktif K1 (dilukis 2x, dipakai dengan skala 0.5).
Benda yang bisa dipakai pemain diberi tepi terang hangat supaya terbaca sebagai "bisa disentuh".
    python tools/paint_props_k1.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "painted", "k1")
FONT = os.path.join(ROOT, "fonts", "Nunito-Variable.ttf")
HAND = os.path.join(ROOT, "fonts", "Kalam-Bold.ttf")
EDGE = (255, 226, 170, 255)


def save(im, name):
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + ".png"))
    print("tulis", name, im.size)


def shadowed(im, dy=6, blur=5, alpha=0.3):
    a = im.split()[3]
    sh = Image.new("RGBA", im.size, (30, 20, 40, 0))
    sh.putalpha(a.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * alpha)))
    out = Image.new("RGBA", (im.width, im.height + dy), (0, 0, 0, 0))
    out.alpha_composite(sh, (0, dy))
    out.alpha_composite(im)
    return out


def suitcase():
    im = Image.new("RGBA", (64, 92), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((26, 2, 38, 30), 4, outline=(70, 64, 92), width=4)
    d.rounded_rectangle((4, 24, 60, 82), 9, fill=(92, 112, 168))
    d.rounded_rectangle((4, 24, 60, 40), 9, fill=(120, 142, 196))
    for x in (18, 32, 46):
        d.line([(x, 30), (x, 78)], fill=(76, 94, 146), width=3)
    d.rounded_rectangle((4, 24, 60, 82), 9, outline=EDGE, width=2)
    d.ellipse((8, 78, 20, 90), fill=(50, 44, 64))
    d.ellipse((44, 78, 56, 90), fill=(50, 44, 64))
    # stiker kecil kuning
    d.ellipse((38, 46, 52, 60), fill=(255, 210, 63))
    save(shadowed(im, 3, 3), "suitcase")


def signpost():
    im = Image.new("RGBA", (40, 190), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((15, 10, 25, 188), fill=(110, 86, 74))
    d.rectangle((15, 10, 18, 188), fill=(160, 126, 104))
    d.ellipse((10, 2, 30, 18), fill=(130, 100, 84))
    save(im, "sign_post")
    labels = [("GKU 1", -1), ("Kantin", 1), ("TB2", 1)]
    for i, (text, direction) in enumerate(labels):
        b = Image.new("RGBA", (150, 50), (0, 0, 0, 0))
        bd = ImageDraw.Draw(b)
        body = (16, 6, 134, 44) if direction > 0 else (16, 6, 134, 44)
        tip = [(134, 6), (148, 25), (134, 44)] if direction > 0 else [(16, 6), (2, 25), (16, 44)]
        col = (247, 238, 220) if text == "TB2" else (226, 214, 196)
        bd.rectangle(body, fill=col)
        bd.polygon(tip, fill=col)
        bd.rectangle(body, outline=(140, 110, 90), width=3)
        bd.line(tip, fill=(140, 110, 90), width=3)
        f = ImageFont.truetype(HAND, 24)
        tw = bd.textlength(text, font=f)
        bd.text((75 - tw / 2, 8), text, font=f, fill=(60, 52, 86))
        save(b, f"sign_board_{i}")


def plank():
    im = Image.new("RGBA", (220, 22), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 2, 219, 20), 4, fill=(176, 132, 96))
    d.rounded_rectangle((0, 2, 219, 9), 4, fill=(206, 164, 122))
    for x in (40, 110, 170):
        d.line([(x, 4), (x + 18, 18)], fill=(150, 108, 78), width=2)
    d.rounded_rectangle((0, 2, 219, 20), 4, outline=EDGE, width=2)
    save(shadowed(im, 3, 2), "plank")


def puddle():
    im = Image.new("RGBA", (300, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 4, 299, 32), fill=(110, 130, 176, 230))
    d.ellipse((20, 8, 280, 26), fill=(150, 176, 222, 230))
    d.ellipse((60, 11, 180, 17), fill=(230, 238, 255, 200))
    d.ellipse((200, 15, 250, 19), fill=(230, 238, 255, 160))
    save(im.filter(ImageFilter.GaussianBlur(0.8)), "puddle")


def bench():
    im = Image.new("RGBA", (140, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((14, 30, 22, 62), fill=(70, 62, 80))
    d.rectangle((118, 30, 126, 62), fill=(70, 62, 80))
    d.rounded_rectangle((4, 22, 136, 32), 3, fill=(176, 132, 96))
    d.rounded_rectangle((4, 22, 136, 25), 3, fill=EDGE)
    d.rounded_rectangle((8, 2, 132, 10), 3, fill=(160, 118, 86))
    d.rectangle((16, 10, 20, 22), fill=(70, 62, 80))
    d.rectangle((120, 10, 124, 22), fill=(70, 62, 80))
    save(shadowed(im, 2, 2), "bench")


def branch():
    im = Image.new("RGBA", (150, 50), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.line([(0, 30), (60, 24), (148, 22)], fill=(90, 70, 72), width=10)
    d.line([(0, 28), (60, 22), (148, 20)], fill=(140, 112, 100), width=3)
    for (x, y, r) in [(30, 14, 12), (70, 10, 14), (110, 12, 12), (140, 16, 9)]:
        d.ellipse((x - r, y - r, x + r, y + r * 0.8), fill=(120, 170, 120))
        d.ellipse((x - r * 0.6, y - r, x + r * 0.4, y), fill=(176, 214, 150))
    save(im, "branch")


def flowerbed():
    im = Image.new("RGBA", (180, 60), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 30, 179, 58), 5, fill=(170, 150, 170))
    d.rounded_rectangle((0, 30, 179, 36), 5, fill=EDGE)
    for x in range(10, 175, 18):
        d.ellipse((x - 10, 14, x + 12, 36), fill=(90, 140, 110))
    for x in range(14, 170, 26):
        d.ellipse((x - 4, 14, x + 4, 22), fill=(247, 198, 208))
    save(im, "flowerbed")


if __name__ == "__main__":
    suitcase()
    signpost()
    plank()
    puddle()
    bench()
    branch()
    flowerbed()
