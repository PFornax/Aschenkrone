#!/usr/bin/env python3
"""Remake der Requisiten-Texturen.

Die Modelle in assets/dungeon und assets/halloween nutzen bisher eine Farb-
Palette (weiche Farbverlaeufe, 8x4 Raster). Dieses Werkzeug ersetzt die
Palette durch echte, kachelbare Material-Texturen aus assets/tex.

Ablauf je Modell:
1. Das Original liegt in build/prop_orig/<set>/ (beim ersten Lauf gesichert)
   und ist die Quelle. Neu geschriebene Modelle werden nie wieder als Quelle
   gelesen, der Lauf ist also wiederholbar.
2. Jedes Dreieck wird ueber seine UV-Mitte einer Palette-Zelle (c,r) und
   damit einem Material zugeordnet (Regeln + Schaetzung nach Farbe).
3. Die UVs werden je Material in Metern neu gelegt: Kasten-Projektion je
   Dreieck ("projection": "box" in der Regeldatei, Standard) oder die
   Originals-UVs nur skaliert ("projection": "uv"). Material "tile" ist in
   beiden Faellen die Kantenlaenge einer Texturwiederholung in Metern.
4. Das Modell wird mit einem Primitiv + Material je Materialart neu
   geschrieben. Die Materialien zeigen auf assets/tex/*_alb.jpg + *_nrm.jpg.

Benutzung:
  python3 tools/prop_remake.py --set dungeon                 # alle Modelle
  python3 tools/prop_remake.py --set dungeon --model chair   # einzelne
  python3 tools/prop_remake.py --set dungeon --report        # Zellen zeigen
"""
import argparse
import io
import json
import os
import struct
import sys
import warnings

import numpy as np
from PIL import Image

warnings.filterwarnings("ignore", category=RuntimeWarning)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIG = os.path.join(ROOT, "build", "prop_orig")

SETS = {
    "dungeon": {"dir": "assets/dungeon", "ext": ".glb", "rules": "tools/prop_rules_dungeon.json", "atlas": "{n}_dungeon_texture.png"},
    "halloween": {"dir": "assets/halloween", "ext": ".gltf", "rules": "tools/prop_rules_halloween.json", "atlas": "halloweenbits_texture.png"},
}
GRID_X, GRID_Y = 8, 4
PROJ = "box"  # "box" oder "uv", per Regeldatei ("projection") einstellbar


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

# Material -> Textur, Tint (multipliziert die Textur), Metall, Rauheit,
# tile = Meter je Texturwiederholung.
DEFAULT_MATS = {
    "wood": {"tex": "wood", "tint": [0.62, 0.47, 0.34], "metal": 0.0, "rough": 0.85, "tile": 1.1},
    "wood_dark": {"tex": "wood", "tint": [0.40, 0.30, 0.22], "metal": 0.0, "rough": 0.85, "tile": 1.1},
    "wood_old": {"tex": "wood", "tint": [0.50, 0.43, 0.36], "metal": 0.0, "rough": 0.9, "tile": 1.1},
    "wood_red": {"tex": "wood", "tint": [0.52, 0.30, 0.22], "metal": 0.0, "rough": 0.85, "tile": 1.1},
    "stone": {"tex": "rock", "tint": [0.82, 0.80, 0.77], "metal": 0.0, "rough": 0.9, "tile": 2.2},
    "stone_dark": {"tex": "rock", "tint": [0.46, 0.46, 0.48], "metal": 0.0, "rough": 0.9, "tile": 2.2},
    "stone_warm": {"tex": "rock", "tint": [0.72, 0.66, 0.58], "metal": 0.0, "rough": 0.9, "tile": 2.0},
    "brick": {"tex": "mauer", "tint": [0.80, 0.80, 0.82], "metal": 0.0, "rough": 0.9, "tile": 1.8},
    "brick_dark": {"tex": "mauer", "tint": [0.50, 0.50, 0.54], "metal": 0.0, "rough": 0.9, "tile": 1.8},
    "cobble": {"tex": "cobble", "tint": [0.62, 0.62, 0.62], "metal": 0.0, "rough": 0.9, "tile": 1.8},
    "iron": {"tex": "metal", "tint": [0.46, 0.46, 0.50], "metal": 0.75, "rough": 0.62, "tile": 0.7},
    "steel": {"tex": "metal", "tint": [0.72, 0.74, 0.78], "metal": 0.9, "rough": 0.45, "tile": 0.6},
    "gold": {"tex": "metal", "tint": [1.0, 0.74, 0.28], "metal": 1.0, "rough": 0.38, "tile": 0.5},
    "bone": {"tex": "rock", "tint": [1.0, 0.94, 0.82], "metal": 0.0, "rough": 0.8, "tile": 0.7},
    "wax": {"tex": "cloth", "tint": [1.0, 0.94, 0.80], "metal": 0.0, "rough": 0.6, "tile": 0.5},
    "cloth": {"tex": "cloth", "tint": [0.60, 0.55, 0.50], "metal": 0.0, "rough": 0.95, "tile": 0.6},
    "cloth_red": {"tex": "cloth", "tint": [0.70, 0.30, 0.26], "metal": 0.0, "rough": 0.95, "tile": 0.6},
    "rope": {"tex": "cloth", "tint": [0.72, 0.60, 0.42], "metal": 0.0, "rough": 0.95, "tile": 0.45},
    "leather": {"tex": "leather", "tint": [0.62, 0.45, 0.34], "metal": 0.0, "rough": 0.85, "tile": 0.6},
    "earth": {"tex": "gravel", "tint": [0.60, 0.52, 0.42], "metal": 0.0, "rough": 0.95, "tile": 1.0},
    "thatch": {"tex": "cloth", "tint": [0.74, 0.60, 0.36], "metal": 0.0, "rough": 0.95, "tile": 0.5},
}

