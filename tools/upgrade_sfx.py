#!/usr/bin/env python3
"""Generates upgraded 44.1 kHz layered SFX (with multi-variant combat/movement
files) directly into assets/sfx/ using Python stdlib + ffmpeg.

Compared to tools/make_placeholder_sfx.py (22.05 kHz raw oscillators), this
synthesizer uses:
  - 44.1 kHz sample rate for crisp transients and metallic highs
  - 2nd-order resonant State-Variable Filters (LP/BP/HP with swept cutoff & Q)
  - FM & modal synthesis for steel blades, parries, bells, plasma, and shields
  - Sub-bass pitch-drop punch + soft-clipping saturation for heavy impacts
  - Category-tailored ffmpeg mastering (EQ, short room/plate tail, soft limiter)
  - 3 distinct variations (_1, _2, _3) for high-frequency combat/movement events

Run from repository root:
    python3 tools/upgrade_sfx.py                 # generate all 58 events (+ variants)
    python3 tools/upgrade_sfx.py parry hit_heavy # regenerate specific events

Any real foley or AI SFX mastered with tools/master_sfx.py simply overwrites
the corresponding file in assets/sfx/.
"""

from __future__ import annotations

import array
import math
import random
import shutil
import subprocess
import sys
import tempfile
import wave
import zlib
from pathlib import Path

RATE = 44100
TWO_PI = 2.0 * math.pi
ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "sfx"

# Events that benefit most from 3 distinct variations (_1, _2, _3).
MULTI_VARIANT = {
    "swing_light", "swing_heavy",
    "hit_light", "hit_heavy", "hit_thump",
    "enemy_hit", "enemy_block", "enemy_death",
    "enemy_windup", "enemy_shot", "turret_fire",
    "jump", "double_jump", "land", "land_hard",
    "dodge", "guard_block", "hero_hurt",
}

# Category-specific ffmpeg post-processing chains.
FX_CHAINS = {
    "impact": "highpass=f=28,equalizer=f=90:t=q:w=1.2:g=3,equalizer=f=3200:t=q:w=1.4:g=2.5,acompressor=threshold=-14dB:ratio=3:attack=2:release=45:makeup=2,alimiter=limit=0.92:attack=1.5:release=35:level=disabled",
    "whoosh": "highpass=f=60,equalizer=f=2400:t=q:w=1.2:g=2,aecho=0.85:0.75:14|29:0.18|0.09,alimiter=limit=0.90:attack=2:release=40:level=disabled",
    "metal": "highpass=f=120,equalizer=f=4800:t=q:w=1.5:g=3,aecho=0.85:0.8:18|37|61:0.28|0.18|0.10,alimiter=limit=0.92:attack=1:release=40:level=disabled",
    "scifi": "highpass=f=40,equalizer=f=1800:t=q:w=1.2:g=2.5,aecho=0.85:0.75:22|47:0.22|0.11,alimiter=limit=0.92:attack=2:release=45:level=disabled",
    "boss": "highpass=f=26,equalizer=f=70:t=q:w=1.1:g=4,aecho=0.85:0.82:28|59|97:0.30|0.20|0.12,acompressor=threshold=-14dB:ratio=3.5:attack=3:release=60:makeup=2,alimiter=limit=0.94:attack=2:release=50:level=disabled",
    "ui": "highpass=f=100,lowpass=f=12000,equalizer=f=3500:t=q:w=1.5:g=1.5,alimiter=limit=0.88:attack=1:release=25:level=disabled",
    "radio": "highpass=f=380,lowpass=f=3400,equalizer=f=1500:t=q:w=1.4:g=4,alimiter=limit=0.88:attack=2:release=30:level=disabled",
    "bell": "highpass=f=90,aecho=0.85:0.88:35|73|119:0.35|0.24|0.14,alimiter=limit=0.90:attack=2:release=50:level=disabled",
}


# --- DSP Primitives ----------------------------------------------------------

def n_samples(seconds: float) -> int:
    return max(1, int(seconds * RATE))


def env_exp(n: int, attack_s: float = 0.002, decay_k: float = 5.0) -> list[float]:
    atk = max(1, min(n, n_samples(attack_s)))
    out = [0.0] * n
    inv_n = 1.0 / max(1, n - 1)
    for i in range(n):
        t = i * inv_n
        v = math.exp(-decay_k * t) * (1.0 - t)
        if i < atk:
            v *= i / atk
        out[i] = v
    return out


def env_swell(n: int, peak_pos: float = 0.35, curve: float = 1.6) -> list[float]:
    out = [0.0] * n
    p = max(0.02, min(0.95, peak_pos))
    inv_n = 1.0 / max(1, n - 1)
    for i in range(n):
        t = i * inv_n
        if t < p:
            v = (t / p) ** 1.4
        else:
            v = ((1.0 - t) / (1.0 - p)) ** curve
        out[i] = v
    return out


def osc(n: int, f0: float, f1: float | None = None, shape: str = "sine", phase0: float = 0.0) -> list[float]:
    f1 = f0 if f1 is None else f1
    ratio = (f1 / f0) if f0 > 0 else 1.0
    inv_n = 1.0 / max(1, n - 1)
    phase = phase0
    out = [0.0] * n
    for i in range(n):
        freq = f0 * (ratio ** (i * inv_n))
        phase += freq / RATE
        frac = phase - math.floor(phase)
        if shape == "sine":
            out[i] = math.sin(TWO_PI * frac)
        elif shape == "tri":
            out[i] = 1.0 - 4.0 * abs(frac - 0.5)
        elif shape == "saw":
            out[i] = 2.0 * frac - 1.0
        elif shape == "square":
            out[i] = 0.7 if frac < 0.5 else -0.7
        elif shape == "soft_sq":
            out[i] = math.tanh(2.4 * math.sin(TWO_PI * frac))
    return out


