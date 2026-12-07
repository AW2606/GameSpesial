"""Pustaka pelukis latar (rancangan ulang, lihat REDESAIN.md).

Gaya: ilustrasi lukis halus — gradasi lembut, sapuan kuas bernoise, kabut atmosferik, cahaya tepi.
Semua kanvas adalah array numpy float32 RGBA 0..1 pada resolusi akhir (2x dunia logis 640x360).
Dipakai oleh tools/paint_k1.py dan seterusnya.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

RNG = np.random.default_rng(7)


# ---------------------------------------------------------------- dasar

def hexc(h, a=1.0):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)] + [a], dtype=np.float32)


def canvas(w, h, color=None):
    c = np.zeros((h, w, 4), dtype=np.float32)
    if color is not None:
        c[:] = color
    return c


def save(c, path):
    a = np.clip(c, 0.0, 1.0)
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(path, optimize=True)


def over(dst, src, x=0, y=0, opacity=1.0):
    """Tempel src di atas dst (alpha 'over'), dengan posisi dan batas yang aman."""
    h, w = src.shape[:2]
    H, W = dst.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(W, x + w), min(H, y + h)
    if x0 >= x1 or y0 >= y1:
        return dst
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    sa = s[..., 3:4] * opacity
    da = d[..., 3:4]
    oa = sa + da * (1 - sa)
    rgb = (s[..., :3] * sa + d[..., :3] * da * (1 - sa)) / np.maximum(oa, 1e-6)
    d[..., :3] = rgb
    d[..., 3:4] = oa
    return dst


def fill_mask(c, mask, color, opacity=1.0):
    """Cat warna rata ke kanvas lewat mask 0..1 (h,w)."""
    layer = np.zeros_like(c)
    layer[..., :3] = color[:3]
    layer[..., 3] = mask * color[3]
    return over(c, layer, 0, 0, opacity)


def paint(c, mask, color_fn, opacity=1.0):
    """Cat dengan warna per-piksel color_fn(yy, xx) -> (h,w,3) lewat mask."""
    h, w = mask.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    layer = np.zeros_like(c)
    layer[..., :3] = color_fn(yy, xx)
    layer[..., 3] = mask
    return over(c, layer, 0, 0, opacity)


# ---------------------------------------------------------------- noise

def value_noise(w, h, scale, seed=0, octaves=4, persistence=0.5):
    """fBm halus 0..1 dari grid acak yang diperbesar (bisu, cepat)."""
    rng = np.random.default_rng(abs(int(seed)))
    out = np.zeros((h, w), dtype=np.float32)
    amp, tot = 1.0, 0.0
    s = scale
    for _ in range(octaves):
        gh, gw = max(2, int(h / s) + 3), max(2, int(w / s) + 3)
        g = rng.random((gh, gw)).astype(np.float32)
        z = ndimage.zoom(g, (s, s), order=3)[:h, :w]
        if z.shape != (h, w):
            z = np.pad(z, ((0, h - z.shape[0]), (0, w - z.shape[1])), mode="edge")
        out += z * amp
        tot += amp
        amp *= persistence
        s = max(1.0, s / 2.0)
    out /= tot
    out = (out - out.min()) / max(1e-6, out.max() - out.min())
    return out


def brush_texture(w, h, seed=0, angle=0.0, strength=1.0):
    """Tekstur sapuan kuas: noise yang direntangkan ke satu arah (0..1, rata-rata 0.5)."""
    n = value_noise(w, h, 3, seed, 3)
    n = ndimage.gaussian_filter(n, sigma=(0.6, 6.0) if abs(math.cos(angle)) > 0.5 else (6.0, 0.6))
    n = (n - n.mean()) * 3.0 * strength + 0.5
    return np.clip(n, 0, 1)


# ---------------------------------------------------------------- bentuk

def mask_from_draw(w, h, draw_fn, blur=0.0, ss=1):
    """Gambar bentuk dengan PIL (ImageDraw) ke mask L, lalu haluskan."""
    im = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(im)
    draw_fn(d, ss)
    if ss > 1:
        im = im.resize((w, h), Image.LANCZOS)
    if blur > 0:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(im, dtype=np.float32) / 255.0


def rough_edge(mask, seed=0, amount=2.0, scale=6):
    """Tepi bergerigi halus seperti kuas: geser ambang mask dengan noise."""
    h, w = mask.shape
    n = value_noise(w, h, scale, seed, 2)
    m = ndimage.gaussian_filter(mask, 1.2)
    return np.clip((m - 0.5 + (n - 0.5) * 0.25 * amount) * 4 + 0.5, 0, 1)


def gradient_v(h, w, stops):
    """Gradasi vertikal: stops = [(t, hexcolor), ...], t 0..1 dari atas."""
    ts = np.array([s[0] for s in stops], dtype=np.float32)
    cols = np.array([hexc(s[1])[:3] for s in stops], dtype=np.float32)
    y = np.linspace(0, 1, h, dtype=np.float32)
    rgb = np.stack([np.interp(y, ts, cols[:, i]) for i in range(3)], axis=-1)
    return np.repeat(rgb[:, None, :], w, axis=1)


def radial(h, w, cx, cy, r):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    return np.clip(1 - d, 0, 1)


# ---------------------------------------------------------------- unsur lukisan

def sky(w, h, stops, sun=None, seed=0, grain=0.025):
    """Langit bergradasi + sedikit variasi kuas + cahaya matahari lembut."""
    c = canvas(w, h)
    rgb = gradient_v(h, w, stops)
    n = value_noise(w, h, 120, seed, 4)
    rgb += (n[..., None] - 0.5) * 0.04
    if sun:
        sx, sy, sr, scol = sun
        g = radial(h, w, sx, sy, sr) ** 2.2
        rgb = rgb * (1 - g[..., None] * 0.6) + hexc(scol)[:3] * g[..., None] * 0.6
        core = radial(h, w, sx, sy, sr * 0.12) ** 1.5
        rgb = rgb * (1 - core[..., None]) + np.array([1, 0.98, 0.9]) * core[..., None]
    rgb += (RNG.random((h, w, 1)).astype(np.float32) - 0.5) * grain
    c[..., :3] = rgb
    c[..., 3] = 1
    return c


def clouds(w, h, count, y_range, size_range, top_col, bottom_col, seed=0, alpha=0.85, stretch=2.6, wrap=False):
    """Awan lembut: kumpulan elips yang dikaburkan, terang di atas, teduh di bawah.
    wrap=True: awan yang keluar tepi kiri/kanan digambar lagi di sisi seberang (bisa disambung mendatar)."""
    rng = np.random.default_rng(abs(int(seed)))
    c = canvas(w, h)
    for _ in range(count):
        cw = rng.uniform(*size_range)
        ch = cw / stretch
        cx = rng.uniform(0, w) if wrap else rng.uniform(-cw * 0.3, w + cw * 0.3)
        cy = rng.uniform(*y_range)
        bw, bh = int(cw * 2.4), int(ch * 4.0)

        def draw(d, ss, cw=cw, ch=ch, bw=bw, bh=bh):
            for _k in range(9):
                ex = rng.uniform(bw * 0.32, bw * 0.68)
                ey = rng.uniform(bh * 0.46, bh * 0.58)
                er = rng.uniform(ch * 0.3, ch * 0.6)
                d.ellipse([(ex - er * 1.6) * ss, (ey - er) * ss, (ex + er * 1.6) * ss, (ey + er * 0.7) * ss], fill=255)
            d.rectangle([bw * 0.3 * ss, bh * 0.56 * ss, bw * 0.7 * ss, bh * 0.62 * ss], fill=255)

        m = mask_from_draw(bw, bh, draw, blur=ch * 0.14)
        m = np.clip(m * (0.75 + value_noise(bw, bh, ch * 0.4, int(cx), 2) * 0.5), 0, 1)
        t = np.linspace(0, 1, bh, dtype=np.float32)[:, None, None]
        rgb = hexc(top_col)[:3] * (1 - t) + hexc(bottom_col)[:3] * t
        layer = canvas(bw, bh)
        layer[..., :3] = rgb
        layer[..., 3] = m * alpha
        over(c, layer, int(cx - bw / 2), int(cy - bh / 2))
        if wrap:
            over(c, layer, int(cx - bw / 2) - w, int(cy - bh / 2))
            over(c, layer, int(cx - bw / 2) + w, int(cy - bh / 2))
    return c


def blob_cluster(w, h, blobs, blur=1.0):
    """Mask dari banyak lingkaran (pohon, semak)."""
    def draw(d, ss):
        for (x, y, r) in blobs:
            d.ellipse([(x - r) * ss, (y - r) * ss, (x + r) * ss, (y + r) * ss], fill=255)
    return mask_from_draw(w, h, draw, blur=blur, ss=2)


def tree(width, height, seed, dark, light, light_dir=(-0.6, -0.8), trunk="#2B2235"):
    """Pohon lukis: batang + mahkota berlapis gumpalan; sisi terkena cahaya lebih terang."""
    rng = np.random.default_rng(abs(int(seed)))
    w, h = int(width), int(height)
    c = canvas(w, h)
    tx = w * 0.5
    crown_h = h * 0.62
    # batang & dahan
    def trunk_draw(d, ss):
        d.polygon([((tx - w * 0.04) * ss, h * ss), ((tx + w * 0.04) * ss, h * ss),
                   ((tx + w * 0.02) * ss, crown_h * 0.75 * ss), ((tx - w * 0.02) * ss, crown_h * 0.75 * ss)], fill=255)
        for k in (-1, 1):
            d.line([(tx * ss, crown_h * 0.95 * ss), ((tx + k * w * 0.18) * ss, crown_h * 0.6 * ss)], fill=255, width=int(w * 0.025 * ss))
    tm = mask_from_draw(w, h, trunk_draw, blur=0.8, ss=2)
    fill_mask(c, tm, hexc(trunk))
    # mahkota
    blobs = []
    for _ in range(28):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(0, 1) ** 0.6
        bx = tx + math.cos(a) * rr * w * 0.36
        by = crown_h * 0.48 + math.sin(a) * rr * crown_h * 0.36
        blobs.append((bx, by, rng.uniform(w * 0.08, w * 0.17)))
    cm = blob_cluster(w, h, blobs, blur=1.2)
    cm = rough_edge(cm, seed, 2.5, 5)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    lx, ly = light_dir
    shade = ((xx - tx) / w * lx * -2.0 + (yy - crown_h * 0.45) / crown_h * ly * -1.6)
    shade = np.clip(0.5 - shade * 0.9, 0, 1)
    tex = value_noise(w, h, max(3.0, w * 0.03), seed + 5, 3)
    t = np.clip(shade * 0.8 + (tex - 0.5) * 0.45, 0, 1)[..., None]
    rgb = hexc(dark)[:3] * (1 - t) + hexc(light)[:3] * t
    layer = canvas(w, h)
    layer[..., :3] = rgb
    layer[..., 3] = cm
    over(c, layer)
    # gumpalan daun terang di sisi cahaya (memberi volume)
    hi = []
    for (bx, by, br) in blobs:
        if (bx - tx) * lx + (by - crown_h * 0.45) * ly > 0:
            hi.append((bx + lx * br * 0.25, by + ly * br * 0.25, br * 0.55))
    if hi:
        hm = blob_cluster(w, h, hi, blur=2.0) * cm
        hm = np.clip(hm * (0.5 + value_noise(w, h, max(3.0, w * 0.04), seed + 9, 2)), 0, 1)
        fill_mask(c, hm, hexc(light, 0.55))
    # bintik daun kecil
    dots = (value_noise(w, h, 2.5, seed + 3, 1) > 0.82).astype(np.float32) * cm
    fill_mask(c, ndimage.gaussian_filter(dots, 0.6), hexc(dark, 0.35))
    return c


def building(width, height, body, lit_side, window_col, seed=0, floors=4, roof=None, windows_lit=0.4):
    """Gedung sederhana bergaya lukis: dinding bergradasi, jendela menyala acak, sisi terang."""
    rng = np.random.default_rng(abs(int(seed)))
    w, h = int(width), int(height)
    c = canvas(w, h)
    rgb = gradient_v(h, w, [(0, body), (1, body)])
    xx = np.linspace(0, 1, w, dtype=np.float32)[None, :, None]
    rgb = rgb * (1 - xx * 0.0) + (hexc(lit_side)[:3] - rgb) * np.clip(xx - 0.75, 0, 1) * 2.0
    tex = brush_texture(w, h, seed, 1.57, 0.5)
    rgb += (tex[..., None] - 0.5) * 0.05
    layer = canvas(w, h)
    layer[..., :3] = rgb
    layer[..., 3] = 1
    over(c, layer)
    # jendela
    fh = h / (floors + 0.6)
    cols = max(2, int(w / (fh * 0.9)))
    for f in range(floors):
        for k in range(cols):
            wx = int((k + 0.25) * w / cols)
            wy = int(h - (f + 1) * fh + fh * 0.25)
            ww, wh = int(w / cols * 0.5), int(fh * 0.45)
            lit = rng.random() < windows_lit
            col = hexc(window_col) if lit else hexc(body) * 0.8 + hexc("#8899CC") * 0.2
            col[3] = 1
            win = canvas(ww, wh, col)
            if lit:
                win[..., :3] *= np.linspace(1.05, 0.85, wh, dtype=np.float32)[:, None, None]
            over(c, win, wx, wy)
    # pita lantai dan bayangan di bawah atap
    for f in range(1, floors):
        y = int(h - f * fh)
        band = canvas(w, max(2, int(fh * 0.06)), hexc(body) * 0.85)
        band[..., 3] = 1
        over(c, band, 0, y)
    sh = np.clip(1 - np.arange(h, dtype=np.float32) / (h * 0.12), 0, 1)[:, None] * 0.25
    c[..., :3] *= (1 - np.repeat(sh, w, axis=1))[..., None]
    if roof:
        r = canvas(w + 8, max(4, int(h * 0.04)), hexc(roof))
        over(c, r, -4, 0)
    return c


def haze(c, color, amount):
    """Kabut atmosferik: campur seluruh lapisan ke warna langit (untuk lapisan jauh)."""
    col = hexc(color)[:3]
    c[..., :3] = c[..., :3] * (1 - amount) + col * amount
    return c


def vertical_fog(c, color, y0, y1, max_amount):
    """Kabut tanah: makin bawah (y0→y1) makin berkabut."""
    h = c.shape[0]
    t = np.clip((np.arange(h, dtype=np.float32) - y0) / max(1, y1 - y0), 0, 1)[:, None, None] * max_amount
    c[..., :3] = c[..., :3] * (1 - t) + hexc(color)[:3] * t
    return c


def light_rays(w, h, origin, count, color, alpha=0.12, seed=0, spread=0.6):
    """Berkas cahaya lembut dari satu titik (matahari pagi menembus pepohonan)."""
    rng = np.random.default_rng(abs(int(seed)))
    c = canvas(w, h)
    ox, oy = origin
    for _ in range(count):
        a = math.pi / 2 + rng.uniform(-spread, spread)
        L = math.hypot(w, h)
        wd = rng.uniform(0.02, 0.06)

        def draw(d, ss, a=a, wd=wd):
            p1 = (ox + math.cos(a - wd) * L, oy + math.sin(a - wd) * L)
            p2 = (ox + math.cos(a + wd) * L, oy + math.sin(a + wd) * L)
            d.polygon([(ox * ss, oy * ss), (p1[0] * ss, p1[1] * ss), (p2[0] * ss, p2[1] * ss)], fill=255)
        m = mask_from_draw(w, h, draw, blur=18)
        fall = np.clip(1 - np.sqrt((np.mgrid[0:h, 0:w][0] - oy) ** 2 + (np.mgrid[0:h, 0:w][1] - ox) ** 2) / L * 1.4, 0, 1)
        fill_mask(c, m * fall, hexc(color, rng.uniform(0.5, 1.0) * alpha))
    return c


def grass_strip(w, h, base, tip, seed=0, density=0.6, height_px=26):
    """Rumput depan: helai-helai melengkung bergradasi dari gelap ke ujung terang."""
    rng = np.random.default_rng(abs(int(seed)))
    im = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    b = tuple(int(v * 255) for v in hexc(base)[:3])
    t = tuple(int(v * 255) for v in hexc(tip)[:3])
    n = int(w * density)
    for _ in range(n):
        x = rng.uniform(0, w) * 2
        hh = rng.uniform(0.4, 1.0) * height_px * 2
        lean = rng.uniform(-0.5, 0.5) * hh * 0.5
        y0 = h * 2
        for s in range(6):
            f0, f1 = s / 6, (s + 1) / 6
            col = tuple(int(b[i] + (t[i] - b[i]) * f1) for i in range(3)) + (255,)
            p0 = (x + lean * f0 * f0, y0 - hh * f0)
            p1 = (x + lean * f1 * f1, y0 - hh * f1)
            d.line([p0, p1], fill=col, width=max(1, int(5 * (1 - f0))))
    im = im.resize((w, h), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255.0


def soft_ground(w, h, top_col, bottom_col, edge_col, seed=0, edge_px=6):
    """Tanah/jalan: gradasi + tekstur + garis tepi terang di permukaan."""
    c = canvas(w, h)
    rgb = gradient_v(h, w, [(0, top_col), (1, bottom_col)])
    tex = brush_texture(w, h, seed, 0.0, 0.6)
    rgb += (tex[..., None] - 0.5) * 0.06
    c[..., :3] = rgb
    c[..., 3] = 1
    e = np.clip(1 - np.arange(h, dtype=np.float32) / edge_px, 0, 1)[:, None] ** 1.5
    fill_mask(c, np.repeat(e, w, axis=1), hexc(edge_col, 0.8))
    return c


def bokeh(w, h, count, color, r_range, seed=0, alpha=0.25):
    rng = np.random.default_rng(abs(int(seed)))
    c = canvas(w, h)
    for _ in range(count):
        r = rng.uniform(*r_range)
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        m = radial(int(r * 2 + 2), int(r * 2 + 2), r + 1, r + 1, r) ** 0.6
        layer = canvas(m.shape[1], m.shape[0])
        layer[..., :3] = hexc(color)[:3]
        layer[..., 3] = m * alpha * rng.uniform(0.4, 1.0)
        over(c, layer, int(x - r), int(y - r))
    return c


# ---------------------------------------------------------------- interior (asrama, kelas, kamar)

def pil(w, h, fn, ss=2):
    """Gambar dengan PIL (RGBA, supersampling) → kanvas numpy. fn(draw, s) dengan s = faktor skala."""
    im = Image.new("RGBA", (int(w * ss), int(h * ss)), (0, 0, 0, 0))
    fn(ImageDraw.Draw(im), ss)
    if ss != 1:
        im = im.resize((int(w), int(h)), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255.0


def texturize(c, amount=0.05, seed=0, scale=5):
    """Tekstur kuas halus di atas seluruh kanvas (hanya mengubah warna, bukan alfa)."""
    h, w = c.shape[:2]
    n = value_noise(w, h, scale, seed, 3)
    b = brush_texture(w, h, seed + 1, 0.0, 0.6)
    c[..., :3] += ((n - 0.5) * 0.6 + (b - 0.5) * 0.4)[..., None] * amount
    return c


def panel(w, h, top, bottom, seed=0, edge=None, rim_left=0.0, tex=0.05):
    """Bidang lukis (dinding, lemari, meja): gradasi vertikal + tekstur + tepi atas terang opsional."""
    c = canvas(int(w), int(h))
    rgb = gradient_v(int(h), int(w), [(0, top), (1, bottom)])
    c[..., :3] = rgb
    c[..., 3] = 1
    if rim_left > 0:
        xx = np.linspace(0, 1, int(w), dtype=np.float32)[None, :, None]
        c[..., :3] += np.clip(0.2 - xx, 0, 1) * rim_left
    texturize(c, tex, seed)
    if edge:
        c[:max(2, int(h * 0.04)), :, :3] = hexc(edge)[:3]
    return c


def glow(c, cx, cy, r, color, alpha=0.4, power=2.0):
    """Pendar cahaya lembut (lampu, jendela)."""
    m = radial(c.shape[0], c.shape[1], cx, cy, r) ** power
    return fill_mask(c, m, hexc(color), alpha)


def vignette(c, amount=0.3, color="#1A1530"):
    h, w = c.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt(((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    m = np.clip(d - 0.6, 0, 1) * amount
    col = hexc(color)[:3]
    c[..., :3] = c[..., :3] * (1 - m[..., None]) + col * m[..., None]
    return c


def window(w, h, stops, frame="#F4E6D6", seed=0, night=False, panes=2, sill="#D9C2AE"):
    """Jendela: langit bergradasi (siang/senja/malam), awan atau bulan & bintang, kusen, ambang."""
    w, h = int(w), int(h)
    c = canvas(w, h)
    sk = sky(w, h, stops, seed=seed)
    if night:
        rng = np.random.default_rng(seed)
        for _ in range(int(w * h / 900)):
            x, y = rng.integers(0, w), rng.integers(0, int(h * 0.7))
            sk[y:y + 2, x:x + 2, :3] = 1.0
        sk = glow(sk, w * 0.7, h * 0.28, h * 0.16, "#FFF6D8", 0.9, 1.2)
        sk = glow(sk, w * 0.7, h * 0.28, h * 0.5, "#B9C2FF", 0.25)
        # lampu asrama seberang
        for k in range(int(w / 26)):
            x = int(k * 26 + 6)
            for fy in range(3):
                y = int(h * 0.62 + fy * 18)
                if rng.random() < 0.45:
                    sk[y:y + 8, x:x + 10, :3] = hexc("#FFD58A")[:3]
        sk[int(h * 0.6):, :, :3] *= 0.55
    else:
        cl = clouds(w, h, 3, (h * 0.1, h * 0.5), (w * 0.35, w * 0.7), "#FFF6EE", "#E2C6D6", seed=seed, alpha=0.8)
        over(sk, cl)
        tr = blob_cluster(w, h, [(w * 0.1, h * 0.85, h * 0.25), (w * 0.35, h * 0.95, h * 0.3), (w * 0.85, h * 0.9, h * 0.28)], 2)
        fill_mask(sk, tr, hexc("#6E8C86"), 0.85)
    over(c, sk)
    fw = max(6, int(w * 0.06))
    fc = hexc(frame)
    for (x0, y0, x1, y1) in [(0, 0, w, fw), (0, h - fw, w, h), (0, 0, fw, h), (w - fw, 0, w, h)]:
        c[y0:y1, x0:x1] = fc
    for k in range(1, panes):
        x = int(w * k / panes)
        c[:, x - fw // 3:x + fw // 3] = fc
    c[:fw + 2, :, :3] *= 0.92
    s = canvas(w + 20, fw + 6, hexc(sill))
    s[:3, :, :3] = 1.0
    out = canvas(w + 20, h + fw + 6)
    over(out, c, 10, 0)
    over(out, s, 0, h - 2)
    return out
