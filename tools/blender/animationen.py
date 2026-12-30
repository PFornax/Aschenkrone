"""Eigene Animationen der Spielfigur: Stand, Gehen, Laufen, Blocken in acht Richtungen, Parade, Sprung.
Jeder Clip entsteht viermal: mit Schild, ohne (_frei), mit Zauberstab (_stab), Stab ohne Schild (_stabfrei).

Alles wird hier berechnet (Beine und Arme per IK, Füße ohne Rutschen) und nach
assets/anim/held.glb geschrieben. Der Clipname steht im Spiel in scripts/rig.gd.

Ohne Oberfläche:   python3 tools/blender/animationen.py            (braucht das Modul bpy bzw. mathutils)
Im offenen Blender: Skript ausführen; Figur und Clips entstehen nacheinander und laufen ab.

Koordinaten wie im Spiel: x = links der Figur, y = oben, z = vorn. Winkel in Grad, Reihenfolge
(Neigung nach vorn, Drehung nach links, Kippen)."""
import json
import math
import os
import struct
import sys

from mathutils import Matrix, Quaternion, Vector

HIER = os.path.dirname(os.path.abspath(__file__))
WURZEL = os.environ.get("HELD_PROJEKT", os.path.dirname(os.path.dirname(HIER)))
QUELLE = os.path.join(WURZEL, "assets", "anim", "UAL1.glb")
ZIEL = os.path.join(WURZEL, "assets", "anim", "held.glb")
FPS = 30.0
V = Vector
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


# ---------------------------------------------------------------- Skelett aus UAL1.glb

