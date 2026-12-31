#!/usr/bin/env python3
"""Kontaktbogen-Vorschau der Requisiten (Software-Renderer, ohne Godot).

  python3 tools/prop_preview.py --set dungeon                 # alle, aus assets/
  python3 tools/prop_preview.py --set dungeon --source orig   # Originale (build/prop_orig)
  python3 tools/prop_preview.py --set dungeon --model chair --out /tmp/a.png --cols 2
"""
import argparse
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import prop_remake as R  # noqa: E402

CT = R.CT
NC = R.NC


def mat4_of(n):
    if "matrix" in n:
        return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
    M = np.eye(4)
    if "scale" in n:
        M = np.diag(list(n["scale"]) + [1.0]) @ M
    if "rotation" in n:
        x, y, z, w = n["rotation"]
        Rm = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                       [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                       [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
        M[:3, :3] = Rm @ M[:3, :3]
    if "translation" in n:
        M[:3, 3] += np.array(n["translation"], dtype=np.float64)
    return M


def load_gltf(path):
    d, bin_, _ = R.read_model(path)
    base = os.path.dirname(path)
    tex_cache = {}

    def image_array(img):
        key = json.dumps(img)
        if key in tex_cache:
            return tex_cache[key]
        if "bufferView" in img:
            bv = d["bufferViews"][img["bufferView"]]
            raw = bin_[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
            im = Image.open(io.BytesIO(raw))
        else:
            im = Image.open(os.path.join(base, img["uri"]))
        a = np.asarray(im.convert("RGB"), dtype=np.float64) / 255.0
        tex_cache[key] = a
        return a

    def mat_lookup(mi):
        if mi is None or mi >= len(d.get("materials", [])):
            return {"tex": None, "factor": np.array([0.6, 0.6, 0.6])}
        m = d["materials"][mi]
        pbr = m.get("pbrMetallicRoughness", {})
        fac = np.array(pbr.get("baseColorFactor", [1, 1, 1, 1])[:3], dtype=np.float64)
        # glTF-Faktoren sind linear, angezeigt wird sRGB
        fac = np.where(fac <= 0.0031308, fac * 12.92, 1.055 * np.power(np.maximum(fac, 1e-9), 1 / 2.4) - 0.055)
        tex = None
        if "baseColorTexture" in pbr:
            ti = pbr["baseColorTexture"]["index"]
            src = d["textures"][ti].get("source")
            if src is not None:
                tex = image_array(d["images"][src])
        return {"tex": tex, "factor": fac}

    tris_all, uvs_all, cols_all = [], [], []

    def walk(ni, parent):
        n = d["nodes"][ni]
        M = parent @ mat4_of(n)
        if "mesh" in n:
            for pr in d["meshes"][n["mesh"]]["primitives"]:
                at = pr["attributes"]
                if "TEXCOORD_0" not in at:
                    continue
                pos = np.asarray(R.read_acc(d, bin_, at["POSITION"]), dtype=np.float64)
                uv = np.asarray(R.read_acc(d, bin_, at["TEXCOORD_0"]), dtype=np.float64)
                if "indices" in pr:
                    idx = R.read_acc(d, bin_, pr["indices"]).reshape(-1).astype(np.int64).reshape(-1, 3)
                else:
                    idx = np.arange(len(pos)).reshape(-1, 3)
                wp = pos @ M[:3, :3].T + M[:3, 3]
                tris_all.append(wp[idx])
                uvs_all.append(uv[idx])
                cols_all.append(mat_lookup(pr.get("material")))
        for ch in n.get("children", []):
            walk(ch, M)

    for r in d["scenes"][d.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    return tris_all, uvs_all, cols_all


def render(path, size=256, ss=2, yaw=0.6, pitch=0.32):
    tris_all, uvs_all, cols_all = load_gltf(path)
    P = np.concatenate(tris_all)
    UV = np.concatenate(uvs_all)
    # Material je Dreieck (gleiche Reihenfolge)
    mats = []
    for t, c in zip(tris_all, cols_all):
        mats.extend([c] * len(t))
    lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0)
    center = (lo + hi) / 2
    radius = max(np.linalg.norm(hi - lo) / 2, 1e-3)
    # Kamera
    cy, sy = np.cos(yaw), np.sin(yaw)
    cp, sp = np.cos(pitch), np.sin(pitch)
    fwd = np.array([sy * cp, sp, cy * cp])
    fwd /= np.linalg.norm(fwd)
    right = np.cross([0, 1, 0], fwd)
    right /= np.linalg.norm(right)
    up = np.cross(fwd, right)
    dist = radius * 3.0
    eye = center + fwd * dist
    S = size * ss
    f = S * 1.15  # Brennweite in Pixeln
    rel = (P - eye).reshape(-1, 3)
    x = rel @ right
    y = rel @ up
    z = rel @ (-fwd)
    z = np.maximum(z, 1e-3)
    sx = S / 2 + f * x / z
    sy_ = S / 2 - f * y / z
    sx = sx.reshape(-1, 3)
    sy_ = sy_.reshape(-1, 3)
    zz = z.reshape(-1, 3)
    img = np.zeros((S, S, 3), dtype=np.float64) + np.array([0.09, 0.09, 0.10])
    zbuf = np.full((S, S), 1e9)
    light = np.array([0.4, 0.8, 0.55])
    light /= np.linalg.norm(light)
    light_cam = np.array([light @ right, light @ up, light @ fwd])
    light_cam /= np.linalg.norm(light_cam)

    # Normale (Welt) je Dreieck
    N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    nl = np.linalg.norm(N, axis=1, keepdims=True)
    N = N / np.maximum(nl, 1e-12)

    for ti in range(len(P)):
        ndc = N[ti] @ fwd
        # Kamera schaut in -fwd; sichtbare Flaechen haben Normale gegen fwd
        nx, ny, nz = N[ti] @ right, N[ti] @ up, N[ti] @ fwd
        lam = abs(nx * light_cam[0] + ny * light_cam[1] + nz * light_cam[2])
        shade = 0.40 + 0.75 * lam
        x0, x1 = int(max(0, np.floor(sx[ti].min()))), int(min(S - 1, np.ceil(sx[ti].max())))
        y0, y1 = int(max(0, np.floor(sy_[ti].min()))), int(min(S - 1, np.ceil(sy_[ti].max())))
        if x1 < x0 or y1 < y0:
            continue
        ax, ay = sx[ti, 0], sy_[ti, 0]
        bx, by = sx[ti, 1], sy_[ti, 1]
        cx_, cy_ = sx[ti, 2], sy_[ti, 2]
        den = (by - cy_) * (ax - cx_) + (cx_ - bx) * (ay - cy_)
        if abs(den) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        w0 = ((by - cy_) * (gx - cx_) + (cx_ - bx) * (gy - cy_)) / den
        w1 = ((cy_ - ay) * (gx - cx_) + (ax - cx_) * (gy - cy_)) / den
        w2 = 1 - w0 - w1
        ins = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        if not ins.any():
            continue
        zz3 = w0 * zz[ti, 0] + w1 * zz[ti, 1] + w2 * zz[ti, 2]
        sub = zbuf[y0:y1 + 1, x0:x1 + 1]
        m = ins & (zz3 < sub)
        if not m.any():
            continue
        u = w0 * UV[ti, 0, 0] + w1 * UV[ti, 1, 0] + w2 * UV[ti, 2, 0]
        v = w0 * UV[ti, 0, 1] + w1 * UV[ti, 1, 1] + w2 * UV[ti, 2, 1]
        mat = mats[ti]
        if mat["tex"] is not None:
            T = mat["tex"]
            th, tw = T.shape[:2]
            px = np.clip((u % 1.0) * (tw - 1), 0, tw - 1).astype(int)
            py = np.clip((v % 1.0) * (th - 1), 0, th - 1).astype(int)
            col = T[py, px] * mat["factor"] * shade
        else:
            col = np.zeros(u.shape + (3,)) + mat["factor"] * shade
        subimg = img[y0:y1 + 1, x0:x1 + 1]
        subimg[m] = col[m]
        sub[m] = zz3[m]
    out = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))
    if ss > 1:
        out = out.resize((size, size), Image.LANCZOS)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", required=True, choices=sorted(R.SETS))
    ap.add_argument("--source", default="assets", choices=["assets", "orig"])
    ap.add_argument("--model", action="append", default=[])
    ap.add_argument("--size", type=int, default=220)
    ap.add_argument("--cols", type=int, default=6)
    ap.add_argument("--out", default="")
    ap.add_argument("--yaw", type=float, default=0.6)
    ap.add_argument("--pitch", type=float, default=0.32)
    a = ap.parse_args()
    sp = R.SETS[a.set]
    if a.source == "assets":
        tdir = os.path.join(ROOT, sp["dir"])
    else:
        tdir = os.path.join(R.ORIG, a.set)
    names = sorted(f[:-len(sp["ext"])] for f in os.listdir(tdir) if f.endswith(sp["ext"]))
    if a.model:
        names = [n for n in names if n in a.model]
    paths = [os.path.join(tdir, n + sp["ext"]) for n in names]
    ims = []
    for p in paths:
        try:
            ims.append((os.path.basename(p).rsplit(".", 1)[0], render(p, a.size, yaw=a.yaw, pitch=a.pitch)))
        except Exception as e:
            print("Fehler bei", p, e)
    cols = a.cols
    rows = (len(ims) + cols - 1) // cols
    lab = 20
    sheet = Image.new("RGB", (cols * a.size, rows * (a.size + lab)), (16, 16, 18))
    dr = ImageDraw.Draw(sheet)
    for i, (n, im) in enumerate(ims):
        x, y = (i % cols) * a.size, (i // cols) * (a.size + lab)
        sheet.paste(im, (x, y))
        dr.text((x + 4, y + a.size + 3), n, fill=(230, 230, 230))
    out = a.out or ("/tmp/prop_prev_%s_%s.png" % (a.set, a.source))
    sheet.save(out)
    print(out, len(ims), "Modelle")


if __name__ == "__main__":
    main()
