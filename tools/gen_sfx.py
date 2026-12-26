#!/usr/bin/env python3
"""Synthesises every sound effect into audio/. numpy only. Run: python3 tools/gen_sfx.py [name ...]
Each sound is a function that returns mono or stereo; LEVEL holds its loudness (loudest 50 ms, K-weighted dBFS)."""
import os, struct, sys, zlib
import numpy as np

SR = 44100
TAU = 2 * np.pi
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
SFX, LEVEL = {}, {}
rng = np.random.default_rng(1)


def sfx(level, name=None):
    def d(f):
        n = name or f.__name__
        SFX[n], LEVEL[n] = f, level
        return f
    return d


# ---------------------------------------------------------------- building blocks
def T(d): return np.arange(int(d * SR)) / SR
def st(l, r=None): return np.stack([l, l if r is None else r])
def mono(x): return x if x.ndim == 1 else x.mean(0)


def fade(x, a=.001, r=.01):
    x = np.array(x, float)
    n = x.shape[-1]
    i, o = min(n // 2, max(1, int(a * SR))), min(n // 2, max(2, int(r * SR)))
    x[..., :i] *= .5 - .5 * np.cos(np.pi * np.arange(i) / i)
    x[..., -o:] *= .5 + .5 * np.cos(np.pi * np.arange(1, o + 1) / o)
    return x


def mix(dur, *layers):
    """layers: (start seconds, gain, signal[, pan -1..1])"""
    y = np.zeros((2, int(dur * SR)))
    for l in layers:
        s, g, x = l[:3]
        p = l[3] if len(l) > 3 else 0
        x = st(x) if x.ndim == 1 else x
        i = int(s * SR)
        n = min(x.shape[1], y.shape[1] - i)
        if n > 0: y[:, i:i + n] += x[:, :n] * g * np.array([[min(1, 1 - p)], [min(1, 1 + p)]])
    return y


def filt(x, lo=0, hi=0, order=2, circular=False):
    n = x.shape[-1]
    m = n if circular else n + 4096
    f = np.fft.rfftfreq(m, 1 / SR)
    g = np.ones(len(f))
    if hi: g = g / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo: g = g * (f / lo) ** order / np.sqrt(1 + (f / lo) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, m) * g, m)[..., :n]


def noise(d, lo=20, hi=16000, order=2):
    x = filt(rng.standard_normal(int(d * SR)), lo, hi, order)
    return x / (np.abs(x).max() + 1e-9)


def tvf(x, lo, hi, q=0.0, N=512):
    """time-varying band-pass: lo and hi are functions of time in seconds; q adds a resonant peak at hi"""
    n = len(x)
    H, w = N // 4, np.hanning(N + 1)[:N]
    x = np.concatenate([np.zeros(N), x, np.zeros(N * 2)])
    k = (len(x) - N) // H
    idx = np.arange(N)[None] + H * np.arange(k)[:, None]
    t = (np.arange(k) * H - N / 2) / SR
    t = np.clip(t, 0, None)[:, None]
    f = np.fft.rfftfreq(N, 1 / SR)[None]
    h, l = np.broadcast_to(hi(t), t.shape), np.broadcast_to(lo(t), t.shape)
    g = 1 / np.sqrt(1 + (f / h) ** 6) * (1 - 1 / np.sqrt(1 + (f / l) ** 6))
    if q: g = g + q * np.exp(-((f - h) / (h * .18 + 60)) ** 2)
    fr = np.fft.irfft(np.fft.rfft(x[idx] * w, axis=1) * g, N, axis=1) * w
    y = np.zeros(len(x))
    for j in range(4):  # frames j, j+4, ... do not overlap
        s = fr[j::4]
        y[j * H:j * H + s.size] += s.ravel()
    return y[N:N + n] / 1.5


def sine(f, t, ph=0.0):
    """f may be a curve"""
    return np.sin(TAU * np.cumsum(np.broadcast_to(f, t.shape)) / SR + ph)


