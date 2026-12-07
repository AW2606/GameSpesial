"""Aset sementara prosedural untuk Kenangan 2 "Hampir" (GDD 9.2, 10, 14).

Jalankan dari folder proyek:  python tools/gen_art_k2.py   (setelah gen_art.py dan gen_art_k1.py)
Hasya hanya siluet berhijab yang memeluk buku, tanpa wajah (B5).
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from gen_art import hexc, out, SIL, YELLOW, YELLOW_SH, YELLOW_HI  # noqa: E402
from gen_art_k1 import S, CREAM, INK, NAVY, NAVY2, PATH_B, person, finalize, strip  # noqa: E402


# ------------------------------------------------------------------ Hasya (24x40, tinggi badan ±38 px)

def hasya_frame(legs=(0, 0), bob=0.0, flutter=0.0, head_dy=0.0):
    W_, H_ = 24, 40
    big = person(W_, H_, legs=legs, bob=bob + 1.0, head_dy=head_dy, hijab=True, book=True,
                 skirt=True, backpack=False)
    # ujung hijab di punggung bergerak pelan ditiup angin (GDD 9.2 momen 2.5)
    d = ImageDraw.Draw(big)
    cx = W_ / 2
    hip_y = (H_ - 0.5) - 16 + bob + 1.0
    sh_y = hip_y - 13
    base_x = cx - 5.2
    pts = [(base_x + 0.6, sh_y + 0.5), (base_x - 1.0 - flutter, sh_y + 4.0 + flutter * 0.6),
           (base_x - 0.4 - flutter * 0.6, sh_y + 8.0), (base_x + 0.8, sh_y + 7.6)]
    d.polygon([(x * S, y * S) for x, y in pts], fill=(255, 255, 255, 255))
    return big


def _hasya_strip(params, rim):
    """Siluet + buku yang dipeluk (sedikit lebih terang supaya terbaca, tetap tanpa detail)."""
    W_, H_ = 24, 40
    img = Image.new("RGBA", (W_ * len(params), H_), (0, 0, 0, 0))
    for i, p in enumerate(params):
        fr = finalize(hasya_frame(**p), W_, H_, rim=rim, rim_side="right")
        d = ImageDraw.Draw(fr)
        bob = p.get("bob", 0.0) + 1.0
        sh_y = (H_ - 0.5) - 16 + bob - 13
        x0, y0 = 15, int(round(sh_y + 3))
        d.rectangle([x0, y0, x0 + 2, y0 + 6], fill=hexc("#3D3866"))
        d.line([(x0 + 3, y0), (x0 + 3, y0 + 6)], fill=hexc("#C9BFD6"))   # tepi halaman
        img.paste(fr, (i * W_, 0))
    return img


def hasya_sheets():
    walk = []
    for i in range(8):
        t = i / 8 * math.tau
        s_ = math.sin(t)
        walk.append(dict(legs=(s_ * 14, -s_ * 14), bob=abs(math.cos(t)) * -0.5 + 0.25,
                         flutter=0.8 + 0.8 * math.sin(t * 0.5 + 0.6)))
    idle = [dict(legs=(-2, 3), bob=b, flutter=f) for b, f in ((0, 0.4), (0, 1.0), (0.5, 1.5), (0.5, 0.9))]
    # menengadah menatap langit (GDD 9.2 momen 2.7)
    look = [dict(legs=(-2, 3), head_dy=-0.9, flutter=f) for f in (0.6, 1.3)]
    rim = hexc("#7A6A8E")
    out("art/sprites/hasya_walk.png", _hasya_strip(walk, rim))
    out("art/sprites/hasya_idle.png", _hasya_strip(idle, rim))
    out("art/sprites/hasya_look.png", _hasya_strip(look, rim))


# ------------------------------------------------------------------ Adwa tambahan

def adwa_extra():
    W_, H_ = 24, 40
    walk = []
    for i in range(8):
        t = i / 8 * math.tau
        s = math.sin(t)
        walk.append(person(W_, H_, legs=(s * 18, -s * 18), knee=(max(0, -s) * 24, max(0, s) * 24),
                           arms=(0, s * 14), arm_up=(2.5, 4.0), bob=abs(math.cos(t)) * -0.6 + 0.3,
                           head_dx=0.6, head_dy=0.9, hunch=0.6))
    out("art/sprites/adwa_walkphone.png", strip(walk, W_, H_))
    # duduk dengan laptop di pangkuan, sedikit menunduk ke layar
    lap = [person(W_, H_, sit=True, arm_up=(6.5, 8.5 + (i % 2) * 0.6), arms=(0, 34), hunch=0.8, head_dy=0.6)
           for i in range(4)]
    out("art/sprites/adwa_laptop.png", strip(lap, W_, H_))
    # bersandar dan tertawa (badan memantul kecil)
    laugh = [person(W_, H_, sit=True, arms=(20, 28), head_dx=-0.8 - (i % 2) * 0.3, head_dy=-0.4 - (i % 2) * 0.5)
             for i in range(4)]
    out("art/sprites/adwa_laugh.png", strip(laugh, W_, H_))


def npc_laugh():
    W_, H_ = 22, 38
    fr = [person(W_, H_, sit=True, arm_up=(6, 9), arms=(0, 30), hunch=1.0 - (i % 2) * 0.6, hair="curly",
                 backpack=False, head_dy=-(i % 2) * 0.6) for i in range(2)]
    out("art/sprites/npc_b_laugh.png", strip(fr, W_, H_))


# ------------------------------------------------------------------ properti

def laptop_open(screen, seed=0):
    """Laptop terbuka (tampak 3/4) 20x15. screen: 'red' | 'green' | 'letters' | 'dark'."""
    img = Image.new("RGBA", (20, 15), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(1, 0), (17, 0), (18, 11), (2, 11)], fill=hexc("#3A3556"))   # tutup/bezel
    inner = [(3, 1), (16, 1), (16, 10), (3, 10)]
    bg = {"red": "#2A1E36", "green": "#1C2A30", "letters": "#E8E2D6", "dark": "#141630"}[screen]
    d.rectangle([3, 1, 16, 9], fill=hexc(bg))
    rnd = random.Random(seed)
    for row in range(4):
        y = 2 + row * 2
        x0 = 4 + rnd.choice([0, 0, 2])
        x1 = min(15, x0 + rnd.randint(4, 10))
        if screen == "red":
            d.line([(x0, y), (x1, y)], fill=hexc("#E0606A"))
        elif screen == "green":
            d.line([(x0, y), (x1, y)], fill=hexc("#7FD38A"))
        elif screen == "letters":
            for x in range(x0, x1 + 1):
                if rnd.random() < 0.7:
                    d.point((x, y), fill=hexc("#4A4470"))
    d.rectangle([0, 11, 19, 13], fill=hexc("#8A8AA8"))                        # alas keyboard
    d.line([(0, 11), (19, 11)], fill=hexc("#B8B8D0"))
    return img, inner


def laptop_stickers():
    """Laptop dosen: tutupnya hampir tertutup stiker (GDD 9.2 momen 2.1)."""
    img = Image.new("RGBA", (20, 15), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(1, 0), (17, 0), (18, 11), (2, 11)], fill=hexc("#8A8AA8"))
    rnd = random.Random(5)
    cols = ["#FFD23F", "#E0606A", "#7FD38A", "#6FA8E0", "#F6D592", "#A86E86", "#F7EEDC"]
    for _ in range(14):
        x, y = rnd.randint(2, 15), rnd.randint(1, 9)
        w, h = rnd.randint(2, 3), rnd.randint(1, 2)
        d.rectangle([x, y, x + w, y + h], fill=hexc(rnd.choice(cols)))
    d.rectangle([0, 11, 19, 13], fill=hexc("#5C5A86"))
    return img


def semicolon():
    """Titik koma kecil yang bersembunyi dan mengintip. 3 frame: diam, mengintip (mata), kaget."""
    frames = []
    for mode in ("plain", "peek", "blink"):
        im = Image.new("RGBA", (10, 14), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        c = hexc("#F7EEDC")
        d.ellipse([3, 1, 6, 4], fill=c)                    # titik
        d.ellipse([3, 7, 6, 10], fill=c)                   # koma
        d.polygon([(5, 9), (6, 9), (4, 13), (3, 12)], fill=c)
        if mode == "peek":
            d.point((4, 2), fill=INK)
            d.point((5, 2), fill=INK)
        elif mode == "blink":
            d.line([(4, 3), (5, 3)], fill=INK)
        frames.append(im)
    img = Image.new("RGBA", (30, 14), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        img.paste(f, (i * 10, 0))
    return img


def code_slot():
    """Kursor kosong di ujung baris: tempat titik koma seharusnya berada."""
    img = Image.new("RGBA", (6, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 1, 3, 11], fill=hexc("#F7EEDC"))
    return img


def lock_screen():
    """Layar ponsel yang jelas-jelas menampilkan layar kunci: gembok dan bar jam (tanpa angka)."""
    img = Image.new("RGBA", (22, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 21, 35], radius=4, fill=hexc("#14152E"))
    d.rounded_rectangle([2, 3, 19, 32], radius=2, fill=hexc("#4E4A7E"))
    d.rectangle([2, 3, 19, 14], fill=hexc("#6A6488"))
    d.rectangle([6, 7, 15, 9], fill=hexc("#F7EEDC"))     # "jam" sebagai balok
    d.rectangle([8, 18, 13, 23], fill=hexc("#F7EEDC"))   # gembok
    d.arc([8, 14, 13, 21], 180, 360, fill=hexc("#F7EEDC"))
    d.point((10, 20), fill=hexc("#4E4A7E"))
    d.point((11, 20), fill=hexc("#4E4A7E"))
    d.rectangle([7, 29, 14, 29], fill=hexc("#9FA0C8"))
    return img


HAND = [
    "....#.#.#....",
    "...#.#.#.#...",
    "...#.#.#.#...",
    "...#.#.#.#...",
    "...#######...",
    "...########..",
    ".#.########..",
    ".##########..",
    "..#########..",
    "...#######...",
    "....#####....",
]


def hand_icon():
    """Ikon tangan melambai untuk tombol [Sapa]. 3 frame (miring kiri, tegak, miring kanan)."""
    base = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
    for y, row in enumerate(HAND):
        for x, ch in enumerate(row):
            if ch == "#":
                base.putpixel((x, y + 2), hexc("#2A2440"))
    img = Image.new("RGBA", (42, 14), (0, 0, 0, 0))
    for i, ang in enumerate((-12, 0, 12)):
        fr = base.rotate(ang, resample=Image.NEAREST, center=(7, 12)) if ang else base
        img.paste(fr, (i * 14, 0))
    return img


def desk_row(w=72):
    """Deretan meja + kursi mahasiswa (siluet dari samping)."""
    img = Image.new("RGBA", (w, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, 2], fill=hexc("#4E4A7E"))
    d.line([(0, 0), (w - 1, 0)], fill=PATH_B)
    for x in range(4, w, 24):
        d.rectangle([x, 3, x + 1, 15], fill=NAVY2)
        d.rectangle([x + 8, 8, x + 16, 9], fill=hexc("#3A3664"))   # dudukan kursi
        d.rectangle([x + 15, 9, x + 16, 15], fill=NAVY2)
    return img


def lecturer_table():
    img = Image.new("RGBA", (56, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 55, 3], fill=hexc("#5C5A86"))
    d.line([(0, 0), (55, 0)], fill=PATH_B)
    d.rectangle([3, 4, 52, 19], fill=hexc("#2C2A52"))
    d.rectangle([8, 7, 47, 16], outline=hexc("#3A3664"))
    return img


def cupboard():
    img = Image.new("RGBA", (30, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 29, 41], fill=hexc("#2C2A52"))
    d.line([(0, 0), (29, 0)], fill=PATH_B)
    d.line([(15, 3), (15, 40)], fill=hexc("#1E1C40"))
    d.rectangle([12, 20, 13, 23], fill=hexc("#6A6488"))
    d.rectangle([17, 20, 18, 23], fill=hexc("#6A6488"))
    return img


def classroom_bg():
    """Ruang kelas GKU 1, pagi. 640x360. Lubang transparan = jendela.
    Cocok dengan scenes/memory_2/Classroom.tscn: lantai y300, undakan mulai x330."""
    w, h = 640, 360
    img = Image.new("RGBA", (w, h), hexc("#0B0D1F"))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 92, w, h], fill=hexc("#2E2D56"))
    d.rectangle([0, 80, w, 92], fill=hexc("#1A1A40"))
    d.rectangle([0, 0, w, 80], fill=hexc("#10122C"))
    for x in (120, 320, 520):
        d.rectangle([x - 14, 92, x + 14, 95], fill=hexc("#8A88B0"))          # lampu neon
    # papan tulis polos
    d.rectangle([168, 132, 312, 214], fill=hexc("#3A3664"))
    d.rectangle([172, 136, 308, 210], fill=hexc("#E3DDEA"))
    d.rectangle([170, 214, 310, 217], fill=hexc("#4E4A7E"))
    # layar proyektor tergulung
    d.rectangle([330, 96, 410, 100], fill=hexc("#4A4470"))
    # jendela di dinding belakang (kanan atas)
    for x0 in (430, 530):
        x1, y0, y1 = x0 + 60, 112, 176
        d.rectangle([x0 - 3, y0 - 3, x1 + 3, y1 + 4], fill=hexc("#3A3556"))
        d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))
        d.rectangle([(x0 + x1) // 2 - 1, y0, (x0 + x1) // 2, y1], fill=hexc("#3A3556"))
        d.rectangle([x0 - 5, y1 + 2, x1 + 5, y1 + 5], fill=hexc("#4E4A7E"))
    # jendela kecil di kiri
    d.rectangle([77, 117, 123, 173], fill=hexc("#3A3556"))
    d.rectangle([80, 120, 120, 170], fill=(0, 0, 0, 0))
    d.rectangle([99, 120, 100, 170], fill=hexc("#3A3556"))
    # pintu keluar kanan atas undakan
    d.rectangle([606, 200, 632, 252], fill=hexc("#1C1B3C"))
    d.rectangle([608, 202, 630, 252], fill=hexc("#242350"))
    d.point((626, 228), fill=hexc("#8A88B0"))
    return img


def tree_big():
    """Pohon peneduh jalan setapak 120x170 (kanopi + batang + dahan). Dahan dipakai sebagai pijakan."""
    w, h = 120, 170
    big = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    W = (255, 255, 255, 255)
    d.polygon([(54 * S, 170 * S), (66 * S, 170 * S), (64 * S, 60 * S), (56 * S, 60 * S)], fill=W)   # batang
    d.polygon([(60 * S, 112 * S), (98 * S, 100 * S), (99 * S, 103 * S), (62 * S, 117 * S)], fill=W)  # dahan kanan
    d.polygon([(58 * S, 92 * S), (22 * S, 80 * S), (21 * S, 83 * S), (57 * S, 97 * S)], fill=W)      # dahan kiri
    rnd = random.Random(12)
    for _ in range(26):
        cx, cy = rnd.uniform(22, 98), rnd.uniform(26, 66)
        r = rnd.uniform(11, 20)
        d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], fill=W)
    return finalize(big, w, h, color=hexc("#141834"), rim=hexc("#4C5A7A"), rim_side="left")


def phone_glow():
    img = Image.new("RGBA", (3, 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 2, 3], fill=hexc("#9FA0C8"))
    return img


def main():
    hasya_sheets()
    adwa_extra()
    npc_laugh()
    for i, kind in enumerate(("red", "green", "letters", "dark")):
        im, _ = laptop_open(kind, seed=3 + i)
        out(f"art/sprites/laptop_{kind}.png", im)
    out("art/sprites/laptop_stickers.png", laptop_stickers())
    out("art/sprites/semicolon.png", semicolon())
    out("art/sprites/code_slot.png", code_slot())
    out("art/sprites/lock_screen.png", lock_screen())
    out("art/ui/hand_wave.png", hand_icon())
    out("art/sprites/desk_row.png", desk_row())
    out("art/sprites/lecturer_table.png", lecturer_table())
    out("art/sprites/cupboard.png", cupboard())
    out("art/sprites/tree_big.png", tree_big())
    out("art/sprites/phone_glow.png", phone_glow())
    out("art/bg/classroom_bg.png", classroom_bg())


if __name__ == "__main__":
    main()