def glb_lesen(pfad):
    b = open(pfad, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


J, BIN = glb_lesen(QUELLE)
KN = J["nodes"]
NAME = {n["name"]: i for i, n in enumerate(KN)}
ELTERN = {c: i for i, n in enumerate(KN) for c in n.get("children", [])}


def werte(acc):
    a = J["accessors"][acc]
    bv = J["bufferViews"][a["bufferView"]]
    k = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    r = struct.unpack_from("<%df" % (a["count"] * k), BIN, o)
    return [r[i * k:i * k + k] for i in range(a["count"])]


def quat(q):
    return Quaternion((q[3], q[0], q[1], q[2]))


LOK_T = [V(n.get("translation", (0, 0, 0))) for n in KN]
LOK_R = [quat(n.get("rotation", (0, 0, 0, 1))) for n in KN]
FOLGE = []                      # Eltern vor Kindern
RUHE_T, RUHE_R = {}, {}


def _ruhe(i, t, r):
    RUHE_T[i], RUHE_R[i] = t + r @ LOK_T[i], r @ LOK_R[i]
    FOLGE.append(i)
    for c in KN[i].get("children", []):
        _ruhe(c, RUHE_T[i], RUHE_R[i])


for w in J["scenes"][0]["nodes"]:
    _ruhe(w, V((0, 0, 0)), Quaternion())
KNOCHEN = [i for i in FOLGE if i in set(J["skins"][0]["joints"])]


def rt(n):
    return RUHE_T[NAME[n]]


# Finger: der Griff aus der vorhandenen Schwerthaltung
GRIFF = {}
for a in J["animations"]:
    if a["name"] == "Sword_Idle":
        for c in a["channels"]:
            if c["target"]["path"] == "rotation":
                GRIFF[c["target"]["node"]] = quat(werte(a["samplers"][c["sampler"]]["output"])[0])


# Linke Faust: die rechte gespiegelt
def spiegel(q):
    return Quaternion((q.w, q.x, -q.y, -q.z))


FAUST_L = {}
for n, i in NAME.items():
    if n.endswith("_l") and n[:-1] + "r" in NAME and NAME[n[:-1] + "r"] in GRIFF and any(w in n for w in ("thumb", "index", "middle", "ring", "pinky")):
        ir = NAME[n[:-1] + "r"]
        er, el = RUHE_R[ELTERN[ir]], RUHE_R[ELTERN[i]]
        d = er @ GRIFF[ir] @ LOK_R[ir].inverted() @ er.inverted()
        FAUST_L[i] = el.inverted() @ spiegel(d) @ el @ LOK_R[i]


# ---------------------------------------------------------------- Rechnen

def dreh(p, y=0.0, r=0.0):
    return (Quaternion(Y, math.radians(y)) @ Quaternion(X, math.radians(p)) @ Quaternion(Z, math.radians(r)))


def rahmen(a, b):
    """Drehung mit y-Achse längs a und z-Achse möglichst längs b."""
    y = a.normalized()
    z = (b - y * b.dot(y))
    if z.length < 1e-5:
        z = y.orthogonal()
    z.normalize()
    x = y.cross(z)
    return Matrix((x, y, z)).transposed().to_quaternion()


def richten(a0, b0, a, b):
    return rahmen(a, b) @ rahmen(a0, b0).inverted()


def gelenk(a, ziel, l1, l2, pol):
    """Mittleres Gelenk einer zweigliedrigen Kette. Gibt (Gelenk, erreichtes Ende, Überdehnung)."""
    d = ziel - a
    l = d.length
    m = (l1 + l2) * 0.998
    ueber = max(0.0, l - m)
    l = min(l, m)
    d.normalize()
    p = pol - d * pol.dot(d)
    p.normalize()
    c = (l1 * l1 + l * l - l2 * l2) / (2 * l1 * l)
    c = max(-1.0, min(1.0, c))
    return a + d * (l1 * c) + p * (l1 * math.sqrt(1 - c * c)), a + d * l, ueber


BRUST0 = rt("spine_03")
FUSS_H = rt("foot_l").y
BALLEN = {s: rt("ball_" + s) - rt("foot_" + s) for s in "lr"}
FERSE = V((0, -FUSS_H, -0.055))
# Klinge und Faust: Sitz der Waffe in der Hand wie Rig.grip_transform
KLINGE_LOK = V((0.0, math.sin(0.21), math.cos(0.21)))


FAUST_ORT = RUHE_R[NAME["hand_r"]] @ V((-0.025, 0.085, 0.0))        # Mitte der Faust, vom Handgelenk aus (Ruhelage)
FAUST_ACHSE = RUHE_R[NAME["hand_r"]] @ KLINGE_LOK


def fusspunkt(f, s):
    """f = (x, z, Drehung, Höhe, Neigung). Neigung > 0: Ferse hoch, dreht über den Ballen; < 0: über die Ferse."""
    x, z, yaw, h, neig = f
    q0, q = dreh(0, yaw), dreh(neig, yaw)
    piv = BALLEN[s].copy() if neig > 0 else FERSE
    if neig > 0:
        piv.y = -FUSS_H + 0.012
    return V((x, FUSS_H + h, z)) + q0 @ piv - q @ piv, q


def arm_rechts(p, cq, brust, schulter):
    """Rechter Arm mit Waffe: Drehungen von Ober-, Unterarm und Hand, dazu Handgelenk und Klingenrichtung."""
    ziel = brust + cq @ (V(p["rhand"]) - BRUST0)
    pol = cq @ V(p["rell"])
    k, ende, _ = gelenk(schulter, ziel, LOK_T[NAME["lowerarm_r"]].length, LOK_T[NAME["hand_r"]].length, pol)
    ober = richten(-X, -Z, k - schulter, (ziel - schulter).cross(pol).cross(k - schulter)) @ RUHE_R[NAME["upperarm_r"]]
    unter = (ende - k).normalized()
    kl = (cq @ V(p["klinge"])).normalized()
    hand = rahmen(kl, unter) @ rahmen(KLINGE_LOK, Y).inverted()
    r_hand = hand @ (RUHE_R[NAME["hand_r"]].inverted() @ Y)          # Handrücken
    return ober, unterarm(-X, unter, r_hand, pol) @ RUHE_R[NAME["lowerarm_r"]], hand, ende, kl


def unterarm(arm0, unter, ruecken, pol):
    ruecken = (ruecken - unter * ruecken.dot(unter)).normalized()
    frei = unter.cross(pol).normalized()                              # Unterarm ohne Drehung
    return richten(arm0, Y, unter, ruecken * 0.7 + frei * (0.3 * frei.dot(ruecken)))      # quadratisch, damit nichts umspringt


def loesen(p, warn=None):
    """Haltung (dict) -> lokale Drehungen aller Knochen und Ort des Beckens (glTF-Raum)."""
    if "quelle" in p:
        return mit_stab(p)
    R, T = {}, {}
    bq, cq, hq = dreh(*p["bec"]), dreh(*p["brust"]), dreh(*p["kopf"])
    welt = {"spine_01": bq.slerp(cq, 0.3), "spine_02": bq.slerp(cq, 0.68), "spine_03": cq,
            "neck_01": cq.slerp(hq, 0.45), "Head": hq,
            "clavicle_l": cq @ Quaternion(Z, math.radians(p["schulter"][0])) @ Quaternion(Y, math.radians(-p["schulter"][1])),
            "clavicle_r": cq @ Quaternion(Z, math.radians(-p["schulter"][2])) @ Quaternion(Y, math.radians(p["schulter"][3]))}
    fertig = {}
    for i in FOLGE:
        n = KN[i]["name"]
        e = ELTERN.get(i)
        if e is None:
            R[i], T[i] = LOK_R[i], LOK_T[i]
            continue
        T[i] = T[e] + R[e] @ LOK_T[i]
        if n == "pelvis":
            T[i] = RUHE_T[i] + V(p["pos"])
            R[i] = bq @ RUHE_R[i]
        elif n in welt:
            R[i] = welt[n] @ RUHE_R[i]
        elif n in fertig:
            R[i] = fertig[n]
        elif n.startswith("thigh_"):
            s = n[-1]
            f = p["fl" if s == "l" else "fr"]
            knoechel, fq = fusspunkt(f, s)
            seite = 1 if s == "l" else -1
            pol = dreh(0, f[2] * 0.6 + p["bec"][1] * 0.4 + seite * p["knie"][0]) @ Z
            k, ende, ueber = gelenk(T[i], knoechel, LOK_T[NAME["calf_" + s]].length, LOK_T[NAME["foot_" + s]].length, pol)
            if warn is not None and ueber > 0.004:
                warn.append((s, round(ueber, 3)))
            # Vorderseite des Beins aus der Knieachse: bleibt stetig, auch wenn der Oberschenkel über die Waagerechte steigt
            achse = (knoechel - T[i]).cross(pol).normalized()
            for b, a0, a1, von, bis in (("thigh_", "thigh_", "calf_", T[i], k), ("calf_", "calf_", "foot_", k, ende)):
                g = richten(rt(a1 + s) - rt(a0 + s), Z, bis - von, achse.cross(bis - von)) @ RUHE_R[NAME[b + s]]
                if b == "thigh_":
                    R[i] = g
                else:
                    fertig[b + s] = g
            fertig["foot_" + s] = fq @ RUHE_R[NAME["foot_" + s]]
            # Zehen bleiben beim Abrollen am Boden
            zeh = f[4] - max(0.0, min(f[4], 55.0)) * max(0.0, 1.0 - f[3] / 0.10)
            fertig["ball_" + s] = dreh(zeh, f[2]) @ RUHE_R[NAME["ball_" + s]]
        elif n.startswith("upperarm_"):
            brust = T[NAME["spine_03"]]
            if n[-1] == "r":
                R[i], fertig["lowerarm_r"], fertig["hand_r"], _, _ = arm_rechts(p, cq, brust, T[i])
                continue
            ziel = brust + cq @ (V(p["lhand"]) - BRUST0)
            pol = cq @ V(p["lell"])
            l1, l2 = LOK_T[NAME["lowerarm_l"]].length, LOK_T[NAME["hand_l"]].length
            weite, fest = p["lgriff"]
            if fest > 0.001:                                              # linke Hand fasst mit an die Waffe
                c = NAME["clavicle_r"]
                t_c = brust + R[NAME["spine_03"]] @ LOK_T[c]
                _, _, h_r, gel, kl = arm_rechts(p, cq, brust, t_c + welt["clavicle_r"] @ RUHE_R[c] @ LOK_T[NAME["upperarm_r"]])
                punkt = gel + h_r @ RUHE_R[NAME["hand_r"]].inverted() @ FAUST_ORT + kl * weite
                achse, ort = V((-FAUST_ACHSE.x, FAUST_ACHSE.y, FAUST_ACHSE.z)), V((-FAUST_ORT.x, FAUST_ORT.y, FAUST_ORT.z))
                unter = (punkt - T[i]).normalized()
                for _ in range(6):
                    hq2 = rahmen(kl, unter) @ rahmen(achse, X).inverted()
                    k, ende, ueber = gelenk(T[i], punkt - hq2 @ ort, l1, l2, pol)
                    unter = (ende - k).normalized()
                if warn is not None and ueber > 0.01 and fest > 0.99:
                    warn.append(("Hand", round(ueber, 3)))
                ziel = ziel.lerp(punkt - hq2 @ ort, fest)
            k, ende, _ = gelenk(T[i], ziel, l1, l2, pol)
            R[i] = richten(X, -Z, k - T[i], (ziel - T[i]).cross(pol).cross(k - T[i])) @ RUHE_R[i]
            unter = (ende - k).normalized()
            i_u, i_h = NAME["lowerarm_l"], NAME["hand_l"]
            q = richten(X, Y, unter, cq @ V(p["schild"]))
            u_q, h_q = q @ RUHE_R[i_u], q @ dreh(0, 0, p["lgelenk"][0]) @ RUHE_R[i_h]
            if fest > 0.001:
                u_q = u_q.slerp(unterarm(X, unter, hq2 @ Y, pol) @ RUHE_R[i_u], fest)
                h_q = h_q.slerp(hq2 @ RUHE_R[i_h], fest)
            fertig["lowerarm_l"], fertig["hand_l"] = u_q, h_q
        elif i in FAUST_L:
            R[i] = R[e] @ LOK_R[i].slerp(FAUST_L[i], p["lfinger"][0])
        else:
            R[i] = R[e] @ GRIFF.get(i, LOK_R[i])
    return oertlich(R, T)


def oertlich(R, T):
    lokal = {i: (R[ELTERN[i]].inverted() @ R[i]) for i in KNOCHEN if i in ELTERN}
    e = ELTERN[NAME["pelvis"]]
    becken = R[e].inverted() @ (T[NAME["pelvis"]] - T[e])
    return lokal, becken, R, T


# Rennen bleibt der Clip aus UAL1; für Stäbe wird nur der rechte Arm neu gesetzt
QUELLEN = {}


def quelle(name):
    if name not in QUELLEN:
        a = next(a for a in J["animations"] if a["name"] == name)
        sp = {}
        for c in a["channels"]:
            sm = a["samplers"][c["sampler"]]
            sp[c["target"]["node"], c["target"]["path"]] = ([t[0] for t in werte(sm["input"])], werte(sm["output"]))
        QUELLEN[name] = sp, max(z[-1] for z, _ in sp.values())
    return QUELLEN[name]


def mit_stab(p):
    name, t = p["quelle"]
    sp, _ = quelle(name)

    def wert(i, art, sonst):
        if (i, art) not in sp:
            return sonst
        zt, w = sp[i, art]
        j = max(0, min(len(zt) - 2, next((k for k, z in enumerate(zt) if z > t), len(zt)) - 1)) if len(zt) > 1 else 0
        if len(zt) == 1:
            return quat(w[0]) if art == "rotation" else V(w[0])
        u = max(0.0, min(1.0, (t - zt[j]) / (zt[j + 1] - zt[j])))
        if art == "rotation":
            a, b = quat(w[j]), quat(w[j + 1])
            if a.dot(b) < 0:
                b = -b
            return a.slerp(b, u)
        return V(w[j]).lerp(V(w[j + 1]), u)
    R, T, fertig = {}, {}, {}
    for i in FOLGE:
        n, e = KN[i]["name"], ELTERN.get(i)
        lt, lr = wert(i, "translation", LOK_T[i]) if n == "pelvis" else LOK_T[i], wert(i, "rotation", LOK_R[i])
        if e is None:
            R[i], T[i] = LOK_R[i], LOK_T[i]
            continue
        T[i] = T[e] + R[e] @ lt
        R[i] = fertig[n] if n in fertig else R[e] @ (GRIFF.get(i, lr) if n.endswith("_r") and n.startswith(("thumb", "index", "middle", "ring", "pinky")) else lr)
        if n == "upperarm_r":
            b = NAME["spine_03"]
            cq = R[b] @ RUHE_R[b].inverted()
            R[i], fertig["lowerarm_r"], fertig["hand_r"], _, _ = arm_rechts(p, cq, T[b], T[i])
    return oertlich(R, T)


# ---------------------------------------------------------------- Haltungen

def mit(grund, **neu):
    p = dict(grund)
    p.update(neu)
    return p


def plus(a, b):
    return tuple(x + y for x, y in zip(a, b))


def misch(a, b, k):
    return {n: tuple(x + (y - x) * k for x, y in zip(a[n], b[n])) for n in a}


# Ruhiger Stand: Gewicht hinten rechts, linker Fuß vor, Klinge gesenkt, Schild vor der Hüfte
STAND = {
    "pos": (-0.018, -0.045, 0.02), "bec": (3, -14, -1.5), "brust": (7, -17, 1.0), "kopf": (6, -3, 0),
    "fl": (0.125, 0.15, 8, 0, 0), "fr": (-0.15, -0.12, -34, 0, 0), "knie": (5,),
    "schulter": (-3, 3, -5, 0),
    "rhand": (-0.35, 0.86, 0.07), "rell": (-0.55, -0.1, -0.85), "klinge": (-0.12, -0.44, 0.88),
    "lhand": (0.26, 1.04, 0.28), "lell": (0.4, -0.6, -0.7), "schild": (0.93, 0.12, 0.30), "lgelenk": (0,),
    "lgriff": (0.0, 0.0), "lfinger": (1.0,),          # Abstand der linken Hand auf dem Griff und wie fest sie dort sitzt
}

# Deckung: tiefer Stand, Schild vor der linken Brust, Klinge aufrecht davor rechts
DECKUNG = mit(STAND,
    pos=(0.0, -0.105, 0.03), bec=(8, -20, 0), brust=(14, -16, 0), kopf=(5, 0, 0),
    fl=(0.13, 0.20, 6, 0, 0), fr=(-0.17, -0.20, -42, 0, 0), knie=(8,),
    schulter=(4, 10, 2, 8),
    rhand=(-0.27, 1.17, 0.38), rell=(-0.75, -0.6, -0.2), klinge=(0.30, 0.93, 0.22),
    lhand=(0.07, 1.33, 0.33), lell=(0.7, -0.8, -0.2), schild=(0.42, 0.28, 0.90))


def atem(t, dauer, n=1):
    return math.sin(2 * math.pi * n * t / dauer)


def stand(t, d, grund=STAND):
    a, g = atem(t, d, 2), atem(t - 0.9, d, 1)          # Atem und langsames Verlagern
    b = atem(t - 0.35, d, 2)
    p = dict(grund)
    p["pos"] = plus(p["pos"], (0.005 * g, 0.0022 * a, 0))
    p["bec"] = plus(p["bec"], (0, 0.5 * g, 0.25 * g))
    p["brust"] = plus(p["brust"], (-0.7 * a, 0.7 * g, 0))
    p["kopf"] = plus(p["kopf"], (0.25 * b, 1.1 * atem(t - 1.6, d, 1), 0))
    p["schulter"] = plus(p["schulter"], (0.9 * a, 0, 0.9 * a, 0))
    p["rhand"] = plus(p["rhand"], (0, 0.002 * b, 0.002 * g))
    p["lhand"] = plus(p["lhand"], (0, 0.002 * a, 0.003 * g))
    p["klinge"] = plus(p["klinge"], (0.006 * g, 0.010 * b, 0))
    return p


def deckung(t, d, grund=DECKUNG):
    a, b = atem(t, d), atem(t - 0.3, d)
    p = dict(grund)
    p["pos"] = plus(p["pos"], (0, 0.003 * a, 0))
    p["brust"] = plus(p["brust"], (-0.7 * a, 0, 0))
    p["schulter"] = plus(p["schulter"], (0.8 * a, 0, 0.8 * a, 0))
    p["klinge"] = plus(p["klinge"], (0.006 * b, 0, 0.012 * b))
    return p


# ---------------------------------------------------------------- Gangarten

def glatt(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


def kurve(punkte, u):
    """Weiche Kurve durch [(u, Wert), ...] ohne Überschwingen."""
    for (a, va), (b, vb) in zip(punkte, punkte[1:]):
        if u <= b:
            return va + (vb - va) * glatt((u - a) / (b - a))
    return punkte[-1][1]


def schritt(g, ph, richtung):
    """Fuß in Laufrichtung: (Weg, Höhe, Neigung). ph 0 = Aufsetzen. In der Standphase läuft er genau mit dem Boden."""
    v, d, vorn = g["v"] * g["T"], g["stand"], g["vorn"]
    ruecklauf = richtung < 0
    if ph < d:
        k = ph / d
        weg = vorn - v * ph
        if ruecklauf:
            neig = kurve([(0, g["ab"] * 0.45), (0.3, 0), (0.75, 0), (1, -8)], k)
        else:
            neig = kurve([(0, g["auf"]), (0.22, 0), (g["loesen"], 0), (1.0, g["ab"])], k)
        return weg, 0.0, neig
    u = (ph - d) / (1 - d)
    a, b = vorn - v * d, vorn
    m = -v * (1 - d) * g.get("nach", 0.5)              # Schwung an beiden Enden
    h00, h10 = 2 * u ** 3 - 3 * u * u + 1, u ** 3 - 2 * u * u + u
    h01, h11 = 1 - h00, u ** 3 - u * u
    weg = h00 * a + h10 * m + h01 * b + h11 * m
    hub = g["hub"] * math.sin(math.pi * u ** g.get("frueh", 0.75)) ** 1.3
    if ruecklauf:
        neig = kurve([(0, -8), (0.4, 18), (1, g["ab"] * 0.45)], u)
    else:
        neig = kurve([(0, g["ab"]), (0.28, g["ab"] * g.get("kick", 1.1)), (0.8, g["auf"] * 0.8), (1, g["auf"])], u)
    return weg, hub, neig


def takt(g, winkel):
    """Dauer eines Doppelschritts: seitlich und rückwärts kürzere, schnellere Schritte."""
    return round(g["T"] * (1.0 - (1.0 - g.get("kurz", 1.0)) * min(1.0, abs((winkel + 180) % 360 - 180) / 90)) * FPS) / FPS


def gang(g, grund, winkel):
    """Zyklische Bewegung in Richtung winkel (0 = vorn, 90 = links, 180 = zurück)."""
    w = (winkel + 180) % 360 - 180
    zurueck = abs(w) > 100
    huefte = (w - math.copysign(180, w)) if zurueck else w
    if abs(w) == 180:
        huefte = 0.0
    seit = abs(math.sin(math.radians(w)))
    huefte = max(-g["huefte"], min(g["huefte"], huefte * 0.75))
    r = dreh(0, w) @ Z
    vz = -1.0 if zurueck else 1.0
    g = dict(g, T=takt(g, winkel))
    if zurueck or seit > 0.5:                          # kürzerer Hub, flacheres Abrollen
        g["hub"] *= 0.62
        g["ab"] *= 0.55 if not zurueck else 0.7
        g["auf"] *= 0.35
    g["vorn"] = g["vorn"] + (g["v"] * g["T"] * g["stand"] * 0.5 - g["vorn"]) * (1.0 if zurueck else seit * 0.8)
    hq = dreh(0, huefte)

    def pose(t, d):
        ph = (t / d) % 1.0
        p = dict(grund)
        mitte = g["stand"] / 2
        s1 = math.cos(2 * math.pi * (ph - g.get("vor", 0.0)))              # +1: linker Fuß setzt vorn auf
        auf = math.cos(4 * math.pi * (ph - mitte)) * g["wippen"]           # Hoch und Tief je Schritt
        last = math.cos(2 * math.pi * (ph - mitte))                        # +1: links trägt
        k = math.cos(math.radians(w))
        for s, n, ver in (("l", "fl", 0.0), ("r", "fr", 0.5)):
            weg, hub, neig = schritt(g, (ph + ver) % 1.0, vz)
            seite = 1 if s == "l" else -1
            o = hq @ V((seite * g["spur"], 0, seite * g.get("staffel", 0.0))) + r * weg
            p[n] = (o.x, o.z + g.get("z", 0.0), huefte + seite * g["fuss"], hub, neig)
        p["knie"] = (g.get("knie", 3),)
        p["pos"] = (last * g["wiegen"], g["tief"] + auf, g.get("zp", 0.0) + g.get("vorpos", 0.0) * k)
        neig = g["neigung"] * k
        p["bec"] = (neig * 0.55 + g.get("grundneigung", 0), huefte - s1 * g["beckendreh"] * k, -last * g["kippen"] - g["neigung"] * 0.3 * math.sin(math.radians(w)))
        ruck = math.cos(4 * math.pi * (ph - g.get("ruck", 0.06)))
        p["brust"] = (grund["brust"][0] * g["halt"] + neig + ruck * g.get("nicken", 1.2),
                      grund["brust"][1] * g["halt"] + s1 * g["brustdreh"] * k,
                      last * g["kippen"] * 0.5 - g["neigung"] * 0.5 * math.sin(math.radians(w)))
        p["kopf"] = (g.get("blick", 4) + ruck * 0.5, s1 * 1.0, last * g.get("kopfkippen", 0.0))
        s2 = math.cos(2 * math.pi * (ph - g.get("vor", 0.0) - 0.05))       # Arme folgen etwas später
        s3 = math.cos(2 * math.pi * (ph - g.get("vor", 0.0) - 0.13))       # Klinge und Schultern noch etwas mehr
        a, b = g["arm_r"] * s2, g["arm_l"] * s2
        fall = -math.cos(4 * math.pi * (ph - mitte - 0.07)) * g["wippen"] * g.get("traeg", 0.6)
        p["rhand"] = plus(grund["rhand"], (-0.02 * s2 * g["arm_r"] * 10, abs(a) * 0.35 + fall * -1, a))
        p["klinge"] = plus(grund["klinge"], (0, g.get("klingenschwung", 0.0) * s3 - fall * 2.0, 0))
        p["lhand"] = plus(grund["lhand"], (0.15 * b, -b * g.get("arm_heb", 0.25) - fall, -b))
        sh = g.get("schulter", 0.0)                                        # Schultern gehen mit den Armen und federn
        p["schulter"] = plus(grund["schulter"], (-fall * 60 * sh, -s3 * 5 * sh, -fall * 60 * sh, s3 * 5 * sh))
        p["schild"] = plus(grund["schild"], (0, -fall, 0))
        return p
    return pose


# Haltung der Arme beim Gehen und Laufen
TRAGEN = mit(STAND, brust=(6, -8, 0),
    rhand=(-0.37, 0.90, 0.03), rell=(-0.5, 0.0, -0.9), klinge=(-0.20, -0.42, 0.88),
    lhand=(0.24, 1.15, 0.28), lell=(0.4, -0.7, -0.6), schild=(0.86, 0.15, 0.50))
LAUFEN = mit(TRAGEN,
    rhand=(-0.40, 0.94, -0.02), klinge=(-0.30, -0.36, 0.88), rell=(-0.45, 0.1, -0.9),
    lhand=(0.18, 1.24, 0.29), lell=(0.45, -0.8, -0.5), schild=(0.78, 0.22, 0.62), schulter=(0, 4, -3, 0))

GEHEN = dict(v=1.65, T=0.98, stand=0.60, vorn=0.36, hub=0.075, auf=-18, ab=56, loesen=0.42, spur=0.085, fuss=7,
             wippen=0.016, tief=-0.050, wiegen=0.022, neigung=3.0, beckendreh=6, brustdreh=5, kippen=2.4, halt=0.8,
             arm_r=0.07, arm_l=0.025, huefte=45, klingenschwung=0.05, nicken=0.6)
# Schwerer, lockerer Trab: der Rumpf arbeitet gegen das Becken, das Gewicht fällt in jeden Schritt
LAUF = dict(kurz=0.80, v=3.8, T=0.78, stand=0.36, vorn=0.31, hub=0.25, auf=-12, ab=58, loesen=0.42, spur=0.075, fuss=6,
            wippen=-0.034, tief=-0.128, wiegen=0.024, neigung=24.0, beckendreh=12, brustdreh=15, kippen=4.5, halt=0.25,
            arm_r=0.22, arm_l=0.09, huefte=52, klingenschwung=0.20, frueh=0.62, kick=1.35, nicken=2.8, ruck=0.10, blick=8,
            vor=-0.04, nach=0.35, schulter=1.0, kopfkippen=-1.2, traeg=0.75, zp=-0.015)
WACHE = dict(kurz=0.90, v=2.2, T=0.80, stand=0.54, vorn=0.40, hub=0.085, auf=-12, ab=36, loesen=0.55, spur=0.12, fuss=9,
             wippen=0.010, tief=-0.115, wiegen=0.018, neigung=4.0, beckendreh=5, brustdreh=2, kippen=1.4, halt=1.0,
             arm_r=0.010, arm_l=0.010, huefte=50, grundneigung=5, knie=6, nicken=0.5, blick=5, traeg=0.8)
RICHTUNG = {"vor": 0, "vor_l": 45, "l": 90, "rueck_l": 135, "rueck": 180, "rueck_r": -135, "r": -90, "vor_r": -45}


# ---------------------------------------------------------------- Einzelne Bewegungen

def folge(keys):
    """Haltungen zu Zeiten, dazwischen weiche Kurven (monotone Tangenten, kein Überschwingen)."""
    def pose(t, _d):
        for i in range(len(keys) - 1):
            if t <= keys[i + 1][0] + 1e-9:
                break
        t0, a = keys[i]
        t1, b = keys[i + 1]
        h = t1 - t0
        u = max(0.0, min(1.0, (t - t0) / h))
        aus = {}
        for n in a:
            w = []
            for j in range(len(a[n])):
                def steig(k):
                    if k == 0 or k == len(keys) - 1:
                        return 0.0
                    l = (keys[k][1][n][j] - keys[k - 1][1][n][j]) / (keys[k][0] - keys[k - 1][0])
                    r = (keys[k + 1][1][n][j] - keys[k][1][n][j]) / (keys[k + 1][0] - keys[k][0])
                    return 0.0 if l * r <= 0 else 2 * l * r / (l + r)
                va, vb = a[n][j], b[n][j]
                w.append((2 * u ** 3 - 3 * u * u + 1) * va + (u ** 3 - 2 * u * u + u) * h * steig(i)
                         + (3 * u * u - 2 * u ** 3) * vb + (u ** 3 - u * u) * h * steig(i + 1))
            aus[n] = tuple(w)
        return aus
    return pose


# Parade: Klinge schnellt vor den Körper, danach sinkt die Figur in die Deckung
P_VOR = mit(DECKUNG, pos=(0, -0.085, 0.02), brust=(9, -30, 0), bec=(6, -24, 0),
    rhand=(-0.30, 1.02, 0.28), klinge=(-0.10, 0.62, 0.78), lhand=(0.12, 1.28, 0.31))
P_SCHLAG = mit(DECKUNG, pos=(0, -0.120, 0.055), bec=(9, -10, 0), brust=(15, 6, -2), kopf=(5, 1, 0),
    schulter=(2, 6, 6, 16), rhand=(-0.13, 1.40, 0.46), klinge=(0.78, 0.58, 0.22), rell=(-0.85, -0.45, 0.0),
    lhand=(0.18, 1.24, 0.25), schild=(0.66, 0.20, 0.72))
# Abwehr A: Schlag prallt nach rechts oben ab. B: nach links unten
A_TREFFER = mit(P_SCHLAG, pos=(-0.01, -0.150, -0.035), bec=(4, -20, 0), brust=(3, -24, 3), kopf=(8, -5, 2),
    rhand=(-0.30, 1.36, 0.33), klinge=(-0.50, 0.84, 0.10), schulter=(2, 6, 12, 4))
A_AUS = mit(P_SCHLAG, pos=(0, -0.135, -0.015), bec=(6, -24, 0), brust=(8, -30, 2), kopf=(6, -3, 0),
    rhand=(-0.38, 1.27, 0.22), klinge=(-0.66, 0.70, 0.22), schulter=(2, 6, 8, 2))
B_TREFFER = mit(P_SCHLAG, pos=(0.01, -0.155, -0.03), bec=(6, -6, 0), brust=(8, 12, -4), kopf=(8, 3, -2),
    rhand=(-0.05, 1.18, 0.46), klinge=(0.85, 0.30, 0.42), schulter=(4, 2, 4, 18),
    lhand=(0.32, 1.16, 0.14), schild=(0.88, 0.06, 0.44))
B_AUS = mit(B_TREFFER, pos=(0.005, -0.135, 0.0), brust=(12, 16, -3), rhand=(-0.03, 1.04, 0.45), klinge=(0.86, 0.02, 0.50))

# Block ohne Parade: der Schild fängt den Schlag, die Figur wird zurückgedrückt
S_TREFFER = mit(DECKUNG, pos=(0, -0.150, -0.045), bec=(1, -24, 0), brust=(2, -28, 0), kopf=(12, -2, 0),
    lhand=(0.08, 1.27, 0.25), schild=(0.36, 0.22, 0.90), rhand=(-0.31, 1.10, 0.28), klinge=(0.10, 0.96, 0.05), schulter=(9, 0, 6, 0))

# Sprung aus dem Lauf: rechts abdrücken, Knie hoch, zur Landung strecken
J_AB = mit(LAUFEN, pos=(0, -0.015, 0.05), bec=(10, 6, 0), brust=(15, -10, 0), kopf=(2, 0, 0),
    fl=(0.09, 0.30, 3, 0.34, 18), fr=(-0.09, -0.34, -6, 0.02, 62), knie=(4,),
    rhand=(-0.37, 1.04, 0.14), klinge=(-0.30, -0.25, 0.90), lhand=(0.24, 1.26, 0.24), schulter=(6, 0, 6, 0))
J_HOCH = mit(J_AB, pos=(0, 0.0, 0.03), bec=(14, 4, 0), brust=(24, -12, 0), kopf=(6, 0, 0),
    fl=(0.10, 0.27, 5, 0.43, 14), fr=(-0.10, -0.24, -8, 0.36, 52), knie=(7,),
    rhand=(-0.45, 1.12, 0.02), klinge=(-0.46, -0.22, 0.84), lhand=(0.29, 1.30, 0.24), schild=(0.80, 0.22, 0.52))
J_AB2 = mit(J_HOCH, pos=(0, 0.0, 0.0), bec=(6, 0, 0), brust=(15, -10, 0),
    fl=(0.10, 0.33, 4, 0.10, -6), fr=(-0.11, -0.14, -10, 0.17, 30),
    rhand=(-0.45, 1.06, 0.02), klinge=(-0.40, -0.26, 0.86))
L_KONTAKT = mit(LAUFEN, pos=(0, -0.10, 0.02), bec=(10, -6, 0), brust=(18, -12, 0), kopf=(4, 0, 0),
    fl=(0.10, 0.28, 4, 0, -4), fr=(-0.12, -0.12, -12, 0, 22), knie=(8,), rhand=(-0.43, 1.02, 0.04), klinge=(-0.36, -0.20, 0.90))
L_TIEF = mit(L_KONTAKT, pos=(0, -0.250, 0.05), bec=(20, -8, 0), brust=(33, -14, 0), kopf=(8, 0, 0),
    fl=(0.11, 0.28, 6, 0, 0), fr=(-0.13, -0.12, -14, 0, 34), knie=(12,),
    rhand=(-0.42, 0.90, 0.10), klinge=(-0.34, -0.10, 0.93), lhand=(0.20, 1.20, 0.30), schulter=(-4, 4, -6, 4))
L_AUF = mit(STAND, pos=(-0.01, -0.095, 0.03), bec=(8, -12, 0), brust=(14, -16, 0), fl=(0.12, 0.22, 7, 0, 0),
    fr=(-0.145, -0.12, -26, 0, 4))


def fallen(t, d):
    a, b = atem(t, d), atem(t - d / 4, d)
    return mit(J_HOCH, pos=(0, 0, 0), bec=(6, 0, 0), brust=(12 + a, -8, 0), kopf=(14, 0, 0),
        fl=(0.13, 0.16 + 0.02 * a, 8, 0.16 + 0.015 * b, 22), fr=(-0.13, -0.14 - 0.02 * a, -12, 0.24 - 0.015 * b, 40),
        rhand=(-0.48, 1.14 + 0.01 * a, 0.03), klinge=(-0.55, -0.15, 0.80), lhand=(0.42, 1.18 + 0.012 * b, 0.20), schild=(0.75, 0.55, 0.30),
        lell=(0.4, -0.5, -0.8))


# ---------------------------------------------------------------- Ohne Schild, mit Stab

# Ohne Schild hängt der linke Arm frei und schwingt mit; im Block fasst er mit an die Waffe.
# Stäbe und Speere werden aufrecht getragen, damit die Spitze nicht über den Boden schleift.
def links(hand, ell=(0.35, -0.05, -1.0), ruecken=(0.95, 0.0, 0.25)):
    return dict(lhand=hand, lell=ell, schild=ruecken, lfinger=(0.42,))


def rechts(hand, klinge, ell=(-0.55, -0.45, -0.75)):
    return dict(rhand=hand, klinge=klinge, rell=ell)


FREI = {
    "stand": links((0.33, 0.865, 0.05)), "gehen": links((0.33, 0.875, 0.05)),
    "laufen": links((0.30, 1.03, 0.10), (0.30, -0.15, -1.0), (0.95, 0.15, 0.1)),
    "ab": links((0.34, 1.08, 0.30)), "hoch": links((0.50, 1.20, 0.10), (0.3, -0.5, -0.9)), "ab2": links((0.47, 1.10, 0.10), (0.3, -0.5, -0.9)),
    "kontakt": links((0.45, 1.05, 0.12)), "tief": links((0.34, 0.92, 0.24)), "auf": links((0.33, 0.89, 0.10)),
    "fall": links((0.53, 1.24, 0.08), (0.3, -0.6, -0.8)),
}
STAB = {
    "stand": rechts((-0.36, 1.08, 0.20), (-0.07, 0.98, 0.14)), "gehen": rechts((-0.36, 1.10, 0.18), (-0.08, 0.97, 0.20)),
    "laufen": rechts((-0.35, 1.15, 0.17), (-0.15, 0.98, 0.10)),
    "ab": rechts((-0.35, 1.17, 0.22), (-0.17, 0.96, 0.16)), "hoch": rechts((-0.42, 1.23, 0.12), (-0.24, 0.96, 0.02)),
    "ab2": rechts((-0.42, 1.18, 0.12), (-0.20, 0.97, 0.08)), "kontakt": rechts((-0.40, 1.12, 0.14), (-0.18, 0.96, 0.10)),
    "tief": rechts((-0.38, 1.10, 0.22), (-0.14, 0.97, 0.05)), "auf": rechts((-0.36, 1.09, 0.20), (-0.09, 0.97, 0.20)),
    "fall": rechts((-0.45, 1.24, 0.08), (-0.30, 0.92, 0.12)),
}
# Zweihändig: Klinge quer vor Brust und Gesicht, linke Hand am Griffende
K2 = dict(lgriff=(-0.105, 1.0), lell=(0.7, -0.9, 0.0), rell=(-0.8, -0.75, 0.0))
D_KLINGE = mit(DECKUNG, bec=(8, -12, 0), brust=(13, -6, 0), rhand=(-0.02, 1.15, 0.30), klinge=(0.42, 0.89, 0.14), **K2)
KLINGE2 = {
    "d": D_KLINGE,
    "vor": mit(P_VOR, rhand=(-0.08, 1.05, 0.25), klinge=(0.05, 0.80, 0.55), **K2),
    "schlag": mit(P_SCHLAG, **dict(K2, rhand=(0.00, 1.32, 0.36), klinge=(0.78, 0.60, 0.16))),
    "a1": mit(A_TREFFER, rhand=(-0.13, 1.30, 0.27), klinge=(-0.42, 0.88, 0.08), **K2),
    "a2": mit(A_AUS, rhand=(-0.15, 1.20, 0.24), klinge=(-0.55, 0.80, 0.18), **K2),
    "b1": mit(B_TREFFER, rhand=(0.06, 1.18, 0.33), klinge=(0.85, 0.30, 0.42), **K2),
    "b2": mit(B_AUS, rhand=(0.06, 1.08, 0.33), klinge=(0.86, 0.02, 0.50), **K2),
    "s": mit(S_TREFFER, brust=(3, -10, 0), bec=(1, -14, 0), rhand=(-0.02, 1.14, 0.21), klinge=(0.44, 0.88, -0.14), **K2),
}
# Stab: Hände weit auseinander, der Schaft fängt den Schlag
S2 = dict(lgriff=(0.40, 1.0), lell=(0.8, -0.7, 0.0), rell=(-0.85, -0.6, 0.0))
D_STAB = mit(DECKUNG, bec=(8, -14, 0), brust=(13, -10, 0), rhand=(-0.21, 1.06, 0.33), klinge=(0.52, 0.85, 0.06), **S2)
STAB2 = {
    "d": D_STAB,
    "vor": mit(P_VOR, rhand=(-0.24, 1.00, 0.24), klinge=(0.36, 0.92, 0.10), **S2),
    "schlag": mit(P_SCHLAG, **dict(S2, rhand=(-0.24, 1.20, 0.43), klinge=(0.82, 0.56, 0.08))),
    "a1": mit(A_TREFFER, rhand=(-0.26, 1.18, 0.33), klinge=(0.60, 0.80, -0.04), **S2),
    "a2": mit(A_AUS, rhand=(-0.28, 1.10, 0.28), klinge=(0.50, 0.86, -0.06), **S2),
    "b1": mit(B_TREFFER, **dict(S2, rhand=(-0.21, 1.14, 0.38), klinge=(0.95, 0.28, 0.10))),
    "b2": mit(B_AUS, **dict(S2, rhand=(-0.19, 1.05, 0.38), klinge=(0.96, 0.16, 0.14))),
    "s": mit(S_TREFFER, brust=(3, -14, 0), bec=(1, -16, 0), rhand=(-0.22, 1.05, 0.23), klinge=(0.52, 0.84, -0.14), **S2),
}
MIT_SCHILD = {"d": DECKUNG, "vor": P_VOR, "schlag": P_SCHLAG, "a1": A_TREFFER, "a2": A_AUS, "b1": B_TREFFER, "b2": B_AUS, "s": S_TREFFER}
SCHILD_STAB = dict(MIT_SCHILD, d=mit(DECKUNG, **rechts((-0.32, 1.14, 0.24), (0.02, 0.98, 0.16), (-0.7, -0.6, -0.4))),
    s=mit(S_TREFFER, **rechts((-0.34, 1.10, 0.18), (-0.04, 0.99, 0.02), (-0.7, -0.6, -0.4))))


# Name: (Dauer, Schleife, Haltung(t, Dauer)). Endungen: _frei ohne Schild, _stab mit Stab, _stabfrei beides
CLIPS = {}


def bauen(endung, frei, stab):
    def arme(lage):
        return {**(FREI[lage] if frei else {}), **(STAB[lage] if stab else {})}

    def neu(name, dauer, schleife, pose):
        CLIPS[name + endung] = (dauer, schleife, pose)
    ruhe, tragen, laufen_ = mit(STAND, **arme("stand")), mit(TRAGEN, **arme("gehen")), mit(LAUFEN, **arme("laufen"))
    geh, lauf = dict(GEHEN), dict(LAUF)
    if frei:
        geh.update(arm_l=0.15, arm_heb=0.30)
        lauf.update(arm_l=0.23, arm_heb=0.60)
    if stab:
        geh.update(arm_r=0.05, klingenschwung=0.0)
        lauf.update(arm_r=0.10, klingenschwung=0.0)
    neu("Held_Idle", 7.0, True, lambda t, d: stand(t, d, ruhe))
    neu("Held_Gehen", takt(geh, 0), True, gang(geh, tragen, 0))
    for n, w in RICHTUNG.items():
        neu("Held_Lauf_" + n, takt(lauf, w), True, gang(lauf, laufen_, w))
    k = (STAB2 if stab else KLINGE2) if frei else (SCHILD_STAB if stab else MIT_SCHILD)
    neu("Held_Block", 3.6, True, lambda t, d: deckung(t, d, k["d"]))
    for n, w in RICHTUNG.items():
        neu("Held_Block_" + n, takt(WACHE, w), True, gang(WACHE, k["d"], w))
    neu("Held_Parade", 0.40, False, folge([(0, k["vor"]), (0.085, k["schlag"]), (0.17, k["schlag"]), (0.40, k["d"])]))
    neu("Held_Abwehr_A", 0.52, False, folge([(0, k["schlag"]), (0.045, k["a1"]), (0.15, k["a2"]), (0.24, k["a2"]), (0.52, k["d"])]))
    neu("Held_Abwehr_B", 0.52, False, folge([(0, k["schlag"]), (0.045, k["b1"]), (0.15, k["b2"]), (0.24, k["b2"]), (0.52, k["d"])]))
    neu("Held_Blocktreffer", 0.45, False, folge([(0, k["d"]), (0.055, k["s"]), (0.16, k["s"]), (0.45, k["d"])]))
    ab, hoch, ab2 = mit(J_AB, **arme("ab")), mit(J_HOCH, **arme("hoch")), mit(J_AB2, **arme("ab2"))
    neu("Held_Sprung", 0.52, False, folge([(0, ab), (0.08, ab), (0.26, hoch), (0.52, ab2)]))
    kon, tief, auf = mit(L_KONTAKT, **arme("kontakt")), mit(L_TIEF, **arme("tief")), mit(L_AUF, **arme("auf"))
    neu("Held_Landung", 0.55, False, folge([(0, kon), (0.09, tief), (0.17, tief), (0.38, auf), (0.55, ruhe)]))
    neu("Held_Fall", 0.9, True, lambda t, d: mit(fallen(t, d), **arme("fall")))
    if stab:
        _, dauer = quelle("Sprint")

        def rennen(t, d):
            s = math.cos(2 * math.pi * t / d)
            return dict(quelle=("Sprint", t), rhand=(-0.35, 1.17, 0.18 + 0.05 * s), klinge=(-0.20, 0.96, -0.16 + 0.05 * s), rell=(-0.6, -0.5, -0.7))
        neu("Held_Sprint", dauer, True, rennen)


for endung, frei, stab in (("", False, False), ("_frei", True, False), ("_stab", False, True), ("_stabfrei", True, True)):
    bauen(endung, frei, stab)


def backen(name):
    dauer, schleife, pose = CLIPS[name]
    fps = 10.0 if dauer > 3 else (60.0 if not schleife else FPS)
    n = max(2, round(dauer * fps))
    warn, zeiten, dreh_, ort, vor = [], [], {i: [] for i in KNOCHEN if i in ELTERN}, [], {}
    for f in range(n + 1):
        t = dauer * f / n
        lok, bec, _, _ = loesen(pose(t, dauer), warn)
        zeiten.append(t)
        ort.append(tuple(bec))
        for i, q in lok.items():
            if i in vor and vor[i].dot(q) < 0:
                q = -q
            vor[i] = q
            dreh_[i].append((q.x, q.y, q.z, q.w))
    if warn:
        print("  Bein zu kurz in", name, "max", max(w[1] for w in warn), "m,", len(warn), "mal")
    return zeiten, dreh_, ort


# ---------------------------------------------------------------- glb schreiben

def schreiben(clips, ziel):
    """Gleiches Skelett wie UAL1.glb, statt des Körpers nur ein winziges Dreieck (Godot braucht eine Haut)."""
    teile, views, accs = bytearray(), [], []

    def neu(liste, typ, comp=5126, fmt="f", grenzen=False):
        flach = [x for w in liste for x in (w if isinstance(w, (tuple, list)) else (w,))]
        while len(teile) % 4:
            teile.append(0)
        views.append({"buffer": 0, "byteOffset": len(teile), "byteLength": struct.calcsize("<%d%s" % (len(flach), fmt))})
        teile.extend(struct.pack("<%d%s" % (len(flach), fmt), *flach))
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": len(liste), "type": typ}
        if grenzen:
            sp = [w if isinstance(w, (tuple, list)) else (w,) for w in liste]
            a["min"], a["max"] = [min(s) for s in zip(*sp)], [max(s) for s in zip(*sp)]
        accs.append(a)
        return len(accs) - 1

    nodes = []
    for n in KN:
        nodes.append({k: n[k] for k in ("name", "children", "translation", "rotation", "mesh", "skin") if k in n})
        if "mesh" in n:
            nodes[-1]["mesh"], nodes[-1]["skin"] = 0, 0
    wurzel = nodes[J["scenes"][0]["nodes"][0]].pop("children")      # wie beim Import von UAL1.glb: Armature liegt ganz oben
    haut = J["skins"][0]
    ibm = J["accessors"][haut["inverseBindMatrices"]]
    o = J["bufferViews"][ibm["bufferView"]].get("byteOffset", 0) + ibm.get("byteOffset", 0)
    roh = struct.unpack_from("<%df" % (16 * ibm["count"]), BIN, o)
    ibm_neu = neu([roh[i * 16:i * 16 + 16] for i in range(ibm["count"])], "MAT4")
    netz = {"primitives": [{"attributes": {
        "POSITION": neu([(0, 1, 0), (0.001, 1, 0), (0, 1.001, 0)], "VEC3", grenzen=True),
        "JOINTS_0": neu([(1, 0, 0, 0)] * 3, "VEC4", 5121, "B"),
        "WEIGHTS_0": neu([(1.0, 0.0, 0.0, 0.0)] * 3, "VEC4")}}]}
    anims = []
    for name, (zeiten, dr, ort) in clips.items():
        zt = neu(zeiten, "SCALAR", grenzen=True)
        z0 = neu([0.0], "SCALAR", grenzen=True)
        sam, kan = [], []
        for i, w in dr.items():
            fest = all(max(abs(a - b) for a, b in zip(q, w[0])) < 1e-5 for q in w)
            sam.append({"input": z0 if fest else zt, "output": neu(w[:1] if fest else w, "VEC4"), "interpolation": "LINEAR"})
            kan.append({"sampler": len(sam) - 1, "target": {"node": i, "path": "rotation"}})
        sam.append({"input": zt, "output": neu(ort, "VEC3"), "interpolation": "LINEAR"})
        kan.append({"sampler": len(sam) - 1, "target": {"node": NAME["pelvis"], "path": "translation"}})
        anims.append({"name": name, "samplers": sam, "channels": kan})
    while len(teile) % 4:
        teile.append(0)
    g = {"asset": {"version": "2.0", "generator": "animationen.py"}, "scene": 0, "scenes": [{"nodes": wurzel}],
         "nodes": nodes, "meshes": [netz], "skins": [dict(haut, inverseBindMatrices=ibm_neu)], "animations": anims,
         "buffers": [{"byteLength": len(teile)}], "bufferViews": views, "accessors": accs}
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(ziel, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(teile)))
        f.write(struct.pack("<I4s", len(js), b"JSON") + js)
        f.write(struct.pack("<I4s", len(teile), b"BIN\0") + bytes(teile))
    print("geschrieben:", ziel, os.path.getsize(ziel) // 1024, "KB,", len(anims), "Clips")


# ---------------------------------------------------------------- Im offenen Blender zeigen

class Buehne:
    """Ritter mit Schwert und Schild in einer eigenen Szene, auf dessen Skelett die Clips gelegt werden."""

    def __init__(self):
        import bpy
        self.bpy = bpy
        self.szene = bpy.data.scenes.new("Animationen")
        if bpy.context.window:
            bpy.context.window.scene = self.szene
        self.szene.render.fps = 60
        self.arm = self.holen("ritter/ritter.gltf")
        a = self.arm
        a.name = "Held"
        a.animation_data_create()
        self.grund = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))).to_4x4()      # Spiel (y oben) -> Blender (z oben)
        welt = a.matrix_world.inverted() @ self.grund
        self.welt = welt
        # Der Import dreht Knochen auf Wunsch um; der Unterschied ist je Knochen fest
        self.fest = {}
        for i in KNOCHEN:
            b = a.data.bones.get(KN[i]["name"])
            if b:
                ruhe = welt @ Matrix.Translation(RUHE_T[i]) @ RUHE_R[i].to_matrix().to_4x4()
                self.fest[i] = ruhe.inverted() @ b.matrix_local
        self.anhaengen()
        self.boden()

    def holen(self, pfad):
        bpy = self.bpy
        alt = set(bpy.data.objects)
        # Eine ältere "glTF Material Output"-Gruppe in der offenen Datei bricht den Import ab: solange beiseite legen
        gruppen = [(g, g.name) for g in bpy.data.node_groups if g.name.startswith("glTF")]
        for g, name in gruppen:
            g.name = "alt_" + name
        try:
            bpy.ops.import_scene.gltf(filepath=os.path.join(WURZEL, "assets", "models", *pfad.split("/")))
        finally:
            for g, name in gruppen:
                neu = bpy.data.node_groups.get(name)
                if neu:
                    neu.name = name + ".held"
                g.name = name
        self.neu = [o for o in bpy.data.objects if o not in alt]
        for o in self.neu:
            if o.name.startswith(("Icosphere", "stoff_")):                    # Umhang und Rock rechnet erst das Spiel
                o.hide_viewport = o.hide_render = True
        return next((o for o in self.neu if o.type == "ARMATURE"), None)

    def anhaengen(self):
        """Schwert und Schild sitzen wie in scripts/rig.gd."""
        bpy = self.bpy
        namen = {"w_longsword": None, "s_kite": None}
        for datei in ("weapons.glb", "props.glb"):
            self.holen(datei)
            for o in self.neu:
                n = o.name.split(".")[0]
                if o.type == "MESH" and n in namen and namen[n] is None:
                    namen[n] = o
                else:
                    bpy.data.objects.remove(o)
        ruhe_h, ruhe_u = RUHE_R[NAME["hand_r"]], RUHE_R[NAME["lowerarm_l"]]
        griff = Matrix(((0, 0, 1), (1, 0, 0), (0, 1, 0))) @ Matrix.Rotation(-0.21, 3, "Z")
        griff = Matrix.Translation((-0.025, 0.085, 0)) @ griff.to_4x4()
        n, h = ruhe_u.inverted() @ Y, ruhe_u.inverted() @ Z
        sch = Matrix((h.cross(n), h, n)).transposed().to_4x4()
        sch = Matrix.Translation(LOK_T[NAME["hand_l"]] * 0.72 + n * 0.10) @ sch
        for o, kn, sitz in ((namen["w_longsword"], "hand_r", griff), (namen["s_kite"], "lowerarm_l", sch)):
            if o is None:
                continue
            i = NAME[kn]
            o.parent = self.arm
            o.parent_type = "BONE"
            o.parent_bone = kn
            b = self.arm.data.bones[kn]
            # Elternraum ist das Knochenende; Netz liegt in Blender-Achsen
            o.matrix_parent_inverse = Matrix()
            o.matrix_basis = Matrix.Translation((0, -b.length, 0)) @ self.fest[i].inverted() @ sitz @ self.grund.inverted()
            m = bpy.data.materials.new(o.name + "_ansicht")
            m.diffuse_color = (0.35, 0.36, 0.40, 1)
            m.metallic, m.roughness = 0.9, 0.35
            o.data.materials.clear()
            o.data.materials.append(m)

    def boden(self):
        bpy = self.bpy
        bpy.ops.mesh.primitive_plane_add(size=6)
        bpy.context.object.name = "Boden"
        bpy.ops.object.light_add(type="SUN", rotation=(0.8, 0.3, 0.6))
        bpy.context.object.data.energy = 3

    def clip(self, name):
        bpy = self.bpy
        dauer, schleife, pose = CLIPS[name]
        n = max(2, round(dauer * (15 if dauer > 3 else 30)))
        akt = bpy.data.actions.new(name)
        akt.use_fake_user = True
        self.arm.animation_data.action = akt
        reihe = [i for i in KNOCHEN if i in self.fest and KN[i]["name"] != "root"]
        vor = {}
        for f in range(n + 1):
            _, _, R, T = loesen(pose(dauer * f / n, dauer))
            soll = {i: self.welt @ Matrix.Translation(T[i]) @ R[i].to_matrix().to_4x4() @ self.fest[i] for i in reihe}
            for i in reihe:
                kn = KN[i]["name"]
                pb = self.arm.pose.bones[kn]
                if f and any(w in kn for w in ("thumb", "index", "middle", "ring", "pinky", "leaf")):
                    continue                                                  # Finger bleiben im Griff
                e = pb.parent
                ei = NAME[e.name] if e else None
                if ei in soll:
                    lok = (e.bone.matrix_local.inverted() @ pb.bone.matrix_local).inverted() @ soll[ei].inverted() @ soll[i]
                else:
                    lok = pb.bone.matrix_local.inverted() @ soll[i]
                pb.rotation_mode = "QUATERNION"
                q = lok.to_quaternion()
                if i in vor and vor[i].dot(q) < 0:
                    q.negate()
                vor[i] = q
                pb.rotation_quaternion = q
                z = 1 + 60.0 * dauer * f / n
                pb.keyframe_insert("rotation_quaternion", frame=z)
                if kn == "pelvis":
                    pb.location = lok.to_translation()
                    pb.keyframe_insert("location", frame=z)
        self.szene.frame_start = 1
        self.szene.frame_end = max(2, round(60 * dauer) + (0 if schleife else 25))
        self.szene.frame_set(1)

    def ansicht(self):
        bpy = self.bpy
        for area in bpy.context.window.screen.areas:
            if area.type == "VIEW_3D":
                sp = area.spaces.active
                sp.shading.type = "MATERIAL"
                sp.overlay.show_bones = False
                r = sp.region_3d
                r.view_perspective = "PERSP"
                r.view_location = (0, 0, 0.95)
                r.view_distance = 4.2
                r.view_rotation = Quaternion((0, 0, 1), math.radians(35)) @ Quaternion((1, 0, 0), math.radians(80))