def fm_tone(n: int, fc0: float, fc1: float, fm_ratio: float, idx0: float, idx1: float = 0.0) -> list[float]:
    inv_n = 1.0 / max(1, n - 1)
    ratio = fc1 / fc0 if fc0 > 0 else 1.0
    pc = 0.0
    pm = 0.0
    out = [0.0] * n
    for i in range(n):
        t = i * inv_n
        fc = fc0 * (ratio ** t)
        idx = idx0 + (idx1 - idx0) * t
        pc += TWO_PI * fc / RATE
        pm += TWO_PI * (fc * fm_ratio) / RATE
        out[i] = math.sin(pc + idx * math.sin(pm))
    return out


def white_noise(n: int, rng: random.Random) -> list[float]:
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def pink_noise(n: int, rng: random.Random) -> list[float]:
    b0 = b1 = b2 = b3 = b4 = b5 = b6 = 0.0
    out = [0.0] * n
    for i in range(n):
        w = rng.uniform(-1.0, 1.0)
        b0 = 0.99886 * b0 + w * 0.0555179
        b1 = 0.99332 * b1 + w * 0.0750759
        b2 = 0.96900 * b2 + w * 0.1538520
        b3 = 0.86650 * b3 + w * 0.3104856
        b4 = 0.55000 * b4 + w * 0.5329522
        b5 = -0.7616 * b5 - w * 0.0168980
        out[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.14
        b6 = w * 0.115926
    return out


def svf(x: list[float], f0: float, f1: float | None = None, q: float = 1.0, mode: str = "lp") -> list[float]:
    """2nd-order Chamberlin State-Variable Filter (lp, bp, hp)."""
    n = len(x)
    f1 = f0 if f1 is None else f1
    ratio = f1 / max(10.0, f0)
    inv_n = 1.0 / max(1, n - 1)
    damp = max(0.08, 1.0 / max(0.5, q))
    low = band = 0.0
    out = [0.0] * n
    for i in range(n):
        fc = min(RATE * 0.42, max(20.0, f0 * (ratio ** (i * inv_n))))
        f = 2.0 * math.sin(math.pi * fc / RATE)
        low += f * band
        high = x[i] - low - damp * band
        band += f * high
        if mode == "lp":
            out[i] = low
        elif mode == "bp":
            out[i] = band
        else:
            out[i] = high
    return out


def saturate(x: list[float], drive: float = 1.8) -> list[float]:
    inv = 1.0 / math.tanh(drive)
    return [math.tanh(v * drive) * inv for v in x]


def mul(a: list[float], b: list[float]) -> list[float]:
    n = min(len(a), len(b))
    return [a[i] * b[i] for i in range(n)]


def scale(a: list[float], g: float) -> list[float]:
    return [v * g for v in a]


def mix(*parts: list[float]) -> list[float]:
    n = max(len(p) for p in parts)
    out = [0.0] * n
    for p in parts:
        for i, v in enumerate(p):
            out[i] += v
    return out


def delay(x: list[float], seconds: float) -> list[float]:
    pad = n_samples(seconds)
    return [0.0] * pad + list(x)


def concat(*parts: list[float], gap_s: float = 0.0) -> list[float]:
    out: list[float] = []
    gap = [0.0] * n_samples(gap_s) if gap_s > 0 else []
    for idx, p in enumerate(parts):
        out.extend(p)
        if gap and idx < len(parts) - 1:
            out.extend(gap)
    return out


def modal_ring(seconds: float, freqs: list[tuple[float, float, float]], rng: random.Random) -> list[float]:
    """Sum of damped metallic partials: list of (freq_hz, amp, decay_k)."""
    n = n_samples(seconds)
    out = [0.0] * n
    inv_n = 1.0 / max(1, n - 1)
    for f, amp, dk in freqs:
        ph = rng.uniform(0.0, TWO_PI)
        step = TWO_PI * f / RATE
        for i in range(n):
            out[i] += amp * math.sin(ph + i * step) * math.exp(-dk * i * inv_n)
    return out


def sub_punch(seconds: float, f0: float, f1: float, decay_k: float = 5.5) -> list[float]:
    n = n_samples(seconds)
    return mul(osc(n, f0, f1, "sine"), env_exp(n, 0.001, decay_k))


# --- Recipes: return (samples, fx_category) ----------------------------------

def r_swing_light(rng: random.Random, v: int):
    d = 0.15 + v * 0.012
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    air = mul(svf(white_noise(n, rng), 900 * det, 4600 * det, q=1.4, mode="bp"), env_swell(n, 0.28, 1.8))
    blade = mul(svf(pink_noise(n, rng), 3200 * det, 1400 * det, q=2.2, mode="bp"), env_exp(n, 0.012, 4.5))
    body = mul(osc(n, 290 * det, 140 * det, "tri"), env_swell(n, 0.22, 2.2))
    return mix(scale(air, 0.9), scale(blade, 0.45), scale(body, 0.22)), "whoosh"


def r_swing_heavy(rng: random.Random, v: int):
    d = 0.28 + v * 0.015
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.06
    whoosh = mul(svf(pink_noise(n, rng), 320 * det, 2600 * det, q=1.3, mode="bp"), env_swell(n, 0.34, 1.6))
    edge = mul(svf(white_noise(n, rng), 2800 * det, 900 * det, q=2.0, mode="bp"), env_swell(n, 0.42, 2.2))
    weight = mul(osc(n, 165 * det, 68 * det, "sine"), env_swell(n, 0.25, 2.0))
    return saturate(mix(scale(whoosh, 1.1), scale(edge, 0.4), scale(weight, 0.55)), 1.5), "whoosh"


def r_swing_super(rng: random.Random, v: int):
    d = 0.62
    n = n_samples(d)
    roar = mul(svf(pink_noise(n, rng), 260, 4200, q=1.6, mode="bp"), env_swell(n, 0.32, 1.5))
    rise = mul(fm_tone(n, 110, 520, 2.0, 2.5, 0.6), env_swell(n, 0.45, 1.8))
    sub = sub_punch(0.35, 130, 40, 3.2)
    return saturate(mix(scale(roar, 1.0), scale(rise, 0.42), scale(sub, 0.85)), 1.9), "boss"


def r_flame_dash(rng: random.Random, v: int):
    d = 0.36
    n = n_samples(d)
    ignite = mul(svf(white_noise(n, rng), 5200, 650, q=1.1, mode="lp"), env_exp(n, 0.003, 3.6))
    fire_roar = mul(svf(pink_noise(n, rng), 380, 1400, q=1.5, mode="bp"), env_swell(n, 0.16, 1.7))
    crackle = mul(svf(white_noise(n, rng), 4500, 2800, q=2.5, mode="hp"), env_exp(n, 0.002, 5.5))
    thump = sub_punch(0.14, 155, 48, 5.5)
    return saturate(mix(scale(ignite, 0.85), scale(fire_roar, 0.8), scale(crackle, 0.3), scale(thump, 0.85)), 1.8), "impact"


def r_sakura_wave(rng: random.Random, v: int):
    d = 0.48
    n = n_samples(d)
    slash = mul(svf(white_noise(n, rng), 1800, 6800, q=1.8, mode="bp"), env_swell(n, 0.18, 1.9))
    steel = modal_ring(0.42, [(1318, 0.35, 5.0), (1975, 0.25, 6.0), (2793, 0.18, 7.5), (4186, 0.12, 9.0)], rng)
    sweep = mul(fm_tone(n, 660, 1320, 1.5, 1.8, 0.2), env_exp(n, 0.008, 4.2))
    return mix(scale(slash, 0.85), scale(steel, 0.5), scale(sweep, 0.32)), "metal"


def r_smoke_vanish(rng: random.Random, v: int):
    d = 0.34
    n = n_samples(d)
    pop = sub_punch(0.09, 210, 65, 7.0)
    puff = mul(svf(pink_noise(n, rng), 2600, 320, q=0.9, mode="lp"), env_exp(n, 0.005, 3.4))
    wisp = mul(svf(white_noise(n, rng), 3400, 1200, q=1.8, mode="bp"), env_exp(n, 0.015, 4.2))
    return mix(scale(pop, 0.75), scale(puff, 0.95), scale(wisp, 0.35)), "whoosh"


def r_star_throw(rng: random.Random, v: int):
    d = 0.22
    n = n_samples(d)
    flick = mul(svf(white_noise(n_samples(0.07), rng), 4200, 2200, q=1.8, mode="hp"), env_exp(n_samples(0.07), 0.001, 6.5))
    whir = modal_ring(0.20, [(2637, 0.3, 6.0), (3951, 0.2, 7.0), (5274, 0.12, 8.5)], rng)
    return mix(scale(flick, 0.8), delay(scale(flick, 0.55), 0.038), delay(scale(flick, 0.38), 0.074), scale(whir, 0.55)), "metal"


def r_plasma_beam(rng: random.Random, v: int):
    d = 0.52
    n = n_samples(d)
    zap = mul(fm_tone(n, 1650, 210, 2.71, 4.5, 0.8), env_exp(n, 0.002, 3.2))
    sizzle = mul(svf(white_noise(n, rng), 4800, 1600, q=1.6, mode="bp"), env_exp(n, 0.002, 3.0))
    core = sub_punch(0.32, 220, 62, 3.8)
    return saturate(mix(scale(zap, 0.65), scale(sizzle, 0.55), scale(core, 0.85)), 2.2), "scifi"


def r_emp_pulse(rng: random.Random, v: int):
    d = 0.62
    n = n_samples(d)
    boom = sub_punch(0.55, 150, 34, 3.0)
    sweep = mul(fm_tone(n, 240, 2200, 1.414, 3.5, 0.4), env_swell(n, 0.14, 2.4))
    arc = mul(svf(white_noise(n, rng), 3600, 5800, q=2.0, mode="hp"), env_exp(n, 0.003, 5.2))
    return saturate(mix(scale(boom, 1.0), scale(sweep, 0.45), scale(arc, 0.4)), 1.9), "scifi"


def r_hover(rng: random.Random, v: int):
    d = 0.38
    n = n_samples(d)
    jet = mul(svf(pink_noise(n, rng), 700, 2100, q=1.3, mode="bp"), env_swell(n, 0.25, 1.4))
    turbine = mul(fm_tone(n, 230, 310, 2.0, 1.1, 0.7), env_swell(n, 0.3, 1.5))
    return mix(scale(jet, 0.85), scale(turbine, 0.32)), "scifi"


def r_hit_light(rng: random.Random, v: int):
    d = 0.11 + v * 0.008
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.09
    crack = mul(svf(white_noise(n_samples(0.045), rng), 4200 * det, 900, q=1.3, mode="bp"), env_exp(n_samples(0.045), 0.0006, 7.5))
    punch = sub_punch(d, 280 * det, 78 * det, 7.2)
    slap = mul(svf(pink_noise(n, rng), 1800 * det, 360, q=1.0, mode="lp"), env_exp(n, 0.0008, 6.2))
    return saturate(mix(scale(crack, 0.85), scale(punch, 0.85), scale(slap, 0.7)), 1.9), "impact"


def r_hit_heavy(rng: random.Random, v: int):
    d = 0.24 + v * 0.015
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    snap = mul(svf(white_noise(n_samples(0.06), rng), 5200 * det, 700, q=1.4, mode="bp"), env_exp(n_samples(0.06), 0.0005, 6.5))
    crunch = mul(svf(pink_noise(n, rng), 2600 * det, 240, q=1.1, mode="lp"), env_exp(n, 0.001, 4.2))
    thud = sub_punch(d, 175 * det, 42 * det, 4.5)
    bite = mul(fm_tone(n_samples(0.09), 420 * det, 110 * det, 1.7, 3.2, 0.4), env_exp(n_samples(0.09), 0.0005, 7.0))
    return saturate(mix(scale(snap, 0.9), scale(crunch, 0.85), scale(thud, 1.1), scale(bite, 0.35)), 2.4), "impact"


def r_hit_thump(rng: random.Random, v: int):
    d = 0.25 + v * 0.01
    det = 1.0 + (v - 1) * 0.06
    sub = sub_punch(d, 125 * det, 34 * det, 4.2)
    chest = mul(svf(pink_noise(n_samples(0.08), rng), 650 * det, 140, q=1.2, mode="lp"), env_exp(n_samples(0.08), 0.001, 5.5))
    return saturate(mix(scale(sub, 1.15), scale(chest, 0.6)), 1.8), "impact"


def r_slam(rng: random.Random, v: int):
    d = 0.45
    n = n_samples(d)
    boom = sub_punch(d, 115, 32, 3.4)
    debris = mul(svf(pink_noise(n, rng), 1800, 180, q=1.1, mode="lp"), env_exp(n, 0.002, 3.2))
    crack = mul(svf(white_noise(n_samples(0.08), rng), 3600, 800, q=1.5, mode="bp"), env_exp(n_samples(0.08), 0.001, 6.0))
    return saturate(mix(scale(boom, 1.15), scale(debris, 0.9), scale(crack, 0.65)), 2.2), "boss"


def r_jump(rng: random.Random, v: int):
    d = 0.13 + v * 0.008
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.06
    push = mul(svf(pink_noise(n, rng), 450 * det, 1800 * det, q=1.2, mode="bp"), env_exp(n, 0.004, 5.0))
    lift = mul(osc(n, 210 * det, 440 * det, "tri"), env_exp(n, 0.003, 4.8))
    return mix(scale(push, 0.75), scale(lift, 0.48)), "whoosh"


def r_double_jump(rng: random.Random, v: int):
    d = 0.19 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.06
    air = mul(svf(white_noise(n, rng), 1600 * det, 5200 * det, q=1.6, mode="bp"), env_exp(n, 0.005, 4.2))
    chirp = mul(osc(n, 360 * det, 820 * det, "tri"), env_exp(n, 0.002, 4.5))
    shimmer = mul(osc(n, 720 * det, 1480 * det, "sine"), env_exp(n, 0.004, 5.5))
    return mix(scale(air, 0.7), scale(chirp, 0.42), scale(shimmer, 0.24)), "whoosh"


def r_land(rng: random.Random, v: int):
    d = 0.095 + v * 0.008
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.09
    scuff = mul(svf(pink_noise(n, rng), 1100 * det, 220, q=1.1, mode="lp"), env_exp(n, 0.001, 6.2))
    step = sub_punch(0.065, 130 * det, 48 * det, 7.5)
    return mix(scale(scuff, 0.85), scale(step, 0.65)), "impact"


def r_land_hard(rng: random.Random, v: int):
    d = 0.27 + v * 0.015
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    thud = sub_punch(d, 120 * det, 36 * det, 4.4)
    gravel = mul(svf(pink_noise(n, rng), 2200 * det, 260, q=1.2, mode="lp"), env_exp(n, 0.001, 4.0))
    return saturate(mix(scale(thud, 1.0), scale(gravel, 0.85)), 1.9), "impact"


def r_dodge(rng: random.Random, v: int):
    d = 0.20 + v * 0.012
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.08
    cloth = mul(svf(pink_noise(n, rng), 550 * det, 2400 * det, q=1.3, mode="bp"), env_swell(n, 0.28, 1.8))
    air = mul(svf(white_noise(n, rng), 2600 * det, 900 * det, q=1.6, mode="bp"), env_swell(n, 0.35, 2.2))
    return mix(scale(cloth, 0.9), scale(air, 0.45)), "whoosh"


def r_guard_block(rng: random.Random, v: int):
    d = 0.20 + v * 0.01
    det = 1.0 + (v - 1) * 0.07
    clank = modal_ring(d, [(780 * det, 0.45, 5.5), (1245 * det, 0.35, 6.2), (1980 * det, 0.25, 7.0), (3110 * det, 0.16, 8.5)], rng)
    impact = mul(svf(white_noise(n_samples(0.045), rng), 3600, 900, q=1.5, mode="bp"), env_exp(n_samples(0.045), 0.0006, 7.0))
    thud = sub_punch(0.08, 190 * det, 70, 6.5)
    return saturate(mix(scale(clank, 0.85), scale(impact, 0.65), scale(thud, 0.55)), 1.6), "metal"


def r_parry(rng: random.Random, v: int):
    d = 0.58
    ring = modal_ring(d, [
        (1760, 0.48, 3.8),
        (2640, 0.34, 4.4),
        (3520, 0.24, 5.2),
        (4698, 0.18, 6.4),
        (6271, 0.12, 7.5),
    ], rng)
    flash = mul(svf(white_noise(n_samples(0.075), rng), 5800, 2200, q=1.4, mode="hp"), env_exp(n_samples(0.075), 0.0005, 5.5))
    punch = sub_punch(0.11, 240, 65, 6.0)
    return saturate(mix(scale(ring, 0.9), scale(flash, 0.7), scale(punch, 0.65)), 1.7), "metal"


def r_ledge_grab(rng: random.Random, v: int):
    d = 0.085
    n = n_samples(d)
    scrape = mul(svf(pink_noise(n, rng), 2400, 600, q=1.4, mode="bp"), env_exp(n, 0.001, 6.5))
    knock = sub_punch(0.05, 220, 95, 8.0)
    return mix(scale(scrape, 0.75), scale(knock, 0.55)), "impact"


def r_ledge_climb(rng: random.Random, v: int):
    d = 0.24
    n = n_samples(d)
    scuff = mul(svf(pink_noise(n, rng), 700, 1900, q=1.2, mode="bp"), env_swell(n, 0.3, 2.0))
    step, _ = r_land(rng, 0)
    return mix(scale(scuff, 0.8), delay(scale(step, 0.65), 0.12)), "whoosh"


def r_hero_hurt(rng: random.Random, v: int):
    d = 0.22 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    hit, _ = r_hit_light(rng, v)
    sting = mul(fm_tone(n, 320 * det, 105 * det, 1.5, 2.4, 0.4), env_exp(n, 0.001, 4.5))
    return saturate(mix(scale(hit, 0.9), scale(sting, 0.55)), 1.9), "impact"


def r_hero_death(rng: random.Random, v: int):
    d = 1.05
    n = n_samples(d)
    hit, _ = r_hit_heavy(rng, 0)
    fall = mul(fm_tone(n, 330, 52, 1.5, 2.8, 0.5), env_exp(n, 0.005, 2.4))
    sub = sub_punch(0.85, 110, 30, 2.2)
    return saturate(mix(scale(hit, 0.85), scale(fall, 0.55), scale(sub, 0.85)), 1.8), "boss"


def r_hero_switch(rng: random.Random, v: int):
    a = mul(osc(n_samples(0.065), 587.3, 587.3, "tri"), env_exp(n_samples(0.065), 0.002, 3.8))
    b = mul(osc(n_samples(0.14), 880.0, 880.0, "tri"), env_exp(n_samples(0.14), 0.002, 4.2))
    b_hi = mul(osc(n_samples(0.14), 1760.0, 1760.0, "sine"), env_exp(n_samples(0.14), 0.002, 5.5))
    swish = mul(svf(white_noise(n_samples(0.18), rng), 1800, 4600, q=1.6, mode="bp"), env_swell(n_samples(0.18), 0.3, 2.0))
    return mix(concat(scale(a, 0.45), mix(scale(b, 0.5), scale(b_hi, 0.22))), scale(swish, 0.42)), "ui"


def r_pickup(rng: random.Random, v: int):
    notes = [784.0, 987.8, 1174.7, 1568.0]
    parts = []
    for i, f in enumerate(notes):
        dur = 0.065 if i < 3 else 0.18
        n = n_samples(dur)
        tone = mix(scale(osc(n, f, f, "tri"), 0.55), scale(osc(n, f * 2.0, f * 2.0, "sine"), 0.25))
        parts.append(delay(mul(tone, env_exp(n, 0.002, 4.0 if i < 3 else 3.2)), i * 0.052))
    return mix(*parts), "ui"


def r_heal(rng: random.Random, v: int):
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]
    parts = []
    for i, f in enumerate(notes):
        dur = 0.26
        n = n_samples(dur)
        chime = mix(scale(osc(n, f, f, "sine"), 0.5), scale(osc(n, f * 2.0, f * 2.0, "tri"), 0.22))
        parts.append(delay(mul(chime, env_exp(n, 0.008, 3.8)), i * 0.058))
    sparkle = mul(svf(white_noise(n_samples(0.45), rng), 5200, 7600, q=2.0, mode="hp"), env_swell(n_samples(0.45), 0.35, 1.8))
    return mix(*parts, scale(sparkle, 0.16)), "bell"


