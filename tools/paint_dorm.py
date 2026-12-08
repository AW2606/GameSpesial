"""Interior asrama TB2 (K1, rancangan ulang) — dilukis 2x, dipakai dengan skala 0.5.

Bagian A (dunia x 0–1400): lobi → tangga bernada (8 anak tangga) → lorong lantai tiga, siang menjelang sore.
Bagian B (dunia x 1600–2240): kamar Adwa, malam.
Geometri harus sama dengan scenes/memory_1/Dorm.gd (konstanta di bawah).
    python tools/paint_dorm.py
"""
import os
import sys

import numpy as np
from PIL import ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import painter as P  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "art", "painted", "k1")
HAND = os.path.join(ROOT, "fonts", "Kalam-Bold.ttf")
S = 2

# ---- geometri (logis) — sama dengan Dorm.gd
LOBBY_Y = 320
STAIR_X0, STAIR_W, STAIR_H, STAIRS = 300, 34, 12, 8
CORR_X0 = STAIR_X0 + STAIR_W * STAIRS        # 572
CORR_Y = LOBBY_Y - STAIR_H * STAIRS          # 224
A_W = 1400
RACK_X, RACK_W, RACK_H = 780, 70, 26
ADWA_DOOR_X = 1320
B_W = 640
B_FLOOR = 300
BED = (1630 - 1600, 250, 300 - 1600 + 1600)  # dipakai di bawah secara eksplisit


def px(v):
    return int(round(v * S))


# ================================================================ BAGIAN A

