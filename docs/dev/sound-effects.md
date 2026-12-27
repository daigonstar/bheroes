# Sound effects

Every sound in the game (swings, hits, jumps, menu blips, the mag-van's
engine) goes through one autoload called **`Sfx`**
(`scripts/core/sfx.gd`). Each sound has a name, called an **event**, such as
`jump` or `flame_dash`. Code says *which event happened*; the files decide
*what it sounds like*. So you can swap any sound without touching code.

Right now every event plays a 44.1 kHz layered synth sound in `assets/sfx/`
(built by `tools/upgrade_sfx.py`, with 3 variations for high-frequency combat
and movement events), and `assets/sfx/placeholder/` remains as a fallback
(built by `tools/make_placeholder_sfx.py`). Replace any event whenever you like.

## Replace a sound (no code)

### Option 1: Drop raw files & auto-master (recommended)
1. Put raw foley or AI-generated files (`.wav`, `.ogg`, `.mp3`, `.flac`) into
   **`art_source/sfx_raw/`** named after the event (e.g. `parry.mp3`,
   `hit_light.wav`, `hit_light_2.wav`). See [`docs/sfx_prompts.md`](../sfx_prompts.md)
   for prompts and target lengths for all 59 events.
2. Run:
   ```bash
   python3 tools/master_sfx.py
   ```
   This trims leading silence (so hits never feel laggy), removes sub-30 Hz
   rumble, normalizes peak loudness consistently, soft-limits peaks, and writes
   44.1 kHz 16-bit WAVs into `assets/sfx/`.
3. Switch back to the Godot editor so it imports the new files, then run the game.

### Option 2: Drop finished WAVs directly
1. Make or find your sound. `.wav` is best for short effects; `.ogg` and
   `.mp3` work too.
2. Name it after the event, for example `flame_dash.wav`.
3. Put it in **`assets/sfx/`** (not in `placeholder/`).
4. Switch back to the Godot editor so it imports the file, then run the game.

The game always prefers a file in `assets/sfx/` over `placeholder/`, so you
never have to delete the placeholder. Delete your file and the placeholder
comes back.

**Variations.** Hearing the exact same hit fifty times gets tiring. Add
numbered copies next to the first one and the game picks one at random each
time:

```
assets/sfx/hit_light.wav
assets/sfx/hit_light_2.wav
assets/sfx/hit_light_3.wav
```

Number them in order with no gaps (up to `_8`). Every play also nudges the
pitch a little, which helps too.

**Tips for good game sounds**

- Keep them short and start them instantly, with no silence at the front.
  A hit that starts 50 ms late feels laggy.
- Mono is fine. 44.1 kHz or 22.05 kHz.
- Make them roughly as loud as the placeholder they replace, then fine-tune
  with the `volume` number (below).