def r_level_up(rng: random.Random, v: int):
    arp = [523.25, 659.25, 783.99, 1046.5]
    parts = []
    for i, f in enumerate(arp):
        n = n_samples(0.14)
        t = mix(scale(osc(n, f, f, "tri"), 0.5), scale(osc(n, f * 2.0, f * 2.0, "sine"), 0.28))
        parts.append(delay(mul(t, env_exp(n, 0.003, 3.2)), i * 0.07))
    chord_n = n_samples(0.68)
    chord = mix(
        scale(osc(chord_n, 1046.5, 1046.5, "tri"), 0.42),
        scale(osc(chord_n, 1318.5, 1318.5, "tri"), 0.34),
        scale(osc(chord_n, 1568.0, 1568.0, "sine"), 0.28),
        scale(osc(chord_n, 523.25, 523.25, "sine"), 0.32),
    )
    parts.append(delay(mul(chord, env_exp(chord_n, 0.008, 2.8)), 0.28))
    return mix(*parts), "bell"


def r_ember_full(rng: random.Random, v: int):
    d = 0.42
    n = n_samples(d)
    rise = mul(fm_tone(n, 440, 880, 1.5, 2.2, 0.3), env_swell(n, 0.32, 2.0))
    fifth = mul(osc(n, 659.25, 1318.5, "tri"), env_swell(n, 0.38, 2.2))
    ember = mul(svf(white_noise(n, rng), 2400, 5800, q=1.8, mode="bp"), env_swell(n, 0.28, 2.0))
    return mix(scale(rise, 0.55), scale(fifth, 0.4), scale(ember, 0.35)), "bell"


