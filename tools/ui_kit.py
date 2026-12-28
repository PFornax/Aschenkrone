#!/usr/bin/env python3
# Erzeugt die Texturen der Oberfläche und das Logo "Crown of Ashes" nach assets/ui/.
# Aufruf aus dem Projektordner:  python3 tools/ui_kit.py   (braucht Pillow und numpy)
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = "assets/ui/"
GOLD = (178, 150, 96)
GOLD_HI = (232, 208, 150)
rng = np.random.default_rng(7)
random.seed(7)

def rgba(w, h, col, a):
    im = np.zeros((h, w, 4), np.float32)
    im[..., 0:3] = col
    im[..., 3] = a
    return Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), "RGBA")

def smooth(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)

def fade_x(w, edge):
    x = np.arange(w, dtype=np.float32)
    return smooth(x / edge) * smooth((w - 1 - x) / edge)

def hline(im, y, col, alpha, edge, thick=1):
    w = im.width
    line = rgba(w, thick, col, (alpha * fade_x(w, edge))[None, :])
    im.alpha_composite(line, (0, y))

def diamond(d, cx, cy, r, fill=None, outline=None):
    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=fill, outline=outline)

def noise(w, h, scale):
    small = rng.random((max(2, h // scale), max(2, w // scale)), np.float32)
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255.0

# Fensterfläche: dunkles, leicht körniges Pergament mit weichen Rändern und zwei Goldlinien.
def panel(name, alpha):
    w, h, e = 256, 256, 22
    x = np.arange(w, dtype=np.float32)
    ex = smooth(x / e) * smooth((w - 1 - x) / e)
    ey = smooth(x / 10) * smooth((h - 1 - x) / 10)
    a = alpha * np.outer(ey, ex)
    n = noise(w, h, 3)
    col = np.zeros((h, w, 3), np.float32) + (17, 15, 12)
    col += ((n - 0.5) * 9)[..., None]
    im = np.dstack([col, a])
    im = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), "RGBA")
    for y in (7, h - 8):
        hline(im, y, GOLD, 190, 46)
    for y in (11, h - 12):
        hline(im, y, GOLD, 55, 60)
    im.save(OUT + name)

# Markierte Zeile: warmer Lichtstreifen, der zu beiden Seiten ausläuft.
def glow(name, strength, lines):
    w, h = 384, 48
    y = (np.arange(h, dtype=np.float32) - (h - 1) / 2) / (h / 2)
    body = np.clip(1 - np.abs(y) ** 2.2, 0, 1)
    ex = fade_x(w, 120)
    a = strength * np.outer(body, ex)
    col = np.zeros((h, w, 3), np.float32) + (168, 124, 52)
    im = Image.fromarray(np.clip(np.dstack([col, a]), 0, 255).astype(np.uint8), "RGBA")
    if lines:
        hline(im, 2, GOLD_HI, 110, 140)
        hline(im, h - 3, GOLD_HI, 150, 120)
    im.save(OUT + name)

def row():
    im = Image.new("RGBA", (384, 48), (0, 0, 0, 0))
    hline(im, 46, (150, 132, 100), 60, 90)
    im.save(OUT + "row.png")

# Rahmen für Ausrüstungsplätze und Inventarfelder.
def slot(name, inner, frame_a, lit):
    s = 4
    w = h = 96
    im = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([2 * s, 2 * s, (w - 2) * s, (h - 2) * s], fill=inner)
    if lit:
        g = Image.new("L", (w * s, h * s), 0)
        ImageDraw.Draw(g).ellipse([14 * s, 20 * s, (w - 14) * s, (h - 6) * s], fill=150)
        g = g.filter(ImageFilter.GaussianBlur(14 * s))
        im.alpha_composite(Image.merge("RGBA", [Image.new("L", g.size, c) for c in (196, 150, 70)] + [g]))
        d = ImageDraw.Draw(im)
    col = (GOLD_HI if lit else GOLD) + (frame_a,)
    d.rectangle([2 * s, 2 * s, (w - 2) * s, (h - 2) * s], outline=col, width=s + s // 2)
    d.rectangle([6 * s, 6 * s, (w - 6) * s, (h - 6) * s], outline=GOLD + (frame_a // 3,), width=s)
    for cx, cy, dx, dy in ((2, 2, 1, 1), (w - 2, 2, -1, 1), (2, h - 2, 1, -1), (w - 2, h - 2, -1, -1)):
        d.line([(cx * s, (cy + 14 * dy) * s), (cx * s, cy * s), ((cx + 14 * dx) * s, cy * s)], fill=GOLD_HI + (frame_a,), width=3 * s)
        diamond(d, (cx + 4 * dx) * s, (cy + 4 * dy) * s, 3 * s, fill=col)
    im.resize((w, h), Image.LANCZOS).save(OUT + name)

# Trennlinie mit Raute in der Mitte.
def divider():
    s = 4
    w, h = 512, 18
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hline(im, h // 2, GOLD, 200, 150)
    big = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    cx, cy = w * s // 2, h * s // 2 + s // 2
    diamond(d, cx, cy, 7 * s, fill=(20, 17, 12, 255), outline=GOLD_HI + (255,))
    diamond(d, cx, cy, 3 * s, fill=GOLD_HI + (255,))
    for k in (-1, 1):
        diamond(d, cx + k * 15 * s, cy, 3 * s, fill=GOLD + (230,))
    im.alpha_composite(big.resize((w, h), Image.LANCZOS))
    im.save(OUT + "divider.png")

# Achteckige Plakette für die Stufe im HUD.
def medal():
    s = 4
    w = 112
    im = Image.new("RGBA", (w * s, w * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def octa(m, cut):
        a, b = m * s, (w - m) * s
        c = cut * s
        return [(a + c, a), (b - c, a), (b, a + c), (b, b - c), (b - c, b), (a + c, b), (a, b - c), (a, a + c)]
    d.polygon(octa(8, 24), fill=(14, 12, 9, 238), outline=GOLD_HI + (255,))
    d.line(octa(8, 24) + [octa(8, 24)[0]], fill=GOLD + (255,), width=3 * s, joint="curve")
    d.line(octa(15, 20) + [octa(15, 20)[0]], fill=GOLD + (110,), width=s)
    for cx, cy in ((w / 2, 6), (w / 2, w - 6), (6, w / 2), (w - 6, w / 2)):
        diamond(d, cx * s, cy * s, 5 * s, fill=GOLD_HI + (255,))
    im.resize((w, w), Image.LANCZOS).save(OUT + "medal.png")

# Das Zeichen des Spiels: ein Sonnenring mit zerbrochener Krone (fünf Zacken).
def emblem(size):
    s = size
    im = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(im)
    c = s / 2
    def ring(r, w, a, start=0, end=360, cx=c, cy=c):
        d.arc([cx - r, cy - r, cx + r, cy + r], start, end, fill=a, width=max(1, int(w)))
    ring(s * 0.40, s * 0.008, 230)
    ring(s * 0.372, s * 0.003, 150)
    ring(s * 0.27, s * 0.004, 130, 200, 520)
    for k in range(72):
        a = math.tau * k / 72
        r1 = s * 0.41
        r2 = s * (0.45 if k % 6 == 0 else 0.425)
        d.line([(c + math.cos(a) * r1, c + math.sin(a) * r1), (c + math.cos(a) * r2, c + math.sin(a) * r2)], fill=120, width=max(1, s // 400))
    base_y = c + s * 0.11
    tips = [(-0.23, -0.12), (-0.12, -0.22), (0.0, -0.34), (0.12, -0.22), (0.23, -0.12)]
    for i, (tx, ty) in enumerate(tips):
        x = c + tx * s
        y = c + ty * s
        bw = s * (0.05 if i != 2 else 0.062)
        bx = c + tx * s * 0.78
        dy = s * 0.012 if i in (1, 3) else 0
        d.polygon([(bx - bw, base_y - dy), (x, y), (bx + bw, base_y - dy)], fill=115)
        d.line([(bx - bw, base_y - dy), (x, y), (bx + bw, base_y - dy)], fill=255, width=max(1, s // 260))
        diamond(d, x, y - s * 0.022, s * 0.014, fill=235)
    d.polygon([(c - s * 0.24, base_y - s * 0.01), (c + s * 0.24, base_y - s * 0.01), (c + s * 0.215, base_y + s * 0.045), (c - s * 0.215, base_y + s * 0.045)], fill=200)
    d.line([(c, c - s * 0.49), (c, c + s * 0.49)], fill=90, width=max(1, s // 300))
    # Bruchlinien
    for _ in range(5):
        x, y = c + random.uniform(-0.2, 0.2) * s, c + random.uniform(-0.05, 0.14) * s
        pts = [(x, y)]
        for _ in range(5):
            x += random.uniform(-0.025, 0.025) * s
            y += random.uniform(-0.045, 0.01) * s
            pts.append((x, y))
        d.line(pts, fill=0, width=max(1, s // 340))
    return im

def gold_fill(mask, y0, y1):
    w, h = mask.size
    y = np.arange(h, dtype=np.float32)
    t = np.clip((y - y0) / max(1, y1 - y0), 0, 1)
    stops = [0.0, 0.35, 0.55, 0.72, 1.0]
    cols = np.array([(246, 229, 180), (214, 180, 112), (160, 126, 70), (222, 190, 124), (128, 96, 52)], np.float32)
    grad = np.stack([np.interp(t, stops, cols[:, i]) for i in range(3)], 1)[:, None, :].repeat(w, 1).astype(np.float32)
    n = noise(w, h, 5) * 0.55 + noise(w, h, 19) * 0.45
    grad *= (0.72 + 0.56 * n)[..., None]
    return np.clip(grad, 0, 255)

def logo():
    W, H = 1600, 640
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Zeichen hinter dem Schriftzug, glimmend
    e = emblem(640)
    halo = e.filter(ImageFilter.GaussianBlur(14))
    def tint(m, col, k):
        a = np.clip(np.asarray(m, np.float32) * k, 0, 255).astype(np.uint8)
        return Image.merge("RGBA", [Image.new("L", m.size, c) for c in col] + [Image.fromarray(a)])
    out.alpha_composite(tint(halo, (214, 130, 40), 1.1), (W // 2 - 320, 0))
    out.alpha_composite(tint(e, (196, 160, 100), 0.55), (W // 2 - 320, 0))
    f_big = ImageFont.truetype("assets/fonts/CormorantSC-SemiBold.ttf", 208)
    f_of = ImageFont.truetype("assets/fonts/CormorantSC-SemiBold.ttf", 120)
    parts = [("Crown", f_big), (" of ", f_of), ("Ashes", f_big)]
    total = sum(f.getlength(t) for t, f in parts)
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    x = (W - total) / 2
    base = 398
    for t, f in parts:
        d.text((x, base), t, font=f, fill=255, anchor="ls")
        x += f.getlength(t)
    # feine Risse und ausgefranste Kanten
    crack = Image.new("L", (W, H), 0)
    cd = ImageDraw.Draw(crack)
    for _ in range(46):
        x, y = random.uniform(150, W - 150), random.uniform(240, 400)
        ang = random.uniform(0, math.tau)
        pts = [(x, y)]
        for _ in range(random.randint(3, 8)):
            ang += random.uniform(-0.9, 0.9)
            x += math.cos(ang) * 11
            y += math.sin(ang) * 11
            pts.append((x, y))
        cd.line(pts, fill=200, width=1 if random.random() < 0.7 else 2)
    m = np.asarray(mask, np.float32)
    m = m * (1 - np.asarray(crack, np.float32) / 255 * 0.85)
    m[(noise(W, H, 3) > 0.79) & (np.asarray(mask.filter(ImageFilter.MinFilter(5))) < 128)] *= 0.35
    mask = Image.fromarray(m.astype(np.uint8))
    shadow = mask.filter(ImageFilter.GaussianBlur(9))
    out.alpha_composite(tint(shadow, (0, 0, 0), 1.6), (0, 6))
    edge = mask.filter(ImageFilter.MaxFilter(3))
    out.alpha_composite(tint(edge, (52, 36, 16), 1.0))
    body = gold_fill(mask, 250, 400)
    out.alpha_composite(Image.fromarray(np.dstack([body, np.asarray(mask, np.float32)]).astype(np.uint8), "RGBA"))
    # Glutfunken
    spark = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(spark)
    for _ in range(230):
        x = random.gauss(W / 2, 330)
        y = random.gauss(430, 80) if random.random() < 0.75 else random.uniform(60, 420)
        r = random.choice([1, 1, 1, 1.5, 2, 2.6])
        sd.ellipse([x - r, y - r, x + r, y + r], fill=(255, random.randint(130, 200), 60, random.randint(50, 200)))
    out.alpha_composite(spark.filter(ImageFilter.GaussianBlur(3)))
    out.alpha_composite(spark)
    line = Image.new("RGBA", (W, 3), (0, 0, 0, 0))
    hline(line, 1, GOLD_HI, 220, 420)
    out.alpha_composite(line, (0, 448))
    out.crop((0, 0, W, 640)).save(OUT + "logo.png")
    emblem(256).save("/dev/null", "PNG") if False else None
    icon = Image.new("RGBA", (512, 512), (10, 8, 6, 255))
    e = emblem(512)
    icon.alpha_composite(tint(e.filter(ImageFilter.GaussianBlur(10)), (214, 130, 40), 1.2))
    icon.alpha_composite(tint(e, (232, 204, 142), 1.0))
    icon.resize((128, 128), Image.LANCZOS).save("icon.png")
    small = emblem(384)
    tint(small, (226, 198, 138), 1.0).resize((96, 96), Image.LANCZOS).save(OUT + "emblem.png")

panel("panel.png", 232)
panel("panel_soft.png", 190)
glow("glow.png", 150, True)
glow("glow_soft.png", 80, False)
row()
slot("slot.png", (16, 14, 11, 205), 170, False)
slot("slot_lit.png", (24, 20, 13, 235), 255, True)
divider()
medal()
logo()
