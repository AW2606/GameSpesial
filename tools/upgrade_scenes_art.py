"""Upgrade 2D watercolor art assets for Takdir yang Tak Menyapa:
1. art/painted/k3/rumah_gadang_far.png  (2560x800, seamless-X Minangkabau Rumah Gadang village backdrop)
2. art/painted/pal3/dorm_bg.png & pal1/dorm_bg.png & k1/dorm_b.png (richer cozy dorm room interiors)
3. art/painted/pal3/new_room_bg.png & pal0/new_room_bg.png (richer cozy new room interiors, preserving window alpha)
4. art/painted/pal1/hall_bg.png (upgraded auditorium & LDOP 7.0 rehearsal stage hall, preserving sky window alpha)
"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def soft_noise(shape, seed=42, sigma=6.0, amp=1.0):
    rng = np.random.default_rng(seed)
    n = rng.normal(0.0, amp, shape).astype(np.float32)
    img = Image.fromarray(np.clip(n * 30.0 + 128.0, 0, 255).astype(np.uint8), "L")
    img = img.filter(ImageFilter.GaussianBlur(radius=sigma))
    return (np.asarray(img, dtype=np.float32) - 128.0) / 30.0


def build_rumah_gadang_far():
    W, H = 2560, 800
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas, "RGBA")

    # Distant misty Bukit Barisan mountain ridge (seamless X)
    pts_far = [(0, H)]
    for x in range(0, W + 1, 16):
        t = x / W * math.tau
        y = 320 - 65 * math.sin(t * 2 + 0.4) - 34 * math.cos(t * 3 - 0.8) - 18 * math.sin(t * 5)
        pts_far.append((x, int(y)))
    pts_far.append((W, H))
    d.polygon(pts_far, fill=(166, 152, 186, 175))

    # Mid hills & lush Minang valley trees
    pts_mid = [(0, H)]
    for x in range(0, W + 1, 16):
        t = x / W * math.tau
        y = 445 - 32 * math.sin(t * 3 + 1.2) - 20 * math.cos(t * 5)
        pts_mid.append((x, int(y)))
    pts_mid.append((W, H))
    d.polygon(pts_mid, fill=(138, 126, 164, 215))

    # Draw Minangkabau Rumah Gadang cluster (repeated cleanly at wrapped X offsets)
    def draw_rumah_gadang(cx, base_y, scale=1.0, glow=True):
        s = scale
        bw = int(380 * s)
        bh = int(120 * s)
        x0, x1 = cx - bw // 2, cx + bw // 2
        y_floor = base_y
        y_wall_top = y_floor - bh

        # Wooden stilts
        stilt_col = (88, 72, 108, 235)
        for sx in range(x0 + int(24 * s), x1 - int(18 * s), int(58 * s)):
            d.rectangle([sx - int(5 * s), y_floor, sx + int(5 * s), y_floor + int(42 * s)], fill=stilt_col)

        # Carved wooden body (anjung ends slightly wider at top)
        body_poly = [
            (x0 - int(14 * s), y_wall_top),
            (x1 + int(14 * s), y_wall_top),
            (x1, y_floor),
            (x0, y_floor),
        ]
        d.polygon(body_poly, fill=(116, 94, 134, 240), outline=(86, 68, 104, 230))
        # Subtle carved trim frieze
        d.rectangle([x0 + int(6 * s), y_wall_top + int(14 * s), x1 - int(6 * s), y_wall_top + int(22 * s)], fill=(214, 174, 118, 150))

        # Warm glowing windows across facade
        if glow:
            win_w, win_h = int(28 * s), int(38 * s)
            for wi in range(5):
                wx = x0 + int((42 + wi * 70) * s)
                wy = y_wall_top + int(42 * s)
                d.rectangle([wx - win_w // 2, wy, wx + win_w // 2, wy + win_h], fill=(255, 218, 132, 225), outline=(90, 70, 106, 220))
                d.line([wx, wy, wx, wy + win_h], fill=(120, 92, 118, 190), width=max(1, int(2 * s)))
                d.line([wx - win_w // 2, wy + win_h // 2, wx + win_w // 2, wy + win_h // 2], fill=(120, 92, 118, 190), width=max(1, int(2 * s)))

        # Iconic multi-peak sweeping Gonjong roof!
        roof_col = (74, 62, 102, 248)
        roof_hi = (128, 108, 148, 180)
        peaks = [
            (x0 - int(52 * s), y_wall_top - int(145 * s)),
            (x0 + int(56 * s), y_wall_top - int(105 * s)),
            (cx, y_wall_top - int(132 * s)),
            (x1 - int(56 * s), y_wall_top - int(105 * s)),
            (x1 + int(52 * s), y_wall_top - int(145 * s)),
        ]
        # Connect smooth sweeping concave catenary roof curve between peaks
        roof_top = []
        for idx in range(len(peaks) - 1):
            px0, py0 = peaks[idx]
            px1, py1 = peaks[idx + 1]
            sag = int(52 * s)
            for k in range(16):
                u = k / 15.0
                rx = px0 + (px1 - px0) * u
                # sharp horn curve dipping deeply in the middle
                dip = math.sin(u * math.pi) * sag
                ry = py0 + (py1 - py0) * u + dip
                roof_top.append((rx, ry))
        eave_pts = [
            (x1 + int(34 * s), y_wall_top + int(12 * s)),
            (cx, y_wall_top - int(4 * s)),
            (x0 - int(34 * s), y_wall_top + int(12 * s)),
        ]
        d.polygon(roof_top + eave_pts, fill=roof_col)
        # Delicate silver-gold highlight along curved ridge & gonjong tips
        d.line(roof_top, fill=roof_hi, width=max(2, int(4 * s)))
        for px, py in peaks:
            d.polygon([(px - int(5 * s), py + int(18 * s)), (px, py - int(10 * s)), (px + int(5 * s), py + int(18 * s))], fill=(214, 184, 134, 190))

    def draw_rangkiang(cx, base_y, scale=0.85):
        s = scale
        d.rectangle([cx - int(28 * s), base_y - int(52 * s), cx + int(28 * s), base_y], fill=(122, 98, 136, 235))
        d.rectangle([cx - int(22 * s), base_y, cx - int(14 * s), base_y + int(32 * s)], fill=(90, 74, 108, 230))
        d.rectangle([cx + int(14 * s), base_y, cx + int(22 * s), base_y + int(32 * s)], fill=(90, 74, 108, 230))
        pts = [
            (cx - int(48 * s), base_y - int(112 * s)),
            (cx - int(18 * s), base_y - int(78 * s)),
            (cx, base_y - int(74 * s)),
            (cx + int(18 * s), base_y - int(78 * s)),
            (cx + int(48 * s), base_y - int(112 * s)),
            (cx + int(34 * s), base_y - int(46 * s)),
            (cx - int(34 * s), base_y - int(46 * s)),
        ]
        d.polygon(pts, fill=(78, 66, 106, 245))

    def draw_palm(bx, by, h=190, tilt=18):
        pts = []
        for k in range(10):
            u = k / 9.0
            pts.append((bx + tilt * (u ** 1.4), by - h * u))
        d.line(pts, fill=(96, 84, 122, 220), width=7)
        tx, ty = pts[-1]
        for ang in [-2.6, -2.0, -1.2, -0.4, 0.3, 0.9]:
            fx = tx + math.cos(ang) * 58
            fy = ty + math.sin(ang) * 42 + 16
            d.line([(tx, ty), (tx + (fx - tx) * 0.5, ty + (fy - ty) * 0.35), (fx, fy)], fill=(102, 94, 132, 210), width=5)

    # Village composition repeated seamlessly across X
    for off in [0, W]:
        draw_rumah_gadang(360 + off, 670, 0.92, True)
        draw_rangkiang(640 + off, 678, 0.85)
        draw_palm(740 + off, 695, 210, 26)
        draw_palm(100 + off, 700, 185, -22)
        draw_rumah_gadang(1190 + off, 665, 1.05, True)
        draw_rangkiang(1490 + off, 678, 0.90)
        draw_palm(1610 + off, 700, 220, 22)
        draw_rumah_gadang(2020 + off, 675, 0.88, True)
        draw_palm(2320 + off, 695, 195, -24)

    # Soft tree canopy border along bottom
    rng = random.Random(103)
    for i in range(44):
        cx = int(i * (W / 44.0))
        cy = 720 + rng.randint(-14, 18)
        r = rng.randint(46, 74)
        for ox in [0, -W, W]:
            d.ellipse([cx + ox - r, cy - r, cx + ox + r, cy + r], fill=(106, 98, 136, 215))

    # Gentle watercolor haze blur + organic noise
    canvas = canvas.filter(ImageFilter.GaussianBlur(radius=0.8))
    arr = np.asarray(canvas, dtype=np.float32)
    n = soft_noise((H, W), seed=71, sigma=7.0, amp=4.5)
    for c in range(3):
        arr[:, :, c] = np.clip(arr[:, :, c] + n, 0, 255)
    out = Image.fromarray(arr.astype(np.uint8), "RGBA")
    os.makedirs(os.path.join(ROOT, "art", "painted", "k3"), exist_ok=True)
    out.save(os.path.join(ROOT, "art", "painted", "k3", "rumah_gadang_far.png"))
    print("Saved art/painted/k3/rumah_gadang_far.png")


def _paint_shelf_and_decor(d, x0, y0, w, is_night=True, seed=1):
    rng = random.Random(seed)
    shelf_col = (108, 86, 120, 225) if is_night else (138, 108, 126, 225)
    # Floating wooden shelf
    d.rounded_rectangle([x0, y0, x0 + w, y0 + 18], radius=4, fill=shelf_col)
    d.rectangle([x0 + 22, y0 + 18, x0 + 34, y0 + 38], fill=shelf_col)
    d.rectangle([x0 + w - 34, y0 + 18, x0 + w - 22, y0 + 38], fill=shelf_col)
    # Books stacked nicely
    book_cols = [
        (225, 186, 114, 230), (168, 146, 198, 230), (218, 152, 166, 230),
        (146, 188, 168, 230), (242, 212, 136, 230),
    ]
    bx = x0 + 22
    for i in range(6):
        bw = rng.randint(20, 28)
        bh = rng.randint(56, 78)
        d.rounded_rectangle([bx, y0 - bh, bx + bw, y0], radius=3, fill=book_cols[i % len(book_cols)])
        bx += bw + 4
    # Small ceramic pot with lush leaves
    px = x0 + w - 68
    d.polygon([(px - 18, y0 - 38), (px + 18, y0 - 38), (px + 13, y0), (px - 13, y0)], fill=(230, 196, 142, 235))
    for ang, ln in [(-2.2, 42), (-1.6, 52), (-1.1, 44), (-0.6, 36)]:
        lx, ly = px + math.cos(ang) * ln, y0 - 38 + math.sin(ang) * ln
        d.line([(px, y0 - 38), (lx, ly)], fill=(122, 164, 128, 225), width=6)
        d.ellipse([lx - 10, ly - 10, lx + 10, ly + 10], fill=(134, 176, 136, 220))


def _paint_polaroid_string(d, x0, x1, y_top, is_night=True):
    pts = []
    for k in range(13):
        u = k / 12.0
        pts.append((x0 + (x1 - x0) * u, y_top + math.sin(u * math.pi) * 44))
    d.line(pts, fill=(140, 124, 162, 170), width=3)
    for k in range(1, 5):
        idx = k * 2 + 1
        px, py = pts[idx]
        ang_shift = (-1 if k % 2 == 0 else 1) * 5
        d.rounded_rectangle([px - 28, py + 4, px + 28, py + 72], radius=3, fill=(248, 240, 224, 228), outline=(188, 174, 158, 180))
        inner_col = (146, 136, 176, 215) if is_night else (178, 166, 196, 215)
        d.rectangle([px - 22, py + 12, px + 22, py + 52], fill=inner_col)
        # tiny gold dot clip
        d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(246, 206, 98, 235))


def _paint_fairy_lights(d, x0, x1, y_base):
    pts = []
    for k in range(25):
        u = k / 24.0
        sag = abs(math.sin(u * math.pi * 3.0)) * 38.0
        pts.append((x0 + (x1 - x0) * u, y_base + sag))
    d.line(pts, fill=(116, 102, 144, 140), width=3)
    for k in range(1, 24, 2):
        bx, by = pts[k]
        d.ellipse([bx - 22, by - 16, bx + 22, by + 28], fill=(255, 224, 130, 52))
        d.ellipse([bx - 8, by - 4, bx + 8, by + 12], fill=(255, 238, 174, 210))


def _paint_curtains(d, wx0, wy0, wx1, wy1, is_night=True):
    col = (128, 114, 162, 225) if is_night else (168, 152, 188, 215)
    fold = (96, 86, 132, 160) if is_night else (138, 122, 160, 150)
    # Rod above window
    d.rounded_rectangle([wx0 - 95, wy0 - 36, wx1 + 95, wy0 - 22], radius=6, fill=(112, 92, 124, 230))
    # Left panel outside [wx0 - 82 .. wx0]
    d.polygon([(wx0 - 82, wy0 - 22), (wx0 - 4, wy0 - 22), (wx0 - 18, wy0 + (wy1 - wy0) * 0.5), (wx0 - 6, wy1 + 40), (wx0 - 84, wy1 + 40)], fill=col)
    d.line([(wx0 - 52, wy0 - 20), (wx0 - 46, wy1 + 36)], fill=fold, width=4)
    # Right panel outside [wx1 .. wx1 + 82]
    d.polygon([(wx1 + 4, wy0 - 22), (wx1 + 82, wy0 - 22), (wx1 + 84, wy1 + 40), (wx1 + 6, wy1 + 40), (wx1 + 18, wy0 + (wy1 - wy0) * 0.5)], fill=col)
    d.line([(wx1 + 48, wy0 - 20), (wx1 + 44, wy1 + 36)], fill=fold, width=4)


def upgrade_rooms():
    # --- 1. new_room_bg (pal3 night & pal0 dawn) preserving transparent window alpha!
    for pal in ["pal3", "pal0"]:
        path = os.path.join(ROOT, "art", "painted", pal, "new_room_bg.png")
        base = Image.open(path).convert("RGBA")
        orig_alpha = np.asarray(base)[:, :, 3].copy()
        is_night = (pal == "pal3")
        overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay, "RGBA")

        # Soft pastel dado rail & warm wall trim
        trim_col = (118, 106, 148, 140) if is_night else (164, 142, 168, 140)
        d.rectangle([0, 960, 2560, 976], fill=trim_col)
        # Woven rug on floor
        d.rounded_rectangle([740, 1228, 1780, 1344], radius=18, fill=(138, 122, 164, 155) if is_night else (188, 164, 178, 155), outline=(228, 196, 132, 130), width=4)

        _paint_fairy_lights(d, 220, 2340, 160)
        _paint_polaroid_string(d, 260, 980, 500, is_night)
        _paint_shelf_and_decor(d, 520, 740, 540, is_night, seed=31)
        # Small round wall clock
        cx, cy = 1220, 540
        d.ellipse([cx - 56, cy - 56, cx + 56, cy + 56], fill=(242, 232, 212, 225), outline=(126, 108, 148, 220), width=6)
        d.line([(cx, cy), (cx, cy - 32)], fill=(90, 78, 114, 230), width=5)
        d.line([(cx, cy), (cx + 24, cy + 12)], fill=(90, 78, 114, 230), width=4)

        # Flanking curtains outside window cutout (1568..1811, 784..995)
        _paint_curtains(d, 1568, 784, 1811, 995, is_night)

        # Corner floor fern/plant right of desk
        d.polygon([(2080, 1060), (2180, 1060), (2164, 1200), (2096, 1200)], fill=(196, 156, 126, 230))
        for ang, ln in [(-2.3, 110), (-1.8, 135), (-1.3, 125), (-0.8, 95)]:
            lx, ly = 2130 + math.cos(ang) * ln, 1060 + math.sin(ang) * ln
            d.line([(2130, 1060), (lx, ly)], fill=(104, 146, 114, 225), width=8)
            d.ellipse([lx - 18, ly - 14, lx + 18, ly + 14], fill=(116, 160, 124, 220))

        overlay = overlay.filter(ImageFilter.GaussianBlur(radius=0.6))
        merged = Image.alpha_composite(base, overlay)
        arr = np.asarray(merged, dtype=np.uint8).copy()
        # Restore exact window transparency!
        arr[:, :, 3] = orig_alpha
        Image.fromarray(arr, "RGBA").save(path)
        print("Upgraded", path)

    # --- 2. dorm_bg (pal3 & pal1): room right half x=4000..6560, preserving window cutout 5184..5427, 584..819!
    for pal in ["pal3", "pal1"]:
        path = os.path.join(ROOT, "art", "painted", pal, "dorm_bg.png")
        base = Image.open(path).convert("RGBA")
        orig_alpha = np.asarray(base)[:, :, 3].copy()
        is_night = (pal == "pal3")
        overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay, "RGBA")

        _paint_fairy_lights(d, 4160, 6400, 155)
        _paint_polaroid_string(d, 4180, 4880, 440, is_night)
        _paint_shelf_and_decor(d, 5660, 560, 580, is_night, seed=55)
        # Warm cork pinboard left of window
        d.rounded_rectangle([4220, 620, 4660, 880], radius=8, fill=(182, 146, 118, 220), outline=(124, 96, 86, 220), width=6)
        for sx, sy, col in [(4260, 650, (252, 226, 128, 235)), (4370, 665, (238, 198, 212, 235)), (4490, 655, (196, 224, 212, 235)), (4320, 760, (252, 226, 128, 235))]:
            d.rectangle([sx, sy, sx + 82, sy + 72], fill=col)

        _paint_curtains(d, 5184, 584, 5427, 819, is_night)
        # Cozy dorm rug
        d.rounded_rectangle([4600, 1224, 5940, 1344], radius=16, fill=(138, 124, 168, 145) if is_night else (172, 152, 182, 145), outline=(232, 198, 128, 120), width=4)

        overlay = overlay.filter(ImageFilter.GaussianBlur(radius=0.6))
        merged = Image.alpha_composite(base, overlay)
        arr = np.asarray(merged, dtype=np.uint8).copy()
        arr[:, :, 3] = orig_alpha
        Image.fromarray(arr, "RGBA").save(path)
        print("Upgraded", path)

    # --- 3. K1 dorm_b.png (1280x720 room B in Dorm.gd)
    k1_path = os.path.join(ROOT, "art", "painted", "k1", "dorm_b.png")
    base_k1 = Image.open(k1_path).convert("RGBA")
    ov_k1 = Image.new("RGBA", base_k1.size, (0, 0, 0, 0))
    dk1 = ImageDraw.Draw(ov_k1, "RGBA")
    # Warm fairy lights along top (scaled 0.5x relative to 4x)
    pts = []
    for k in range(25):
        u = k / 24.0
        pts.append((80 + 1120 * u, 68 + abs(math.sin(u * math.pi * 3.0)) * 20.0))
    dk1.line(pts, fill=(116, 102, 144, 140), width=2)
    for k in range(1, 24, 2):
        bx, by = pts[k]
        dk1.ellipse([bx - 12, by - 9, bx + 12, by + 15], fill=(255, 224, 130, 56))
        dk1.ellipse([bx - 4, by - 2, bx + 4, by + 6], fill=(255, 240, 178, 215))
    # Polaroid string on left wall above bed (x = 180..410)
    for k in range(3):
        px, py = 200 + k * 74, 210 + int(math.sin(k * 1.1) * 8)
        dk1.rounded_rectangle([px - 16, py, px + 16, py + 38], radius=2, fill=(248, 240, 224, 225))
        dk1.rectangle([px - 12, py + 5, px + 12, py + 26], fill=(154, 142, 180, 215))
        dk1.ellipse([px - 3, py - 3, px + 3, py + 3], fill=(246, 206, 98, 235))
    # Small round wall clock between shelf & window (x = 560, y = 220)
    dk1.ellipse([534, 194, 586, 246], fill=(242, 232, 212, 225), outline=(126, 108, 148, 220), width=3)
    dk1.line([(560, 220), (560, 204)], fill=(90, 78, 114, 230), width=3)
    dk1.line([(560, 220), (572, 226)], fill=(90, 78, 114, 230), width=2)
    # Wall shelf + books cleanly to the RIGHT of the window (x = 1042..1230, window is ~680..1010)
    dk1.rounded_rectangle([1042, 250, 1228, 260], radius=3, fill=(118, 94, 128, 220))
    for i, col in enumerate([(225, 186, 114, 230), (168, 146, 198, 230), (218, 152, 166, 230), (146, 188, 168, 230)]):
        dk1.rounded_rectangle([1058 + i * 24, 214 + (i % 2) * 8, 1076 + i * 24, 250], radius=2, fill=col)
    # Cozy woven floor rug
    dk1.rounded_rectangle([320, 616, 940, 676], radius=10, fill=(144, 130, 174, 140), outline=(232, 198, 128, 115), width=2)
    ov_k1 = ov_k1.filter(ImageFilter.GaussianBlur(radius=0.5))
    Image.alpha_composite(base_k1, ov_k1).save(k1_path)
    print("Upgraded", k1_path)


def upgrade_hall():
    path = os.path.join(ROOT, "art", "painted", "pal1", "hall_bg.png")
    base = Image.open(path).convert("RGBA")
    orig_alpha = np.asarray(base)[:, :, 3].copy()
    overlay = Image.new("RGBA", base.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay, "RGBA")

    # Warm wooden lower wall acoustic paneling across the hall (y = 870..1200)
    d.rectangle([0, 870, 3840, 1200], fill=(166, 144, 156, 105))
    for px in range(80, 3800, 160):
        d.line([(px, 875), (px, 1196)], fill=(128, 108, 134, 90), width=4)
    d.rectangle([0, 864, 3840, 882], fill=(138, 114, 138, 180))

    # Rich stage curtains framing the raised stage on the right (x=2360..3840)
    curt_col = (118, 96, 146, 210)
    curt_fold = (86, 70, 118, 170)
    # Top valance curtain above stage
    for vx in range(2360, 3840, 180):
        d.chord([vx, -60, vx + 180, 220], 0, 180, fill=curt_col)
    # Left/right stage wing drapes
    d.polygon([(2340, 80), (2490, 80), (2450, 1050), (2340, 1050)], fill=curt_col)
    d.line([(2395, 80), (2390, 1050)], fill=curt_fold, width=6)
    d.polygon([(3690, 80), (3840, 80), (3840, 1050), (3730, 1050)], fill=curt_col)
    d.line([(3770, 80), (3775, 1050)], fill=curt_fold, width=6)

    # Overhead spotlight wash onto stage
    d.polygon([(2760, 0), (2960, 0), (3360, 1050), (2560, 1050)], fill=(255, 240, 188, 34))
    d.polygon([(3280, 0), (3440, 0), (3740, 1050), (3080, 1050)], fill=(255, 240, 188, 28))

    # Festive LDOP 7.0 pennant bunting across ceiling (x = 120 .. 3700)
    pts = []
    for k in range(37):
        u = k / 36.0
        pts.append((120 + 3600 * u, 110 + abs(math.sin(u * math.pi * 4.0)) * 75.0))
    d.line(pts, fill=(116, 104, 142, 160), width=4)
    pen_cols = [(126, 174, 134, 210), (248, 218, 128, 215), (244, 232, 208, 215)]
    for k in range(len(pts) - 1):
        ax, ay = pts[k]
        bx, by = pts[k + 1]
        mx, my = (ax + bx) * 0.5, (ay + by) * 0.5
        d.polygon([(ax + 8, ay + 2), (bx - 8, by + 2), (mx, my + 48)], fill=pen_cols[k % len(pen_cols)])

    # Neat stacked chair silhouettes near left back wall (x = 1100..1580)
    for stack in range(3):
        sx = 1140 + stack * 150
        for row in range(4):
            sy = 1140 - row * 14
            d.rounded_rectangle([sx, sy - 16, sx + 78, sy], radius=4, fill=(102, 92, 128, 185))

    overlay = overlay.filter(ImageFilter.GaussianBlur(radius=0.6))
    merged = Image.alpha_composite(base, overlay)
    arr = np.asarray(merged, dtype=np.uint8).copy()
    arr[:, :, 3] = orig_alpha
    Image.fromarray(arr, "RGBA").save(path)
    print("Upgraded", path)


if __name__ == "__main__":
    build_rumah_gadang_far()
    upgrade_rooms()
    upgrade_hall()