def r_enemy_windup(rng: random.Random, v: int):
    d = 0.18 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    cue = mul(fm_tone(n, 240 * det, 460 * det, 2.0, 2.0, 0.6), env_swell(n, 0.55, 1.5))
    click = mul(svf(white_noise(n_samples(0.03), rng), 3200, 1800, q=2.0, mode="bp"), env_exp(n_samples(0.03), 0.001, 6.0))
    return mix(scale(cue, 0.65), scale(click, 0.35)), "scifi"


def r_enemy_hit(rng: random.Random, v: int):
    d = 0.14 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.08
    body = sub_punch(d, 210 * det, 68 * det, 6.0)
    thwack = mul(svf(pink_noise(n, rng), 2200 * det, 340, q=1.2, mode="lp"), env_exp(n, 0.001, 5.8))
    return saturate(mix(scale(body, 0.85), scale(thwack, 0.85)), 1.8), "impact"


def r_enemy_block(rng: random.Random, v: int):
    d = 0.22 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    shield = mul(fm_tone(n, 290 * det, 210 * det, 2.41, 3.6, 0.6), env_exp(n, 0.001, 4.4))
    spark = mul(svf(white_noise(n_samples(0.08), rng), 4400 * det, 1800, q=1.8, mode="hp"), env_exp(n_samples(0.08), 0.001, 5.5))
    return saturate(mix(scale(shield, 0.72), scale(spark, 0.55)), 1.9), "scifi"


