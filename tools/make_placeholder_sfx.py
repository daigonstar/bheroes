#!/usr/bin/env python3
"""Synthesises the placeholder sound effects in assets/sfx/placeholder/.

These are stand-ins so the game has audible feedback until real sounds
exist. Every sound is built from a few simple ingredients (a tone that slides
in pitch, filtered noise, a volume envelope), so the recipes below are easy
to tweak: change a number, re-run, and listen in the game.

Run from the repository root:

    python3 tools/make_placeholder_sfx.py            # writes every sound
    python3 tools/make_placeholder_sfx.py jump land  # only these

Needs Python 3.10+ and numpy (pip install numpy).

You never have to touch this to use your own sounds: drop a file named
after the event in assets/sfx/ (for example assets/sfx/jump.wav) and the game
uses it instead of the placeholder. See docs/dev/sound-effects.md.
"""

from __future__ import annotations

import sys
import wave
import zlib
from pathlib import Path

import numpy as np

RATE = 22050  # samples per second; plenty for chunky retro effects
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx" / "placeholder"
rng = np.random.default_rng(1993)


# --- Ingredients -------------------------------------------------------------

def _n(seconds: float) -> int:
    return max(1, int(seconds * RATE))


def env(seconds: float, attack: float = 0.005, curve: float = 3.0) -> np.ndarray:
    """Volume shape: a quick rise, then a fall to silence. Higher curve = snappier."""
    n = _n(seconds)
    t = np.linspace(0.0, 1.0, n)
    out = (1.0 - t) ** curve
    a = min(_n(attack), n)
    out[:a] *= np.linspace(0.0, 1.0, a)
    return out


def tone(seconds: float, f0: float, f1: float | None = None, shape: str = "sine") -> np.ndarray:
    """A tone sliding from f0 to f1 Hz. shape: sine, square, saw or triangle."""
    n = _n(seconds)
    f1 = f0 if f1 is None else f1
    freq = np.geomspace(f0, f1, n)
    phase = np.cumsum(freq) / RATE
    frac = phase % 1.0
    if shape == "square":
        return np.where(frac < 0.5, 1.0, -1.0) * 0.6
    if shape == "saw":
        return (2.0 * frac - 1.0) * 0.7
    if shape == "triangle":
        return 1.0 - 4.0 * np.abs(frac - 0.5)
    return np.sin(2.0 * np.pi * phase)


def noise(seconds: float) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, _n(seconds))


