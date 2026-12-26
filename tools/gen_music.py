#!/usr/bin/env python3
"""Composes and synthesises the soundtrack into music/. numpy + ffmpeg only. Run: python3 tools/gen_music.py [name ...]
Style: Amiga tracker / demoscene. 8-bit drum breaks, octave basses, chords as 50 Hz chip arpeggios, slides, retriggers, echo channels three rows late.
Everything is written into circular buffers, so note tails, echo and reverb wrap round and the loops are seamless.

Notation  melody: "degree:length in 16ths", one bar per |, 8 = octave above 1, + sharpens, - flattens, r = rest,
          ^ slides up into the note, v falls off at its end, * retriggers it every row.
          grooves: "instrument:pattern", X accent, x normal, g ghost. Patterns are 16 or 32 steps.
          bass: 0 root, o octave, 5 fifth, 3 third, 7 seventh, 2 flat second, - holds. arps: index of the chord tone.
The theme of the title (rising 1-5-8) is the seed of every region's motif, and comes back in the Ledger and its boss."""
import copy, os, re, subprocess, sys, tempfile, zlib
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


@lru_cache(None)
def smooth(n, up=True):
    """the next length made of 2, 3 and 5 only: Fourier transforms of other lengths take many times longer"""
    while True:
        k = n
        for q in (2, 3, 5):
            while k % q == 0: k //= q
        if k == 1: return n
        n += 1 if up else -1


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