def r_aegis_break(rng: random.Random, v: int):
    d = 0.64
    n = n_samples(d)
    shatter = modal_ring(0.55, [
        (1480, 0.32, 4.5), (2110, 0.28, 5.2), (2890, 0.24, 5.8),
        (3720, 0.20, 6.5), (4950, 0.16, 7.2), (6180, 0.12, 8.0),
    ], rng)
    burst = mul(svf(white_noise(n, rng), 4800, 900, q=1.2, mode="hp"), env_exp(n, 0.001, 3.8))
    drop = mul(fm_tone(n, 880, 95, 1.8, 4.0, 0.5), env_exp(n, 0.001, 3.4))
    punch = sub_punch(0.28, 150, 38, 4.0)
    return saturate(mix(scale(shatter, 0.7), scale(burst, 0.65), scale(drop, 0.55), scale(punch, 0.9)), 2.0), "boss"


def r_enemy_death(rng: random.Random, v: int):
    d = 0.48 + v * 0.02
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    hit, _ = r_hit_heavy(rng, v)
    down = mul(fm_tone(n, 260 * det, 58 * det, 1.6, 2.6, 0.4), env_exp(n, 0.003, 3.2))
    thud = delay(sub_punch(0.2, 115 * det, 36, 4.8), 0.22)
    return saturate(mix(scale(hit, 0.8), scale(down, 0.55), scale(thud, 0.7)), 1.9), "impact"