def lowpass(x: np.ndarray, c0: float, c1: float | None = None) -> np.ndarray:
    """Muffles x. Cutoff slides from c0 to c1 Hz (lower = darker, more 'thud')."""
    c1 = c0 if c1 is None else c1
    cut = np.geomspace(c0, c1, len(x))
    a = 1.0 - np.exp(-2.0 * np.pi * cut / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    """Thins x out, keeping only the hiss and sizzle above cutoff Hz."""
    return x - lowpass(x, cutoff)


def mix(*parts: np.ndarray) -> np.ndarray:
    """Plays parts on top of each other, all starting together."""
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def then(*parts: np.ndarray, gap: float = 0.0) -> np.ndarray:
    """Plays parts one after another."""
    pieces = []
    for p in parts:
        pieces += [p, np.zeros(_n(gap))]
    return np.concatenate(pieces[:-1]) if gap else np.concatenate(pieces)


def at(x: np.ndarray, delay: float) -> np.ndarray:
    """Starts x after delay seconds."""
    return np.concatenate([np.zeros(_n(delay)), x])


def crush(x: np.ndarray, steps: int = 4) -> np.ndarray:
    """Sample-and-hold for a crunchy, console-era grit."""
    return np.repeat(x[::steps], steps)[: len(x)]


def shaped(x: np.ndarray, e: np.ndarray) -> np.ndarray:
    n = min(len(x), len(e))
    return x[:n] * e[:n]


# --- Recipes -----------------------------------------------------------------
# One function per event. The name of the function is the event name and the
# file name: def jump() -> assets/sfx/placeholder/jump.wav

def swing_light():
    d = 0.14
    return shaped(highpass(lowpass(noise(d), 1500, 5000), 600), env(d, 0.02, 2.0)) * 0.7


def swing_heavy():
    d = 0.26
    whoosh = shaped(lowpass(noise(d), 500, 2500), env(d, 0.05, 1.6))
    body = shaped(tone(d, 180, 90), env(d, 0.03, 2.0)) * 0.3
    return mix(whoosh, body)


def swing_super():
    d = 0.6
    roar = shaped(lowpass(noise(d), 300, 3000), env(d, 0.08, 1.4))
    rise = shaped(tone(d, 110, 440, "saw"), env(d, 0.05, 1.5)) * 0.25
    return mix(roar, rise)


def flame_dash():
    d = 0.32
    burst = shaped(lowpass(noise(d), 4000, 700), env(d, 0.004, 1.8))
    crackle = shaped(crush(highpass(noise(d), 3000), 6), env(d, 0.01, 3.0)) * 0.35
    thump = shaped(tone(0.12, 140, 60), env(0.12, 0.002, 3.0)) * 0.6
    return mix(burst, crackle, thump)


def sakura_wave():
    d = 0.45
    air = shaped(highpass(lowpass(noise(d), 2000, 7000), 900), env(d, 0.03, 1.5))
    chime = shaped(tone(d, 1320, 1760, "triangle"), env(d, 0.005, 2.5)) * 0.25
    chime2 = at(shaped(tone(d * 0.7, 1980, 2640, "triangle"), env(d * 0.7, 0.005, 3.0)) * 0.15, 0.05)
    return mix(air, chime, chime2)


def smoke_vanish():
    d = 0.35
    puff = shaped(lowpass(noise(d), 1800, 300), env(d, 0.02, 2.2))
    low = shaped(tone(d, 180, 70), env(d, 0.01, 2.5)) * 0.35
    return mix(puff, low)


def star_throw():
    d = 0.22
    flick = shaped(highpass(noise(d), 3500), env(d, 0.003, 4.0)) * 0.7
    ring = shaped(tone(d, 2600, 3100, "triangle"), env(d, 0.002, 4.0)) * 0.3
    return mix(flick, at(flick * 0.7, 0.04), at(flick * 0.5, 0.08), ring)


def plasma_beam():
    d = 0.5
    zap = shaped(tone(d, 1500, 220, "saw"), env(d, 0.002, 2.4)) * 0.45
    hiss = shaped(highpass(noise(d), 2500), env(d, 0.002, 2.0)) * 0.5
    body = shaped(tone(d, 240, 90), env(d, 0.002, 2.0)) * 0.7
    return crush(mix(zap, hiss, body), 6)


def emp_pulse():
    d = 0.6
    boom = shaped(tone(d, 160, 38), env(d, 0.004, 1.8))
    sweep = shaped(tone(d, 300, 1900, "triangle"), env(d, 0.05, 2.5)) * 0.35
    crackle = shaped(highpass(noise(d), 3000), env(d, 0.01, 3.5)) * 0.4
    return mix(boom, sweep, crackle)


def hover():
    d = 0.4
    jet = shaped(lowpass(highpass(noise(d), 400), 2600, 1500), env(d, 0.06, 1.2))
    return mix(jet, shaped(tone(d, 210, 260), env(d, 0.05, 1.5)) * 0.25)


def hit_light():
    d = 0.09
    snap = shaped(lowpass(noise(d), 3000, 600), env(d, 0.001, 4.0))
    knock = shaped(tone(d, 320, 120), env(d, 0.001, 3.0)) * 0.6
    return mix(snap, knock)


def hit_heavy():
    d = 0.22
    crack = shaped(lowpass(noise(d), 4000, 300), env(d, 0.001, 3.0))
    thud = shaped(tone(d, 150, 45), env(d, 0.001, 2.0)) * 0.9
    return crush(mix(crack, thud), 2)


def hit_thump():
    """The weight under a heavy hit: felt more than heard."""
    d = 0.24
    punch = shaped(tone(d, 120, 38), env(d, 0.001, 2.2))
    knock = shaped(lowpass(noise(0.05), 900, 150), env(0.05, 0.001, 3.0)) * 0.6
    return mix(punch, knock)


def slam():
    d = 0.4
    boom = shaped(tone(d, 90, 35), env(d, 0.002, 2.0))
    rubble = shaped(lowpass(noise(d), 1200, 200), env(d, 0.002, 2.5)) * 0.8
    return mix(boom, rubble)


def jump():
    d = 0.12
    return shaped(tone(d, 260, 520, "square"), env(d, 0.003, 2.0)) * 0.35


def double_jump():
    d = 0.18
    a = shaped(tone(d, 400, 900, "square"), env(d, 0.003, 2.0)) * 0.3
    air = shaped(highpass(noise(d), 2500), env(d, 0.01, 2.0)) * 0.3
    return mix(a, air)


def land():
    d = 0.08
    return shaped(lowpass(noise(d), 900, 200), env(d, 0.001, 3.0)) * 0.7


def land_hard():
    d = 0.25
    thud = shaped(tone(d, 110, 40), env(d, 0.001, 2.5)) * 0.8
    dust = shaped(lowpass(noise(d), 1500, 250), env(d, 0.001, 2.5)) * 0.7
    return mix(thud, dust)


def dodge():
    d = 0.2
    return shaped(lowpass(noise(d), 600, 2200), env(d, 0.04, 1.8)) * 1.0


def guard_block():
    d = 0.18
    clank = mix(tone(d, 900), tone(d, 1370) * 0.6, tone(d, 2210) * 0.3)
    return mix(shaped(clank, env(d, 0.001, 4.0)) * 0.45, shaped(lowpass(noise(0.04), 4000), env(0.04, 0.001, 3.0)) * 0.5)


def parry():
    d = 0.5
    ring = mix(tone(d, 1760), tone(d, 2640) * 0.5, tone(d, 3520) * 0.25)
    flash = shaped(highpass(noise(0.06), 3000), env(0.06, 0.001, 2.0)) * 0.6
    return mix(shaped(ring, env(d, 0.001, 3.0)) * 0.5, flash)


def ledge_grab():
    d = 0.07
    return shaped(lowpass(noise(d), 2500, 500), env(d, 0.001, 3.0)) * 0.5


def ledge_climb():
    d = 0.22
    scuff = shaped(lowpass(noise(d), 800, 1800), env(d, 0.03, 2.0)) * 0.8
    return mix(scuff, at(land() * 0.6, 0.12))


def hero_hurt():
    d = 0.2
    hit = shaped(tone(d, 300, 110, "square"), env(d, 0.001, 2.0)) * 0.35
    return mix(hit, hit_light() * 0.8)


def hero_death():
    d = 1.0
    fall = shaped(tone(d, 330, 55, "square"), env(d, 0.005, 1.4)) * 0.3
    return mix(hit_heavy(), fall)


def hero_switch():
    a = shaped(tone(0.07, 660, 660, "square"), env(0.07, 0.002, 1.5)) * 0.25
    b = shaped(tone(0.12, 990, 990, "square"), env(0.12, 0.002, 2.0)) * 0.25
    swish = shaped(highpass(noise(0.2), 2000), env(0.2, 0.02, 2.0)) * 0.25
    return mix(then(a, b), swish)


def pickup():
    notes = [880, 1109, 1319, 1760]
    return then(*[shaped(tone(0.06, f, f, "square"), env(0.06, 0.002, 1.2)) * 0.25 for f in notes])


def heal():
    notes = [523, 659, 784, 1047, 1319]
    sweep = then(*[shaped(tone(0.07, f, f, "triangle"), env(0.07, 0.003, 1.0)) * 0.4 for f in notes])
    sparkle = shaped(highpass(noise(0.4), 5000), env(0.4, 0.05, 1.5)) * 0.15
    return mix(sweep, sparkle)


def level_up():
    notes = [523, 659, 784, 1047]
    run = then(*[shaped(tone(0.08, f, f, "square"), env(0.08, 0.002, 0.8)) * 0.25 for f in notes])
    hold = shaped(mix(tone(0.5, 1047, 1047, "square"), tone(0.5, 1319, 1319, "square") * 0.7), env(0.5, 0.005, 1.5)) * 0.2
    return then(run, hold)


def ember_full():
    d = 0.35
    return shaped(mix(tone(d, 440, 880, "saw"), tone(d, 660, 1320, "saw") * 0.5), env(d, 0.05, 1.5)) * 0.25


def enemy_windup():
    d = 0.16
    return shaped(tone(d, 220, 330, "saw"), env(d, 0.06, 1.0)) * 0.4


def enemy_hit():
    d = 0.12
    smack = shaped(lowpass(noise(d), 2500, 400), env(d, 0.001, 3.0))
    body = shaped(tone(d, 220, 90), env(d, 0.001, 2.5)) * 0.6
    return mix(smack, body)


def enemy_block():
    d = 0.22
    hum = shaped(mix(tone(d, 240, 200, "saw"), tone(d, 480, 400) * 0.5), env(d, 0.001, 2.5)) * 0.35
    zap = shaped(crush(highpass(noise(0.08), 2000), 3), env(0.08, 0.001, 2.0)) * 0.4
    return mix(hum, zap)


def aegis_break():
    d = 0.6
    shatter = shaped(highpass(noise(d), 1800), env(d, 0.001, 2.5)) * 0.8
    drop = shaped(tone(d, 900, 120, "saw"), env(d, 0.001, 2.0)) * 0.3
    return crush(mix(shatter, drop, hit_heavy() * 0.6), 2)


def enemy_death():
    d = 0.5
    fall = shaped(tone(d, 260, 60, "square"), env(d, 0.002, 1.6)) * 0.25
    thud = at(land_hard() * 0.7, 0.25)
    return mix(hit_heavy() * 0.8, fall, thud)


def enemy_shot():
    d = 0.12
    return shaped(tone(d, 1400, 300, "square"), env(d, 0.001, 2.5)) * 0.3


def shock_slam():
    d = 0.5
    zap = shaped(crush(highpass(noise(d), 1200), 4), env(d, 0.002, 2.0)) * 0.5
    return mix(slam(), zap)


def turret_fire():
    d = 0.14
    pew = shaped(tone(d, 2200, 400, "saw"), env(d, 0.001, 2.0)) * 0.3
    pop = shaped(lowpass(noise(0.05), 3000), env(0.05, 0.001, 3.0)) * 0.5
    return mix(pew, pop)


def turret_cut():
    d = 0.7
    slice_ = shaped(highpass(noise(0.15), 3000), env(0.15, 0.001, 1.5)) * 0.7
    clang = shaped(mix(tone(d, 620), tone(d, 1010) * 0.6, tone(d, 1730) * 0.4), env(d, 0.001, 3.0)) * 0.35
    return mix(slice_, at(clang, 0.05), at(hit_heavy() * 0.5, 0.1))


def van_rev():
    d = 1.0
    t = np.linspace(0.0, 1.0, _n(d))
    wobble = 1.0 + 0.3 * np.sin(2 * np.pi * 14 * t)
    engine = tone(d, 55, 140, "saw") * wobble
    return shaped(lowpass(engine, 400, 1500), env(d, 0.2, 0.6)) * 0.6


def van_impact():
    d = 0.8
    crash = shaped(lowpass(noise(d), 5000, 300), env(d, 0.001, 2.0))
    boom = shaped(tone(d, 80, 30), env(d, 0.001, 1.5))
    return crush(mix(crash, boom), 2) * 0.9


def van_destroyed():
    d = 1.4
    boom = shaped(tone(d, 70, 25), env(d, 0.001, 1.3))
    blast = shaped(lowpass(noise(d), 3000, 150), env(d, 0.001, 1.4))
    debris = at(shaped(crush(highpass(noise(0.6), 1500), 5), env(0.6, 0.01, 2.0)) * 0.4, 0.2)
    return mix(boom, blast, debris) * 0.9


def van_crash():
    # The grav pods failing and the van grinding down; van_impact plays when it lands.
    d = 1.4
    t = np.linspace(0.0, 1.0, _n(d))
    scrape = shaped(highpass(lowpass(noise(d), 4000, 1200), 600), env(d, 0.05, 0.8)) * 0.6
    whine = shaped(tone(d, 900, 120, "saw") * (0.7 + 0.3 * np.sin(2 * np.pi * 9 * t)), env(d, 0.02, 1.2)) * 0.2
    return mix(scrape, whine)


def overcharge():
    d = 0.9
    t = np.linspace(0.0, 1.0, _n(d))
    buzz = tone(d, 60, 240, "saw") * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 30 * t)))
    return shaped(lowpass(buzz, 800, 4000), env(d, 0.3, 0.8)) * 0.5


