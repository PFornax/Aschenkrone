"""Alte, verwitterte Mauerziegel -> assets/tex/mauer_*

Nimmt die glatte Ziegelmauer (brick_alb.jpg, brick_nrm.jpg), rechnet aus ihren Normalen die Höhe zurück
und formt sie um: Reihen und Kanten laufen unruhig, Ecken sind abgebrochen, jeder Stein sitzt etwas anders,
einige ragen aus der Wand, andere sind eingesunken. Kachelt nahtlos.

  mauer_alb.jpg   Farbe mit Schmutz
  mauer_nrm.jpg   Normalen (OpenGL, grün zeigt im Bild nach oben)
  mauer_orh.png   R Verschattung, G Rauheit, B Höhe (1 = weitester Vorsprung), A wo Moos halten kann

Moos und große Flecken malt assets/shaders/mauer.gdshader nach Weltposition, damit sie sich nicht mit
der Kachel wiederholen. Seine Uniform "depth" muss zu TIEFE passen.
Aufruf:  python3 tools/mauerziegel.py [Zielordner]   (braucht numpy, scipy und Pillow)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex")
ZIEL = sys.argv[1] if len(sys.argv) > 1 else TEX
PX = 2048
KACHEL = 1.0 / 0.28     # Meter je Kachel
ZELLE = KACHEL / PX
TIEFE = 0.055           # Meter zwischen Höhe 0 und 1
FUGE = 0.024            # so weit liegt die Fuge hinter einem normalen Ziegel
rng = np.random.default_rng(4711)

f1 = np.fft.fftfreq(PX, 1.0 / PX)
FREQ = np.hypot(f1[:, None], np.fft.rfftfreq(PX, 1.0 / PX)[None, :])


def rauschen(seed, lo, hi, beta=1.0):
    """Kachelndes Rauschen aus dem Band lo..hi (Schwingungen je Kachel), Streuung 1."""
    w = np.random.default_rng(seed).standard_normal((PX, PX))
    f = np.maximum(FREQ, 1e-6)
    amp = f ** -beta * np.exp(-(lo / f) ** 4) * np.exp(-(f / hi) ** 4)
    amp[0, 0] = 0
    n = np.fft.irfft2(np.fft.rfft2(w) * amp, s=(PX, PX))
    return (n / n.std()).astype(np.float32)


def weich(a, meter):
    return nd.gaussian_filter(a, meter / ZELLE, mode="wrap")


def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mischen(a, b, t):
    return a + (np.asarray(b, np.float32) - a) * t[..., None]


# ================================================================ Vorlage lesen

def vorlage():
    n = np.asarray(Image.open(os.path.join(TEX, "brick_nrm.jpg")).convert("RGB"), np.float32) / 127.5 - 1.0
    z = np.maximum(n[..., 2], 0.2)
    gx, gy = -n[..., 0] / z, n[..., 1] / z
    f = np.fft.fftfreq(n.shape[0]) * 2.0 * np.pi
    fx, fy = np.meshgrid(f, f)
    q = fx * fx + fy * fy
    q[0, 0] = 1.0
    # Fläche mit der kleinsten Abweichung von allen Steigungen (Frankot und Chellappa)
    hf = (-1j * fx * np.fft.fft2(gx) - 1j * fy * np.fft.fft2(gy)) / q
    hf[0, 0] = 0.0
    h = np.fft.ifft2(hf).real
    h -= nd.gaussian_filter(h, 25, mode="wrap")     # große Wellen sind Rechenfehler, die Mauer ist eben
    u, o = np.percentile(h, [1.0, 97.0])
    h = np.clip((h - u) / (o - u), 0.0, 1.0).astype(np.float32)
    alb = np.asarray(Image.open(os.path.join(TEX, "brick_alb.jpg")).convert("RGB"), np.float32) / 255.0
    return alb, h


def verzogen(a, dx, dy):
    """Vorlage auf PX vergrößern und an verschobenen Stellen lesen (Verschiebung in Metern)."""
    k = a.shape[0] / PX
    y, x = np.mgrid[0:PX, 0:PX].astype(np.float32)
    ort = [(y + 0.5 + dy / ZELLE) * k - 0.5, (x + 0.5 + dx / ZELLE) * k - 0.5]
    if a.ndim == 2:
        return nd.map_coordinates(a, ort, order=3, mode="grid-wrap")
    return np.stack([nd.map_coordinates(a[..., i], ort, order=3, mode="grid-wrap") for i in range(3)], -1)


def steine(h):
    """Ziegel nummerieren: Kerne suchen und bis zur Fuge wachsen lassen, über den Rand hinweg."""
    # Täler quer zu ihrer Laufrichtung suchen, längs gemittelt; so trennen auch flache Fugen
    q = nd.uniform_filter1d(h, 11, axis=0, mode="wrap")
    l = nd.uniform_filter1d(h, 31, axis=1, mode="wrap")
    stoss = nd.grey_closing(q, size=(1, 17), mode="wrap") - q
    lager = nd.grey_closing(l, size=(17, 1), mode="wrap") - l
    b = 64
    frei = np.pad((stoss < 0.1) & (lager < 0.1), b, mode="wrap")
    kern = nd.binary_erosion(frei, iterations=4)
    kern = nd.binary_opening(kern, iterations=2)
    nr, n = nd.label(kern)
    ab, naechster = nd.distance_transform_edt(nr == 0, return_indices=True)
    nr = nr[tuple(naechster)]
    # Stücke, die über den Rand laufen, bekommen dieselbe Nummer
    eltern = np.arange(n + 1)

    def wurzel(i):
        while eltern[i] != i:
            i = eltern[i]
        return i
    s = h.shape[0]
    marke, _ = nd.label(kern)
    for p, q in ((marke[:, :2 * b], marke[:, s:s + 2 * b]), (marke[:2 * b], marke[s:s + 2 * b])):
        m = (p > 0) & (q > 0)
        for i, j in set(zip(p[m].tolist(), q[m].tolist())):
            eltern[wurzel(i)] = wurzel(j)
    tab = np.array([wurzel(i) for i in range(n + 1)])
    nr = tab[nr[b:-b, b:-b]]
    _, nr = np.unique(nr, return_inverse=True)
    print("Ziegel:", nr.max() + 1)
    return nr.reshape(h.shape)


# ================================================================ Umformen

alb, h0 = vorlage()
nr0 = steine(h0)
ANZ = nr0.max() + 1

# Die Reihen hängen durch, die Kanten sind unruhig. Dazu ist jeder Stein für sich verschoben.
wx = rauschen(1, 3, 14, 1.0) * 0.008 + rauschen(2, 25, 110, 1.2) * 0.0024
wy = rauschen(3, 3, 14, 1.0) * 0.009 + rauschen(4, 25, 110, 1.2) * 0.0024
h = np.clip(verzogen(h0, wx, wy), 0, 1)
c = np.clip(verzogen(alb, wx, wy), 0, 1)
k = h0.shape[0] / PX
y, x = np.mgrid[0:PX, 0:PX].astype(np.float32)
nr = nr0[np.floor((y + wy / ZELLE) * k).astype(int) % h0.shape[0], np.floor((x + wx / ZELLE) * k).astype(int) % h0.shape[0]]

# Abstand zur Fuge, in Metern
grenze = (nr != np.roll(nr, 1, 0)) | (nr != np.roll(nr, 1, 1))     # auch dort, wo die Vorlage keine Fuge zeigt
rand = np.pad((h > 0.4) & ~grenze, 128, mode="wrap")
rand = nd.distance_transform_edt(rand)[128:-128, 128:-128].astype(np.float32) * ZELLE
rand = weich(rand, 0.0022)
# Abgeschlagene Kanten und Ecken: die Spitzen eines Rauschens greifen in den Stein
schlag = rng.uniform(0.4, 1.7, ANZ).astype(np.float32)[nr]
biss = np.maximum(0, rauschen(6, 14, 60, 1.1) - 1.0) * 0.014 * schlag + np.abs(rauschen(7, 60, 260, 1.3)) * 0.0013
ziegel = stufe(-0.001, 0.008, rand - biss)

# Sitz jedes Steins: wenige ragen heraus, einige sind eingesunken, alle leicht verkippt
sitz = rng.normal(0, 0.0022, ANZ)
los = rng.random(ANZ)
sitz[los < 0.075] = rng.uniform(0.010, 0.021, int((los < 0.075).sum()))
sitz[los > 0.94] = -rng.uniform(0.005, 0.010, int((los > 0.94).sum()))
sitz = sitz.astype(np.float32)[nr]


def mitte(koord):
    """Versatz zur Steinmitte, über den Rand hinweg gerechnet."""
    w = koord * 2 * np.pi / PX
    s, co = (np.bincount(nr.ravel(), g(w).ravel(), ANZ) for g in (np.sin, np.cos))
    m = np.arctan2(s, co)[nr]
    return (np.angle(np.exp(1j * (w - m))) / (2 * np.pi) * KACHEL).astype(np.float32)


mx, my = mitte(x), mitte(y)
kipp = mx * rng.normal(0, 0.028, ANZ).astype(np.float32)[nr] + my * rng.normal(0, 0.05, ANZ).astype(np.float32)[nr]
kipp = np.clip(kipp, -0.005, 0.005)
beule = rauschen(8, 10, 45, 1.2) * 0.0013 + rauschen(9, 45, 400, 1.2) * 0.0007
narben = np.maximum(0, rauschen(10, 70, 420, 0.8) - 1.8 + rauschen(11, 4, 20, 1.0) * 0.4)

fugengrund = -FUGE + rauschen(12, 20, 300, 1.1) * 0.0016 + h * 0.004
stein = sitz + kipp + beule - narben * 0.0022 + (h - 0.9) * 0.006
hm = fugengrund + (stein - fugengrund) * ziegel
hoehe = np.clip((hm + FUGE + 0.006) / TIEFE, 0, 1)

# ================================================================ Karten

gx = (np.roll(hm, -1, 1) - np.roll(hm, 1, 1)) / (2 * ZELLE)
gy = (np.roll(hm, -1, 0) - np.roll(hm, 1, 0)) / (2 * ZELLE)
# Von steilen Kanten nur so viel, dass die Beleuchtung nicht kippt
n = np.stack([-gx * 0.75, gy * 0.75, np.ones_like(hm)], -1)
n /= np.linalg.norm(n, axis=-1, keepdims=True)
ao = np.ones_like(hm)
for s, kr in ((0.004, 0.35), (0.012, 0.6), (0.03, 0.7)):
    ao *= 1 - np.clip(np.maximum(0, weich(hm, s) - hm) / s * kr, 0, 0.75)

fein, mittel = rauschen(20, 100, 900, 0.7), rauschen(21, 12, 120, 1.2)
ton = rng.random((ANZ, 3)).astype(np.float32)[nr]
c = mischen(c, c.mean(-1, keepdims=True), np.full((PX, PX), 0.35, np.float32))
c = c * (0.97 + 0.34 * ton[..., 0] + fein * 0.035 + mittel * 0.03)[..., None]
c = mischen(c, c * np.array([1.08, 0.99, 0.88], np.float32), stufe(0.45, 1.0, ton[..., 1]) * 0.8)
c = mischen(c, c * np.array([0.96, 1.0, 0.93], np.float32), stufe(0.6, 1.0, ton[..., 2]) * 0.7)
# frische Bruchkanten sind etwas heller
kante = np.clip((hm - weich(hm, 0.005)) / 0.0016, -1.5, 1.5)
c = c * (1 + np.clip(kante, 0, 1.5) * 0.12 - np.clip(-kante, 0, 1.5) * 0.14)[..., None]
# Fugen: bröckeliger, erdiger Mörtel
moertel = np.array([0.30, 0.265, 0.225], np.float32) * (1 + fein * 0.12 + mittel * 0.14)[..., None]
c = mischen(c, moertel, (1 - ziegel) * 0.72)
# Schmutz sitzt am Rand der Steine, in Narben und in Schlieren unter den Vorsprüngen
schmutz = (1 - stufe(0.0, 0.028, rand - biss + mittel * 0.006)) * 0.45 + np.clip(narben, 0, 1) * 0.4
c = mischen(c, [0.135, 0.115, 0.095], np.clip(schmutz, 0, 0.75))
vor = stufe(0.007, 0.014, sitz) * ziegel
lauf = np.zeros_like(vor)
zeile = np.zeros(PX, np.float32)
strich = 0.55 + 0.45 * stufe(-0.6, 1.0, rauschen(22, 14, 90, 0.8)[0])
for z in range(2 * PX):                       # zweimal herum, damit es oben und unten passt
    zeile = np.maximum(vor[z % PX], zeile * 0.9945)
    lauf[z % PX] = zeile
lauf = np.clip(nd.gaussian_filter1d(lauf, 3, axis=1, mode="wrap") * strich - vor, 0, 1)
c = mischen(c, [0.10, 0.088, 0.075], lauf * 0.55)
c = c * (1 - 0.32 * stufe(0.7, 2.0, rauschen(23, 3, 45, 1.3)))[..., None]

# Moos hält sich in den Fugen, an Unterkanten der Reihen und auf allem, was vorsteht
oben = np.clip((np.roll(hm, -6, 0) - np.roll(hm, 6, 0)) / 0.008, 0, 1)
halt = np.clip((1 - ziegel) * 0.55 + weich(oben, 0.006) * 0.75 + schmutz * 0.35 + fein * 0.07 + mittel * 0.12, 0, 1)

rau = np.clip(0.8 + 0.12 * (1 - ziegel) + schmutz * 0.12 + fein * 0.02, 0, 1)


def speichern(name, a, **kw):
    a = (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(ZIEL, name), **kw)


speichern("mauer_alb.jpg", c, quality=92, subsampling=0)
speichern("mauer_nrm.jpg", n * 0.5 + 0.5, quality=94, subsampling=0)
speichern("mauer_orh.png", np.stack([ao, rau, hoehe, halt], -1))
print("Helligkeit %.3f, Vorlage %.3f" % (c.mean(), alb.mean()))
print("Höhe %.3f..%.3f, herausragend %d, Normalziegel bei %.2f" % (hm.min(), hm.max(), (los < 0.075).sum(), np.median(hoehe[ziegel > 0.9])))
