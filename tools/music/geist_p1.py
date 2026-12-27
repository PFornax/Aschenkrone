#!/usr/bin/env python3
"""Komponiert die Musik der ersten Phase von Rens Blitzgeist ("Die stille Klinge im Sturm").

Eigene Komposition, d-Moll, 84 BPM, 40 Takte, nahtlos schleifend.
Instrumente: MuseScore_General (MIT) über fluidsynth, dazu selbst berechnete
Bordune, Trommelschläge, Sturm und Hall (numpy).

Aufruf (aus dem Projektordner):  python3 tools/music/geist_p1.py
Braucht: fluidsynth, musescore-general-soundfont-small, ffmpeg, numpy
"""
import os
import struct
import subprocess
import tempfile

import numpy as np

SF = "/usr/share/sounds/sf3/MuseScore_General_Lite.sf3"
OUT = "assets/music/geist1.ogg"
SR = 44100
BPM = 84.0
BEAT = 60.0 / BPM
BAR = 4 * BEAT
BARS = 40
L = int(round(BARS * BAR * SR))
TAIL = int(6.0 * SR)
TPQ = 480
rng = np.random.default_rng(7)

NOTE = {"C": 0, "C#": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "Bb": 10, "B": 11}


def n(name):
    """'D4' -> MIDI-Nummer (C4 = 60)."""
    return NOTE[name[:-1]] + 12 * (int(name[-1]) + 1)


# ---------------------------------------------------------------- MIDI

class Track:
    def __init__(self, program, pan=64):
        self.program = program
        self.pan = pan
        self.ev = []  # (tick, order, bytes)
        self.notes = []  # [start, ende, tonhöhe, anschlag]

    def note(self, beat, dur, pitch, vel):
        a = max(0, int(round((beat + rng.uniform(-0.008, 0.008)) * TPQ)))
        b = a + max(30, int(round(dur * TPQ)))
        v = int(np.clip(vel + rng.integers(-4, 5), 1, 127))
        self.notes.append([a, b, pitch, v])

    def events(self):
        """Ein Ausklingen darf den nächsten Anschlag derselben Taste nicht abwürgen."""
        out = list(self.ev)
        last = {}
        for note in sorted(self.notes):
            prev = last.get(note[2])
            if prev and prev[1] >= note[0]:
                prev[1] = max(prev[0] + 1, note[0] - 1)
            last[note[2]] = note
        for a, b, pitch, v in self.notes:
            if b > a:
                out.append((a, 2, bytes([0x90, pitch, v])))
                out.append((b, 1, bytes([0x80, pitch, 0])))
        return out

    def cc(self, beat, num, val):
        self.ev.append((int(round(beat * TPQ)), 0, bytes([0xB0, num, int(np.clip(val, 0, 127))])))

    def swell(self, beat, dur, a, b, step=0.25):
        for i in range(int(dur / step) + 1):
            self.cc(beat + i * step, 11, a + (b - a) * i / max(1, int(dur / step)))


def _vlq(v):
    out = [v & 0x7F]
    v >>= 7
    while v:
        out.append(0x80 | (v & 0x7F))
        v >>= 7
    return bytes(reversed(out))


def write_midi(path, tr):
    head = [(0, 0, b"\xff\x51\x03" + int(60e6 / BPM).to_bytes(3, "big")),
            (0, 0, bytes([0xC0, tr.program])), (0, 0, bytes([0xB0, 10, tr.pan])),
            (0, 0, bytes([0xB0, 7, 100]))]
    end = int((BARS * 4 + 8) * TPQ)
    data = b""
    last = 0
    for t, _, msg in head + sorted(tr.events(), key=lambda e: (e[0], e[1])):
        data += _vlq(t - last) + msg
        last = t
    data += _vlq(max(0, end - last)) + b"\xff\x2f\x00"
    with open(path, "wb") as f:
        f.write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, TPQ) + b"MTrk" + struct.pack(">I", len(data)) + data)


def render(tr, tmp, name):
    mid = os.path.join(tmp, name + ".mid")
    raw = os.path.join(tmp, name + ".raw")
    write_midi(mid, tr)
    subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.6", "-r", str(SR),
                    "-T", "raw", "-O", "float", "-F", raw, SF, mid], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    x = np.fromfile(raw, np.float32).reshape(-1, 2).astype(np.float64)
    out = np.zeros((L + TAIL, 2))
    m = min(len(x), L + TAIL)
    out[:m] = x[:m]
    return out