def boss_card():
    d = 0.9
    boom = shaped(tone(d, 90, 34), env(d, 0.002, 2.5)) * 0.9
    crash = shaped(lowpass(noise(d), 6000, 500), env(d, 0.001, 4.0)) * 0.5
    return mix(boom, crash)


def poise_break():
    d = 0.6
    crack = shaped(highpass(noise(0.08), 2000), env(0.08, 0.001, 2.0)) * 0.8
    gong = shaped(mix(tone(d, 330, 300), tone(d, 497) * 0.6, tone(d, 811) * 0.3), env(d, 0.001, 2.5)) * 0.5
    return mix(crack, gong)


def horn():
    d = 1.3
    blast = mix(tone(d, 185, 180, "saw"), tone(d, 233, 226, "saw") * 0.8, tone(d, 92, 90, "square") * 0.6)
    return shaped(lowpass(blast, 1400), env(d, 0.05, 0.7)) * 0.4


def bell_toll():
    d = 2.2
    ring = mix(tone(d, 196), tone(d, 392) * 0.5, tone(d, 466) * 0.4, tone(d, 784) * 0.2)
    return shaped(ring, env(d, 0.002, 2.6)) * 0.5


def small_bell():
    # A child's ankle bell: one bright, thin note that hangs on.
    d = 1.6
    ring = mix(tone(d, 2093), tone(d, 4210) * 0.45, tone(d, 5630) * 0.25, tone(d, 1046) * 0.15)
    return shaped(ring, env(d, 0.001, 4.2)) * 0.3


