#!/usr/bin/env python3
"""Zeichnet den Blattatlas (assets/tex/flora.png): 4 x 2 Felder zu je 512 px.

Felder (Spalte, Zeile von oben):
  0 Nadelzweig   1 Laubzweig   2 Farnwedel   3 Grashalme
  4 Weizen       5 Dorngestrüpp 6 Kraut/Distel 7 Hängemoos
Jedes Feld wächst von der Mitte der Unterkante nach oben (7 hängt von oben).
Die Farben sind bewusst zurückhaltend, der Farbton kommt aus dem Material.
Aufruf: python3 tools/blender/flora_atlas.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

S = 1024          # Zeichengröße je Feld, wird halbiert
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "tex", "flora.png")
R = random.Random(7)


class Cell:
    def __init__(self, bg):
        self.rgb = Image.new("RGB", (S, S), bg)
        self.a = Image.new("L", (S, S), 0)
        self.d = ImageDraw.Draw(self.rgb)
        self.m = ImageDraw.Draw(self.a)

    def line(self, pts, w, c):
        self.d.line(pts, fill=c, width=max(1, int(w)), joint="curve")
        self.m.line(pts, fill=255, width=max(1, int(w)), joint="curve")

    def taper(self, pts, w0, w1, c, c2=None):
        n = len(pts) - 1
        for i in range(n):
            t = i / n
            col = c if c2 is None else mix(c, c2, t)
            self.line([pts[i], pts[i + 1]], w0 + (w1 - w0) * t, col)
            r = (w0 + (w1 - w0) * t) / 2
            if r > 1.5:
                x, y = pts[i + 1]
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=col)
                self.m.ellipse([x - r, y - r, x + r, y + r], fill=255)

    def poly(self, pts, c):
        self.d.polygon(pts, fill=c)
        self.m.polygon(pts, fill=255)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def jit(c, k):
    f = 1 + R.uniform(-k, k)
    return tuple(max(0, min(255, int(v * f))) for v in c)


def curve(x, y, ang, length, bend, n=10):
    """Bogenlinie. ang: 0 = nach oben, positiv = nach rechts."""
    pts = [(x, y)]
    for i in range(n):
        ang += bend / n
        x += math.sin(ang) * length / n
        y -= math.cos(ang) * length / n
        pts.append((x, y))
    return pts


def leaf(c, x, y, ang, l, w, col):
    """Blatt mit heller Hälfte und Mittelrippe"""
    ax, ay = math.sin(ang), -math.cos(ang)
    nx, ny = -ay, ax
    left, right, mid = [], [], []
    for i in range(9):
        t = i / 8
        k = math.sin(math.pi * t ** 0.8) * w / 2
        px, py = x + ax * l * t, y + ay * l * t
        left.append((px + nx * k, py + ny * k))
        right.append((px - nx * k, py - ny * k))
        mid.append((px, py))
    c.poly(left + mid[::-1], mix(col, (255, 255, 255), 0.12))
    c.poly(right + mid[::-1], mix(col, (0, 0, 0), 0.12))
    c.d.line(mid, fill=mix(col, (0, 0, 0), 0.35), width=2)


def pine():
    base = (118, 134, 112)
    c = Cell((84, 98, 80))
    def twig(pts, nl, dens):
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]; x1, y1 = pts[i + 1]
            a = math.atan2(x1 - x0, -(y1 - y0))
            seg = math.hypot(x1 - x0, y1 - y0)
            for k in range(int(seg * dens)):
                t = R.random()
                x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                s = R.choice([-1, 1])
                an = a + s * R.uniform(0.35, 1.05)
                l = nl * R.uniform(0.7, 1.15)
                col = jit(mix(base, (60, 74, 62), R.random() * 0.7), 0.12)
                c.line([(x, y), (x + math.sin(an) * l, y - math.cos(an) * l)], R.choice([4, 5, 6]), col)
    main = curve(S / 2, S - 4, 0, S * 0.86, 0.12, 14)
    for i in range(2, 13):
        t = i / 13
        x, y = main[i]
        for s in (-1, 1):
            l = S * 0.46 * (1 - t) ** 0.75 * (0.35 + 1.1 * min(1, t * 2.8)) * R.uniform(0.85, 1.1)
            tw = curve(x, y, s * R.uniform(0.72, 0.95), l, -s * 0.35, 8)
            c.taper(tw, 9, 4, (92, 76, 62))
            twig(tw, 58 * (1 - t * 0.3), 0.36)
    c.taper(main, 16, 5, (92, 76, 62))
    twig(main[3:], 54, 0.42)
    return c


def broad():
    c = Cell((120, 124, 96))
    def sub(x, y, a, l, w, lvl):
        pts = curve(x, y, a, l, R.uniform(-0.5, 0.5), 8)
        c.taper(pts, w, w * 0.4, (100, 84, 68))
        for i in range(1, 9):
            px, py = pts[i]
            for s in (-1, 1):
                if lvl > 0 and i % 2 == 0:
                    sub(px, py, a + s * R.uniform(0.6, 1.0), l * R.uniform(0.4, 0.55) * (1.1 - i / 12), w * 0.5, lvl - 1)
                if i > 2 or lvl == 0:
                    leaf(c, px, py, a + s * R.uniform(0.4, 1.3), R.uniform(60, 96), R.uniform(32, 46), jit(mix((150, 156, 116), (110, 120, 84), R.random()), 0.12))
        leaf(c, *pts[-1], a, 90, 42, jit((156, 160, 120), 0.1))
    sub(S / 2, S - 4, 0, S * 0.74, 14, 1)
    return c


def fern():
    c = Cell((100, 122, 84))
    main = curve(S / 2, S - 4, 0, S * 0.96, 0.10, 26)
    for i in range(3, 26):
        t = i / 26
        x, y = main[i]
        l = S * 0.43 * min(1, 0.45 + t * 3.0) * (1.04 - t) ** 0.8 + 10
        for s in (-1, 1):
            a = s * (1.2 - t * 0.6)
            pin = curve(x, y, a, l, -s * 0.45, 12)
            col = jit(mix((104, 130, 84), (146, 160, 104), t), 0.14)
            c.taper(pin, 6, 3, mix(col, (0, 0, 0), 0.25))
            for k in range(1, 13):
                px, py = pin[min(k, 12)]
                ll = (27 * (1 - k / 14) + 5) * (0.55 + 0.6 * (1 - t))
                for q in (-1, 1):
                    leaf(c, px, py, a + q * 1.0 - s * 0.03 * k, ll * 1.15, ll * 0.6, jit(col, 0.1))
    c.taper(main, 12, 4, (96, 84, 60))
    return c


def grass():
    c = Cell((150, 146, 112))
    for i in range(46):
        x = S / 2 + R.gauss(0, S * 0.15)
        x = max(80, min(S - 80, x))
        a = (x - S / 2) / S * 1.3 + R.uniform(-0.12, 0.12)
        l = S * R.uniform(0.45, 0.93) * (1 - abs(a) * 0.35)
        pts = curve(x, S - 2, a * 0.5, l, a * 1.6 + R.uniform(-0.25, 0.25), 12)
        k = R.random()
        c.taper(pts, R.uniform(16, 26), 3, jit(mix((104, 106, 78), (126, 118, 84), k), 0.1), jit(mix((176, 176, 132), (198, 186, 146), k), 0.08))
    return c


def wheat():
    c = Cell((176, 154, 108))
    for i in range(17):
        x = S * 0.12 + S * 0.76 * (i + 0.5) / 17 + R.uniform(-18, 18)
        a = R.uniform(-0.1, 0.1)
        b = R.choice([-1, 1]) * R.uniform(0.15, 0.75)
        l = S * R.uniform(0.62, 0.8)
        pts = curve(x, S - 2, a, l, b * 0.55, 14)
        stem = jit((164, 142, 98), 0.12)
        c.taper(pts, 9, 6, mix(stem, (0, 0, 0), 0.32), stem)
        # trockene Blätter am Halm
        for k in range(2):
            q = R.randint(3, 8)
            s = R.choice([-1, 1])
            lf = curve(*pts[q], s * R.uniform(0.4, 0.8), R.uniform(110, 190), s * R.uniform(1.2, 2.2), 8)
            c.taper(lf, 13, 3, jit((150, 128, 88), 0.12))
        # Ähre: paarige Körner mit Grannen
        x0, y0 = pts[-1]
        an = a + b * 0.55
        ear = curve(x0, y0, an, S * R.uniform(0.15, 0.2), b * 0.9, 10)
        for k in range(10):
            px, py = ear[k]
            aa = math.atan2(ear[k + 1][0] - px, -(ear[k + 1][1] - py))
            for s in (-1, 1):
                col = jit((206, 178, 120), 0.13)
                gr = curve(px, py, aa + s * 0.45, R.uniform(80, 130), -s * 0.35, 4)
                c.taper(gr, 4, 2, mix(col, (255, 240, 200), 0.2))
            for s in (-1, 1):
                leaf(c, px, py, aa + s * 0.5, 36, 19, jit((206, 178, 120), 0.13))
    return c


def thorn():
    c = Cell((120, 104, 90))
    def b(x, y, a, l, w, lvl):
        pts = curve(x, y, a, l, R.uniform(-0.9, 0.9), 9)
        col = jit((118, 100, 86), 0.15)
        c.taper(pts, w, w * 0.45, mix(col, (0, 0, 0), 0.25), col)
        for i in range(1, 10):
            px, py = pts[i]
            if R.random() < 0.7:
                s = R.choice([-1, 1])
                th = curve(px, py, a + s * 1.2, R.uniform(18, 34), 0, 2)
                c.taper(th, 7, 2, mix(col, (255, 235, 210), 0.25))
            if lvl > 0 and i > 1 and R.random() < 0.62:
                b(px, py, a + R.choice([-1, 1]) * R.uniform(0.4, 1.0), l * R.uniform(0.42, 0.66), max(3, w * 0.6), lvl - 1)
    for i in range(6):
        b(S / 2 + R.uniform(-90, 90), S - 2, (i - 2.5) * 0.3 + R.uniform(-0.1, 0.1), S * R.uniform(0.6, 0.84), 13, 2)
    return c


def weed():
    c = Cell((140, 132, 116))
    for i in range(8):
        a = (i - 3.5) * 0.12 + R.uniform(-0.05, 0.05)
        l = S * R.uniform(0.5, 0.86)
        pts = curve(S / 2 + (i - 3.5) * 34, S - 2, a, l, a * 1.2, 12)
        c.taper(pts, 11, 6, (96, 90, 70), (134, 126, 98))
        for k in range(2, 11):
            s = -1 if k % 2 else 1
            leaf(c, *pts[k], a + s * R.uniform(0.7, 1.1), R.uniform(60, 130) * (1.1 - k / 14), 24, jit((124, 124, 92), 0.14))
        x, y = pts[-1]
        for k in range(26):
            an = a + R.uniform(-1.25, 1.25)
            c.line([(x, y), (x + math.sin(an) * 52, y - math.cos(an) * 52)], 6, jit((206, 196, 190), 0.12))
        c.d.ellipse([x - 24, y - 16, x + 24, y + 30], fill=(120, 112, 90)); c.m.ellipse([x - 24, y - 16, x + 24, y + 30], fill=255)
    return c


def moss():
    c = Cell((110, 122, 88))
    for i in range(44):
        x = S * 0.06 + S * 0.88 * i / 43 + R.uniform(-10, 10)
        l = S * (0.3 + 0.6 * abs(math.sin(i * 0.55 + 0.6)) * R.uniform(0.6, 1.0))
        pts = curve(x, 2, math.pi, l, R.uniform(-0.25, 0.25), 12)
        col = jit(mix((96, 112, 74), (140, 148, 104), R.random()), 0.1)
        c.taper(pts, R.uniform(12, 20), 3, col)
        for k in range(1, 12):
            for s in (-1, 1):
                leaf(c, *pts[k], math.pi + s * 0.9, R.uniform(26, 44) * (1.1 - k / 16), 15, jit(col, 0.12))
    c.d.rectangle([0, 0, S, 26], fill=(104, 116, 80)); c.m.rectangle([30, 0, S - 30, 30], fill=255)
    return c


sheet = Image.new("RGBA", (2048, 1024))
for i, f in enumerate([pine, broad, fern, grass, wheat, thorn, weed, moss]):
    c = f()
    # Alpha leicht kräftigen, damit dünne Halme in den Mipmaps nicht verschwinden
    a = c.a.resize((512, 512), Image.LANCZOS).point(lambda v: min(255, int(v * 1.25)))
    ImageDraw.Draw(a).rectangle([0, 0, 511, 511], outline=0, width=4)
    # Randfarbe nach außen ziehen (kein heller Saum)
    rgb = c.rgb.resize((512, 512), Image.LANCZOS)
    im = rgb.convert("RGBA"); im.putalpha(a)
    sheet.paste(im, ((i % 4) * 512, (i // 4) * 512))
sheet.save(OUT, optimize=True)
prev = Image.new("RGB", sheet.size, (40, 44, 60)); prev.paste(sheet, mask=sheet.split()[3])
shots = os.path.join(os.path.dirname(__file__), "..", "..", "_shots")
if os.path.isdir(shots):
    prev.resize((1024, 512)).save(os.path.join(shots, "atlas.png"))