# ---------------------------------------------------------------- Komposition

# je Takt: (Grundton tief, Akkordtöne Mittellage)
CH = {
    "Dm": ("D2", ["D3", "A3", "D4", "F4"]),
    "Bb": ("Bb1", ["Bb2", "F3", "D4", "F4"]),
    "Gm": ("G1", ["G2", "D3", "Bb3", "D4"]),
    "A": ("A1", ["A2", "E3", "C#4", "E4"]),
    "Eb": ("Eb2", ["Eb3", "Bb3", "Eb4", "G4"]),
    "F": ("F2", ["F3", "C4", "F4", "A4"]),
    "C": ("C2", ["C3", "G3", "E4", "G4"]),
}
PROG = ["Dm", "Dm", "Bb", "A", "Dm", "Dm", "Eb", "A",   # A: die Stille bricht
        "Dm", "Bb", "Gm", "A", "Dm", "Bb", "Eb", "A",   # B: Thema (Hörner)
        "Dm", "F", "C", "Gm", "Bb", "Gm", "Eb", "A",    # C: Aufstieg
        "Dm", "Bb", "Gm", "A", "Dm", "Bb", "Eb", "A",   # D: Höhepunkt
        "Dm", "Dm", "Gm", "Eb", "Dm", "Bb", "Eb", "A"]  # E: Atem holen, zurück
assert len(PROG) == BARS

# Hauptthema (8 Takte): (Note, Schläge)
THEMA = [("D4", 2), ("F4", 1), ("A4", 1), ("Bb4", 3), ("A4", 1), ("G4", 1.5), ("F4", 0.5), ("D4", 2), ("E4", 2), ("C#4", 2),
         ("D4", 2), ("A4", 2), ("Bb4", 1), ("D5", 2), ("Bb4", 1), ("G4", 1.5), ("A4", 0.5), ("Bb4", 1), ("G4", 1), ("A4", 4)]
# Gegenstimme im Aufstieg
AUFSTIEG = [("A4", 4), ("C5", 4), ("E5", 3), ("D5", 1), ("D5", 4), ("F5", 4), ("D5", 2), ("Bb4", 2), ("Eb5", 4), ("E5", 2), ("C#5", 2)]


def melody(tr, start_bar, notes, vel, octave=0, legato=1.0):
    b = start_bar * 4.0
    for name, d in notes:
        tr.note(b, d * legato, n(name) + 12 * octave, vel)
        b += d