def ui_move():
    return shaped(tone(0.04, 1200, 1200, "square"), env(0.04, 0.001, 1.5)) * 0.2


def ui_accept():
    a = shaped(tone(0.05, 880, 880, "square"), env(0.05, 0.001, 1.0)) * 0.22
    b = shaped(tone(0.1, 1320, 1320, "square"), env(0.1, 0.001, 2.0)) * 0.22
    return then(a, b)


def ui_back():
    a = shaped(tone(0.05, 880, 880, "square"), env(0.05, 0.001, 1.0)) * 0.22
    b = shaped(tone(0.1, 587, 587, "square"), env(0.1, 0.001, 2.0)) * 0.22
    return then(a, b)


def menu_open():
    return shaped(tone(0.14, 300, 900, "triangle"), env(0.14, 0.005, 1.5)) * 0.4


def menu_close():
    return shaped(tone(0.14, 900, 300, "triangle"), env(0.14, 0.005, 1.5)) * 0.4


def equip():
    click = shaped(lowpass(noise(0.03), 5000), env(0.03, 0.001, 3.0)) * 0.5
    clink = shaped(mix(tone(0.25, 1500), tone(0.25, 2250) * 0.5), env(0.25, 0.001, 3.0)) * 0.3
    return mix(click, at(clink, 0.02))