def r_enemy_shot(rng: random.Random, v: int):
    d = 0.14 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.08
    pew = mul(fm_tone(n, 1480 * det, 260 * det, 1.5, 2.8, 0.4), env_exp(n, 0.001, 5.2))
    pop = mul(svf(white_noise(n_samples(0.04), rng), 3600, 1200, q=1.5, mode="bp"), env_exp(n_samples(0.04), 0.0008, 7.0))
    return saturate(mix(scale(pew, 0.68), scale(pop, 0.5)), 1.6), "scifi"


def r_shock_slam(rng: random.Random, v: int):
    slam, _ = r_slam(rng, v)
    d = 0.52
    n = n_samples(d)
    zap = mul(fm_tone(n, 1200, 180, 3.1, 4.5, 0.6), env_exp(n, 0.002, 3.8))
    crackle = mul(svf(white_noise(n, rng), 3800, 1400, q=1.8, mode="hp"), env_exp(n, 0.002, 4.2))
    return saturate(mix(scale(slam, 0.95), scale(zap, 0.45), scale(crackle, 0.42)), 2.1), "boss"


def r_turret_fire(rng: random.Random, v: int):
    d = 0.15 + v * 0.01
    n = n_samples(d)
    det = 1.0 + (v - 1) * 0.07
    bolt = mul(fm_tone(n, 2100 * det, 340 * det, 2.2, 3.2, 0.5), env_exp(n, 0.001, 4.8))
    mech = mul(svf(white_noise(n_samples(0.05), rng), 4200, 1000, q=1.4, mode="bp"), env_exp(n_samples(0.05), 0.0008, 6.5))
    punch = sub_punch(0.07, 220 * det, 75, 7.0)
    return saturate(mix(scale(bolt, 0.62), scale(mech, 0.55), scale(punch, 0.55)), 1.8), "scifi"


def r_turret_cut(rng: random.Random, v: int):
    d = 0.72
    slash = mul(svf(white_noise(n_samples(0.16), rng), 2400, 7200, q=1.8, mode="bp"), env_exp(n_samples(0.16), 0.001, 4.0))
    clang = modal_ring(d, [(587, 0.42, 3.5), (932, 0.34, 4.2), (1490, 0.25, 5.0), (2410, 0.16, 6.2)], rng)
    hit, _ = r_hit_heavy(rng, 0)
    return saturate(mix(scale(slash, 0.85), delay(scale(clang, 0.85), 0.04), delay(scale(hit, 0.75), 0.08)), 1.9), "metal"


def r_van_rev(rng: random.Random, v: int):
    d = 0.95
    n = n_samples(d)
    eng = fm_tone(n, 58, 155, 2.0, 2.4, 3.8)
    rumble = svf(pink_noise(n, rng), 180, 950, q=1.4, mode="lp")
    out = [0.0] * n
    env = env_swell(n, 0.62, 1.4)
    for i in range(n):
        wob = 0.78 + 0.22 * math.sin(TWO_PI * 16.0 * (i / RATE))
        out[i] = (eng[i] * 0.65 + rumble[i] * 0.6) * wob * env[i]
    return saturate(out, 2.0), "boss"


def r_van_impact(rng: random.Random, v: int):
    d = 0.78
    n = n_samples(d)
    boom = sub_punch(d, 95, 28, 2.8)
    crunch = mul(svf(pink_noise(n, rng), 4200, 240, q=1.2, mode="lp"), env_exp(n, 0.001, 3.0))
    metal = modal_ring(0.55, [(310, 0.35, 4.5), (540, 0.28, 5.2), (890, 0.22, 6.0), (1420, 0.15, 7.0)], rng)
    return saturate(mix(scale(boom, 1.15), scale(crunch, 0.95), scale(metal, 0.65)), 2.4), "boss"


def r_van_destroyed(rng: random.Random, v: int):
    d = 1.35
    n = n_samples(d)
    boom = sub_punch(d, 85, 24, 2.2)
    blast = mul(svf(pink_noise(n, rng), 3600, 150, q=1.0, mode="lp"), env_exp(n, 0.001, 2.3))
    shrapnel = delay(mul(svf(white_noise(n_samples(0.75), rng), 3200, 800, q=1.4, mode="hp"), env_exp(n_samples(0.75), 0.01, 3.4)), 0.14)
    metal = delay(modal_ring(0.7, [(420, 0.3, 4.0), (760, 0.22, 4.8), (1290, 0.16, 5.5)], rng), 0.08)
    return saturate(mix(scale(boom, 1.2), scale(blast, 1.0), scale(shrapnel, 0.55), scale(metal, 0.5)), 2.3), "boss"


