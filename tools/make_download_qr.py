"""Buat aset ringan halaman download (docs/assets/), kode QR, dan kartu QR cute siap bagikan."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import qrcode

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DOCS_ASSETS = os.path.join(ROOT, "docs", "assets")
BUILD_DIR = os.path.join(ROOT, "build")
DOWNLOAD_URL = "https://aw2606.github.io/GameSpesial/"

SCRATCH_CAMPUS = (
    r"C:\Users\Adhitya Warman\.gemini\antigravity\brain"
    r"\603a3ad9-162b-4a86-be22-543714861994\scratch\mob_campus_branch.png"
)


def _load_font(rel_path: str, size: int) -> ImageFont.FreeTypeFont:
    p = os.path.join(ROOT, rel_path)
    if os.path.exists(p):
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    for fallback in ("arial.ttf", "segoeui.ttf"):
        try:
            return ImageFont.truetype(fallback, size)
        except OSError:
            continue
    return ImageFont.load_default()


def _save_preview(src_candidates: list[str], out_name: str, target_w: int = 800) -> None:
    src = next((p for p in src_candidates if p and os.path.exists(p)), None)
    if not src:
        raise FileNotFoundError(f"Tidak menemukan sumber preview untuk {out_name}: {src_candidates}")
    im = Image.open(src).convert("RGB")
    if im.width > target_w:
        nh = round(im.height * (target_w / im.width))
        im = im.resize((target_w, nh), Image.LANCZOS)
    out_path = os.path.join(DOCS_ASSETS, out_name)
    im.save(out_path, "JPEG", quality=86, optimize=True)
    print("preview:", out_path, im.size, os.path.getsize(out_path))


def _make_qr_image(url: str) -> Image.Image:
    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_H,
        box_size=14,
        border=3,
    )
    qr.add_data(url)
    qr.make(fit=True)
    img = qr.make_image(fill_color="#2B2340", back_color="#FFFFFF").convert("RGB")
    return img.resize((512, 512), Image.NEAREST)


def _draw_kuning_sticker(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int) -> None:
    # Glow lembut + tubuh Kuning bulat menggemaskan
    draw.ellipse((cx - r - 6, cy - r - 4, cx + r + 6, cy + r + 8), fill=(255, 224, 118, 95))
    draw.polygon(
        [(cx - 6, cy - r + 4), (cx + 4, cy - r - 12), (cx + 9, cy - r + 5)],
        fill="#FFD23F",
        outline="#C98A1C",
    )
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), fill="#FFD23F", outline="#C98A1C", width=2)
    draw.ellipse((cx - r + 5, cy - r + 4, cx + r - 9, cy - 2), fill="#FFF2A8")
    # Mata & pipi
    eo = r // 3
    draw.ellipse((cx - eo - 3, cy - 3, cx - eo + 3, cy + 4), fill="#2B2340")
    draw.ellipse((cx + eo - 3, cy - 3, cx + eo + 3, cy + 4), fill="#2B2340")
    draw.ellipse((cx - eo - 1, cy - 2, cx - eo + 1, cy), fill="#FFFFFF")
    draw.ellipse((cx + eo - 1, cy - 2, cx + eo + 1, cy), fill="#FFFFFF")
    draw.ellipse((cx - eo - 7, cy + 4, cx - eo - 1, cy + 8), fill="#F7A7B8")
    draw.ellipse((cx + eo + 1, cy + 4, cx + eo + 7, cy + 8), fill="#F7A7B8")
    draw.arc((cx - 5, cy + 1, cx + 5, cy + 8), 15, 165, fill="#2B2340", width=2)


def _draw_sparkle(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int, fill: str) -> None:
    pts = [
        (cx, cy - r),
        (cx + r * 0.28, cy - r * 0.28),
        (cx + r, cy),
        (cx + r * 0.28, cy + r * 0.28),
        (cx, cy + r),
        (cx - r * 0.28, cy + r * 0.28),
        (cx - r, cy),
        (cx - r * 0.28, cy - r * 0.28),
    ]
    draw.polygon(pts, fill=fill)


def _make_qr_card(qr_img: Image.Image) -> None:
    W, H = 900, 1200
    card = Image.new("RGBA", (W, H), "#FAF1DF")
    bg = ImageDraw.Draw(card)

    # Gradien halus langit senja-krem pastel
    for y in range(H):
        t = y / (H - 1)
        r = int(250 - t * 6)
        g = int(241 - t * 14)
        b = int(223 + t * 15)
        bg.line([(0, y), (W, y)], fill=(r, g, b, 255))

    # Glow kuning pastel di pojok kiri atas & kanan bawah
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((-80, -80, 420, 420), fill=(255, 224, 130, 85))
    gd.ellipse((520, 780, 980, 1240), fill=(247, 198, 214, 75))
    glow = glow.filter(ImageFilter.GaussianBlur(70))
    card.alpha_composite(glow)

    # Kartu jurnal putih-krem utama
    cx0, cy0, cx1, cy1 = 68, 86, W - 68, H - 72
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((cx0, cy0 + 10, cx1, cy1 + 10), radius=36, fill=(75, 58, 92, 42))
    card.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(18)))

    d = ImageDraw.Draw(card)
    d.rounded_rectangle(
        (cx0, cy0, cx1, cy1),
        radius=36,
        fill="#FFFDF7",
        outline="#E6D8B8",
        width=3,
    )

    # Garis buku catatan halus di dalam kartu
    for gy in range(cy0 + 190, cy1 - 70, 42):
        d.line([(cx0 + 34, gy), (cx1 - 34, gy)], fill=(232, 222, 202, 140), width=2)

    # Washi tape kuning pastel miring tipis di puncak kartu
    tape = Image.new("RGBA", (240, 52), (0, 0, 0, 0))
    td = ImageDraw.Draw(tape)
    td.rounded_rectangle((6, 6, 234, 46), radius=6, fill=(249, 224, 126, 220), outline=(232, 198, 92, 190), width=2)
    tape = tape.rotate(-2.2, resample=Image.BICUBIC, expand=True)
    card.alpha_composite(tape, ((W - tape.width) // 2, cy0 - 22))

    # Stiker avatar bulat + frame emas
    icon_src = Image.open(os.path.join(ROOT, "art", "icon", "icon_512.png")).convert("RGBA")
    icon_sz = 136
    icon_res = icon_src.resize((icon_sz, icon_sz), Image.LANCZOS)
    mask = Image.new("L", (icon_sz, icon_sz), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, icon_sz - 1, icon_sz - 1), fill=255)
    ix = (W - icon_sz) // 2
    iy = cy0 + 48
    d.ellipse((ix - 7, iy - 7, ix + icon_sz + 7, iy + icon_sz + 7), fill="#FFF6DE", outline="#F2C85B", width=4)
    card.paste(icon_res, (ix, iy), mask)

    # Stiker Kuning kecil menggemaskan di kanan stiker ikon
    _draw_kuning_sticker(d, ix + icon_sz + 24, iy + icon_sz - 18, 22)

    # Teks judul & subjudul
    f_title = _load_font("fonts/Kalam-Bold.ttf", 48)
    f_sub = _load_font("fonts/Nunito-Variable.ttf", 24)
    f_url = _load_font("fonts/Nunito-Variable.ttf", 23)
    f_note = _load_font("fonts/Caveat-Variable.ttf", 31)

    title = "Takdir yang Tak Menyapa"
    tb = d.textbbox((0, 0), title, font=f_title)
    d.text(((W - (tb[2] - tb[0])) // 2, iy + icon_sz + 20), title, font=f_title, fill="#3D3252")

    sub = "Scan QR untuk Download  ·  Android & Windows"
    sb = d.textbbox((0, 0), sub, font=f_sub)
    d.text(((W - (sb[2] - sb[0])) // 2, iy + icon_sz + 84), sub, font=f_sub, fill="#9C607B")

    # Bingkai putih bersih dengan quiet zone lega untuk QR
    q_box_sz = 556
    qx0 = (W - q_box_sz) // 2
    qy0 = iy + icon_sz + 136
    d.rounded_rectangle(
        (qx0, qy0, qx0 + q_box_sz, qy0 + q_box_sz),
        radius=28,
        fill="#FFFFFF",
        outline="#EAD9AC",
        width=4,
    )
    card.paste(qr_img, (qx0 + (q_box_sz - qr_img.width) // 2, qy0 + (q_box_sz - qr_img.height) // 2))

    # Bintang-bintang kecil pemanis di sisi
    for (sx, sy, sr, col) in [
        (134, 210, 7, "#F4C752"),
        (764, 240, 8, "#F2A7C3"),
        (126, 740, 6, "#F2A7C3"),
        (772, 790, 7, "#F4C752"),
    ]:
        d.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=col)

    # Keterangan URL & catatan manis di bagian bawah
    url_txt = "aw2606.github.io/GameSpesial"
    ub = d.textbbox((0, 0), url_txt, font=f_url)
    d.rounded_rectangle(
        ((W - (ub[2] - ub[0])) // 2 - 24, qy0 + q_box_sz + 24, (W + (ub[2] - ub[0])) // 2 + 24, qy0 + q_box_sz + 68),
        radius=22,
        fill="#FFF3CE",
        outline="#E6C36B",
        width=2,
    )
    d.text(((W - (ub[2] - ub[0])) // 2, qy0 + q_box_sz + 32), url_txt, font=f_url, fill="#6A4D18")

    note = "Sebuah game kecil yang tenang · mainkan pelan-pelan"
    nb = d.textbbox((0, 0), note, font=f_note)
    nw = nb[2] - nb[0]
    nx = (W - nw - 26) // 2
    ny = qy0 + q_box_sz + 84
    d.text((nx, ny), note, font=f_note, fill="#6B5C82")
    _draw_sparkle(d, nx + nw + 16, ny + 18, 10, "#E8AD26")

    for out_card in (
        os.path.join(BUILD_DIR, "kartu_qr_takdir.png"),
        os.path.join(DOCS_ASSETS, "kartu_qr_takdir.png"),
    ):
        card.convert("RGB").save(out_card, "PNG", optimize=True)
        print("kartu:", out_card, card.size)


def main() -> None:
    os.makedirs(DOCS_ASSETS, exist_ok=True)
    os.makedirs(BUILD_DIR, exist_ok=True)

    # 1. Ikon game versi ringan untuk halaman web
    icon = Image.open(os.path.join(ROOT, "art", "icon", "icon_512.png")).convert("RGBA")
    icon_out = os.path.join(DOCS_ASSETS, "icon.png")
    icon.resize((256, 256), Image.LANCZOS).save(icon_out, "PNG", optimize=True)
    print("icon:", icon_out, os.path.getsize(icon_out))

    # 2. 3 pratinjau screenshot teroptimasi
    _save_preview([SCRATCH_CAMPUS, os.path.join(ROOT, "_pratinjau", "polish_k2_path.png")], "preview_campus.jpg")
    _save_preview([os.path.join(ROOT, "_pratinjau", "polish_balcony_phone.png")], "preview_balcony.jpg")
    _save_preview([os.path.join(ROOT, "_pratinjau", "polish_k5_finalpath.png")], "preview_senja.jpg")

    # 3. QR code murni + kartu QR cute
    qr_img = _make_qr_image(DOWNLOAD_URL)
    for dst in (os.path.join(DOCS_ASSETS, "qr_download.png"), os.path.join(BUILD_DIR, "qr_download.png")):
        qr_img.save(dst, "PNG", optimize=True)
        print("qr:", dst, os.path.getsize(dst))

    _make_qr_card(qr_img)


if __name__ == "__main__":
    main()