def comm():
    """A radio opening: a click, a breath of static, two short beeps."""
    click = shaped(highpass(noise(0.02), 2500), env(0.02, 0.001, 3.0)) * 0.6
    hiss = shaped(highpass(lowpass(noise(0.16), 5200), 1100), env(0.16, 0.01, 1.2)) * 0.28
    beeps = then(shaped(tone(0.045, 1320), env(0.045, 0.004, 1.5)), shaped(tone(0.06, 1760), env(0.06, 0.004, 1.8)), gap=0.02) * 0.32
    return mix(click, at(hiss, 0.01), at(beeps, 0.05))


def static():
    """A line going bad: a loud crackle that stops short."""
    crackle = highpass(lowpass(noise(0.3), 6500), 900) * (0.55 + 0.45 * np.sign(tone(0.3, 47, 31)))
    return shaped(crackle, env(0.3, 0.002, 0.7)) * 0.42


def phone_ring():
    """An old telephone a long way off: two bursts of a bell."""
    trill = (tone(0.42, 840) + tone(0.42, 1055)) * (0.6 + 0.4 * np.sign(tone(0.42, 22)))
    burst = shaped(lowpass(trill, 2600), env(0.42, 0.01, 0.6)) * 0.22
    return mix(burst, at(burst, 0.62), at(burst * 0.12, 0.2), at(burst * 0.12, 0.82))


def talk():
    return shaped(tone(0.05, 520, 640, "triangle"), env(0.05, 0.004, 2.0)) * 0.5


# --- Writing -----------------------------------------------------------------

RECIPES = {name: fn for name, fn in globals().items()
           if callable(fn) and not name.startswith("_") and fn.__module__ == __name__
           and name not in {"env", "tone", "noise", "lowpass", "highpass", "mix", "then", "at",
                            "crush", "shaped", "write_wav", "main"}}


def write_wav(path: Path, samples: np.ndarray) -> None:
    peak = float(np.max(np.abs(samples))) or 1.0
    if peak > 0.95:
        samples = samples * (0.95 / peak)
    # A few ms fade at the very end so nothing clicks.
    fade = min(_n(0.004), len(samples))
    samples[-fade:] *= np.linspace(1.0, 0.0, fade)
    data = (np.clip(samples, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def main(names: list[str]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    unknown = [n for n in names if n not in RECIPES]
    if unknown:
        sys.exit("No recipe for: " + ", ".join(unknown) + "\nKnown: " + ", ".join(sorted(RECIPES)))
    global rng
    for name in names or sorted(RECIPES):
        # Same noise every run for a given sound, so re-running one recipe
        # never changes the others.
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        samples = np.asarray(RECIPES[name](), dtype=float)
        write_wav(OUT / f"{name}.wav", samples)
        print(f"  {name}.wav  {len(samples) / RATE:.2f}s")


if __name__ == "__main__":
    main(sys.argv[1:])
