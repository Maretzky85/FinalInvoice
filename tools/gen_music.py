#!/usr/bin/env python3
"""Composes and synthesises the soundtrack into music/. numpy + ffmpeg only. Run: python3 tools/gen_music.py [name ...]
Style: Amiga tracker / demoscene. 8-bit drum breaks, octave basses, chords as 50 Hz chip arpeggios, slides, retriggers, echo channels three rows late.
Everything is written into circular buffers, so note tails, echo and reverb wrap round and the loops are seamless.

Notation  melody: "degree:length in 16ths", one bar per |, 8 = octave above 1, + sharpens, - flattens, r = rest,
          ^ slides up into the note, v falls off at its end, * retriggers it every row.
          grooves: "instrument:pattern", X accent, x normal, g ghost. Patterns are 16 or 32 steps.
          bass: 0 root, o octave, 5 fifth, 3 third, 7 seventh, 2 flat second, - holds. arps: index of the chord tone.
The theme of the title (rising 1-5-8) is the seed of every region's motif, and comes back in the Ledger and its boss."""
import os, subprocess, sys, tempfile, zlib
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
from functools import lru_cache
from multiprocessing import Pool
import numpy as np

SR = 44100
TAU = 2 * np.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")
MINOR, DORIAN, HARM, PHDOM, MAJOR = [0, 2, 3, 5, 7, 8, 10], [0, 2, 3, 5, 7, 9, 10], [0, 2, 3, 5, 7, 8, 11], [0, 1, 4, 5, 7, 8, 10], [0, 2, 4, 5, 7, 9, 11]
QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "5": (0, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "sus2": (0, 2, 7), "sus4": (0, 5, 7),
        "m9": (0, 3, 7, 10, 14), "maj9": (0, 4, 7, 11, 14), "13": (0, 4, 10, 14, 21), "9": (0, 4, 7, 10, 14), "7alt": (0, 4, 10, 15, 20), "m7b5": (0, 3, 6, 10), "add9": (0, 4, 7, 14), "madd9": (0, 3, 7, 14), "dim": (0, 3, 6)}
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def T(d): return np.arange(int(d * SR)) / SR
def st(l, r=None): return np.stack([l, l if r is None else r])
def sine(f, t): return np.sin(TAU * np.cumsum(np.broadcast_to(f, t.shape)) / SR)


def env(n, a=.004, r=.02):
    e = np.ones(n)
    i, o = min(n // 2, max(2, int(a * SR))), min(n // 2, max(2, int(r * SR)))
    e[:i] = .5 - .5 * np.cos(np.pi * np.arange(i) / i)
    e[-o:] *= .5 + .5 * np.cos(np.pi * np.arange(1, o + 1) / o)
    return e


def filt(x, lo=0, hi=0, order=2, pad=2048):
    n = x.shape[-1]
    f = np.fft.rfftfreq(n + pad, 1 / SR)
    g = np.ones(len(f))
    if hi: g = g / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo: g = g * (f / lo) ** order / np.sqrt(1 + (f / lo) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, n + pad) * g, n + pad)[..., :n]


# ---------------------------------------------------------------- oscillators (additive, so band limited)
def bend(f, t, vib=0.0, rate=5.6, start=.16, glide=None, scoop=0.0, fx=""):
    """phase in cycles: delayed vibrato, glide from the previous note, scoop from below"""
    k = np.ones(len(t))
    if vib: k += vib * np.clip((t - start) * 4, 0, 1) * np.sin(TAU * rate * t)
    if glide: k *= (glide / f) ** np.exp(-t * 55)
    if "^" in fx: k *= 2 ** (-7 / 12 * np.clip(1 - t / .11, 0, 1))
    if "v" in fx: k *= 2 ** (-np.clip((t - t[-1] * .55) / (t[-1] * .45), 0, 1) ** 1.5)
    if scoop: k *= 2 ** (-scoop / 12 * np.exp(-t * 22))
    return f * np.cumsum(k) / SR