CT = {5120: ("i1", 1), 5121: ("u1", 1), 5122: ("<i2", 2), 5123: ("<u2", 2), 5125: ("<u4", 4), 5126: ("<f4", 4)}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_model(path):
    if path.endswith(".glb"):
        b = open(path, "rb").read()
        l = struct.unpack("<I", b[12:16])[0]
        d = json.loads(b[20:20 + l])
        off = 20 + l
        bl = struct.unpack("<I", b[off:off + 4])[0]
        return d, b[off + 8:off + 8 + bl], None
    d = json.load(open(path))
    uri = d["buffers"][0]["uri"]
    bin_ = open(os.path.join(os.path.dirname(path), uri), "rb").read()
    return d, bin_, uri


def read_acc(d, bin_, i):
    a = d["accessors"][i]
    bv = d["bufferViews"][a["bufferView"]]
    dt, sz = CT[a["componentType"]]
    nc = NC[a["type"]]
    off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = bv.get("byteStride", 0) or sz * nc
    if stride == sz * nc:
        arr = np.frombuffer(bin_, dtype=dt, count=a["count"] * nc, offset=off).reshape(-1, nc)
    else:
        arr = np.stack([np.frombuffer(bin_, dtype=dt, count=nc, offset=off + k * stride) for k in range(a["count"])])
    if a.get("normalized"):
        arr = arr.astype(np.float64) / np.iinfo(arr.dtype).max
    return arr