def r_van_crash(rng: random.Random, v: int):
    d = 1.35
    n = n_samples(d)
    scrape = mul(svf(pink_noise(n, rng), 3400, 750, q=1.8, mode="bp"), env_swell(n, 0.25, 1.2))
    whine = mul(fm_tone(n, 920, 115, 1.5, 2.2, 0.8), env_exp(n, 0.02, 2.2))
    grind = mul(svf(white_noise(n, rng), 1800, 420, q=2.5, mode="bp"), env_exp(n, 0.04, 1.8))
    return saturate(mix(scale(scrape, 0.85), scale(whine, 0.42), scale(grind, 0.5)), 1.9), "boss"


def r_overcharge(rng: random.Random, v: int):
    d = 0.88
    n = n_samples(d)
    charge = mul(fm_tone(n, 95, 420, 2.5, 1.5, 4.2), env_swell(n, 0.72, 2.0))
    buzz = mul(svf(white_noise(n, rng), 800, 5200, q=2.0, mode="bp"), env_swell(n, 0.75, 2.4))
    return saturate(mix(scale(charge, 0.72), scale(buzz, 0.52)), 1.9), "scifi"


def r_boss_card(rng: random.Random, v: int):
    d = 0.95
    n = n_samples(d)
    boom = sub_punch(d, 105, 30, 2.8)
    impact = mul(svf(pink_noise(n, rng), 5400, 320, q=1.1, mode="lp"), env_exp(n, 0.001, 4.2))
    brass = modal_ring(0.85, [(110, 0.45, 2.5), (165, 0.32, 3.0), (220, 0.25, 3.4), (330, 0.18, 4.2)], rng)
    return saturate(mix(scale(boom, 1.15), scale(impact, 0.7), scale(brass, 0.55)), 2.0), "boss"


def r_poise_break(rng: random.Random, v: int):
    d = 0.65
    crack = mul(svf(white_noise(n_samples(0.08), rng), 4200, 1200, q=1.5, mode="hp"), env_exp(n_samples(0.08), 0.0008, 5.5))
    gong = modal_ring(d, [(293.7, 0.46, 3.0), (440.0, 0.34, 3.6), (739.9, 0.24, 4.4), (1174.7, 0.16, 5.5)], rng)
    punch = sub_punch(0.24, 150, 42, 4.2)
    return saturate(mix(scale(crack, 0.8), scale(gong, 0.85), scale(punch, 0.85)), 1.9), "boss"


def r_horn(rng: random.Random, v: int):
    d = 1.25
    n = n_samples(d)
    env = env_swell(n, 0.12, 1.0)
    a = svf(osc(n, 185, 178, "saw"), 1200, 900, q=1.4, mode="lp")
    b = svf(osc(n, 233, 224, "saw"), 1400, 1000, q=1.4, mode="lp")
    sub = osc(n, 92.5, 89, "tri")
    return saturate(mul(mix(scale(a, 0.55), scale(b, 0.45), scale(sub, 0.5)), env), 1.7), "boss"


def r_bell_toll(rng: random.Random, v: int):
    d = 2.2
    ring = modal_ring(d, [
        (196.0, 0.52, 2.2),
        (392.0, 0.34, 2.8),
        (466.2, 0.28, 3.1),
        (587.3, 0.18, 3.8),
        (784.0, 0.14, 4.4),
        (1174.7, 0.08, 5.6),
    ], rng)
    strike = mul(svf(pink_noise(n_samples(0.05), rng), 1800, 400, q=1.2, mode="bp"), env_exp(n_samples(0.05), 0.001, 6.5))
    return mix(scale(ring, 0.9), scale(strike, 0.45)), "bell"


def r_small_bell(rng: random.Random, v: int):
    d = 1.55
    ring = modal_ring(d, [
        (2093.0, 0.45, 3.8),
        (4186.0, 0.28, 4.8),
        (5588.0, 0.18, 5.8),
        (1046.5, 0.15, 3.2),
    ], rng)
    ping = mul(svf(white_noise(n_samples(0.02), rng), 6000, 3500, q=2.0, mode="hp"), env_exp(n_samples(0.02), 0.0005, 8.0))
    return mix(scale(ring, 0.85), scale(ping, 0.25)), "bell"


def r_ui_move(rng: random.Random, v: int):
    n = n_samples(0.042)
    tick = mul(osc(n, 1180, 1340, "tri"), env_exp(n, 0.001, 7.5))
    click = mul(svf(white_noise(n_samples(0.012), rng), 4200, 2400, q=1.8, mode="bp"), env_exp(n_samples(0.012), 0.0005, 9.0))
    return mix(scale(tick, 0.48), scale(click, 0.32)), "ui"


def r_ui_accept(rng: random.Random, v: int):
    n1, n2 = n_samples(0.05), n_samples(0.13)
    a = mul(mix(scale(osc(n1, 880, 880, "tri"), 0.55), scale(osc(n1, 1760, 1760, "sine"), 0.2)), env_exp(n1, 0.001, 5.0))
    b = mul(mix(scale(osc(n2, 1318.5, 1318.5, "tri"), 0.55), scale(osc(n2, 2637, 2637, "sine"), 0.22)), env_exp(n2, 0.001, 4.5))
    return mix(a, delay(b, 0.042)), "ui"


def r_ui_back(rng: random.Random, v: int):
    n1, n2 = n_samples(0.05), n_samples(0.12)
    a = mul(osc(n1, 880, 820, "tri"), env_exp(n1, 0.001, 5.2))
    b = mul(osc(n2, 587.3, 523.3, "tri"), env_exp(n2, 0.001, 4.8))
    return mix(scale(a, 0.55), delay(scale(b, 0.55), 0.042)), "ui"


