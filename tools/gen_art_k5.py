"""Aset sementara prosedural untuk Kenangan 5 dan Penutup (GDD 9.5, 9.6, 14).

Jalankan dari folder proyek:  python tools/gen_art_k5.py   (setelah gen_art*.py sebelumnya)
Semua tokoh tetap siluet tanpa wajah (B5, B7). Benda kuning hanya benda umum (B4).
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from gen_art import hexc, out  # noqa: E402
from gen_art_k1 import NAVY, NAVY2, PATH_B, person, strip  # noqa: E402

RIM_FRIEND = hexc("#6E6A92")


# ------------------------------------------------------------------ tokoh

def friend_sheets():
    """Teman perempuan di meja praktikum (berkerudung, siluet tanpa wajah)."""
    W_, H_ = 22, 38
    common = dict(hijab=True, skirt=True, backpack=False)
    idle = [person(W_, H_, legs=(-2, 3), arms=(-5, 7), bob=b, **common) for b in (0, 0.6)]
    sit = [person(W_, H_, sit=True, arms=(25, 30), bob=b, **common) for b in (0, 0.5)]
    write = [person(W_, H_, sit=True, arm_up=(6 + (i % 2), 9 + (i // 2)), arms=(0, 30), hunch=1.0, head_dy=0.8, **common)
             for i in range(4)]
    out("art/sprites/npc_h_idle.png", strip(idle, W_, H_, rim=RIM_FRIEND, rim_side="right"))
    out("art/sprites/npc_h_sit.png", strip(sit, W_, H_, rim=RIM_FRIEND, rim_side="right"))
    out("art/sprites/npc_h_write.png", strip(write, W_, H_, rim=RIM_FRIEND, rim_side="right"))


# ------------------------------------------------------------------ properti

DIGIT8 = ["111", "101", "111", "101", "111"]


def calendar_dec():
    """Kalender Desember: satu tanggal dilingkari (8), sisanya bersih (novel Bab 19)."""
    img = Image.new("RGBA", (34, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 3, 33, 37], fill=hexc("#E3DDEA"))
    d.rectangle([0, 3, 33, 9], fill=hexc("#4E4A7E"))
    for x in (7, 26):
        d.rectangle([x, 0, x + 1, 5], fill=hexc("#3A3556"))
    for r in range(5):
        for c in range(7):
            x, y = 2 + c * 4.5, 12 + r * 5
            d.rectangle([x, y, x + 2, y + 2], fill=hexc("#B8B0C8"))
    return img


def calendar_circle():
    """Lingkaran spidol + angka 8 yang digambar di atas sel tanggal 8 (baris 2, kolom 1)."""
    img = Image.new("RGBA", (13, 13), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, 12, 12], outline=hexc("#C8464E"))
    d.ellipse([1, 1, 11, 11], outline=hexc("#C8464E", 110))
    for yy, row in enumerate(DIGIT8):
        for xx, ch in enumerate(row):
            if ch == "1":
                d.point((5 + xx, 4 + yy), fill=hexc("#3A3556"))
    return img


def lab_table():
    """Meja praktikum panjang 180x30 (permukaan y=0 → pijakan)."""
    img = Image.new("RGBA", (180, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 179, 4], fill=hexc("#5C5A86"))
    d.line([(0, 0), (179, 0)], fill=PATH_B)
    d.rectangle([60, 5, 120, 20], fill=NAVY)
    d.line([(60, 12), (120, 12)], fill=NAVY2)
    for x in (3, 174):
        d.rectangle([x, 5, x + 2, 29], fill=NAVY2)
    return img


def book_bound():
    """Buku yang dijilid sendiri: sampul senja, pita kuning kecil."""
    img = Image.new("RGBA", (14, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 13, 17], fill=hexc("#4E4A7E"))
    d.rectangle([0, 0, 1, 17], fill=hexc("#2C2A52"))
    d.rectangle([3, 3, 11, 8], fill=hexc("#A86E86"))
    d.rectangle([3, 9, 11, 10], fill=hexc("#E7A46E"))
    d.line([(10, 17), (10, 13)], fill=hexc("#FFD23F"))
    d.line([(2, 17), (13, 17)], fill=hexc("#F7EEDC", 200))
    return img


def notebook_closed():
    """Buku catatan kecil yang tertutup, tampak samping (Penutup): Kuning duduk di sampulnya."""
    img = Image.new("RGBA", (46, 9), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 45, 8], fill=hexc("#4E4A7E"))
    d.rectangle([1, 3, 44, 6], fill=hexc("#F7EEDC"))
    for y in (4, 5):
        d.line([(2, y), (43, y)], fill=hexc("#D8CCBA"))
    d.line([(0, 0), (45, 0)], fill=hexc("#6A6488"))
    d.rectangle([36, 0, 37, 8], fill=hexc("#2C2A52"))          # tali karet
    return img


def jar():
    """Toples kaca 64x84: kaca bening dengan kilap, tutup emas (Penutup 4)."""
    w, h = 64, 84
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glass = hexc("#E3DDEA", 46)
    edge = hexc("#F7EEDC", 150)
    d.rounded_rectangle([3, 14, w - 4, h - 2], radius=12, fill=glass, outline=edge)
    d.rectangle([10, 9, w - 11, 15], fill=hexc("#E3DDEA", 60), outline=edge)
    d.rounded_rectangle([7, 2, w - 8, 10], radius=2, fill=hexc("#E9C46A"))
    d.line([(9, 3), (w - 10, 3)], fill=hexc("#FFF1A8"))
    d.line([(9, 9), (w - 10, 9)], fill=hexc("#B08A50"))
    # kilap kaca
    d.line([(9, 22), (9, h - 14)], fill=hexc("#FFFFFF", 110), width=2)
    d.line([(13, 24), (13, 34)], fill=hexc("#FFFFFF", 80))
    d.line([(w - 9, 30), (w - 9, h - 20)], fill=hexc("#FFFFFF", 50))
    return img


def paper_bit():
    """Kertas kecil 4x5 (berubah jadi kunang-kunang di Penutup 3)."""
    img = Image.new("RGBA", (4, 5), hexc("#F7EEDC"))
    d = ImageDraw.Draw(img)
    d.line([(1, 2), (2, 2)], fill=hexc("#B8B0C8"))
    return img


def main():
    print("Aset K5 + Penutup …")
    friend_sheets()
    out("art/sprites/calendar_dec.png", calendar_dec())
    out("art/sprites/calendar_circle.png", calendar_circle())
    out("art/sprites/lab_table.png", lab_table())
    out("art/sprites/book_bound.png", book_bound())
    out("art/sprites/notebook_closed.png", notebook_closed())
    out("art/sprites/jar.png", jar())
    out("art/fx/paper_bit.png", paper_bit())
    print("Selesai.")


if __name__ == "__main__":
    main()
