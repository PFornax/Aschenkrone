"""Höhenkarten für Erdboden und Kies -> assets/tex/ground_orh.png, assets/tex/gravel_orh.png

Rechnet wie tools/mauerziegel.py aus den Normalen (ground_nrm.jpg, gravel_nrm.jpg) die Höhe zurück und
baut daraus die Karte für assets/shaders/pflaster.gdshader:

  ground_orh.png   R Verschattung, G Rauheit, B Höhe (1 = höchster Punkt)
  gravel_orh.png   dasselbe für Kies

Der Shader zieht damit Mulden und Steine als Relief heraus, wie bei den Steinböden (cobble_orh.png).
Seine Uniform "depth" muss zu TIEFE passen (Erde 0,035 m, Kies 0,045 m).
Aufruf:  python3 tools/erdboden.py [Zielordner]   (braucht numpy und Pillow)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex")
ZIEL = sys.argv[1] if len(sys.argv) > 1 else TEX

# Name, Kachel in Metern (1 / a_scale im Spiel), Höhe in Metern, Startwert fürs Rauschen
KARTEN = [("ground", 5.0, 0.035, 101), ("gravel", 4.0, 0.045, 202)]


def weich(a, meter, kachel, px):
    """Kachelnder Gaußfilter über die Frequenz (kein scipy nötig)."""
    s = meter / kachel * px
    fy = np.fft.fftfreq(px)[:, None]
    fx = np.fft.rfftfreq(px)[None, :]
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (math.pi * s) ** 2 * (fx * fx + fy * fy)), s=(px, px)).astype(np.float32)


def rauschen(seed, lo, hi, px, beta=1.0):
    """Kachelndes Rauschen aus dem Band lo..hi (Schwingungen je Kachel), Streuung 1."""
    w = np.random.default_rng(seed).standard_normal((px, px))
    f = np.maximum(np.hypot(np.fft.fftfreq(px)[:, None] * px, np.fft.rfftfreq(px)[None, :] * px), 1e-6)
    amp = f ** -beta * np.exp(-(lo / f) ** 4) * np.exp(-(f / hi) ** 4)
    amp[0, 0] = 0
    n = np.fft.irfft2(np.fft.rfft2(w) * amp, s=(px, px))
    return (n / n.std()).astype(np.float32)


def hoehe_aus_normalen(name):
    """Normalenbild (OpenGL, grün zeigt im Bild nach oben) zur Höhe aufsummieren."""
    img = Image.open(os.path.join(TEX, name)).convert("RGB")
    n = np.asarray(img, np.float32) / 127.5 - 1.0
    px = n.shape[0]
    z = np.maximum(n[..., 2], 0.25)
    gx, gy = -n[..., 0] / z, n[..., 1] / z
    f = np.fft.fftfreq(px) * 2.0 * math.pi
    fx, fy = np.meshgrid(f, f)
    q = fx * fx + fy * fy
    q[0, 0] = 1.0
    hf = (-1j * fx * np.fft.fft2(gx) - 1j * fy * np.fft.fft2(gy)) / q
    hf[0, 0] = 0.0
    return np.fft.ifft2(hf).real.astype(np.float32)


def baue(name, kachel, tiefe, saat):
    h0 = hoehe_aus_normalen(name + "_nrm.jpg")
    px = h0.shape[0]
    h = h0 - weich(h0, kachel * 0.25, kachel, px)          # große Wellen sind Rechenfehler, der Boden ist flach
    u, o = np.percentile(h, [1.0, 99.0])
    h = np.clip((h - u) / (o - u), 0.0, 1.0).astype(np.float32)
    # breite Buckel darunter, damit das Relief nicht wie die Kachel wirkt
    h = np.clip(h * 0.84 + 0.16 * (0.5 + 0.5 * rauschen(saat, 5, 28, px, 1.1)), 0.0, 1.0)
    hm = h * tiefe
    # Verschattung: Mulden zwischen Steinen und Erdkrümeln werden dunkler
    ao = np.ones_like(hm)
    for s, kr in ((0.010, 0.45), (0.032, 0.65), (0.085, 0.75)):
        ao *= 1.0 - np.clip(np.maximum(0.0, weich(hm, s, kachel, px) - hm) / s * kr, 0.0, 0.75)
    # Rauheit: lockerer Dreck und Mulden rauer, Kiessteine etwas glatter
    fein = rauschen(saat + 7, 90, 420, px, 0.8)
    rau = np.clip(0.82 + 0.14 * (1.0 - h) + fein * 0.035, 0.0, 1.0)
    orh = np.stack([ao, rau, h], -1)
    a = (np.clip(orh, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(ZIEL, name + "_orh.png"))
    print("%s_orh.png  %dx%d  Höhe %.2f..%.2f  AO %.2f..%.2f" % (name, px, px, h.min(), h.max(), ao.min(), ao.max()))


for k in KARTEN:
    baue(*k)