def valve(x, g, bias):
    """asymmetric overdrive at twice the sample rate, so that high notes do not whistle"""
    n, w = len(x), smooth((len(x) + 256) // 2 + 1) * 2
    y = np.fft.irfft(np.fft.rfft(x, w), 2 * w) * 2
    y = np.tanh(g * y + bias) - np.tanh(bias)
    return np.fft.irfft(np.fft.rfft(y)[:w // 2 + 1], w)[:n] / 2


def cabinet(x):
    """a 12 inch speaker: no deep bass, a bump where it barks, nothing above 5 kHz"""
    n, w = len(x), smooth((len(x) + 1024) // 2 + 1) * 2
    f = np.fft.rfftfreq(w, 1 / SR)
    l = np.log2(np.maximum(f, 1))
    db = 4.5 * np.exp(-((l - np.log2(2500)) / .55) ** 2) + 2.5 * np.exp(-((l - np.log2(130)) / .5) ** 2) - 3 * np.exp(-((l - np.log2(480)) / .6) ** 2)
    g = 10 ** (db / 20) * (f / 85) ** 2 / np.sqrt(1 + (f / 85) ** 4) / np.sqrt(1 + (f / 4700) ** 10)
    return np.fft.irfft(np.fft.rfft(x, w) * g, w)[:n]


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
    if kind == "squeeze":  # accordion: two reeds that beat against each other
        t = T(d + .05)
        ph = bend(f, t, .004, 5.0, .2, gl, fx=fx)
        x = lambda r, p: osc(ph * r + p, f, "pulse", 3600 * br, width=.3) + .45 * osc(ph * 2 * r + p, 2 * f, "pulse", 3600 * br, width=.24)
        return st(x(.9955, 0) + .5 * x(1.0045, .3), x(1.0045, .3) + .5 * x(.9955, 0)) * .6 * (.92 + .08 * np.sin(TAU * 6 * t)) * env(len(t), .014, .045)
    if kind == "mute":  # trumpet with a plunger: the formant opens on every note
        t = T(d + .05)
        ph = bend(f, t, .012, 5.6, .16, gl, .8, fx)
        w = np.clip(t / .09, 0, 1) * (.75 + .25 * np.exp(-t * 3))
        lo, hi = (osc(ph, f, "saw", 5000 * br, form=[(c, .3 * c, 1.0), (2.6 * c, .4 * c, .3)]) for c in (750, 1700))
        return st(np.tanh(1.7 * (lo * (1 - w) + 1.25 * hi * w))) * env(len(t), .01, .05)
    # --- tuned percussion and keys
    if kind == "steel":  # steel drum: the second and third partials swell a moment after the stroke
        t = T(d + .45)
        x = lambda r: np.sin(TAU * f * r * t) * np.exp(-t * 3.6) + .55 * np.sin(TAU * 2.003 * f * r * t) * np.exp(-t * 5) * np.clip(t * 45, 0, 1) + .28 * np.sin(TAU * 3.01 * f * t) * np.exp(-t * 9) * np.clip(t * 60, 0, 1) + .12 * np.sin(TAU * 4.7 * f * t) * np.exp(-t * 40) * (f < 2500)
        return st(x(.9992), x(1.0008)) * env(len(t), .002, .2)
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
    # --- the rock band: strings into a hot valve amplifier and a guitar speaker
    if kind == "solo":  # lead guitar: pick, bend, late vibrato, and long notes start to feed back
        t = T(d + .07)
        ph = bend(f, t, .013, 5.7, .2, gl, .4, fx)
        x = osc(ph, f, "saw", br * (2600 + 3600 * np.exp(-t * 9))) + .45 * osc(ph, f, "pulse", 3800 * br, width=.13)
        x = filt(x, 160) * (.62 + .38 * np.exp(-t * 3.5)) + filt(np.random.default_rng(m).standard_normal(len(t)), 1500, 6000) * .25 * np.exp(-t * 160)
        y = cabinet(valve(x, 5.5, .3))
        y += .16 * np.sin(TAU * 2 * ph) * np.clip((t - .32) * 2.2, 0, 1)
        return st(y, .82 * y + .3 * np.roll(y, int(.011 * SR)) * np.clip(t * 90 - 1, 0, 1)) * env(len(t), .003, .06)
    if kind in ("power", "palm"):  # rhythm guitar, played twice, one take on each side
        t = T(d + .05)
        long = kind == "power"
        e = .55 + .45 * np.exp(-t * 1.6) if long else np.exp(-t * 13)
        c = 4200 if long else 900 + 2600 * np.exp(-t * 34)
        out = []
        for i, (r, q) in enumerate(((.9985, 0.0), (1.0016, .41))):
            x = sum(g * osc(f * r * k * t + q * k, f * k, "saw", c) for k, g in ((1, 1), (1.4983, .85), (2, .55)))
            x += filt(np.random.default_rng(m + 100 * i).standard_normal(len(t)), 900, 5000) * .3 * np.exp(-t * 130)
            y = cabinet(valve(filt(x, 75) * e, 3.6 if long else 4.4, .22))
            out.append(np.roll(y, int(.007 * SR * i)) * np.clip(t * 400 - 2.8 * i, 0, 1))
        return np.stack([out[0] + .18 * out[1], out[1] + .18 * out[0]]) * env(len(t), .002, .035) * (1 if long else 1.25)
    if kind == "organ":  # drawbars through a rotating speaker and a little dirt
        t = T(d + .12)
        w = np.sin(TAU * 6.4 * t)
        x = sum(a * np.sin(TAU * k * f * t + .5 * w * min(k, 3) * .4) for k, a in ((.5, .7), (1, 1), (1.4983, .7), (2, .6), (3, .3), (4, .35), (6, .12)) if k * f < 9000)
        x = np.tanh(.8 * x) + .3 * np.sin(TAU * 5 * f * t) * np.exp(-t * 60)
        return st(x * (1 + .3 * w), x * (1 - .3 * w)) * env(len(t), .006, .1)
    if kind == "pick":  # rock bass with a plectrum
        t = T(d + .03)
        x = osc(f * t, f, "saw", br * (520 + 2600 * np.exp(-t * 16))) + .9 * np.sin(TAU * f * t)
        return st(filt(valve(x, 1.7, .15), 30, 3600)) * (.6 + .4 * np.exp(-t * 6)) * env(len(t), .002, .025)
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


def rockkit():
    """a big room, 1986: kick with a beater, a snare whose reverb is cut off by a gate, a cowbell. Own noise, so the other tracks stay as they are."""
    rng = np.random.default_rng(1986)
    nz = lambda d, lo, hi: (lambda x: x / x.std() * .3)(filt(rng.standard_normal(int(d * SR)), lo, hi))
    k = {}
    t = T(.32)
    k["rock"] = st((np.tanh(2.3 * sine(52 + 150 * np.exp(-t * 42), t) * np.exp(-t * 10)) + .9 * nz(.32, 2200, 7500) * np.exp(-t * 260) + .16 * nz(.32, 90, 700) * np.exp(-t * 14)) * env(len(t), .0008, .05))
    t = T(.42)
    body = (np.sin(TAU * np.cumsum(188 + 70 * np.exp(-t * 55)) / SR) + .5 * np.sin(TAU * 331 * t)) * np.exp(-t * 19)
    hold = (.75 - .5 * t / .42) * np.clip((.27 - t) * 45, 0, 1)
    k["gate"] = np.stack([np.tanh(1.3 * (.95 * body + 1.7 * nz(.42, 1500, 9500) * np.exp(-t * 26) + 1.15 * nz(.42, 350, 6500) * hold)) for _ in "LR"]) * env(len(t), .0006, .04)
    t = T(.3)
    k["cow"] = st(filt(np.sign(np.sin(TAU * 562 * t)) + np.sign(np.sin(TAU * 845 * t)), 500, 4200) * (.5 * np.exp(-t * 14) + .5 * np.exp(-t * 60)) * .5 * env(len(t), .001, .06))
    return {n: x.astype(np.float32) for n, x in k.items()}


def ping(f, d, dec):
    t = T(d)
    return np.sin(TAU * f * t) * np.exp(-t * dec)


VEL = {"X": 1.0, "x": .74, "g": .36}
PERC = ("dum", "tek", "ka", "anvil", "shaker", "rim", "blip", "zap", "ride", "brush", "cow")
PANS = {"hat": .22, "ohat": -.2, "ride": -.3, "shaker": .35, "rim": -.25, "tek": .35, "ka": -.35, "anvil": .3, "blip": .5, "zap": -.4}


class Song:
    def __init__(s, name, bpm, key, scale, bars, swing=0.0, level=-16.0, **cfg):
        s.name, s.bpm, s.key, s.scale, s.bars, s.swing, s.level, s.cfg = name, bpm, key, scale, bars, swing, level, cfg
        s.step = 15.0 / bpm
        s.n = round(bars * 16 * s.step * SR)
        if cfg.get("rock") or cfg.get("fit"):  # a length that is quick to compute; the tempo moves by less than 0.1%
            s.n = smooth(s.n)
            s.step = s.n / (bars * 16 * SR)
        s.rng = np.random.default_rng(zlib.crc32(name.encode()))
        s.kit = drumkit(s.rng)
        if cfg.get("rock"): s.kit.update(rockkit())
        s.bus, s.kicks, s.cuts, s.pos, s.bad, s.total = {}, set(), [], 0, [], 0
        s.stutters, s.log = [], []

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

    def boom(s, bar, g=1.0):
        """an explosion on the downbeat"""
        t = T(3.2)
        fire = np.stack([filt(s.rng.standard_normal(len(t)), 40, 500) * np.exp(-t * 1.5) + .7 * filt(s.rng.standard_normal(len(t)), 300, 5000) * np.exp(-t * 6) for _ in "LR"])
        s.add("boom", bar * 16, ((np.tanh(2.4 * fire) + np.tanh(2 * sine(30 + 110 * np.exp(-t * 7), t) * np.exp(-t * 2))) * env(len(t), .001, 1)).astype(np.float32), g)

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
        s.log.append((bars, ch, tr, stop, dyn))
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
                iskick = inst in ("kick", "deep", "ind", "tight", "soft", "rock")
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
                    s.add("gtr", st0 + i, voice(("power" if ln > 1 else "palm") if s.cfg.get("rock") else "gtr" if ln > 1 else "chug", m, round(ln * s.step * .95, 4)), 1.0 if c != "x" else .9)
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
                    s.add("lead" if idx == 0 else "lead2", at, voice(v, m, dur, 1.0, prev if v in ("saw", "square", "sync", "reed", "sax", "whistle", "upright", "lead8", "flute", "squeeze", "mute", "solo") and abs(prev - m) < 8 else 0, fx), vel, 0 if idx == 0 else s.cfg.get("pan2", 0))
                    if "h" in opt:  # nearest chord tone at least a third below
                        h = max(x for x in range(m - 12, m - 2) if x % 12 in pcs)
                        s.add("harm", at, voice(v if v != "sync" else "saw", h, dur, 1.0, 0, fx if v in ("saw", "square", "lead8", "brass", "reed", "solo") else ""), vel)
                    if "o" in opt: s.add("harm", at, voice(v, m - 12, dur), vel * .8)
                    prev = m
                pos += ln
            assert pos == 16, (s.name, "bar", p0 + b, pos, lines[b % len(lines)])

    # ------------------------------------------------------------ mixdown
    def render(s, only=None):
        assert s.pos == s.bars, (s.name, s.pos, s.bars)
        if only is not None:
            for k in list(s.bus):
                if (k in TUNE) != (only == "tune"): del s.bus[k]
        beat = 4 * s.step * SR
        want = dict(kick=-17.5, snare=-19.5, hats=-28.5, perc=-27, fx=-27, bass=-18.5, lead=-19, lead2=-22, harm=-25, arp0=-25, arp1=-28, arp2=-29, boom=-20, stab=-25, chip=-25, pad=-27, gtr=-23)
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
        x = np.fft.irfft(np.stack([mid + side, mid - side]), s.n)
        auto = s.cfg.get("auto")  # volume curve: (from bar, gain, gain at the end). A step is over just before the downbeat, so the attack is whole
        if auto:
            at = [int(a[0] * 4 * beat) for a in auto] + [s.n]
            w = int(.012 * SR)
            curve = np.concatenate([np.geomspace(a[1], a[2], at[i + 1] - at[i]) for i, a in enumerate(auto)])
            c = np.cumsum(np.concatenate([curve, curve[:w]]))
            x *= (c[w:] - c[:-w]) / w
        return x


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




# ================================================================ compositions
# The theme: chords i VI III VII i VI iv V, then iv VII III VI iv V i i
THEME = ("1:3 5:3 8^:6 7:2 8:2|10:6 9:2 8:4 6:4|7:3 5:3 3:6 5:4|9^:8 7:4 4:4|"
         "1:3 5:3 8^:6 9:2 10:2|10:4 13^:6 12:2 10:4|11:6 10:2 8:4 4:4|9:6 7+:2 5v:8")
THEME2 = ("11:6 10:2 8:4 6:4|9:6 10:2 11:8|10:6 9:2 7:4 5:4|8:4 10:4 13^:8|"
          "11:6 10:2 8:4 11:4|12:6 11:2 9:4 7+:4|8:3 10:3 12:3 15^:7|15:4 12:2 10:2 8v:8")
# drums, all in rows of a pattern
BRK = "kick:X..x..x...X..x..X..x......X..x.. snare:....X..g.g..X..g....X..g.g..X.gg hat:X.xgX.xgX.xgX.xg ohat:......x.......x."
BRK2 = "kick:X.X.......XX....X.X...x...X...x. snare:....X..X.g..X..g....X..g.X..X.X. hat:X.X.X.X.X.X.X.X. ride:x.x.x.x.x.x.x.x."
EURO = "kick:X...X...X...X... snare:....X.......X... clap:....x.......x... hat:X.xxX.xxX.xxX.xx ohat:..x...x...x...x."
RISE = "kick:X...X...X...X... hat:x.x.x.x.x.x.x.x. ohat:..x...x...x...x."
OCT, GAL, FUNK, ROLL = "0.o.0.o.0.o.0.oo", "0.0o0.0o0.0o0.5o", "0..0o..0.7o.0.5o", "00o000o000o00o5o"
UP, WAVE, ZIG = "0123012301230123", "0123456543210123", "0213021302130213"


def title():
    """demo intro anthem, 140 BPM"""
    s = Song("title", 140, 62, MINOR, 80, room=2.0, wet=.32, want=dict(lead=-18, arp0=-25))
    T1, T2 = "Dm Bb F C Dm Bb Gm A", "Gm C F Bb Gm A Dm Dm"
    ar = (WAVE, "neon", 62, 1, .4)
    ch = ("X--.X--.X-X-..X-", 57, 1)
    s.sec(8, "Dm Dm Bb Bb C C Dm A", EURO, OCT, seq=[ar], chip=ch, impact=True, fill="retrig", mel=[("8*:4 r:12|8:2 10:2 12:2 15:2 12:2 10:2 8:2 5:2|10*:4 r:12|6:2 8:2 10:2 13:2 10:2 8:2 6:2 3:2|11*:4 r:12|7:2 9:2 11:2 14:2 11:2 9:2 7:2 4:2|15*:4 12:4 10:4 8:4|9:4 7+:4 5v:8", "lead8", 0, .8)])
    s.sec(8, T1, BRK, GAL, seq=[ar], chip=ch, mel=[(THEME, "saw", 0, 1)])
    s.sec(8, T1, BRK2 + " clap:....x.......x...", GAL, seq=[ar], chip=ch, stab=("X-....X-....X-..", "stab", 57, 1), mel=[(THEME, "saw", 0, 1, "h"), ("r:16|r:8 13:2 12:2 10:2 8:2|r:16|r:8 14:2 11:2 9:2 7:2|r:16|r:16|r:8 11:2 13:2 15:4|r:8 9:2 7+:2 9:2 12:2", "lead8", 0, .7)], fill="retrig")
    s.sec(8, T2, EURO, OCT, seq=[ar], pad=("pad", 53, 1), chip=("..x...x...x...x.", 57, 1), mel=[(THEME2, "brass", 0, 1, "h")], impact=True)
    s.sec(8, "Bbmaj7 C Am7 Dm Bbmaj7 C A A", "kick:X.....x...X..... rim:....X..x....X..x hat:x.x.x.x.x.x.x.x. shaker:..x...x...x...x.", "0--0--o---0--5--", "slap", chip=("X---....X---....", 57, 1), seq=[("0.1.2.3.4.3.2.1.", "glass", 62, 1, .5)],
          mel=[("10:6 9:2 8:2 7:2 5:4|9:6 8:2 7:8|9:6 8:2 7:2 5:2 3:4|8v:12 r:4|10:2 12:2 13:4 12:2 10:2 8:4|11:2 12:2 14:4 11:2 9:2 7:4|9:3 7+:3 9:3 12^:7|12*:8 9:4 7+:4", "flute", 0, 1)], fill="")
    s.sec(8, "Bb Bb C C Dm Dm A A", RISE, "0.0.0.0.0.0.0.0.", seq=[ar, ("0214320143210421", "pluck", 74, .8, .6)], pad=("choir", 57, 1), chip=("xxxxxxxxxxxxxxxx", 57, .8), mel=[("r:16|r:16|r:16|r:16|1:3 5:3 8^:10|1:3 5:3 8^:10|5:3 9:3 12^:10|5:3 9:3 12*:10", "brass", 0, .9)], br=(.35, 1.3), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, T1, EURO + " crack:.......g.g.....g", GAL, tr=2, seq=[ar], chip=ch, pad=("choir", 57, .8), stab=("X-....X-....X-..", "stab", 57, 1), mel=[(THEME, "brass", 0, 1, "h"), (THEME, "saw", 0, .9)], impact=True, fill="bigtom")
    s.sec(8, T2, EURO + " crack:.......g.g.....g", GAL, tr=2, seq=[ar], chip=ch, pad=("choir", 57, .8), mel=[(THEME2, "saw", 0, 1, "h"), (THEME2, "brass", 0, .9)], impact=True, fill="retrig")
    s.sec(8, T1, BRK2, ROLL, "acid", seq=[ar], chip=ch, mel=[("1:1 3:1 5:1 8:1 5:1 8:1 10:1 12:1 15^:4 12:4|13:2 12:2 10:2 8:2 13:2 12:2 10:2 6:2|10:3 12:3 14:3 17^:7|16:2 14:2 11:2 9:2 7*:4 9:4|8:1 9:1 10:1 12:1 10:1 12:1 15:1 17:1 15*:4 12:4|13:3 15:3 17^:6 15:2 13:2|11:2 13:2 15:2 13:2 11:2 10:2 8:2 6:2|9:2 12:2 14+:4 16v:8", "lead8", 0, 1)])
    s.sec(8, T2, EURO, GAL, seq=[ar], chip=ch, stab=("X-....X-....X-..", "stab", 57, 1), mel=[(THEME2, "saw", 0, 1, "h"), (THEME2, "lead8", 0, .7)], impact=True, fill="retrig")
    return s


EARTH_A = ("1:2 5:2 8^:6 9:2 10:2 9:2|10:3 9:3 8:4 6:2 8:4|7:2 10:2 12^:6 11:2 10:4|9:3 11:3 9:2 7:4 r:4|"
           "12:3 10:3 8:2 5:2 8:2 10:4|10:3 12:3 13^:6 10:4|11:3 10:3 8:2 11:4 13:4|12*:4 11:2 9:2 7+v:8")
EARTH_B = ("10:3 12:3 13^:10|14:6 13:2 11:4 9:4|12^:8 r:2 10:2 8:4|10:6 9:2 7:8|10:3 8:3 10:2 13:8|14:6 11:2 16^:8|16:6 14+:2 12:4 9:4|12*:6 r:2 7+:4 9:4")
EARTH_C = ("8:1 r:2 8:1 r:2 8:2 10:2 8:2 r:4|r:4 5:2 8:2 10:2 11:2 10:4|8:1 r:2 8:1 r:2 8:2 6:2 8:2 r:4|r:4 13:2 12:2 10:2 8:2 6:4|"
           "9:1 r:2 9:1 r:2 9:2 11:2 9:2 r:4|r:4 14:2 13:2 11:2 9:2 7:4|12:3 11:3 9:2 7+:4 9:4|12*:4 14+:4 16v:8")
EARTH_SOLO = ("8:1 10:1 12:1 10:1 12:2 15^:4 14:2 12:2 10:2|13:2 12:1 10:1 8:2 10:2 13:4 10:4|7:1 10:1 12:1 14:1 12:2 14:2 17^:4 14v:4|16:3 14:3 11:2 9*:4 11:4|"
              "12:1 13:1 12:1 10:1 8:2 10:2 12:2 15^:6|17:2 15:2 13:2 12:2 10:4 8:4|11:1 13:1 15:1 13:1 11:2 13:2 18^:4 15:4|14+:3 16:3 14+:2 12v:8")


def earth():
    """heroic racer: slap bass, brass, 150 BPM"""
    s = Song("earth", 150, 64, MINOR, 80, want=dict(gtr=-26, chip=-25))
    A, A7, B = "Em C G D Em C Am B", "Em7 Cmaj7 G D Em7 Cmaj7 Am7 B7", "C D Em G C D B B"
    c1, ar = ("X-..X-..X-.X-.X-", 55, 1), (ZIG, "neon", 64, 1, .4)
    s.sec(8, "Em7 Em7 G A Em7 Em7 C D", BRK, FUNK, "slap", chip=c1, stab=("X..X....X..X..X.", "brass", 55, 1), impact=True, fill="retrig", mel=[(
        "8:1 r:1 8:2 10:2 11:1 12:3 10:2 8:4|r:8 7:2 8:2 5:4|10:3 12:3 14:2 12:4 10:4|11:3 9:3 6+:2 8:8|8:1 r:1 8:2 10:2 11:1 12:3 10:2 8:4|r:8 14:2 15^:6|13:3 12:3 10:2 8:4 6:4|9*:4 11:4 14v:8", "lead8", 0, .9)])
    s.sec(8, A, BRK, FUNK, "slap", chip=c1, seq=[ar], mel=[(EARTH_A, "saw", 0, 1)])
    s.sec(8, A, BRK2, FUNK, "slap", chip=c1, seq=[ar], gtr="0--.x..x0--.x.x.", mel=[(EARTH_A, "saw", 0, 1, "h")], fill="retrig")
    s.sec(8, B, EURO, GAL, "synth", chip=("..X-..X-..X-..X-", 55, 1), seq=[(WAVE, "neon", 64, 1, .4)], pad=("pad", 52, 1), mel=[(EARTH_B, "brass", -1, 1, "h"), ("r:8 13:2 12:2 10:2 8:2|r:16|r:8 12:2 10:2 8:2 5:2|r:16|r:8 13:2 12:2 10:2 8:2|r:16|r:16|r:16", "lead8", 0, .7)], impact=True)
    s.sec(8, "Em7 Em7 Cmaj7 Cmaj7 D D B7 B7", BRK2 + " tek:..x..x...x..x...", "0..0..0.o..7..5.", "slap", stab=("X..X..X.........", "brass", 55, 1), chip=("........X-X-X-X-", 55, 1), mel=[(EARTH_C, "square", 0, 1)], fill="bigtom")
    s.sec(8, "Am7 D G Cmaj7 Am7 B7 Em Em", "kick:X.....x...X..... rim:....X..x....X..x hat:X.xgX.xgX.xgX.xg shaker:..x...x...x...x.", "0--.5-o-0--.5-o-", "slap", chip=("X---....X---....", 55, 1), seq=[("0.1.2.3.4.3.2.1.", "glass", 64, 1, .5)], pad=("air", 55, 1),
          mel=[("11:6 10:2 8:4 6:4|9:6 8:2 7:8|10:6 9:2 7:4 5:4|8:2 10:2 13:4 12:8|11:3 13:3 15:2 13:4 11:4|12:6 11:2 9:4 7+:4|8:3 9:3 10:2 12^:8|12:2 10:2 8:4 5v:8", "flute", 0, 1)], fill="")
    s.sec(8, "Em Em D D C C B B", RISE, "0000000000000000", "acid", seq=[ar, ("0214320143210421", "pluck", 76, .8, .6)], chip=("xxxxxxxxxxxxxxxx", 55, .8), br=(.35, 1.4), fill="snr2", riser=4, crash=False, stop=2, mel=[("r:16|r:16|r:16|r:16|1:3 5:3 8^:10|1:3 5:3 8^:10|5:3 9:3 12^:10|5:3 9:3 12*:10", "brass", 0, .8)])
    s.sec(8, A, BRK2, ROLL, "synth", tr=3, chip=c1, seq=[ar], gtr="0--.x..x0--.x.x.", mel=[(EARTH_SOLO, "lead8", -1, 1)], impact=True, fill="retrig")
    s.sec(8, A, EURO, GAL, "synth", tr=2, chip=c1, seq=[ar], stab=("X..X....X..X..X.", "brass", 55, 1), mel=[(EARTH_A, "saw", 0, 1, "h"), (EARTH_A, "brass", -1, .9)], impact=True, fill="bigtom")
    s.sec(8, B, EURO + " crack:.......g.g.....g", GAL, "synth", tr=2, chip=c1, seq=[(WAVE, "neon", 64, 1, .4)], pad=("choir", 55, 1), mel=[(EARTH_B, "brass", -1, 1, "h"), (EARTH_B, "saw", -1, .9)], impact=True, fill="retrig")
    return s


MOON_A = "1:3 5:3 9^:10|8:3 9:3 5:10|6:3 10:3 12^:10|10:3 8:3 6:10|5:3 7:3 10^:10|12:6 10:2 7:8|11:3 9:3 7:10|9:2 11:2 14^:4 11v:8"
MOON_B = "10:6 9:2 8:8|9:6 8:2 7:8|8:3 5:3 8:2 10:4 8:4|12^:12 r:4|13:6 12:2 10:8|11:6 12:2 14^:8|12:8 9:8|12:6 11:2 9:4 7+:4"


def moon():
    """cold liquid breakbeat, 144 BPM: lots of space, but the break never sleeps"""
    s = Song("moon", 144, 66, MINOR, 72, want=dict(lead=-18.5, bass=-18, pad=-26, arp0=-25, arp1=-26, snare=-22), room=2.8, wet=.42, echo=.46, dip=2.5, air=4)
    A, B = "F#madd9 F#madd9 Dmaj7 Dmaj7 A A E E", "D E F#m F#m D E C#m C#"
    brk = "kick:X.........x.....X..x......x..... rim:....X.......X.......X..g....X..g hat:X.xgx.xgX.xgx.xg shaker:..x...x...x...x."
    br2 = "kick:X.........x.....X..x......x..... snare:....X..g.g..X.......X..g.g..X..g hat:X.xgx.xgX.xgx.xg ride:x...x...x...x..."
    ba = "0--0..o-..0-..5."
    gl, sp = ("0.3.1.4.2.5.3.1.", "pluck", 66, 1, .6), ("0-..2-..1-..3-..", "glass", 78, 1, .6)
    cp = ("X-.....X-.....X-", 54, 1)
    s.sec(8, A, brk, ba, "dark", seq=[gl], pad=("air", 57, 1), chip=cp, mel=[("9*:6 r:10|r:16|12*:6 r:10|r:16|10*:6 r:10|r:16|11*:6 r:10|r:8 9:4 7:4", "bell", 0, .8)], fill="", impact=True)
    s.sec(8, A, brk, ba, "dark", seq=[gl, sp], pad=("air", 57, 1), mel=[(MOON_A, "flute", 0, 1)], fill="retrig")
    s.sec(8, A, br2, "0.o0..o0..0o..5o", "reese", seq=[gl, sp], chip=cp, mel=[(MOON_A, "lead8", 0, 1), ("r:8 12:2 9:2 8:4|r:16|r:8 12:2 10:2 8:4|r:16|r:8 14:2 12:2 10:4|r:16|r:8 14:2 11:2 9:4|r:16", "bell", 0, .7)])
    s.sec(8, B, br2 + " clap:....x.......x...", GAL, seq=[(ZIG, "neon", 66, 1, .4)], pad=("pad", 54, 1), chip=("..x...x...x...x.", 54, 1), mel=[(MOON_B, "saw", -1, .9), (MOON_B, "lead8", 0, .5)], impact=True)
    s.sec(8, "Bm7 E Amaj7 Dmaj7 Bm7 C#7 F#m F#m", "kick:X.X............. rim:............X... hat:x...x...x...x...", "0---------------", "dark", seq=[("0-..1-..2-..3-..4-..3-..2-..1-..", "glass", 66, 1, .6)], pad=("choir", 54, 1),
          mel=[("11:6 10:2 8:8|9:6 8:2 7:8|10:6 9:2 7:8|8:2 10:2 12^:12|11:3 13:3 15^:10|14+:6 12:2 9:8|8:3 9:3 10:2 12:8|9:16", "whistle", 0, 1)], fill="", impact=True)
    s.sec(8, "D D E E F#m F#m C# C#", RISE, "0000000000000000", "acid", seq=[gl, ("0213241302132413", "neon", 78, .7, .6)], chip=("x.xxx.xxx.xxx.xx", 54, .8), br=(.3, 1.2), fill="snr", riser=4, crash=False, stop=2)
    s.sec(8, B, EURO, GAL, seq=[(ZIG, "neon", 66, 1, .4), sp], pad=("pad", 54, 1), chip=cp, mel=[(MOON_B, "saw", -1, 1, "h"), (MOON_B, "lead8", 0, .6)], impact=True, fill="retrig")
    s.sec(8, A, br2, "0.o0..o0..0o..5o", "reese", tr=3, seq=[gl, sp], chip=cp, mel=[("8:1 9:1 10:1 12:1 9^:4 8:2 5:2 9:4|r:4 12:2 9:2 8:2 5:2 3:4|10:1 12:1 13:1 12:1 10^:4 8:2 6:2 10:4|r:4 13:2 12:2 10:2 8:2 6:4|12:1 14:1 12:1 10:1 7^:4 10:2 12:2 14:4|r:4 17:2 14:2 12:2 10:2 7:4|11*:4 9:4 11:4 14:4|16:2 14:2 11:2 9:2 7v:8", "lead8", -1, 1)], impact=True)
    s.sec(8, A, brk, ba, "dark", seq=[gl, sp], pad=("air", 57, 1), chip=cp, mel=[(MOON_A, "flute", 0, 1), (MOON_A, "bell", 0, .6)], fill="retrig")
    return s


MARS_A = ("1:3 2:1 3:4 5^:6 4:1 3:1|4:4 6:6 5:2 4:4|5:2 6:1 5:1 4:2 3:2 5:4 3:2 2:2|2:4 4:4 7^:6 6:2|"
          "8:6 7:1 6:1 5:4 8:4|9:4 11^:6 9:2 6:4|8:2 9:1 8:1 6:2 4:2 6:4 8:4|5:2 4:2 3:2 2:2 1v:8")
MARS_B = ("13:6 12:2 11:4 9:4|11:3 13:3 11:2 9:8|12:6 11:1 10:1 8:8|5:4 8:4 10^:8|14:6 13:2 11:4 9:4|9:3 11:3 14^:10|15:6 14:1 13:1 12:4 10:4|8*:6 r:2 8v:8")
MARS_FREE = ("5:8 6:1 5:1 4:2 3:4|5^:12 r:4|r:4 8:4 9:1 8:1 7:2 6:2 5:2|5:10 r:6|8:6 9:1 8:1 10^:8|11:2 10:2 9:2 8:2 9:1 8:1 7:2 6:4|5:3 6:1 5:2 4:2 3:4 2:4|1v:12 r:4")


def mars():
    """grit: industrial kit and a hand drum, reed lead in the double harmonic colour, 146 BPM"""
    s = Song("mars", 146, 64, PHDOM, 72, want=dict(gtr=-21.5, perc=-23, lead=-18.5, kick=-17), room=1.3, dip=2.5, air=2.5)
    A, B = "E F E Dm E F Am E", "F F E E Dm Dm E E"
    frame = "dum:X.......X....... tek:..X...X.....X..x ka:....x....xx...x."
    ind = "ind:X..x..X.X..x..X. indsn:....X..g....X..g anvil:..x..x....x..x.. hat:X.x.X.x.X.x.X.x."
    ba, rf, sr = "0.0200o0.0020070", "x.xx2--x.xx.3--x", ("0.1.2.1.0.1.2.1.", "strings", 64, 1, .3)
    cp = ("X-.X-.X-X-.X-.X-", 52, 1)
    s.sec(8, "E5 E5 E5 F5 E5 E5 F5 E5", ind + " " + frame, ba, "acid", gtr=rf, chip=cp, impact=True, fill="retrig", mel=[(
        "8:1 9:1 8:2 5:2 6:1 5:1 3:4 1:4|r:16|8:1 9:1 8:2 10:2 9:1 8:1 5*:4 r:4|4:2 6:2 9^:12|8:1 9:1 8:2 5:2 6:1 5:1 3:4 1:4|r:8 5:1 6:1 5:2 3:4|6:4 4:4 2:8|3:2 2:2 1:4 8v:8", "sync", 0, .9)])
    s.sec(8, A, ind + " " + frame, ba, "acid", chip=cp, seq=[sr], mel=[(MARS_A, "reed", 0, 1)])
    s.sec(8, A, ind + " " + frame, ba, "acid", gtr=rf, chip=cp, seq=[sr], mel=[(MARS_A, "reed", 0, 1, "h")], fill="retrig")
    s.sec(8, B, EURO.replace("kick", "ind").replace("snare", "indsn") + " tek:..X...X.....X..x", OCT, "synth", gtr="0-----x.0-----xx", chip=("..X-..X-..X-..X-", 52, 1), seq=[("0121012101210121", "neon", 64, 1, .4)], mel=[(MARS_B, "brass", -1, 1, "h"), (MARS_B, "saw", -1, .7)], impact=True)
    s.sec(8, "E5 E5 F5 E5 E5 F5 Dm E5", frame + " shaker:x.xxx.xxx.xxx.xx ind:X.....x...X..... hat:X.x.X.x.X.x.X.x.", "0--0--0-2--0--0-", "slap", seq=[("0..0..0.0..0..0.", "strings", 52, 1, .3)], mel=[(MARS_FREE, "reed", 0, 1)], fill="", impact=True)
    s.sec(8, "E5 E5 F5 F5 G G E5 E5", "ind:X...X...X...X... anvil:..x...x...x...x. tek:X.xxX.xxX.xxX.xx hat:x.x.x.x.x.x.x.x.", "0200020002000200", "acid", gtr="x.xxx.xxx.xxx.xx", chip=("xxxxxxxxxxxxxxxx", 52, .8), seq=[(UP, "neon", 64, 1, .4)], br=(.35, 1.4), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, ind + " " + frame, ROLL, "acid", tr=1, gtr=rf, chip=cp, mel=[("5:1 6:1 8:1 6:1 5:1 4:1 3:2 5:4 8^:4|9:1 8:1 6:1 5:1 4:2 6:2 9:4 11^:4|12:2 13:1 12:1 10:2 9:1 8:1 5*:4 3:4|7:1 9:1 11:1 9:1 7:2 11:2 14^:8|15:1 13:1 12:1 10:1 12:2 10:2 8:4 5:4|13:3 11:3 9:2 6:4 4:4|8:1 9:1 8:1 6:1 4:2 6:2 11:4 13:4|12:1 13:1 12:1 10:1 9:2 8:2 5:4 8v:4", "sync", 0, 1)], fill="retrig", impact=True)
    s.sec(8, A, ind + " " + frame + " ohat:..x...x...x...x.", ba, "acid", gtr=rf, chip=cp, seq=[sr], stab=("X..X..X.........", "brass", 52, 1), mel=[(MARS_A, "sync", 0, 1, "h"), (MARS_A, "reed", 0, .9)], fill="bigtom", impact=True)
    s.sec(8, B, EURO.replace("kick", "ind").replace("snare", "indsn") + " tek:..X...X.....X..x", OCT, "synth", gtr="0-----x.0-----xx", chip=("..X-..X-..X-..X-", 52, 1), seq=[("0121012101210121", "neon", 64, 1, .4)], pad=("choir", 52, 1), mel=[(MARS_B, "reed", 0, 1), (MARS_B, "brass", -1, 1)], impact=True, fill="retrig")
    return s


LEDGER_A = ("8:2 r:1 8:1 10:2 12:2 8:4 5:4|8:2 r:1 8:1 10:2 13:2 10:4 8:4|10:2 r:1 10:1 12:2 14:2 12:4 10:4|9:2 r:1 9:1 11:2 14:2 11v:8|"
            "15^:4 12:2 10:2 8:4 12:4|13:4 10:2 8:2 6*:4 10:4|11:3 13:3 11:2 8:4 6:4|9:2 7+:2 9:2 12:2 9v:8")
FLASH = ("8:1 10:1 12:1 15:1 12:1 10:1 8:1 5:1 8*:4 12:4|8:1 10:1 13:1 15:1 13:1 10:1 8:1 6:1 10*:4 13:4|10:1 12:1 14:1 17:1 14:1 12:1 10:1 7:1 12*:4 14:4|9:1 11:1 14:1 16:1 14:1 11:1 9:1 7:1 11^:8|"
         "15:1 12:1 10:1 12:1 15:1 12:1 10:1 12:1 17^:4 15:4|13:1 10:1 8:1 10:1 13:1 10:1 8:1 10:1 15^:4 13:4|11:1 13:1 15:1 18:1 15:1 13:1 11:1 8:1 11:4 13:4|12:2 14+:2 16:2 14+:2 12v:8")


def ledger():
    """inside the machine: three neon arpeggios, a cut-up break and the theme on a choir, 155 BPM"""
    s = Song("ledger", 155, 60, MINOR, 88, want=dict(arp0=-21.5, arp1=-25, arp2=-26, lead=-18.5, pad=-26, chip=-24), room=2.4, wet=.36, duck=.62, air=4)
    A, T2 = "Cm Ab Eb Bb Cm Ab Fm G", "Fm Bb Eb Ab Fm G Cm Cm"
    a0, a1, a2 = (WAVE, "neon", 60, 1, .4), ("4.6.5.7.6.8.7.5.", "pluck", 60, 1, .6), ("0--.3--.2--.4-..", "glass", 72, 1, .7)
    cut, cp = [(30, .5, 4), (62, .5, 4), (92, 1, 4), (126, .25, 8)], ("X.X-..X.X-..X.X-", 55, 1)
    bits = " zap:......x......x.. blip:...x......x....."
    s.sec(8, "Cm Cm Ab Ab Fm Fm G G", EURO + bits, OCT, seq=[a0, a1], chip=cp, fill="retrig", impact=True, stut=cut, mel=[("8*:3 r:13|r:16|10*:3 r:13|r:16|11*:3 r:13|r:16|12*:3 9*:3 7+*:3 5:7|r:8 16*:8", "lead8", 0, .7)])
    s.sec(8, A, BRK, GAL, seq=[a0], chip=cp, mel=[(LEDGER_A, "lead8", 0, 1)], stut=cut[1:2])
    s.sec(8, A, BRK2 + " clap:....x.......x...", GAL, seq=[a0, a1], stab=("X..X..X...X..X..", "stab", 55, 1), chip=cp, mel=[(LEDGER_A, "lead8", 0, 1, "h")], fill="retrig", stut=cut[1:2])
    s.sec(8, A, EURO, OCT, seq=[a0, a2], pad=("choir", 55, 1), chip=("..x...x...x...x.", 55, 1), mel=[(THEME, "choir", 0, 1.1), (THEME, "saw", 0, .8)], impact=True)
    s.sec(8, T2, EURO, OCT, seq=[a0, a1], pad=("choir", 55, 1), chip=("..x...x...x...x.", 55, 1), mel=[(THEME2, "saw", 0, 1, "h"), (THEME2, "choir", 0, 1)], fill="retrig")
    s.sec(8, "Cm Cm Abm Abm Em Em G G", "kick:X.........x..... indsn:........X....... hat:x.x.x.x.x.x.x.x." + bits, "0-----0---0-----", "reese", seq=[a2, ("0-1-2-3-4-3-2-1-", "glass", 60, 1, .4)], pad=("choir", 55, 1), chip=("X---....X-......", 55, 1), fill="", impact=True, stut=cut)
    s.sec(8, "Ab Ab Bb Bb Cm Cm G G", RISE + bits, "0000000000000000", "acid", seq=[a0, ("0214320143210421", "pluck", 72, .9, .6)], chip=("xxxxxxxxxxxxxxxx", 55, .8), br=(.3, 1.3), fill="snr2", riser=4, crash=False, stop=2, mel=[("r:16|r:16|r:16|r:16|1:3 5:3 8^:10|1:3 5:3 8^:10|5:3 9:3 12^:10|5:3 9:3 12*:10", "brass", 0, .8)])
    s.sec(8, A, BRK2 + " clap:....x.......x...", ROLL, "acid", tr=3, seq=[a0], chip=cp, stab=("X..X..X...X..X..", "stab", 55, 1), mel=[(FLASH, "lead8", 0, 1)], impact=True, fill="retrig", stut=cut[1:2])
    s.sec(8, A, EURO + " crack:.......g.g.....g", GAL, tr=2, seq=[a0, a1], chip=cp, pad=("choir", 55, 1), mel=[(THEME, "brass", 0, 1, "h"), (THEME, "choir", 0, 1)], impact=True, fill="bigtom")
    s.sec(8, T2, EURO + " crack:.......g.g.....g", GAL, tr=2, seq=[a0, a2], chip=cp, pad=("choir", 55, 1), mel=[(THEME2, "brass", 0, 1, "h"), (THEME2, "choir", 0, 1), (THEME2, "lead8", 0, .6)], impact=True, fill="retrig")
    s.sec(8, A, BRK, GAL, seq=[a0, a1], chip=cp, mel=[(LEDGER_A, "square", 0, 1), ("r:16|r:16|r:16|r:8 16:2 14:2 11:4|r:16|r:16|r:16|r:16", "bell", 0, .7)], stut=cut, fill="")
    return s


MINI_A = ("8:1 r:1 8:1 8:1 10:2 8:2 12^:4 10:2 9:2|8:1 r:1 8:1 8:1 10:2 8:2 5:4 8:4|10:3 8:3 6:2 8:4 10:4|11:3 9:3 7:2 9:4 11:4|"
          "12*:4 13:2 12:2 10:4 12:4|8:2 10:2 12:2 15^:6 12:4|13:3 11:3 8:2 11:4 13:4|12:4 11:2 9:2 7+v:8")
MINI_B = "13:6 12:2 10:8|11:6 12:2 14^:8|15:6 14:2 12:4 10:4|12:3 10:3 8:10|13:3 10:3 8:2 10:4 13:4|14:3 11:3 9:2 11:4 14:4|12:3 14+:3 16^:10|16*:8 14+:4 12:4"


def boss_mini():
    """158 BPM, one riff and a grudge"""
    s = Song("boss_mini", 158, 57, MINOR, 72, want=dict(gtr=-21.5), room=1.2)
    A, B = "Am Am F G Am Am Dm E", "F G Am Am F G E E"
    ba, rf, cp = ROLL, "x.x.x0--x.x.x3--", ("X-.X-.X-X-.X-.X-", 57, 1)
    s.sec(8, "Am Am Am C Am Am F E", BRK2, ba, "growl", gtr=rf, chip=cp, impact=True, fill="retrig", mel=[("1:2 1:1 1:1 3:2 1:2 5:2 3:2 7:2 5:2|r:12 5:1 7:1 8:2|1:2 1:1 1:1 3:2 1:2 5:2 3:2 7:2 5:2|r:8 10:2 9:2 7:2 5:2|1:2 1:1 1:1 3:2 1:2 5:2 3:2 7:2 5:2|r:12 5:1 7:1 8:2|10:4 8:4 6:4 8:4|9*:4 7+:4 5v:8", "sync", 0, .9)])
    s.sec(8, A, BRK, ba, "growl", gtr=rf, chip=cp, mel=[(MINI_A, "lead8", 0, 1)])
    s.sec(8, A, BRK2, ba, "growl", gtr=rf, chip=cp, seq=[(ZIG, "neon", 69, 1, .4)], mel=[(MINI_A, "saw", 0, 1, "h")], fill="retrig")
    s.sec(8, B, EURO, GAL, "synth", gtr="0-----x.0-----xx", chip=("..X-..X-..X-..X-", 57, 1), seq=[(ZIG, "neon", 69, 1, .4)], mel=[(MINI_B, "brass", 0, 1, "h"), (MINI_B, "saw", 0, .7)], impact=True)
    s.sec(8, "Am Am Bb Bb Am Am G E", "tight:X..X..X.X..X..X. snare:....X..g....X..g hat:x.x.x.x.x.x.x.x. blip:..x..x....x..x..", "0..0..0.o..0..o.", "growl", gtr="x..x..x.0---x.x.", stab=("X..X..X.........", "brass", 57, 1), mel=[("r:8 8:1 9:1 10:1 12:1 15^:4|r:16|r:8 9-:1 11:1 13:1 11:1 9-:4|r:16|r:8 12:1 10:1 8:1 10:1 12^:4|r:16|11:3 9:3 7:2 9:4 11:4|12*:4 14+:4 16v:8", "sync", 0, 1)], fill="bigtom")
    s.sec(8, "Am Am F F Dm Dm E E", RISE, "0000000000000000", "acid", gtr="x.xxx.xxx.xxx.xx", chip=("xxxxxxxxxxxxxxxx", 57, .8), seq=[(WAVE, "neon", 69, 1, .4)], br=(.35, 1.3), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, BRK2, ba, "growl", tr=3, gtr=rf, chip=cp, mel=[("12:1 10:1 8:2 12:1 10:1 8:2 13:2 12:2 10:4|15:1 12:1 10:1 12:1 15:1 17:1 15:1 12:1 8*:8|13:1 10:1 8:2 13:1 10:1 8:2 10:4 13:4|14:1 11:1 9:2 14:1 11:1 9:2 11:4 14:4|15*:4 17:2 15:2 12:4 10:4|10:2 12:2 15:2 17^:6 15:4|18:3 15:3 13:2 11:4 13:4|12:3 14+:3 16v:10", "lead8", 0, 1)], fill="retrig", impact=True)
    s.sec(8, B, EURO, GAL, "synth", tr=2, gtr="0-----x.0-----xx", chip=cp, seq=[(ZIG, "neon", 69, 1, .4)], pad=("choir", 53, .8), mel=[(MINI_B, "brass", 0, 1, "h"), (MINI_B, "saw", 0, .8)], impact=True, fill="bigtom")
    s.sec(8, A, BRK2, ba, "growl", gtr=rf, chip=cp, seq=[(ZIG, "neon", 69, 1, .4)], mel=[(MINI_A, "saw", 0, 1, "h"), (MINI_A, "lead8", 0, .8)], fill="retrig", impact=True)
    return s


BE_A = ("1:2 5:2 8^:6 9-:2 10:2 9-:2|11:3 10:3 9-:4 6:2 9-:4|5:2 8:2 12^:6 11:2 10:4|9:3 11:3 9:2 7:4 r:4|"
        "12:3 10:3 8:2 5:2 8:2 10:4|9-:3 11:3 13^:6 11:4|13:3 12:3 10:2 8:4 10:4|12*:4 11:2 9:2 7+v:8")
BE_B = "13:8 11:4 8:4|12:8 10:4 8:4|11:6 10:2 9-:8|8:3 10:3 12^:10|11:4 13:4 15^:8|12:3 10:3 12:2 15:8|13:6 11:2 9-:8|9:4 11:2 9:2 7+:8"
THRASH = "tight:X.xxX.xxX.xxX.xx snare:....X.......X..g hat:X.x.X.x.X.x.X.x. ohat:..x...x...x...x."
GALLOP = "tight:X.xx..x.X.xx..xx snare:....X..g....X..g hat:X.x.X.x.X.x.X.x. ride:X...X...X...X..."


def boss_earth():
    """the Earth tune with its teeth out, 160 BPM"""
    s = Song("boss_earth", 160, 64, MINOR, 80, want=dict(gtr=-20.5, kick=-17), room=1.3)
    A, B = "Em F Em D Em F C B", "Am Em F Em Am Em F B"
    rf, cp, ar = "x.xxx.xxx.xx0-2-", ("X-.X-.X-X-.X-.X-", 55, 1), (ZIG, "neon", 64, 1, .4)
    s.sec(8, "Em Em Em F Em Em F B", GALLOP, ROLL, "growl", gtr=rf, chip=cp, impact=True, fill="retrig", mel=[("1:2 5:2 8^:12|r:8 8:1 9-:1 8:1 7:1 5:4|1:2 5:2 8^:12|9-:3 8:3 6:2 4:8|1:2 5:2 8^:12|r:8 8:1 9-:1 8:1 7:1 5:4|1:2 6:2 9-^:12|7+*:4 9:4 12v:8", "brass", -1, 1, "o")])
    s.sec(8, A, GALLOP, ROLL, "growl", gtr=rf, chip=cp, mel=[(BE_A, "lead8", 0, 1)])
    s.sec(8, A, THRASH, ROLL, "growl", gtr=rf, chip=cp, seq=[ar], mel=[(BE_A, "sync", 0, 1, "h")], fill="retrig")
    s.sec(8, B, EURO, GAL, "synth", gtr="0-------0-------", seq=[(WAVE, "neon", 64, 1, .4)], chip=("..X-..X-..X-..X-", 55, 1), pad=("choir", 55, 1), mel=[(BE_B, "brass", -1, 1, "h"), (BE_B, "saw", -1, .8)], impact=True)
    s.sec(8, "Em Em F F Em Em D# B", GALLOP + " anvil:..x..x....x..x..", "0..0..0.2.0.0.0.", "growl", gtr="x..x..x.2-0-x.x.", stab=("X..X..X.........", "brass", 55, 1), mel=[("8:1 r:2 8:1 r:2 8:2 r:8|r:8 12:1 13:1 12:1 11:1 10:2 8:2|9-:1 r:2 9-:1 r:2 9-:2 r:8|r:8 13:1 15:1 13:1 11:1 9-:4|8:1 r:2 8:1 r:2 8:2 r:8|r:8 12:1 13:1 15:1 13:1 12:4|10:4 7+:4 10:4 12:4|9*:4 7+:4 5:8", "sync", 0, 1)], fill="bigtom")
    s.sec(8, "Em Em C C Am Am B B", "kick:X..x......X..... indsn:........X....... hat:x.x.x.x.x.x.x.x.", "0-----0---0-----", "reese", gtr="0---------------", seq=[("0.1.2.3.4.3.2.1.", "glass", 64, 1, .5)], pad=("choir", 55, 1), chip=("X---....X-......", 55, .8), mel=[("1:6 5:2 8^:8|7:8 5:8|6:6 8:2 10^:8|10:4 9:4 8:8|11:6 10:2 8:8|6:8 8:8|12:16|11:8 9:8", "choir", 0, 1)], fill="", impact=True)
    s.sec(8, "Em Em F F F# F# B B", RISE, "0000000000000000", "acid", gtr="x.xxx.xxx.xxx.xx", chip=("xxxxxxxxxxxxxxxx", 55, .8), seq=[(WAVE, "neon", 64, 1, .4)], br=(.35, 1.4), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, THRASH, ROLL, "growl", gtr=rf, tr=3, chip=cp, mel=[(EARTH_SOLO.replace("16:3 14:3 11:2 9*:4 11:4", "14:3 11:3 9:2 11*:4 9:4").replace("13:2 12:1 10:1 8:2 10:2 13:4 10:4", "13:2 11:1 9-:1 6:2 9-:2 13:4 11:4").replace("17:2 15:2 13:2 12:2 10:4 8:4", "18:2 16-:2 15:2 13:2 11:4 9-:4").replace("11:1 13:1 15:1 13:1 11:2 13:2 18^:4 15:4", "10:1 13:1 15:1 13:1 10:2 13:2 17^:4 15:4"), "lead8", -1, 1)], fill="retrig", impact=True)
    s.sec(8, A, THRASH, ROLL, "growl", gtr=rf, tr=1, chip=cp, seq=[ar], stab=("X-......x-......", "brass", 55, 1), mel=[(BE_A, "sync", 0, 1, "h"), (BE_A, "saw", 0, .8)], fill="bigtom", impact=True)
    s.sec(8, B, EURO + " crack:.......g.g.....g", GAL, "synth", gtr="0-------0-------", chip=("..X-..X-..X-..X-", 55, 1), seq=[(WAVE, "neon", 64, 1, .4)], pad=("choir", 55, 1), mel=[(BE_B, "brass", -1, 1, "h"), (BE_B, "sync", -1, .9)], impact=True, fill="retrig")
    return s


BM_A = ("1:2 5:2 9^:4 8:4 5:4|8:1 9:1 8:1 5:1 10:4 9:2 8:2 5:4|6:2 10:2 12^:4 10:4 6:4|10:1 12:1 10:1 8:1 6:4 8:4 10:4|"
        "4:2 8:2 11^:4 10:4 8:4|11:2 12:2 13:4 11:2 10:2 8:4|12:2 9:2 7+:4 9:4 12:4|12*:4 11:2 12:2 9:4 7+v:4")
BM_B = "13:6 12:2 10:8|14:6 13:2 11:8|12:3 11:3 9:2 7:8|10:6 9:2 8:8|10:3 13:3 15^:10|14:3 11:3 16^:10|14+:8 16:8|16*:8 14+:4 12:4"


def boss_moon():
    """the coldest break in the game, 165 BPM"""
    s = Song("boss_moon", 165, 66, MINOR, 80, want=dict(gtr=-25, bass=-17.5, arp0=-25), room=2.2, wet=.36, echo=.42, air=4)
    A, B = "F#madd9 F#m Dmaj7 D Bm7 Bm C# C#", "D E C#m F#m D E C# C#"
    dnb = "tight:X.X.......X.....X.X.......X..x.. snare:....X..g.g..X..g....X..g.X..X.g. hat:X.x.X.x.X.x.X.x. ride:x...x...x...x..."
    ba, gl, cp = "0--0..o-..0-0.o.", ("0.3.1.4.2.5.3.1.", "pluck", 66, 1, .6), ("X-.....X-.....X-", 54, 1)
    s.sec(8, "F#madd9 F#madd9 F#m F#m D D C# C#", dnb, ba, "reese", seq=[gl], chip=("X-.X-.X-........", 54, 1), pad=("air", 54, 1), mel=[("1:2 5:2 9*:4 r:8|r:16|1:2 5:2 8*:4 r:8|r:16|3:2 6:2 10*:4 r:8|r:16|5:2 7+:2 12*:4 r:8|14+:2 12:2 9:2 7+:2 5v:8", "lead8", 0, .9)], impact=True, fill="retrig")
    s.sec(8, A, dnb, ba, "reese", seq=[gl], chip=cp, mel=[(BM_A, "lead8", 0, 1)])
    s.sec(8, A, dnb + " shaker:..x...x...x...x. clap:....x.......x...", ba, "reese", seq=[gl, ("0-..2-..1-..3-..", "glass", 78, 1, .5)], stab=("X-....X-....X-..", "stab", 54, 1), chip=cp, mel=[(BM_A, "square", 0, 1, "h")], fill="retrig")
    s.sec(8, B, EURO, GAL, "growl", gtr="0-------0-------", seq=[(ZIG, "neon", 66, 1, .4)], pad=("choir", 54, 1), chip=("..X-..X-..X-..X-", 54, 1), mel=[(BM_B, "saw", -1, 1, "h"), (BM_B, "brass", -1, .8)], impact=True)
    s.sec(8, "F#m F#m G G F#m F#m C# C#", "tight:X..X..X...X..X.. crack:....X..g....X..g hat:x.x.x.x.x.x.x.x. blip:..x..x....x..x..", "0..0..0.0..0..o.", "growl", seq=[("0120120120120120", "pluck", 66, 1, .6)], stab=("X..X..X.........", "strings", 54, 1), mel=[("r:8 8:1 9:1 10:1 12:1 10:4|12*:8 r:8|r:8 9-:1 11:1 13:1 11:1 9-:4|11*:8 r:8|r:8 10:1 9:1 8:1 5:1 8:4|5*:8 r:8|7+:2 9:2 12:4 11:4 9:4|7+:3 9:3 12v:10", "sync", 0, .9)], fill="bigtom")
    s.sec(8, "Bm7 E Amaj7 Dmaj7 Bm7 C#7 C#sus4 C#", "kick:X.X............. rim:........X....... hat:x...x...x...x...", "0---------------", "dark", seq=[("0-..1-..2-..3-..4-..3-..2-..1-..", "glass", 66, 1, .6)], pad=("choir", 54, 1), mel=[("11:6 10:2 8:8|9:6 8:2 7:8|10:6 9:2 7:8|8:2 10:2 12^:12|11:3 13:3 15^:10|14+:6 12:2 9:8|12:8 11:8|9:8 7+:8", "whistle", 0, 1)], fill="", impact=True)
    s.sec(8, "D D E E F#m F#m C# C#", RISE, "0000000000000000", "acid", seq=[(WAVE, "neon", 66, 1, .4)], pad=("choir", 54, .7), chip=("xxxxxxxxxxxxxxxx", 54, .8), br=(.3, 1.4), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, dnb + " clap:....x.......x...", ba, "reese", tr=2, gtr="0-----x.0-----x.", seq=[gl], chip=cp, stab=("X-....X-....X-..", "stab", 54, 1), mel=[(BM_A, "sync", 0, 1, "h"), (BM_A, "lead8", 0, .8)], fill="retrig", impact=True)
    s.sec(8, B, EURO + " crack:.......g.g.....g", GAL, "growl", tr=2, gtr="0-------0-------", seq=[(ZIG, "neon", 66, 1, .4)], pad=("choir", 54, 1), chip=("..X-..X-..X-..X-", 54, 1), mel=[(BM_B, "saw", -1, 1, "h"), (BM_B, "brass", -1, 1)], impact=True, fill="bigtom")
    s.sec(8, A, dnb, ba, "reese", seq=[gl], chip=cp, mel=[(BM_A, "bell", 0, 1), (BM_A, "lead8", -1, .8)], fill="retrig", impact=True)
    return s


BR_A = ("1:1 2:1 3:2 5^:4 6:2 5:2 3:4|5:2 6:1 5:1 4:2 3:2 1*:4 r:4|2:1 4:1 6:2 9^:4 8:2 6:2 4:4|6:2 8:1 6:1 5:2 4:2 2*:4 r:4|"
        "8:1 9:1 10:2 12^:4 13:2 12:2 10:4|12:2 13:1 12:1 11:2 10:2 8*:4 5:4|9:2 11:2 14^:4 13:2 11:2 9:4|10:4 9:2 8:2 5:4 8v:4")


def boss_mars():
    """scrap yard thrash, 162 BPM"""
    s = Song("boss_mars", 162, 64, PHDOM, 80, want=dict(gtr=-19.5, perc=-23.5, lead=-18, kick=-16.5), room=1.1, wet=.2, dip=3, air=2.5)
    A, B = "E E F F E E Dm E", "F F E E Dm Dm E E"
    thr = "ind:X.xxX.xxX.xxX.xx indsn:....X.......X..g anvil:..x..x....x..x.. hat:X.x.X.x.X.x.X.x."
    gal = "ind:X.xx..x.X.xx..x. indsn:....X..g....X..x anvil:..x..x....x..x.. tek:x.xxx.xxx.xxx.xx dum:X.....X...X....."
    ba, rf, sr, cp = "00o200o000o200o3", "x.xx2-xxx.xx3-2-", ("0.1.2.1.0.1.2.1.", "strings", 64, 1, .3), ("X-.X-.X-X-.X-.X-", 52, 1)
    s.sec(8, "E5 E5 E5 F5 E5 E5 F5 E5", gal, ba, "growl", gtr=rf, chip=cp, impact=True, fill="retrig", mel=[("1:1 2:1 3:2 5*:4 r:8|r:8 6:1 5:1 4:2 3:2 2:2|1:1 2:1 3:2 5*:4 r:8|9:3 6:3 4:2 2:8|1:1 2:1 3:2 5*:4 r:8|r:8 6:1 5:1 4:2 3:2 2:2|6:4 4:4 2:8|3:2 2:2 1:4 8v:8", "sync", 0, 1)])
    s.sec(8, A, gal, ba, "growl", gtr=rf, chip=cp, seq=[sr], mel=[(BR_A, "reed", 0, 1)])
    s.sec(8, A, thr, ba, "growl", gtr=rf, chip=cp, seq=[sr], stab=("X-......x-......", "brass", 52, 1), mel=[(BR_A, "sync", 0, 1, "h"), (BR_A, "reed", 0, .8)], fill="retrig")
    s.sec(8, B, thr + " ohat:..x...x...x...x.", OCT, "synth", gtr="0-----xx0-----xx", chip=("..X-..X-..X-..X-", 52, 1), seq=[("0121012101210121", "neon", 64, 1, .4)], pad=("choir", 52, 1), mel=[(MARS_B, "brass", -1, 1, "h"), (MARS_B, "saw", -1, .7)], impact=True)
    s.sec(8, "E5 E5 F5 F5 E5 E5 G F", "ind:X..X..X.X..X..X. indsn:....X.......X... anvil:X..X..X.X..X..X. hat:x.x.x.x.x.x.x.x.", "0..0..0.2..2..0.", "growl", gtr="x..x..x.2--3--0-", stab=("X..X..X.........", "brass", 52, 1), mel=[("r:8 8:1 9:1 8:1 7:1 6:2 5:2|8*:8 r:8|r:8 9:1 11:1 9:1 8:1 6:2 4:2|9*:8 r:8|r:8 12:1 13:1 12:1 11:1 10:2 8:2|12*:8 r:8|7:3 9:3 12:10|9:4 11:4 13v:8", "sync", 0, 1)], fill="bigtom")
    s.sec(8, "E5 E5 F5 E5 E5 F5 Dm E5", "dum:X.......X....... tek:..X...X.....X..x ka:....x....xx...x. ind:X.........x..... indsn:........x....... shaker:x.xxx.xxx.xxx.xx", "0-----0-2---0---", "slap", gtr="0---------------", mel=[(MARS_FREE, "reed", 0, 1)], fill="", impact=True)
    s.sec(8, "E5 E5 F5 F5 G G E5 E5", "ind:X...X...X...X... anvil:..x...x...x...x. tek:X.xxX.xxX.xxX.xx hat:x.x.x.x.x.x.x.x.", "0000000000000000", "acid", gtr="x.xxx.xxx.xxx.xx", chip=("xxxxxxxxxxxxxxxx", 52, .8), seq=[(UP, "neon", 64, 1, .4)], br=(.35, 1.4), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, thr, ba, "growl", gtr=rf, tr=3, chip=cp, mel=[("8:1 9:1 10:1 12:1 10:1 9:1 8:2 12^:4 8:4|15:1 13:1 12:1 10:1 12:1 10:1 8:2 5*:8|9:1 11:1 13:1 11:1 9:1 8:1 6:2 13^:4 9:4|11:1 9:1 6:1 4:1 6:1 9:1 11:2 13*:8|12:1 13:1 12:1 10:1 12:1 13:1 15:2 12^:4 10:4|8:1 10:1 12:1 15:1 12:1 10:1 8:2 12*:8|9:2 11:2 14:2 16^:6 14:4|15:2 13:1 12:1 10:2 9:2 8v:8", "sync", -1, 1)], fill="retrig", impact=True)
    s.sec(8, A, thr + " ohat:..x...x...x...x.", ba, "growl", gtr=rf, tr=1, chip=cp, seq=[sr], stab=("X-......x-......", "brass", 52, 1), mel=[(BR_A, "saw", 0, 1, "h"), (BR_A, "reed", 0, .9)], fill="bigtom", impact=True)
    s.sec(8, B, thr + " clap:....x.......x... ohat:..x...x...x...x.", OCT, "synth", gtr="0-----xx0-----xx", chip=("..X-..X-..X-..X-", 52, 1), seq=[("0121012101210121", "neon", 64, 1, .4)], pad=("choir", 52, 1), mel=[(MARS_B, "brass", -1, 1, "h"), (MARS_B, "reed", 0, 1)], impact=True, fill="retrig")
    return s


BL_A = ("1:3 5:3 8^:6 9-:2 8:2|9-:6 8:2 6:4 4:4|10:3 12:3 15^:6 12:4|12-:6 11:2 9-:4 7:4|1:3 5:3 8^:6 9:2 10:2|10:4 13^:6 12:2 10:4|11:6 10:2 8:4 6:4|9:2 7+:2 5*:4 7+v:8")


def boss_ledger():
    """the audit: the theme bent by tritones, a chromatic climb, then the theme in full, 165 BPM"""
    s = Song("boss_ledger", 165, 60, MINOR, 96, want=dict(gtr=-21.5, arp0=-23, kick=-17, pad=-25.5, chip=-25), room=2.2, wet=.34, duck=.6, air=3.5)
    A, T1, T2 = "Cm Db Cm Gb Cm Ab Fm G", "Cm Ab Eb Bb Cm Ab Fm G", "Fm Bb Eb Ab Fm G Cm Cm"
    a0, a1 = (WAVE, "neon", 60, 1, .4), ("4.6.5.7.6.8.7.5.", "pluck", 60, 1, .6)
    rf, cp, cut = "x.xxx.xx0-xx2-0-", ("X-.X-.X-X-.X-.X-", 55, 1), [(30, .5, 4), (62, .5, 4), (92, 1, 4), (126, .25, 8)]
    ew = EURO + " crack:.......g.g.....g"
    s.sec(8, "Cm Cm Db Cm Cm Cm Gb G", GALLOP + " zap:......x......x..", ROLL, "growl", gtr=rf, seq=[a0], chip=cp, impact=True, stut=cut, fill="retrig", mel=[("1:3 5:3 8^:10|r:8 8*:4 10:4|9-:3 6:3 4:10|r:16|1:3 5:3 8^:10|r:8 12*:4 15:4|14:3 12-:3 9-:10|7+*:4 9:4 12v:8", "brass", 0, 1, "o")])
    s.sec(8, A, GALLOP, ROLL, "growl", gtr=rf, seq=[a0], chip=cp, mel=[(BL_A, "lead8", 0, 1)], stut=cut[1:2])
    s.sec(8, A, THRASH, ROLL, "growl", gtr=rf, seq=[a0, a1], chip=cp, stab=("X-......x-......", "brass", 55, 1), mel=[(BL_A, "sync", 0, 1, "h")], fill="retrig")
    s.sec(8, T2, EURO, GAL, "synth", gtr="0-------0-------", seq=[a0], chip=("..X-..X-..X-..X-", 55, 1), pad=("choir", 55, 1), mel=[(THEME2, "brass", 0, 1, "h"), (THEME2, "saw", 0, .8)], impact=True)
    s.sec(8, T1, BRK2, ROLL, "acid", tr=3, chip=cp, seq=[a0], mel=[(FLASH, "lead8", 0, 1)], fill="retrig", stut=cut[1:2], impact=True)
    s.sec(8, T1, "kick:X.........x..... indsn:........X....... hat:x.x.x.x.x.x.x.x. zap:...x......x..x..", "0-----0-0-------", "reese", gtr="0---------------", seq=[("0-1-2-3-4-3-2-1-", "glass", 60, 1, .5)], pad=("choir", 55, 1), chip=("X---....X-......", 55, .8), mel=[(THEME, "choir", 0, 1.1)], fill="", impact=True, stut=cut)
    s.sec(8, "Cm C#m Dm D#m Em Fm F#m G", RISE + " zap:......x......x..", "0000000000000000", "acid", gtr="x.xxx.xxx.xxx.xx", seq=[a0, a1], chip=("xxxxxxxxxxxxxxxx", 55, .8), br=(.35, 1.4), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, T1, BRK2 + " clap:....x.......x...", GAL, "synth", gtr="0-----x.0-----x.", seq=[a0, a1], chip=cp, mel=[(LEDGER_A, "square", 0, 1, "h")], impact=True, stut=cut, fill="")
    s.sec(8, A, THRASH, ROLL, "growl", gtr=rf, tr=1, seq=[a0, a1], chip=cp, stab=("X-......x-......", "brass", 55, 1), mel=[(BL_A, "sync", 0, 1, "h"), (BL_A, "choir", 0, .9)], fill="bigtom")
    s.sec(8, T1, ew, GAL, "synth", gtr="0-------0-------", tr=2, seq=[a0, a1], chip=cp, pad=("choir", 55, 1), mel=[(THEME, "brass", 0, 1, "h"), (THEME, "choir", 0, 1), (THEME, "lead8", 0, .6)], impact=True, fill="retrig")
    s.sec(8, T2, ew, GAL, "synth", gtr="0-------0-------", tr=2, seq=[a0, a1], chip=cp, pad=("choir", 55, 1), mel=[(THEME2, "brass", 0, 1, "h"), (THEME2, "saw", 0, .9)], impact=True, fill="bigtom")
    s.sec(8, "Cm Cm Db Db Cm Cm Gb G", GALLOP + " zap:......x......x..", ROLL, "growl", gtr=rf, seq=[a0], chip=cp, stut=cut, mel=[("8:2 r:1 8:1 10:2 12:2 8*:4 r:4|r:16|9-:2 r:1 9-:1 11:2 13:2 9-*:4 r:4|r:16|8:2 r:1 8:1 10:2 12:2 15*:4 r:4|r:16|14:4 12-:4 9-:8|9:4 7+:4 5v:8", "square", 0, .9)], fill="retrig")
    return s


BASE_A = ("r:4 5:2 7:1 8^:5 7:2 5:2|6:6 5:2 4:2 3:2 2:4|r:2 1:1 3:1 4:1 5-:1 5:6 3:2 1:2|2:6 r:2 3:1 4:1 5:2 6^:4|"
          "8:6 10:2 9:2 8:2 6-:4|9:4 8:2 7:2 5v:4 r:4|10^:4 9:1 7:1 5:6 3:4|3:4 4:2 5:2 7+:4 r:4")
BASE_B = ("12:6 10:2 8:4 r:4|7:2 8:2 10:4 r:2 8:2 7:2 5:2|9:6 7:2 5:4 r:4|10+:4 8:2 7:2 5:8|"
          "6-:2 8:2 10:2 12^:6 r:4|12:4 11:2 9:2 7:4 r:4|8:4 6-:2 4:2 2:8|3:4 2:2 7+:6 r:4")


def base():
    """hangar bar: relaxed tracker jazz-funk with swing, 104 BPM"""
    s = Song("base", 104, 62, DORIAN, 48, swing=.22, level=-18, want=dict(kick=-20, snare=-25, hats=-32, perc=-29, bass=-18, lead=-19, lead2=-24, stab=-23, chip=-29, pad=-30), room=1.4, wet=.3, duck=.2, dip=0, air=2)
    V, A, B = "Dm9 G13", "Dm9 G13 Dm9 G13 Gm9 C13 Fmaj9 A7alt", "Bbmaj9 Bbmaj9 Am7 D7 Gm9 C13 Em7b5 A7alt"
    dr = "kick:X..x...x..X.....X..x......X..x.. crack:....x..g.g..x..g....x..g.g..x.g. hat:x.xgx.xgx.xgx.xg"
    ba, co = "0--.o.0.7-o.0-5.", "X--...x-....x--."
    fl = dict(fill="", crash=False)
    s.sec(8, V, dr, ba, "slap", stab=(co, "ep", 53, 1), chip=("........X-..x-..", 57, 1), **fl, mel=[("r:16|r:16|r:16|r:8 5:2 7:2 8:4|r:16|r:16|r:4 8:1 7:1 5:2 4:1 5-:1 4:2 3:4|2:4 r:12", "flute", 0, .8)])
    s.sec(8, A, dr, ba, "slap", stab=(co, "ep", 53, 1), **fl, mel=[(BASE_A, "sax", 0, 1)])
    s.sec(8, B, dr + " ride:x...x.x.x...x.x.", "0-.05-o-0-.o5-3-", "upright", stab=("X-----..x---x-..", "ep", 53, 1), pad=("air", 57, 1), chip=("..x-......x-....", 57, 1), **fl, mel=[(BASE_B, "ep", 0, 1.1), ("r:16|r:16|r:12 12:2 9:2|r:16|r:16|r:12 11:2 9:2|r:16|r:8 7+*:4 5:4", "lead8", 0, .7)])
    s.sec(8, A, dr + " shaker:x.x.x.x.x.x.x.x.", ba, "slap", stab=(co, "ep", 53, 1), pad=("air", 57, .8), **fl, mel=[(BASE_A, "sax", 0, 1), ("r:16|r:12 9:2 10:2|r:16|r:8 13:4 12:4|r:16|r:12 12:2 9:2|r:16|r:8 10:4 7+:4", "bell", 0, .8)])
    s.sec(8, V, dr + " rim:..x..x....x..x..", "0..0o..07-o.0.5o", "slap", stab=("X.....x-..x.....", "ep", 53, 1), chip=("....X-......X-..", 57, 1), **fl,
          mel=[("8:1 7:1 5:1 4:1 5-:1 4:1 3:2 1:4 r:4|r:4 6:1 8:1 9:1 11^:5 9:2 6:2|r:2 12:2 10:1 9:1 8:2 5*:4 r:4|6:2 5:2 4:2 3:2 2v:4 r:4|5:1 7:1 8:1 10:1 12^:4 10:2 8:2 7:4|9:3 8:3 6:2 4:4 r:4|8:1 10:1 9:1 8:1 7:1 5:1 4:1 5-:1 5:4 3:4|2:4 4:2 6^:6 r:4", "lead8", 0, 1)])
    s.sec(8, "Bbmaj9 A7alt Dm9 Dm9 Bbmaj9 A7alt Dm9 A7alt", "soft:X.........x..... rim:....x.......x... hat:x.xgx.xgx.xgx.xg", "0------.0---5-3-", "upright", stab=("X-------....x--.", "ep", 53, 1), pad=("air", 57, 1), **fl,
          mel=[("r:4 10:2 12:2 10^:8|7+:6 5:2 3:4 r:4|r:2 8:2 7:1 5:1 4:1 5-:1 4:2 3:2 1:4|r:16|r:4 10:2 12:2 14:8|13-:4 11:2 10:2 7+:4 r:4|8v:12 r:4|r:16", "sax", 0, 1)])
    return s


def map_():
    """star map: quiet chip arpeggios over a pulse, 112 BPM"""
    s = Song("map", 112, 62, MINOR, 48, level=-19, want=dict(kick=-25, bass=-21, arp0=-23, arp1=-27, pad=-22, lead=-21, chip=-31, perc=-33, hats=-36), room=3.6, wet=.7, echo=.46, duck=.35, dip=0, air=3)
    A, B = "Dm9 Dm9 Bbmaj9 Bbmaj9 Fmaj9 Fmaj9 Csus2 Csus2", "Gm9 Gm9 Bbmaj9 Bbmaj9 Dm9 Dm9 Asus4 A"
    ar, ne = ("0-..2-..1-..3-..", "glass", 62, 1, .5), ("0123432101234321", "pluck", 62, 1, .5)
    pu, dr, cp, fl = "0.0.o.0.0.0.o.0.", "soft:X.......X....... hat:..g...g...g...g. blip:......g......g..", ("X-....X-....X-..", 57, 1), dict(fill="", crash=False)
    s.sec(8, A, dr, pu, "dark", seq=[ar], chip=cp, pad=("air", 53, 1), **fl)
    s.sec(8, A, dr, pu, "dark", seq=[ar, ne], pad=("air", 53, 1), br=(.3, .6), **fl, mel=[("1:4 5:4 8^:8|r:16|10:4 9:4 8:8|r:16|7:4 5:4 3:8|r:16|9:8 7:8|r:16", "whistle", 0, 1)])
    s.sec(8, B, dr, pu, "dark", seq=[ar, ne], chip=cp, pad=("choir", 53, .8), br=(.6, .601), **fl, mel=[("11:6 10:2 8:8|r:16|10:6 9:2 8:8|r:16|12:6 10:2 8:8|r:16|9:8 8:8|7+:12 r:4", "flute", 0, 1)])
    s.sec(8, A, "", "0---------------", "dark", seq=[("0-..1-..2-..3-..4-..3-..2-..1-..", "glass", 62, 1, .6)], pad=("choir", 53, 1), **fl)
    s.sec(8, B, dr + " rim:....g.......g...", pu, "dark", seq=[ar, ne], chip=cp, pad=("air", 53, 1), br=(.4, .7), **fl, mel=[("11:6 10:2 8:8|r:16|10:6 9:2 8:8|r:16|12:6 10:2 8:8|r:16|9:8 8:8|7+:12 r:4", "whistle", 0, 1)])
    s.sec(8, A, dr, pu, "dark", seq=[ar, ne], pad=("air", 53, 1), br=(.6, .3), **fl, mel=[("r:16|r:8 12:8|r:16|r:8 10:8|r:16|r:8 7:8|r:16|r:8 11:8", "ping", 0, .8)])
    return s


# ---------------------------------------------------------------- story scenes
def intro():
    """the comic intro, 140 BPM: 13 pictures, long and short (BARS, the same numbers as in data/tales), something new on every cut. The volume curve is in cfg "auto"."""
    s = Song("intro", 140, 62, MINOR, 47, room=2.4, wet=.34, want=dict(lead=-18, fx=-22.5, arp0=-25, gtr=-22, pad=-25),
             auto=[(0, 0.38, 0.55), (4, 0.55, 0.66), (8, 0.9, 0.9), (10, 0.5, 0.45), (14, 1, 0.85), (18, 0.85, 0.85), (21, 0.85, 0.7), (24, 0.7, 0.74), (28, 0.76, 0.86), (31, 0.6, 1), (35, 1.12, 1.12), (39, 0.5, 0.62), (43, 1.15, 1.1), (46, 1.1, 0.5), (46.75, 0.5, 0.12)])
    ar, q = (WAVE, "neon", 62, 1, .4), dict(fill="", crash=False)
    # 1 Earth from space
    s.sec(4, "Dm Dm Bbmaj7 A", "deep:X...............", "0---------------", "dark", seq=[("0-......2-......", "glass", 74, .8, .6)], pad=("choir", 50, 1), **q, mel=[("1:4 5:12|r:4 8:12|10:8 8:8|7+:16", "whistle", 0, .9)])
    # 2 wars put out to tender: a pulse and a parade drum
    s.sec(4, "Dm Dm Bb A", "deep:X...x...X...x... crack:g..gg.g.x..gg.gg rim:....x.......x...", "0.0.0.0.0.0.0.0.", "dark", seq=[("0.1.2.1.0.1.2.1.", "strings", 62, 1, .3)], chip=("X-......X-......", 57, .8), mel=[("1:3 1:1 1:4 3:4 1:4|5:3 5:1 5:4 8:8|6:3 6:1 6:4 8:4 6:4|5:3 5:1 7+:4 9:8", "brass", 0, 1)], fill="snr", crash=False, impact=True)
    # 3 the battlefield
    s.sec(2, "Dm Eb Dm A", BRK2 + " clap:....x.......x...", ROLL, "growl", gtr="x.xxx.xxx.xx0-2-", chip=("X-.X-.X-X-.X-.X-", 57, 1), seq=[ar], mel=[("8:2 r:1 8:1 10:2 12:2 15^:4 12:4|9-:2 r:1 9-:1 11:2 13:2 16-^:4 13:4|15:2 12:2 10:2 8:2 12:4 8:4|14+:4 12:4 9:4 7+v:4", "sync", 0, 1)], impact=True, fill="")
    # 4 a parked ship in the rain
    s.sec(4, "Gm7 C9 Fmaj7 A7", "soft:X.........x..... brush:....x.......x... rim:..............g.", "0------.5---0-3-", "upright", seq=[("0-..1-..2-..3-..", "glass", 74, .7, .6)], stab=("X-----....x-....", "ep", 53, 1), **q, mel=[("r:2 8:2 10:2 11:2 8v:8|r:2 6:2 9:2 11:2 9v:8|r:2 10:1 9:1 7:2 5:2 3v:8|r:4 4:2 2:2 7+v:8", "sax", 0, 1)])
    # 5 flashback: the big one
    s.boom(14)
    s.sec(4, "Dm Ab Dm A", "ind:X.......X.x..... indsn:........X....... anvil:..x..x....x..x.. zap:......x......x..", "0-------0---0---", "reese", gtr="0-------0-------", pad=("choir", 57, 1), chip=("xxxxxxxxxxxxxxxx", 57, .7), mel=[("15^:6 12:2 10:4 8:4|12-^:6 16-:2 12-:8|8:3 10:3 12:2 15:8|14+:4 12:4 9v:8", "sync", 0, 1)], impact=True, fill="")
    # 6 the invoice on the desk: a clock, and one careful finger
    s.sec(3, "Dm Dm Gm A7", "rim:X.......X....... blip:....g.......g...", seq=[("0...2...1...2...", "pluck", 62, 1, .3)], **q, mel=[("8:2 r:14|r:8 7+:1 8:1 r:6|11:2 10:2 r:12|r:8 9:2 7+:2 r:4", "bell", 0, 1)])
    # 7 eleven years: eleven strokes
    s.sec(3, "Dm9 Bbmaj7 Gm7 A", "rim:g...............", pad=("air", 57, 1), **q, mel=[("15:4 12:4 10:4 9:4|13:4 12:4 10:4 8:4|11:4 8:4 6:8|r:16", "glass", 0, .9), ("1:16|r:16|r:16|5:16", "whistle", 0, .6)])
    # 8 the agent rings
    s.sec(4, "Dm7 Dm7 G7 A7", "kick:X..x...x..X..... snare:....X..g....X..g hat:x.xgx.xgx.xgx.xg shaker:..x...x...x...x.", FUNK, "slap", stab=("..X...X.........", "ep", 53, 1), mel=[("15:1 17:1 15:1 17:1 15:1 17:1 15:1 17:1 r:8|r:8 8:2 7:2 5:2 3:2|8:2 r:1 8:1 6+:2 8:2 11^:8|12:2 11:2 9:2 7+:2 5v:8", "lead8", 0, 1)], impact=True, fill="tom")
    # 9 the answer: the theme starts to form
    s.sec(3, "Bb C Dm C", EURO, OCT, seq=[ar], chip=("..X-..X-..X-..X-", 57, 1), pad=("pad", 53, 1), mel=[("6:3 8:3 10^:10|7:3 9:3 11^:10|8:3 10:3 12^:10|9:3 11:3 14^:10", "brass", 0, 1, "h")], fill="retrig")
    # 10 engines
    s.sec(4, "Gm Gm A A", RISE, "0000000000000000", "acid", seq=[ar, ("0214320143210421", "pluck", 74, .8, .6)], chip=("xxxxxxxxxxxxxxxx", 57, .8), br=(.3, 1.4), fill="snr2", riser=4, impact=True, crash=False, stop=2, mel=[("r:16|r:16|5:3 9:3 12^:10|12*:4 14+*:4 16*:4 r:4", "brass", 0, .9)])
    # 11 launch
    s.boom(35, .8)
    s.sec(4, "Dm Bb F C", EURO + " crack:.......g.g.....g ride:x...x...x...x...", GAL, seq=[ar], chip=("X--.X--.X-X-..X-", 57, 1), pad=("choir", 57, 1), stab=("X-....X-....X-..", "stab", 57, 1), gtr="0-------0-------", mel=[(THEME, "saw", 0, 1, "h"), (THEME, "brass", 0, 1), (THEME, "lead8", 0, .6)], impact=True, fill="")
    # 12 an eye opens in the dark
    s.sec(4, "Dm Dm Ab Ab", "deep:X.x............. zap:............g...", "0---------------", "reese", pad=("choir", 45, 1), seq=[("0...............", "ping", 86, 1, 0)], **q, impact=True, riser=1, stop=2, mel=[("1:12 r:4|1:8 2-:4 1:4|5-:12 r:4|3:4 2-:4 1-:8", "growl", -1, 1)])
    # 13 the logo
    s.boom(43)
    s.sec(4, "Dm C Dm Dm", "kick:X.....X...X.....X............... snare:X.....X...X.....X...............", "0-----0---0-----0---------------", seq=[("0123456543210123", "neon", 62, .8, .4)], pad=("choir", 57, 1), gtr="0---------------", mel=[("1:3 5:3 8^:10|11:6 9:2 7:4 9:4|8:16|r:16", "brass", 0, 1, "h"), ("1:3 5:3 8^:10|11:6 9:2 7:4 9:4|15:16|r:16", "saw", 0, 1), ("r:16|r:16|15:4 12:4 8:8|r:16", "bell", 0, .8)], impact=True, fill="")
    return s


def tale():
    """noir for reading: walking bass, brushes, and the theme asked as a question, 104 BPM"""
    s = Song("tale", 104, 57, MINOR, 32, swing=.2, level=-20, room=2.2, wet=.5, echo=.4, duck=.15, dip=0, air=1.5, want=dict(kick=-24, snare=-31, perc=-29, bass=-19, lead=-21, lead2=-25, stab=-24, arp0=-28, pad=-29, chip=-34))
    fl, dr = dict(fill="", crash=False), "soft:X.........x..... brush:....x..g....x.g. rim:......g........."
    wk = "0---5---o---7---0---3---5---7-5-"
    A = "Am9 Fmaj7 Dm7 E7 Am9 Fmaj7 Bm7b5 E7"
    s.sec(8, "Am9 Am9 Fmaj7 E7 Am9 Am9 Dm7 E7", dr, wk, "upright", stab=("......X-....x--.", "ep", 55, 1), seq=[("0-......2-......", "glass", 69, 1, .5)], **fl, mel=[("r:16|r:16|r:16|r:8 5:2 7+:2 5:4|r:16|r:8 9:2 8:2 5:4|r:16|r:16", "flute", 1, .7)])
    s.sec(8, A, dr, wk, "upright", stab=("X---....x-....x-", "ep", 55, 1), pad=("air", 57, 1), **fl, mel=[("1:3 5:3 8^:10|r:4 7:2 8:2 10:4 8:4|11:6 10:2 8:8|9:3 7+:3 5:10|1:3 5:3 8^:10|r:4 12:4 10:4 8:4|9:4 11:4 8:8|7+:12 r:4", "whistle", 0, 1)])
    s.sec(8, "Dm7 G7 Cmaj7 Fmaj7 Bm7b5 E7 Am9 Am9", dr + " shaker:..g...g...g...g.", "0-------5---3---0-------5---2---", "upright", stab=("..X---..x-......", "ep", 55, 1), chip=("X-......x-......", 57, 1), pad=("air", 57, 1), **fl, mel=[("r:2 6:2 8:2 11:2 10:4 8:4|9:6 11:2 9:8|r:2 7:2 5:2 7:2 10:8|8:6 10:2 6:8|r:2 9:2 8:2 6:2 9:4 11:4|9:4 7+:4 5:8|8v:12 r:4|r:16", "sax", 0, .9), ("r:16|r:16|r:16|r:16|r:16|r:16|r:4 9:4 8:4 5:4|r:8 3:4 5:4", "bell", 1, .6)])
    s.sec(8, A, dr, wk, "upright", stab=("......X-....x--.", "ep", 55, 1), seq=[("0-..2-..1-..3-..", "glass", 69, 1, .5)], **fl, mel=[("1:3 5:3 8^:10|r:16|11:6 10:2 8:8|r:16|1:3 5:3 8^:10|r:16|9:4 8:4 6:8|5:12 r:4", "bell", 1, .9), ("r:16|r:4 7:2 8:2 10:8|r:16|r:4 9:4 7+:8|r:16|r:4 12:4 10:8|r:16|r:16", "flute", 1, .6)])
    return s


THEME_MAJ = ("1:3 5:3 8^:6 7:2 8:2|10:6 9:2 8:4 6:4|7:3 5:3 3:6 5:4|9^:8 7:4 4:4|"
             "1:3 5:3 8^:6 9:2 10:2|10:4 13^:6 12:2 10:4|11:6 10:2 8:4 4:4|9:6 7:2 5v:8")
THEME2_MAJ = "11:6 10:2 8:4 6:4|9:6 10:2 11:8|10:6 9:2 7:4 5:4|8:4 10:4 13^:8|11:6 10:2 8:4 11:4|12:6 11:2 9:4 7:4|8:3 10:3 12:3 15^:7|15:4 12:2 10:2 8v:8"


def ending():
    """the theme in F major, the relative major: a parade that turns into an evening, 118 BPM"""
    s = Song("ending", 118, 65, MAJOR, 40, level=-17.5, room=2.6, wet=.4, dip=0, want=dict(lead=-18, kick=-20, snare=-23, pad=-25, hats=-31), auto=[(0, 1, 1), (16, .85, .85), (24, .75, .75), (32, .95, .8)])
    A, B = "F Dm Am C7 F Dm Bb C", "Bb C7 Am Dm Bb C F F"
    ar, q = (WAVE, "neon", 65, 1, .4), dict(fill="", crash=False)
    s.sec(8, A, EURO, GAL, seq=[ar], chip=("X--.X--.X-X-..X-", 57, 1), pad=("choir", 53, 1), mel=[(THEME_MAJ, "brass", 0, 1, "h"), (THEME_MAJ, "saw", 0, .7)], impact=True, fill="tom")
    s.sec(8, B, EURO + " shaker:x.xxx.xxx.xxx.xx", OCT, seq=[ar], pad=("choir", 53, 1), chip=("..X-..X-..X-..X-", 57, 1), mel=[(THEME2_MAJ, "saw", 0, 1, "h"), (THEME2_MAJ, "brass", 0, .8)], impact=True, fill="bigtom")
    s.sec(8, "Bbmaj7 C Am7 Dm Bbmaj7 C F C", "soft:X.....x...X..... rim:....x.......x... hat:x.xgx.xgx.xgx.xg shaker:..x...x...x...x.", "0--0--o---0--5--", "slap", stab=("X---..x-....x-..", "ep", 53, 1), pad=("air", 57, 1), crash=True, fill="", mel=[("10:3 8:3 6^:10|9:3 7:3 5:10|7:3 8:3 10:10|8:2 6:2 3:4 6:8|10:3 11:3 13^:10|12:6 11:2 9:8|10:4 8:4 5:8|r:4 9:4 7:4 5:4", "flute", 0, 1), ("r:16|r:16|r:16|r:8 10:2 12:2 13:4|r:16|r:16|r:16|r:16", "bell", 0, .6)])
    s.sec(8, A, "soft:X.......X....... brush:....x.......x... shaker:..g...g...g...g.", "0-------5-------", "upright", stab=("X-------x---x---", "ep", 53, 1), seq=[("0-..1-..2-..3-..", "glass", 77, .8, .6)], pad=("air", 57, 1), **q, mel=[(THEME_MAJ.replace("^", "").replace("v", ""), "whistle", 0, 1)])
    s.sec(8, "Bbmaj7 Am7 Gm7 C7 Bbmaj7 Am7 F F", "soft:X...............", "0---------------", "upright", seq=[("0-..2-..1-..3-..", "glass", 65, 1, .5)], pad=("air", 53, 1), stab=("X---------------", "ep", 53, 1), **q, mel=[("1:3 5:3 8:10|r:8 7:4 5:4|1:3 4:3 8:10|r:8 9:4 7:4|3:3 6:3 10:10|7:8 5:8|8:16|r:16", "bell", 0, .8)])
    return s


# ---------------------------------------------------------------- the six small systems
LOST_A = ("1:3 5:3 8^:4 7:2 5:2 3:2|3:4 6:6 5:2 3:4|4:3 6:3 8:4 6:2 4:4|5:2 4:2 2:4 r:8|"
          "1:3 5:3 8^:4 9:2 8:2 5:2|6:4 10^:6 8:2 6:4|9:3 8:3 6:2 4:4 6:4|7:3 9:3 7:2 5v:8")
LOST_B = "8:6 6:2 4:4 6:4|7:6 5:2 9:8|10:3 9:3 7:2 5:4 3:4|6:3 8:3 10:10|8:4 11^:4 10:2 8:2 6:4|9:4 12^:6 11:2 9:4|10:3 8:3 5:2 8:8|5:2 3:2 1v:12"


def lost():
    """LOST & FOUND: a baggage belt that swings. Accordion and pan flute in G major, 138 BPM"""
    s = Song("lost", 138, 67, MAJOR, 48, swing=.26, want=dict(perc=-24.5, lead=-18.5, chip=-26), room=1.6, dip=2.5, air=2.5)
    A, B = "G Em C D G Em Am D", "C D Bm Em C D G G"
    belt = "tight:X...X...X...X... snare:....X..g....X.g. rim:..x..x....x..x.. shaker:x.xxx.xxx.xxx.xx hat:..X...X...X...X."
    ba, cp = "0.0.5.0.0.0.5.o.", ("..X-..X-..X-..X-", 55, 1)
    pz = ("0...2...1...2.1.", "pluck", 67, 1, .5)
    s.sec(8, "G G C C G G D D", belt, ba, "slap", chip=cp, seq=[pz], impact=True, fill="retrig", mel=[("1:1 r:1 1:1 r:1 5:2 3:2 1:4 r:4|r:8 5:1 6:1 5:2 3:4|1:1 r:1 1:1 r:1 6:2 4:2 1:4 r:4|r:8 6:1 8:1 6:2 4:4|1:1 r:1 1:1 r:1 5:2 3:2 8^:4 r:4|r:8 8:1 7:1 5:2 3:4|2:1 r:1 2:1 r:1 5:2 7:2 9^:4 7:4|5*:4 7:4 9v:8", "squeeze", 0, .9)])
    s.sec(8, A, belt, ba, "slap", chip=cp, seq=[pz], mel=[(LOST_A, "flute", 0, 1)])
    s.sec(8, A, belt + " clap:....x.......x...", "0-.05-o-0-.05-o-", "slap", chip=cp, seq=[(ZIG, "neon", 67, .9, .4)], stab=("..X...X...X...X.", "ep", 55, 1), mel=[(LOST_A, "squeeze", 0, 1, "h"), ("r:16|r:8 10:2 8:2 6:4|r:16|r:8 9:2 7:2 5:4|r:16|r:16|r:16|r:16", "bell", 0, .6)], fill="retrig")
    s.sec(8, "C Cm G Em Am7 D7 G G", "soft:X.........x..... rim:....X.......X... shaker:x.x.x.x.x.x.x.x. hat:..x...x...x...x.", "0---5---0---5---", "upright", seq=[("0-..1-..2-..3-..", "glass", 67, 1, .6)], pad=("air", 55, 1), chip=("X---....X---....", 55, 1), mel=[("8:6 6:2 4:8|8:6 6-:2 4:8|5:6 8:2 10:8|6:4 8:4 10:8|8:6 10:2 9:8|9:4 7:4 5:8|8:12 r:4|r:8 5:4 3:4", "whistle", 0, 1)], fill="", impact=True)
    s.sec(8, B, belt + " ohat:..x...x...x...x.", "0.o.0.o.0.o.0.oo", "synth", seq=[(WAVE, "neon", 67, 1, .4)], pad=("pad", 55, 1), chip=cp, mel=[(LOST_B, "brass", 0, 1, "h"), (LOST_B, "squeeze", 0, .8)], impact=True, fill="bigtom")
    s.sec(8, A, belt + " clap:....x.......x...", "0-.05-o-0-.05-o-", "slap", tr=2, chip=cp, seq=[(ZIG, "neon", 67, .9, .4)], stab=("..X...X...X...X.", "ep", 55, 1), mel=[(LOST_A, "squeeze", 0, 1, "h"), (LOST_A, "flute", 0, .8)], impact=True, fill="retrig")
    return s


NOFIX_A = ("1:3 1:1 3:2 1:2 5:4 3:4|5:3 5:1 8:2 5:2 3:8|7:3 7:1 9:2 7:2 11:4 9:4|9:3 8:1 7:2 5:2 2:8|"
           "8:3 8:1 10:2 8:2 12^:4 10:4|12:3 11:1 10:2 9:2 8:8|10:3 10:1 8:2 6:2 10:4 13:4|12:4 9:4 7+:4 5v:4")
NOFIX_B = "10:4 10:4 13:4 10:4|11:6 9:2 7:8|12:4 10:4 8:4 10:4|8:12 r:4|10:4 10:4 13:4 15:4|14:6 11:2 16^:8|12:3 9:3 7+:2 9:8|12*:8 9:4 7+:4"


def nofix():
    """NO FIXED ADDRESS: a shanty with stolen amplifiers, B minor, 164 BPM"""
    s = Song("nofix", 164, 59, MINOR, 56, want=dict(gtr=-20.5, kick=-17, perc=-25), room=1.3, dip=2.5, air=2.5)
    A, B = "Bm Bm A A Bm Bm G F#", "G A Bm Bm G A F# F#"
    jig = "kick:X..x..X.X..x..X. snare:....X..g....X..g tek:X..x..x.X..x..x. hat:X.x.X.x.X.x.X.x."
    stomp = "ind:X.......X....... clap:....X.......X... dum:X..x....X..x.... hat:x.x.x.x.x.x.x.x."
    ba, rf, cp = "0..0..5.0..0..o.", "0-.x..x.0-.x..x.", ("..x...x...x...x.", 54, 1)
    s.sec(8, "B5 B5 A5 A5 B5 B5 G5 F#5", jig, ba, "growl", gtr="0--0--x.0--0--x.", impact=True, fill="retrig", chip=("X--X--X-X--X--X-", 54, 1), mel=[("8:3 8:3 5:2 8:8|r:8 10:1 9:1 8:2 5:4|7:3 7:3 4:2 7:8|r:8 9:1 8:1 7:2 4:4|8:3 8:3 5:2 8:8|r:8 10:1 12:1 10:2 8:4|6:3 6:3 10:2 13:8|12*:4 9:4 5v:8", "squeeze", 0, .9)])
    s.sec(8, A, jig, ba, "growl", gtr=rf, chip=cp, mel=[(NOFIX_A, "squeeze", 0, 1)])
    s.sec(8, A, jig + " ohat:..x...x...x...x.", ba, "growl", gtr=rf, chip=cp, seq=[(ZIG, "neon", 59, 1, .4)], mel=[(NOFIX_A, "square", 0, 1, "h")], fill="retrig")
    s.sec(8, B, stomp + " ohat:..x...x...x...x.", GAL, "synth", gtr="0-------0-------", chip=cp, pad=("choir", 54, 1), mel=[(NOFIX_B, "choir", 0, .6), (NOFIX_B, "brass", 0, 1, "h")], impact=True, fill="bigtom")
    s.sec(8, "Em Bm F# Bm Em Bm F# F#", "dum:X.......X....... tek:....x.......x.x. shaker:x..xx..xx..xx..x", "0-----5-0-----5-", "upright", stab=("....X-......X-..", "squeeze", 54, 1), mel=[("11:6 10:2 8:4 6:4|8:4 10:4 12:8|12:3 11:1 9:4 7+:8|8v:12 r:4|11:3 13:3 15^:4 13:2 11:4|12:4 10:4 8:8|9:3 7+:3 9:2 12:8|12v:12 r:4", "reed", 0, 1)], fill="snr", impact=True)
    s.sec(8, A, jig + " clap:....x.......x...", ROLL, "growl", tr=2, gtr=rf, chip=cp, mel=[("8:1 10:1 12:1 10:1 8:2 12:2 15^:4 12:4|10:1 12:1 10:1 8:1 5:2 8:2 10:8|9:1 11:1 14:1 11:1 9:2 14:2 16^:4 14:4|11:1 9:1 7:1 9:1 11:2 14:2 11:8|15:1 12:1 10:1 12:1 15:2 17:2 15:4 12:4|10:1 12:1 15:1 12:1 10:2 8:2 5:8|13:1 10:1 8:1 10:1 13:2 15:2 17^:4 15:4|16:3 14+:3 12:2 9v:8", "lead8", 0, 1)], impact=True, fill="retrig")
    s.sec(8, B, stomp + " snare:....X..g....X.gg ohat:..x...x...x...x.", GAL, "synth", tr=2, gtr="0-------0-------", chip=cp, seq=[(ZIG, "neon", 59, 1, .4)], pad=("choir", 54, 1), mel=[(NOFIX_B, "choir", 0, .6), (NOFIX_B, "square", 0, .9, "h"), (NOFIX_B, "squeeze", 0, .8)], impact=True, fill="retrig")
    return s


QUEUE_A = ("8:2 r:2 8:2 r:2 10:2 9:2 8:4|r:16|8:2 r:2 8:2 r:2 10:2 9:2 6:4|r:16|8:2 r:2 8:2 r:2 11:2 10:2 8:4|r:16|9:2 r:2 9:2 r:2 12:4 9:4|7+*:4 9:4 5v:8")
QUEUE_N = "r:16|12:4 10:12|r:16|13:4 10:12|r:16|11:4 8:12|r:16|r:16"                       # now serving number ...
HOLD = "10:3 12:3 14:4 12:2 10:4|12:6 10:2 8:8|11:3 13:3 15:4 13:2 11:4|14:4 11:4 9:4 7:4|10:3 12:3 14:4 12:2 10:4|8:6 10:2 12:8|13:3 11:3 8:2 11:8|9:6 8:2 7:8"
CHANT = "8:4 8:4 8:2 10:2 12:4|11:4 9:4 7:8|10:4 10:4 10:2 8:2 6:4|9:4 7+:4 5:8|8:4 8:4 8:2 10:2 12:4|14:4 11:4 9:8|13:4 13:4 13:2 12:2 10:4|12*:8 9:4 7+:4"


def queue():
    """THE QUEUE: one step, wait, one step, wait. Hold music, and a football crowd. B flat minor, 152 BPM"""
    s = Song("queue", 152, 58, MINOR, 56, want=dict(chip=-24, perc=-25, lead=-18.5), room=1.8, wet=.3, dip=2.5)
    A, H, C = "Bbm Bbm Gb Gb Ebm Ebm F F", "Dbmaj7 Bbm7 Ebm7 Ab7 Dbmaj7 Bbm7 Ebm7 Ab7", "Bbm Ab Gb F Bbm Ab Gb F"
    moto = "kick:X...X...X...X... snare:....X.......X... hat:xxxxxxxxxxxxxxxx rim:......x.......x."
    ba, cp = "0.0.0.0.0.0.0.0.", ("X.X.X.X.X.X.X.X.", 53, 1)
    st0 = ("0.0.1.1.2.2.1.1.", "pluck", 58, 1, .4)
    s.sec(8, A, moto, ba, "dark", chip=cp, seq=[st0], impact=True, fill="", mel=[(QUEUE_N, "bell", 0, 1)], br=(.5, 1.0))
    s.sec(8, A, moto, ba, "dark", chip=cp, seq=[st0], mel=[(QUEUE_A, "square", 0, 1), (QUEUE_N, "bell", 0, .8)], fill="retrig")
    s.sec(8, A, moto + " ohat:..x...x...x...x. clap:....x.......x...", OCT, "synth", chip=cp, seq=[(UP, "neon", 58, 1, .4)], mel=[(QUEUE_A, "square", 0, 1, "h"), (QUEUE_N, "lead8", 0, .8)], fill="retrig")
    s.sec(8, H, "soft:X.....x...X..... rim:x..x...x..x..x.. shaker:x.xxx.xxx.xxx.xx hat:..x...x...x...x.", "0--.5-0-0--.5-o-", "upright", stab=("X-..x-....x-....", "ep", 53, 1), pad=("air", 53, 1), mel=[(HOLD, "flute", 0, 1)], fill="", impact=True)
    s.sec(8, C, "ind:X...X...X.X.X... clap:X...X...X.X.X... tom3:X.......X....... hat:x.x.x.x.x.x.x.x.", "0---0---0---0---", "growl", gtr="0-------0-------", mel=[(CHANT, "choir", 0, .6), (CHANT, "brass", 0, 1, "o")], impact=True, fill="bigtom")
    s.sec(8, A, moto + " ohat:..x...x...x...x.", ROLL, "acid", tr=3, chip=cp, seq=[(UP, "neon", 58, 1, .4)], mel=[("8:1 10:1 12:1 10:1 15^:4 12:2 10:2 8:4|r:16|8:1 10:1 13:1 10:1 15^:4 13:2 10:2 8:4|r:16|11:1 13:1 15:1 13:1 18^:4 15:2 13:2 11:4|r:16|9:1 12:1 14+:1 12:1 16^:4 14+:4 12:4|14+*:4 16:4 12v:8", "lead8", 0, 1), (QUEUE_N, "bell", 0, .9)], impact=True, fill="snr")
    s.sec(8, C, EURO, GAL, "synth", chip=("..X-..X-..X-..X-", 53, 1), seq=[(WAVE, "neon", 58, 1, .4)], pad=("choir", 53, 1), mel=[(CHANT, "brass", 0, 1, "h"), (CHANT, "square", 0, .9)], impact=True, fill="retrig")
    return s


SUN_A = ("8:3 10:1 12:4 10:2 8:2 7:4|6:4 8:2 10:2 11:4 8:4|12:3 12:1 14:4 12:2 10:2 8:4|r:4 5:2 7:2 8:8|"
         "11:6 10:2 8:4 6-:4|8:4 10:4 13-:8|13-:3 11:3 9:2 11:4 8:4|9:4 7+:4 5v:8")
SUN_B = ("10:2 10:1 10:1 12:4 10:2 12:2 14:4|12:2 14:2 12:4 10:8|11:2 11:1 11:1 14:4 11:2 14:2 16:4|14:4 11:4 9:8|"
         "12:2 12:1 12:1 15:4 12:2 10:2 8:4|10:2 12:2 10:4 8:8|9:2 9:1 9:1 12:4 11:2 9:2 7+:4|5:4 7+:4 9:4 12v:4")


def sunset():
    """SUNSET CLAUSE: a big band of old soldiers, F dorian, 148 BPM, hard swing"""
    s = Song("sunset", 148, 53, DORIAN, 56, swing=.32, want=dict(snare=-20.5, stab=-22.5, hats=-27.5, lead=-18), room=1.5, dip=2.5, air=2.5)
    A, B = "Fm7 Bb9 Fm7 Fm7 Bbm7 Db Gm7b5 C7", "Ab Ab Eb Eb Fm Fm C7 C7"
    sw = "kick:X...x...X...x... snare:....X..g..g.X..g ride:X...X.x.X...X.x. hat:....X.......X..."
    mar = "tight:X...X...X...X... crack:X.xxX.x.X.xxXxxx dum:X.......X....... ride:X...X...X...X..."
    wk, st0 = "0---3---5---7---o---7---5---3---", ("......X-..X.....", "brass", 53, 1)
    s.sec(8, "Fm7 Fm7 Fm7 Fm7 Bbm7 Bbm7 C7 C7", mar, "0---5---0---5---", "upright", stab=("X.....X.........", "brass", 53, 1), impact=True, fill="snr", mel=[("r:8 8:2 8:1 8:1 12:4|r:16|r:8 8:2 10:1 8:1 12:4|r:16|r:8 11:2 11:1 11:1 15:4|r:16|r:8 9:2 9:1 11:1 12:4|14+*:4 r:4 12v:8", "mute", 0, 1)])
    s.sec(8, A, sw, wk, "upright", stab=st0, mel=[(SUN_A, "sax", 0, 1)])
    s.sec(8, A, sw + " clap:....x.......x...", wk, "upright", stab=("X.....X-..X...X.", "brass", 53, 1), chip=("..X...X...X...X.", 53, 1), mel=[(SUN_A, "sax", 0, 1, "h"), ("r:16|r:16|r:16|r:8 12:1 14:1 15:2 12:4|r:16|r:16|r:16|r:16", "mute", 0, .9)], fill="tom")
    s.sec(8, B, mar + " snare:....X.......X...", "0.0.5.0.0.0.5.o.", "slap", gtr="0-----x.0-----x.", chip=("..X-..X-..X-..X-", 53, 1), pad=("pad", 53, 1), mel=[(SUN_B, "brass", 0, 1, "h"), (SUN_B, "square", 0, .8)], impact=True, fill="bigtom")
    s.sec(8, "Abmaj7 Fm7 Bbm7 Eb9 Abmaj7 Dbmaj7 Gm7b5 C7", "soft:X.......x....... brush:....X..g....X..g ride:x...x.x.x...x.x.", "0---5---0---5---", "upright", stab=("X---....x---....", "ep", 53, 1), seq=[("0-..1-..2-..3-..", "glass", 65, .8, .6)], mel=[("12:6 10:2 9:8|10:6 8:2 7:8|8:4 10:4 11:8|9:6 8:2 6-:8|12:6 10:2 9:8|8:4 10:4 12:8|11:4 8:4 6-:8|7+:4 9:4 11:8", "flute", 0, 1)], fill="", impact=True)
    s.sec(8, A, sw + " tek:..x...x...x...x.", wk, "slap", tr=1, stab=("X.....X-..X...X.", "brass", 53, 1), mel=[("8:1 10:1 12:1 14:1 15:2 14:1 12:1 10:2 8:2 7:4|6:1 8:1 10:1 11:1 13:2 11:2 10*:4 8:4|12:1 14:1 15:1 14:1 12:2 10:2 14^:4 12:4|10:1 9:1 8:1 7:1 5:2 7:2 8*:8|11:1 13-:1 15:1 13-:1 11:2 10:2 8:4 11:4|13-:2 15:2 17^:6 15:2 13-:4|11:1 13-:1 15:1 13-:1 11:2 9:2 8:4 11:4|12:2 14:2 16^:4 14+v:8", "mute", 0, 1)], impact=True, fill="retrig")
    s.sec(8, B, mar + " snare:....X.......X... ohat:..x...x...x...x.", OCT, "synth", tr=2, gtr="0-----x.0-----x.", stab=("X..X..X.........", "brass", 53, 1), chip=("..X-..X-..X-..X-", 53, 1), pad=("choir", 53, 1), mel=[(SUN_B, "brass", 0, 1, "h"), (SUN_B, "mute", 0, 1)], impact=True, fill="retrig")
    return s


HAVEN_A = ("8:3 10:3 12:4 10:2 8:4|10:3 8:3 6:4 8:2 10:4|11:3 13:3 15^:4 13:2 11:4|12:2 11:2 9:4 7:4 r:4|"
           "8:3 10:3 12:4 13:2 12:4|13:3 12:3 10:4 8:2 6:4|9:3 11:3 13:4 11:2 9:4|7:3 9:3 12:10")
HAVEN_B = "13:3 11:3 8:2 11:8|14:3 12:3 9:2 12:8|12:4 10:4 7:4 10:4|13:6 12:2 10:8|11:2 13:2 15^:8 13:4|14:4 16^:8 14:4|15:3 12:3 10:2 8:8|r:8 12:2 13:2 15:4"


def haven():
    """TAX HAVEN: steel drums on a leased beach, A major, 142 BPM"""
    s = Song("haven", 142, 57, MAJOR, 56, want=dict(perc=-22, lead=-18, stab=-24, bass=-18), room=1.6, wet=.3, dip=2, air=3.5)
    A, B = "A F#m D E A F#m Bm E", "D E C#m F#m D E A A"
    sam = "kick:X..xX..xX..xX..x rim:X..X..X...X.X... shaker:XgxgXgxgXgxgXgxg tek:....x..x....x.xx hat:X.xgX.xgX.xgX.xg ohat:..x...x...x...x."
    ba, mo = "0--0--5-0--0--o-", ("0.21.1.02.1.12.1", "ep", 69, 1, .3)
    s.sec(8, "A A D E A A D E", sam, ba, "slap", seq=[mo], stab=("X..X..X.........", "brass", 57, .9), impact=True, fill="tom", mel=[("8:2 r:1 8:2 r:1 10:2 12:4 r:4|r:16|11:2 r:1 11:2 r:1 13:2 11:4 r:4|12:3 9:3 7:2 9:8|8:2 r:1 8:2 r:1 10:2 12:4 r:4|r:8 15:2 12:2 10:4|13:3 11:3 8:2 13:8|14*:4 12:4 9v:8", "steel", 0, 1)])
    s.sec(8, A, sam, ba, "slap", seq=[mo], chip=("..x...x...x...x.", 57, 1), mel=[(HAVEN_A, "steel", 0, 1)])
    s.sec(8, A, sam + " snare:....X.......X..g", ba, "slap", seq=[mo, (ZIG, "neon", 69, 1, .4)], chip=("..X-..X-..X-..X-", 57, 1), stab=("X..X..X.........", "brass", 57, 1), mel=[(HAVEN_A, "steel", 0, 1, "h"), (HAVEN_A, "flute", 0, .6)], fill="retrig")
    s.sec(8, B, sam + " snare:....X.......X..g clap:....x.......x...", GAL, "synth", seq=[(WAVE, "neon", 69, 1, .4)], pad=("pad", 57, 1), chip=("X--X--X-X--X--X-", 57, 1), mel=[(HAVEN_B, "brass", 0, 1, "h"), (HAVEN_B, "saw", 0, .7)], impact=True, fill="bigtom")
    s.sec(8, "F#m F#m D D Bm Bm C# C#", "kick:X...X...X...X... rim:X..X..X...X.X... blip:..x..x..x..x..x. hat:x.x.x.x.x.x.x.x.", "0.0.0.0.0.0.0.0.", "acid", seq=[("0.1.2.1.0.1.2.1.", "pluck", 66, 1, .5)], chip=("xxxxxxxxxxxxxxxx", 57, .8), br=(.4, 1.3), mel=[("6:3 8:3 10:10|r:16|6:3 8:3 11:10|r:16|6:3 9:3 11:10|r:16|5+:3 7:3 10:10|12+:4 10:4 7v:8", "lead8", 0, .9)], fill="snr2", crash=False, impact=True, riser=2)
    s.sec(8, "D A E F#m D A E E", sam, "0--.5-o-0--.5-o-", "upright", stab=("X--x--x---X-x---", "ep", 57, 1), pad=("air", 57, 1), mel=[("11:3 10:3 8:2 6:8|8:3 10:3 12:10|12:3 11:3 9:2 7:8|8:3 6:3 10:10|11:3 13:3 15^:10|12:3 10:3 8:10|9:3 11:3 12:2 14:8|12*:8 9:4 7:4", "flute", 0, 1), ("r:16|r:8 15:2 12:2 10:4|r:16|r:8 13:2 10:2 8:4|r:16|r:8 15:2 12:2 10:4|r:16|r:16", "steel", 0, .8)], fill="tom", impact=True)
    s.sec(8, A, sam + " snare:....X.......X..g clap:....x.......x...", GAL, "slap", tr=2, seq=[mo, (WAVE, "neon", 69, 1, .4)], stab=("X..X..X.........", "brass", 57, 1), chip=("..X-..X-..X-..X-", 57, 1), mel=[(HAVEN_A, "steel", 0, 1, "h"), (HAVEN_A, "brass", 0, 1)], impact=True, fill="retrig")
    return s


BETA_A = ("12*:4 r:2 10:2 8:4 r:4|13:3 10:3 8:2 6*:8|10:1 12:1 14:2 r:4 14:4 12:4|11*:4 9:2 7:2 r:8|"
          "12*:4 r:2 10:2 8:4 15^:4|13:3 15:3 17^:2 15:8|11:2 13:2 15*:4 13:2 11:2 8:4|9:1 9:1 9:1 9:1 7+:4 5v:8")
BETA_B = "10:6 8:2 13^:8|11:6 9:2 14^:8|12:4 10:4 15:8|10:3 12:3 14^:10|10:6 8:2 13^:8|14:6 11:2 16^:8|12:3 9:3 7+:2 9:8|12*:8 14+*:4 16*:4"


def beta():
    """OPEN BETA: drum and bass with bugs in it. One section is a placeholder. E flat minor, 170 BPM"""
    s = Song("beta", 170, 63, MINOR, 56, want=dict(bass=-17.5, arp0=-23.5, arp1=-27, perc=-26, chip=-24), room=1.9, wet=.32, echo=.42, duck=.6, air=4)
    A, B = "Ebm B Gb Db Ebm B Abm Bb", "B Db Ebm Gb B Db Bb Bb"
    dnb = "tight:X.........X.....X.....X...X..... snare:....X..g.g..X..g....X..g.g..X.gg hat:X.x.X.xxX.x.X.x. blip:......x......x.."
    ba, cut = "0--0..o-..0-0.o.", [(28, .5, 8), (62, .5, 4), (92, 1, 4), (124, .25, 16)]
    a0, a1, cp = (ZIG, "neon", 63, 1, .4), ("4.6.5.7.6.8.7.5.", "pluck", 63, 1, .6), ("X.X-..X.X-..X.X-", 58, 1)
    s.sec(8, "Ebm Ebm Ebm Ebm B B Bb Bb", dnb + " zap:...x......x..x..", ba, "reese", seq=[a0], chip=cp, impact=True, fill="retrig", stut=cut, mel=[("8*:2 r:14|r:12 8*:2 5:2|8*:2 r:14|r:8 8*:4 10*:4|10*:2 r:14|r:12 10*:2 6:2|9*:2 r:14|r:8 7+*:4 5v:4", "sync", 0, 1)])
    s.sec(8, A, dnb, ba, "reese", seq=[a0], chip=cp, mel=[(BETA_A, "sync", 0, 1)], stut=cut[1:2])
    s.sec(8, A, dnb + " clap:....x.......x...", ba, "reese", seq=[a0, a1], chip=cp, stab=("X-....X-....X-..", "stab", 58, 1), mel=[(BETA_A, "lead8", 0, 1, "h")], fill="retrig", stut=cut[1:3])
    # placeholder_melody_02: somebody typed in the scale and went to lunch
    s.sec(8, "Ebm Ebm Ebm Ebm Em Em Bb Bb", "kick:X...X...X...X... blip:X...x...X...x... hat:..x...x...x...x.", "0.......0.......", "synth", seq=[("0...1...2...1...", "glass", 63, 1, 0)], mel=[("1:2 2:2 3:2 4:2 5:2 6:2 7:2 8:2|8:2 7:2 6:2 5:2 4:2 3:2 2:2 1:2|1:2 2:2 3:2 4:2 5:2 6:2 7:2 8:2|8:2 r:2 8:2 r:2 8:2 r:2 8*:4|2-:2 3-:2 4-:2 5-:2 6-:2 7-:2 8-:2 9-:2|9-:2 r:2 9-:2 r:2 9-*:8|5:2 7+:2 9:2 r:10|r:16", "lead8", 0, .9)], fill="", impact=True, stut=[(112, 1, 8)], crash=False)
    s.sec(8, B, EURO + " blip:......x......x..", GAL, "synth", seq=[(WAVE, "neon", 63, 1, .4)], pad=("choir", 58, 1), chip=("..X-..X-..X-..X-", 58, 1), mel=[(BETA_B, "saw", 0, 1, "h"), (BETA_B, "choir", 0, .6)], impact=True, fill="bigtom", stut=cut[1:2])
    s.sec(8, A, dnb + " zap:...x......x..x..", ROLL, "acid", tr=1, seq=[a0], chip=cp, mel=[("8:1 10:1 12:1 15:1 12:1 10:1 8:1 5:1 8*:4 12:4|10:1 13:1 15:1 13:1 10:1 8:1 6:1 8:1 10*:8|14:1 12:1 10:1 12:1 14:1 17:1 14:1 12:1 10*:4 12:4|11:1 9:1 7:1 9:1 11:1 14:1 11:1 9:1 7*:8|15:1 12:1 10:1 12:1 15:1 17:1 15:1 12:1 19^:4 17:4|17:2 15:2 13:2 10:2 13*:8|11:1 13:1 15:1 18:1 15:1 13:1 11:1 8:1 11:4 13:4|14+:2 12:2 9:2 14+:2 12v:8", "sync", 0, 1)], impact=True, fill="retrig", stut=cut)
    s.sec(8, B, dnb + " ohat:..x...x...x...x. clap:....x.......x...", GAL, "synth", seq=[(WAVE, "neon", 63, 1, .4), a1], pad=("choir", 58, 1), chip=cp, stab=("X-....X-....X-..", "stab", 58, 1), mel=[(BETA_B, "saw", 0, 1, "h"), (BETA_B, "lead8", 0, .8)], impact=True, fill="retrig", stut=cut[1:2])
    return s


# ================================================================ the rock tracks: the same worlds with a band. Every second flight, see play/band.gd
RK = "rock:X.....X.X.X..... gate:....X.......X... hat:X.x.X.x.X.x.X.x."
RK2 = "rock:X..X..X...X.X... gate:....X.......X..g ohat:X...X...X...X... hat:..x...x...x...x."
RKH = "rock:X.........X..... gate:........X....... hat:X.x.x.x.X.x.x.x."
RKD = "rock:X.X.X.X.X.X.X.X. gate:....X.......X... hat:X.x.X.x.X.x.X.x. ride:X...X...X...X..."
FOUR = "rock:X...X...X...X... hat:x.x.x.x.x.x.x.x. ohat:..x...x...x...x."
EIGHT = "0.0.0.0.0.0.0.0."
BUILD = "x.x.x.x.x.x.x.x."
ROCK = dict(rock=True, room=1.7, wet=.22, dip=3.0, air=3.5, duck=.35)
def band(**kw): return dict(ROCK, want=dict(dict(gtr=-19.5, kick=-17, snare=-18.5, bass=-18.5, lead=-17.5, harm=-22.5, lead2=-22, stab=-24, pad=-27, chip=-29, arp0=-26), **kw))


ER_A = ("8:3 10:3 12^:6 11:2 10:2|12:3 10:3 8:4 r:6|10:3 12:3 14^:6 12:2 10:2|11:4 9:4 7:4 r:4|8:3 10:3 12^:6 14:2 12:2|15:6 14:2 12:8|13:3 12:3 10:4 8:2 10:4|11:6 10:2 9v:8")
ER_B = "10:6 12:2 13^:8|14:6 13:2 11:8|12:4 15^:8 14:2 12:2|12:10 r:6|13:3 12:3 10:2 13:4 15:4|16:6 14:2 11:8|14:4 12:4 10:4 12:4|12*:8 14+:4 9:4"
ER_S = ("15^:6 14:1 12:1 10:2 12:2 14:2 12:2|15:1 14:1 12:1 14:1 12:1 11:1 10:1 8:1 10^:4 8:4|10:1 12:1 14:1 12:1 14:1 15:1 17:2 14^:8|16:3 14:3 11:2 9:4 11:4|"
        "12:1 11:1 10:1 8:1 10:1 11:1 12:1 14:1 15^:8|17:2 15:2 14:2 12:2 15^:8|13:1 15:1 17:1 15:1 13:1 15:1 17:1 15:1 20^:8|18:4 16:4 14v:8")


def earth_rock():
    """convertible, sunset, no insurance. 138 BPM"""
    s = Song("earth_rock", 138, 64, MINOR, 72, **band())
    A, B = "Em Em G D Em Em C D", "C D Em Em C D G B"
    rf, op, ar = "0--.0-.x0--.x.x.", "0-----0-0---0-0-", (WAVE, "neon", 64, 1, .4)
    s.sec(8, A, FOUR, EIGHT, "pick", seq=[ar], stab=("X-....X-..X-....", "brass", 55, 1), impact=True, fill="bigtom", mel=[("r:16|r:16|r:16|r:8 7:2 9:2 11:4|8:12 r:4|r:16|r:8 10:4 13:4|14*:8 16^:8", "solo", 0, .8)])
    s.sec(8, A, RK, EIGHT, "pick", gtr=rf, stab=("X-....X-..X-....", "brass", 55, .8), mel=[(ER_A, "solo", -1, 1)], impact=True)
    s.sec(8, A, RK2, EIGHT, "pick", gtr=rf, seq=[ar], mel=[(ER_A, "solo", 0, 1, "h"), ("r:16|r:8 15:2 14:2 12:4|r:16|r:8 14:2 11:2 9:4|r:16|r:16|r:16|r:8 11:2 14:2 16:4", "lead8", 0, .7)], fill="bigtom")
    s.sec(8, B, RK2, OCT, "pick", gtr=op, pad=("pad", 55, 1), seq=[ar], mel=[(ER_B, "solo", 0, 1, "h"), (ER_B, "brass", -1, .8)], impact=True)
    s.sec(8, "Am Am Em Em C C B B", RKH + " cow:X...X...X...X...", "0--0..0-0--0....", "pick", gtr="0-------x.x.0---", stab=("X-....X-........", "brass", 55, 1), mel=[("11:3 13:3 15^:10|r:8 13:2 11:2 8:4|12:3 11:1 10:2 12-:2 8:8|r:8 10:2 12:2 15:4|13:3 12:3 10:2 8:8|r:8 10:2 13:2 15:4|14+:6 12:2 9:8|12*:8 14+:8", "solo", 0, 1)], fill="tom")
    s.sec(8, "Em Em D D C C B B", FOUR, EIGHT, "synth", gtr=BUILD, seq=[ar, ("0214320143210421", "pluck", 76, .8, .6)], chip=("xxxxxxxxxxxxxxxx", 55, .8), br=(.4, 1.3), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, A, RKD, EIGHT, "pick", tr=2, gtr=rf, pad=("organ", 55, .9), mel=[(ER_S, "solo", -1, 1)], impact=True, fill="bigtom")
    s.sec(8, B, RK2 + " cow:X...X...X...X...", OCT, "pick", tr=2, gtr=op, pad=("choir", 55, 1), seq=[ar], mel=[(ER_B, "solo", 0, 1, "h"), (ER_B, "brass", -1, .9)], impact=True, fill="bigtom")
    s.sec(8, A, RK2, EIGHT, "pick", gtr=rf, seq=[ar], stab=("X-....X-..X-....", "brass", 55, 1), mel=[(ER_A, "solo", 0, 1, "h"), (ER_A, "saw", 0, .8)], impact=True, fill="tom")
    return s


NR_A = "8:6 7:2 5:8|r:4 8:4 9:2 10:6|10:6 9:2 8:8|r:4 6:4 8:4 10:4|12:6 10:2 14^:8|12:4 10:4 5:8|11:6 9:2 7:8|9:4 11:4 14v:8"
NR_B = "13:6 12:2 10:8|14:6 13:2 11:8|15:4 12:4 10:4 12:4|14:6 12:2 10:8|13:3 12:3 10:2 8:4 10:4|11:3 14:3 16^:10|16:8 14+:4 12:4|12*:8 14+:8"
NR_S = ("12^:8 10:2 8:2 7:2 5:2|8:1 10:1 12:1 10:1 12:1 14:1 15:2 12^:8|13:6 15:2 17^:8|15:1 13:1 12:1 10:1 8:2 10:2 13:8|14:6 12:2 17^:8|19:2 17:2 14:2 12:2 10:8|16:3 14:3 11:2 9:4 11:4|14:4 16:4 18^:8")


def moon_rock():
    """arena rock with nobody in the arena. 118 BPM"""
    s = Song("moon_rock", 118, 59, MINOR, 64, **dict(band(pad=-24.5, arp0=-23.5, gtr=-20.5), room=2.8, wet=.34, echo=.46))
    A, B = "Bm Bm G G D D A A", "G A Bm D G A F# F#"
    ar, gl = ("0123456543210123", "neon", 59, 1, .4), ("0-..2-..1-..3-..", "glass", 71, 1, .6)
    op = "0-------0---0-x."
    s.sec(8, A, "hat:x.x.x.x.x.x.x.x. rock:X.......X.......", EIGHT, "synth", seq=[ar, gl], pad=("pad", 54, 1), impact=True, fill="bigtom", br=(.5, 1.1))
    s.sec(8, A, RKH, "0-----0-0-----0-", "pick", seq=[ar], pad=("pad", 54, 1), gtr="0---------------", mel=[(NR_A, "solo", 0, 1)], impact=True)
    s.sec(8, A, RK, EIGHT, "pick", seq=[ar, gl], gtr="0--.x.x.0--.x.x.", mel=[(NR_A, "solo", 0, 1, "h"), (NR_A, "bell", 0, .6)], fill="bigtom")
    s.sec(8, B, RK2, OCT, "pick", seq=[ar], pad=("choir", 54, 1), gtr=op, stab=("X-....X-....X-..", "brass", 54, 1), mel=[(NR_B, "solo", 0, 1, "h"), (NR_B, "saw", 0, .7)], impact=True, fill="tom")
    s.sec(8, "Em Em Bm Bm G G F# F#", "rock:X............... gate:............X... hat:x...x...x...x...", "0---------------", "dark", seq=[gl], pad=("choir", 54, 1), mel=[("11:8 10:4 8:4|6:8 8:8|10:12 9:4|8:12 r:4|10:6 9:2 8:8|13:8 10:8|14+:8 12:8|9:16", "whistle", 0, 1)], fill="snr2", riser=4, stop=2)
    s.sec(8, A, RK2, EIGHT, "pick", seq=[ar], pad=("organ", 54, .9), gtr="0--.x.x.0--.x.x.", mel=[(NR_S, "solo", 0, 1)], impact=True, fill="bigtom")
    s.sec(8, B, RK2, OCT, "pick", tr=2, seq=[ar], pad=("choir", 54, 1), gtr=op, stab=("X-....X-....X-..", "brass", 54, 1), mel=[(NR_B, "solo", 0, 1, "h"), (NR_B, "brass", 0, .9)], impact=True, fill="bigtom")
    s.sec(8, A, RK, EIGHT, "pick", seq=[ar, gl], gtr="0-------0-----x.", pad=("pad", 54, 1), mel=[(NR_A, "solo", 0, 1, "h")], impact=True, fill="tom")
    return s


DR_A = ("r:2 8:1 10:1 11:2 10:1 8:1 10:4 r:4|r:2 8:1 10:1 12^:4 10:1 8:1 7:2 8:4|r:2 12:1 14:1 15:4 14:1 12:1 11:2 12:4|12-:1 11:1 10:1 8:1 10:2 7:2 8v:8|"
        "r:2 11:1 13+:1 15^:4 13+:2 11:2 10:4|r:2 11:1 13+:1 15:2 17:2 15:4 r:4|15:1 14:1 12:1 11:1 12-:1 11:1 10:1 8:1 10^:4 8:4|12:3 14+:3 16^:6 r:4")
DR_B = "13:4 15:2 13:2 10:8|14:4 16:2 14:2 11:8|12:3 10:3 8:6 r:4|r:4 8:2 10:2 12:8|13:4 15:2 17:2 15:8|16:4 14:2 16:2 18:8|16*:8 14+:8|12:4 14+:4 16v:8"
DR_S = ("15^:3 15:1 15^:3 14:1 12:1 11:1 10:1 8:1 10:4|8:1 10:1 11:1 12-:1 12:1 14:1 15:1 17:1 15^:4 14:4|17^:2 15:1 14:1 17^:2 15:1 14:1 12:1 14:1 12:1 11:1 10:2 8:2|12-:1 12:1 10:1 8:1 7:2 5:2 8:8|"
        "18^:4 17:1 15:1 13+:2 15:4 11:4|13+:1 15:1 17:1 15:1 18:2 17:2 15^:8|17^:4 19:1 17:1 17:1 15:1 14:1 12:1 11:1 10:1 8:4|16:3 14+:3 12:2 16*:8")


def mars_rock():
    """a shuffle for two beards and a drum machine. 130 BPM, written with one step per swung eighth"""
    s = Song("mars_rock", 65, 57, MINOR, 48, .32, **dict(band(gtr=-18, perc=-26), room=1.1, wet=.16, echo=.2))
    A, B = "Am7 Am7 Am7 Am7 D7 D7 Am7 E7", "F G Am Am F G E7 E7"
    boog = "rock:X...X...X...X.X. gate:..X...X...X...X. hat:xxxxxxxxxxxxxxxx"
    big = "rock:X..XX...X..XX.X. gate:..X...X...X...X. ohat:x.x.x.x.x.x.x.x. cow:X.X.X.X.X.X.X.X."
    walk, rf = "00000000000000o0", "0-x0x.0-3-0-x.x0"
    s.sec(8, A, boog, walk, "synth", gtr=rf, impact=True, fill="tom", mel=[("r:16|r:12 8:1 10:1 8:2|r:16|r:12 12-:1 11:1 8:2|r:16|r:12 11:1 13+:1 11:2|r:16|r:8 12:2 14+:2 16:4", "solo", 0, .8)])
    s.sec(8, A, boog, walk, "synth", gtr=rf, chip=("X...X...X...X...", 57, 1), mel=[(DR_A, "solo", 0, 1)], fill="tom")
    s.sec(8, B, big, "0.0.0.0.0.0.0.0.", "pick", gtr="0---0-0-0---0-x0", pad=("organ", 57, 1), mel=[(DR_B, "solo", 0, 1, "h")], impact=True, fill="bigtom")
    s.sec(8, A, big, walk, "synth", gtr=rf, pad=("organ", 57, .9), mel=[(DR_S, "solo", 0, 1)], impact=True, fill="tom")
    s.sec(8, "Am7 Am7 F F Dm Dm E7 E7", "rock:X...X...X...X... cow:X.X.X.X.X.X.X.X. hat:.x.x.x.x.x.x.x.x", "0.......0.....o.", "acid", gtr="x.x0x.x.x.x0x.x.", seq=[("0123210101232101", "pluck", 57, 1, .5)], br=(.4, 1.3), fill="snr", riser=2, crash=False, stop=1)
    s.sec(8, A, big, walk, "synth", tr=2, gtr=rf, pad=("organ", 57, .9), stab=("X..X....X..X....", "brass", 57, .9), mel=[(DR_A, "solo", 0, 1, "h"), (DR_A, "reed", 0, .7)], impact=True, fill="bigtom")
    return s


LR_A = ("8:1 10:1 12:1 15:1 12:1 10:1 12:1 15:1 17:4 15:4|15:1 13:1 11:1 13:1 15:1 13:1 11:1 8:1 11:4 13:4|14:1 11:1 9:1 11:1 14:1 16:1 14:1 11:1 16:4 14:4|14:1 12:1 10:1 12:1 14:1 12:1 10:1 7:1 10:4 12:4|"
        "13:1 10:1 8:1 10:1 13:1 15:1 13:1 10:1 15:4 17:4|18:1 15:1 13:1 11:1 13:1 15:1 18:1 20:1 18^:4 15:4|16:1 14+:1 12:1 9:1 12:1 14+:1 16:1 14+:1 12:4 14+:4|16*:4 14+:4 12v:8")


def ledger_rock():
    """the title theme, played by someone with a cape. 152 BPM"""
    s = Song("ledger_rock", 152, 62, MINOR, 80, **band(arp0=-24.5, lead=-17.5))
    T1, T2, C = "Dm Bb F C Dm Bb Gm A", "Gm C F Bb Gm A Dm Dm", "Dm Gm C F Bb Gm A A"
    ar, cp = (WAVE, "neon", 62, 1, .4), ("X-.X-.X-X-.X-.X-", 57, 1)
    rf = "0-xx0-xx0-xx0-0-"
    s.sec(8, C, FOUR, EIGHT, "synth", seq=[ar], chip=cp, impact=True, fill="snr", br=(.5, 1.2), mel=[("8*:4 r:12|r:16|9*:4 r:12|r:16|10*:4 r:12|r:16|12*:4 r:12|16*:8 14+*:8", "solo", 0, .8)])
    s.sec(8, C, RKD, ROLL, "pick", gtr=rf, chip=cp, mel=[(LR_A, "solo", -1, 1)], impact=True)
    s.sec(8, C, RKD, ROLL, "pick", gtr=rf, chip=cp, pad=("organ", 57, .8), mel=[(LR_A, "solo", -1, 1, "h"), (LR_A, "lead8", 0, .6)], fill="bigtom")
    s.sec(8, T1, RK2, GAL, "pick", gtr="0-----0-0-----0-", seq=[ar], pad=("choir", 57, 1), mel=[(THEME, "solo", 0, 1, "h"), (THEME, "brass", -1, .8)], impact=True)
    s.sec(8, T2, RK2, GAL, "pick", gtr="0-----0-0-----0-", seq=[ar], pad=("choir", 57, 1), mel=[(THEME2, "solo", 0, 1, "h"), (THEME2, "brass", -1, .8)], fill="bigtom")
    s.sec(8, "Dm Dm Bb Bb Gm Gm A A", RKH, "0-----0---0-----", "reese", gtr="0---------------", pad=("organ", 57, 1), seq=[("0-1-2-3-4-3-2-1-", "glass", 62, 1, .4)], mel=[("8:6 10:2 12:8|15:8 12:8|13:6 12:2 10:8|8:8 10:8|11:6 13:2 15:8|13:8 11:8|12:16|14+:16", "choir", 0, 1)], fill="", impact=True)
    s.sec(8, "Bb Bb C C Dm Dm A A", FOUR, EIGHT, "acid", gtr="x.xxx.xxx.xxx.xx", seq=[ar, ("0214320143210421", "pluck", 74, .9, .6)], chip=("xxxxxxxxxxxxxxxx", 57, .8), br=(.35, 1.3), fill="snr2", riser=4, crash=False, stop=2)
    s.sec(8, C, RKD, ROLL, "pick", tr=2, gtr=rf, chip=cp, mel=[(LR_A, "solo", -1, 1, "h"), (LR_A, "lead8", 0, .7)], impact=True, fill="bigtom")
    s.sec(8, T1, RKD, GAL, "pick", tr=2, gtr="0-----0-0-----0-", seq=[ar], pad=("choir", 57, 1), mel=[(THEME, "solo", 0, 1, "h"), (THEME, "brass", 0, .9)], impact=True, fill="tom")
    s.sec(8, T2, RKD, GAL, "pick", tr=2, gtr="0-----0-0-----0-", seq=[ar], pad=("choir", 57, 1), mel=[(THEME2, "solo", 0, 1, "h"), (THEME2, "brass", 0, .9)], impact=True, fill="bigtom")
    return s


XR_A = ("8:1 r:1 8:1 8:1 11:2 10:2 8:4 5:4|8:1 r:1 8:1 8:1 12:2 12-:2 11:2 10:2 8:4|10:3 12:3 14:2 12:4 10:4|11:3 13+:3 15:2 13+:4 11:4|"
        "15*:4 14:2 12:2 10:4 12:4|8:2 10:2 11:2 12-:2 12:4 r:4|13:3 12:3 10:2 13:4 15:4|14+:4 12:4 9v:8")
XR_B = "15:6 13:2 11:8|13:3 11:3 8:2 11:8|12:6 10:2 8:8|10:3 12:3 15^:10|13:6 11:2 9-:8|11:4 13:4 16-:8|16:6 14+:2 12:8|12*:8 14+:4 16:4"


def boss_mini_rock():
    """somebody wants to speak to the manager, loudly. 156 BPM"""
    s = Song("boss_mini_rock", 156, 64, MINOR, 64, **dict(band(gtr=-18), room=1.2, wet=.17))
    A, B = "Em Em G A Em Em C B", "Am Am Em Em F F B B"
    rf = "x.x.0-x.x.3-x.2-"
    s.sec(8, "Em Em Em Em Em Em C B", RK, EIGHT, "pick", gtr=rf, impact=True, fill="bigtom", mel=[("r:16|r:8 8:2 10:2 12-:2 11:2|r:16|r:8 15:2 14:2 12:4|r:16|r:8 8:2 10:2 12-:2 11:2|13*:8 15^:8|14+*:8 12v:8", "solo", 0, .9)])
    s.sec(8, A, RKD, EIGHT, "pick", gtr="0-x.0-x.0-x.x.x.", mel=[(XR_A, "solo", 0, 1)], impact=True)
    s.sec(8, A, RKD, ROLL, "pick", gtr="0-x.0-x.0-x.x.x.", stab=("X-....X-........", "brass", 55, 1), mel=[(XR_A, "solo", 0, 1, "h"), (XR_A, "sync", 0, .7)], fill="bigtom")
    s.sec(8, B, RK2, GAL, "pick", gtr="0-----0-0-----0-", pad=("organ", 55, 1), seq=[(ZIG, "neon", 64, 1, .4)], mel=[(XR_B, "solo", 0, 1, "h")], impact=True, fill="tom")
    s.sec(8, "Em Em F F Em Em B B", RKH + " cow:X...X...X...X...", "0..0..0.0..0..0.", "growl", gtr="0--0--x.2-0-x.x.", mel=[("8:1 r:2 8:1 r:2 8:2 r:8|r:16|9-:1 r:2 9-:1 r:2 9-:2 r:8|r:16|8:1 r:2 8:1 r:2 8:2 r:8|r:8 10:2 11:2 12:4|14+:4 12:4 9:8|12*:16", "brass", 0, 1)], fill="snr2", stop=2)
    s.sec(8, A, RKD, ROLL, "pick", gtr="0-x.0-x.0-x.x.x.", pad=("organ", 55, .8), mel=[(ER_S.replace("16:3 14:3 11:2 9:4 11:4", "15:3 13+:3 11:2 8:4 11:4").replace("18:4 16:4 14v:8", "16:4 14+:4 12v:8"), "solo", -1, 1)], impact=True, fill="bigtom")
    s.sec(8, B, RKD, GAL, "pick", tr=2, gtr="0-----0-0-----0-", pad=("choir", 55, 1), seq=[(ZIG, "neon", 64, 1, .4)], mel=[(XR_B, "solo", 0, 1, "h"), (XR_B, "brass", -1, .9)], impact=True, fill="bigtom")
    s.sec(8, A, RKD, ROLL, "pick", gtr=rf, stab=("X-....X-........", "brass", 55, 1), mel=[(XR_A, "solo", 0, 1, "h"), (XR_A, "sync", 0, .8)], impact=True, fill="tom")
    return s


# ---- stings: the fanfare once, then a pad that loops (loop_offset is written into the .import file)
def sting(name, bpm, scale, play, bars, bed_ch, bed_mel):
    a = Song(name, bpm, 62, scale, bars + 5, room=2.0, wet=.35, want=dict(kick=-19, snare=-22, lead=-17))
    play(a)
    a.sec(5, "D5", fill="", crash=False)
    x = master(a.render(), -16)
    n = x.shape[1]
    x *= np.interp(np.arange(n), [0, .8 * n, .97 * n, n], [1, 1, 0, 0])
    b = Song(name + "_bed", 100, 62, scale, 16, room=3.5, wet=.8, echo=.45, dip=0, want=dict(pad=-20, arp0=-24, lead=-22, bass=-24, chip=-33))
    for _ in range(2): b.sec(8, bed_ch, "", "0---------------", "dark", seq=[("0-..2-..1-..3-..", "glass", 62, 1, .5)], chip=("X-....X-....X-..", 57, 1), pad=("air", 53, 1), mel=[(bed_mel, "whistle", 0, .8)], fill="", crash=False)
    y = master(b.render(), -23)
    m = y.shape[1]
    return np.concatenate([y[:, (np.arange(n) - n) % m] * np.interp(np.arange(n), [0, .35 * n, .65 * n, n], [0, 0, 1, 1]) + x, y], 1), n / SR


def win():
    def play(s):
        s.sec(2, "Bb C", BRK2, GAL, seq=[(WAVE, "neon", 62, 1, .4)], chip=("X-.X-.X-X-.X-.X-", 57, 1), mel=[("6-:3 8:3 10-^:6 9:2 10-:2|11:6 9:2 11:4 14-^:4", "brass", 0, 1, "h")], impact=True, fill="")
        s.sec(2, "Bb C", EURO, GAL, seq=[(WAVE, "neon", 62, 1, .4)], chip=("X-.X-.X-X-.X-.X-", 57, 1), mel=[("10-:2 12:2 13-:4 12:2 10-:2 8:4|11:2 12:2 14-:4 16*:4 14-:4", "brass", 0, 1, "h")], fill="retrig")
        s.sec(2, "D D", "kick:X............... snare:X...............", "0-------0-------", seq=[(WAVE, "neon", 62, 1, .4)], pad=("choir", 57, 1), mel=[("12:3 10:3 15^:10|15v:12 r:4", "brass", 0, 1, "h")], impact=True, fill="")
    return sting("win", 150, MAJOR, play, 6, "D D Gmaj7 Gmaj7 Bm7 Bm7 Asus4 A", "1:4 5:4 8:8|r:16|7:4 6:4 4:8|r:16|6:4 8:4 10:8|r:16|9:8 8:8|7:12 r:4")


def lose():
    def play(s):
        s.sec(2, "Dm Bb", "deep:X.......X..x.... indsn:........x.......", "0-------0-------", "reese", chip=("X---..X---..X---", 53, 1), gtr="0---------------", mel=[("8:3 5:3 1v:10|10:3 9:3 8:2 6v:8", "brass", -1, 1, "o")], impact=True, fill="")
        s.sec(2, "Gm Dm", "deep:X............... indsn:X...............", "0---------------", "reese", pad=("choir", 53, 1), gtr="0---------------", mel=[("6:3 5:3 4:2 2:8|1v:14 r:2", "brass", -1, 1, "o")], impact=True, fill="", crash=False)
    return sting("lose", 112, MINOR, play, 4, "Dm9 Dm9 Bbmaj7 Bbmaj7 Gm9 Gm9 Asus4 A", "r:16|8:4 5:4 1:8|r:16|10:4 8:4 6:8|r:16|6:4 5:4 4:8|r:16|2:8 r:8")


TRACKS = dict(title=title, base=base, map=map_, earth=earth, moon=moon, mars=mars, ledger=ledger, boss_mini=boss_mini, boss_earth=boss_earth, boss_moon=boss_moon, boss_mars=boss_mars, boss_ledger=boss_ledger, win=win, lose=lose,
              intro=intro, tale=tale, ending=ending, lost=lost, nofix=nofix, queue=queue, sunset=sunset, haven=haven, beta=beta,
              earth_rock=earth_rock, moon_rock=moon_rock, mars_rock=mars_rock, ledger_rock=ledger_rock, boss_mini_rock=boss_mini_rock)


# Tracks for fights are three files that play in step (core/sfx.gd): <name> = drums, bass and chords, _tune = melody and arpeggios, _heat = extra drive for overtime.
TUNE = {"lead", "lead2", "harm", "arp0", "arp1", "arp2"}
SPLIT = ["earth", "moon", "mars", "ledger", "lost", "nofix", "queue", "sunset", "haven", "beta", "boss_mini", "boss_earth", "boss_moon", "boss_mars", "boss_ledger",
         "earth_rock", "moon_rock", "mars_rock", "ledger_rock", "boss_mini_rock"]


def heat(song):
    """the same chords again, with open hats, claps and a fast high arpeggio"""
    h = Song(song.name, song.bpm, song.key, song.scale, song.bars, song.swing, fit=song.cfg.get("rock"), room=1.2, wet=.3, want=dict(arp0=-22, arp1=-26, hats=-25, snare=-24, perc=-25))
    for i, (bars, ch, tr, stop, dyn) in enumerate(song.log):
        h.sec(bars, ch, "ohat:..X...X...X...X. ride:x.x.x.x.x.x.x.x. clap:....X.......X...", "", tr=tr, stop=stop, fill="", crash=False,
              seq=[("0123432101234321", "neon", 75, 1, .5), ("0.2.1.3.0.2.1.3.", "pluck", 63, 1, -.4)])
    return h


def split(name):
    song = TRACKS[name]()
    raw = lufs(copy.deepcopy(song).render())
    out = []
    for part in ("base", "tune"):
        y = copy.deepcopy(song).render(part)
        y = master(y, song.level + lufs(y) - raw)
        write(name + ("" if part == "base" else "_tune"), y)
        out.append("%s %.1f" % (part, lufs(y)))
        both = y if part == "base" else both + y
    y = master(heat(song).render(), song.level - 7)
    write(name + "_heat", y)
    return "%-12s %6.1f s  %s  together %.1f LUFS (want %.1f)  heat %.1f, samples %d, off-chord %d of %d: %s" % (name, y.shape[1] / SR, ", ".join(out), lufs(both), song.level, lufs(y), y.shape[1], sum(int(b.split(":")[1]) for b in song.bad), song.total, "; ".join(song.bad[:12]))


def make(name):
    if name in SPLIT: return split(name)
    r = TRACKS[name]()
    if isinstance(r, tuple):
        x, off = r
        imp, info = os.path.join(OUT, name + ".ogg.import"), "loop_offset %.4f" % off
        if os.path.exists(imp):
            txt = open(imp).read()
            open(imp, "w").write(re.sub(r"loop_offset=.*", "loop_offset=%.6f" % off, re.sub(r"loop=.*", "loop=true", txt)))
        else: info += " (import once with Godot, then run this script again for %s)" % name
    else:
        x = master(r.render(), r.level)
        info = "off-chord %d of %d rows: %s" % (sum(int(b.split(":")[1]) for b in r.bad), r.total, "; ".join(r.bad[:14]))
    write(name, x)
    return "%-12s %6.1f s  peak %5.1f dB  %6.1f LUFS  %s" % (name, x.shape[1] / SR, 20 * np.log10(np.abs(x).max()), lufs(x), info)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool(int(os.environ.get("JOBS", 5)), maxtasksperchild=1) as p:
        for line in p.imap_unordered(make, sys.argv[1:] or list(TRACKS), 1): print(line, flush=True)