def osc(ph, f, kind, cut, q=0.0, width=.22, form=None, top=13000):
    """ph = phase in cycles, f = nominal pitch. cut may be a curve; q = resonant bump; form = formants [(hz, bandwidth, gain)]"""
    z = np.exp(1j * TAU * (ph % 1.0)).astype(np.complex64)
    p, x = np.ones_like(z), np.zeros(len(ph), np.float32)
    cut = np.asarray(cut, np.float32)
    hi = float(cut.max())
    for k in range(1, max(2, min(56, int(top / f)) + 1)):
        p = p * z
        if k * f > hi * 5: break
        a = 1 / k if kind == "saw" else (k % 2) * 1.2 / k if kind == "square" else 1.4 * np.sin(np.pi * k * width) / k if kind == "pulse" else (k % 2) * 1.5 * (-1) ** (k // 2) / k ** 2
        if form: a *= sum(g * np.exp(-((k * f - c) / w) ** 2) for c, w, g in form) + .03
        if abs(a) < 1e-4: continue
        r = k * f / cut
        g = a / np.sqrt(1 + r ** 6)
        if q: g = g + a * q * np.exp(-((r - 1) / .2) ** 2)
        x += g * p.imag
    return x


def wide(ph, f, kind, cut, cents, n=3, **kw):
    """n detuned copies spread over the stereo field"""
    y = np.zeros((2, len(ph)), np.float32)
    for i in range(n):
        u = 2 * i / (n - 1) - 1
        x = osc(ph * 2 ** (u * cents / 1200) + i * .371, f, kind, cut, **kw)
        y += np.stack([x * (1 - .8 * max(u, 0)), x * (1 + .8 * min(u, 0))])
    return y / n ** .7


def drive(x, g, lo, hi):
    return filt(np.tanh(g * x), lo, hi, 2)


@lru_cache(None)
def voice(kind, m, d, br=1.0, prev=0, fx=""):
    f = hz(m)
    gl = hz(prev) if prev else None
    # --- leads
    if kind == "saw":
        t = T(d + .07)
        return wide(bend(f, t, .012, 6.4, .1, glide=gl, fx=fx), f, "saw", br * (1900 + 4200 * np.exp(-t * 5)), 10) * (.75 + .25 * np.exp(-t * 6)) * env(len(t), .006, .07)
    if kind == "square":
        t = T(d + .05)
        return wide(bend(f, t, .013, 6.8, .1, glide=gl, fx=fx), f, "pulse", br * (2000 + 3000 * np.exp(-t * 7)), 7, 2, width=.36) * (.75 + .25 * np.exp(-t * 8)) * env(len(t), .004, .05)
    if kind == "sync":  # a formant sweeps down over each note, like hard sync
        t = T(d + .05)
        c = br * (900 + 3800 * np.exp(-t * 6))
        return np.tanh(1.3 * wide(bend(f, t, .011, 6.2, glide=gl, fx=fx), f, "saw", c, 12, 3, q=1.8)) * env(len(t), .004, .05)
    if kind == "brass":
        t = T(d + .08)
        c = br * (400 + 3000 * np.clip(t / .06, 0, 1) * (.5 + .5 * np.exp(-t * 4)))
        return wide(bend(f, t, .006, 5.1, .25, scoop=.3, fx=fx), f, "saw", c, 8, 4) * env(len(t), .02, .08)
    if kind == "choir":
        t = T(d + .35)
        x = wide(bend(f, t, .008, 4.8, .2), f, "saw", 5000 * br, 14, 5, form=[(620, 260, 1.0), (1080, 260, .6), (2700, 500, .22), (320, 200, .35)])
        return x * env(len(t), .09, .33) * 2
    if kind == "reed":  # mars: nasal, scooped, with breath
        t = T(d + .06)
        ph = bend(f, t, .016, 6.0, .14, gl, 1.0, fx)
        x = osc(ph, f, "pulse", 4200 * br, width=.13, form=[(950, 420, 1.0), (1900, 500, .55), (3000, 600, .2), (350, 250, .5)])
        b = filt(np.random.default_rng(m).standard_normal(len(t)), 900, 3200) * .05
        x = np.tanh(2.2 * (x + b * (.4 + np.exp(-t * 20)))) * (.85 + .15 * np.sin(TAU * 6 * t) * np.clip(t * 3, 0, 1)) * env(len(t), .018, .05)
        return st(x)
    if kind == "sax":  # base: sleazy
        t = T(d + .07)
        ph = bend(f, t, .012, 5.0, .22, gl, 1.4, fx)
        x = osc(ph, f, "saw", br * (900 + 2600 * np.clip(t / .05, 0, 1) * (.6 + .4 * np.exp(-t * 3))), form=[(550, 330, 1.0), (1350, 420, .5), (2600, 600, .2)])
        b = filt(np.random.default_rng(m).standard_normal(len(t)), 1200, 4500) * .035
        return st(np.tanh(1.8 * (x + b) * (1 + .12 * np.sin(TAU * 31 * t)))) * env(len(t), .025, .07)
    if kind == "whistle":  # moon: a lonely sine with a little air
        t = T(d + .25)
        ph = bend(f, t, .007, 4.6, .3, gl, fx=fx)
        x = np.sin(TAU * ph) + .22 * np.sin(2 * TAU * ph) + .06 * np.sin(3 * TAU * ph)
        return st(x, np.roll(x, 35)) * env(len(t), .04, .25)
    # --- tuned percussion and keys
    if kind == "bell":
        t = T(d + 1.1)
        x = lambda r: np.sin(TAU * f * r * t + 1.8 * br * np.exp(-t * 5) * np.sin(TAU * 3.5 * f * t)) * np.exp(-t * 2.6)
        return st(x(.9993), x(1.0007)) * env(len(t), .002, .4)
    if kind == "glass":
        t = T(d + .8)
        x = lambda r: (np.sin(TAU * f * r * t) + .35 * np.sin(TAU * 2.76 * f * t) * np.exp(-t * 7) * (f < 5000) + .3 * np.sin(TAU * 2 * f * r * t) * np.exp(-t * 3)) * np.exp(-t * 3.4)
        return st(x(.999), x(1.001)) * env(len(t), .002, .3)
    if kind == "ep":
        t = T(d + .35)
        x = np.sin(TAU * f * t + (1.1 * np.exp(-t * 4) + .15) * br * np.sin(TAU * f * t) + .35 * np.exp(-t * 22) * np.sin(TAU * 14 * f * t) * (f < 900)) * np.exp(-t * 1.5)
        w = .28 * np.sin(TAU * 4.3 * t)
        return st(x * (1 + w), x * (1 - w)) * env(len(t), .003, .3)
    if kind == "ping":  # sonar
        t = T(1.8)
        x = np.sin(TAU * f * t) * np.exp(-t * 3)
        return st(x) * env(len(t), .004, .5)
    if kind == "chip":  # a chord on one channel: the pitch steps through it once per 50 Hz tick. fx = the intervals
        t = T(d + .02)
        iv = np.array([int(i) for i in fx.split(",")])
        semi = iv[(t * 50).astype(int) % len(iv)]
        ph = np.cumsum(f * 2.0 ** (semi / 12)) / SR
        x = osc(ph, f * 2 ** (iv.max() / 12), "pulse", br * (2600 + 3500 * np.exp(-t * 9)), width=.25 + .0, top=10000)
        return st(x) * (.55 + .45 * np.exp(-t * 7)) * env(len(t), .002, .02)
    if kind == "lead8":  # looped single cycle, thin pulse whose width drifts
        t = T(d + .04)
        ph = bend(f, t, .014, 7.0, .09, gl, fx=fx)
        w = .5 * osc(ph, f, "pulse", 5200 * br, width=.18) + .5 * osc(ph * 1.003, f, "square", 4200 * br)
        return st(w, np.roll(w, 20)) * (.7 + .3 * np.exp(-t * 9)) * env(len(t), .002, .035)
    if kind == "flute":  # sampled pan flute
        t = T(d + .08)
        ph = bend(f, t, .011, 5.4, .16, gl, .5, fx)
        x = np.sin(TAU * ph) + .3 * np.sin(2 * TAU * ph) + .14 * np.sin(3 * TAU * ph)
        b = filt(np.random.default_rng(m).standard_normal(len(t)), f * .9, f * 2.2) * (.12 + .9 * np.exp(-t * 28))
        return st(x + b) * env(len(t), .012, .08)
    if kind == "slap":  # funk bass
        t = T(d + .03)
        mod = (3.6 * np.exp(-t * 17) + .9) * np.sin(TAU * f * t) + 1.5 * np.exp(-t * 45) * np.sin(TAU * 3 * f * t)
        return st(np.tanh(1.2 * (np.sin(TAU * f * t + mod) + .4 * np.sin(TAU * f * t)))) * np.exp(-t * 2.4) * env(len(t), .002, .02)
    # --- arps and stabs
    if kind in ("pluck", "neon"):
        t = T(min(d + .12, .4))
        c = br * ((500 + 4200 * np.exp(-t * 22)) if kind == "pluck" else (700 + 5200 * np.exp(-t * 15)))
        ph = f * t
        x = wide(ph, f, "pulse" if kind == "pluck" else "saw", c, 6, 2, q=.5 if kind == "pluck" else 1.1, width=.3)
        return x * np.exp(-t * (11 if kind == "pluck" else 8)) * env(len(t), .002, .05)
    if kind == "stab":
        t = T(d + .05)
        return wide(f * t, f, "saw", br * (600 + 4800 * np.exp(-t * 11)), 16, 4) * np.exp(-t * 4.5) * env(len(t), .003, .05)
    if kind == "strings":  # short bowed notes
        t = T(d + .1)
        return wide(bend(f, t, .004, 5.5), f, "saw", br * (900 + 2600 * np.exp(-t * 7)), 13, 4) * env(len(t), .016, .1) * (.5 + .5 * np.exp(-t * 5))
    if kind == "pad":
        t = T(d + .5)
        return wide(f * t, f, "saw", br * (900 + 350 * np.sin(TAU * t / (d + .5) - 1)), 15, 5) * env(len(t), .3, .5)
    if kind == "air":  # soft triangle pad
        t = T(d + .9)
        return wide(f * t, f, "tri", 3000 * br, 9, 3) * env(len(t), .6, .9)
    # --- guitars: two takes, tanh amplifier, cabinet
    if kind in ("gtr", "chug"):
        t = T(d + .04)
        e = np.exp(-t * (.8 if kind == "gtr" else 9))
        c = 3500 if kind == "gtr" else 1100 + 1900 * np.exp(-t * 40)
        out = []
        for r, p in ((.9988, 0.0), (1.0013, .37)):
            x = sum(osc(f * r * k * t + p, f * k, "saw", c, width=.2) for k in (1, 1.4983, 2))
            out.append(drive(filt(x, 90) * (.6 + .4 * e if kind == "gtr" else e), 3.2, 85, 3400))
        return np.stack(out) * env(len(t), .002, .03) * (1 if kind == "gtr" else np.exp(-t * 5))
    # --- basses (mono)
    if kind in ("synth", "acid", "dark"):
        t = T(d + .03)
        c = {"synth": 240 + 1700 * np.exp(-t * 12), "acid": 260 + 2300 * np.exp(-t * 13), "dark": 200 + 600 * np.exp(-t * 10)}[kind] * br
        x = osc(f * t, f, "saw", c, q=2.2 if kind == "acid" else .3) + .5 * osc(f * 1.005 * t, f, "square", c) + .75 * np.sin(TAU * f * t)
        return st(np.tanh(1.1 * x)) * (.65 + .35 * np.exp(-t * 7)) * env(len(t), .003, .025)
    if kind == "reese":
        t = T(d + .05)
        c = br * (420 + 260 * np.sin(TAU * 1.7 * t))
        x = sum(osc(f * r * t + p, f, "saw", c) for r, p in ((.993, 0), (1.0, .3), (1.008, .6)))
        return st(np.tanh(.9 * x + .7 * np.sin(TAU * f * t))) * env(len(t), .006, .04)
    if kind == "growl":  # FM bass for the bosses
        t = T(d + .03)
        mod = br * (3.2 * np.exp(-t * 9) + .8) * np.sin(TAU * f * t) + .7 * np.exp(-t * 14) * np.sin(TAU * 3 * f * t)
        return st(np.tanh(1.5 * (np.sin(TAU * f * t + mod) + .5 * np.sin(TAU * f * t)))) * (.6 + .4 * np.exp(-t * 6)) * env(len(t), .002, .025)
    if kind == "upright":
        t = T(d + .1)
        ph = bend(f, t, .004, 5, .2, gl, .25)
        x = sum(a * np.sin(TAU * k * ph) * np.exp(-t * (1.6 + 1.6 * k)) for k, a in ((1, 1), (2, .55), (3, .3), (4, .14), (5, .08)))
        return st(np.tanh(1.5 * x)) * env(len(t), .005, .07)
    raise KeyError(kind)


# ---------------------------------------------------------------- drums
def drumkit(rng):
    k = {}
    nz = lambda d, lo, hi: (lambda x: x / x.std() * .3)(filt(rng.standard_normal(int(d * SR)), lo, hi))
    def kick(d, f0, f1, fall, dec, dr, click):
        t = T(d)
        x = np.tanh(dr * sine(f1 + (f0 - f1) * np.exp(-t * fall), t) * np.exp(-t * dec)) + click * nz(d, 1500, 7000) * np.exp(-t * 230)
        return st(x * env(len(t), .0008, .05))
    k["kick"] = kick(.3, 230, 47, 36, 9, 2.0, .8)
    k["deep"] = kick(.5, 150, 42, 26, 6.5, 1.5, .25)
    k["ind"] = np.stack([drive(x + .25 * nz(.3, 300, 3000) * np.exp(-T(.3) * 28), 2.2, 30, 5000) for x in kick(.3, 260, 50, 40, 9, 3, 1)])
    k["tight"] = kick(.17, 260, 56, 48, 16, 2.4, 1.2)
    k["soft"] = kick(.24, 110, 50, 30, 11, 1.2, .08)
    t = T(.3)  # gated: the room is held, then cut
    body = np.sin(TAU * np.cumsum(182 + 95 * np.exp(-t * 48)) / SR) * np.exp(-t * 16)
    gate = .5 * np.exp(-t * 3) * np.clip((.21 - t) * 60, 0, 1)
    k["snare"] = np.stack([body * .8 + nz(.3, 700, 9000) * (1.6 * np.exp(-t * 24) + gate * 1.3) for _ in "LR"]) * env(len(t), .0008, .03)
    t = T(.2)
    k["crack"] = np.stack([.9 * np.sin(TAU * np.cumsum(215 + 130 * np.exp(-t * 60)) / SR) * np.exp(-t * 24) + 1.8 * nz(.2, 1100, 10000) * np.exp(-t * 27) for _ in "LR"]) * env(len(t), .0006, .04)
    t = T(.34)
    metal = sum(np.sin(TAU * f * t + i) * np.exp(-t * (11 + i * 3)) for i, f in enumerate((341, 527, 811, 1283, 2110))) * .25
    k["anvil"] = st(metal + .5 * nz(.34, 900, 6000) * np.exp(-t * 60), np.roll(metal, 60) + .5 * nz(.34, 900, 6000) * np.exp(-t * 60)) * env(len(t), .0008, .1)
    k["indsn"] = np.tanh(1.6 * (np.pad(k["snare"], ((0, 0), (0, len(t) - k["snare"].shape[1]))) + .7 * metal)) * env(len(t), .0008, .1)
    t = T(.22)
    cl = sum(np.where(t > a, np.exp(-(t - a).clip(0) * (130 if a < .02 else 24)), 0) for a in (0, .009, .019, .029))
    k["clap"] = np.stack([1.3 * nz(.22, 700, 5500) * cl for _ in "LR"]) * env(len(t), .001, .05)
    t = T(.05)
    k["rim"] = st((np.sin(TAU * 1650 * t) * .5 + np.sin(TAU * 430 * t) + .5 * nz(.05, 1000, 6000)) * np.exp(-t * 120)) * env(len(t), .0006, .01)
    def hat(d, dec):
        t = T(d)
        sq = sum(np.sign(np.sin(TAU * f * t + rng.uniform(0, 6))) for f in (4021, 5437, 6173, 7411, 8233, 9511))
        return filt(sq, 7500, 13500, 3) * .22 * np.exp(-t * dec) + nz(d, 7000, 14000) * .6 * np.exp(-t * dec)
    for i in range(3): k["hat%d" % i] = st(hat(.07, 75 + 8 * i) * env(int(.07 * SR), .0006, .015)) * .55
    k["ohat"] = st(hat(.24, 13) * env(int(.24 * SR), .0006, .05)) * .5
    k["ride"] = st(hat(.5, 9) * env(int(.5 * SR), .0006, .2) * .35 + ping(3100, .5, 9) * .12)
    t = T(.09)
    k["shaker"] = st(nz(.09, 5000, 12000) * np.sin(np.pi * t / .09) ** 2) * .5
    t = T(2.0)
    k["crash"] = np.stack([nz(2.0, 3000, 13000) * np.exp(-t * 2.6) * env(len(t), .001, .5) for _ in "LR"])
    k["rev"] = k["crash"][:, ::-1] * .7
    t = T(.34)
    for i, f in enumerate((205, 158, 118, 84)):
        x = np.tanh(1.8 * np.sin(TAU * np.cumsum(f * (1 + .8 * np.exp(-t * 24))) / SR) * np.exp(-t * 7.5)) + .2 * nz(.34, 500, 4000) * np.exp(-t * 60)
        p = .25 + i * .17
        k["tom%d" % i] = np.stack([x * (1 - p), x * p]) * 1.5 * env(len(t), .001, .06)
    t = T(.4)  # frame drum
    k["dum"] = st(np.sin(TAU * np.cumsum(88 + 40 * np.exp(-t * 40)) / SR) * np.exp(-t * 9) + .25 * nz(.4, 200, 1500) * np.exp(-t * 40)) * env(len(t), .001, .1)
    t = T(.12)
    k["tek"] = st((ping(720, .12, 38) + ping(1310, .12, 50) * .6) * .8 + .8 * nz(.12, 1500, 7000) * np.exp(-t * 70)) * env(len(t), .0006, .03)
    k["ka"] = k["tek"] * .7
    t = T(1.8)
    k["impact"] = st(np.tanh(2 * sine(33 + 90 * np.exp(-t * 9), t) * np.exp(-t * 2.6)) + .5 * nz(1.8, 60, 900) * np.exp(-t * 5)) * env(len(t), .001, .6)
    t = T(.08)
    k["blip"] = st(np.sign(np.sin(TAU * 1760 * t)) * np.exp(-t * 60) * .4 * env(len(t), .002, .03))
    k["zap"] = st(filt(np.sign(sine(2600 * np.exp(-t * 40) + 90, t)), 100, 6000) * np.exp(-t * 35) * .6 * env(len(t), .001, .03))
    t = T(.25)
    k["brush"] = np.stack([nz(.25, 1200, 7000) * (np.exp(-t * 16) * np.clip(t * 60, 0, 1)) for _ in "LR"]) * 1.2 * env(len(t), .002, .08)
    out = {}
    for n, x in k.items():  # through the sampler: 22 kHz, 8 bits
        if n not in ("crash", "rev", "impact", "deep", "soft"):
            m = np.abs(x).max()
            y = np.repeat(filt(x, 0, 9500, 4)[:, ::2], 2, axis=1)[:, :x.shape[1]]
            x = .75 * filt(np.round(y / m * 100) / 100 * m, 0, 12500, 3) + .25 * x
        out[n] = x.astype(np.float32)
    return out


def ping(f, d, dec):
    t = T(d)
    return np.sin(TAU * f * t) * np.exp(-t * dec)


VEL = {"X": 1.0, "x": .74, "g": .36}
PERC = ("dum", "tek", "ka", "anvil", "shaker", "rim", "blip", "zap", "ride", "brush")
PANS = {"hat": .22, "ohat": -.2, "ride": -.3, "shaker": .35, "rim": -.25, "tek": .35, "ka": -.35, "anvil": .3, "blip": .5, "zap": -.4}


class Song:
    def __init__(s, name, bpm, key, scale, bars, swing=0.0, level=-16.0, **cfg):
        s.name, s.bpm, s.key, s.scale, s.bars, s.swing, s.level, s.cfg = name, bpm, key, scale, bars, swing, level, cfg
        s.step = 15.0 / bpm
        s.n = round(bars * 16 * s.step * SR)
        s.rng = np.random.default_rng(zlib.crc32(name.encode()))
        s.kit = drumkit(s.rng)
        s.bus, s.kicks, s.cuts, s.pos, s.bad, s.total = {}, set(), [], 0, [], 0
        s.stutters = []

    def add(s, bus, at, y, g=1.0, pan=0.0):
        """at = 16ths from the start, may be fractional"""
        if bus not in s.bus: s.bus[bus] = np.zeros((2, s.n), np.float32)
        if int(at) % 2 == 1: at += s.swing
        i0 = int(round(at * s.step * SR)) % s.n
        y = y * np.array([[g * min(1, 1 - pan)], [g * min(1, 1 + pan)]], np.float32)
        while y.shape[1]:
            m = min(y.shape[1], s.n - i0)
            s.bus[bus][:, i0:i0 + m] += y[:, :m]
            y, i0 = y[:, m:], 0

    def deg(s, tok, tr=0):
        d = int(tok.strip("+-^v*"))
        return s.key + s.scale[(d - 1) % 7] + 12 * ((d - 1) // 7) + tok.count("+") - tok.count("-") + tr

    def chord(s, name, tr=0):
        r = name[:2] if name[1:2] in ("#", "b") else name[:1]
        return NOTE[r] + tr, QUAL[name[len(r):]]

    # ------------------------------------------------------------ one section of the arrangement
    def sec(s, bars, ch, groove="", bass="", bv="synth", blo=28, bg=1.0, seq=(), pad=None, stab=None, chip=None, gtr=None, mel=(), fill="tom", crash=True, riser=0, impact=False,
            br=(1.0, 1.0), tr=0, stop=0, dyn=1.0, stut=()):
        """seq: (pattern, voice, lowest note, gain, pan). pad: (voice, lowest note, gain). stab: (pattern, voice, lowest, gain).
        gtr: pattern, x = muted, X-- = ringing. mel: (text, voice, octave, gain[, options: h = harmony, b = play from bar])"""
        p0, ch = s.pos, ch.split()
        end = (p0 + bars) * 16 - stop
        chords = [s.chord(ch[b % len(ch)], tr) for b in range(bars)]
        bright = lambda st0: round(2 ** (round(6 * np.log2(br[0] * (br[1] / br[0]) ** ((st0 - p0 * 16) / (bars * 16.0)))) / 6), 4)
        parts = [g.split(":") for g in groove.split()]
        fs = {"tom": 4, "retrig": 6, "bigtom": 8, "snr": 16, "snr2": 32, "": 0}[fill]
        fill_at = (p0 + bars) * 16 - max(fs, stop)
        for b in range(bars):
            st0 = (p0 + b) * 16
            root, q = chords[b]
            tones = [root + i for i in q]
            for inst, pat in parts:  # drums
                pat = pat * (32 // len(pat)) if len(pat) < 32 else pat
                kind = inst.rstrip("0123456789") if inst.startswith("hat") else inst
                iskick = inst in ("kick", "deep", "ind", "tight", "soft")
                for i in range(16):
                    v = VEL.get(pat[(b % 2) * 16 + i], 0)
                    if not v or st0 + i >= end or (st0 + i >= fill_at and not (iskick and i % 4 == 0) and fill): continue
                    if iskick: s.kicks.add(st0 + i)
                    x = s.kit["hat%d" % s.rng.integers(3)] if inst == "hat" else s.kit[inst]
                    s.add("perc" if inst in PERC else "hats" if kind in ("hat", "ohat") else "kick" if iskick else "snare", st0 + i, x, v * dyn * s.rng.uniform(.92, 1.04), PANS.get(kind, 0))
            if bass:  # bass line
                pat = bass if len(bass) == 32 else bass * 2
                lowest = blo + (root - blo) % 12
                for i in range(16):
                    c = pat[(b % 2) * 16 + i]
                    if c in ".-" or st0 + i >= end: continue
                    ln = 1
                    while i + ln < 16 and pat[(b % 2) * 16 + i + ln] == "-": ln += 1
                    m = lowest + {"0": 0, "o": 12, "5": q[2] if len(q) > 2 else 7, "3": q[1], "7": 10, "2": 1, "4": 5, "6": 9}[c]
                    s.add("bass", st0 + i, voice(bv, m, round(ln * s.step * .92, 4), bright(st0) if br[0] != br[1] else 1.0), bg * (1.0 if i % 4 == 0 else .84))
            for k, (pat, v, lo, g, pan) in enumerate(seq):  # arpeggios
                ts = sorted({lo + (m - lo) % 12 for m in tones})
                for i in range(16):
                    c = pat[((b * 16) + i) % len(pat)]
                    if c in ".-" or st0 + i >= end: continue
                    ln = 1
                    while i + ln < 16 and pat[((b * 16) + i + ln) % len(pat)] == "-": ln += 1
                    j = int(c, 16)
                    s.add("arp%d" % k, st0 + i, voice(v, ts[j % len(ts)] + 12 * (j // len(ts)), round(ln * s.step, 4), bright(st0 + i)), g * (1.0 if i % 4 == 0 else .72), pan * (-1) ** (i // 2 % 2))
            if stab:
                pat, v, lo, g = stab
                pat = pat if len(pat) == 32 else pat * 2
                for i in range(16):
                    c = VEL.get(pat[(b % 2) * 16 + i], 0)
                    if c and st0 + i < end:
                        ln = 1
                        while i + ln < 16 and pat[(b % 2) * 16 + i + ln] == "-": ln += 1
                        for m in {lo + (m - lo) % 12 for m in (tones if len(tones) < 5 else tones[1:])}: s.add("stab", st0 + i, voice(v, m, round(max(1.5, ln) * s.step, 4), bright(st0)), g * c)
            if chip:  # (pattern, lowest note, gain)
                pat, lo, g = chip
                pat = pat if len(pat) == 32 else pat * 2
                ts = sorted(lo + (m - lo) % 12 for m in tones[:4])
                for i in range(16):
                    c = VEL.get(pat[(b % 2) * 16 + i], 0)
                    if c and st0 + i < end:
                        ln = 1
                        while i + ln < 16 and pat[(b % 2) * 16 + i + ln] == "-": ln += 1
                        s.add("chip", st0 + i, voice("chip", ts[0], round(ln * s.step * .92, 4), bright(st0 + i), 0, ",".join(str(m - ts[0]) for m in ts)), g * c, -.4 if i % 8 < 4 else .4)
            if gtr:
                pat = gtr if len(gtr) == 32 else gtr * 2
                lo = 40 if s.cfg.get("drop") is None else s.cfg["drop"]
                for i in range(16):
                    c = pat[(b % 2) * 16 + i]
                    if c in ".-" or st0 + i >= end: continue
                    ln = 1
                    while i + ln < 16 and pat[(b % 2) * 16 + i + ln] == "-": ln += 1
                    m = lo + (root - lo) % 12 + (1 if c == "2" else 12 if c == "o" else 3 if c == "3" else 0)
                    s.add("gtr", st0 + i, voice("gtr" if ln > 1 else "chug", m, round(ln * s.step * .95, 4)), 1.0 if c != "x" else .9)
            if pad and (b == 0 or ch[b % len(ch)] != ch[(b - 1) % len(ch)]):
                v, lo, g = pad
                ln = 1
                while b + ln < bars and ch[(b + ln) % len(ch)] == ch[b % len(ch)] and ln < 4: ln += 1
                for m in {lo + (m - lo) % 12 for m in tones}: s.add("pad", st0, voice(v, m, round(ln * 16 * s.step, 4), bright(st0)), g)
        for k, me in enumerate(mel):
            s.melody(me, p0, bars, chords, tr, k)
        # --- joints
        a, z = p0 * 16, (p0 + bars) * 16
        if crash: s.add("fx", a, s.kit["crash"], .55 * dyn)
        if impact: s.add("fx", a, s.kit["impact"], 1.1)
        if fill == "tom":
            for i, (k, g) in enumerate(((0, .8), (1, .7), (2, .8), (3, 1))): s.add("snare", z - 4 + i, s.kit["tom%d" % k], g * dyn * (z - 4 + i < end))
        if fill == "bigtom":
            for i, k in enumerate((0, 0, 1, 1, 2, 2, 3, 3)): s.add("snare", z - 8 + i, s.kit["tom%d" % k], (.7 + .04 * i) * dyn * (z - 8 + i < end))
            for i in (0, 3, 6): s.add("snare", z - 8 + i, s.kit["crack"], .6 * dyn)
        if fill == "retrig":  # six rows: the snare is cut into ever shorter, higher pieces
            at = 0.0
            for i, ln in enumerate((1, 1, 1, .5, .5, .5, .5, .25, .25, .25, .25)):
                x = s.kit["snare"]
                ix = np.arange(0, x.shape[1] - 1, 1 + .06 * i)
                x = np.stack([np.interp(ix, np.arange(x.shape[1]), c) for c in x])[:, :int(ln * 1.6 * s.step * SR)]
                if z - 6 + at < end: s.add("snare", z - 6 + at, (x * env(x.shape[1], .0005, .004)).astype(np.float32), (.45 + .05 * i) * dyn)
                at += ln
        if fill.startswith("snr"):
            for i in range(fs):
                if (i % 4 == 0 or (i >= fs // 4 and i % 2 == 0) or i >= fs // 2) and z - fs + i < end: s.add("snare", z - fs + i, s.kit["crack"], (.15 + .6 * i / fs) * dyn)
        if riser:
            d = riser * 16 * s.step
            t = T(d)
            u = t / d
            x = np.stack([filt(s.rng.standard_normal(len(t)), 300 * (1 + k), 2500) for k in range(2)]) * (1 - u) + np.stack([filt(s.rng.standard_normal(len(t)), 2500, 10000) for _ in "LR"]) * u
            tone = osc(hz(s.key + tr) * d * (2 ** (u * 2) - 1) / (2 * np.log(2)), hz(s.key), "saw", 600 + 3000 * u)
            s.add("fx", z - riser * 16, ((x * .35 + tone * .22) * u ** 2 * env(len(t), .01, .02)).astype(np.float32), .8)
            s.add("fx", z - 2.0 / s.step, s.kit["rev"], .5)
        for r in stut: s.stutters.append((a + r[0], r[1], r[2]))
        s.pos += bars

    def melody(s, me, p0, bars, chords, tr, idx):
        text, v, octave, g = me[:4]
        opt = me[4] if len(me) > 4 else ""
        lines = [l.split() for l in text.split("|")]
        prev = 0
        for b in range(bars):
            pos = 0
            for tok in lines[b % len(lines)]:
                d, ln = tok.split(":")
                ln = int(ln)
                if d == "r": prev = 0
                else:
                    m = s.deg(d, tr) + 12 * octave
                    pcs = {(chords[b][0] + i) % 12 for i in chords[b][1]}
                    s.total += ln
                    if ln >= 4 and m % 12 not in pcs: s.bad.append("%d.%d %s:%d" % (p0 + b, pos, d, ln))
                    at = (p0 + b) * 16 + pos
                    dur = round(ln * s.step * (.96 if ln > 1 else .8), 4)
                    vel = g * (1.0 if pos % 4 == 0 else .9)
                    fx = "".join(c for c in d if c in "^v")
                    if "*" in d:
                        for i in range(ln): s.add("lead" if idx == 0 else "lead2", at + i, voice(v, m, round(s.step * .8, 4)), vel * (1 - .5 * i / ln))
                        prev, pos = m, pos + ln
                        continue
                    s.add("lead" if idx == 0 else "lead2", at, voice(v, m, dur, 1.0, prev if v in ("saw", "square", "sync", "reed", "sax", "whistle", "upright", "lead8", "flute") and abs(prev - m) < 8 else 0, fx), vel, 0 if idx == 0 else s.cfg.get("pan2", 0))
                    if "h" in opt:  # nearest chord tone at least a third below
                        h = max(x for x in range(m - 12, m - 2) if x % 12 in pcs)
                        s.add("harm", at, voice(v if v != "sync" else "saw", h, dur, 1.0, 0, fx if v in ("saw", "square", "lead8", "brass", "reed") else ""), vel)
                    if "o" in opt: s.add("harm", at, voice(v, m - 12, dur), vel * .8)
                    prev = m
                pos += ln
            assert pos == 16, (s.name, "bar", p0 + b, pos, lines[b % len(lines)])

    # ------------------------------------------------------------ mixdown
    def render(s):
        assert s.pos == s.bars, (s.name, s.pos, s.bars)
        beat = 4 * s.step * SR
        want = dict(kick=-17.5, snare=-21, hats=-31, perc=-27, fx=-27, bass=-18.5, lead=-19, lead2=-22, harm=-25, arp0=-25, arp1=-28, arp2=-29, stab=-25, chip=-25, pad=-27, gtr=-23)
        want.update(s.cfg.get("want", {}))
        lowcut = dict(lead=180, lead2=150, harm=180, arp0=190, arp1=250, arp2=250, stab=170, chip=220, pad=170, fx=30, hats=4000, perc=60, snare=90, gtr=90)
        for at, size, reps in s.stutters:  # repeat a slice of the machine
            a, w = int(at * s.step * SR), int(size * s.step * SR)
            for k in ("kick", "snare", "hats", "perc", "bass", "arp0", "arp1", "stab", "chip"):
                if k not in s.bus: continue
                sl = s.bus[k][:, a:a + w] * env(w, .001, .003).astype(np.float32)
                for r in range(1, reps): s.bus[k][:, a + r * w:a + (r + 1) * w] = sl[:, :s.bus[k][:, a + r * w:a + (r + 1) * w].shape[1]]
        f = np.fft.rfftfreq(s.n, 1 / SR)
        for k, x in s.bus.items():
            w = x[:, :s.n // 4096 * 4096].reshape(2, -1, 4096)
            p = (w ** 2).mean((0, 2))
            if p.max() > 0: x *= 10 ** (want[k] / 20) / np.sqrt(p[p > p.max() * .02].mean())
        duck = np.ones(s.n, np.float32)
        t = T(.26)
        dip = 1 - s.cfg.get("duck", .55) * np.exp(-t * 11) * env(len(t), .004, .03)
        for k in s.kicks:
            i = (np.arange(len(t)) + round((k + (s.swing if k % 2 else 0)) * s.step * SR)) % s.n
            duck[i] = np.minimum(duck[i], dip)
        for k in s.bus:
            if k in ("bass", "stab", "chip", "pad", "arp0", "arp1", "arp2", "gtr"): s.bus[k] *= duck if k != "gtr" else duck ** .5
        def echo(x, d, fb, g):  # ping-pong round the loop
            y = x.copy()
            for i in range(1, 6):
                e = np.roll(x, round(i * d), axis=1) * (g * fb ** (i - 1))
                y += np.stack([e[0] * (1.3 if i % 2 else .5), e[1] * (.5 if i % 2 else 1.3)])
            return y
        el = s.cfg.get("echo", .36)
        for k, d, fb, g in (("lead", .75, .42, el), ("lead2", .75, .4, el), ("chip", .75, .4, .3), ("arp0", .75, .4, .3), ("arp1", .5, .5, .4), ("arp2", 1.5, .5, .5)):
            if k in s.bus: s.bus[k] = echo(s.bus[k], d * beat, fb, g)
        sends = dict(lead=.45, lead2=.6, harm=.6, arp0=.5, arp1=.8, arp2=1.0, stab=.5, chip=.5, pad=.6, snare=.22, perc=.4, fx=.4, gtr=.12, kick=.02)
        dry, wet = np.zeros((2, len(f)), complex), np.zeros((2, len(f)), complex)
        for k in list(s.bus):
            X = np.fft.rfft(s.bus.pop(k))
            if k in lowcut: X *= f ** 2 / (f ** 2 + lowcut[k] ** 2)
            dry += X
            wet += X * sends.get(k, 0)
        t = T(s.cfg.get("room", 1.4) * 1.1)
        rt = s.cfg.get("room", 1.4)
        ir = np.stack([filt(s.rng.standard_normal(len(t)), 300, 5200) * 10 ** (-3 * t / rt) * np.clip((t - .012) * 60, 0, 1) for _ in "LR"])
        ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
        X = dry + s.cfg.get("wet", .24) * wet * np.fft.rfft(ir, s.n)
        # master EQ: rumble out, a small dip where weapons and explosions crack, a little air
        lf = np.log2(np.maximum(f, 1))
        dipdb = s.cfg.get("dip", 2.0)
        X *= f ** 3 / (f ** 3 + 30.0 ** 3) * 10 ** ((-dipdb * np.exp(-((lf - np.log2(2600)) / .8) ** 2) + s.cfg.get("air", 3.0) * f ** 2 / (f ** 2 + 6500.0 ** 2)) / 20)
        # mono below 120 Hz
        mid, side = (X[0] + X[1]) / 2, (X[0] - X[1]) / 2 * f ** 2 / (f ** 2 + 120.0 ** 2)
        return np.fft.irfft(np.stack([mid + side, mid - side]), s.n)


# ---------------------------------------------------------------- master
def lufs(x):
    """BS.1770 integrated loudness with circular K-weighting"""
    n = x.shape[1]
    z = np.exp(-1j * TAU * np.arange(n // 2 + 1) / n)
    H = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z ** 2) / (1 - 1.69065929318241 * z + .73248077421585 * z ** 2) * (1 - 2 * z + z ** 2) / (1 - 1.99004745483398 * z + .99007225036621 * z ** 2)
    y = np.fft.irfft(np.fft.rfft(x) * H, n) ** 2
    c = np.concatenate([[0], np.cumsum(y.sum(0))])
    a = np.arange(0, n - int(.4 * SR), int(.1 * SR))
    p = (c[a + int(.4 * SR)] - c[a]) / int(.4 * SR)
    p = p[p > 10 ** ((-70 + .691) / 10)]
    p = p[p > p.mean() * .1]
    return -.691 + 10 * np.log10(p.mean())


def limiter(x, top):
    """circular look-ahead limiter"""
    w = int(.004 * SR)
    g = np.minimum(1, top / np.maximum(np.abs(x).max(0), 1e-9))
    for k in (1, 2, 4, 8, 16, 32, 64, 128, w - 128): g = np.minimum(np.minimum(g, np.roll(g, k)), np.roll(g, -k))  # minimum over +-(2w)
    n = len(g)
    f = np.fft.rfftfreq(n)
    win = np.hanning(2 * w + 1)
    k = np.zeros(n)
    k[:w + 1], k[-w:] = win[w:], win[:w]
    g = np.fft.irfft(np.fft.rfft(g) * np.fft.rfft(k / win.sum()), n)
    return x * g


def master(x, level):
    for _ in range(4):
        x = x * 10 ** ((level - lufs(x)) / 20)
        x = np.tanh(x * .8) / .8  # gentle glue
        x = limiter(x, .79)
    return x


def write(name, x):
    with tempfile.NamedTemporaryFile(suffix=".raw") as tmp:
        (np.clip(x, -1, 1).T * 32767).round().astype("<i2").tofile(tmp.name)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")], check=True)