def r_menu_open(rng: random.Random, v: int):
    d = 0.16
    n = n_samples(d)
    tone = mul(osc(n, 330, 880, "tri"), env_exp(n, 0.006, 4.2))
    air = mul(svf(white_noise(n, rng), 1400, 4200, q=1.5, mode="bp"), env_swell(n, 0.3, 2.0))
    return mix(scale(tone, 0.55), scale(air, 0.32)), "ui"


def r_menu_close(rng: random.Random, v: int):
    d = 0.16
    n = n_samples(d)
    tone = mul(osc(n, 880, 330, "tri"), env_exp(n, 0.006, 4.2))
    air = mul(svf(white_noise(n, rng), 3600, 1000, q=1.5, mode="bp"), env_swell(n, 0.3, 2.0))
    return mix(scale(tone, 0.55), scale(air, 0.32)), "ui"


def r_equip(rng: random.Random, v: int):
    click = mul(svf(white_noise(n_samples(0.032), rng), 4500, 1400, q=1.6, mode="bp"), env_exp(n_samples(0.032), 0.0006, 7.5))
    latch = sub_punch(0.045, 260, 110, 8.0)
    clink = modal_ring(0.24, [(1480, 0.38, 5.5), (2220, 0.26, 6.2), (3330, 0.15, 7.5)], rng)
    return mix(scale(click, 0.65), scale(latch, 0.5), delay(scale(clink, 0.6), 0.022)), "metal"


def r_comm(rng: random.Random, v: int):
    click = mul(svf(white_noise(n_samples(0.022), rng), 3200, 1800, q=1.6, mode="hp"), env_exp(n_samples(0.022), 0.0005, 8.0))
    hiss = mul(svf(white_noise(n_samples(0.18), rng), 2200, 1800, q=1.2, mode="bp"), env_exp(n_samples(0.18), 0.008, 3.0))
    b1 = mul(osc(n_samples(0.045), 1320, 1320, "sine"), env_exp(n_samples(0.045), 0.003, 3.5))
    b2 = mul(osc(n_samples(0.06), 1760, 1760, "sine"), env_exp(n_samples(0.06), 0.003, 4.0))
    return mix(scale(click, 0.7), delay(scale(hiss, 0.35), 0.01), delay(concat(scale(b1, 0.45), scale(b2, 0.45), gap_s=0.02), 0.045)), "radio"


def r_static(rng: random.Random, v: int):
    d = 0.32
    n = n_samples(d)
    noise = svf(white_noise(n, rng), 2600, 1800, q=1.1, mode="bp")
    gate = osc(n, 49, 29, "square")
    env = env_exp(n, 0.002, 2.2)
    out = [noise[i] * (0.55 + 0.45 * (1.0 if gate[i] >= 0 else -0.3)) * env[i] for i in range(n)]
    return out, "radio"


def r_phone_ring(rng: random.Random, v: int):
    d = 0.42
    n = n_samples(d)
    a = osc(n, 840, 840, "sine")
    b = osc(n, 1055, 1055, "sine")
    trill = osc(n, 22, 22, "sine")
    env = env_swell(n, 0.15, 0.8)
    burst = [(a[i] + b[i]) * (0.58 + 0.42 * (1.0 if trill[i] >= 0 else 0.0)) * env[i] * 0.38 for i in range(n)]
    return mix(burst, delay(burst, 0.62)), "radio"


def r_talk(rng: random.Random, v: int):
    n = n_samples(0.052)
    blip = mul(osc(n, 510, 630, "tri"), env_exp(n, 0.003, 5.5))
    soft = mul(osc(n, 1020, 1260, "sine"), env_exp(n, 0.003, 7.0))
    return mix(scale(blip, 0.55), scale(soft, 0.18)), "ui"


RECIPES = {name[2:]: fn for name, fn in globals().items() if name.startswith("r_") and callable(fn)}


def write_and_master(samples: list[float], fx_key: str, dst: Path) -> None:
    peak = max((abs(v) for v in samples), default=1.0) or 1.0
    scale_k = 0.92 / peak
    fade = min(n_samples(0.005), len(samples))
    pcm = array.array("h")
    n = len(samples)
    for i, v in enumerate(samples):
        s = v * scale_k
        if i >= n - fade:
            s *= (n - 1 - i) / max(1, fade)
        pcm.append(max(-32767, min(32767, int(s * 32767.0))))

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_path = Path(tmp.name)
    try:
        with wave.open(str(tmp_path), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm.tobytes())

        chain = FX_CHAINS[fx_key]
        res = subprocess.run(
            [
                "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
                "-i", str(tmp_path),
                "-af", chain,
                "-ar", str(RATE), "-ac", "1", "-c:a", "pcm_s16le",
                str(dst),
            ],
            capture_output=True,
            text=True,
        )
        if res.returncode != 0:
            raise RuntimeError(f"ffmpeg error on {dst.name}: {res.stderr.strip()}")
    finally:
        tmp_path.unlink(missing_ok=True)


def main(names: list[str]) -> int:
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is required on PATH.")
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    unknown = [n for n in names if n not in RECIPES]
    if unknown:
        sys.exit("Unknown event(s): " + ", ".join(unknown))

    targets = names or sorted(RECIPES)
    total = 0
    for name in targets:
        variants = 3 if name in MULTI_VARIANT else 1
        for v in range(variants):
            seed = zlib.crc32(f"{name}:{v}".encode())
            rng = random.Random(seed)
            samples, fx_key = RECIPES[name](rng, v)
            suffix = "" if v == 0 else f"_{v + 1}"
            dst = OUT_DIR / f"{name}{suffix}.wav"
            write_and_master(samples, fx_key, dst)
            total += 1
        var_note = f" (x{variants} variants)" if variants > 1 else ""
        print(f"  {name:<16}{var_note}")

    print(f"Generated {total} mastered 44.1 kHz WAV file(s) in {OUT_DIR.relative_to(ROOT)}/.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