def load_atlas(path, d, bin_):
    """Original-Palette: aus dem GLB eingebettet oder als Datei neben dem glTF."""
    if path.endswith(".glb"):
        img = d["images"][0]
        bv = d["bufferViews"][img["bufferView"]]
        raw = bin_[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
        im = Image.open(io.BytesIO(raw))
    else:
        im = Image.open(os.path.join(os.path.dirname(path), d["images"][0]["uri"]))
    return np.asarray(im.convert("RGB"), dtype=np.float64) / 255.0


def cell_of(uv):
    c = int(np.clip(np.floor(uv[0] * GRID_X), 0, GRID_X - 1))
    r = int(np.clip(np.floor(uv[1] * GRID_Y), 0, GRID_Y - 1))
    return "%d,%d" % (c, r)


def guess(rgb):
    """Notloesung nach Farbe (HSV), wenn keine Regel fuer eine Zelle gilt."""
    import colorsys
    h, s, v = colorsys.rgb_to_hsv(*rgb)
    h *= 360.0
    if s < 0.13:
        if v < 0.32:
            return "iron"
        if v < 0.55:
            return "stone_dark"
        return "stone"
    if h < 50 or h >= 330:
        if v > 0.72 and s < 0.45:
            return "wax"
        if s > 0.55 and 60 < v < 90 and 25 <= h < 50:
            return "gold"
        if v < 0.30:
            return "wood_dark"
        return "wood"
    if h < 70:
        if v > 0.7:
            return "bone"
        if s > 0.5:
            return "gold"
        return "rope"
    if h < 170:
        return "cloth"
    if h < 260:
        return "cloth"
    return "cloth_red"


def rule_for(model_rules, cell, mean_rgb, used_cells):
    m = model_rules.get("models", {}).get(CUR_MODEL, {})
    cells = m.get("cells", {})
    if cell in cells:
        return cells[cell]
    return guess(mean_rgb)


def tri_data(d, bin_):
    """Alle Dreiecke aller Meshes sammeln (mit Mesh-/Primitiv-Zuordnung)."""
    meshes = []
    for mi, mesh in enumerate(d["meshes"]):
        prims = []
        for pr in mesh["primitives"]:
            at = pr["attributes"]
            pos = np.asarray(read_acc(d, bin_, at["POSITION"]), dtype=np.float64)
            uv = np.asarray(read_acc(d, bin_, at["TEXCOORD_0"]), dtype=np.float64) if "TEXCOORD_0" in at else None
            if uv is None:
                pr["_skip"] = True
                continue
            idx = read_acc(d, bin_, pr["indices"]).reshape(-1).astype(np.int64) if "indices" in pr else np.arange(len(pos), dtype=np.int64)
            nrm = np.asarray(read_acc(d, bin_, at["NORMAL"]), dtype=np.float64) if "NORMAL" in at else None
            tan = np.asarray(read_acc(d, bin_, at["TANGENT"]), dtype=np.float64) if "TANGENT" in at else None
            prims.append({"pos": pos, "uv": uv, "idx": idx.reshape(-1, 3), "nrm": nrm, "tan": tan})
        meshes.append(prims)
    return meshes


def flatten(d, bin_):
    """Weltraum-Dreiecke fuer Auswertung/Report (Node-Transformationen beachtet)."""
    # Knoten -> Weltmatrizen
    def mat_of(n):
        if "matrix" in n:
            return np.array(n["matrix"], dtype=np.float64).reshape(4, 4).T
        M = np.eye(4)
        if "scale" in n:
            M = np.diag(list(n["scale"]) + [1.0]) @ M
        if "rotation" in n:
            x, y, z, w = n["rotation"]
            R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
            M[:3, :3] = R @ M[:3, :3]
        if "translation" in n:
            M[:3, 3] += np.array(n["translation"], dtype=np.float64)
        return M
    out = []
    def walk(ni, parent):
        n = d["nodes"][ni]
        M = parent @ mat_of(n)
        if "mesh" in n:
            for pr in d["meshes"][n["mesh"]]["primitives"]:
                at = pr["attributes"]
                if "TEXCOORD_0" not in at:
                    continue
                pos = np.asarray(read_acc(d, bin_, at["POSITION"]), dtype=np.float64)
                uv = np.asarray(read_acc(d, bin_, at["TEXCOORD_0"]), dtype=np.float64)
                idx = read_acc(d, bin_, pr["indices"]).reshape(-1).astype(np.int64) if "indices" in pr else np.arange(len(pos), dtype=np.int64)
                idx = idx.reshape(-1, 3)
                wp = pos @ M[:3, :3].T + M[:3, 3]
                out.append((wp[idx], uv[idx]))
        for ch in n.get("children", []):
            walk(ch, M)
    for r in d["scenes"][d.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    return out


def analyse(setname, name, rule_json):
    sp = SETS[setname]
    model = os.path.join(ORIG, setname, name + sp["ext"])
    d, bin_, _ = read_model(model)
    A = load_atlas(model, d, bin_)
    H, W = A.shape[:2]
    rules = rule_json.get("models", {}).get(name, {})
    cells = rules.get("cells", {})
    stats = {}
    for tris, uvs in flatten(d, bin_):
        cu = uvs.mean(axis=1)
        ci = np.clip((cu * [GRID_X, GRID_Y]).astype(int), 0, [GRID_X - 1, GRID_Y - 1])
        px = np.clip((cu[:, 0] % 1.0) * W, 0, W - 1).astype(int)
        py = np.clip((cu[:, 1] % 1.0) * H, 0, H - 1).astype(int)
        col = A[py, px]
        a3 = np.linalg.norm(np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]), axis=1) / 2
        for k in range(len(tris)):
            key = "%d,%d" % (ci[k, 0], ci[k, 1])
            s = stats.setdefault(key, {"n": 0, "area": 0.0, "cols": []})
            s["n"] += 1
            s["area"] += float(a3[k])
            s["cols"].append(col[k])
    rep = {}
    print("== %s/%s" % (setname, name))
    for key in sorted(stats):
        s = stats[key]
        mean = np.mean(np.array(s["cols"]), axis=0)
        hexc = "#%02x%02x%02x" % tuple(int(round(c * 255)) for c in mean)
        mat = cells.get(key, guess(mean) + " (?)")
        print("   Zelle %-4s  %4d Dreiecke  %6.2f m2  Farbe %s  -> %s" % (key, s["n"], s["area"], hexc, mat))
        rep[key] = {"hex": hexc, "n": s["n"], "area": round(s["area"], 3)}
    return rep


