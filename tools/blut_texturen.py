"""Erzeugt scharfe, deckende Blut-Texturen (Spritzer, Pfuetze, Tropfen).

Aufruf: python3 tools/blut_texturen.py
Schreibt PNGs nach assets/tex/ (blood_splat_1..3, blood_pool, blood_drop).
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "tex")
SS = 2  # Supersampling, danach LANCZOS -> kantenscharf, nicht weichgezeichnet


def _blob(d, cx, cy, r, rnd, rough=0.22, n=96):
    ks = [(rnd.randint(2, 5), rnd.uniform(0, 6.28), rnd.uniform(0.3, 1.0)) for _ in range(4)]
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        m = 1.0 + rough * sum(math.sin(k * a + ph) * amp for k, ph, amp in ks) / 2.0
        pts.append((cx + math.cos(a) * r * m, cy + math.sin(a) * r * m))
    d.polygon(pts, fill=255)


def _spike(d, x, y, ang, length, w0, rnd, n_drops=0, drop_layer=None, W=1):
    steps = 14
    bend = rnd.uniform(-0.28, 0.28)
    left, right, mid = [], [], []
    for i in range(steps + 1):
        t = i / steps
        a = ang + bend * t
        dist = length * t
        px = x + math.cos(a) * dist
        py = y + math.sin(a) * dist
        w = w0 * (1.0 - t) ** 1.35
        nx, ny = -math.sin(a), math.cos(a)
        left.append((px + nx * w, py + ny * w))
        right.append((px - nx * w, py - ny * w))
        mid.append((px, py))
    d.polygon(left + right[::-1], fill=255)
    if drop_layer is not None:
        for _ in range(n_drops):
            t = rnd.uniform(0.55, 1.15)
            a = ang + bend * t
            dist = length * t + rnd.uniform(-0.02, 0.05) * W
            px = x + math.cos(a) * dist
            py = y + math.sin(a) * dist
            r = rnd.uniform(0.004, 0.016) * W
            drop_layer.ellipse((px - r, py - r * rnd.uniform(0.8, 1.4), px + r, py + r), fill=255)


def _drops_mask(W, rnd, spots):
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    for (x, y, r, sx, sy) in spots:
        d.ellipse((x - r * sx, y - r * sy, x + r * sx, y + r * sy), fill=255)
    return im


def _gloss_mask(W, rnd, spots, count=4):
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y, r, _, _ = rnd.choice(spots)
        rx = min(r * rnd.uniform(0.2, 0.45), W * 0.022)
        ry = min(r * rnd.uniform(0.08, 0.2), W * 0.009)
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=255)
    return im.filter(ImageFilter.GaussianBlur(radius=W * 0.004))


def _colorize(mask, gloss, size, seed, deep=(0.17, 0.005, 0.008), base=(0.30, 0.012, 0.016), hi=(0.62, 0.11, 0.09)):
    a = np.asarray(mask.resize((size, size), Image.LANCZOS), dtype=np.float32) / 255.0
    g = np.asarray(gloss.resize((size, size), Image.LANCZOS), dtype=np.float32) / 255.0
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, (size, size)).astype(np.float32)
    n_img = Image.fromarray(((noise * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8))
    n_soft = np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=2)).resize((size, size)), dtype=np.float32) / 255.0
    n_soft = (n_soft - 0.5) * 2.0
    # Dicke variiert mit dem Muster selbst (innen dunkler, aussen etwas heller)
    thick_img = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius=size * 0.03))
    thick = np.asarray(thick_img, dtype=np.float32) / 255.0
    mix = np.clip(thick * 1.15 + n_soft * 0.12, 0.0, 1.0)
    rgb = np.zeros((size, size, 3), dtype=np.float32)
    for c in range(3):
        rgb[..., c] = deep[c] + (base[c] - deep[c]) * (1.0 - mix) + (hi[c] - base[c]) * mix * 0.15
        rgb[..., c] = rgb[..., c] * (1.0 - g * 0.4) + hi[c] * g * 0.4
        rgb[..., c] += n_soft * 0.015
    rgb = np.clip(rgb, 0.0, 1.0)
    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[..., :3] = (rgb * 255).astype(np.uint8)
    out[..., 3] = (a * 255).astype(np.uint8)
    # RGB auch ausserhalb der Form fuellen, damit beim Filtern keine hellen Raender entstehen
    out[out[..., 3] == 0, :3] = (np.array(deep) * 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def make_radial(seed, size=512):
    rnd = random.Random(seed)
    W = size * SS
    c = W / 2
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    _blob(d, c, c, W * 0.14, rnd, rough=0.3)
    spots = []
    n = rnd.randint(18, 26)
    for i in range(n):
        ang = 2 * math.pi * i / n + rnd.uniform(-0.15, 0.15)
        _spike(d, c + math.cos(ang) * W * 0.06, c + math.sin(ang) * W * 0.06, ang,
               rnd.uniform(0.10, 0.34) * W, rnd.uniform(0.015, 0.05) * W, rnd, 2, d, W)
        if rnd.random() < 0.7:
            dist = rnd.uniform(0.16, 0.44) * W
            spots.append((c + math.cos(ang) * dist, c + math.sin(ang) * dist, rnd.uniform(0.004, 0.017) * W, 1.0, rnd.uniform(0.7, 1.5)))
    spots.append((c, c, W * 0.14, 1.0, 1.0))
    dm = _drops_mask(W, rnd, spots)
    from PIL import ImageChops
    mask = ImageChops.lighter(mask, dm)
    gloss = _gloss_mask(W, rnd, spots, 5)
    return _colorize(mask, gloss, size, seed)


def make_directional(seed, size=512):
    rnd = random.Random(seed)
    W = size * SS
    cy = W / 2
    cx = W * 0.28
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    # Hauptkoerper: hinten rund, vorne in Strahl gezogen
    _blob(d, cx, cy, W * 0.13, rnd, rough=0.28)
    spots = [(cx, cy, W * 0.13, 1.25, 1.0)]
    for i in range(24):
        ang = rnd.uniform(-0.55, 0.55)
        _spike(d, cx + math.cos(ang) * W * 0.04, cy + math.sin(ang) * W * 0.04, ang,
               rnd.uniform(0.16, 0.48) * W, rnd.uniform(0.012, 0.045) * W, rnd, 2, d, W)
        dist = rnd.uniform(0.2, 0.48) * W
        a = rnd.uniform(-0.5, 0.5)
        spots.append((cx + math.cos(a) * dist, cy + math.sin(a) * dist, rnd.uniform(0.004, 0.014) * W, rnd.uniform(0.8, 1.4), rnd.uniform(0.6, 1.3)))
    dm = _drops_mask(W, rnd, spots)
    from PIL import ImageChops
    mask = ImageChops.lighter(mask, dm)
    gloss = _gloss_mask(W, rnd, spots, 4)
    return _colorize(mask, gloss, size, seed)


def make_spray(seed, size=512):
    rnd = random.Random(seed)
    W = size * SS
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    spots = []
    for _ in range(230):
        # in Richtung +x gestreckt
        t = rnd.random() ** 0.7
        x = W * (0.18 + t * 0.72)
        y = W * (0.5 + rnd.gauss(0.0, 0.07 + 0.16 * t))
        r = rnd.uniform(0.0025, 0.0105) * W * (1.0 - 0.4 * t)
        sx = rnd.uniform(1.0, 2.2)  # in Flugrichtung laenger
        spots.append((x, y, r, sx, rnd.uniform(0.7, 1.1)))
    # ein paar groessere Tropfen mit Schweif
    for _ in range(10):
        x = W * rnd.uniform(0.2, 0.7)
        y = W * (0.5 + rnd.gauss(0.0, 0.12))
        r = rnd.uniform(0.012, 0.03) * W
        a = rnd.uniform(-0.3, 0.3)
        _spike(d, x, y, a, r * rnd.uniform(2.5, 6.0), r * 0.9, rnd, 0, None, W)
        spots.append((x, y, r, 1.0, rnd.uniform(0.75, 1.0)))
    dm = _drops_mask(W, rnd, spots)
    from PIL import ImageChops
    mask = ImageChops.lighter(mask, dm)
    gloss = _gloss_mask(W, rnd, spots, 3)
    return _colorize(mask, gloss, size, seed)


def make_pool(seed, size=512):
    rnd = random.Random(seed)
    W = size * SS
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    c = W / 2
    _blob(d, c, c, W * 0.30, rnd, rough=0.32)
    for _ in range(7):
        a = rnd.uniform(0, 6.28)
        dist = rnd.uniform(0.10, 0.22) * W
        _blob(d, c + math.cos(a) * dist, c + math.sin(a) * dist, rnd.uniform(0.08, 0.17) * W, rnd, rough=0.3)
    spots = [(c, c, W * 0.3, 1.0, 1.0)]
    for _ in range(30):
        a = rnd.uniform(0, 6.28)
        dist = rnd.uniform(0.24, 0.46) * W
        spots.append((c + math.cos(a) * dist, c + math.sin(a) * dist, rnd.uniform(0.004, 0.016) * W, 1.0, rnd.uniform(0.7, 1.4)))
    dm = _drops_mask(W, rnd, spots)
    from PIL import ImageChops
    mask = ImageChops.lighter(mask, dm)
    gloss = _gloss_mask(W, rnd, spots, 14)
    return _colorize(mask, gloss, size, seed, deep=(0.12, 0.004, 0.006), base=(0.24, 0.01, 0.013), hi=(0.55, 0.09, 0.075))


def make_drop(seed=7, size=128):
    rnd = random.Random(seed)
    W = size * SS
    c = W / 2
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    # Tropfen: runder Kopf oben (Flugrichtung), duenner Schweif nach unten
    head_y = W * 0.36
    pts = []
    for i in range(90):
        t = i / 89.0
        a = t * 2 * math.pi
        # obere Haelfte rund, untere Haelfte in langen Zipfel gezogen
        sy = math.sin(a)
        if sy < 0:
            rx = W * 0.125 * (1.0 - 0.55 * (-sy) ** 2.2)
            ry = W * 0.13
        else:
            rx = W * 0.125 * max(0.06, 1.0 - sy ** 0.8)
            ry = W * 0.52
        pts.append((c + math.cos(a) * rx, head_y + sy * ry))
    d.polygon(pts, fill=255)
    gloss = Image.new("L", (W, W), 0)
    gd = ImageDraw.Draw(gloss)
    gd.ellipse((c - W * 0.05, head_y - W * 0.07, c + W * 0.035, head_y + W * 0.01), fill=255)
    gloss = gloss.filter(ImageFilter.GaussianBlur(radius=W * 0.012))
    # Dunkles Rot (Test): Flug-Tropfen nur etwas frischer als die Bodenflecken
    return _colorize(mask, gloss, size, seed, deep=(0.13, 0.004, 0.006), base=(0.25, 0.009, 0.012), hi=(0.46, 0.09, 0.075))


def make_streak(seed=9, size=128):
    # Langer, duenner Flugtropfen (entlang Y, damit er an der Flugbahn ausgerichtet werden kann)
    rnd = random.Random(seed)
    W = size * SS
    c = W / 2
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    head_y = W * 0.18
    pts = []
    for i in range(90):
        a = 2 * math.pi * i / 89.0
        sy = math.sin(a)
        if sy < 0:
            rx = W * 0.075 * (1.0 - 0.6 * (-sy) ** 2.0)
            ry = W * 0.07
        else:
            rx = W * 0.075 * max(0.05, (1.0 - sy) ** 1.35)
            ry = W * 0.74
        pts.append((c + math.cos(a) * rx, head_y + sy * ry))
    d.polygon(pts, fill=255)
    gloss = Image.new("L", (W, W), 0)
    gd = ImageDraw.Draw(gloss)
    gd.ellipse((c - W * 0.03, head_y - W * 0.04, c + W * 0.02, head_y + W * 0.005), fill=255)
    gloss = gloss.filter(ImageFilter.GaussianBlur(radius=W * 0.01))
    return _colorize(mask, gloss, size, seed, deep=(0.13, 0.004, 0.006), base=(0.25, 0.009, 0.012), hi=(0.46, 0.09, 0.075))


def make_orm(size=64):
    # Decal-ORM: AO=1, Roughness=0.14 (nass glaenzend), Metall=0
    im = Image.new("RGB", (size, size), (255, 36, 0))
    return im


def make_mist(seed=13, size=256):
    # Weiche rote Blutwolke fuer den Schwall in der Luft
    rnd = random.Random(seed)
    W = size * SS
    c = W / 2
    mask = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(mask)
    _blob(d, c, c, W * 0.30, rnd, rough=0.35)
    for _ in range(9):
        a = rnd.uniform(0, 6.28)
        dist = rnd.uniform(0.05, 0.2) * W
        _blob(d, c + math.cos(a) * dist, c + math.sin(a) * dist, rnd.uniform(0.1, 0.2) * W, rnd, rough=0.35)
    soft = mask.filter(ImageFilter.GaussianBlur(radius=W * 0.06))
    out = np.zeros((size, size, 4), dtype=np.float32)
    s = soft.resize((size, size), Image.LANCZOS)
    a = np.asarray(s, dtype=np.float32) / 255.0
    out[..., 0] = 85 + 55 * a
    out[..., 1] = 10 + 12 * a
    out[..., 2] = 10 + 10 * a
    out[..., 3] = np.clip(a * 255, 0, 255)
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def make_normal(seed=17, size=512):
    # Normal-Map fuer Boden-Blut (Tangentenraum, OpenGL: R=X, G=Y, B=Z; flach = 0.5,0.5,1).
    # Dickes Blut: grosse weiche Wulste, kleine Tropfen als Erhebungen, Raender flach.
    rnd = random.Random(seed)
    W = size * SS
    c = W / 2
    # Grosse Wulste aus einer Pool-Form
    big = Image.new("L", (W, W), 0)
    db = ImageDraw.Draw(big)
    _blob(db, c, c, W * 0.30, rnd, rough=0.32)
    for _ in range(7):
        a = rnd.uniform(0, 6.28)
        dist = rnd.uniform(0.10, 0.22) * W
        _blob(db, c + math.cos(a) * dist, c + math.sin(a) * dist, rnd.uniform(0.08, 0.17) * W, rnd, rough=0.3)
    big = big.filter(ImageFilter.GaussianBlur(radius=W * 0.045))
    # Kleine Tropfen als Erhebungen
    drops = Image.new("L", (W, W), 0)
    dd = ImageDraw.Draw(drops)
    for _ in range(46):
        a = rnd.uniform(0, 6.28)
        dist = rnd.uniform(0.0, 0.42) * W
        px, py = c + math.cos(a) * dist, c + math.sin(a) * dist
        r = rnd.uniform(0.006, 0.022) * W
        dd.ellipse((px - r, py - r, px + r, py + r), fill=255)
    drops = drops.filter(ImageFilter.GaussianBlur(radius=W * 0.008))

    def to_arr(im):
        return np.asarray(im.resize((size, size), Image.LANCZOS), dtype=np.float32) / 255.0

    hb = to_arr(big)
    hd = to_arr(drops)
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, (size, size)).astype(np.float32)
    n_img = Image.fromarray(((noise * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8))
    hn = np.asarray(n_img.filter(ImageFilter.GaussianBlur(radius=12)), dtype=np.float32) / 255.0
    hn = (hn - 0.5) * 2.0
    # Hoehe: Wulst dominiert, Tropfen sitzen darauf, leichte Wellen obendrauf
    height = hb * 0.55 + hd * 0.5 + hn * 0.05
    # Gradientskala: 1 Pixel entspricht 1/512 der Flaeche
    scale = 7.0
    dx = np.zeros_like(height)
    dy = np.zeros_like(height)
    dx[:, 1:-1] = (height[:, 2:] - height[:, :-2]) * 0.5
    dy[1:-1, :] = (height[2:, :] - height[:-2, :]) * 0.5
    # Bild-y zeigt nach unten, Tangenraum-y nach oben
    nx = -dx * scale
    ny = dy * scale
    nz = np.ones_like(height)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx /= ln
    ny /= ln
    nz /= ln
    out = np.zeros((size, size, 3), dtype=np.uint8)
    out[..., 0] = ((nx * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)
    out[..., 1] = ((ny * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)
    out[..., 2] = ((nz * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGB")


def make_droplet_gloss(seed=23, size=128):
    # Weicher, kleiner runder Tropfen mit Glanzpunkt (fuer ferne/weiche Tropfen)
    W = size * SS
    c = W / 2
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    dx = (xx - c) / (W * 0.34)
    dy = (yy - c) / (W * 0.36)
    r = np.sqrt(dx * dx + dy * dy)
    # Weicher Rand, innen kraeftig
    body = np.clip(1.0 - np.clip((r - 0.62) / 0.38, 0.0, 1.0), 0.0, 1.0)
    body = body * body * (3.0 - 2.0 * body)
    # Leichte Verdickung nach unten (Schwerkraft), kleiner dunkler Rand
    rim = np.clip((r - 0.72) / 0.28, 0.0, 1.0)
    # Glanzpunkt oben links
    hx = (dx + 0.28) / 0.30
    hy = (dy + 0.34) / 0.20
    hl = np.exp(-(hx * hx + hy * hy) * 2.2)
    # Zweiter kleiner Schimmer
    hx2 = (dx - 0.12) / 0.16
    hy2 = (dy + 0.05) / 0.10
    hl2 = np.exp(-(hx2 * hx2 + hy2 * hy2) * 2.5) * 0.35
    hl = np.clip(hl + hl2, 0.0, 1.0)
    deep = np.array([0.14, 0.004, 0.006], dtype=np.float32)
    base = np.array([0.27, 0.010, 0.013], dtype=np.float32)
    hi = np.array([0.62, 0.14, 0.11], dtype=np.float32)
    rgb = np.zeros((W, W, 3), dtype=np.float32)
    shade = 1.0 - 0.35 * rim
    for ch in range(3):
        col = base[ch] * shade + (deep[ch] - base[ch]) * rim * 0.5
        rgb[..., ch] = col * (1.0 - hl * 0.75) + hi[ch] * hl * 0.75
    alpha = np.clip(body * 0.96, 0.0, 1.0)
    rgba = np.zeros((W, W, 4), dtype=np.float32)
    rgba[..., :3] = rgb * 255.0
    rgba[..., 3] = alpha * 255.0
    im = Image.fromarray(rgba.clip(0, 255).astype(np.uint8), "RGBA")
    im = im.resize((size, size), Image.LANCZOS)
    arr = np.asarray(im).copy()
    arr[arr[..., 3] == 0, :3] = (np.array(deep) * 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    jobs = {
        "blood_splat_1.png": make_radial(11),
        "blood_splat_2.png": make_radial(29),
        "blood_splat_3.png": make_directional(41),
        "blood_spray.png": make_spray(53),
        "blood_pool.png": make_pool(67),
        "blood_drop.png": make_drop(7),
        "blood_streak.png": make_streak(9),
        "blood_orm.png": make_orm(),
        "blood_mist.png": make_mist(),
        "blood_normal.png": make_normal(),
        "blood_droplet_gloss.png": make_droplet_gloss(),
    }
    for name, im in jobs.items():
        path = os.path.join(OUT, name)
        im.save(path)
        print("saved", path, im.size)


if __name__ == "__main__":
    main()