- Free sources if you'd like a starting point: [freesound.org](https://freesound.org)
  (check each sound's licence), [jsfxr](https://sfxr.me) for retro blips, or
  record your own and edit in [Audacity](https://www.audacityteam.org).

## Every event and when it plays

| Event | When |
|---|---|
| `swing_light` / `swing_heavy` | a light or heavy attack swings (heavy = breaks Aegis or launches) |
| `swing_super` | the super move starts |
| `flame_dash` | Flame Dash |
| `sakura_wave` | Sakura Wave is fired (also the story wave in the boss fight) |
| `smoke_vanish` / `star_throw` | Kuro turns to smoke; throws the stars |
| `plasma_beam` / `emp_pulse` | Volt's beam (and super); the pulse around her |
| `hover` | Volt's thrusters light for a glide |
| `slam` | a plunging attack hits the ground |
| `jump` / `double_jump` | jumping; Sakura's air jump |
| `land` / `land_hard` | landing; landing from a long fall |
| `dodge` | dodge roll |
| `ledge_grab` / `ledge_climb` | grabbing a ledge; climbing up |
| `guard_block` / `parry` | blocking a hit; a perfect parry |
| `hero_hurt` / `hero_death` | the hero takes damage; runs out of HP |
| `hero_switch` | switching heroes (in the field or in the menu) |
| `ember_full` | the Ember gauge fills (super ready) |
| `heal` | using a healing item, or HP restored at a checkpoint |
| `pickup` | picking up an item |
| `level_up` | any hero levels up |
| `hit_light` / `hit_heavy` | your attack hits an enemy (the weapon's smack) |
| `hit_thump` | the low thud under every heavy hit, played on top of `hit_heavy` |
| `enemy_hit` | the enemy's body taking it, layered under the hit |
| `enemy_block` | the Aegis shield absorbs a hit |
| `aegis_break` | the Aegis shield breaks |
| `enemy_death` | an enemy is beaten |
| `enemy_windup` | an enemy starts winding up an attack (your cue to react) |
| `enemy_shot` | an enemy fires a bolt |
| `shock_slam` | a ground shockwave (bruiser slam, sergeant's shock slam) |
| `turret_fire` | the mag-van's turret fires |
| `turret_cut` | Sakura cuts the turret in half |
| `van_rev` / `van_impact` | the van revs before a ram; it slams into a wall or lands |
| `van_destroyed` / `van_crash` | the projector is destroyed; the van grinds down to a wreck |
| `boss_card` | a boss's name lands on the screen |
| `poise_break` | a boss's stagger bar is full and it reels, or its weak point opens |
| `horn` | the mag-van's horn, before and in its fight |
| `small_bell` | the practice bell in Kuro's side mission |
| `bell_toll` | a Glass Choir bell, somewhere ahead |
| `overcharge` | the Escort Sergeant overcharges |
| `comm` / `talk` | somebody speaks on the radio; a dialogue box opens |
| `static` / `phone_ring` | a bad line between two shots of a film; a telephone nobody picks up |
| `ui_move` / `ui_accept` / `ui_back` | moving, choosing and going back in menus |
| `menu_open` / `menu_close` | opening and closing the equipment menu |
| `equip` | equipping an item |

## Tune how a sound plays

Open `scripts/core/sfx.gd`. Near the top is `EVENTS`, one line per event:

```gdscript
&"jump": {"volume": -6.0, "pitch": 0.05, "gap": 0.05},
```

- **volume**: in decibels. `0` plays it as recorded, `-6` is about half as
  loud, `+3` a bit louder.
- **pitch**: random wobble each time. `0.05` means up to 5% higher or lower.
  `0` for sounds that should never change (menu blips, jingles).
- **gap**: seconds before the same sound can play again. Stops five enemies
  getting hit in one frame from playing five copies on top of each other.

The **Sound volume** option in the title screen's Options menu turns all of
these up or down together, because every sound plays on the `SFX` audio
bus (see `Settings` in `scripts/core/settings.gd`).

## Add a new sound to the game (a little code)

Say you want a sound when a breakable wall shatters.

1. Add a line to `EVENTS` in `scripts/core/sfx.gd`:
   ```gdscript
   &"wall_break": {"volume": -2.0, "pitch": 0.05, "gap": 0.1},
   ```
2. Where it happens in code, call it:
   ```gdscript
   Sfx.play(&"wall_break")
   ```
   For something that happens at a spot in the level and might be off
   screen (an enemy far away), use `Sfx.play_at(&"wall_break", global_position)`:
   it gets quieter off screen and doesn't play at all when it's far away.
3. Drop `assets/sfx/wall_break.wav` in. (Or add a placeholder recipe, below.)
4. Run the sound test (below). It fails if an event has no sound at all, so
   you'll know if you forgot step 3.

The `&"..."` is a **StringName**, Godot's fast kind of text for names. If you
mistype an event name, the game prints a warning telling you which one.

## Placeholder sounds

`tools/make_placeholder_sfx.py` builds every file in `assets/sfx/placeholder/`
from a short recipe: one Python function per event, named after it. Each
recipe mixes a few ingredients: `tone()` (a beep sliding in pitch), `noise()`
(hiss), `lowpass()` (muffles: lower = more "thud"), `env()` (how fast it
fades). Change a number and re-run:

```
python3 tools/make_placeholder_sfx.py            # all of them
python3 tools/make_placeholder_sfx.py jump land  # just these
```

It needs Python 3 and numpy (`pip install numpy`). You don't need it at all
to use your own sounds.

## Test

```
godot --headless --path . res://tests/sfx_test.tscn
```

Checks that every event has a sound, every placeholder belongs to an event,
the Sound volume setting reaches the SFX bus, and that playing actually
makes the right sounds: jump, land, a light attack hitting the dummy, Flame
Dash, blocking, getting hurt, respawning and the equipment menu.

## How it works (if you're curious)

`Sfx` creates 16 `AudioStreamPlayer` voices for non-positional sounds and 8
`AudioStreamPlayer2D` voices for stereo-panned `play_at()` world sounds, all
routed to the `SFX` bus. When an event has multiple variants (`_2`, `_3`, ...),
`Sfx` avoids picking the same variant twice in a row. High-impact stingers
(`parry`, `boss_card`, `poise_break`, `aegis_break`, `van_destroyed`,
`swing_super`, `hero_death`, `level_up`) are marked `"priority": true` so voice
stealing won't cut them off, and can briefly duck the `Music` bus via a
dedicated `AudioEffectAmplify` gain stage. `Settings` also adds a gentle
compressor + limiter to the `SFX` bus and a safety limiter to `Master` so
stacked combat hits stay punchy without clipping. `Sfx` keeps running while the
game is paused, so the pause menu has sounds, and emits `played(event)` each
time for tests.

Godot docs: [Audio streams](https://docs.godotengine.org/en/stable/tutorials/audio/audio_streams.html),
[Audio buses](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html),
[Importing audio](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html).