def compose():
    t = {
        "bass": Track(43, 58), "cello": Track(48, 74), "ost": Track(42, 52), "strings": Track(49, 64),
        "choir": Track(52, 64), "ooh": Track(53, 70), "horn": Track(60, 46), "brass": Track(61, 80),
        "low": Track(57, 84), "tuba": Track(58, 68), "timp": Track(47, 76), "taiko": Track(116, 60),
        "bell": Track(14, 90), "shaku": Track(77, 56), "koto": Track(107, 36), "high": Track(48, 38),
    }
    for bar, name in enumerate(PROG):
        root, chord = CH[name]
        r = n(root)
        b = bar * 4.0
        sec = bar // 8
        # Fundament
        t["bass"].note(b, 4.0, r, [70, 80, 90, 104, 66][sec])
        if sec >= 1 and sec <= 3:
            t["bass"].note(b, 4.0, r + 12, 60 + sec * 10)
        # Chor
        if sec == 0 or sec == 4:
            for p in chord[1:3]:
                t["ooh"].note(b, 4.05, n(p), 62 if sec == 0 else 56)
        elif sec == 1:
            for p in chord[1:]:
                t["ooh"].note(b, 4.05, n(p), 58)
        else:
            for p in chord[1:]:
                t["choir"].note(b, 4.05, n(p), 82 if sec == 2 else 108)
            if sec == 3:
                t["choir"].note(b, 4.05, n(chord[3]) + 12, 84)
                t["choir"].note(b, 4.05, r + 12, 96)
        # Streicherflächen
        if sec != 1:
            for p in chord[:3]:
                t["strings"].note(b, 4.05, n(p), [46, 0, 70, 92, 50][sec])
        # Ostinato: unruhige Celli
        if sec in (1, 2, 3):
            fig = [0, 0, 12, 0, 7, 0, 8 if name in ("Dm", "Gm") else 7, 7]
            for i, iv in enumerate(fig):
                acc = 18 if i in (0, 3, 6) else 0
                t["ost"].note(b + i * 0.5, 0.36, r + 12 + iv, [0, 62, 72, 86][sec] + acc)
                if sec == 3:
                    t["cello"].note(b + i * 0.5, 0.36, r + 24 + iv, 72 + acc)
                    for h in (0.25,):
                        t["high"].note(b + i * 0.5 + h, 0.18, n(chord[2]) + 12, 52)
                    t["high"].note(b + i * 0.5, 0.18, n(chord[2]) + 12, 62)
        # Tiefes Blech
        if sec == 1 and bar % 2 == 0:
            t["low"].note(b, 1.5, r + 12, 68)
        if sec == 2:
            t["low"].note(b, 2.5, r + 12, 82)
            t["low"].note(b, 2.5, r + 19, 74)
            t["tuba"].note(b, 2.0, r, 80)
        if sec == 3:
            for off, d in ((0.0, 1.4), (1.5, 0.4), (2.0, 1.8)):
                t["low"].note(b + off, d, r + 12, 102)
                t["brass"].note(b + off, d, n(chord[1]), 80)
                t["brass"].note(b + off, d, n(chord[2]), 76)
                t["tuba"].note(b + off, d, r, 100)
        # Schlagwerk
        if sec == 0:
            t["taiko"].note(b, 1.0, n("D2"), 74 if bar else 120)
            t["taiko"].note(b + 0.75, 0.5, n("D2"), 46)
        elif sec == 1:
            for off, v in ((0, 100), (1.5, 58), (2, 80), (3.5, 52)):
                t["taiko"].note(b + off, 0.5, n("D2"), v)
        elif sec in (2, 3):
            hits = ((0, 112), (0.75, 54), (1.5, 82), (2, 100), (2.75, 56), (3.0, 70), (3.5, 86))
            for off, v in hits:
                t["taiko"].note(b + off, 0.4, n("D2"), v if sec == 3 else v - 16)
            t["taiko"].note(b, 1.0, n("A1"), 100 if sec == 3 else 76)
            if sec == 3:
                for k in range(16):
                    t["taiko"].note(b + k * 0.25, 0.2, n("A2"), 34 + (14 if k % 4 == 0 else 0))
        else:
            t["taiko"].note(b, 1.0, n("D2"), 70)
            if bar % 2:
                t["taiko"].note(b + 2.5, 0.5, n("D2"), 48)
        if sec in (2, 3):
            t["timp"].note(b, 1.0, r + 12 if r < n("C2") else r, 72 if sec == 2 else 96)
        # Glocke
        if (sec == 0 and bar in (0, 4)) or (sec == 3 and bar % 2 == 0) or bar == 32:
            t["bell"].note(b, 4.0, n("D4"), 80 if sec == 3 else 62)
        # Koto: Regen aus gezupften Tönen
        if sec == 0 and bar >= 4 or sec == 4 and bar < 38:
            up = [n(p) + 12 for p in chord]
            for i, off in enumerate((1.0, 1.5, 2.0, 3.0)):
                t["koto"].note(b + off, 0.9, up[[1, 2, 3, 2][i]], 54)

    # Übergänge: Paukenwirbel
    for bar in (7, 15, 23, 31, 39):
        for k in range(16):
            t["timp"].note(bar * 4 + k * 0.25, 0.22, n("A2"), 34 + k * 5)
    # Rens Flöte (A): sein altes, stilles Motiv
    shaku = [("A4", 1.5), ("Bb4", 0.5), ("A4", 2), ("D5", 3), ("Eb5", 1), ("D5", 2), ("A4", 2), ("G4", 1), ("A4", 3)]
    melody(t["shaku"], 2, shaku[:5], 76, 0, 0.97)
    melody(t["shaku"], 6, shaku[5:], 72, 0, 0.97)
    melody(t["shaku"], 32, shaku, 80, 0, 0.98)
    melody(t["shaku"], 36, [("D5", 3), ("C5", 1), ("Bb4", 4), ("G4", 2), ("A4", 2)], 70, 0, 0.98)
    # Thema: Hörner, dann alles
    melody(t["horn"], 8, THEMA, 88)
    melody(t["horn"], 16, AUFSTIEG, 84, -1)
    melody(t["high"], 16, AUFSTIEG, 74)
    melody(t["horn"], 24, THEMA, 112)
    melody(t["brass"], 24, THEMA, 100, 0, 0.95)
    melody(t["strings"], 24, THEMA, 96, 1)

    # Atem: jede Fläche schwillt an
    for key in ("strings", "choir", "ooh", "bass"):
        for bar in range(0, BARS, 2):
            t[key].swell(bar * 4, 4, 86, 116)
            t[key].swell(bar * 4 + 4, 3.75, 116, 90)
    t["strings"].swell(36 * 4, 16, 70, 118)
    return t


