# Boss fights

How a boss fight is put together, how to make one harder or kinder, and how to
lead the player up to it.

## The parts

| Part | File | What it does |
|---|---|---|
| The fight | `scripts/enemies/stage_boss.gd`, one script per fight on top | trigger, walls, entrance, music, phases, starting again |
| The boss | `scripts/enemies/boss_body.gd`, one script per boss on top | poise, parries, moves |
| Lines that show where a hit will land | `scripts/enemies/strike_line.gd` | a thin line, then a beam or cut along it |
| The name on the screen | `scripts/ui/boss_card.gd` | shown as the song kicks in |
| Signs along the way | `scripts/world/stage/boss_omen.gd`, `scenes/bosses/omens_<ward>.tscn` | the build-up |
| A boss inside an ambush | `scripts/world/stage/ambush_boss.gd` | the Dredger |

## The rules every boss follows

- **Openings.** Hits do full damage while a boss recovers from a move or reels. The rest of
  the time it's *braced*: hits do half and never interrupt it. Mashing loses.
- **Poise** is the yellow line under the health bar. Every hit wears it down; heavies,
  launchers and parries wear it most. When it's empty the boss reels for a couple of seconds.
- **Parries** turn one swing aside. In the middle of a string the next swing still comes, so
  parry that too. Parry the last one and the boss is open for a moment.
- **A red flash** can't be guarded or parried. Roll through it or jump.
- **Guarding** a boss without parrying lets a fifth of the hit through (never the last bit of health).
- **Armour** softens a boss's hits but never removes them (`bite`).
- **Drinking** something in front of a boss invites a rush.
- **The last stand.** Below 25% health most bosses speed up and bring out something new.

The roll covers about 135 px (Sakura's a little more), nothing can hit you during it, and you can
roll out of any ground attack except a super. Roll at the last moment and time slows, the
super meter gains a little and your counter is ready, as if you had parried. Its numbers are
at the top of `scripts/heroes/hero_controller.gd`, the distance is `dodge_speed` on each
hero in `data/heroes/`.

## Make a boss harder or kinder

Open its scene in `scenes/enemies/` and look at the **Boss** group in the Inspector:

| Field | What it changes |
|---|---|
| `max_hp` | how long the fight is |
| `power` | how hard everything it does hits. Start here |
| `poise_max`, `poise_stagger` | how often you get the big opening, and how long it lasts |
| `pace` | how long wind-ups last. Lower is faster |
| `late_swings` | how often a swing is held a beat longer |
| `parry_opening` | the gap after a parry |
| `braced` | how much hits do outside an opening |

The mag-van isn't a `BossBody`: its numbers are at the top of `scripts/enemies/mag_van.gd`.

Then let two bots play it. The *masher* never defends and should lose, or only just survive. The *player* parries about
as many hits as the last number says and should win, with some damage taken:

```
godot --headless --path . --fixed-fps 60 res://tools/godot/boss_bench.tscn -- captain player 5 0.75
godot --headless --path . --fixed-fps 60 res://tools/godot/boss_bench.tscn -- captain masher 5
```

Bosses: `escort captain cantor ignis shirane`. The bots only compare one version with another. How
it *feels* still needs you to play it.

## The entrance and the song

The first time you cross the line, the fight's `_entrance()` plays: the hero stands still, the
camera goes to the boss, they talk. Most fights have the lines in the Inspector as **Meeting**,
with the same stage directions as any scene (`@camera`, `@wait`, `@shake`).

The song is timed to it. **Song Kicks In** on the fight is the second in the track where the
band comes in; the song starts early enough that the name card lands and the fight opens on that
moment. A long talk begins in silence. If you skip the talk, the song jumps ahead. After a
defeat there's no entrance: the fight and the song both start at the kick.

If you replace a boss's track, listen for the second where the drums come in and change
**Song Kicks In** in the level scene.

| Track | Kicks in at |
|---|---|
| `boss_escort` | 10.0 |
| `boss_relay_captain` | 16.6 |
| `boss_glass_choir` | 15.3 |
| `boss_ignis` | 13.2 |
| `boss_clinic_director` | 19.2 |

## Someone arrives in the middle

Sakura (at half the van's health) and Volt (as the rail-lance locks on for the last time) each get
a scene of their own: `scenes/story/sakura_joins.tscn` and `volt_joins.tscn`. The fight stops,
the scene plays, and it goes on from where everybody ended up. Change the lines in the scene.
An `@cue` in it tells the fight to do its part, such as cutting the turret. Each plays once
per save; on a second try they do it quickly, with one line.

## Signs along the way

Open `scenes/bosses/omens_<ward>.tscn`. Each node is one sign: drag it to where it should
happen and pick a **Kind** (rumble, headlights, watcher, lance, bell, fire, pulse, hush) and a
**Strength**. Make each one stronger than the last and end with a `HUSH` just before the
arena, so the music dies away. They happen once, and not at all after the boss is beaten.

## The Archon Escort's checkpoints

If you fall, the first boss starts again at the last part you reached: the van, the van after
Sakura arrives, or the sergeant. The wreck slides back against the wall and is never in the way
(`wreck_depth` on the van). The `VanWreck` block in the level only marks the spot.

## Tests

`boss_entrances_test` checks the entrances, the timing, the retry and the rules above. Each
fight's own test plays it to the end.