def part_a():
    W, H = px(A_W), px(360)
    c = P.canvas(W, H)
    # dinding hangat (sore): krem → merah muda pucat, lebih gelap di bawah
    wall = P.panel(W, H, "#F6E6D2", "#E6C9BA", seed=31, tex=0.045)
    P.over(c, wall)
    # berkas cahaya sore dari jendela-jendela lorong
    rays = P.light_rays(W, H, (px(1500), px(-40)), 9, "#FFE7C4", alpha=0.10, seed=32, spread=1.0)
    P.over(c, rays)

    # ---- lobi (kiri): pintu masuk terang, kotak surat, papan pengumuman
    door = P.panel(px(70), px(120), "#FFF4DE", "#FFE3B6", seed=33, tex=0.02)
    P.over(c, door, px(24), px(LOBBY_Y - 120))
    P.glow(c, px(60), px(LOBBY_Y - 60), px(140), "#FFE9C2", 0.55)
    for (x0, y0, x1, y1) in [(20, 196, 98, 202), (20, 196, 26, 320), (92, 196, 98, 320)]:
        P.over(c, P.canvas(px(x1 - x0), px(y1 - y0), P.hexc("#9C7E70")), px(x0), px(y0))
    # kotak surat
    mb = P.panel(px(110), px(64), "#B9A2B4", "#8E7A94", seed=34, edge="#E9DCE6")
    P.over(c, mb, px(140), px(LOBBY_Y - 104))
    for r in range(3):
        for k in range(5):
            P.over(c, P.canvas(px(18), px(14), P.hexc("#6F5E7A")), px(146 + k * 21), px(LOBBY_Y - 96 + r * 19))
            P.over(c, P.canvas(px(8), px(2), P.hexc("#E8D8E2")), px(151 + k * 21), px(LOBBY_Y - 91 + r * 19))
    # papan pengumuman dengan kertas warna-warni
    board = P.panel(px(120), px(70), "#C99A74", "#A87A5A", seed=35, edge="#E6C2A0")
    P.over(c, board, px(130), px(LOBBY_Y - 200))
    rng = np.random.default_rng(36)
    for k in range(7):
        col = ["#FFF6E4", "#FFE08A", "#F7C6D0", "#C9E2F2"][k % 4]
        pw, ph = int(rng.uniform(26, 40)), int(rng.uniform(30, 46))
        P.over(c, P.canvas(pw, ph, P.hexc(col)), px(136) + int(rng.uniform(0, 190)), px(LOBBY_Y - 194) + int(rng.uniform(0, 80)))

    def tb2(d, s):
        f = ImageFont.truetype(HAND, int(px(30) * s))
        d.rounded_rectangle((0, 0, px(110) * s, px(44) * s), px(8) * s, fill=(255, 248, 234, 255), outline=(120, 90, 80, 255), width=int(px(3) * s))
        d.text((px(16) * s, px(2) * s), "TB2", font=f, fill=(70, 56, 90, 255))
    P.over(c, P.pil(px(110), px(46), tb2), px(150), px(LOBBY_Y - 250))

    # ---- lantai lobi (ubin)
    fl = P.panel(px(STAIR_X0 + 10), H - px(LOBBY_Y), "#C9AFA6", "#8E7584", seed=37, edge="#FFF0E0")
    for k in range(0, fl.shape[1], px(40)):
        fl[:, k:k + 2, :3] *= 0.9
    P.over(c, fl, 0, px(LOBBY_Y))

    # ---- lantai bawah (di bawah lorong): dinding redup lantai dua, potongan bangunan
    lo = P.panel(W - px(CORR_X0), H - px(CORR_Y), "#B79C9E", "#6C5874", seed=38, tex=0.05)
    P.over(c, lo, px(CORR_X0), px(CORR_Y))
    for x in range(CORR_X0 + 120, A_W, 230):
        d2 = P.panel(px(44), px(70), "#8E7484", "#6A5670", seed=x)
        P.over(c, d2, px(x), px(LOBBY_Y + 40 - 70))
    slab = P.panel(W - px(CORR_X0) + px(8), px(16), "#E9D6C8", "#A48C94", seed=39, edge="#FFF2E2")
    P.over(c, slab, px(CORR_X0) - px(8), px(CORR_Y))

    # ---- tangga (8 anak tangga kayu) + pegangan
    for i in range(STAIRS):
        x = STAIR_X0 + i * STAIR_W
        top = LOBBY_Y - STAIR_H * (i + 1)
        blk = P.panel(px(STAIR_W), H - px(top), "#C99572", "#7C5A60", seed=40 + i, edge="#FFE1BE")
        blk[:px(3), :, :3] = P.hexc("#FFE6C6")[:3]
        blk[px(3):px(STAIR_H), :, :3] *= 1.05
        P.over(c, blk, px(x), px(top))
        P.over(c, P.canvas(px(STAIR_W), px(2), P.hexc("#6A4A50", 0.5)), px(x), px(top + STAIR_H))
    # pegangan tangga (dikunci persis di tiap anak tangga 2x)
    def rail(d, s):
        x0, y0 = px(STAIR_X0) * s, px(LOBBY_Y - 30) * s
        x1, y1 = px(CORR_X0) * s, px(CORR_Y - 30) * s
        d.line([(0, y0), (x1 - x0, y1)], fill=(120, 84, 80, 255), width=int(px(5) * s))
        for i in range(STAIRS + 1):
            bx = px(i * STAIR_W) * s
            by_top = y0 + (y1 - y0) * i / STAIRS
            d.line([(bx, by_top), (bx, by_top + px(30) * s)], fill=(140, 104, 96, 255), width=int(px(3) * s))
    rl = P.pil(px(CORR_X0 - STAIR_X0 + 4), px(360), rail)
    P.over(c, rl, px(STAIR_X0), 0)

    # ---- lorong lantai tiga: jendela sore, pintu kamar, jemuran, rak sepatu
    sky = [(0, "#9FB4E6"), (0.5, "#F2C6C2"), (1, "#FFE0B8")]
    for i, x in enumerate(range(CORR_X0 + 60, A_W - 120, 190)):
        win = P.window(px(84), px(92), sky, seed=50 + i)
        P.over(c, win, px(x), px(CORR_Y - 160))
        P.glow(c, px(x + 46), px(CORR_Y - 110), px(110), "#FFE6C0", 0.18)
    for x in range(CORR_X0 + 160, A_W - 120, 190):
        if x > ADWA_DOOR_X - 60:
            continue
        d3 = P.panel(px(46), px(86), "#B88C72", "#8B6658", seed=60 + x, edge="#E9C3A4")
        P.over(c, d3, px(x), px(CORR_Y - 86))
        P.over(c, P.canvas(px(4), px(4), P.hexc("#F3D9A8")), px(x + 38), px(CORR_Y - 46))
    # pintu kamar Adwa (kamar 3.12): sedikit terbuka, cahaya hangat + plakat brass 3.12
    dA = P.panel(px(50), px(92), "#C9967A", "#9B6E5E", seed=70, edge="#FFD9AE")
    P.over(c, dA, px(ADWA_DOOR_X - 25), px(CORR_Y - 92))
    P.over(c, P.canvas(px(8), px(84), P.hexc("#FFE2A8")), px(ADWA_DOOR_X + 17), px(CORR_Y - 88))
    P.glow(c, px(ADWA_DOOR_X + 20), px(CORR_Y - 30), px(70), "#FFD99A", 0.35)
    def door_num(d, s):
        f = ImageFont.truetype(HAND, int(px(10) * s))
        d.rounded_rectangle((0, 0, px(26) * s, px(14) * s), px(3) * s, fill=(240, 206, 124, 255), outline=(146, 108, 56, 255), width=max(1, int(px(1) * s)))
        d.text((px(3) * s, 0), "3.12", font=f, fill=(72, 52, 42, 255))
    P.over(c, P.pil(px(26), px(14), door_num), px(ADWA_DOOR_X - 13), px(CORR_Y - 72))
    # jemuran di lorong (tali + baju)
    def line(d, s):
        d.line([(0, px(18) * s), (px(300) * s, px(26) * s)], fill=(110, 96, 120, 255), width=int(px(2) * s))
        cols = [(150, 190, 220), (247, 198, 208), (240, 240, 230), (190, 214, 170)]
        for k, x in enumerate([20, 70, 150, 230]):
            col = cols[k % 4] + (255,)
            y = 18 + 8 * x / 300
            if k == 2:
                continue   # tempat kaus kaki kuning (koleksi)
            d.polygon([(px(x) * s, px(y) * s), (px(x + 34) * s, px(y + 1) * s), (px(x + 30) * s, px(y + 40) * s), (px(x + 4) * s, px(y + 40) * s)], fill=col)
            for t in range(2):
                d.rectangle((px(x + 6 + t * 20) * s, px(y - 3) * s, px(x + 9 + t * 20) * s, px(y + 4) * s), fill=(230, 180, 90, 255))
    P.over(c, P.pil(px(300), px(70), line), px(760), px(110))
    # rak sepatu (pijakan)
    rk = P.panel(px(RACK_W), px(RACK_H), "#A9826E", "#7A5A58", seed=80, edge="#FFE1BE")
    for k in range(2):
        P.over(rk, P.canvas(px(RACK_W - 8), px(2), P.hexc("#5E4450")), px(4), px(9 + k * 9))
    P.over(c, rk, px(RACK_X - RACK_W / 2), px(CORR_Y - RACK_H))
    for k in range(3):
        P.over(c, P.canvas(px(14), px(5), P.hexc(["#5D6FA8", "#E8E2DA", "#B85C6A"][k])), px(RACK_X - 28 + k * 20), px(CORR_Y - RACK_H - 5))
    # lantai lorong (ubin)
    for k in range(px(CORR_X0), W, px(40)):
        c[px(CORR_Y) + px(3):px(CORR_Y) + px(16), k:k + 2, :3] *= 0.9
    # plafon gelap tipis + lampu
    P.over(c, P.panel(W, px(26), "#8E7A8E", "#B7A2AE", seed=90), 0, 0)
    for x in range(200, A_W, 300):
        P.over(c, P.canvas(px(30), px(6), P.hexc("#FFF4DC")), px(x), px(26))
        P.glow(c, px(x + 15), px(34), px(70), "#FFF1D0", 0.3)
    P.vignette(c, 0.25, "#4A3550")
    return c