# ---------------------------------------------------------------- Klangschichten und Mischung

def fftconv(x, h):
    size = 1
    while size < len(x) + len(h):
        size *= 2
    return np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(h, size), size)[:len(x)]


def band(x, lo, hi):
    """Weicher Bandpass im Frequenzbereich."""
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if lo:
        g *= 1 / (1 + (lo / np.maximum(f, 1e-3)) ** 4)
    if hi:
        g *= 1 / (1 + (f / hi) ** 4)
    if x.ndim == 2:
        g = g[:, None]
    return np.fft.irfft(X * g, len(x), axis=0)


def hall(seconds=3.2):
    m = int(seconds * SR)
    env = np.exp(-6.9 * np.arange(m) / m)
    ir = np.stack([rng.standard_normal(m), rng.standard_normal(m)], 1) * env[:, None]
    ir = band(ir, 180, 5200)
    ir[:int(0.025 * SR)] = 0
    return ir / np.sqrt((ir ** 2).sum(0))


def synth_layers():
    """Bordun, Sturmwind, tiefe Einschläge und Anläufe."""
    total = L + TAIL
    x = np.zeros((total, 2))
    tt = np.arange(total) / SR
    # Bordun: D1 + A1, ganze Perioden je Schleife
    loop_s = L / SR
    for f, a, ph in ((36.708, 0.55, 0.0), (55.0, 0.22, 1.3), (73.416, 0.16, 2.1), (73.7, 0.12, 0.4)):
        f = round(f * loop_s) / loop_s
        lfo = 0.75 + 0.25 * np.sin(2 * np.pi * tt * (5.0 / loop_s) + ph)
        x += (a * np.sin(2 * np.pi * f * tt + ph) * lfo)[:, None] * 0.11
    x[L:] = 0
    # Sturmwind
    for ch in range(2):
        w = band(rng.standard_normal(L), 250, 900)
        lfo = 0.55 + 0.45 * np.sin(2 * np.pi * np.arange(L) / L * 7 + ch * 1.7)
        x[:L, ch] += w * lfo * 0.012

    def boom(beat, amp):
        m = int(2.6 * SR)
        s = np.arange(m) / SR
        f = 34 + 46 * np.exp(-s * 9)
        body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-s * 1.9)
        skin = band(rng.standard_normal(m), 60, 700) * np.exp(-s * 16)
        y = (body + skin * 0.8) * amp * np.minimum(1.0, s / 0.006)
        a = int(beat * BEAT * SR)
        x[a:a + m] += y[:len(x[a:a + m]), None]

    def riser(beat_end, beats, amp):
        m = int(beats * BEAT * SR)
        s = np.linspace(0, 1, m)
        y = np.stack([band(rng.standard_normal(m), 900, 6500), band(rng.standard_normal(m), 900, 6500)], 1)
        y *= (s ** 3 * amp)[:, None]
        y[-int(0.04 * SR):] *= np.linspace(1, 0, int(0.04 * SR))[:, None]
        a = int(beat_end * BEAT * SR) - m
        x[a:a + m] += y

    def thunder(beat, amp, pan):
        m = int(4.5 * SR)
        s = np.arange(m) / SR
        y = band(rng.standard_normal(m), 30, 260) * np.exp(-s * 1.1) * (1 - np.exp(-s * 30))
        y *= 0.6 + 0.4 * np.abs(np.sin(s * 11 + np.sin(s * 3.1) * 3))
        a = int(beat * BEAT * SR)
        seg = x[a:a + m]
        seg += y[:len(seg), None] * np.array([1 - pan, pan]) * amp * 6

    for bar, amp in ((0, 0.6), (8, 0.42), (16, 0.45), (24, 0.62), (28, 0.45), (32, 0.4)):
        boom(bar * 4, amp * 0.55)
    for bar, amp in ((8, 0.05), (16, 0.06), (24, 0.09), (40, 0.08)):
        riser(bar * 4, 4 if bar != 40 else 6, amp)
    for beat, amp, pan in ((0, 0.10, 0.3), (17, 0.05, 0.75), (96, 0.09, 0.6), (130, 0.07, 0.25), (146, 0.05, 0.7)):
        thunder(beat, amp, pan)
    return x