def build(setname, name, rule_json, verbose=False):
    sp = SETS[setname]
    orig_path = os.path.join(ORIG, setname, name + sp["ext"])
    out_path = os.path.join(ROOT, sp["dir"], name + sp["ext"])
    d, bin_, old_uri = read_model(orig_path)
    A = load_atlas(orig_path, d, bin_)
    H, W = A.shape[:2]
    mats_all = dict(DEFAULT_MATS)
    mats_all.update(rule_json.get("materials", {}))
    mrules = rule_json.get("models", {}).get(name, {})
    cells = mrules.get("cells", {})
    default_mat = mrules.get("default")

    meshes = tri_data(d, bin_)

    # 1. Dreiecke -> Material, UV-Faktor je Material bestimmen
    rel_samples = {}
    for prims in meshes:
        for pr in prims:
            tris = pr["idx"]
            cu = pr["uv"][tris].mean(axis=1)
            ci = np.clip((cu * [GRID_X, GRID_Y]).astype(int), 0, [GRID_X - 1, GRID_Y - 1])
            px = np.clip((cu[:, 0] % 1.0) * W, 0, W - 1).astype(int)
            py = np.clip((cu[:, 1] % 1.0) * H, 0, H - 1).astype(int)
            col = A[py, px]
            mnames = []
            for k in range(len(tris)):
                key = "%d,%d" % (ci[k, 0], ci[k, 1])
                mnames.append(cells.get(key, default_mat or guess(col[k])))
            pr["mats"] = mnames
            uv = pr["uv"][tris]
            pos = pr["pos"][tris]
            for k in range(len(tris)):
                m = mnames[k]
                if mats_all.get(m, {}).get("tile") is None:
                    raise SystemExit("Unbekanntes Material %r in %s" % (m, name))
                if PROJ != "uv":
                    continue
                for a, b in ((0, 1), (1, 2), (2, 0)):
                    l3 = np.linalg.norm(pos[k, a] - pos[k, b])
                    l2 = np.linalg.norm(uv[k, a] - uv[k, b])
                    if l2 > 1e-7:
                        rel_samples.setdefault(m, []).append(l3 / l2)
    rel = {m: float(np.median(v)) for m, v in rel_samples.items()}

    # 2. Materialien anlegen
    images, textures, materials = [], [], []
    mat_index = {}
    def mat_id(m):
        if m in mat_index:
            return mat_index[m]
        spec = mats_all[m]
        tex = spec["tex"]
        imgs = []
        for suf in ("_alb.jpg", "_nrm.jpg"):
            uri = "../tex/%s%s" % (tex, suf)
            if uri not in images:
                images.append(uri)
            imgs.append(images.index(uri))
        while len(textures) <= max(imgs):
            textures.append({"sampler": 0, "source": len(images) - len(images) + 0})
        # Texturen sauber als (source=image index) fuehren
        textures[:] = [{"sampler": 0, "source": i} for i in range(len(images))]
        mat = {
            "name": "prop_" + m,
            "pbrMetallicRoughness": {
                "baseColorTexture": {"index": imgs[0]},
                # glTF-Faktoren sind linear; tint ist als sRGB-Farbe angegeben
                "baseColorFactor": [srgb_to_linear(min(1.0, spec["tint"][0])), srgb_to_linear(min(1.0, spec["tint"][1])), srgb_to_linear(min(1.0, spec["tint"][2])), 1.0],
                "metallicFactor": spec.get("metal", 0.0),
                "roughnessFactor": spec.get("rough", 0.85),
            },
            "normalTexture": {"index": imgs[1], "scale": 1.0},
        }
        materials.append(mat)
        mat_index[m] = len(materials) - 1
        return mat_index[m]

    # 3. Neue Puffer schreiben
    buf = bytearray()
    accessors, bufferViews = [], []

    def add_view(data, target=None):
        while len(buf) % 4:
            buf.append(0)
        off = len(buf)
        buf.extend(data)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(data)}
        if target is not None:
            bv["target"] = target
        bufferViews.append(bv)
        return len(bufferViews) - 1

    def add_acc(arr, ctype, atype, target=None, minmax=False):
        dt, _ = CT[ctype]
        data = np.ascontiguousarray(arr).astype(dt).tobytes()
        bv = add_view(data, target)
        acc = {"bufferView": bv, "componentType": ctype, "count": int(len(arr)) if len(arr.shape) > 1 else int(len(arr) // NC[atype]), "type": atype}
        if atype == "SCALAR":
            acc["count"] = int(len(arr))
        if minmax:
            a = np.asarray(arr)
            acc["min"] = [float(x) for x in a.min(axis=0)]
            acc["max"] = [float(x) for x in a.max(axis=0)]
        accessors.append(acc)
        return len(accessors) - 1

    new_meshes = []
    for mesh_i, prims in enumerate(meshes):
        new_prims = []
        for pr in prims:
            tris = pr["idx"]
            uv = pr["uv"]
            pos = pr["pos"]
            nrm = pr["nrm"]
            tan = pr["tan"]
            mnames = pr["mats"]
            by_mat = {}
            for k, m in enumerate(mnames):
                by_mat.setdefault(m, []).append(k)
            for m, ks in by_mat.items():
                ks = np.array(ks)
                sel = tris[ks]                     # (T,3) Original-Indizes
                spec = mats_all[m]
                if PROJ == "uv":
                    uniq, inv = np.unique(sel.reshape(-1), return_inverse=True)
                    idx = inv.reshape(-1, 3).astype(np.uint32)
                    p = pos[uniq]
                    u = uv[uniq].copy()
                    K = rel[m] / spec["tile"]
                    center = u.mean(axis=0)
                    u = (u - center) * K + 0.5
                    n_out = nrm[uniq] if nrm is not None else None
                    t_out = tan[uniq] if tan is not None else None
                else:
                    # Kasten-Projektion je Dreieck in Metern, Achse = groesste
                    # Komponente der Flaechennormale. Ecken werden je Dreieck
                    # getrennt, damit keine verzerrten Palette-UVs durchscheinen.
                    T = len(sel)
                    t3 = pos[sel]
                    p = t3.reshape(-1, 3)
                    idx = np.arange(T * 3, dtype=np.uint32).reshape(-1, 3)
                    tile = float(spec["tile"])
                    nn = np.cross(t3[:, 1] - t3[:, 0], t3[:, 2] - t3[:, 0])
                    axis = np.argmax(np.abs(nn), axis=1)
                    u = np.zeros((T, 3, 2))
                    for ax, ia, ib in ((0, 2, 1), (1, 0, 2), (2, 0, 1)):
                        k2 = axis == ax
                        if k2.any():
                            u[k2, :, 0] = t3[k2][:, :, ia] / tile
                            u[k2, :, 1] = t3[k2][:, :, ib] / tile
                    u = u.reshape(-1, 2)
                    n_out = nrm[sel].reshape(-1, 3) if nrm is not None else None
                    t_out = tan[sel].reshape(-1, 4) if tan is not None else None
                at = {"POSITION": add_acc(p, 5126, "VEC3", 34962, True),
                      "TEXCOORD_0": add_acc(u, 5126, "VEC2", 34962)}
                if n_out is not None:
                    at["NORMAL"] = add_acc(n_out, 5126, "VEC3", 34962)
                if t_out is not None:
                    at["TANGENT"] = add_acc(t_out, 5126, "VEC4", 34962)
                np_ = {"attributes": at, "indices": add_acc(idx.reshape(-1), 5125, "SCALAR", 34963), "material": mat_id(m)}
                new_prims.append(np_)
        new_prims.sort(key=lambda p: p["material"])
        new_meshes.append({"name": d["meshes"][mesh_i].get("name", "mesh%d" % mesh_i), "primitives": new_prims})

    while len(buf) % 4:
        buf.append(0)

    out = {"asset": {"version": "2.0", "generator": "Aschenkrone prop_remake"},
           "scene": d.get("scene", 0),
           "scenes": d.get("scenes", [{"nodes": [0]}]),
           "nodes": d.get("nodes", [{"mesh": 0}]),
           "materials": materials,
           "meshes": new_meshes,
           "textures": textures,
           "images": [{"uri": u} for u in images],
           "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}],
           "accessors": accessors,
           "bufferViews": bufferViews,
           "buffers": [{"byteLength": len(buf)}]}

    if sp["ext"] == ".glb":
        js = json.dumps(out, separators=(",", ":")).encode()
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(buf)
        with open(out_path, "wb") as f:
            f.write(b"glTF" + struct.pack("<II", 2, total))
            f.write(struct.pack("<I", len(js)) + b"JSON" + js)
            f.write(struct.pack("<I", len(buf)) + b"BIN\x00" + bytes(buf))
    else:
        with open(os.path.join(ROOT, sp["dir"], name + ".bin"), "wb") as f:
            f.write(buf)
        out["buffers"] = [{"byteLength": len(buf), "uri": name + ".bin"}]
        with open(out_path, "w") as f:
            json.dump(out, f, separators=(",", ":"))
    if verbose:
        print("%-28s %d Material(ien): %s" % (name, len(materials), ", ".join(sorted(mat_index))))
    return len(materials)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--set", required=True, choices=sorted(SETS))
    ap.add_argument("--model", action="append", default=[])
    ap.add_argument("--report", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args()
    sp = SETS[a.set]
    tdir = os.path.join(ROOT, sp["dir"])
    names = sorted(f[:-len(sp["ext"])] for f in os.listdir(tdir) if f.endswith(sp["ext"]))
    if a.model:
        names = [n for n in names if n in a.model]
    # Originale sichern
    odir = os.path.join(ORIG, a.set)
    os.makedirs(odir, exist_ok=True)
    atlas_dir = os.path.join(ROOT, sp["dir"])
    for n in names:
        src = os.path.join(tdir, n + sp["ext"])
        dst = os.path.join(odir, n + sp["ext"])
        if not os.path.exists(dst):
            assert os.path.exists(src), src
            import shutil
            shutil.copy2(src, dst)
            if sp["ext"] == ".gltf":
                shutil.copy2(os.path.join(atlas_dir, n + ".bin"), os.path.join(odir, n + ".bin"))
        elif not a.report:
            pass
    # Original-Atlas auch in den Backup-Ordner (fuer glTF-Modelle)
    if not os.path.exists(os.path.join(odir, "atlases")):
        os.makedirs(os.path.join(odir, "atlases"))
        import glob
        for f in glob.glob(os.path.join(atlas_dir, "*_dungeon_texture.png")) + glob.glob(os.path.join(atlas_dir, "halloweenbits_texture.png")):
            import shutil
            shutil.copy2(f, os.path.join(odir, "atlases", os.path.basename(f)))
        # glTF-Originale zeigen auf ihren Atlas im selben Ordner
        for f in glob.glob(os.path.join(odir, "*.gltf")):
            gd = json.load(open(f))
            for im in gd.get("images", []):
                if im.get("uri") and not im["uri"].startswith(".."):
                    im["uri"] = "atlases/" + os.path.basename(im["uri"])
            json.dump(gd, open(f, "w"))
    rule_json = {"materials": {}, "models": {}}
    rp = os.path.join(ROOT, sp["rules"])
    if os.path.exists(rp):
        rule_json = json.load(open(rp))
    global PROJ
    PROJ = rule_json.get("projection", "box")
    for n in names:
        if a.report:
            analyse(a.set, n, rule_json)
        else:
            global CUR_MODEL
            CUR_MODEL = n
            try:
                build(a.set, n, rule_json, verbose=not a.quiet)
            except Exception as e:
                print("FEHLER %s: %s" % (n, e))
                raise


CUR_MODEL = ""

if __name__ == "__main__":
    main()
