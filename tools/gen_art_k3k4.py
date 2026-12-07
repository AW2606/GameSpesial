"""Aset sementara prosedural untuk Kenangan 3 dan 4 (GDD 9.3, 9.4, 14).

Jalankan dari folder proyek:  python tools/gen_art_k3k4.py   (setelah gen_art.py, gen_art_k1.py, gen_art_k2.py)
Semua tokoh tetap siluet tanpa wajah (B5, B7). Baju angkatan hijau, kerudung hitam (novel Bab 9).
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from gen_art import hexc, out, SIL  # noqa: E402
from gen_art_k1 import S, NAVY, NAVY2, PATH_B, person, finalize, strip  # noqa: E402
from gen_art_k2 import hasya_frame  # noqa: E402

GREEN = hexc("#284A3C")
GREEN_RIM = hexc("#4E7A60")
RIM_ADWA = hexc("#5A4E78")
RIM_HASYA = hexc("#7A6A8E")


# ------------------------------------------------------------------ baju hijau

def _recolor_rows(img, y0, y1, x_off=0, w=None):
    """Warnai ulang piksel siluet di baris y0..y1 menjadi hijau (rim → hijau terang)."""
    px = img.load()
    w = w or img.size[0]
    for y in range(max(0, int(y0)), min(img.size[1], int(y1) + 1)):
        for x in range(x_off, x_off + w):
            c = px[x, y]
            if c[3] == 0:
                continue
            px[x, y] = GREEN if c[:3] == SIL[:3] else GREEN_RIM


def _rows(h, bob=0.0, sit=False, hijab=False):
    scale = h / 40.0
    ground = h - 0.5
    hip_y = ground - (16 if not sit else 12) * scale + bob
    sh_y = hip_y - 13 * scale
    top = sh_y + (7 * scale + 0.5 if hijab else 0.0)
    return round(top), round(hip_y + 0.5)


def green_person_strip(params, w, h, rim, hijab=False, **common):
    img = Image.new("RGBA", (w * len(params), h), (0, 0, 0, 0))
    for i, p in enumerate(params):
        kw = dict(common)
        kw.update(p)
        fr = finalize(person(w, h, hijab=hijab, **kw), w, h, rim=rim)
        y0, y1 = _rows(h, kw.get("bob", 0.0), kw.get("sit", False), hijab)
        _recolor_rows(fr, y0, y1)
        img.paste(fr, (i * w, 0))
    return img


def walk_params(n=8, amp=24, arm=20):
    ps = []
    for i in range(n):
        t = i / n * math.tau
        s = math.sin(t)
        ps.append(dict(legs=(s * amp, -s * amp), knee=(max(0, -s) * amp * 1.2, max(0, s) * amp * 1.2),
                       arms=(-s * arm, s * arm), bob=abs(math.cos(t)) * -0.8 + 0.4))
    return ps


def adwa_green():
    W_, H_ = 24, 40
    out("art/sprites/adwa_g_idle.png", green_person_strip([dict(legs=(-3, 4), arms=(-6, 8), bob=b) for b in (0, 0, 0.6, 0.6)], W_, H_, RIM_ADWA))
    out("art/sprites/adwa_g_walk.png", green_person_strip(walk_params(), W_, H_, RIM_ADWA))
    out("art/sprites/adwa_g_sit.png", green_person_strip([dict(sit=True, arms=(25, 30), bob=b) for b in (0, 0.5)], W_, H_, RIM_ADWA))
    out("art/sprites/adwa_g_write.png", green_person_strip(
        [dict(sit=True, arm_up=(6 + (i % 2), 9 + (i // 2)), arms=(0, 30), hunch=1.0, head_dy=0.8) for i in range(4)], W_, H_, RIM_ADWA))
    out("art/sprites/adwa_g_down.png", green_person_strip(
        [dict(legs=(-3, 4), arms=(-4, 6), head_dx=dx, head_dy=dy, hunch=hu) for dx, dy, hu in ((0.6, 0.8, 0.6), (1.2, 1.8, 1.2), (1.6, 2.6, 1.8))],
        W_, H_, RIM_ADWA))


def cohort():
    """Teman-teman angkatan berbaju hijau (22x38). gh = berkerudung hitam."""
    W_, H_ = 22, 38
    for key, hair, bp in (("g1", "cap", False), ("g2", "curly", False), ("g3", "short", True)):
        out(f"art/sprites/{key}_idle.png", green_person_strip([dict(legs=(-3, 4), arms=(-6, 8), bob=b) for b in (0, 0.6)], W_, H_,
                                                              hexc("#5A4E78"), hair=hair, backpack=bp))
        out(f"art/sprites/{key}_walk.png", green_person_strip(walk_params(6, 22, 18), W_, H_, hexc("#5A4E78"), hair=hair, backpack=bp))
    out("art/sprites/gh_idle.png", green_person_strip([dict(legs=(-2, 3), bob=b) for b in (0, 0.6)], W_, H_, hexc("#5A4E78"),
                                                      hijab=True, skirt=True, backpack=False))
    out("art/sprites/gh_walk.png", green_person_strip([dict(legs=p["legs"], bob=p["bob"]) for p in walk_params(6, 14, 0)], W_, H_,
                                                      hexc("#5A4E78"), hijab=True, skirt=True, backpack=False))


def _hasya_green_strip(params, sit=False, green=True):
    W_, H_ = 24, 40
    img = Image.new("RGBA", (W_ * len(params), H_), (0, 0, 0, 0))
    for i, p in enumerate(params):
        if sit:
            big = person(W_, H_, sit=True, hijab=True, book=p.get("book", True), backpack=False,
                         arm_up=p.get("arm_up"), arms=p.get("arms", (0, 0)), hunch=p.get("hunch", 0), head_dy=p.get("head_dy", 0))
        else:
            big = hasya_frame(**p)
        fr = finalize(big, W_, H_, rim=RIM_HASYA, rim_side="right")
        bob = p.get("bob", 0.0) + (0.0 if sit else 1.0)
        if green:
            y0, y1 = _rows(H_, bob, sit, True)
            _recolor_rows(fr, y0, y1)
        d = ImageDraw.Draw(fr)
        if (not sit) or p.get("book", True):
            sh_y = (H_ - 0.5) - (12 if sit else 16) + bob - 13
            x0, y0b = 15, int(round(sh_y + 3))
            d.rectangle([x0, y0b, x0 + 2, y0b + 6], fill=hexc("#3D3866"))
            d.line([(x0 + 3, y0b), (x0 + 3, y0b + 6)], fill=hexc("#C9BFD6"))
        img.paste(fr, (i * W_, 0))
    return img


def hasya_green():
    walk = []
    for i in range(8):
        t = i / 8 * math.tau
        s_ = math.sin(t)
        walk.append(dict(legs=(s_ * 14, -s_ * 14), bob=abs(math.cos(t)) * -0.5 + 0.25, flutter=0.8 + 0.8 * math.sin(t * 0.5 + 0.6)))
    idle = [dict(legs=(-2, 3), bob=b, flutter=f) for b, f in ((0, 0.4), (0, 1.0), (0.5, 1.5), (0.5, 0.9))]
    out("art/sprites/hasya_g_walk.png", _hasya_green_strip(walk))
    out("art/sprites/hasya_g_idle.png", _hasya_green_strip(idle))
    # duduk berhadapan saat wawancara, catatan di pangkuan (GDD 9.4 momen 4.3)
    out("art/sprites/hasya_g_sit.png", _hasya_green_strip([dict(book=True, bob=b) for b in (0, 0.5)], sit=True))
    # mencatat di rapat (baju biasa, GDD 9.4 momen 4.5)
    out("art/sprites/hasya_write.png", _hasya_green_strip(
        [dict(book=False, arm_up=(6 + (i % 2), 9 + (i // 2)), arms=(0, 30), hunch=1.0, head_dy=0.8) for i in range(4)], sit=True, green=False))


def family():
    # Ibu: berkerudung, rok panjang. Adik: lebih kecil (GDD 9.3 momen 3.2, siluet tanpa wajah)
    out("art/sprites/ibu_idle.png", strip([person(22, 38, legs=(-2, 3), bob=b, hijab=True, skirt=True, backpack=False) for b in (0, 0.6)],
                                          22, 38, rim=hexc("#7A6A8E"), rim_side="right"))
    out("art/sprites/adik_idle.png", strip([person(18, 30, legs=(-3, 4), arms=(-6, 8), bob=b, hair="short", backpack=False) for b in (0, 0.5)],
                                           18, 30, rim=hexc("#7A6A8E"), rim_side="right"))


# ------------------------------------------------------------------ properti K3

def calendar():
    """Kalender dinding penuh lingkaran merah (spidol)."""
    img = Image.new("RGBA", (30, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 3, 29, 33], fill=hexc("#E3DDEA"))
    d.rectangle([0, 3, 29, 9], fill=hexc("#6A6488"))
    for x in (6, 23):
        d.rectangle([x, 0, x + 1, 5], fill=hexc("#3A3556"))
    rnd = random.Random(31)
    for r in range(4):
        for c in range(6):
            x, y = 2 + c * 4.5, 12 + r * 5
            d.rectangle([x, y, x + 2, y + 2], fill=hexc("#B8B0C8"))
            if rnd.random() < 0.38:
                d.ellipse([x - 1, y - 1, x + 3, y + 3], outline=hexc("#C8464E"))
    return img


def sticky_notes():
    """3 catatan tempel 8x8 (pastel, bukan kuning: kuning hanya untuk Kuning dan benda kuning)."""
    img = Image.new("RGBA", (24, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, c in enumerate(("#F2B8C6", "#A9D3E8", "#B9E0B0")):
        x = i * 8
        d.rectangle([x, 0, x + 7, 7], fill=hexc(c))
        d.line([(x, 0), (x + 7, 0)], fill=hexc("#FFFFFF", 160))
        for yy in (3, 5):
            d.line([(x + 1, yy), (x + 5, yy)], fill=hexc("#6A6488", 150))
    return img


def box():
    """Kardus pindahan terbuka: bagian belakang (dengan tutup) dan dinding depan (menutupi barang)."""
    back = Image.new("RGBA", (44, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(back)
    brown, brown_d, brown_l = hexc("#8A6A58"), hexc("#6A4E44"), hexc("#B08A70")
    d.polygon([(2, 10), (-1 + 4, 2), (14, 6), (12, 10)], fill=brown_l)        # tutup kiri
    d.polygon([(32, 10), (34, 4), (43, 1), (42, 10)], fill=brown_l)           # tutup kanan
    d.rectangle([2, 10, 41, 29], fill=brown_d)
    front = Image.new("RGBA", (44, 14), (0, 0, 0, 0))
    f = ImageDraw.Draw(front)
    f.rectangle([2, 0, 41, 13], fill=brown)
    f.line([(2, 0), (41, 0)], fill=brown_l)
    f.line([(21, 1), (21, 13)], fill=brown_d)
    return back, front


def books():
    img = Image.new("RGBA", (14, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 6, 13, 9], fill=hexc("#5C5A86"))
    d.rectangle([1, 3, 12, 5], fill=hexc("#8A6A7E"))
    d.rectangle([2, 0, 11, 2], fill=hexc("#4E6A86"))
    for y in (7, 4, 1):
        d.line([(3, y), (10, y)], fill=hexc("#E3DDEA", 160))
    return img


def house_bg():
    """Rumah (liburan), sore. 640x360, langit di belakang transparan. Pintu di x≈402, lantai teras y300."""
    w, h = 640, 360
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wall, wall_d, roof = hexc("#3A3664"), hexc("#2C2A52"), hexc("#1C1B3C")
    d.polygon([(230, 150), (430, 92), (630, 150)], fill=roof)                 # atap
    d.line([(230, 150), (430, 92), (630, 150)], fill=hexc("#8A7090"), width=1)
    d.rectangle([250, 150, 610, 300], fill=wall)
    d.rectangle([250, 150, 610, 156], fill=wall_d)
    # jendela menyala hangat (ruang tamu)
    for x0 in (282, 500):
        d.rectangle([x0 - 3, 186, x0 + 53, 238], fill=hexc("#22203E"))
        d.rectangle([x0, 189, x0 + 50, 235], fill=hexc("#C99A74"))
        d.rectangle([x0 + 24, 189, x0 + 26, 235], fill=hexc("#22203E"))
        d.rectangle([x0, 211, x0 + 50, 212], fill=hexc("#22203E"))
        d.rectangle([x0 - 5, 238, x0 + 55, 241], fill=hexc("#4E4A7E"))
    # kusen pintu (pintu terbuka: ruang dalam menyala)
    d.rectangle([386, 228, 420, 300], fill=hexc("#22203E"))
    d.rectangle([389, 231, 417, 300], fill=hexc("#D8AE84"))
    d.rectangle([389, 231, 395, 300], fill=hexc("#B08A70"))
    # teras dan tanaman pot
    d.rectangle([240, 296, 620, 300], fill=hexc("#4E4A7E"))
    for x in (356, 444, 590):
        d.rectangle([x - 5, 288, x + 5, 296], fill=hexc("#6A4E44"))
        for k in range(5):
            a = math.radians(-150 + k * 30)
            d.line([(x, 288), (x + math.cos(a) * 9, 288 + math.sin(a) * 9)], fill=hexc("#2E4A40"), width=2)
    # pagar rendah
    for x in range(20, 236, 10):
        d.rectangle([x, 268, x + 2, 300], fill=hexc("#22203E"))
    d.rectangle([16, 272, 236, 274], fill=hexc("#22203E"))
    d.rectangle([16, 286, 236, 288], fill=hexc("#22203E"))
    return img


def gazebo():
    """Gazebo kampus: atap + tiang. Meja di tengah dipakai sebagai pijakan (scene)."""
    w, h = 180, 112
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(4, 34), (90, 0), (176, 34)], fill=hexc("#1C1B3C"))
    d.line([(4, 34), (90, 0), (176, 34)], fill=hexc("#8A7090"))
    d.rectangle([0, 34, 179, 39], fill=hexc("#2C2A52"))
    for x in (8, 168):
        d.rectangle([x, 40, x + 4, 111], fill=hexc("#22203E"))
    return img


def gazebo_table():
    img = Image.new("RGBA", (70, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 69, 3], fill=hexc("#5C5A86"))
    d.line([(0, 0), (69, 0)], fill=PATH_B)
    d.rectangle([33, 4, 36, 17], fill=NAVY2)
    for x in (4, 58):
        d.rectangle([x - 4, 10, x + 8, 12], fill=hexc("#3A3664"))     # bangku
        d.rectangle([x, 12, x + 2, 17], fill=NAVY2)
    return img


def new_room_bg():
    """Kamar baru di rumah teman: satu kamar, satu jendela, satu meja. Dinding masih kosong.
    640x360, jendela = lubang transparan di x 392–452, y 196–248 (ambang = pijakan y250), lantai y300."""
    w, h = 640, 360
    img = Image.new("RGBA", (w, h), hexc("#0B0D1F"))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 110, w, h], fill=hexc("#2E2A50"))
    d.rectangle([0, 96, w, 110], fill=hexc("#17153A"))
    d.rectangle([0, 0, w, 96], fill=hexc("#0E1028"))
    d.rectangle([0, 286, w, 300], fill=hexc("#241F44"))
    x0, y0, x1, y1 = 392, 196, 452, 248
    d.rectangle([x0 - 3, y0 - 3, x1 + 3, y1 + 4], fill=hexc("#3A3556"))
    d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))
    d.rectangle([(x0 + x1) // 2 - 1, y0, (x0 + x1) // 2, y1], fill=hexc("#3A3556"))
    d.rectangle([x0 - 6, y1 + 2, x1 + 6, y1 + 6], fill=hexc("#4E4A7E"))    # ambang jendela (pijakan)
    # tirai tipis
    d.rectangle([x0 - 12, y0 - 8, x0 - 4, y1 + 6], fill=hexc("#3E3A66"))
    d.rectangle([x1 + 4, y0 - 8, x1 + 12, y1 + 6], fill=hexc("#3E3A66"))
    d.rectangle([x0 - 14, y0 - 10, x1 + 14, y0 - 8], fill=hexc("#22203E"))
    return img


def desk_mid():
    """Meja kamar baru 60x28 (permukaan y=0 → pijakan)."""
    img = Image.new("RGBA", (60, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 59, 3], fill=hexc("#4E4A7E"))
    d.line([(0, 0), (59, 0)], fill=PATH_B)
    d.rectangle([4, 4, 26, 12], fill=NAVY)
    for x in (2, 55):
        d.rectangle([x, 4, x + 2, 27], fill=NAVY2)
    return img


def leaf():
    """Daun kecil putih: warnanya diatur modulate (dingin → kuning keemasan saat warmth ≥ 0.55)."""
    img = Image.new("RGBA", (5, 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, 4, 3], fill=(255, 255, 255, 255))
    d.point((0, 3), fill=(255, 255, 255, 200))
    return img


# ------------------------------------------------------------------ properti K4

def hall_bg():
    """Gedung acara (geladi / hari-H), 960x360. Panggung di kanan (x 640–940, lantai panggung y262)."""
    w, h = 960, 360
    img = Image.new("RGBA", (w, h), hexc("#0B0D1F"))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 84, w, h], fill=hexc("#2A2850"))
    d.rectangle([0, 70, w, 84], fill=hexc("#17153A"))
    d.rectangle([0, 0, w, 70], fill=hexc("#0E1028"))
    for x in range(60, w, 120):
        d.rectangle([x - 10, 84, x + 10, 87], fill=hexc("#8A88B0"))       # lampu plafon
    # jendela tinggi di kiri
    for x0 in (60, 200):
        d.rectangle([x0 - 3, 110, x0 + 43, 214], fill=hexc("#3A3556"))
        d.rectangle([x0, 113, x0 + 40, 211], fill=(0, 0, 0, 0))
        d.rectangle([x0 + 19, 113, x0 + 21, 211], fill=hexc("#3A3556"))
    # panggung dan tirai
    d.rectangle([630, 90, 950, 262], fill=hexc("#221F46"))
    d.rectangle([630, 90, 950, 100], fill=hexc("#5A3A5E"))
    for x in range(630, 950, 8):
        d.line([(x, 100), (x, 262)], fill=hexc("#2A2650"))
    d.rectangle([630, 90, 660, 262], fill=hexc("#5A3A5E"))
    d.rectangle([920, 90, 950, 262], fill=hexc("#5A3A5E"))
    d.rectangle([620, 262, 960, 300], fill=hexc("#3A3664"))
    d.line([(620, 262), (960, 262)], fill=PATH_B)
    return img


def banner():
    """Spanduk kain polos tanpa tulisan (hanya pola garis)."""
    img = Image.new("RGBA", (180, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 179, 25], fill=hexc("#E3DDEA"))
    d.rectangle([0, 0, 179, 3], fill=hexc("#4E6A86"))
    d.rectangle([0, 22, 179, 25], fill=hexc("#4E6A86"))
    for x in range(20, 160, 28):
        d.rectangle([x, 9, x + 18, 11], fill=hexc("#8A88B0"))
        d.rectangle([x + 4, 14, x + 14, 16], fill=hexc("#B8B0C8"))
    return img


def chair():
    img = Image.new("RGBA", (12, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 1, 15], fill=NAVY2)
    d.rectangle([0, 8, 10, 9], fill=hexc("#3A3664"))
    d.rectangle([9, 9, 10, 15], fill=NAVY2)
    return img


def hang_lamp():
    """Lampu kecil di atas meja rapat: kabel + kap. Cahayanya PointLight2D di scene."""
    img = Image.new("RGBA", (12, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.line([(6, 0), (6, 31)], fill=hexc("#3A3556"))
    d.polygon([(1, 39), (11, 39), (8, 32), (4, 32)], fill=hexc("#6A6488"))
    return img


def tote_bag():
    img = Image.new("RGBA", (14, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.arc([3, 0, 10, 8], 180, 360, fill=hexc("#6A6488"))
    d.rectangle([1, 4, 12, 15], fill=hexc("#4E4A7E"))
    d.line([(1, 4), (12, 4)], fill=hexc("#8A88B0"))
    return img


def laptop_icon():
    """Ikon laptop di HUD (GDD 9.4 momen 4.6): hilang saat laptop dipinjam."""
    img = Image.new("RGBA", (16, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cream = hexc("#F7EEDC")
    d.rectangle([2, 0, 13, 8], outline=cream)
    d.rectangle([4, 2, 11, 6], fill=hexc("#F7EEDC", 90))
    d.rectangle([0, 9, 15, 10], fill=cream)
    return img


def table_small():
    """Meja rapat kecil (pijakan), 60x18."""
    img = Image.new("RGBA", (60, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 59, 3], fill=hexc("#5C5A86"))
    d.line([(0, 0), (59, 0)], fill=PATH_B)
    for x in (3, 54):
        d.rectangle([x, 4, x + 2, 17], fill=NAVY2)
    return img


def meeting_bg():
    """Ruang rapat IGTTPB, 640x360: dua sisi ruangan (kiri dan kanan) dengan papan tulis masing-masing."""
    w, h = 640, 360
    img = Image.new("RGBA", (w, h), hexc("#0B0D1F"))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 92, w, h], fill=hexc("#2C2A52"))
    d.rectangle([0, 80, w, 92], fill=hexc("#1A1A40"))
    d.rectangle([0, 0, w, 80], fill=hexc("#10122C"))
    for x0 in (70, 430):
        d.rectangle([x0, 140, x0 + 140, 206], fill=hexc("#3A3664"))
        d.rectangle([x0 + 4, 144, x0 + 136, 202], fill=hexc("#E3DDEA"))
        rnd = random.Random(x0)
        for r in range(4):
            y = 152 + r * 12
            x1 = x0 + 12 + rnd.randint(30, 100)
            d.line([(x0 + 12, y), (x1, y)], fill=hexc("#8A88B0"))
    return img


def main():
    print("Aset K3 + K4 …")
    adwa_green()
    cohort()
    hasya_green()
    family()
    out("art/sprites/calendar.png", calendar())
    out("art/sprites/sticky_notes.png", sticky_notes())
    back, front = box()
    out("art/sprites/box_back.png", back)
    out("art/sprites/box_front.png", front)
    out("art/sprites/books.png", books())
    out("art/bg/house_bg.png", house_bg())
    out("art/sprites/gazebo.png", gazebo())
    out("art/sprites/gazebo_table.png", gazebo_table())
    out("art/bg/new_room_bg.png", new_room_bg())
    out("art/fx/leaf.png", leaf())
    out("art/sprites/desk_mid.png", desk_mid())
    out("art/bg/hall_bg.png", hall_bg())
    out("art/sprites/banner.png", banner())
    out("art/sprites/chair.png", chair())
    out("art/sprites/hang_lamp.png", hang_lamp())
    out("art/sprites/tote_bag.png", tote_bag())
    out("art/ui/laptop_icon.png", laptop_icon())
    out("art/sprites/table_small.png", table_small())
    out("art/bg/meeting_bg.png", meeting_bg())
    print("Selesai.")


if __name__ == "__main__":
    main()
