"""Pratinjau komposisi lapisan parallax pada beberapa posisi kamera (tanpa Godot).
    python tools/preview_layers.py k1 out.png 0 900 1960
"""
import os, sys
from PIL import Image
ROOT = os.path.join(os.path.dirname(__file__), "..")
SCROLL = {"sky": 0.0, "clouds": 0.08, "far": 0.22, "mid": 0.5, "ground": 1.0, "front": 1.2}
mem, out = sys.argv[1], sys.argv[2]
cams = [int(v) for v in sys.argv[3:]]
d = os.path.join(ROOT, "art", "painted", mem)
layers = [(n, Image.open(os.path.join(d, n + ".png")).convert("RGBA")) for n in SCROLL if os.path.exists(os.path.join(d, n + ".png"))]
sheet = Image.new("RGB", (1280, 720 * len(cams)))
for i, cx in enumerate(cams):
    frame = Image.new("RGBA", (1280, 720), (0, 0, 0, 255))
    for n, im in layers:
        ox = -int(cx * SCROLL[n] * 2)
        frame.alpha_composite(im.crop((-ox, 0, -ox + 1280, 720)) if -ox + 1280 <= im.width else im.crop((-ox, 0, im.width, 720)), (0, 0))
    sheet.paste(frame.convert("RGB"), (0, 720 * i))
sheet.save(out)
