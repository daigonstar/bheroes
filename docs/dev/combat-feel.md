# How fighting feels

Two things make a fight feel floaty: hits that don't stop anything, and bodies
that hang in the air. This page says what the game does about both and which
number to turn when something feels too soft or too stiff. Nothing here changes
how much damage anything does.

## What happens when a hit lands

In the order the player feels it:

1. **Freeze** (`hitstop`). The whole game stops for a few frames. This matters
   more than anything else on this page.
2. **Blink and shudder.** Whoever was hit goes white for a moment, then shakes
   from side to side for as long as the freeze lasts (`GameFeel.jolt`).
3. **Star.** A white-hot star and a ring mark the spot (`AttackFx.impact`).
4. **Camera.** It rattles (`shake`), and heavy hits also knock it the way the
   blow went (`GameFeel.kick`). A controller rumbles along.
5. **Sound.** Heavy hits get a low thud (`hit_thump`) under the smack.
6. **The body flies.** See below.

Freeze, shudder and camera run on real time, because the game's own clock is
what has stopped.

## Make one attack heavier or lighter

Open `data/heroes/<hero>.tres`, expand **Moves** and pick the attack.

| Field | What it does | Usual values |
|---|---|---|
| `hitstop` | length of the freeze, in seconds | light 0.05 to 0.08, end of a combo 0.11 to 0.13, heavy 0.13 to 0.15, counter 0.17 |
| `shake` | how far the camera rattles, in pixels | light 1 to 1.5, end of a combo 3, heavy 4 |
| `lunge` | how fast the hero steps in | light about 110, heavy 130 to 200 |
| `knockback` | how far the enemy goes | forward, then up (negative) |
| `hitstun` | how long the enemy flinches, in seconds | 0.26 to 0.6 |

Keep the quick hits short. Kuro and Sakura hit so fast that a long freeze on
every light would feel like the game stuttering.

## Thrown enemies

These are constants at the top of `scripts/enemies/enemy.gd`.

- A hit body falls faster than a jumping one (`BODY_GRAVITY`), and is thrown
  faster to match (`THROW`). It lands in the same place, sooner.
- A hit on the ground shoves hard and stops short (`SHOVE`, `SHOVE_STOP`), again
  over the same distance.
- A body thrown into a wall **splats** and drops off it.
- A body thrown into another enemy **bowls it over**: no damage, but whatever that
  enemy was doing is cancelled. Heavy enemies, bosses, armoured moves and anyone
  behind an Aegis don't budge.
- A killing blow always freezes for at least `KILL_STOP`.

## Jumps

Jumps go as high and as far as before, but take a sixth less time. Four numbers
in `hero_data.gd` do it together, so change them together: `jump_velocity`,
`gravity`, `fall_gravity_scale` and `air_speed` (how much faster than running
the hero moves in the air, to make up for the shorter jump).

**The levels are built around how high and far each hero jumps.** After any change
run `combat_feel_test`: it knows what the levels need and says which hero falls
short.

## Linking moves

In `scripts/heroes/hero_controller.gd` and `scripts/combat/attack_data.gd`:

- `ATTACK_BUFFER`: an attack pressed slightly early still comes out, for example
  at the end of a roll.
- `CHAIN_WINDOW`: an attack pressed slightly late still carries on the combo.
- `DELAY_WINDOW`: a slightly wider post-swing window when a move defines a
  pause-combo branch (`delay_light` or `delay_heavy`). Letting `light2` finish
  before pressing light again triggers each hero's signature pause finisher
  instead of the standard rapid string.
- `next_light` / `next_heavy`: every move (ground or air) can branch on either
  button — mixing light and heavy (`L → H`, `L → L → H`, `H → L → ...`,
  `Air L → Air H`) unlocks character-specific launchers, projectiles, pulses
  and dive cancels.
- `display_name`: shown briefly beneath the HUD hit counter when a signature
  branch lands.
- `speed_scale`: tunes animation playback speed per attack without needing a
  separate sprite animation.
- `fx_style` and `afterimages`: give signature finishers bespoke visual FX
  (`flame_vortex`, `forge_slam`, `petal_cyclone`, `shadow_echo`,
  `arc_discharge`) and glowing silhouette afterimages in `AttackFx`.
- `STEP_IN`: a ground attack that would fall just short steps in to connect. It
  never steps off an edge.
- `_cut_short()`: once a swing has done its work, jumping, dashing or running
  gets out of the rest of it.

## Turning it down

**Screen shake** and **Rumble** are in Options on the title screen.

## Look at it frame by frame

`tools/godot/capture_combat_feel.tscn` films a short fight, one picture per
frame. The command is at the top of its script.
