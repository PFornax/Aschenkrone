"""Bodenziegel (alte Steinplatten) -> assets/tex/cobble_*

Eine nahtlos kachelnde Fläche von 5 x 5 m. Jeder Stein hat eigene Kanten, Neigung, Risse und Ausbrüche,
dazwischen liegen Erde, Kies und etwas Moos. Aus dem Höhenfeld entstehen alle Karten:

  cobble_alb.jpg   Farbe
  cobble_nrm.jpg   Normalen (OpenGL, grün zeigt im Bild nach oben)
  cobble_orh.png   R Verschattung, G Rauheit, B Höhe (1 = Steinoberkante)

Die Höhe wertet assets/shaders/pflaster.gdshader aus. Seine Uniform "depth" muss zu TIEFE passen.

Aufruf ohne Fenster:  python3 tools/blender/bodenziegel.py [Zielordner]
Mit Zuschauen:        in Blender ausführen (leert die geöffnete Datei). Speichert zusätzlich
                      die Höhe als 16-Bit-PNG und das Blender-Projekt.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

if bpy.app.background:
    HIER = os.path.dirname(os.path.abspath(__file__))
    ZIEL = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HIER, "..", "..", "assets", "tex")
else:
    ZIEL = os.path.join(os.path.expanduser("~"), "Documents", "Blender", "Projekte", "Bodenziegel")
ZIEL = os.path.abspath(ZIEL)

PX = int(os.environ.get("ZIEGEL_PX", 2048))
KACHEL = 5.0      # Meter je Kachel
RASTER = 14       # Grundraster der Steine
TIEFE = 0.07      # Meter zwischen Höhe 0 und 1
FUGE = 0.045      # Meter von der Steinoberkante bis zum Fugengrund
ZELLE = KACHEL / PX

rng = np.random.default_rng(1207)
F = {}            # Felder: h (Höhe in m), id, erde, kies, ...
STEINE = []


# ================================================================ Rauschen und Filter (alles kachelt)

def _freq():
    fy = np.fft.fftfreq(PX, 1.0 / PX)[:, None]
    fx = np.fft.rfftfreq(PX, 1.0 / PX)[None, :]
    return np.sqrt(fx * fx + fy * fy)


FREQ = _freq()


def rauschen(seed, lo, hi, beta=1.0):
    """Rauschen aus dem Frequenzband lo..hi (Schwingungen je Kachel), Streuung 1."""
    w = np.random.default_rng(seed).standard_normal((PX, PX))
    f = np.maximum(FREQ, 1e-6)
    amp = f ** -beta * np.exp(-(lo / f) ** 4) * np.exp(-(f / hi) ** 4)
    amp[0, 0] = 0
    n = np.fft.irfft2(np.fft.rfft2(w) * amp, s=(PX, PX))
    return (n / n.std()).astype(np.float32)


def weich(a, meter):
    s = meter / KACHEL
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (math.pi * s * FREQ) ** 2), s=(PX, PX)).astype(np.float32)


def verzerren(a, dx, dy):
    """Bild an verschobenen Stellen lesen (Verschiebung in Metern)."""
    y, x = np.mgrid[0:PX, 0:PX].astype(np.float32)
    x = x + dx / ZELLE
    y = y + dy / ZELLE
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    x0 %= PX
    y0 %= PX
    x1, y1 = (x0 + 1) % PX, (y0 + 1) % PX
    return (a[y0, x0] * (1 - fx) + a[y0, x1] * fx) * (1 - fy) + (a[y1, x0] * (1 - fx) + a[y1, x1] * fx) * fy


def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mischen(a, b, t):
    return a + (np.asarray(b, dtype=np.float32) - a) * t[..., None]


# ================================================================ Steine

def anordnen():
    """Rechtecke lückenlos auf ein ringförmiges Raster legen, danach die Rasterlinien verschieben."""
    formen = [(2, 2), (3, 2), (2, 1), (1, 2), (2, 1), (1, 2), (3, 1), (1, 3), (2, 3), (1, 1)]
    gewicht = np.array([5.0, 2.2, 5, 5, 3, 3, 1.4, 1.2, 1.6, 0.35])
    frei = np.ones((RASTER, RASTER), bool)
    for z in range(RASTER):
        for s in range(RASTER):
            if not frei[z, s]:
                continue
            for k in rng.choice(len(formen), len(formen), False, gewicht / gewicht.sum()):
                b, t = formen[k]
                zz = [(z + j) % RASTER for j in range(t)]
                ss = [(s + i) % RASTER for i in range(b)]
                if frei[np.ix_(zz, ss)].all():
                    frei[np.ix_(zz, ss)] = False
                    STEINE.append({"r": (s, z, s + b, z + t)})
                    break
    lx = np.arange(RASTER) + rng.uniform(-0.24, 0.24, RASTER)
    lz = np.arange(RASTER) + rng.uniform(-0.24, 0.24, RASTER)

    def linie(l, i):
        return (l[i % RASTER] + (i // RASTER) * RASTER) * KACHEL / RASTER
    for i, st in enumerate(STEINE):
        x0, z0, x1, z1 = st["r"]
        r = np.random.default_rng(5000 + i)
        a, b = np.array([linie(lx, x0), linie(lz, z0)]), np.array([linie(lx, x1), linie(lz, z1)])
        ecken = np.array([[a[0], a[1]], [b[0], a[1]], [b[0], b[1]], [a[0], b[1]]]) + r.normal(0, 0.015, (4, 2))
        st.update(nr=i, ecken=ecken, mitte=ecken.mean(0), r=r, gross=float(min(b - a)))
        # einige Steine sind tiefer eingesunken
        st["hoch"] = -abs(r.normal(0, 0.0035)) - (r.uniform(0.008, 0.018) if r.random() < 0.13 else 0.0)
        st["hoch"] = max(st["hoch"], -0.014)     # tiefer würde die Erde den Stein ganz verschlucken
        st["neigung"] = r.normal(0, 0.007, 2)
        st["ton"] = r.random(4)


def grundfelder():
    F["h"] = np.full((PX, PX), -1.0, np.float32)
    F["id"] = np.full((PX, PX), -1, np.int32)
    F["rand"] = np.zeros((PX, PX), np.float32)     # Abstand zur Steinkante
    F["riss"] = np.zeros((PX, PX), np.float32)
    # Verzug der Reihen, unruhige Kanten
    F["wx"] = rauschen(1, 1, 3, 1.0) * 0.028 + rauschen(2, 8, 40, 1.4) * 0.0035
    F["wz"] = rauschen(3, 1, 3, 1.0) * 0.028 + rauschen(4, 8, 40, 1.4) * 0.0035
    F["kante"] = rauschen(5, 14, 260, 1.25) * 0.0042
    # Ausbrüche: nur die Spitzen eines Rauschens greifen in die Kante
    F["bruch"] = np.maximum(0, rauschen(6, 18, 110, 1.0) - 1.15) * 0.02
    # Gestein: Wellen, gebrochene Schichten, Narben, Korn
    dx, dy = rauschen(11, 3, 40, 1.4) * 0.03, rauschen(12, 3, 40, 1.4) * 0.03
    schicht = verzerren(1 - np.abs(rauschen(13, 6, 200, 1.3)) * 1.2, dx, dy)
    # Narben häufen sich stellenweise, dünne Lagen sind mit scharfer Kante abgeplatzt
    narben = np.maximum(0, rauschen(14, 60, 420, 0.8) - 1.7 + rauschen(18, 3, 20, 1.0) * 0.45)
    lagen = verzerren(rauschen(19, 4, 90, 1.5), dx * 0.6, dy * 0.6) * 1.7
    rest = lagen - np.floor(lagen)
    lagen = np.floor(lagen) + stufe(0.0, 0.13, rest)
    grob = np.maximum(0, rauschen(15, 25, 90, 0.8) - 1.5)
    korn = rauschen(16, 200, 1000, 0.5)
    F["fels"] = (rauschen(10, 5, 30, 1.2) * 0.0011 + schicht * 0.0011 + lagen * 0.0011 + rauschen(17, 30, 500, 1.2) * 0.0008
                 - narben * 0.0021 - grob * 0.0036 + korn * 0.00022)
    F["narben"] = narben
    F["rissweg"] = rauschen(24, 3, 90, 1.7) * 0.022 + rauschen(25, 40, 300, 1.2) * 0.0009
    F["korn"] = korn


def _fenster(st):
    """Bildpunkte rund um den Stein, dazu ihre verzogenen Koordinaten in Metern."""
    lo = np.floor((st["ecken"].min(0) - 0.09) / ZELLE).astype(int)
    hi = np.ceil((st["ecken"].max(0) + 0.09) / ZELLE).astype(int)
    ix, iz = np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1])
    w = np.ix_(iz % PX, ix % PX)
    x = ix[None, :] * ZELLE + F["wx"][w]
    z = iz[:, None] * ZELLE + F["wz"][w]
    return w, x.astype(np.float32), z.astype(np.float32), ix * ZELLE, iz * ZELLE


def _halbebene(p, q, x, z):
    d = q - p
    d = d / np.linalg.norm(d)
    return (x - p[0]) * -d[1] + (z - p[1]) * d[0]


def stein(st):
    r, e = st["r"], st["ecken"]
    w, x, z, gx, gz = _fenster(st)
    seiten = [_halbebene(e[i], e[(i + 1) % 4], x, z) - r.uniform(0.007, 0.014) for i in range(4)]
    # abgebrochene Ecke
    if r.random() < 0.3:
        i = r.integers(4)
        s = r.uniform(0.06, 0.15)
        p = e[i] + (e[(i - 1) % 4] - e[i]) / np.linalg.norm(e[(i - 1) % 4] - e[i]) * s * r.uniform(0.6, 1.3)
        q = e[i] + (e[(i + 1) % 4] - e[i]) / np.linalg.norm(e[(i + 1) % 4] - e[i]) * s
        seiten.append(_halbebene(p, q, x, z) + F["kante"][w] * 2.0)
    k = r.uniform(0.008, 0.02)
    d = -k * np.log(sum(np.exp(-np.clip(s, -0.3, 0.6) / k) for s in seiten))
    d = d + F["kante"][w] - F["bruch"][w]
    # Rundung der Kante, vom Stein abhängig
    fase = r.uniform(0.016, 0.042)
    t = np.clip(d / fase, 0, 1)
    h = (np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) - 1) * FUGE
    m = st["mitte"]
    h += st["hoch"] + (x - m[0]) * st["neigung"][0] + (z - m[1]) * st["neigung"][1]
    # von Schritten ausgetreten: zur Mitte hin flach vertieft
    h -= 0.004 * stufe(0.03, 0.03 + st["gross"] * 0.45, d) * r.uniform(0.2, 1.4)
    # Meißelspuren
    a = r.uniform(0, math.pi)
    if r.random() < 0.45:
        zug = np.sin((x * math.cos(a) + z * math.sin(a)) * r.uniform(170, 260) + F["wx"][w] * 160)
        h += zug * 0.0006 * stufe(-0.4, 1.0, F["korn"][w] * 0.2 + np.sin(x * 9 + z * 7 + a))
    h += F["fels"][w] * r.uniform(0.8, 1.35)
    # Risse, die Hälften liegen leicht versetzt
    riss = np.zeros_like(h)
    if r.random() < 0.3 and st["gross"] > 0.3:
        for _ in range(1 if r.random() < 0.65 else 2):
            a = r.uniform(0, math.pi)
            p = m + r.normal(0, 0.06, 2)
            c = (x - p[0]) * math.cos(a) + (z - p[1]) * math.sin(a) + F["rissweg"][w]
            breit = r.uniform(0.0025, 0.006)
            tal = np.exp(-(c / breit) ** 2)
            h -= tal * r.uniform(0.012, 0.026) + np.exp(-(c / (breit * 4)) ** 2) * 0.003
            h += np.where(c > 0, 1, 0) * -abs(r.normal(0, 0.003)) - np.maximum(c, 0) * abs(r.normal(0, 0.014))
            riss = np.maximum(riss, tal)
    h = np.where(d > 0, h, -1.0)
    neu = h > F["h"][w]
    for name, wert in (("h", h), ("id", st["nr"]), ("rand", d), ("riss", riss)):
        F[name][w] = np.where(neu, wert, F[name][w])
    if not bpy.app.background:
        steinnetz(st, h, d, gx, gz)


# ================================================================ Erde und Kies

def erde():
    lage = (-FUGE + 0.012 + rauschen(20, 2, 9, 0.8) * 0.0055 + rauschen(21, 12, 80, 1.2) * 0.0028
            + rauschen(22, 60, 900, 0.9) * 0.0011)
    F["kies"] = np.zeros((PX, PX), np.float32)
    F["kieston"] = np.zeros((PX, PX), np.float32)
    # Kies sammelt sich in den Fugen
    tief = np.argwhere(F["h"] < lage - 0.004)
    r = np.random.default_rng(77)
    for iz, ix in tief[r.integers(0, len(tief), 5200)]:
        rad = min(0.0022 + r.exponential(0.0032), 0.017)
        n = int(rad * 1.6 / ZELLE) + 2
        g = np.arange(-n, n + 1) * ZELLE
        a, s = r.uniform(0, math.pi), r.uniform(0.6, 1.0)
        X, Z = np.meshgrid(g, g)
        u = (X * math.cos(a) + Z * math.sin(a)) / rad
        v = (-X * math.sin(a) + Z * math.cos(a)) / (rad * s)
        q = 1 - (np.abs(u) ** 2.5 + np.abs(v) ** 2.5)
        w = np.ix_((iz + np.arange(-n, n + 1)) % PX, (ix + np.arange(-n, n + 1)) % PX)
        kuppe = lage[iz, ix] + rad * (np.sqrt(np.clip(q, 0, 1)) * 0.95 - 0.2) + (X * r.normal() + Z * r.normal()) * 0.12
        neu = (q > 0) & (kuppe > lage[w])
        lage[w] = np.where(neu, kuppe, lage[w])
        F["kies"][w] = np.where(neu, np.clip(q * 5, 0, 1), F["kies"][w])
        F["kieston"][w] = np.where(neu, r.random(), F["kieston"][w])
    F["erde"] = stufe(-0.0015, 0.003, lage - F["h"])
    F["h"] = np.maximum(F["h"], lage)
    # Staub auf tief liegenden Steinflächen
    F["staub"] = stufe(-0.022, -0.006, -F["h"] - 0.004 + rauschen(23, 4, 60, 1.2) * 0.004) * (1 - F["erde"])


def auswerten():
    h = F["h"]
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * ZELLE)
    gz = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * ZELLE)
    n = np.stack([-gx, gz, np.ones_like(h)], -1)
    F["normal"] = n / np.linalg.norm(n, axis=-1, keepdims=True)
    ao = np.ones_like(h)
    for s, k in ((0.004, 0.35), (0.012, 0.6), (0.035, 0.85), (0.08, 0.7)):
        ao *= 1 - np.clip(np.maximum(0, weich(h, s) - h) / s * k, 0, 0.8)
    F["ao"] = np.clip(ao, 0, 1)
    F["kruemmung"] = (h - weich(h, 0.006)) / 0.002
    F["hoehe"] = np.clip(1 + (h - 0.006) / TIEFE, 0, 1)


# ================================================================ Farbe und Rauheit

def malen():
    ton = np.array([s["ton"] for s in STEINE] + [[0.5] * 4], np.float32)[F["id"]]
    fein, mittel, gross = rauschen(30, 80, 900, 0.7), rauschen(31, 12, 120, 1.2), rauschen(32, 2, 14, 1.0)
    # Grundton je Stein: kaltes Grau, warmes Graubraun, grünliches Grau
    kalt, warm, gruen = np.array([0.58, 0.58, 0.58]), np.array([0.62, 0.575, 0.52]), np.array([0.54, 0.555, 0.51])
    c = mischen(np.broadcast_to(kalt.astype(np.float32), (PX, PX, 3)), warm, stufe(0.35, 0.95, ton[..., 0]))
    c = mischen(c, gruen, stufe(0.6, 1.0, ton[..., 1]) * 0.7)
    c = c * (0.76 + 0.42 * ton[..., 2] + mittel * 0.045 + fein * 0.035 + gross * 0.03)[..., None]
    # Adern und Verfärbungen
    ader = stufe(0.93, 1.0, verzerren(1 - np.abs(rauschen(33, 5, 60, 1.2)), rauschen(34, 5, 50, 1.3) * 0.02, rauschen(35, 5, 50, 1.3) * 0.02))
    c = mischen(c, [0.70, 0.67, 0.61], ader * 0.12 * stufe(0.4, 0.8, ton[..., 3]))
    c = mischen(c, [0.45, 0.32, 0.22], stufe(0.9, 2.2, rauschen(36, 3, 60, 1.3)) * 0.4)
    # Schmutz sitzt an den Rändern, in Narben und Rissen; Kanten sind hell gescheuert
    schmutz = np.clip((1 - stufe(0.0, 0.07, F["rand"] + mittel * 0.012)) * 0.55 + np.clip(F["narben"], 0, 1) * 0.35, 0, 0.8)
    c = mischen(c, [0.23, 0.20, 0.17], schmutz)
    c = mischen(c, [0.05, 0.045, 0.04], np.clip(F["riss"], 0, 1) * 0.85)
    hell = np.clip(F["kruemmung"], 0, 1.6)
    c = c * (1 + hell * 0.22 - np.clip(-F["kruemmung"], 0, 1.6) * 0.2)[..., None]
    # dunkle, alte Flecken
    c = c * (1 - 0.38 * stufe(1.0, 2.1, rauschen(37, 2, 40, 1.4)))[..., None]
    # Flechten
    flechte = stufe(1.55, 1.9, rauschen(38, 10, 160, 0.9) + rauschen(39, 2, 6, 1.0) * 0.45) * (1 - F["erde"])
    c = mischen(c, [0.62, 0.61, 0.50], flechte * 0.28)
    c = mischen(c, [0.36, 0.305, 0.245], F["staub"] * 0.6)
    # Erde und Kies
    e = np.array([0.27, 0.22, 0.17], np.float32) * (1 + fein * 0.13 + mittel * 0.1)[..., None]
    kt = F["kieston"][..., None]
    k = (np.array([0.34, 0.315, 0.29]) * (1 - kt) + np.array([0.54, 0.50, 0.45]) * kt) * (1 + fein * 0.06)[..., None]
    e = e * (1 - F["kies"][..., None] * 0.85) + k * F["kies"][..., None] * 0.85
    c = mischen(c, e, F["erde"])
    # Moos in feuchten Fugen
    ort = stufe(0.25, 1.3, rauschen(40, 2, 12, 0.9) + mittel * 0.25)
    moos = ort * np.clip(F["erde"] * 0.75 + (1 - stufe(0.0, 0.03, F["rand"])) * 0.6, 0, 1) * stufe(-0.9, 0.5, rauschen(41, 60, 500, 0.6))
    c = mischen(c, [0.215, 0.235, 0.115], np.clip(moos * 0.8, 0, 1))
    c = c * (0.62 + 0.38 * F["ao"])[..., None]
    # helle Stellen zähmen, sie würden das Kachelmuster verraten
    l = c.mean(-1, keepdims=True)
    c = np.where(l > 0.45, c / np.maximum(l, 0.01) * (0.45 + (l - 0.45) * 0.4), c)
    F["farbe"] = np.clip(c, 0, 1)
    rau = 0.80 + fein * 0.03 + mittel * 0.03 - 0.16 * stufe(0.02, 0.12, F["rand"]) * stufe(-0.5, 1.0, gross) - hell * 0.05
    rau = rau * (1 - F["erde"]) + 0.95 * F["erde"]
    F["rau"] = np.clip(np.maximum(rau, np.maximum(moos, F["staub"] * 0.9)), 0.35, 1)


# ================================================================ Bilder

def bild(name, a, datei, farbe=False, tiefe=8):
    if a.ndim == 2:
        a = np.repeat(a[..., None], 3, -1)
    im = bpy.data.images.new(name, PX, PX, alpha=False, float_buffer=tiefe == 16)
    im.colorspace_settings.name = "sRGB" if farbe else "Non-Color"
    rgba = np.ones((PX, PX, 4), np.float32)
    rgba[..., :3] = a[::-1]
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    sc = bpy.context.scene
    s = sc.render.image_settings
    pfad = os.path.join(ZIEL, datei)
    if tiefe == 16:
        # save_render schreibt 16 Bit, "Raw" lässt die Werte unverändert
        sc.view_settings.view_transform = "Raw"
        s.file_format, s.color_mode, s.color_depth = "PNG", "BW", "16"
        im.save_render(pfad, scene=sc)
    else:
        im.filepath_raw = pfad
        im.file_format = "PNG" if datei.endswith("png") else "JPEG"
        im.save(quality=94)
    im.pack()
    return im


def bilder():
    F["bild_farbe"] = bild("ziegel_farbe", F["farbe"], "cobble_alb.jpg", True)
    F["bild_normal"] = bild("ziegel_normal", F["normal"] * 0.5 + 0.5, "cobble_nrm.jpg")
    F["bild_orh"] = bild("ziegel_ao_rauheit_hoehe", np.stack([F["ao"], F["rau"], F["hoehe"]], -1), "cobble_orh.png")
    if not bpy.app.background:
        bild("ziegel_hoehe_16bit", F["hoehe"], "bodenziegel_hoehe_16bit.png", tiefe=16)


# ================================================================ Anzeige in Blender (x, -z, Höhe)

def leeren():
    bpy.ops.wm.read_factory_settings(use_empty=True) if bpy.app.background else None
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.lights, bpy.data.cameras, bpy.data.images, bpy.data.armatures, bpy.data.collections):
        for d in list(block):
            block.remove(d)
    for n in ("Steine", "Boden", "Licht"):
        bpy.context.scene.collection.children.link(bpy.data.collections.new(n))


def _gitternetz(name, X, Z, H, gut=None):
    nz, nx = H.shape
    v = np.stack([X, -Z, H], -1).reshape(-1, 3)
    i = np.arange(nz * nx).reshape(nz, nx)
    f = np.stack([i[1:, :-1], i[1:, 1:], i[:-1, 1:], i[:-1, :-1]], -1).reshape(-1, 4)
    if gut is not None:
        f = f[gut.reshape(-1)[f].all(1)]
        nutz, inv = np.unique(f, return_inverse=True)
        v, f = v[nutz], inv.reshape(-1, 4)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], f.tolist())
    me.shade_smooth()
    return me


def steinnetz(st, h, d, gx, gz):
    s = max(1, round(0.007 / ZELLE))
    X, Z = np.meshgrid(gx[::s], gz[::s])
    me = _gitternetz("Stein", X, Z, np.maximum(h[::s, ::s], -FUGE - 0.01), d[::s, ::s] > -0.004)
    m = bpy.data.materials.get("Stein roh") or bpy.data.materials.new("Stein roh")
    m.diffuse_color = (0.33, 0.32, 0.3, 1)
    me.materials.append(m)
    o = bpy.data.objects.new("Stein %03d" % st["nr"], me)
    bpy.data.collections["Steine"].objects.link(o)


def bodennetz():
    n = 900
    i = (np.arange(n + 1) * PX / n).astype(int)
    X, Z = np.meshgrid(i * ZELLE, i * ZELLE)
    me = _gitternetz("Bodenziegel", X, Z, F["h"][np.ix_(i % PX, i % PX)])
    uv = me.uv_layers.new(name="UV")
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    li = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", li)
    p = co.reshape(-1, 3)[li, :2] / KACHEL
    uv.data.foreach_set("uv", np.stack([p[:, 0], 1 + p[:, 1]], -1).astype(np.float32).ravel())
    m = bpy.data.materials.new("Bodenziegel")
    m.diffuse_color = (0.33, 0.32, 0.3, 1)
    me.materials.append(m)
    o = bpy.data.objects.new("Bodenziegel", me)
    bpy.data.collections["Boden"].objects.link(o)
    bpy.data.collections["Steine"].hide_viewport = True
    bpy.data.collections["Steine"].hide_render = True


def material():
    m = bpy.data.materials["Bodenziegel"]
    m.use_nodes = True
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    def tex(im, y):
        n = t.nodes.new("ShaderNodeTexImage")
        n.image = im
        n.location = (-700, y)
        return n
    t.links.new(tex(F["bild_farbe"], 300).outputs[0], b.inputs["Base Color"])
    teil = t.nodes.new("ShaderNodeSeparateColor")
    teil.location = (-350, 0)
    t.links.new(tex(F["bild_orh"], 0).outputs[0], teil.inputs[0])
    t.links.new(teil.outputs[1], b.inputs["Roughness"])
    nm = t.nodes.new("ShaderNodeNormalMap")
    nm.location = (-350, -300)
    nm.inputs["Strength"].default_value = 0.6    # die groben Formen stecken hier schon im Netz
    t.links.new(tex(F["bild_normal"], -300).outputs[0], nm.inputs["Color"])
    t.links.new(nm.outputs[0], b.inputs["Normal"])


def licht():
    c = bpy.data.collections["Licht"]

    def lampe(name, art, ort, watt, farbe, groesse, ziel=(2.5, -2.5, 0)):
        l = bpy.data.lights.new(name, art)
        l.energy, l.color = watt, farbe
        if art == "SUN":
            l.angle = groesse
        else:
            l.shadow_soft_size = groesse
        o = bpy.data.objects.new(name, l)
        o.location = ort
        o.rotation_euler = (Vector(ziel) - o.location).to_track_quat("-Z", "Y").to_euler()
        c.objects.link(o)
    lampe("Feuerschein", "POINT", (3.6, -1.7, 0.55), 62, (1.0, 0.50, 0.20), 0.08)
    lampe("Mondlicht", "SUN", (-2.5, 2.0, 2.6), 0.7, (0.60, 0.72, 1.0), 0.03)
    kam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    kam.data.lens = 40
    kam.location = (2.1, -5.6, 1.75)
    kam.rotation_euler = (Vector((2.5, -2.7, 0)) - kam.location).to_track_quat("-Z", "Y").to_euler()
    c.objects.link(kam)
    kam.hide_set(True)     # ihre Markierung verdeckt sonst die Ansicht
    sc = bpy.context.scene
    sc.camera = kam
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.023, 0.03, 1)
    sc.view_settings.view_transform = "AgX"


def speichern():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ZIEL, "bodenziegel.blend"), compress=True)


# ================================================================ Ablauf

def ablauf():
    yield "Aufräumen", leeren
    yield "Steine anordnen", anordnen
    yield "Gestein vorbereiten", grundfelder
    for i in range(0, len(STEINE), 2):
        yield "Stein %d von %d" % (i + 1, len(STEINE)), (lambda i=i: [stein(s) for s in STEINE[i:i + 2]])
    yield "Erde und Kies", erde
    if not bpy.app.background:
        yield "Boden schließen", bodennetz
    yield "Höhe auswerten", auswerten
    yield "Bemalen", malen
    yield "Texturen sichern", bilder
    if not bpy.app.background or os.environ.get("ZIEGEL_VORSCHAU"):
        if bpy.app.background:
            yield "Boden schließen", bodennetz
        yield "Material", material
        yield "Licht", licht
        yield "Speichern", speichern


def _ansicht(shading, abstand, von, ziel=(2.5, -2.5, 0)):
    for w in bpy.context.window_manager.windows:
        for a in w.screen.areas:
            if a.type == "VIEW_3D":
                sp = a.spaces.active
                sp.shading.type = shading
                sp.shading.show_cavity = True
                sp.overlay.show_relationship_lines = False
                r = sp.region_3d
                r.view_perspective = "PERSP"
                r.view_location = ziel
                r.view_distance = abstand
                r.view_rotation = (Vector(ziel) - Vector(von)).to_track_quat("-Z", "Y")


def _live():
    """Ein Schritt je Aufruf, damit das Fenster dazwischen neu zeichnet."""
    try:
        name, fn = next(_live.folge)
    except StopIteration:
        bpy.context.scene.render.engine = "BLENDER_EEVEE"
        _ansicht("RENDERED", 3.6, (2.1, -6.0, 2.1), (2.6, -2.6, 0))
        return None
    print("Schritt:", name)
    fn()
    if name == "Aufräumen":
        _ansicht("SOLID", 7.0, (2.2, -6.0, 4.2))
    if name == "Material":
        _ansicht("MATERIAL", 4.5, (2.1, -6.0, 2.6))
    return 0.25 if name.startswith("Stein ") else 1.2


os.makedirs(ZIEL, exist_ok=True)
if bpy.app.background:
    import time
    for name, fn in ablauf():
        t0 = time.time()
        fn()
        if time.time() - t0 > 0.5:
            print("%-26s %.1f s" % (name, time.time() - t0), flush=True)
    print("Steine:", len(STEINE), "Höhe:", float(F["h"].min()), float(F["h"].max()))
else:
    _live.folge = ablauf()
    bpy.app.timers.register(_live, first_interval=0.5)