# Pegel und Hallanteil je Instrumentengruppe
MIX = {
    "bass": (1.0, 0.18), "cello": (0.75, 0.25), "ost": (1.15, 0.16), "strings": (0.8, 0.4), "high": (0.6, 0.4),
    "choir": (1.25, 0.55), "ooh": (1.1, 0.55), "horn": (1.35, 0.45), "brass": (0.75, 0.35), "low": (0.85, 0.3),
    "tuba": (0.8, 0.2), "timp": (0.9, 0.3), "taiko": (1.5, 0.3), "bell": (0.6, 0.6), "shaku": (1.15, 0.6),
    "koto": (0.8, 0.55),
}


def main():
    tracks = compose()
    dry = np.zeros((L + TAIL, 2))
    send = np.zeros((L + TAIL, 2))
    with tempfile.TemporaryDirectory() as tmp:
        for name, tr in tracks.items():
            y = render(tr, tmp, name)
            g, rv = MIX[name]
            dry += y * g
            send += y * g * rv
        extra = synth_layers()
        dry += extra
        send += extra * 0.12
        ir = hall()
        wet = np.stack([fftconv(send[:, c], ir[:, c]) for c in range(2)], 1)
        mix = dry + wet * 0.9
        # Nachhall an den Anfang falten: die Schleife schließt ohne Naht
        loop = mix[:L].copy()
        loop[:TAIL] += mix[L:L + TAIL]
        # zyklisch filtern, damit auch der Filter an der Naht nicht springt
        pad = SR * 2
        cyc = np.concatenate([loop[-pad:], loop, loop[:pad]])
        cyc = band(cyc, 28, 0)
        # etwas mehr Luft
        cyc = cyc + band(cyc, 2200, 9000) * 0.6
        loop = cyc[pad:pad + L]
        loop /= np.percentile(np.abs(loop), 99.9)
        # auf -12.6 LUFS wie die anderen Bossstücke, Spitzen weich begrenzen
        raw = os.path.join(tmp, "mix.f32")
        gain = 0.55
        for _ in range(6):
            y = limit(loop * gain)
            y.astype(np.float32).tofile(raw)
            lufs = measure(raw)
            gain *= 10 ** ((-12.6 - lufs) / 20)
        limit(loop * gain).astype(np.float32).tofile(raw)
        print("Lautheit vor dem Kodieren: %.2f LUFS" % measure(raw))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", raw,
                        "-c:a", "libvorbis", "-q:a", "3.5", "-map_metadata", "-1", OUT], check=True)
    print("fertig:", OUT, "%.2f s" % (L / SR))


def limit(x, ceil=0.86):
    """Vorausschauender Begrenzer (zyklisch), danach sanfte Sättigung."""
    a = np.abs(x).max(1)
    blk = 256
    m = len(a)
    nb = (m + blk - 1) // blk
    peak = np.array([a[i * blk:(i + 1) * blk].max() for i in range(nb)])
    need = np.minimum(1.0, ceil / np.maximum(peak, 1e-9))
    g = need.copy()
    for k in (-3, -2, -1, 1):
        g = np.minimum(g, np.roll(need, k))
    for _ in range(2):  # sanfte Rückstellung, zyklisch
        for i in range(nb):
            g[i] = min(g[i], g[i - 1] + 0.012)
    k = np.ones(3) / 3
    g = np.convolve(np.concatenate([g[-2:], g, g[:2]]), k, "same")[2:-2]
    gs = np.interp(np.arange(m), np.arange(nb) * blk + blk / 2, g, period=m)
    y = x * gs[:, None]
    return np.tanh(y / 0.95) * 0.95


def measure(raw):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", raw,
                        "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True)
    for line in r.stderr.split("Integrated loudness:")[-1].splitlines():
        if line.strip().startswith("I:"):
            return float(line.split()[1])
    raise RuntimeError("keine Lautheit gemessen")


if __name__ == "__main__":
    main()