# ================================================================ BAGIAN B (kamar, malam)

DESK_Y = 236          # permukaan meja panjang (logis)
DESK_X0, DESK_X1 = 1860, 2215
BED_X0, BED_X1, BED_Y = 1676, 1820, 254
SHELF_X0, SHELF_X1, SHELF_Y = 1700, 1800, 206


def part_b():
    W, H = px(B_W), px(360)
    ox = 1600
    c = P.canvas(W, H)
    wall = P.panel(W, H, "#5B5689", "#3E3A66", seed=101, tex=0.05)
    P.over(c, wall)
    # jendela malam di atas meja
    win = P.window(px(150), px(110), [(0, "#1E2250"), (0.6, "#3A3F7A"), (1, "#5B4E86")], frame="#C9BED8",
                   seed=102, night=True, panes=2, sill="#A99CBF")
    P.over(c, win, px(1945 - ox), px(70))
    P.glow(c, px(2020 - ox), px(130), px(220), "#AFC0FF", 0.18)
    # lampu belajar teman sekamar: pendar hangat besar
    P.glow(c, px(2185 - ox), px(205), px(190), "#FFC97A", 0.45, 1.6)
    # pintu kamar (kiri)
    dr = P.panel(px(60), px(120), "#8E6E78", "#6A5066", seed=103, edge="#CBB0BE")
    P.over(c, dr, px(1612 - ox), px(B_FLOOR - 120))
    P.over(c, P.canvas(px(5), px(5), P.hexc("#F3D9A8")), px(1662 - ox), px(B_FLOOR - 62))
    # rak dinding di atas kasur (pijakan)
    sh = P.panel(px(SHELF_X1 - SHELF_X0), px(8), "#C4A090", "#8E6A68", seed=104, edge="#FFE0C4")
    P.over(c, sh, px(SHELF_X0 - ox), px(SHELF_Y))
    for x in (SHELF_X0 + 8, SHELF_X1 - 14):
        P.over(c, P.canvas(px(6), px(12), P.hexc("#6A5066")), px(x - ox), px(SHELF_Y + 8))
    # kasur Adwa
    frame = P.panel(px(BED_X1 - BED_X0), px(B_FLOOR - BED_Y), "#8C6E7E", "#5E4A66", seed=105)
    P.over(c, frame, px(BED_X0 - ox), px(BED_Y))
    mat = P.panel(px(BED_X1 - BED_X0 - 6), px(12), "#E9E2F0", "#B9B0D0", seed=106, edge="#FFFFFF")
    P.over(c, mat, px(BED_X0 + 3 - ox), px(BED_Y - 8))
    pil = P.panel(px(30), px(10), "#FFF6EA", "#E0D4E0", seed=107)
    P.over(c, pil, px(BED_X0 + 8 - ox), px(BED_Y - 16))
    blanket = P.panel(px(80), px(14), "#7FA0D0", "#5C78AA", seed=108, edge="#B9CCEE")
    P.over(c, blanket, px(BED_X1 - 86 - ox), px(BED_Y - 9))
    head = P.panel(px(8), px(46), "#8C6E7E", "#5E4A66", seed=109, edge="#C9AEBE")
    P.over(c, head, px(BED_X0 - ox), px(BED_Y - 40))
    # meja panjang bersama (kiri: Adwa, kanan: teman sekamar)
    top = P.panel(px(DESK_X1 - DESK_X0), px(9), "#D6AE8C", "#A07A66", seed=110, edge="#FFE3C4")
    P.over(c, top, px(DESK_X0 - ox), px(DESK_Y))
    for x in (DESK_X0 + 4, (DESK_X0 + DESK_X1) // 2 - 4, DESK_X1 - 12):
        P.over(c, P.panel(px(8), px(B_FLOOR - DESK_Y - 9), "#8E6E68", "#5E4A5E", seed=x), px(x - ox), px(DESK_Y + 9))
    drawer = P.panel(px(60), px(30), "#B48E7A", "#8E6E68", seed=111, edge="#E9C8AE")
    P.over(c, drawer, px(DESK_X1 - 74 - ox), px(DESK_Y + 9))
    # sisi teman sekamar: lampu, laptop menyala, tumpukan buku
    def lamp(d, s):
        d.line([(px(10) * s, px(54) * s), (px(10) * s, px(20) * s), (px(26) * s, px(8) * s)], fill=(70, 60, 80, 255), width=int(px(3) * s))
        d.polygon([(px(18) * s, px(2) * s), (px(40) * s, px(10) * s), (px(30) * s, px(22) * s)], fill=(250, 214, 120, 255))
        d.ellipse((px(2) * s, px(50) * s, px(20) * s, px(56) * s), fill=(70, 60, 80, 255))
    P.over(c, P.pil(px(44), px(58), lamp), px(2170 - ox), px(DESK_Y - 56))
    lap = P.canvas(px(40), px(26), P.hexc("#3A3550"))
    lap[px(2):px(24), px(2):px(38), :3] = P.hexc("#BFD8FF")[:3]
    P.over(c, lap, px(2110 - ox), px(DESK_Y - 27))
    P.over(c, P.canvas(px(50), px(3), P.hexc("#3A3550")), px(2105 - ox), px(DESK_Y - 2))
    P.glow(c, px(2130 - ox), px(DESK_Y - 14), px(50), "#BFD8FF", 0.3)
    for k, col in enumerate(["#C46A6A", "#5E7FB0", "#E8C46A"]):
        P.over(c, P.canvas(px(30 - k * 3), px(6), P.hexc(col)), px(2060 - ox), px(DESK_Y - 6 - k * 6))
    # kursi Adwa (pijakan ke meja) & kursi teman sekamar
    for (cx, seed) in [(1905, 120), (2150, 121)]:
        seat = P.panel(px(34), px(6), "#9E7A86", "#6E5468", seed=seed, edge="#D9B8C4")
        P.over(c, seat, px(cx - 17 - ox), px(268))
        P.over(c, P.panel(px(5), px(32), "#7E5E70", "#5A4460", seed=seed + 1), px(cx - 15 - ox), px(268))
        P.over(c, P.panel(px(5), px(32), "#7E5E70", "#5A4460", seed=seed + 2), px(cx + 10 - ox), px(268))
        P.over(c, P.panel(px(5), px(40), "#8E6E80", "#6A5068", seed=seed + 3), px(cx - 17 - ox), px(228))
    # sisi Adwa: kosong (tempat menata barang)
    # lampu tali hangat di dinding atas kamar malam (senada warna kamar Adwa)
    for k in range(15):
        lx = 36 + k * 42
        ly = 44 + 8 * np.sin(k * 0.85)
        P.glow(c, px(lx), px(ly), px(12), "#FFE28A", 0.65, 1.3)
    def fairy_wire(d, s):
        pts = [(px(36 + k * 42) * s, px(44 + 8 * np.sin(k * 0.85)) * s) for k in range(15)]
        d.line(pts, fill=(140, 134, 180, 140), width=max(1, int(px(1) * s)))
        for p0 in pts:
            d.ellipse((p0[0] - px(2.5) * s, p0[1] - px(2.5) * s, p0[0] + px(2.5) * s, p0[1] + px(2.5) * s), fill=(255, 232, 150, 230))
    P.over(c, P.pil(px(B_W), px(80), fairy_wire), 0, 0)
    # karpet & poster
    rug = P.panel(px(150), px(10), "#C98A8A", "#9E6670", seed=112, edge="#F2B8B0")
    P.over(c, rug, px(1830 - ox), px(B_FLOOR - 4))
    post = P.panel(px(40), px(54), "#E8D9C4", "#CDB9A4", seed=113, edge="#FFFFFF")
    P.over(c, post, px(2085 - ox), px(80))
    P.over(c, P.canvas(px(26), px(26), P.hexc("#8FB5D8")), px(2092 - ox), px(88))
    # lantai kayu
    fl = P.panel(W, H - px(B_FLOOR), "#8C6E72", "#4E3E58", seed=114, edge="#C9A9A6")
    for k in range(0, W, px(48)):
        fl[:, k:k + 2, :3] *= 0.85
    P.over(c, fl, 0, px(B_FLOOR))
    P.vignette(c, 0.45, "#141030")
    return c


# ================================================================ properti kamar

def props():
    from PIL import Image, ImageDraw, ImageFilter
    EDGE = (255, 226, 170, 255)

    def save(im, name):
        im.save(os.path.join(OUT, name + ".png"))
        print("tulis", name, im.size)

    # koper terbuka di lantai
    im = Image.new("RGBA", (130, 70), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((4, 34, 126, 68), 8, fill=(92, 112, 168))
    d.rounded_rectangle((10, 38, 120, 60), 6, fill=(60, 74, 120))
    d.polygon([(8, 36), (30, 2), (128, 2), (122, 36)], fill=(120, 142, 196))
    d.polygon([(8, 36), (30, 2), (128, 2), (122, 36)], outline=EDGE, width=2)
    d.rounded_rectangle((4, 34, 126, 68), 8, outline=EDGE, width=2)
    d.rectangle((20, 44, 50, 54), fill=(240, 232, 220))
    d.rectangle((60, 42, 100, 56), fill=(200, 150, 160))
    save(im, "suitcase_open")
    # foto keluarga (bingkai) — tanpa wajah: siluet kecil
    im = Image.new("RGBA", (56, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((2, 2, 54, 62), 4, fill=(196, 150, 110), outline=EDGE, width=2)
    d.rectangle((9, 9, 47, 55), fill=(255, 226, 190))
    for (x, h) in [(16, 30), (28, 38), (40, 26)]:
        d.ellipse((x - 5, 55 - h - 10, x + 5, 55 - h), fill=(110, 90, 120))
        d.rounded_rectangle((x - 6, 55 - h, x + 6, 55), 4, fill=(110, 90, 120))
    save(im, "photo_frame")
    # buku catatan Adwa
    im = Image.new("RGBA", (56, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(2, 34), (8, 4), (54, 6), (50, 38)], fill=(240, 196, 90))
    d.polygon([(8, 4), (14, 4), (10, 36), (4, 35)], fill=(200, 140, 60))
    d.polygon([(2, 34), (8, 4), (54, 6), (50, 38)], outline=EDGE, width=2)
    d.line([(20, 16), (44, 17)], fill=(120, 80, 60), width=2)
    save(im, "notebook")
    # cangkir kopi
    im = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((4, 10, 32, 42), 6, fill=(246, 240, 232))
    d.arc((24, 16, 42, 34), -90, 90, fill=(246, 240, 232), width=5)
    d.ellipse((6, 8, 30, 16), fill=(120, 80, 60))
    d.rounded_rectangle((4, 10, 32, 42), 6, outline=EDGE, width=2)
    d.rectangle((10, 24, 26, 30), fill=(255, 210, 63))
    save(im, "mug")


def main():
    os.makedirs(OUT, exist_ok=True)
    P.save(part_a(), os.path.join(OUT, "dorm_a.png"))
    print("tulis dorm_a")
    P.save(part_b(), os.path.join(OUT, "dorm_b.png"))
    print("tulis dorm_b")
    props()


if __name__ == "__main__":
    main()


# ================================================================ kamar TB2 untuk K2–K3 (DeskNight, Calendar, Packing)
# Mengganti wilayah kamar (x 1000–1640) dari art/bg/dorm_bg.png; perabot tetap node terpisah di scene.
# Tata letak lama: plafon 0–97 · lis 97–111 · dinding 111–286 · plint 286–301 · lantai 301–360.
# Jendela (293,143) 67x65 berkaca transparan (langit shader terlihat) · poster (112,150) · rak buku (500,168).

def old_room(night):
    K4 = 4
    W, H = 640 * K4, 360 * K4

    def q(v):
        return int(round(v * K4))
    c = P.canvas(W, H)
    if night:
        wall = P.panel(W, q(175), "#5B5689", "#433F6E", seed=201, tex=0.045)
        ceil = P.panel(W, q(97), "#2A2850", "#3A3864", seed=202)
        floor = P.panel(W, q(59), "#6E5C78", "#3A3052", seed=203, edge="#9C88A8")
        base = P.panel(W, q(15), "#4A4270", "#3A345E", seed=204, edge="#7E74A8")
        warm, cool = "#FFC97A", "#AFC0FF"
    else:
        wall = P.panel(W, q(175), "#D9C2BE", "#BFA2A6", seed=211, tex=0.04)
        ceil = P.panel(W, q(97), "#9E8CA6", "#B8A4B6", seed=212)
        floor = P.panel(W, q(59), "#9E8088", "#6E5664", seed=213, edge="#D9BCB4")
        base = P.panel(W, q(15), "#A88A8C", "#8E7280", seed=214, edge="#E2C8C0")
        warm, cool = "#FFD9A8", "#FFF0D0"
    P.over(c, ceil, 0, 0)
    P.over(c, P.panel(W, q(14), "#8E7A9A" if not night else "#3E3A6A", "#A890AE" if not night else "#2E2C56", seed=205), 0, q(97))
    P.over(c, wall, 0, q(111))
    P.over(c, base, 0, q(286))
    for k in range(0, W, q(48)):
        floor[:, k:k + K4, :3] *= 0.86
    P.over(c, floor, 0, q(301))
    # lampu plafon
    P.over(c, P.canvas(q(40), q(6), P.hexc("#FFF4DC")), q(300), q(97))
    P.glow(c, q(320), q(115), q(200), warm, 0.28 if night else 0.18)
    # jendela: kusen lukis, kaca dibiarkan transparan
    wx, wy, ww, wh = 293, 143, 67, 65
    frame = P.panel(q(ww + 8), q(wh + 8), "#E9DCE8", "#B9A8C4", seed=206, edge="#FFFFFF")
    P.over(c, frame, q(wx - 4), q(wy - 4))
    for (px0, py0, pw, ph) in [(wx + 3, wy + 3, 28, 28), (wx + 36, wy + 3, 28, 28), (wx + 3, wy + 34, 28, 28), (wx + 36, wy + 34, 28, 28)]:
        c[q(py0):q(py0 + ph), q(px0):q(px0 + pw)] = 0.0
    P.over(c, P.panel(q(ww + 16), q(6), "#D9C8DC", "#A898B8", seed=207, edge="#FFFFFF"), q(wx - 8), q(wy + wh + 3))
    # tirai
    for side in (-1, 1):
        cx = wx - 14 if side < 0 else wx + ww + 2
        cur = P.panel(q(14), q(wh + 16), "#E8A8A8" if not night else "#8E6E9A", "#C98A90" if not night else "#6A5080", seed=208 + side)
        P.over(c, cur, q(cx), q(wy - 8))
    P.glow(c, q(wx + ww / 2), q(wy + wh / 2), q(140), cool, 0.25)
    # tanaman kecil di ambang jendela
    def plant(d, s):
        d.polygon([(4 * s, 14 * s), (16 * s, 14 * s), (14 * s, 24 * s), (6 * s, 24 * s)], fill=(200, 120, 90, 255))
        for (x, y, r) in [(10, 8, 6), (5, 10, 4), (15, 10, 4)]:
            d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=(110, 160, 110, 255))
    P.over(c, P.pil(q(20), q(24), lambda d, s: plant(d, s * K4)), q(wx + 50), q(wy + wh - 18))
    # poster (lukisan langit kecil)
    post = P.panel(q(39), q(47), "#F4E9DA", "#E2D2C0", seed=209, edge="#FFFFFF")
    P.over(post, P.panel(q(31), q(28), "#9FB8E0", "#F2C6C2", seed=210), q(4), q(4))
    P.over(c, post, q(112), q(150))
    # rak buku
    P.over(c, P.panel(q(81), q(5), "#C4A090", "#8E6A68", seed=215, edge="#FFE0C4"), q(500), q(168))
    for k, col in enumerate(["#C46A6A", "#5E7FB0", "#E8C46A", "#7EA88A", "#B88AC0"]):
        hh = 14 + (k * 5) % 6
        P.over(c, P.canvas(q(6), q(hh), P.hexc(col)), q(506 + k * 8), q(168 - hh))
    # lampu tali kecil di dinding
    for k in range(14):
        x = 40 + k * 40
        y = 122 + 6 * np.sin(k * 0.9)
        P.glow(c, q(x), q(y), q(10), "#FFE08A", 0.8 if night else 0.35, 1.2)
    P.vignette(c, 0.35 if night else 0.2, "#141030" if night else "#6A5470")
    full = P.canvas(1640 * K4, H)
    P.over(full, c, 1000 * K4, 0)
    return full


def old_rooms():
    for pal, night in [(1, False), (3, True)]:
        out = os.path.join(ROOT, "art", "painted", "pal%d" % pal, "dorm_bg.png")
        P.save(old_room(night), out)
        print("tulis", out)
