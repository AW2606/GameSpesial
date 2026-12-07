"""Buat set gambar setengah resolusi untuk HP (Android).

Gambar lukis/halus (art/smooth, art/painted/pal*, art/painted/k1) dibuat 2-4x resolusi layar laptop.
Dimuat mentah di HP totalnya ~600 MB RAM -> Android mematikan game (force close).
Versi HP disimpan di art/mobile/<jalur sama>, setengah ukuran, diimpor sebagai "Image"
(disimpan sebagai PNG kecil, di-decode saat dimuat) lalu dipasang oleh autoload Smooth
sebagai ImageTexture dengan size_override = ukuran asli, jadi semua skala/posisi di scene tetap sama.

Jalankan ulang setiap kali gambar lukis berubah:  python tools/make_mobile_art.py
"""
import json
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = ["art/smooth", "art/painted/k1"] + ["art/painted/pal%d" % i for i in range(4)]
OUT = "art/mobile"
MAX_W = 4096  # batas aman tekstur GPU HP lama

IMPORT = """[remap]

importer="image"
type="Image"
"""


def main():
    sizes = {}
    count = 0
    for src in SOURCES:
        base = os.path.join(ROOT, src)
        for dirpath, _, files in os.walk(base):
            for f in files:
                if not f.endswith(".png"):
                    continue
                full = os.path.join(dirpath, f)
                rel = os.path.relpath(full, os.path.join(ROOT, "art")).replace(os.sep, "/")
                im = Image.open(full).convert("RGBA")
                w, h = im.size
                factor = 0.5
                while w * factor > MAX_W:
                    factor *= 0.5
                nw, nh = max(1, round(w * factor)), max(1, round(h * factor))
                out = os.path.join(ROOT, OUT, rel)
                os.makedirs(os.path.dirname(out), exist_ok=True)
                im.resize((nw, nh), Image.LANCZOS).save(out, optimize=True)
                imp = out + ".import"
                if not os.path.exists(imp) or 'importer="image"' not in open(imp, encoding="utf-8").read():
                    with open(imp, "w", encoding="utf-8") as fh:
                        fh.write(IMPORT)
                sizes["res://art/" + rel] = [w, h]
                count += 1
    with open(os.path.join(ROOT, OUT, "sizes.json"), "w", encoding="utf-8") as fh:
        json.dump(sizes, fh, indent=0, sort_keys=True)
    print("selesai:", count, "gambar ->", OUT)


if __name__ == "__main__":
    main()