def zeigen(pause=3.5):
    """Baut einen Clip nach dem anderen und spielt ihn sofort ab. Am Ende wird die Datei gespeichert."""
    import bpy
    b = Buehne()
    b.ansicht()
    rest = list(CLIPS)

    def weiter():
        if not rest:
            ziel = os.environ.get("HELD_BLEND")
            if ziel:
                bpy.ops.wm.save_as_mainfile(filepath=ziel, copy=not bpy.data.filepath == "")
            print("fertig")
            return None
        n = rest.pop(0)
        b.clip(n)
        if not bpy.context.screen or not bpy.context.screen.is_animation_playing:
            with bpy.context.temp_override(window=bpy.context.window_manager.windows[0]):
                bpy.ops.screen.animation_play()
        for area in bpy.context.window_manager.windows[0].screen.areas:
            if area.type == "VIEW_3D":
                area.header_text_set("Clip %d von %d: %s" % (len(CLIPS) - len(rest), len(CLIPS), n))
        return pause
    bpy.app.timers.register(weiter, first_interval=1.0)
    return b


if __name__ == "__main__":
    try:
        import bpy
        offen = not bpy.app.background
    except ImportError:
        offen = False
    if offen:
        zeigen()
    else:
        schreiben({n: backen(n) for n in CLIPS}, ZIEL)