def osc(f, t, kind="saw", cut=8000.0, ph=0.0):
    """additive, band limited oscillator through a gentle low-pass; f and cut may be curves"""
    f = np.broadcast_to(np.asarray(f, float), t.shape)
    phase = np.cumsum(f) / SR + ph
    z = np.exp(1j * TAU * phase)
    p, x = np.ones_like(z), np.zeros(len(t))
    for k in range(1, max(2, min(48, int(15000 / f.min())) + 1)):
        p = p * z
        a = 1 / k if kind == "saw" else (k % 2) * 1.2 / k if kind == "square" else (k % 2) * (1 - 2 * (k // 2 % 2)) * 1.6 / k ** 2 if kind == "tri" else 1.4 * np.sin(np.pi * k * .2) / k
        if a: x += a * (k * f < 16000) / (1 + (k * f / cut) ** 4) ** .5 * p.imag
    return x


def verb(x, d=1.0, wet=.25, lo=250, hi=6000, pre=.008, tail=None):
    x = st(x) if x.ndim == 1 else x
    t = T(d)
    n = x.shape[1] + (len(t) if tail is None else int(tail * SR))
    ir = np.stack([filt(rng.standard_normal(len(t)), lo, hi) * 10 ** (-3 * t / d) * np.clip((t - pre) * 300, 0, 1) for _ in "LR"])
    ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
    m = x.shape[1] + len(t)
    w = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:, :n]
    y = np.zeros((2, n))
    y[:, :x.shape[1]] = x
    return y + wet * w


def echo(x, d, g, k=4, extra=.6):
    x = st(x) if x.ndim == 1 else x
    y = np.concatenate([x, np.zeros((2, int(extra * SR)))], 1)
    out = y.copy()
    for i in range(1, k):
        s = int(d * i * SR)
        if s < y.shape[1]: out[:, s:] += y[:, :y.shape[1] - s] * g ** i * np.array([[1.3 if i % 2 else .6], [.6 if i % 2 else 1.3]])
    return out


def ping(f, d, dec, amps=(1, .5, .3, .15), ratios=(1, 2.76, 5.4, 8.93)):
    t = T(d)
    return fade(sum(a * np.sin(TAU * f * r * t + i) * np.exp(-t * dec * (1 + i * .8)) for i, (a, r) in enumerate(zip(amps, ratios)) if f * r < 15000), .0008, .02)


def bell(f, d, dec=6.0, idx=1.6, ratio=2.0):
    t = T(d)
    return fade(np.sin(TAU * f * t + idx * np.exp(-t * dec * 2) * np.sin(TAU * ratio * f * t)) * np.exp(-t * dec), .001, .03)


def crush(x, step, bits=5):
    """sample and hold for the digital glitches, then smoothed"""
    y = np.repeat(x[::step], step)[:len(x)]
    q = 2 ** bits
    return filt(np.round(y * q) / q, 0, 9000)


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- explosions
def boom(dur, sub=(150, 38), punch=1.0, top=7000, fall=5.0, debris=20, crack=1.0, pitch_t=18, sub_dec=6.0, metal=.3, wet=.3, drive=2.2, second=None):
    t = T(dur)
    n = len(t)
    # transient: a clipped click and a very short full-band burst
    c = np.tanh(6 * noise(.05, 900, 15000) * np.exp(-T(.05) * 110))
    # sub drop: this is the punch in the chest
    s = np.tanh(1.8 * sine(sub[1] + (sub[0] - sub[1]) * np.exp(-t * pitch_t), t) * np.exp(-t * sub_dec) * np.clip(t * 800, 0, 1))
    s2 = sine(1.9 * (sub[1] + (sub[0] * 1.6 - sub[1]) * np.exp(-t * pitch_t * 1.6)), t) * np.exp(-t * sub_dec * 2.2)
    # fire: noise whose top closes, saturated so that it growls; decorrelated left and right
    rum = 1 + .45 * np.interp(t, np.arange(0, dur + .06, .03), rng.uniform(-1, 1, len(np.arange(0, dur + .06, .03))))
    fire = []
    for _ in "LR":
        x = tvf(rng.standard_normal(n), lambda u: 45 + 0 * u, lambda u: 170 + top * np.exp(-u * fall * 1.7))
        fire.append(np.tanh(drive * x * np.exp(-t * fall) * rum * np.clip(t * 400, 0, 1)))
    fire = np.stack(fire)
    fire = .65 * fire + .35 * fire.mean(0)
    layers = [(0, .75 * crack, c), (0, 1.15 * punch, s), (0, .4 * punch, s2), (.002, 1.0, fire)]
    # debris: grains get sparser, small pieces of hull ring
    for i in range(debris):
        at = min(dur * .8, .05 + rng.exponential(dur * .2))
        d = rng.uniform(.015, .06)
        g = rng.uniform(.08, .3) * np.exp(-at * 1.6 / dur)
        if rng.random() < metal: x = ping(rng.uniform(700, 3200), .16, rng.uniform(18, 40)) * .5
        else: x = noise(d, rng.uniform(300, 1500), rng.uniform(2500, 7000)) * np.exp(-T(d) * 90)
        layers.append((at, g, x, rng.uniform(-.8, .8)))
    for a in second or []: layers.append(a)
    return fade(verb(mix(dur, *layers), min(2.2, dur), wet, 120, 4000, tail=0), .0003, dur * .3)


@sfx(-15)
def boom_small():
    return boom(.42, (240, 62), .8, 8000, 11, 7, .9, 30, 13, .4, .15)


@sfx(-12.5)
def boom_mid():
    return boom(.8, (190, 48), 1.0, 7500, 6.5, 16, 1, 22, 8, .35, .25)


@sfx(-10.5)
def boom_big():
    return boom(1.5, (160, 38), 1.15, 7000, 3.6, 34, 1.1, 15, 4.6, .35, .35, 2.6,
                [(.09, .55, boom(.7, (130, 45), .8, 5000, 7, 5, .7)), (.21, .35, boom(.6, (170, 50), .7, 6000, 8, 5, .6), .4)])


@sfx(-8.5)
def boom_huge():
    t = T(3.0)
    # a digital shriek falls apart above the blast, and a slow sub wave rolls after it
    wire = crush(osc(1800 * np.exp(-T(1.2) * 3.2) + 60, T(1.2), "saw", 5000) * np.exp(-T(1.2) * 2.5), 9, 4)
    roll = sine(30 + 34 * np.exp(-t * 1.2), t) * np.clip(t * 6, 0, 1) * np.exp(-t * 1.25)
    sec = [(.13, .75, boom(1.1, (150, 40), 1, 6500, 5, 10, 1), -.35), (.31, .7, boom(1.2, (120, 36), 1, 5500, 4.5, 10, .9), .4),
           (.62, .5, boom(1.4, (110, 33), 1, 4500, 4, 14, .7), -.2), (1.0, .3, boom(1.3, (100, 32), .9, 3500, 4, 12, .5), .25),
           (0, .16, st(wire, np.roll(wire, 400))), (0, .8, roll)]
    x = boom(3.0, (190, 30), 1.4, 9000, 1.75, 80, 1.5, 8, 2.0, .4, .5, 3.2, sec)
    return fade(np.tanh(x * .55), .0003, .9)


@sfx(-12)
def boom_ground():
    dirt = [(rng.uniform(.08, .7), rng.uniform(.1, .28), noise(.05, 200, 1600) * np.exp(-T(.05) * 70), rng.uniform(-.8, .8)) for _ in range(26)]
    return boom(1.1, (120, 34), 1.35, 2600, 5.0, 8, .6, 14, 6, .1, .25, 2.4, dirt)


@sfx(-12)
def part_break():
    t = T(.7)
    wr = sum(ping(f, .9, d) for f, d in ((310, 7), (467, 8), (742, 9), (1190, 13)))
    rip = tvf(rng.standard_normal(len(t)), lambda u: 500 + 0 * u, lambda u: 6500 * np.exp(-u * 4) + 700, .8) * np.exp(-t * 6)
    zap = crush(osc(1400 * np.exp(-T(.35) * 7) + 120, T(.35), "square", 5000) * np.exp(-T(.35) * 8), 11, 4)
    return mix(1.1, (0, .9, boom(1.0, (200, 45), 1, 7000, 6.5, 14, 1.2, 22, 7, .8)), (.0, .28, wr, .2), (.02, .55, rip, -.2), (.05, .3, zap, .3))


# ---------------------------------------------------------------- player weapons: short, soft on top, each with its own register
@sfx(-23.5)
def shot_pulse():
    t = T(.1)
    f = 480 + 900 * np.exp(-t * 38)
    x = osc(f, t, "tri", 5000) + .35 * osc(f * 1.007, t, "square", 2600)
    return fade(filt(x * np.exp(-t * 34) + .5 * sine(110 + 160 * np.exp(-t * 60), t) * np.exp(-t * 45), 0, 5200), .0015, .03)


@sfx(-23.5)
def shot_vulcan():
    t = T(.08)
    x = noise(.08, 350, 3800) * np.exp(-t * 70) * 1.5 + np.tanh(2 * sine(78 + 210 * np.exp(-t * 90), t) * np.exp(-t * 42)) + .16 * ping(1450, .08, 60)
    return fade(filt(x, 0, 5500), .0006, .02)


@sfx(-23)
def shot_spread():
    out = []
    for i, (m, p) in enumerate(((1, 0), (1.26, -.6), (.8, .6))):
        t = T(.11)
        out.append((i * .009, .7, fade(osc(m * (330 + 520 * np.exp(-t * 32)), t, "pulse", 2800) * np.exp(-t * 30), .002, .03), p))
    t = T(.1)
    return mix(.13, *out, (0, .5, fade(noise(.1, 300, 2200) * np.exp(-t * 50), .001, .02)))


@sfx(-24.5)
def shot_laser():
    t = T(.13)
    f = 700 + 1500 * np.exp(-t * 20)
    x = np.sin(TAU * np.cumsum(f) / SR + 1.1 * np.exp(-t * 25) * sine(f * 1.5, t))
    y = np.sin(TAU * np.cumsum(f * 1.012) / SR + 1.1 * np.exp(-t * 25) * sine(f * 1.506, t))
    return fade(filt(st(x, y) * np.exp(-t * 24), 0, 5500), .002, .04)


@sfx(-22)
def shot_plasma():
    t = T(.2)
    f = 95 + 330 * np.exp(-t * 15)
    x = np.sin(TAU * np.cumsum(f) / SR + (2.2 * np.exp(-t * 14) + .3) * sine(f * .5, t)) * np.exp(-t * 14)
    b = .35 * sine(700 + 260 * np.sin(TAU * 31 * t), t) * np.exp(-t * 26)
    return fade(mix(.2, (0, 1, x), (0, 1, b, .3), (0, .3, noise(.2, 200, 1500) * np.exp(-t * 22), -.3)), .003, .05)


@sfx(-20.5)
def shot_missile():
    t = T(.5)
    j = tvf(rng.standard_normal(len(t)), lambda u: 220 + 500 * u, lambda u: 700 + 3300 * np.clip(u * 9, 0, 1) * np.exp(-u * 4), .7)
    j *= np.clip(t * 22, 0, 1) * np.exp(-t * 6.5)
    k = np.tanh(2 * sine(55 + 130 * np.exp(-t * 45), t) * np.exp(-t * 17))
    return fade(mix(.5, (0, 1.3, j, -.15), (.01, .9, np.roll(j, 500), .3), (0, .8, k), (.0, .15, ping(820, .2, 30))), .002, .12)


@sfx(-22.5)
def shot_wave():
    t = T(.24)
    f = 210 + 320 * np.sin(np.pi * np.clip(t / .2, 0, 1)) ** 2
    e = np.exp(-t * 11) * np.clip(t * 120, 0, 1)
    return fade(st(osc(f, t, "saw", 1400 * np.exp(-t * 6) + 300), osc(f * 1.015, t, "saw", 1400 * np.exp(-t * 6) + 300, .2)) * e, .004, .06)


@sfx(-18)
def shot_rail():
    t = T(.6)
    crack = np.tanh(4 * noise(.6, 500, 8000) * np.exp(-t * 90))
    zing = sum(sine(f * (1 + .5 * np.exp(-t * 40)), t) * np.exp(-t * d) * a for f, d, a in ((1180, 11, .4), (1770, 14, .22), (2655, 19, .1)))
    s = np.tanh(2 * sine(50 + 260 * np.exp(-t * 40), t) * np.exp(-t * 13))
    air = tvf(rng.standard_normal(len(t)), lambda u: 400 + 0 * u, lambda u: 5000 * np.exp(-u * 9) + 400) * np.exp(-t * 9)
    return fade(verb(mix(.6, (0, .8, crack), (0, .5, zing, .3), (0, 1, s), (0, .7, air, -.3)), .5, .2, tail=0), .0004, .15)


@sfx(-22)
def shot_lightning():
    t = T(.2)
    lr = []
    for _ in "LR":
        gate = np.repeat(rng.random(40) ** 2.2, len(t) // 40 + 1)[:len(t)]
        lr.append(filt(tvf(rng.standard_normal(len(t)), lambda u: 500 + 0 * u, lambda u: 3200 + 2500 * np.exp(-u * 20)) * filt(gate, 0, 700), 0, 6000))
    hum = osc(98 + 0 * t, t, "square", 1500) * (.6 + .4 * np.sign(np.sin(TAU * 61 * t)))
    return fade((np.stack(lr) * 1.5 + .28 * filt(hum, 0, 2500)) * np.exp(-t * 13), .001, .05)


@sfx(-20)
def shot_mine():
    t = T(.12)
    clunk = np.tanh(2 * sine(90 + 140 * np.exp(-t * 60), t) * np.exp(-t * 28)) + .3 * noise(.12, 500, 3000) * np.exp(-t * 90)
    return mix(.34, (0, 1, fade(clunk, .001, .02)), (.1, .3, bell(988, .1, 20), -.3), (.18, .3, bell(1319, .14, 18), .3))


@sfx(-23.5)
def shot_flame():
    t = T(.26)
    lr = [tvf(rng.standard_normal(len(t)), lambda u: 110 + 0 * u, lambda u: 500 + 1500 * np.exp(-((u - .06) / .07) ** 2)) for _ in "LR"]
    e = np.sin(np.pi * np.clip(t / .26, 0, 1) ** .55) ** 1.4
    return fade(np.tanh(2 * np.stack(lr)) * e + .25 * sine(75 + 12 * np.sin(TAU * 17 * t), t) * e, .01, .08)


@sfx(-21.5)
def shot_scatter():
    """a shotgun full of coins"""
    t = T(.24)
    b = np.tanh(2.4 * noise(.24, 250, 4200) * np.exp(-t * 34)) + np.tanh(2 * sine(88 + 190 * np.exp(-t * 60), t) * np.exp(-t * 34))
    c = [(rng.uniform(.004, .11), rng.uniform(.14, .28), ping(rng.uniform(2300, 4300), .1, 42, (1, .4), (1, 1.52)), rng.uniform(-.7, .7)) for _ in range(9)]
    return fade(filt(mix(.24, (0, 1, b), *c), 0, 7000), .0008, .05)


@sfx(-22.5)
def shot_ion():
    """a ring of charge: hollow, wobbling, falls a fifth"""
    t = T(.3)
    f = 360 * 2 ** (-.58 * np.clip(t / .16, 0, 1))
    lr = [np.sin(TAU * np.cumsum(f * d) / SR + 1.7 * np.sin(TAU * np.cumsum(f * 2.02) / SR) * np.exp(-t * 10)) * (1 - .45 * np.sin(TAU * 38 * t + p)) for d, p in ((.994, 0), (1.006, np.pi))]
    return fade(filt(np.stack(lr) * np.exp(-t * 12) + .25 * noise(.3, 900, 3500) * np.exp(-t * 40), 0, 4500), .004, .08)


@sfx(-23)
def shot_twinwire():
    """two bolts, left and right, that beat against each other"""
    t = T(.17)
    a, b = (osc(m * (260 + 420 * np.exp(-t * 26)), t, "tri", 4000) * (.6 + .4 * np.sin(TAU * 46 * t + p)) for m, p in ((1, 0), (1.19, np.pi)))
    return fade(mix(.18, (0, .8, a * np.exp(-t * 20), -.7), (.012, .8, b * np.exp(-t * 20), .7), (0, .16, noise(.17, 1200, 4500) * np.exp(-t * 45))), .002, .04)


@sfx(-20)
def shot_autocannon():
    """a tank gun: a thump and the breech falling shut"""
    t = T(.34)
    x = np.tanh(2.8 * sine(52 + 180 * np.exp(-t * 42), t) * np.exp(-t * 15)) + .75 * np.tanh(3 * noise(.34, 180, 3000) * np.exp(-t * 32))
    return fade(mix(.34, (0, 1, x), (.1, .16, ping(560, .14, 34, (1, .6, .3), (1, 1.63, 2.7)), .25), (.1, .2, noise(.05, 700, 3500) * np.exp(-T(.05) * 90), .25)), .0006, .1)


@sfx(-24.5)
def shot_stapler():
    """ka-chunk"""
    k = lambda f, d: fade(1.0 * ping(f, d, 60, (1, .6), (1, 1.72)) + .5 * noise(d, 900, 4800) * np.exp(-T(d) * 140) + .45 * sine(120 + 120 * np.exp(-T(d) * 90), T(d)) * np.exp(-T(d) * 70), .0008, .01)
    return filt(mix(.09, (0, .6, k(1480, .04)), (.026, 1, k(1060, .06))), 0, 6000)


# ---- missile rack: every family leaves the rail in its own way
def jet(d, lo, top, rise, fall, hiss=.7):
    t = T(d)
    return tvf(rng.standard_normal(len(t)), lambda u: lo + 0 * u, lambda u: lo * 2 + top * np.clip(u * rise, 0, 1) * np.exp(-u * fall), hiss) * np.clip(t * rise * 2, 0, 1) * np.exp(-t * fall * 1.5)


@sfx(-20)
def ms_rocket():
    """unguided: a drainpipe with a firework in it"""
    t = T(.6)
    k = np.tanh(2.6 * sine(48 + 150 * np.exp(-t * 38), t) * np.exp(-t * 14))
    pipe = osc(118 * (1 + .25 * np.exp(-t * 12)), t, "saw", 900) * np.exp(-t * 11)
    return fade(mix(.6, (0, 1, k), (0, 1.2, jet(.6, 150, 2300, 14, 4.4), -.2), (.008, 1.0, jet(.6, 170, 2000, 14, 4.6), .2), (0, .3, pipe)), .002, .15)


@sfx(-20.5)
def ms_seeker():
    """guided: two chirps, then it goes"""
    c = lambda f: fade(osc(f * (1 + .25 * T(.045) / .045), T(.045), "tri", 5000), .002, .01)
    t = T(.5)
    whine = sine(500 * 2 ** (1.3 * np.clip(t / .35, 0, 1)), t) * np.exp(-t * 7) * np.clip(t * 25, 0, 1)
    return fade(mix(.58, (0, .3, c(1150), -.3), (.055, .3, c(1540), .3), (.05, 1.2, jet(.5, 350, 3600, 16, 4.5)), (.05, .16, whine), (.05, .6, np.tanh(2 * sine(65 + 130 * np.exp(-t * 45), t) * np.exp(-t * 20)))), .002, .14)


@sfx(-20.5)
def ms_swarm():
    """six small ones, one after the other"""
    l = []
    for i in range(6):
        d = .2
        u = T(d)
        l.append((i * .042, .8 - .05 * i, fade(jet(d, 500, 3200, 30, 9) + .22 * osc((620 + 90 * i) * (1 + .5 * np.exp(-u * 20)), u, "tri", 4000) * np.exp(-u * 18), .002, .05), (-1) ** i * .65))
    return fade(mix(.44, *l), .002, .08)


@sfx(-20)
def ms_emp():
    """a capacitor whistles up and lets go"""
    t = T(.6)
    f = 240 * 2 ** (2.1 * np.clip(t / .22, 0, 1) ** 1.5) * np.where(t > .22, np.exp(-(t - .22) * 5), 1)
    x = np.sin(TAU * np.cumsum(f) / SR + 1.5 * np.sin(TAU * 57 * t)) * np.clip(t * 12, 0, 1) * np.where(t > .22, np.exp(-(t - .22) * 9), 1)
    z = crush(noise(.3, 700, 6000), 7, 4) * np.repeat(rng.random(30) ** 2, int(.3 * SR) // 30 + 1)[:int(.3 * SR)] * np.exp(-T(.3) * 9)
    return fade(mix(.62, (0, .5, st(x, np.roll(x, 130))), (.2, .7, z), (.2, .8, jet(.4, 250, 2400, 20, 6)), (.2, .8, np.tanh(2 * sine(50 + 140 * np.exp(-T(.3) * 40), T(.3)) * np.exp(-T(.3) * 16)))), .002, .14)


@sfx(-17)
def ms_torp():
    """capital class: the clamps let go, then something very heavy wakes up"""
    t = T(1.3)
    clamp = lambda f: ping(f, .25, 20, (1, .7, .4), (1, 1.61, 2.7)) * .4 + np.tanh(2.5 * sine(60 + 120 * np.exp(-T(.25) * 50), T(.25)) * np.exp(-T(.25) * 20))
    r = np.stack([osc(f * (1 + .5 * np.clip(t / .8, 0, 1)), t, "saw", 260 + 900 * np.clip(t * 3, 0, 1) * np.exp(-t * 2)) for f in (43, 43.7)]) * np.clip(t * 5, 0, 1) * np.exp(-t * 2.8)
    return fade(mix(1.45, (0, .8, clamp(330), -.3), (.09, .7, clamp(275), .3), (.16, .8, r), (.16, 1.3, jet(1.2, 110, 1900, 5, 2.4), -.15), (.17, 1.3, jet(1.2, 120, 1800, 5, 2.4), .15)), .002, .4)


@sfx(-29)
def lock_tick():
    t = T(.03)
    return fade(osc(1320 + 0 * t, t, "tri", 5000) * np.exp(-t * 60), .001, .012)


@sfx(-24)
def lock_on():
    """target acquired: two quick steps up and a held note"""
    b = lambda f, d: fade(osc(f + 0 * T(d), T(d), "square", 3600), .002, .012)
    return filt(mix(.21, (0, .5, b(hz(81), .032)), (.042, .5, b(hz(81), .032)), (.084, .6, b(hz(88), .11))), 0, 5500)


@sfx(-23)
def gun_swap():
    """bolt out, bolt in"""
    k = lambda f, d, g: fade(ping(f, d, 40, (1, .6, .4), (1, 1.7, 2.9)) * .5 + g * np.tanh(2 * sine(95 + 130 * np.exp(-T(d) * 70), T(d)) * np.exp(-T(d) * 32)) + .6 * noise(d, 700, 5000) * np.exp(-T(d) * 100), .0008, .02)
    t = T(.06)
    slide = tvf(rng.standard_normal(len(t)), lambda u: 900 + 0 * u, lambda u: 2200 + 40000 * u) * np.sin(np.pi * t / .06) * .35
    return mix(.24, (0, .6, k(690, .1, .3), -.25), (.035, .8, slide), (.085, 1, k(470, .14, 1), .2))


@sfx(-25)
def mag_empty():
    """click. click."""
    c = lambda f: fade(ping(f, .035, 120, (1, .5), (1, 2.1)) + .8 * noise(.035, 1200, 5500) * np.exp(-T(.035) * 170), .0006, .008)
    return mix(.15, (0, .8, c(1250)), (.08, 1, c(980)))


@sfx(-24)
def mag_ready():
    """magazine home, bolt forward"""
    return mix(.2, (0, .7, fade(np.tanh(2 * sine(105 + 100 * np.exp(-T(.07) * 70), T(.07)) * np.exp(-T(.07) * 45)) + .4 * noise(.07, 500, 2600) * np.exp(-T(.07) * 110), .001, .015)),
               (.075, .8, fade(ping(760, .1, 48, (1, .6, .3), (1, 1.6, 2.6)) + .5 * noise(.1, 900, 5000) * np.exp(-T(.1) * 120), .0008, .02), .15))


# ---------------------------------------------------------------- specials, fury, player state
@sfx(-10)
def special_bomb():
    t = T(.28)
    suck = tvf(rng.standard_normal(len(t)), lambda u: 200 + 0 * u, lambda u: 300 + 5000 * (u / .28) ** 2, 1) * (t / .28) ** 2
    b = boom(1.8, (210, 34), 1.4, 9000, 3.0, 40, 1.4, 10, 3.0, .3, .45, 2.8)
    ring = sum(sine(f * np.exp(-T(1.4) * .25), T(1.4)) * np.exp(-T(1.4) * 3.5) for f in (220, 331, 441))
    return fade(mix(2.1, (0, .5, suck), (.26, 1, b), (.27, .12, ring)), .002, .5)


@sfx(-15)
def special_beam():
    t = T(1.3)
    e = np.clip(t / .06, 0, 1) * np.where(t < .9, 1, np.exp(-(t - .9) * 9))
    f = 82.4 * (1 + 1.5 * np.exp(-t * 22))
    lr = [osc(f * d, t, "saw", 1500 + 700 * np.sin(TAU * 7 * t) + 3000 * np.exp(-t * 6), p) for d, p in ((.994, 0), (1.006, .4))]
    hiss = tvf(rng.standard_normal(len(t)), lambda u: 1200 + 0 * u, lambda u: 4500 + 1500 * np.sin(TAU * 9 * u)) * .5
    hi = .3 * np.sin(TAU * np.cumsum(659 * (1 + .4 * np.exp(-t * 14))) / SR + 1.4 * np.sin(TAU * 41 * t))
    kick = np.tanh(2.5 * sine(45 + 180 * np.exp(-t * 25), t) * np.exp(-t * 7))
    return fade(np.tanh((np.stack(lr) + hiss + hi) * e * .8 + kick), .002, .2)


@sfx(-14)
def special_emp():
    t = T(1.4)
    f = 40 + 1500 * np.exp(-t * 6)
    x = np.sin(TAU * np.cumsum(f) / SR + 3 * np.exp(-t * 3) * np.sin(TAU * 63 * t))
    wob = st(x * (1 + .5 * np.sin(TAU * 13 * t)), x * (1 - .5 * np.sin(TAU * 13 * t)))
    fizz = crush(noise(1.4, 800, 9000), 7, 4) * np.repeat(rng.random(120), len(t) // 120 + 1)[:len(t)] ** 3
    return fade(verb(wob * np.exp(-t * 4) + .5 * fizz * np.exp(-t * 3) + np.tanh(2 * sine(38 + 120 * np.exp(-t * 14), t) * np.exp(-t * 4)), 1.2, .3, tail=0), .001, .5)


@sfx(-19)
def fury_ready():
    l = [(i * .07, .5, fade(osc(hz(m), T(.32), "saw", 4500 * np.exp(-T(.32) * 7) + 500) * np.exp(-T(.32) * 9), .003, .05), (-1) ** i * .4) for i, m in enumerate((62, 69, 74, 77, 81))]
    return verb(mix(.75, *l, (.28, .5, bell(hz(86), .45, 7))), .8, .3, tail=.3)


@sfx(-12)
def loot_good():
    """something shiny fell out: a rising glass chord"""
    l = [(i * .06, .55, bell(hz(m), .7, 5), (-1) ** i * .5) for i, m in enumerate((69, 76, 81, 85, 88))]
    return verb(mix(1.1, *l), 1.0, .35, tail=.5)


@sfx(-9.5)
def loot_top():
    """the good stuff: a low swell, a pause, a choir of bells"""
    t = T(.35)
    l = [(0, .8, fade(osc(hz(38) * (1 + t), t, "saw", 900) * (t / .35) ** 2, .01, .02))]
    for i, m in enumerate((62, 69, 74, 78, 81, 86, 90)):
        t = T(1.1)
        l.append((.38 + i * .03, .4, fade(osc(hz(m), t, "saw", 5200 * np.exp(-t * 3) + 700) * np.exp(-t * 3.2), .003, .2), (-1) ** i * .55))
        l.append((.38 + i * .05, .5, bell(hz(m + 12), 1.0, 4), (-1) ** i * -.4))
    return verb(mix(1.9, *l), 1.4, .4, tail=.7)


@sfx(-13)
def fury_on():
    t = T(1.3)
    ch = sum(st(osc(hz(m) * .995, t, "saw", 500 + 4500 * np.exp(-((t - .12) / .3) ** 2)), osc(hz(m) * 1.005, t, "saw", 500 + 4500 * np.exp(-((t - .12) / .3) ** 2), .3)) for m in (38, 50, 57, 62, 69))
    k = np.tanh(3 * sine(42 + 200 * np.exp(-t * 20), t) * np.exp(-t * 5))
    up = tvf(rng.standard_normal(len(t)), lambda u: 500 + 0 * u, lambda u: 1500 + 6500 * np.clip(u * 3, 0, 1), .5) * np.exp(-((t - .16) / .22) ** 2)
    return fade(verb(np.tanh(.42 * ch * np.exp(-t * 2.6) * np.clip(t * 60, 0, 1) + k + .5 * up), 1.2, .25, tail=.3), .001, .5)


@sfx(-20)
def fury_off():
    t = T(.6)
    f = 65 + 380 * np.exp(-t * 5)
    return fade(verb(st(osc(f, t, "saw", 1800 * np.exp(-t * 5) + 150), osc(f * 1.01, t, "saw", 1800 * np.exp(-t * 5) + 150)) * np.exp(-t * 4), .6, .25, tail=.1), .004, .25)


@sfx(-17)
def hit_shield():
    t = T(.35)
    f = 520 + 900 * np.exp(-t * 26)
    x = np.sin(TAU * np.cumsum(f) / SR + 1.8 * np.exp(-t * 9) * np.sin(TAU * 1.41 * np.cumsum(f) / SR)) * np.exp(-t * 13)
    return fade(st(x, np.roll(x, 90)) + .4 * noise(.35, 1500, 7000) * np.exp(-t * 38) + .6 * sine(80 + 120 * np.exp(-t * 40), t) * np.exp(-t * 20), .001, .1)


@sfx(-9)
def hit_hull():
    """hard: a slam, tearing sheet metal and a dull clang. Nothing else in the game sounds like metal being hit this close"""
    t = T(.55)
    slam = np.tanh(3.5 * sine(48 + 230 * np.exp(-t * 30), t) * np.exp(-t * 9))
    tear = np.tanh(4 * noise(.55, 500, 4500) * (np.exp(-t * 26) + .45 * np.exp(-((t - .09) / .02) ** 2)))
    return fade(mix(.55, (0, 1, slam), (0, .9, tear), (0, .6, ping(196, .5, 8, (1, .8, .6, .4), (1, 1.52, 2.71, 4.1)))), .0005, .15)


@sfx(-9.5)
def shield_down():
    """the bubble breaks (glass, falling buzz), then two falling alarm notes"""
    t = T(.7)
    f = 130 + 900 * np.exp(-t * 6)
    x = osc(f, t, "pulse", 2600) * np.exp(-t * 6)
    glass = [(rng.uniform(0, .15), rng.uniform(.1, .25), ping(rng.uniform(1300, 3600), .3, 16), rng.uniform(-.8, .8)) for _ in range(14)]
    q = T(.15)
    note = lambda h: fade(osc(h, q, "square", 3200), .004, .05)
    return fade(mix(1.0, (0, .7, filt(x, 0, 5000)), (0, .8, np.tanh(2 * sine(45 + 170 * np.exp(-t * 25), t) * np.exp(-t * 9))), (.2, .6, note(880)), (.38, .6, note(587)), *glass), .001, .3)


@sfx(-18)
def shield_up():
    """the shield is full again: two soft rising notes"""
    q = T(.35)
    n = lambda h: fade((sine(h, q) + .3 * sine(2 * h, q)) * np.exp(-q * 9), .01, .1)
    return verb(mix(.5, (0, .6, n(587)), (.11, .7, n(880))), .4, .2, tail=.1)


@sfx(-19)
def low_hull():
    t = T(.16)
    b = fade(osc(hz(73), t, "square", 2400) + osc(hz(67), t, "square", 1900), .004, .03)
    return verb(mix(.55, (0, .5, b), (.22, .5, b)), .3, .12, tail=.1)


@sfx(-9.5)
def player_die():
    t = T(1.9)
    f = 48 + 620 * np.exp(-t * 2.1)
    dn = crush(osc(f, t, "saw", 3500 * np.exp(-t * 1.6) + 200) * np.exp(-t * 1.7) * (.7 + .3 * np.sin(TAU * (22 * t - 5 * t * t))), 5, 5)
    return fade(mix(2.4, (0, 1, boom(2.3, (200, 34), 1.3, 8000, 2.5, 45, 1.3, 11, 2.8, .5, .45, 2.8, [(.18, .7, boom(1, (150, 40)), .3), (.42, .6, boom(1.2, (130, 36)), -.3)])), (.03, .33, dn)), .0005, .7)


@sfx(-27)
def engine():
    """seamless loop: every part has a whole number of cycles in 2 s, the noise is filtered circularly"""
    d = 2.0
    t = T(d)
    n = len(t)
    lr = []
    for det, ph in ((55, 0), (55.5, .3)):
        x = sum(np.sin(TAU * k * det * t + ph * k + .5 * np.sin(TAU * 3 * t)) / k / (1 + (k * det / 260) ** 2) for k in range(1, 14))
        w = filt(rng.standard_normal(n), 120, 700, 2, True)
        lr.append(x + .5 * w / w.std() * .4 * (1 + .3 * np.sin(TAU * 11 * t)))
    return np.stack(lr) + .25 * np.sin(TAU * 220 * t + 1.5 * np.sin(TAU * 27.5 * t * 2))


# ---------------------------------------------------------------- enemies
@sfx(-24.5)
def eshot_small():
    t = T(.13)
    f = 230 + 420 * np.exp(-t * 26)
    return fade(osc(f, t, "pulse", 1700) * np.exp(-t * 24) + .3 * noise(.13, 300, 1800) * np.exp(-t * 45), .002, .04)


@sfx(-20.5)
def eshot_big():
    t = T(.32)
    f = 85 + 260 * np.exp(-t * 15)
    x = np.sin(TAU * np.cumsum(f) / SR + 2.6 * np.exp(-t * 9) * np.sin(TAU * .5 * np.cumsum(f) / SR)) * np.exp(-t * 10)
    return fade(np.tanh(1.6 * x) + .35 * noise(.32, 200, 1800) * np.exp(-t * 20), .002, .1)


@sfx(-19.5)
def eshot_laser_warn():
    t = T(.7)
    f = 330 * 2 ** (t / .7 * 1.6)
    x = osc(f, t, "square", 2600) * (.55 + .45 * np.sin(TAU * np.cumsum(9 + 24 * t / .7) / SR)) * (.25 + .75 * t / .7)
    return fade(filt(st(x, np.roll(x, 160)), 0, 4500), .02, .03)


@sfx(-20)
def flank_warn():
    """somebody at your side: three blips that jump from ear to ear"""
    b = lambda f, d: fade(osc(f * (1 - .12 * T(d) / d), T(d), "pulse", 3000), .002, .012)
    return filt(mix(.3, (0, .5, b(hz(79), .06), -.8), (.085, .5, b(hz(79), .06), .8), (.17, .6, b(hz(74), .11))), 0, 4500)


@sfx(-15)
def eshot_laser():
    t = T(.9)
    e = np.where(t < .5, 1, np.exp(-(t - .5) * 9))
    f = 61.7 * (1 + 2 * np.exp(-t * 30))
    x = np.stack([osc(f * d, t, "saw", 1100 + 2600 * np.exp(-t * 7) + 400 * np.sin(TAU * 23 * t), p) for d, p in ((.99, 0), (1.01, .5))])
    return fade(np.tanh(1.4 * x * e + .5 * noise(.9, 700, 5000) * e * (.4 + np.exp(-t * 10)) + np.tanh(3 * sine(40 + 160 * np.exp(-t * 28), t) * np.exp(-t * 9))), .001, .2)


@sfx(-24.5)
def hit_metal():
    t = T(.09)
    return fade(ping(870, .09, 48, (1, .6, .3), (1, 1.83, 3.1)) * .7 + noise(.09, 700, 5000) * np.exp(-t * 95) + .5 * sine(170 + 100 * np.exp(-t * 80), t) * np.exp(-t * 60), .0006, .02)


@sfx(-22.5)
def hit_armor():
    t = T(.2)
    return fade(ping(415, .2, 20, (1, .7, .4, .2), (1, 1.52, 2.61, 4.1)) + .7 * noise(.2, 400, 3500) * np.exp(-t * 80) + .7 * sine(100 + 90 * np.exp(-t * 60), t) * np.exp(-t * 35), .0006, .06)


@sfx(-13)
def boss_warn():
    """klaxon: two brass-like tritone blasts that bend upwards, over a sub pulse"""
    def blast(d):
        t = T(d)
        b = 1 - .16 * np.exp(-t * 16) - .1 * np.clip((t - d + .12) / .12, 0, 1)
        cut = 500 + 2600 * np.clip(t * 14, 0, 1)
        x = np.stack([sum(osc(f * b * k, t, "saw", cut, p) for f in (146.8, 207.6, 73.4)) for k, p in ((.995, 0), (1.005, .3))])
        return fade(np.tanh(1.1 * x * (.85 + .15 * np.sin(TAU * 27 * t))), .012, .06)
    t = T(.6)
    s = np.tanh(2 * sine(41 + 60 * np.exp(-t * 14), t) * np.exp(-t * 5))
    return fade(verb(mix(2.1, (0, .7, blast(.55)), (.75, .7, blast(.55)), (1.5, .7, blast(.5)), *[(a, .8, s) for a in (0, .75, 1.5)]), 1.4, .35, 200, 3500, tail=.5), .002, .4)


@sfx(-11)
def boss_enter():
    t = T(2.4)
    r = tvf(rng.standard_normal(len(t)), lambda u: 35 + 0 * u, lambda u: 120 + 1400 * np.clip(u / 1.1, 0, 1) ** 2 * np.exp(-np.clip(u - 1.1, 0, 9) * 2)) * np.clip(t / 1.1, 0, 1) ** 1.5 * np.exp(-np.clip(t - 1.1, 0, 9) * 2)
    dr = np.stack([osc(f * (1 + .06 * np.clip(t - 1.1, 0, 1)), t, "saw", 200 + 1800 * np.clip(t / 1.1, 0, 1) ** 2 * np.exp(-np.clip(t - 1.1, 0, 9) * 2)) for f in (36.7, 37.1)]) * np.clip(t / 1.1, 0, 1) * np.exp(-np.clip(t - 1.1, 0, 9) * 2)
    return fade(mix(2.6, (0, 1.6, r), (0, .5, dr), (1.1, 1, boom(1.5, (140, 32), 1.4, 5000, 3.2, 20, 1, 9, 3, .7, .5))), .02, .6)


@sfx(-12.5)
def boss_phase():
    t = T(1.4)
    f = 110 * (1 + 2.2 * np.exp(-t * 3.5))
    growl = np.stack([osc(f * k, t, "saw", 700 + 2800 * np.exp(-t * 3)) for k in (.99, 1.012)]) * (.6 + .4 * np.sin(TAU * (34 * t - 6 * t * t))) * np.exp(-t * 2.6)
    gl = crush(noise(.4, 500, 8000), 13, 3) * np.repeat(rng.random(24) > .45, int(.4 * SR) // 24 + 1)[:int(.4 * SR)]
    return fade(verb(mix(1.5, (0, .8, np.tanh(1.6 * growl)), (0, .3, filt(gl, 0, 6000)), (0, .8, boom(1.2, (170, 38), 1.2, 4000, 4.5, 8, 1, 14, 4.5))), 1.2, .3, tail=.2), .001, .5)


# ---------------------------------------------------------------- pickups and game events
@sfx(-23.5)
def coin():
    return fade(filt(mix(.36, (0, .55, bell(hz(88), .12, 18, .9, 2), -.15), (.055, .8, bell(hz(93), .3, 13, .8, 2), .15), (.055, .1, ping(hz(105), .2, 22, (1,), (1,)), .4)), 0, 8000), .001, .08)


@sfx(-19)
def crate():
    t = T(.14)
    th = np.tanh(2 * sine(95 + 120 * np.exp(-t * 50), t) * np.exp(-t * 24)) + .4 * noise(.14, 400, 3000) * np.exp(-t * 60)
    return verb(mix(.55, (0, .8, fade(th, .001, .03)), *[(.07 + i * .05, .35, bell(hz(m), .3, 10), (-1) ** i * .4) for i, m in enumerate((74, 78, 81))]), .4, .18, tail=.1)


@sfx(-18.5)
def powerup():
    l = []
    for i, m in enumerate((62, 66, 69, 74, 78, 81, 86)):
        t = T(.26)
        l.append((i * .045, .45, fade(osc(hz(m), t, "pulse", 3800 * np.exp(-t * 7) + 600) * np.exp(-t * 11), .002, .05), (-1) ** i * .45))
    return verb(mix(.7, *l, (.27, .45, bell(hz(86), .4, 7))), .7, .28, tail=.25)


@sfx(-22)
def combo_up():
    return verb(mix(.3, (0, .6, bell(hz(81), .15, 16, 1.2), -.2), (.05, .7, bell(hz(86), .24, 12, 1.2), .2)), .3, .15, tail=.05)


@sfx(-21)
def combo_lost():
    t = T(.35)
    x = lambda m, d: fade(osc(hz(m) * (1 - .05 * T(d) / d), T(d), "square", 1500) * np.exp(-T(d) * 8), .003, .05)
    return verb(mix(.45, (0, .5, x(65, .16)), (.11, .5, x(59, .3))), .3, .15, tail=.05)


@sfx(-17)
def warn():
    t = T(.2)
    b = fade(np.stack([osc(hz(69) * d, t, "saw", 2600) + osc(hz(75) * d, t, "saw", 2000) for d in (.996, 1.004)]), .005, .03)
    return verb(mix(.85, (0, .5, b), (.27, .5, b), (.54, .5, b)), .5, .18, tail=.15)


@sfx(-15)
def go():
    t = T(.9)
    ch = sum(np.stack([osc(hz(m) * d, t, "saw", 700 + 4200 * np.exp(-t * 5), p) for d, p in ((.995, 0), (1.005, .4))]) for m in (50, 57, 62, 66, 69))
    return fade(verb(mix(1, (0, .28, ch * np.exp(-t * 3.5)), (0, .9, np.tanh(2 * sine(46 + 160 * np.exp(-t * 25), t) * np.exp(-t * 8))), (0, .25, noise(.5, 2000, 9000) * np.exp(-T(.5) * 9))), .9, .25, tail=.2), .001, .4)


@sfx(-16)
def win():
    l = []
    for a, d, ms in ((0, .16, (62, 66, 69)), (.17, .16, (62, 66, 69)), (.34, .16, (64, 67, 71)), (.51, 1.1, (66, 69, 74, 78))):
        t = T(d)
        for m in ms:
            l.append((a, .22, fade(np.stack([osc(hz(m) * k, t, "saw", 800 + 3500 * np.exp(-t * 4)) for k in (.995, 1.005)]) * np.exp(-t * 2.2), .006, .06)))
    return fade(verb(mix(1.7, *l, (.51, .3, bell(hz(90), 1, 4)), (.51, .7, np.tanh(2 * sine(46 + 120 * np.exp(-T(.6) * 25), T(.6)) * np.exp(-T(.6) * 7)))), 1.2, .3, tail=.3), .002, .5)


@sfx(-16)
def lose():
    l = []
    for a, d, ms in ((0, .3, (62, 65, 69)), (.32, .3, (61, 65, 68)), (.64, 1.3, (57, 60, 63))):
        t = T(d)
        for m in ms:
            l.append((a, .25, fade(np.stack([osc(hz(m) * k * (1 - .06 * (d > 1) * t), t, "saw", 500 + 1800 * np.exp(-t * 4)) for k in (.994, 1.006)]) * np.exp(-t * 1.8), .01, .08)))
    return fade(verb(mix(2.0, *l, (.64, .8, sine(46 - 8 * T(1.2), T(1.2)) * np.exp(-T(1.2) * 3))), 1.3, .3, tail=.3), .002, .6)


@sfx(-27.5)
def text_blip():
    t = T(.035)
    return fade(osc(740 + 0 * t, t, "tri", 3000), .003, .02)


@sfx(-18.5)
def glitch():
    l, a = [], 0.0
    while a < .42:
        d = rng.uniform(.015, .06)
        t = T(d)
        c = rng.integers(3)
        x = osc(rng.choice([110, 220, 440, 880, 1318]) + 0 * t, t, "square", 4000) if c == 0 else crush(noise(d, 300, 8000), int(rng.integers(6, 24)), 3) if c == 1 else osc(rng.uniform(300, 1500) * np.exp(-t * 20), t, "saw", 4500)
        l.append((a, rng.uniform(.3, .8), fade(x, .001, .003), rng.uniform(-.7, .7)))
        a += d * rng.choice([1, 1, 1.6])
    return filt(mix(.5, *l), 60, 6500)


# ---------------------------------------------------------------- radio voices: one syllable per vowel, pitched per character in core/sfx.gd
VOWEL = dict(a=(760, 1250, 2600), e=(500, 1850, 2550), i=(310, 2250, 2950), o=(480, 860, 2500), u=(340, 700, 2350))
KIND = dict(man=(122, 1.0, .10), woman=(212, 1.17, .12), gruff=(84, .9, .3), robot=(140, 1.0, .02))


def syllable(kind, v):
    f0, size, rough = KIND[kind]
    d = .105 if kind != "gruff" else .125
    t = T(d)
    f = f0 * (1.08 - .16 * t / d) if kind != "robot" else f0 + 0 * t
    if rough > .2: f = f * (1 + .05 * np.sign(np.sin(TAU * f0 / 2 * t)))
    x = osc(f, t, "square" if kind == "robot" else "saw", 5000) + rough * filt(rng.standard_normal(len(t)), 600, 4000)
    y = sum(g * filt(x, c * size * .86, c * size * 1.16, 3) for c, g in zip(VOWEL[v], (1.0, .7, .3))) + .12 * filt(x, 0, 400)
    if kind == "robot": y = crush(y / np.abs(y).max(), 4, 5) + .25 * osc(f0 * 3.02 + 0 * t, t, "tri", 3000)
    y = y * (np.clip(t / .012, 0, 1) * np.clip((d - t) / .04, 0, 1)) ** .8
    return fade(filt(np.tanh(1.5 * y / np.abs(y).max()), 260, 3600), .003, .02)      # through a small loudspeaker


for _k in KIND:
    for _v in VOWEL: sfx(-22, "vox_%s_%s" % (_k, _v))(lambda k=_k, v=_v: syllable(k, v))


@sfx(-13)
def thunder():
    t = T(3.4)
    crack = filt(rng.standard_normal(len(t)), 500, 6000) * np.exp(-t * 14) * (1 + np.sign(np.sin(TAU * 23 * t + 3 * np.sin(TAU * 7 * t)))) * .5
    roll = np.stack([filt(rng.standard_normal(len(t)), 28, 260) for _ in "LR"]) * (np.exp(-t * 1.3) * (1 + .7 * np.sin(TAU * 2.3 * t + 2 * np.sin(TAU * .9 * t))) * np.clip(t / .05, 0, 1))
    return fade(verb(np.tanh(1.6 * (4 * roll + .7 * crack)), 1.8, .35, tail=.4), .002, .8)


@sfx(-20)
def lights_on():
    """a neon tube: three tries, then it hums"""
    l = []
    for a, d, g in ((0, .05, .6), (.12, .04, .5), (.2, .09, .8), (.38, .5, 1)):
        t = T(d)
        l.append((a, g, fade((osc(100 + 0 * t, t, "square", 3500) * .5 + filt(rng.standard_normal(len(t)), 2500, 7000) * np.exp(-t * 60)) * np.exp(-t * 4), .001, .02)))
    return mix(1.0, *l, (.38, .5, ping(1760, .4, 9)))


@sfx(-19)
def shutter():
    n = lambda d, k: fade(filt(rng.standard_normal(int(d * SR)), 1200, 9000) * np.exp(-T(d) * k), .0005, .005)
    return mix(.3, (0, 1, n(.05, 90)), (.07, .8, n(.06, 70)), (.01, .4, ping(420, .1, 40)))


# ---------------------------------------------------------------- UI: one family, D minor pentatonic, dry and quick
def tick(m, d=.07, dec=45, body=.4):
    t = T(d)
    return fade(osc(hz(m) + 0 * t, t, "tri", 4000) * np.exp(-t * dec) + body * sine(150 + 90 * np.exp(-t * 80), t) * np.exp(-t * 60), .0015, .02)


@sfx(-27)
def ui_move(): return tick(81, .06, 60)


@sfx(-22)
def ui_ok(): return verb(mix(.2, (0, .7, tick(77)), (.045, .8, tick(84, .14, 24))), .25, .12, tail=.05)


@sfx(-23)
def ui_back(): return verb(mix(.2, (0, .7, tick(77)), (.05, .8, tick(70, .14, 24))), .25, .12, tail=.05)


@sfx(-19)
def ui_buy():
    """cash register: a ratchet, a thunk and two bells"""
    r = [(i * .018, .25, fade(noise(.012, 1200, 6000), .001, .006), -.3) for i in range(5)]
    t = T(.12)
    return verb(mix(.7, *r, (.09, .8, fade(np.tanh(2 * sine(85 + 90 * np.exp(-t * 50), t) * np.exp(-t * 26)), .001, .03)), (.1, .5, bell(hz(91), .5, 8, 1), .2), (.16, .4, bell(hz(98), .5, 8, .8), -.2)), .5, .18, tail=.1)


@sfx(-20.5)
def ui_sell(): return verb(mix(.55, *[(i * .05, .5, bell(hz(m), .3, 13, .9), (-1) ** i * .4) for i, m in enumerate((93, 89, 86, 81))], (.2, .25, noise(.12, 2000, 7000) * np.exp(-T(.12) * 30))), .4, .15, tail=.05)


@sfx(-20)
def ui_deny():
    t = T(.11)
    b = fade(osc(116.5 + 0 * t, t, "square", 1300) + osc(123.5 + 0 * t, t, "square", 1300), .003, .02)
    return mix(.28, (0, .6, b), (.14, .6, b))


@sfx(-18.5)
def ui_equip():
    t = T(.2)
    whir = osc(180 + 900 * t / .2, t, "saw", 1800) * np.sin(np.pi * t / .2) * .35
    k = lambda f: fade(ping(f, .16, 26, (1, .6, .4), (1, 1.7, 2.9)) * .5 + np.tanh(2 * sine(90 + 120 * np.exp(-T(.16) * 60), T(.16)) * np.exp(-T(.16) * 26)) + .5 * noise(.16, 600, 5000) * np.exp(-T(.16) * 90), .0006, .03)
    return verb(mix(.55, (0, .6, k(520)), (.05, .6, whir), (.24, 1, k(390))), .3, .12, tail=.05)


@sfx(-24)
def ui_page():
    t = T(.2)
    x = [tvf(rng.standard_normal(len(t)), lambda u: 700 + 0 * u, lambda u: 1500 + 4500 * np.sin(np.pi * np.clip(u / .2, 0, 1))) * np.sin(np.pi * t / .2) ** 1.5 for _ in "LR"]
    return fade(np.stack(x) * (1 + .5 * filt(rng.standard_normal(len(t)), 0, 60) * 8), .004, .05)


@sfx(-16.5)
def ui_travel():
    t = T(1.4)
    e = np.exp(-((t - .55) / .33) ** 2)
    lr = [tvf(rng.standard_normal(len(t)), lambda u: 150 + 0 * u, lambda u: 300 + 5500 * np.exp(-((u - .6) / .28) ** 2), .5) for _ in "LR"]
    f = 110 * 2 ** (3 * np.clip(t / .75, 0, 1) ** 2)
    x = np.stack([osc(f * d, t, "saw", 600 + 3000 * e, p) for d, p in ((.992, 0), (1.008, .4))])
    return fade(verb(np.stack(lr) * e * 1.2 + .35 * x * e, 1.2, .35, tail=.2), .03, .4)


@sfx(-15)
def ui_stamp():
    t = T(.3)
    x = np.tanh(3 * sine(58 + 170 * np.exp(-t * 55), t) * np.exp(-t * 17)) + .9 * np.tanh(3 * noise(.3, 250, 4000) * np.exp(-t * 75))
    return fade(mix(.4, (0, 1, x), (.0, .14, ping(610, .2, 30)), (.03, .25, noise(.1, 1500, 5000) * np.exp(-T(.1) * 40), .2)), .0005, .1)


# ---------------------------------------------------------------- story scenes
@sfx(-18)
def phone():
    """an old bell telephone: two gongs, one clapper, two rings"""
    hit = lambda f: ping(f, .5, 9, (1, .55, .3), (1, 2.41, 3.9))
    l = [(a + i / 22.0, .5 if i % 2 else .55, hit(1045 if i % 2 else 1318), .25 if i % 2 else -.25) for a in (0, .52) for i in range(8)]
    l += [(x[0], .12, fade(noise(.012, 1000, 5000), .0006, .005)) for x in l]
    return fade(filt(mix(1.2, *l), 250, 7000), .001, .2)


@sfx(-24)
def typewriter():
    t = T(.1)
    k = np.tanh(3 * noise(.1, 700, 6500) * np.exp(-t * 130)) + .5 * ping(1900, .1, 70, (1, .5), (1, 1.47)) + .8 * sine(170 + 130 * np.exp(-t * 90), t) * np.exp(-t * 60)
    return fade(mix(.12, (0, .25, noise(.02, 400, 2500) * np.exp(-T(.02) * 200)), (.014, 1, k)), .0006, .02)


@sfx(-11.5)
def stamp_big():
    """rubber, oak and the end of somebody's career"""
    t = T(.9)
    s = np.tanh(3.4 * sine(40 + 170 * np.exp(-t * 36), t) * np.exp(-t * 7.5)) + 1.1 * np.tanh(3 * noise(.9, 160, 3600) * np.exp(-t * 42))
    wood = sum(ping(f, .4, d, (1,), (1,)) for f, d in ((143, 13), (212, 17), (391, 26)))
    rattle = [(.07 + .045 * i, .16 * .7 ** i, ping(rng.uniform(1100, 2300), .08, 55, (1, .4), (1, 1.6)), (-1) ** i * .5) for i in range(5)]
    return fade(verb(mix(.95, (0, 1, s), (0, .4, wood), *rattle), 1.1, .35, 120, 3500, tail=.25), .0004, .35)


@sfx(-30)
def rain():
    """4 s, loops: filtered in a circle, and the drops wrap round"""
    n = 4 * SR
    a = np.stack([.75 * c + .25 * w for c, w in ((lambda x: (x[0] / x[0].std(), x[1] / x[1].std()))((filt(rng.standard_normal(n), 900, 7000, 1, True), filt(rng.standard_normal(n), 150, 700, 1, True))) for _ in "LR")])
    y = .35 * a
    for _ in range(260):
        d = rng.uniform(.012, .04)
        f = rng.uniform(500, 2600)
        x = fade(sine(f * (1 + .5 * T(d) / d), T(d)) * np.exp(-T(d) * 120), .001, .005) * rng.uniform(.2, 1) ** 2 * 2.4
        p, i = rng.uniform(.15, .85), (rng.integers(n) + np.arange(len(x))) % n
        y[0, i] += x * (1 - p)
        y[1, i] += x * p
    return y


@sfx(-12)
def power_down():
    """a machine the size of a town is switched off: relay, falling hum, fans, last breath"""
    t = T(3.0)
    k = np.exp(-t * 1.15)
    hum = np.stack([osc(8 + 112 * d * k, t, "saw", 180 + 2600 * np.exp(-t * 1.7), p) for d, p in ((.993, 0), (1.007, .4))])
    top = osc(20 + 940 * np.exp(-t * 1.5), t, "pulse", 200 + 3200 * np.exp(-t * 1.6)) * np.exp(-t * 1.9)
    fan = tvf(rng.standard_normal(len(t)), lambda u: 90 + 0 * u, lambda u: 200 + 2600 * np.exp(-u * 1.4)) * (.65 + .35 * np.sin(TAU * np.cumsum(3 + 24 * np.exp(-t * .9)) / SR)) * np.exp(-t * .8)
    thunk = lambda f, d: np.tanh(2.6 * sine(f + 150 * np.exp(-T(.5) * 40), T(.5)) * np.exp(-T(.5) * d)) + .5 * noise(.5, 300, 3500) * np.exp(-T(.5) * 60)
    y = mix(3.0, (0, .55, hum * np.exp(-t * .75)), (0, .28, top, .15), (0, .8, fan), (0, .8, thunk(48, 9)), (2.1, .45, thunk(38, 8), -.1))
    return fade(verb(np.tanh(y), 1.6, .3, 120, 3000, tail=0), .001, .5)


@sfx(-20)
def tape():
    """scene cut: tape pulled past the head, and a clunk"""
    t = T(.3)
    w = [tvf(rng.standard_normal(len(t)), lambda u: 400 + 0 * u, lambda u: 900 + 6200 * np.clip(u / .2, 0, 1) ** 2, .8) * np.clip(t / .2, 0, 1) ** 1.6 * np.where(t > .2, np.exp(-(t - .2) * 45), 1) for _ in "LR"]
    f = 260 * 2 ** (2.6 * np.clip(t / .2, 0, 1) ** 1.6)
    q = osc(f, t, "pulse", 3200) * np.clip(t / .2, 0, 1) * np.where(t > .2, np.exp(-(t - .2) * 60), 1)
    c = np.tanh(2 * sine(85 + 120 * np.exp(-T(.1) * 60), T(.1)) * np.exp(-T(.1) * 35)) + .4 * noise(.1, 600, 4000) * np.exp(-T(.1) * 90)
    return fade(mix(.36, (0, 1, np.stack(w)), (0, .13, q), (.2, .8, c)), .003, .04)


# ---------------------------------------------------------------- guns with a voice of their own
def plop(f0, f1, d, dec, bend=30.0):
    """a drop of liquid or a bubble: a sine that slides from f0 to f1"""
    t = T(d)
    return fade(sine(f1 + (f0 - f1) * np.exp(-t * bend), t) * np.exp(-t * dec), .002, .02)


def thud(f, d, dec, drive=2.0, up=2.5):
    t = T(d)
    return fade(np.tanh(drive * sine(f * (1 + up * np.exp(-t * 55)), t) * np.exp(-t * dec)), .0008, .03)


def puff(d, lo, hi, dec): return fade(noise(d, lo, hi) * np.exp(-T(d) * dec), .0008, .02)


@sfx(-22.5)
def shot_bubble():
    """a straw in a glass of milk"""
    return mix(.24, (0, 1, plop(240, 620, .12, 22, 16), -.2), (.055, .6, plop(330, 860, .1, 28, 18), .3), (.11, .35, plop(420, 1150, .09, 34, 20), -.4))


@sfx(-21.5)
def shot_corn():
    """popcorn: hollow pops and a lid that cannot hold them"""
    p = [(rng.uniform(0, .1), rng.uniform(.4, .9), mix(.05, (0, 1, thud(rng.uniform(260, 460), .05, 75, 1.6, 1.0)), (0, .5, puff(.03, 700, 4200, 170))), rng.uniform(-.7, .7)) for _ in range(6)]
    return mix(.2, (0, 1, thud(150, .08, 50)), *p)


@sfx(-22.5)
def shot_blade():
    """something flat and sharp that turns while it leaves"""
    t = T(.3)
    spin = .5 + .5 * np.cos(TAU * 19 * t)
    w = [tvf(rng.standard_normal(len(t)), lambda u: 350 + 0 * u, lambda u: 1100 + 2300 * np.exp(-u * 9), .6) * (.25 + .75 * np.roll(spin, s)) for s in (0, 700)]
    return fade(mix(.3, (0, 1, np.stack(w) * np.exp(-t * 9)), (0, .22, ping(1240, .28, 15, (1, .5), (1, 1.51)), .2)), .003, .08)


@sfx(-20)
def shot_ball():
    """a bowling ball: put down hard, then it rolls"""
    t = T(.42)
    roll = filt(rng.standard_normal(len(t)), 60, 420) * (.55 + .45 * np.sin(TAU * 15 * t)) * np.clip((t - .05) * 14, 0, 1) * np.exp(-t * 7)
    return fade(mix(.42, (0, 1, thud(74, .2, 20, 2.6)), (0, .3, puff(.05, 300, 2200, 80)), (0, .35, roll / np.abs(roll).max())), .001, .1)


@sfx(-24)
def shot_disco():
    """one syndrum hit"""
    t = T(.17)
    f = 190 + 900 * np.exp(-t * 17)
    return fade(mix(.17, (0, 1, sine(f, t) * np.exp(-t * 19)), (0, .25, osc(f * 1.5, t, "tri", 3000) * np.exp(-t * 26), .3), (0, .3, puff(.05, 1800, 6000, 80), -.3)), .001, .04)


@sfx(-24)
def shot_gossip():
    """psst psst"""
    def s(d, f):
        t = T(d)
        return tvf(rng.standard_normal(len(t)), lambda u: f + 0 * u, lambda u: f * 2.1 + 0 * u) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7
    return mix(.2, (0, .5, thud(230, .04, 90, 1.5, .5)), (.01, 1, s(.07, 1900), -.4), (.1, .8, s(.08, 2300), .4))


@sfx(-21)
def shot_banana():
    """it lands with a squelch and a slide whistle that knows what happens next"""
    t = T(.26)
    f = 520 + 420 * np.clip(t / .2, 0, 1) ** 1.5
    w = sine(f * (1 + .012 * np.sin(TAU * 28 * t)), t) * np.sin(np.pi * np.clip(t / .26, 0, 1)) ** .8
    return mix(.3, (0, 1, thud(120, .08, 45, 1.8)), (0, .4, puff(.06, 250, 1600, 60)), (.035, .4, fade(w, .01, .05)))


@sfx(-22.5)
def shot_head():
    """a gravity bolas: two hums that circle each other"""
    t = T(.3)
    f = 150 + 260 * np.exp(-t * 13)
    l, r = (osc(f * m, t, "tri", 2600) * (.55 + .45 * np.sin(TAU * 21 * t + p)) * np.exp(-t * 11) for m, p in ((1, 0), (1.335, np.pi)))
    return fade(mix(.3, (0, .9, l, -.6), (0, .8, r, .6), (0, .2, puff(.05, 500, 2500, 70))), .003, .08)


@sfx(-23)
def shot_plane():
    """paper, thrown, on fire"""
    t = T(.3)
    j = tvf(rng.standard_normal(len(t)), lambda u: 500 + 0 * u, lambda u: 1000 + 3600 * np.exp(-((u - .08) / .06) ** 2), .5) * np.sin(np.pi * np.clip(t / .3, 0, 1) ** .6)
    c = [(rng.uniform(.03, .2), rng.uniform(.15, .45), puff(.015, 900, 6000, 260), rng.uniform(-.6, .6)) for _ in range(9)]
    return mix(.32, (0, 1, fade(j, .008, .08)), (0, .4, thud(140, .06, 60, 1.5)), *c)


@sfx(-23.5)
def shot_help():
    """a telephone key, answered by static"""
    t = T(.13)
    tone = (sine(770, t) + sine(1336, t)) * .5 * np.clip((.075 - t) * 200, 0, 1)
    z = tvf(rng.standard_normal(len(t)), lambda u: 700 + 0 * u, lambda u: 4200 + 0 * u) * (np.sin(TAU * 83 * t) > .1) * np.exp(-t * 16)
    return mix(.18, (0, .55, fade(tone, .002, .01), -.2), (.03, 1, fade(filt(z, 0, 6000), .002, .04), .25))


@sfx(-23.5)
def shot_pyramid():
    """three partners, each below the last"""
    n = [(i * .028, 1 - .2 * i, fade(osc(f, T(.09), "pulse", 2600) * np.exp(-T(.09) * 34), .002, .02), p) for i, (f, p) in enumerate(((784, 0), (587, -.5), (392, .5)))]
    return mix(.17, *n, (0, .4, thud(130, .07, 50, 1.6)))


@sfx(-22.5)
def shot_ice():
    """cold air and splinters of glass"""
    g = [(rng.uniform(0, .07), rng.uniform(.12, .3), ping(rng.uniform(1900, 3600), .16, 26, (1, .4), (1, 2.3)), rng.uniform(-.7, .7)) for _ in range(5)]
    return mix(.24, (0, .7, puff(.16, 700, 4200, 24)), (0, .9, thud(170, .09, 42, 1.6)), *g)


@sfx(-23)
def shot_copier():
    """the lamp goes by, the drawer goes clack"""
    t = T(.17)
    s = osc(220 + 700 * np.clip(t / .12, 0, 1), t, "square", 2200) * np.sin(np.pi * np.clip(t / .13, 0, 1))
    return mix(.19, (0, .6, fade(crush(s, 5), .003, .02), -.2), (0, .5, thud(160, .05, 70, 1.6)), (.115, .7, puff(.04, 600, 3200, 120), .3), (.115, .5, thud(210, .05, 80, 1.6, .8), .3))


@sfx(-21)
def shot_heavy():
    """the vulcan's elder sibling: a belt-fed with opinions"""
    t = T(.15)
    x = np.tanh(2.6 * sine(62 + 200 * np.exp(-t * 62), t) * np.exp(-t * 26)) + .9 * np.tanh(2.5 * noise(.15, 260, 4200) * np.exp(-t * 48))
    return fade(mix(.17, (0, 1, x), (.055, .16, ping(1750, .08, 50, (1, .5), (1, 1.61)), .4)), .0006, .04)


@sfx(-19)
def shot_magnum():
    """one very large revolver, in a corridor"""
    t = T(.5)
    c = np.tanh(4 * noise(.5, 300, 6500) * np.exp(-t * 42))
    b = np.tanh(2.6 * sine(50 + 240 * np.exp(-t * 46), t) * np.exp(-t * 14))
    return fade(verb(mix(.5, (0, .8, c), (0, 1, b), (.17, .13, ping(1980, .1, 40, (1, .5), (1, 1.5)), .4)), .6, .28, 200, 4500, tail=0), .0004, .14)


@sfx(-21)
def shot_case():
    """a suitcase, thrown: latches, leather, regret"""
    return mix(.26, (0, 1, thud(96, .15, 26, 2.2)), (0, .5, puff(.07, 200, 1500, 45)), (.05, .16, ping(1320, .07, 55, (1, .6), (1, 1.7)), -.5), (.075, .16, ping(1560, .07, 55, (1, .6), (1, 1.7)), .5))


@sfx(-21.5)
def shot_slug():
    """a shield, thrown flat: riot equipment for one"""
    t = T(.2)
    return fade(mix(.22, (0, 1, thud(105, .16, 28, 2.4)), (0, .5, puff(.1, 350, 2600, 40)), (0, .3, ping(520, .2, 24, (1, .7, .3), (1, 1.48, 2.2)), .2)), .0008, .05)


@sfx(-23)
def shot_digits():
    """a till that counts in blips"""
    n = [(i * .022, .8, fade(osc(f, T(.03), "square", 3400) * np.exp(-T(.03) * 40), .001, .006), p) for i, (f, p) in enumerate(((660, -.4), (990, .4), (1320, 0)))]
    return mix(.16, *n, (0, .7, thud(120, .08, 42, 1.8)), (.066, .16, bell(1976, .09, 26)))


@sfx(-21)
def shot_void():
    """played backwards: it breathes in, then is gone"""
    t = T(.34)
    e = np.clip(t / .2, 0, 1) ** 2 * np.where(t > .2, np.exp(-(t - .2) * 30), 1)
    x = osc(70 + 130 * np.clip(t / .2, 0, 1) ** 2, t, "saw", 900) + .5 * filt(rng.standard_normal(len(t)), 150, 1100)
    return fade(mix(.36, (0, 1, x * e), (.2, .9, thud(58, .14, 22, 2.2))), .004, .06)


# ---------------------------------------------------------------- where a shot lands: quiet, short, only for special guns (play/flair.gd)
@sfx(-27)
def land_plasma(): return mix(.14, (0, 1, puff(.1, 300, 2600, 38)), (0, .7, plop(520, 130, .11, 32, 26)))


@sfx(-27.5)
def land_ion():
    t = T(.11)
    return fade(filt(rng.standard_normal(len(t)) * (np.sin(TAU * 97 * t) > .2), 900, 5000) * np.exp(-t * 30), .001, .02)


@sfx(-27.5)
def land_ice(): return mix(.16, *[(rng.uniform(0, .05), rng.uniform(.3, .7), ping(rng.uniform(2100, 3900), .1, 40, (1, .4), (1, 2.2)), rng.uniform(-.6, .6)) for _ in range(6)], (0, .5, puff(.04, 1200, 5000, 110)))


@sfx(-28)
def land_flame(): return fade(tvf(rng.standard_normal(int(.18 * SR)), lambda u: 500 + 0 * u, lambda u: 3200 * np.exp(-u * 9) + 700) * np.exp(-T(.18) * 17), .004, .05)


@sfx(-27)
def land_digital(): return mix(.1, *[(i * .02, .8, fade(osc(f, T(.022), "square", 3000), .001, .005), p) for i, (f, p) in enumerate(((880, -.4), (440, .4), (1174, 0)))])


@sfx(-26)
def land_void(): return fade(sine(210 * np.exp(-T(.2) * 7) + 40, T(.2)) * np.clip(T(.2) * 25, 0, 1) * np.exp(-T(.2) * 13) + .2 * noise(.2, 200, 900) * np.exp(-T(.2) * 20), .003, .05)


@sfx(-26.5)
def land_bubble(): return mix(.08, (0, 1, plop(500, 1500, .05, 55, 45)), (.012, .4, puff(.025, 1500, 6000, 190)))


@sfx(-27)
def land_paper(): return mix(.13, *[(rng.uniform(0, .06), rng.uniform(.3, .8), puff(.03, 900, 5200, 110), rng.uniform(-.6, .6)) for _ in range(5)])


@sfx(-26.5)
def land_pop(): return mix(.08, (0, 1, thud(380, .05, 70, 1.5, .8)), (0, .5, puff(.025, 800, 4500, 180)))


@sfx(-26.5)
def land_goo(): return mix(.15, (0, 1, plop(340, 120, .1, 30, 32), -.2), (.03, .6, plop(480, 190, .08, 38, 32), .3), (0, .4, puff(.07, 200, 1500, 50)))


@sfx(-24)
def land_cannon(): return mix(.16, (0, 1, thud(88, .14, 30, 2.2)), (0, .55, puff(.07, 250, 2400, 48)))


@sfx(-23.5)
def land_rail(): return mix(.22, (0, .8, puff(.05, 700, 6000, 90)), (0, .8, thud(110, .1, 38, 2)), (0, .3, ping(1480, .2, 20, (1, .5), (1, 1.62))))


@sfx(-27)
def land_blade(): return mix(.13, (0, .7, ping(1650, .12, 34, (1, .7, .4), (1, 1.37, 2.11))), (0, .7, puff(.035, 1500, 6500, 120)))


@sfx(-19)
def land_pins():
    """strike"""
    p = [(rng.exponential(.045), rng.uniform(.35, .9), mix(.09, (0, 1, ping(rng.uniform(620, 1150), .08, 48, (1, .6, .25), (1, 2.4, 4.1))), (0, .4, puff(.02, 700, 4500, 200))), rng.uniform(-.8, .8)) for _ in range(11)]
    return mix(.42, (0, .8, thud(80, .14, 28, 2.2)), *p)


# ---------------------------------------------------------------- what an enemy was made of: played over its explosion (play/wreckage.gd)
def scatterd(n, spread, make, lo=.3, hi=.9, pan=.8):
    """n small sounds, most of them early"""
    return [(min(spread * 2.5, rng.exponential(spread)), rng.uniform(lo, hi), make(), rng.uniform(-pan, pan)) for _ in range(n)]


@sfx(-20)
def die_fuel():
    """whoomp: the air goes in, then the tank goes out"""
    t = T(.9)
    r = [tvf(rng.standard_normal(len(t)), lambda u: 60 + 0 * u, lambda u: 300 + 1900 * np.clip(u * 9, 0, 1) * np.exp(-u * 4.5)) * np.clip(t * 12, 0, 1) * np.exp(-t * 4.5) for _ in "LR"]
    return fade(mix(.9, (0, 1.3, np.tanh(2 * np.stack(r))), (.03, .8, thud(48, .5, 7, 2.4, 1.6))), .004, .3)


@sfx(-22)
def die_lava():
    """hot metal, poured where it should not be"""
    t = T(.7)
    h = [tvf(rng.standard_normal(len(t)), lambda u: 1300 + 0 * u, lambda u: 6500 * np.exp(-u * 2.5) + 1200) * np.clip(t * 9, 0, 1) * np.exp(-t * 6) for _ in "LR"]
    return fade(mix(.7, (0, .7, np.stack(h)), *scatterd(7, .1, lambda: plop(rng.uniform(170, 330), rng.uniform(70, 120), .12, 26, 20))), .003, .2)


@sfx(-20.5)
def die_ammo():
    """the cargo leaves on its own"""
    return mix(.75, *[(.04 + .055 * i + rng.uniform(-.015, .015), rng.uniform(.4, 1), mix(.09, (0, 1, puff(.06, 500, 5000, 90)), (0, .7, thud(rng.uniform(120, 220), .06, 55))), rng.uniform(-.8, .8)) for i in range(10)])


@sfx(-23)
def die_paper(): return mix(.5, (0, .9, puff(.12, 500, 3800, 26)), *scatterd(14, .11, lambda: puff(.045, 1100, 6500, 80), .2, .7))


@sfx(-23.5)
def die_cloth():
    """rrrip"""
    t = T(.24)
    rip = filt(rng.standard_normal(len(t)), 700, 4200) * (.35 + .65 * (np.sin(TAU * np.cumsum(70 + 260 * t / .24) / SR) > 0)) * np.sin(np.pi * np.clip(t / .24, 0, 1) ** .7)
    return mix(.34, (0, .4, fade(rip, .003, .04)), (0, 1, thud(130, .14, 26, 1.5)))


@sfx(-22.5)
def die_bit():
    """a file, deleted: the pitch falls down the stairs"""
    n = [(i * .032, .9 * .86 ** i, fade(osc(1320 * .76 ** i, T(.034), "square", 3200) * np.exp(-T(.034) * 22), .001, .006), -.6 if i % 2 else .6) for i in range(9)]
    return mix(.42, *n, (0, .5, fade(crush(noise(.2, 200, 4000) * np.exp(-T(.2) * 20), 14), .001, .03)))


@sfx(-22.5)
def die_gas():
    """pfffff"""
    t = T(.7)
    f = 900 * np.exp(-t * 1.6)
    h = [tvf(rng.standard_normal(len(t)), lambda u: 900 + 0 * u, lambda u: 7000 * np.exp(-u * 2.2) + 900, .5) * np.exp(-t * 5.5) for _ in "LR"]
    return fade(mix(.7, (0, 1, np.stack(h)), (0, .13, sine(f * (1 + .03 * np.sin(TAU * 13 * t)), t) * np.exp(-t * 5)), (0, .7, thud(100, .12, 30, 1.6))), .002, .2)


@sfx(-22.5)
def die_glass(): return mix(.6, (0, .7, puff(.05, 1500, 7500, 90)), *scatterd(16, .09, lambda: ping(rng.uniform(1700, 4600), .22, 22, (1, .5), (1, rng.uniform(1.4, 2.6))), .12, .45))


@sfx(-23)
def die_spark():
    """short circuit, long story"""
    t = T(.45)
    g = np.repeat(rng.random(30) ** 1.6, len(t) // 30 + 1)[:len(t)] * np.exp(-t * 6)
    z = [filt(rng.standard_normal(len(t)) * (np.sin(TAU * 71 * t + p) > .1), 700, 5500) * g for p in (0, 1)]
    hum = osc(110 * np.exp(-t * 2.2), t, "square", 1400) * np.exp(-t * 6)
    return fade(mix(.45, (0, .6, np.stack(z)), (0, .5, hum)), .001, .12)


@sfx(-24)
def die_feather():
    """a squawk, briefly"""
    t = T(.17)
    f = 900 + 500 * np.sin(np.pi * np.clip(t / .15, 0, 1)) - 1500 * t
    sq = osc(f * (1 + .05 * np.sin(TAU * 62 * t)), t, "pulse", 3400) * np.sin(np.pi * np.clip(t / .17, 0, 1)) ** .6
    return mix(.36, (0, .7, fade(sq, .004, .03)), (.03, .5, puff(.25, 500, 2600, 14)))


@sfx(-22)
def die_coin(): return mix(.7, (0, .5, thud(150, .09, 40)), *scatterd(13, .13, lambda: ping(rng.uniform(2100, 3700), .2, 21, (1, .55), (1, 1.52)), .2, .55))


@sfx(-20.5)
def die_void():
    """it folds up and takes the sound with it"""
    t = T(.5)
    e = np.clip(t / .3, 0, 1) ** 2.2 * np.where(t > .3, np.exp(-(t - .3) * 26), 1)
    w = filt(rng.standard_normal(len(t)), 120, 1600) * e
    return fade(mix(.55, (0, .8, w / np.abs(w).max()), (0, .5, sine(90 + 420 * np.clip(t / .3, 0, 1) ** 2, t) * e), (.3, 1, thud(52, .22, 16, 2.4))), .01, .08)


# ---------------------------------------------------------------- enemy guns sound like their world. earth keeps the plain eshot_*
def gun_pair(name, f, small=-24.5, big=-20.5):
    """f(p, d): p = pitch, d = length. The big gun is the same gun, lower and longer"""
    SFX["eshot_%s_small" % name], LEVEL["eshot_%s_small" % name] = lambda: f(1.0, 1.0), small
    SFX["eshot_%s_big" % name], LEVEL["eshot_%s_big" % name] = lambda: mix(.42, (0, 1, f(.55, 1.9)), (0, .7, thud(70, .2, 18, 2))), big


def _moon(p, d):          # no air: a pluck, felt through the hull
    t = T(.16 * d)
    f = p * (420 + 260 * np.exp(-t * 40))
    return fade(np.sin(TAU * np.cumsum(f) / SR + 1.2 * np.exp(-t * 22) * sine(f * 3.01, t)) * np.exp(-t * 24 / d), .002, .04)


def _mars(p, d):          # rivets
    t = T(.14 * d)
    return fade(np.tanh(2.2 * sine(p * (130 + 210 * np.exp(-t * 48)), t) * np.exp(-t * 28 / d)) + .6 * noise(.14 * d, 400, 2600) * np.exp(-t * 55 / d) + .3 * ping(p * 760, .14 * d, 40 / d, (1, .6), (1, 1.47)), .001, .03)


def _ledger(p, d):        # a bad packet
    t = T(.13 * d)
    f = p * np.where((t * 60 / d).astype(int) % 2, 620, 410) * np.exp(-t * 5)
    return fade(crush(osc(f, t, "square", 2400) * np.exp(-t * 20 / d), 9), .002, .03)


def _rift(p, d):          # arrives before it is fired
    t = T(.18 * d)
    e = np.clip(t / (.1 * d), 0, 1) ** 2 * np.where(t > .1 * d, np.exp(-(t - .1 * d) * 40 / d), 1)
    return fade(osc(p * (260 + 300 * t / d / .18), t, "tri", 2200) * e * (1 + .4 * np.sin(TAU * 40 * t)), .004, .03)


def _lost(p, d):          # buttons on a wooden floor
    return mix(.14 * d, (0, 1, fade(ping(p * 640, .07 * d, 50 / d, (1, .5, .2), (1, 1.9, 3.3)), .001, .01), -.3), (.035 * d, .7, fade(ping(p * 760, .07 * d, 55 / d, (1, .5, .2), (1, 1.9, 3.3)), .001, .01), .3), (0, .5, thud(150 * p, .06 * d, 55 / d)))


def _nofix(p, d):         # black powder
    t = T(.18 * d)
    return fade(np.tanh(2.4 * noise(.18 * d, 160, 2200 * p + 600) * np.exp(-t * 30 / d)) + np.tanh(2 * sine(p * (95 + 160 * np.exp(-t * 40)), t) * np.exp(-t * 22 / d)), .001, .05)


def _queue(p, d):         # a rubber stamp: ka, dunk
    return mix(.16 * d, (0, .4, puff(.03, 600, 3000, 150)), (.04 * d, 1, thud(140 * p, .1 * d, 34 / d, 2.2, 1.2)), (.04 * d, .35, puff(.05, 300, 1800, 80)))


def _sunset(p, d):        # a bingo cage lets go of a ball
    return mix(.17 * d, (0, 1, thud(330 * p, .06 * d, 52 / d, 1.5, .7)), (.03 * d, .28, bell(1175 * p, .13 * d, 18 / d, .8)))


def _haven(p, d):         # an envelope at speed, with a coin in it
    t = T(.13 * d)
    w = tvf(rng.standard_normal(len(t)), lambda u: 600 * p + 0 * u, lambda u: p * (1200 + 3000 * np.exp(-u * 24 / d)), .5) * np.sin(np.pi * np.clip(t / (.13 * d), 0, 1) ** .5)
    return mix(.16 * d, (0, 1, fade(w, .002, .03)), (.02, .25, ping(2050 * p, .13 * d, 30 / d, (1, .5), (1, 1.5))), (0, .4, thud(170 * p, .06 * d, 50 / d)))


def _beta(p, d):          # sound_placeholder_03
    n = [(i * .026 * d, 1, fade(osc(f * p, T(.026 * d), "square", 3000), .001, .004)) for i, f in enumerate((523, 523, 370, 262))]
    return mix(.12 * d, *n)


for _n, _f in (("moon", _moon), ("mars", _mars), ("ledger", _ledger), ("rift", _rift), ("lost", _lost), ("nofix", _nofix), ("queue", _queue), ("sunset", _sunset), ("haven", _haven), ("beta", _beta)): gun_pair(_n, _f)


# ---------------------------------------------------------------- the end of a boss (play/finale.gd)
@sfx(-15)
def boss_charge():
    """1.25 s: everything is pulled in, and then nothing for a blink"""
    t = T(1.25)
    u = np.clip(t / 1.12, 0, 1)
    e = u ** 2.4 * (t < 1.12)
    w = [tvf(rng.standard_normal(len(t)), lambda s: 150 + 500 * s, lambda s: 500 + 5200 * np.clip(s / 1.12, 0, 1) ** 2.2, .6) for _ in "LR"]
    x = osc(55 * 2 ** (2.2 * u ** 1.6), t, "saw", 700 + 2600 * u ** 2)
    return fade(np.stack(w) * e + .35 * x * e * (1 - .35 * np.sin(TAU * np.cumsum(8 + 22 * u) / SR)), .02, .004)


@sfx(-9.5)
def boss_final():
    """the last blast, and one power chord that everybody in the 80s would have signed"""
    d = 3.0
    t = T(d)
    ch = np.zeros((2, len(t)))
    for f, g in ((55, 1), (82.41, .8), (110, .9), (164.81, .55), (220, .5), (329.63, .25)):
        for i, (det, ph) in enumerate(((.996, 0), (1.004, .37))): ch[i] += g * osc(f * det, t, "saw", 900 + 4200 * np.exp(-t * 2.6), ph)
    ch = np.tanh(.8 * ch) * np.clip(t * 90, 0, 1) * np.exp(-t * 1.25)
    blast = boom(2.6, (170, 30), 1.5, 8500, 2.2, 50, 1.5, 9, 2.3, .4, .5, 3.0, [(.2, .6, boom(1.1, (140, 38)), -.35), (.46, .5, boom(1.2, (120, 34)), .35)])
    return fade(verb(mix(d, (0, 1, blast), (.02, .5, ch)), 1.6, .2, tail=.3), .001, .6)


# ---------------------------------------------------------------- output
LOOPS = ("engine", "rain")


def loud(x):
    """loudest 50 ms, with the low end discounted roughly as the ear does"""
    x = np.atleast_2d(x)
    n = x.shape[1] + 4096
    f = np.fft.rfftfreq(n, 1 / SR)
    g = f ** 2 / (f ** 2 + 90.0 ** 2) * np.sqrt((1 + 2.5 * (f / 1700) ** 4) / (1 + (f / 1700) ** 4))
    p = (np.fft.irfft(np.fft.rfft(x, n) * g, n) ** 2).mean(0)
    w = int(.05 * SR)
    c = np.concatenate([[0], np.cumsum(p)])
    return 10 * np.log10(max((c[w:] - c[:-w]).max() / w, 1e-12))


def limit(x, top=.89):
    """soft knee above 60 % of the ceiling"""
    k = .6 * top
    a = np.abs(x)
    return np.sign(x) * np.where(a < k, a, k + (top - k) * np.tanh((a - k) / (top - k)))


def write(name, x, loop=False):
    x = np.atleast_2d(x)
    d = (np.clip(x, -1, 1).T * 32767).round().astype("<i2").tobytes()
    ch = x.shape[0]
    smpl = b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 22676, 60, 0, 0, 0, 1, 0, 0, 0, 0, x.shape[1] - 1, 0, 0) if loop else b""
    body = b"WAVEfmt " + struct.pack("<IHHIIHH", 16, 1, ch, SR, SR * ch * 2, ch * 2, 16) + smpl + b"data" + struct.pack("<I", len(d)) + d
    with open(os.path.join(OUT, name + ".wav"), "wb") as f: f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def main():
    global rng
    os.makedirs(OUT, exist_ok=True)
    print("%-17s %5s %6s %6s %6s %6s" % ("name", "sec", "peak", "loud", "want", "centr"))
    for n in sys.argv[1:] or SFX:
        rng = np.random.default_rng(zlib.crc32(n.encode()))
        x = np.atleast_2d(SFX[n]())
        if n not in LOOPS:
            x = filt(x, 24)
            x = fade(x, .0003, .008)
        else: x = x - x.mean(1, keepdims=True)
        if x.shape[0] == 2 and np.abs(x[0] - x[1]).max() < 1e-6: x = x[:1]
        for _ in range(4): x = limit(x * 10 ** ((LEVEL[n] - loud(x)) / 20))
        write(n, x, n in LOOPS)
        s = np.abs(np.fft.rfft(x.mean(0))) ** 2
        print("%-17s %5.2f %6.1f %6.1f %6.1f %6.0f %s" % (n, x.shape[1] / SR, 20 * np.log10(np.abs(x).max()), loud(x), LEVEL[n],
              (s * np.fft.rfftfreq(x.shape[1], 1 / SR)).sum() / s.sum(), "stereo" if len(x) == 2 else ""))


if __name__ == "__main__": main()
