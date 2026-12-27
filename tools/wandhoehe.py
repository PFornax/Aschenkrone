"""Höhenkarte für die Mauerziegel -> assets/tex/brick_orh.png

Rechnet aus der vorhandenen Normalenkarte (brick_nrm.jpg) die Höhe zurück, damit sie genau auf
Farbe und Normalen passt. Kachelt wie das Original. Kanäle wie bei cobble_orh.png:

  R Verschattung, G Rauheit, B Höhe (1 = Ziegeloberfläche)

Die Karte wertet assets/shaders/mauer.gdshader aus.
Aufruf:  python3 tools/wandhoehe.py   (braucht numpy und Pillow)
"""
import os

import numpy as np
from PIL import Image

TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "tex")

n = np.asarray(Image.open(os.path.join(TEX, "brick_nrm.jpg")).convert("RGB"), np.float32) / 127.5 - 1.0
z = np.maximum(n[..., 2], 0.2)
# Steigung in Bildrichtung (OpenGL-Normalen: grün zeigt im Bild nach oben)
gx, gy = -n[..., 0] / z, n[..., 1] / z
f = np.fft.fftfreq(n.shape[0]) * 2.0 * np.pi
fx, fy = np.meshgrid(f, f)
q = fx * fx + fy * fy
q[0, 0] = 1.0


def weich(a, px):
    return np.fft.ifft2(np.fft.fft2(a) * np.exp(-q * px * px / 2.0)).real


# Fläche mit der kleinsten Abweichung von allen Steigungen (Frankot und Chellappa)
hf = (-1j * fx * np.fft.fft2(gx) - 1j * fy * np.fft.fft2(gy)) / q
hf[0, 0] = 0.0
h = np.fft.ifft2(hf).real
h -= weich(h, 25)       # große Wellen sind Rechenfehler, die Mauer ist eben
u, o = np.percentile(h, [1.0, 97.0])
h = np.clip((h - u) / (o - u), 0.0, 1.0)
# Ziegel oben flacher, Kanten steiler: sonst wirken die Steine aus der Nähe weich
t = np.clip((h - 0.12) / 0.6, 0.0, 1.0)
h = 0.75 * t * t * (3.0 - 2.0 * t) + 0.25 * h

ao = np.ones_like(h)
for px, k in ((2, 0.5), (5, 0.7), (10, 0.6)):
    ao *= 1.0 - np.clip((weich(h, px) - h) * k, 0.0, 0.7)
rau = 0.8 + 0.2 * (1.0 - h)
bild = np.stack([ao, rau, h], -1)
Image.fromarray((np.clip(bild, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(TEX, "brick_orh.png"))
