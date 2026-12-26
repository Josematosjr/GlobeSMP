#!/usr/bin/env python3
"""Writes the music and sound of the opening film, timed to the shots in client/intro/reel.gd.
Everything is synthesised here, so there are no outside recordings to license.
Usage: make_intro_audio.py <folder for the .ogg files>   (needs numpy and ffmpeg, takes about a minute)"""
import subprocess, sys
import numpy as np

SR = 44100
rng = np.random.default_rng(11)
NOTE = {"C": 0, "Db": 1, "D": 2, "Eb": 3, "E": 4, "F": 5, "Gb": 6, "G": 7, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def hz(n):
    return 440.0 * 2 ** ((NOTE[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


class Mix:
    def __init__(self, seconds):
        self.n = int(seconds * SR)
        self.dry = np.zeros((2, self.n), np.float32)
        self.wet = np.zeros((2, self.n), np.float32)

    def add(self, at, sig, gain=1.0, pan=0.0, wet=0.3):
        i = int(at * SR)
        if sig.ndim == 1:
            a = (pan + 1) * np.pi / 4
            sig = np.stack([sig * np.cos(a), sig * np.sin(a)]) * 1.2
        if i < 0:
            sig, i = sig[:, -i:], 0
        k = min(sig.shape[1], self.n - i)
        if k > 0:
            self.dry[:, i:i + k] += (sig[:, :k] * gain).astype(np.float32)
            self.wet[:, i:i + k] += (sig[:, :k] * gain * wet).astype(np.float32)

    def finish(self, tail=3.2):
        t = np.arange(int(tail * SR)) / SR
        size = 1 << int(np.ceil(np.log2(self.n + len(t))))
        out = self.dry.copy()
        for c in range(2):
            ir = band(rng.standard_normal(len(t)), 120, 5200) * np.exp(-t * 6.9 / tail) * np.minimum(1, t / 0.012)
            ir /= np.sqrt((ir ** 2).sum())
            out[c] += np.fft.irfft(np.fft.rfft(self.wet[c], size) * np.fft.rfft(ir, size), size)[:self.n]
        return out


def T(sec):
    return np.arange(int(sec * SR)) / SR


def band(x, lo, hi, soft=0.35):
    """Zero-phase band filter with soft shoulders."""
    f = np.fft.rfft(x)
    q = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    g = 1 / (1 + (lo / q) ** (2 / soft)) if lo > 0 else 1.0
    return np.fft.irfft(f * g / (1 + (q / hi) ** (2 / soft)), len(x))


def noise(sec, lo, hi):
    x = band(rng.standard_normal(int(sec * SR)), lo, hi)
    return x / (np.abs(x).max() + 1e-9)


def shape(sec, up, down):
    t = T(sec)
    return np.clip(t / max(up, 1e-3), 0, 1) ** 1.5 * np.clip((sec - t) / max(down, 1e-3), 0, 1) ** 1.5


def curve(sec, points):
    return np.interp(T(sec), [p[0] for p in points], [p[1] for p in points])


def strings(notes, sec, up=1.2, down=1.6, bright=1.6, choir=False):
    """A soft section: three slightly detuned players per note, overtones falling off with `bright`."""
    t = T(sec)
    out = np.zeros((2, len(t)))
    for n in notes:
        f = hz(n)
        for k, det in enumerate((-0.0035, 0.0, 0.0031)):
            vib = 0.0022 * np.sin(2 * np.pi * (4.7 + 0.4 * k) * t + k) * np.clip(t / 1.5, 0, 1)
            ph = 2 * np.pi * np.cumsum(f * (1 + det + vib)) / SR + rng.random() * 6
            s = np.zeros(len(t))
            for h in range(1, 15):
                if f * h > 7000:
                    break
                a = h ** -bright
                if choir:  # an open "ah": the mouth favours a few regions
                    a = h ** -0.7 * sum(w * np.exp(-((f * h - c) / b) ** 2) for c, b, w in ((620, 170, 1), (1080, 200, 0.55), (2650, 350, 0.18), (300, 160, 0.5)))
                s += a * np.sin(ph * h + h)
            p = (k - 1) * 0.6
            out[0] += s * (1 - p) * 0.5
            out[1] += s * (1 + p) * 0.5
    return out / (3 * len(notes)) * shape(sec, up, down)


def keys(n, sec=4.0, hard=0.5):
    """A felt piano: overtones that die at their own speed."""
    t = T(sec)
    f = hz(n)
    s = sum((h ** -(2.4 - hard)) * np.sin(2 * np.pi * f * h * np.sqrt(1 + 0.0004 * h * h) * t) * np.exp(-t * (0.9 + 0.55 * h) * (f / 300) ** 0.4) for h in range(1, 9))
    s += 0.05 * noise(sec, 200, 1800) * np.exp(-t * 60)
    return s * np.clip(t / 0.004, 0, 1) * np.clip((sec - t) / 0.3, 0, 1)


def drum(f=62.0, sec=1.6, snap=0.5):
    t = T(sec)
    ph = 2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-t * 28))) / SR
    return np.sin(ph) * np.exp(-t * 4.2) + snap * noise(sec, 80, 1400) * np.exp(-t * 26)


def pluck(n, sec=0.32):
    t = T(sec)
    f = hz(n)
    return sum(h ** -1.1 * np.sin(2 * np.pi * f * h * t) for h in range(1, 9)) * np.exp(-t * 11) * np.clip(t / 0.006, 0, 1) * 0.5


def boom(sec, low=48, dirt=0.8, decay=1.4):
    t = T(sec)
    ph = 2 * np.pi * np.cumsum(low * (1 + 1.2 * np.exp(-t * 6))) / SR
    return np.sin(ph) * np.exp(-t * decay) + dirt * noise(sec, 25, 420) * np.exp(-t * decay * 1.2) + 0.25 * dirt * noise(sec, 300, 3800) * np.exp(-t * decay * 5)


def whoosh(sec, peak, lo=150, hi=1900):
    t = T(sec)
    e = np.exp(-((t - peak) / (0.28 * sec)) ** 2) * np.clip(t / 0.2, 0, 1)
    return noise(sec, lo, hi) * e


def step_noise():
    t = T(0.14)
    return noise(0.14, 90, 900) * np.exp(-t * 42) + 0.6 * np.sin(2 * np.pi * 85 * t) * np.exp(-t * 34)


def chords(m, at, each, names, gain, wet=0.5, **k):
    for i, c in enumerate(names):
        m.add(at + i * each, strings(c, each + 1.4, **k), gain, wet=wet)


def tune(m, at, notes, gain, how):
    for start, n, ln in notes:
        m.add(at + start, how(n, ln), gain, pan=0.12 * np.sin(start * 3), wet=0.7)


DM, BB, F_, C_ = ["D3", "A3", "D4", "F4"], ["Bb2", "F3", "D4", "F4"], ["F2", "C4", "F4", "A4"], ["C3", "G3", "C4", "E4"]
GM, AS = ["G2", "D3", "Bb3", "D4"], ["A2", "E3", "A3", "D4"]


def story():
    m = Mix(152)
    lead = lambda n, ln: strings([n], ln + 0.8, up=0.25, down=0.9, bright=1.25)
    # 0:00 homeworld: a drone, far voices, the planet groaning
    m.add(0, strings(["D1", "D2", "A2"], 19.5, up=4, down=2, bright=1.9), 0.55, wet=0.3)
    m.add(0, noise(20, 20, 95) * shape(20, 5, 2), 0.32, wet=0.1)
    chords(m, 2.0, 5.2, [["D4", "A4"], ["Bb3", "F4", "A4"], ["G3", "D4", "A4"]], 0.75, up=2, down=2.2, choir=True, wet=0.8)
    tune(m, 5.0, [(0, "D5", 4), (2.6, "A4", 4), (5.2, "G4", 4), (6.5, "F4", 5), (9.1, "A4", 5)], 0.2, lambda n, ln: keys(n, ln, 0.3))
    for at in (7.0, 12.4, 16.2):
        m.add(at, boom(4, 34, 0.7, 1.0), 0.42, pan=0.3 * np.sin(at), wet=0.6)
    m.add(15.4, noise(2.6, 100, 3000) * T(2.6) ** 3 / 17.6, 0.35, wet=0.4)
    # 0:18 collapse and 0:37 escape: fire, sirens, running drums
    m.add(17.9, noise(36.5, 24, 130) * shape(36.5, 0.4, 1.0), 0.42, wet=0.1)
    crackle = noise(36, 900, 6500) * (rng.random(36 * SR) > 0.9994).astype(float)
    m.add(18, np.convolve(crackle, np.exp(-np.arange(500) / 70), "same"), 0.5, wet=0.15)
    m.add(18, noise(36, 180, 900) * (0.6 + 0.4 * np.sin(T(36) * 1.9)) * shape(36, 1, 1), 0.13)
    for i in range(9):
        t = T(2.6)
        f = 392 + 130 * np.sin(np.pi * t / 2.6) ** 2
        s = sum(np.sin(2 * np.pi * np.cumsum(f * h) / SR) / h ** 1.6 for h in (1, 2, 3, 5))
        m.add(18.4 + i * 3.9, band(s, 250, 1900) * shape(2.6, 0.4, 0.7), 0.06 if i % 2 else 0.085, pan=(-0.7, 0.6, 0.1)[i % 3], wet=1.0)
    hits = [(21.3, .5), (22.8, .4), (24.6, .5), (26.4, 1.0), (32.6, .6), (34.4, .7), (36.0, .5), (39.2, .9), (41.4, .7), (46.35, .75)]
    for at, k in hits:
        m.add(at - 1.6, whoosh(2.2, 1.55, 200, 2600), 0.30 * k, pan=0.5, wet=0.3)
        m.add(at, boom(3.2, 44, 1.0, 1.7), 0.75 * k, pan=-0.2, wet=0.5)
    m.add(30.6, noise(5.5, 40, 900) * curve(5.5, [(0, 0), (0.6, 0.7), (1.8, 1), (3, 0.4), (5.5, 0)]), 0.65, pan=-0.35, wet=0.4)
    chords(m, 18.0, 4.75, [["D2", "D3", "Ab3"], ["Eb2", "Bb2", "G3"], ["D2", "A2", "F3"], ["Bb1", "Gb3", "D3"]], 0.75, up=0.5, down=1, bright=1.05, wet=0.35)
    beat = 60 / 92
    for i in range(int(19 / beat)):
        m.add(18.0 + i * beat, drum(58, 1.4, 0.5), 0.62 if i % 4 == 0 else 0.3, wet=0.35)
    for i in range(int(19 / (beat / 2))):
        m.add(18.0 + i * beat / 2, pluck(("D2", "D2", "F2", "D2", "Eb2", "D2", "A1", "D2")[i % 8]), 0.34, pan=-0.2, wet=0.2)
    beat = 60 / 141.2
    for i in range(int(17 / beat)):
        m.add(37.0 + i * beat, drum(66 if i % 4 else 52, 1.1, 0.6), 0.66 if i % 4 == 0 else (0.42 if i % 4 == 3 else 0.24), wet=0.3)
    for i in range(int(17 / (beat / 2))):
        r = [["D2", "D3"], ["Bb1", "Bb2"], ["F2", "F3"], ["C2", "C3"]][int(i * beat / 2 / 4.25) % 4]
        m.add(37.0 + i * beat / 2, pluck(r[1] if i % 3 == 2 else r[0]), 0.42, pan=0.2, wet=0.2)
    chords(m, 37.0, 4.25, [DM, BB, F_, C_], 0.8, up=0.3, down=1, bright=1.1, wet=0.4)
    tune(m, 37.0, [(0, "D5", 2.1), (2.1, "A4", 2.1), (4.25, "Bb4", 1.6), (5.9, "A4", 0.8), (6.7, "G4", 1.8), (8.5, "A4", 2.8), (11.3, "C5", 1.4), (12.75, "E5", 4)], 0.34, lead)
    for i in range(48):  # six feet on stone
        m.add(37.0 + i * 0.345 + rng.random() * 0.05, step_noise(), 0.24, pan=rng.uniform(-0.3, 0.3), wet=0.12)
    # 0:54 the last pod: the world shut out behind a heavy door
    m.add(53.9, boom(3, 40, 0.6, 1.8), 0.7, wet=0.7)
    m.add(54, noise(49, 28, 110) * shape(49, 1, 1), 0.2, wet=0.1)
    m.add(54, strings(["D2", "A2"], 23, up=1.5, down=3, bright=2.0), 0.42, wet=0.4)
    for i in range(11):
        t = T(0.55)
        m.add(54.6 + i * 1.5, np.sin(2 * np.pi * 587 * t) * shape(0.55, 0.02, 0.3), 0.05, pan=0.4, wet=0.9)
    for at in np.arange(55.0, 75.5, 1.18):  # a heartbeat
        m.add(at, drum(46, 0.5, 0.0), 0.34, wet=0.1)
        m.add(at + 0.27, drum(42, 0.5, 0.0), 0.22, wet=0.1)
    chords(m, 58.0, 4.5, [GM, BB, ["D3", "F3", "A3"], AS], 0.42, up=1.8, down=2, bright=1.8, wet=0.6)
    tune(m, 63.6, [(0, "F4", 4), (1.4, "D4", 4), (3.0, "A4", 4), (5.6, "G4", 4), (7.4, "F4", 4)], 0.24, lambda n, ln: keys(n, ln, 0.25))
    m.add(72.9, noise(1.4, 700, 7000) * shape(1.4, 0.1, 1.1), 0.18, pan=0, wet=0.4)
    m.add(74.45, boom(2.2, 55, 0.9, 3.2), 0.75, wet=0.5)
    # 1:16 the goodbye: piano and strings
    m.add(77.2, drum(90, 0.4, 0.3), 0.2, wet=0.4)
    each = 3.35
    chords(m, 76.4, each, [BB, F_, DM, C_, GM, BB, AS], 0.5, up=1.2, down=1.7, bright=1.7, wet=0.6)
    tune(m, 76.4, [(0, "D5", 4), (1.12, "A4", 4), (2.24, "Bb4", 4), (3.35, "C5", 5), (5.0, "A4", 4), (6.7, "F4", 4), (7.8, "A4", 4), (8.9, "D5", 4), (10.05, "E5", 4), (11.7, "C5", 4), (13.4, "D5", 5), (15.1, "Bb4", 4), (16.75, "F5", 4), (17.9, "D5", 4), (19.0, "Bb4", 4), (20.1, "A4", 6), (21.8, "E4", 5)], 0.36, lambda n, ln: keys(n, ln, 0.45))
    for i in range(14):
        c = [("Bb2", "F3"), ("F2", "C3"), ("D2", "A2"), ("C2", "G2"), ("G2", "D3"), ("Bb2", "F3"), ("A2", "E3")][i // 2]
        m.add(76.4 + i * each / 2, keys(c[i % 2], 3.4, 0.2), 0.32, pan=-0.2, wet=0.5)
    m.add(92.6, strings(["A4", "D5", "F5"], 10.6, up=5, down=0.6, bright=1.5), 0.42, wet=0.6)
    # engines wake under them, then everything
    m.add(98.4, noise(4.7, 30, 420) * curve(4.7, [(0, 0), (1.5, 0.35), (4.6, 1), (4.7, 0.9)]), 0.6, wet=0.2)
    m.add(100.2, noise(2.9, 300, 6000) * (T(2.9) / 2.9) ** 3, 0.4, wet=0.4)
    m.add(103.0, boom(5, 38, 1.0, 0.9), 1.0, wet=0.5)
    m.add(103.0, noise(17, 28, 380) * curve(17, [(0, 1), (3, 0.95), (6, 0.5), (15, 0.34), (17, 0)]), 0.62, wet=0.15)
    m.add(103.0, noise(17, 400, 4200) * curve(17, [(0, 1), (2.5, 0.8), (5, 0.3), (15, 0.16), (17, 0)]), 0.3, wet=0.2)
    beat = 60 / 128
    for i in range(int(14.9 / beat)):
        m.add(103.2 + i * beat, drum(60 if i % 4 else 50, 1.2, 0.5), 0.62 if i % 4 == 0 else (0.36 if i % 4 == 2 else 0.18), wet=0.35)
    chords(m, 103.2, 3.75, [DM, BB, F_, C_], 0.95, up=0.3, down=1.2, bright=1.1, wet=0.45)
    chords(m, 103.2, 3.75, [["D4", "A4"], ["D4", "Bb4"], ["C4", "A4"], ["C4", "G4"]], 0.7, up=0.5, down=1.2, choir=True, wet=0.7)
    tune(m, 103.2, [(0, "D5", 1.9), (1.88, "A5", 1.9), (3.75, "G5", 1.6), (5.6, "F5", 1.9), (7.5, "A5", 2.8), (10.3, "G5", 0.9), (11.25, "E5", 3.6)], 0.4, lead)
    m.add(110.5, whoosh(3.0, 1.4, 200, 2400), 0.26, pan=-0.6, wet=0.3)
    m.add(114.0, whoosh(3.0, 1.4, 200, 2400), 0.26, pan=0.6, wet=0.3)
    # 1:58 out of the air: the roar falls away and only voices are left
    m.add(117.6, strings(["D3", "A3", "D4", "A4"], 9.6, up=1, down=0.9, choir=True), 0.85, wet=0.9)
    m.add(118, noise(9, 30, 160) * shape(9, 1, 1.5), 0.24, wet=0.1)
    m.add(124.8, strings(["D5", "Eb5", "A5"], 2.6, up=2.3, down=0.05, bright=1.0), 0.32, wet=0.5)
    m.add(125.0, noise(2.35, 40, 1500) * (T(2.35) / 2.35) ** 2.5, 0.5, wet=0.0)
    # 2:07.6 a breath of silence, then the end of the world
    m.add(127.6, boom(9, 30, 1.0, 0.42), 1.35, wet=0.7)
    m.add(127.6, noise(8, 200, 5200) * np.exp(-T(8) * 1.5), 0.5, wet=0.8)
    m.add(127.75, strings(["D2", "A2", "D3", "F3", "Bb3"], 9, up=0.1, down=6, bright=1.0), 0.8, wet=0.7)
    m.add(129.5, strings(["F4", "A4", "D5"], 9.5, up=3, down=4, choir=True), 0.6, wet=1.0)
    for i in range(16):
        m.add(130 + rng.random() * 8, whoosh(1.8, 0.8, 100, 900), 0.10, pan=rng.uniform(-0.9, 0.9), wet=0.5)
    # 2:20 alone: a small hum and a few notes
    t = T(12)
    m.add(140, (np.sin(2 * np.pi * 73.4 * t) + 0.4 * np.sin(2 * np.pi * 110.3 * t)) * shape(12, 2, 3), 0.055, wet=0.2)
    m.add(140.5, strings(["Bb2", "F3", "C4"], 6.4, up=2, down=2.4, bright=2.0), 0.3, wet=0.7)
    m.add(146.0, strings(["G2", "D3", "A3"], 6.0, up=2, down=2.8, bright=2.0), 0.28, wet=0.7)
    tune(m, 141.6, [(0, "D5", 5), (2.0, "A4", 5), (4.4, "G4", 5), (6.2, "F4", 6)], 0.32, lambda n, ln: keys(n, ln, 0.25))
    return m.finish()


def road():
    m = Mix(22)
    G, B, A, D = ["G2", "D3", "B3", "G4"], ["B2", "Gb3", "D4", "Gb4"], ["A2", "E3", "Db4", "A4"], ["D2", "D3", "A3", "D4", "Gb4"]
    m.add(0, noise(11, 30, 180) * shape(11, 1.5, 2), 0.16, wet=0.1)
    m.add(1.2, whoosh(5.5, 1.6, 90, 1400), 0.24, pan=-0.4, wet=0.4)
    for at, c in [(0.3, ["D3", "A3", "Gb4"]), (3.3, G), (6.3, B), (9.4, A)]:
        m.add(at, strings(c, 4.6, up=1.1, down=1.6, bright=1.4), 0.62, wet=0.6)
        m.add(at, strings(c[-2:], 4.6, up=1.4, down=1.6, choir=True), 0.45, wet=0.9)
    tune(m, 0.6, [(0, "D5", 4), (1.5, "A4", 4), (2.7, "B4", 4), (4.2, "D5", 4), (5.7, "Gb5", 4), (7.2, "D5", 4), (8.8, "E5", 4), (10.3, "Db5", 3)], 0.34, lambda n, ln: keys(n, ln, 0.5))
    m.add(9.6, noise(3.0, 300, 7000) * (T(3.0) / 3.0) ** 3, 0.22, wet=0.5)
    # the title
    m.add(12.6, boom(5, 36.7, 0.35, 0.8), 0.7, wet=0.6)
    m.add(12.6, strings(D, 9.4, up=0.25, down=5, bright=1.25), 0.95, wet=0.7)
    m.add(12.6, strings(["A4", "D5", "Gb5"], 9.4, up=0.8, down=5, choir=True), 0.75, wet=1.0)
    for i, n in enumerate(["D5", "A5", "D6", "Gb6", "A6"]):
        m.add(12.6 + i * 0.13, keys(n, 5, 0.35), 0.2, pan=-0.5 + i * 0.25, wet=0.9)
    tune(m, 14.6, [(0, "Gb5", 4), (1.0, "A5", 4), (2.2, "D5", 5)], 0.26, lambda n, ln: keys(n, ln, 0.4))
    return m.finish()


def crash():
    m = Mix(16)
    m.add(0, noise(7.7, 30, 500) * curve(7.7, [(0, 0.05), (1, 0.3), (3, 0.8), (7.5, 1), (7.7, 0)]), 0.8, wet=0.15)
    m.add(0, noise(7.7, 500, 5200) * curve(7.7, [(0, 0), (1.2, 0.1), (3.5, 0.55), (7.5, 1), (7.7, 0)]), 0.42, wet=0.15)
    m.add(0.3, strings(["D2", "A2", "D3", "F3"], 7.5, up=5, down=0.1, bright=1.05), 0.6, wet=0.3)
    m.add(0.3, strings(["D5", "Eb5"], 7.4, up=6.5, down=0.05, bright=1.0), 0.18, wet=0.3)
    for i in range(12):
        t = T(0.16)
        m.add(1.6 + i * 0.5, np.sin(2 * np.pi * 988 * t) * shape(0.16, 0.01, 0.05), 0.09, pan=0.2, wet=0.1)
    for at in 7.6 - np.array([4.6, 3.9, 3.2, 2.6, 2.1, 1.6, 1.2, 0.8, 0.5, 0.25]):
        m.add(at, drum(58, 0.9, 0.7), 0.5, wet=0.2)
    m.add(7.6, boom(4.5, 36, 1.0, 1.3), 1.3, wet=0.45)
    m.add(7.7, noise(3, 700, 6000) * np.exp(-T(3) * 2.6) * (rng.random(3 * SR) > 0.7), 0.4, wet=0.4)
    for at in (9.0, 11.0, 12.9):  # breathing
        m.add(at, noise(0.9, 500, 2600) * shape(0.9, 0.5, 0.35), 0.05, wet=0.1)
        m.add(at + 0.95, noise(0.8, 300, 1500) * shape(0.8, 0.15, 0.6), 0.045, wet=0.1)
    tune(m, 11.6, [(0, "D5", 4), (1.0, "A5", 4), (2.2, "Gb5", 2.2)], 0.22, lambda n, ln: keys(n, ln, 0.4))
    m.add(11.4, strings(["D3", "A3", "D4"], 4.6, up=1.4, down=2.5, bright=1.8), 0.3, wet=0.7)
    return m.finish()


def save(x, path, fade=0.6):
    k = int(fade * SR)
    x[:, -k:] *= np.linspace(1, 0, k) ** 1.5
    x = x / np.percentile(np.abs(x), 99.95) * 0.8
    x = np.tanh(x * 1.05)
    pcm = (np.clip(x.T, -1, 1) * 32000).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", path], input=pcm, check=True)


if __name__ == "__main__":
    out = sys.argv[1]
    save(story(), out + "/intro_story.ogg")
    save(road(), out + "/intro_road.ogg")
    save(crash(), out + "/intro_crash.ogg")
