# Boss fights

How a boss fight is put together, how to make one harder or kinder, and how to
lead the player up to it.

## The parts

| Part | File | What it does |
|---|---|---|
| The fight | `scripts/enemies/stage_boss.gd`, one script per fight on top | trigger, walls, entrance, music, phases, starting again |
| The boss | `scripts/enemies/boss_body.gd`, one script per boss on top | the stagger bar, weak point, parries, moves |
| What happens around the boss | `scripts/enemies/boss_cues.gd` | Lantern's hint, the partner, the words over the bar |
| What it has noticed about the player | `scripts/enemies/boss_read.gd` | mashing, guarding, jumping and rolling too much |
| Lines that show where a hit will land | `scripts/enemies/strike_line.gd` | a thin line, then a beam or cut along it |
| The name on the screen | `scripts/ui/boss_card.gd` | shown as the song kicks in |
| Signs along the way | `scripts/world/stage/boss_omen.gd`, `scenes/bosses/omens_<ward>.tscn` | the build-up |
| A boss inside an ambush | `scripts/world/stage/ambush_boss.gd` | the Dredger |

### A boss for a Courier Board contract

A contract's boss isn't there before the contract is taken. Give the `AmbushBoss`
a **Mark Id** of its own (the Dredger's is `dredger_beaten`) and let the
contract's step need that mark; the lock follows from that. Until then the arena is
an ordinary ambush with its other enemies. Keep at least one in it if a side quest
needs the arena's own mark: Wick's Bottle Post only needs `sump_clear`, which the
two drones give too. How the lock works for everything else on the board:
[side-quests.md](side-quests.md#courier-board-contracts).

## The rules every boss follows

- **Openings.** Hits do more while a boss recovers from a move, and more again while it reels. The
  rest of the time it's *braced*: hits do about a third and never interrupt it. Mashing gets answered (see below).
- **The stagger bar** is the yellow bar under the health bar. Every hit fills it; heavies, launchers,
  parries and hits on the weak point fill it most. When it's full the boss reels for about three
  seconds, and the other hero of your pair jumps in for a hit.
- **The weak point.** Every boss has one thing that leaves it wide open (see the table below). A gold
  ring closes on it for as long as that lasts. Hits do more, fill the stagger bar twice as fast and
  charge your super.
- **The finisher.** A super on a boss that reels or is wide open does half as much again.
- **Halfway** the boss changes, and the song jumps so its chorus comes in as it does. Nothing takes
  the boss below that point before it has changed.
- **Parries** turn one swing aside. In the middle of a string the next swing still comes, so
  parry that too. Parry the last one and the boss is open for a moment.
- **A red flash** can't be guarded or parried. Roll through it or jump.
- **Guarding** a boss without parrying lets a fifth of the hit through (never the last bit of health).
- **Armour** softens a boss's hits but never removes them (`bite`).
- **Crouching** passes under any swing that ends 38 px or more above the floor. The first swing of most
  strings is high like that; the next one comes in low. For a swing to go over a crouch, keep
  `y + height` of its `hitbox` at -38 or less.
- **Being caught** in the middle of a swing by a boss's blow hurts nearly twice as much (`CAUGHT` on the hero).
- **Size.** A human boss stands as tall as the heroes: `"height": 72` in its sheet's `manifest.json`.
  Machines and brutes can be bigger.
- **Drinking** once is free. A second drink within 12 seconds invites a rush (`HEAL_GRACE`).
- **The last stand.** Below 25% health most bosses speed up and bring out something new.

The roll covers about 135 px (Sakura's a little more), nothing can hit you during it, and you can
roll out of any ground attack except a super. Roll at the last moment and time slows, the
super meter gains a little and your counter is ready, as if you had parried. Its numbers are
at the top of `scripts/heroes/hero_controller.gd`, the distance is `dodge_speed` on each
hero in `data/heroes/`.

## Bosses that read the player

Keep doing one thing near a boss and it has an answer. `boss_read.gd` does the noticing, and
`_answer_to()` in each boss's script says which move it uses.

| Habit | What the boss does | The way out |
|---|---|---|
| Too many hits in a row from the front | turns the next one aside, throws you off and strikes back | pause briefly between combos, or parry the answer: that leaves it wide open |
| A guard held for over a second | a move with a red flash that goes through it | roll |
| Three jumps close together | a swing that reaches up | stay on the ground |
| Three rolls close together | holds its next swing until the roll is over | wait for the swing |

Every time you fall for the first one again, the boss waits for fewer hits and its answer hits harder.
Parrying it, hitting the weak point or getting behind the boss starts it over. Hits on a reeling
boss, on its weak point or on its back never count. Lantern explains each one the first time.

## What the hero gets for playing well

The numbers are at the top of `scripts/heroes/hero_controller.gd`. They add up: a critical hit from
behind does 1 + 0.5 + 0.75 times its damage.

| What | Bonus | Where |
|---|---|---|
| A parry | every hit for 4 seconds does 30% more, then 50%, then 70% if you keep parrying. Being hurt ends it | `PARRY_EDGE`, `PARRY_EDGE_TIME` |
| A hit from behind | 50% more, and a braced boss isn't braced behind | `BACKSTAB` |
| A critical hit | 75% more, one hit in ten (one in five for Kuro) | `CRIT`, `crit_chance` on the hero |
| A super | four times the damage of its written number, and it cuts into any combo | `power` on the move |
| Charging the super | 4 for a hit, 25 for a parry, 3 more on a weak point | `EMBER_...` |

A super can't take more than `super_most` of a boss's health, or `finisher_most` as a finisher.

## Each boss's weak point

| Boss | What opens it | In the script |
|---|---|---|
| Relay Captain | his overhead cleave hits nobody: the blade is stuck in the roof | `stuck` on `_cleave` |
| Escort Sergeant | the shield rush hits nobody: the shield is out of the way | `stuck` on `_bash` |
| Arch-Cantor | the ringing bell is struck in time | `choir_trap.gd` |
| Ignis | five different attacks in a row, none of them twice | `_cant_read()` |
| Director Shirane | all three lines are cut | `clinic_director_fight.gd` |
| The Dredger | its charge ends in a wall | `_active_tick()` |
| Chrono | his low dash hits nobody, or somebody is waiting where he left his mark | `stuck` on `_surge`, `_go_back()` |
| Containment Warden | the shield rush hits nobody | `stuck` on `_rush` |
| The Shepherd | nobody is left on the rail | `shepherd_fight.gd` |
| The Tailor | a different one for each of the four people he wears | `_on_weak_spot()` |
| Ten | the list runs out, or she asks a question | `ten.gd` |

Tam has none: hitting him isn't the point of that fight.

If the player hasn't found it after 14 seconds, Lantern gives a hint: **Weakness Hint** on the fight.
The Tailor's hints are Kuro's. To give a new boss one, put `"stuck": 1.5` on a big move, or call
`expose(seconds)` from anywhere.

## The second half

| Boss | At | What changes |
|---|---|---|
| Relay Captain | 55% | he overclocks and crosses the roof three times: jump (hold it, a tap is too low), crouch, jump. Then the samurai and the rail-lance. He's held at 25% (`VOLT_BY`) until Volt has come, and getting him there brings Volt early |
| Escort Sergeant | 45% | overcharge, the arc sweep and more troopers |
| Arch-Cantor | 60% | the choir rises and both bells ring |
| Ignis | 65% | blades lock, then fire comes up through the deck |
| Director Shirane | 50% | she hooks herself up, and the ceiling strikes |
| Chrono | 65% | the stasis pockets open, and he leaves a mark that he jumps back to. At 30%, a ring of slowed time along the floor |
| Containment Warden | 50% | three canisters at once, then a wave along the floor |
| The Dredger | 50% | oil bursts from the floor, further out each time |
| The Shepherd | 50% | it takes Teo and can carry three |
| The Tailor | 56% | the grandmother |
| Ten | 50% | she starts to ask questions |

A boss with `turns_at` set starts its new move with `_second_half(move)`. That sends `turning`, and
the song jumps to the next of the fight's **Choruses**. A fight can also call `to_chorus()` itself.

## Make a boss harder or kinder

Open its scene in `scenes/enemies/` and look at the **Boss** group in the Inspector:

| Field | What it changes |
|---|---|
| `max_hp` | how long the fight is |
| `power` | how hard everything it does hits. Start here |
| `poise_max`, `poise_stagger` | how much the stagger bar takes: how often you get the big opening, and how long it lasts |
| `pace` | how long wind-ups last. Lower is faster |
| `late_swings` | how often a swing is held a beat longer |
| `patience`, `patience_late` | hits in a row before it turns one aside, and the same in the second half. 0: never |
| `counter_opening` | how long parrying its answer leaves it wide open |
| `parry_opening` | the gap after a parry |
| `braced` | how much hits do outside an opening |
| `opening`, `stagger_damage_scale` | how much more they do in one |
| `weak_bonus`, `weak_words` | the bonus on the weak point, and what the bar says |
| `super_most`, `finisher_most` | the most one super takes |
| `turns_at` | where the second half begins |

The mag-van isn't a `BossBody`: its numbers are at the top of `scripts/enemies/mag_van.gd`.

Then let two bots play it. The *masher* never defends and should lose most of the time. The *player* parries about
as many hits as the last number says and should win, with some damage taken:

```
godot --headless --path . --fixed-fps 60 res://tools/godot/boss_bench.tscn -- captain player 5 0.75
godot --headless --path . --fixed-fps 60 res://tools/godot/boss_bench.tscn -- captain masher 5
```

Bosses: `escort captain cantor ignis shirane shepherd tailor tam ten chrono`. The bots only compare one version with another. How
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

The same goes for **Choruses**: the seconds where each chorus starts.

| Track | Kicks in at | Choruses |
|---|---|---|
| `boss_escort` | 10.0 | 73.2, 145.8, 254.7 |
| `boss_relay_captain` | 16.6 | 58.8, 109, 199.2 |
| `boss_glass_choir` | 15.3 | 72.8, 137.7 |
| `boss_ignis` | 13.2 | 71.5, 121.9, 218 |
| `boss_clinic_director` | 19.2 | 44.3, 89.1, 185.5 |
| `boss_shepherd` | 11.7 | 55.3, 132, 216.7 |
| `boss_tailor` | 14.8 | 55.3, 111.9, 195.3 |
| `boss_ten` | 14.7 | 72, 146, 237 |

`boss_chrono` isn't made yet and borrows `boss_ten`, so Chrono's fight uses the numbers of that song.

The choruses were found by a script that looks for the part of the song that repeats, not by ear. If
one comes in early or late, change the number on the fight.

## Someone arrives in the middle

Sakura (at half the van's health) and Volt (as the rail-lance locks on for the last time) each get
a scene of their own: `scenes/story/sakura_joins.tscn` and `volt_joins.tscn`. The fight stops,
the scene plays, and it goes on from where everybody ended up. Change the lines in the scene.
An `@cue` in it tells the fight to do its part, such as cutting the turret. Each plays once
per save; on a second try they do it quickly, with one line. Volt and Kuro leave again when they've
done their part, and come back once the captain is beaten.

## Signs along the way

Open `scenes/bosses/omens_<ward>.tscn`. Each node is one sign: drag it to where it should
happen and pick a **Kind** (rumble, headlights, watcher, lance, bell, fire, pulse, hush, still) and a
**Strength**. Make each one stronger than the last and end with a `HUSH` just before the
arena, so the music dies away. They happen once, and not at all after the boss is beaten.

## Starting again from the middle

If the party falls after the fight has got past its middle, it starts again there, with the boss's
health as it was. This is saved, so it still counts after leaving the game. Winning clears it.

| Boss | Where it can start again |
|---|---|
| Archon Escort | the van after Sakura arrives, then the sergeant |
| Relay Captain | after Volt burns out the lance (the samurai are gone too) |
| Arch-Cantor | when the Choir rises, then after Astrella breaks the shrine |
| Ignis | after the two of them lock |
| Director Shirane | when she hooks herself to the line |
| Chrono | when the pockets open |
| The Shepherd | once it has taken Teo |
| The Tailor | each of the four |
| Ten | after the scene halfway |

Tam's fight is short and has no middle. To add this to a fight of your own, call `reach(1, share_of_health)` where
its second part begins, and write `_pick_up()`: it runs just after `_begin_fight()` and puts the
boss and the arena the way they were. `ten_fight.gd` is a short example.

The Escort's wreck slides back against the wall and is never in the way (`wreck_depth` on the
van). The `VanWreck` block in the level only marks the spot.

## Healing

- Every try starts with the healing items you walked in with the first time, also when it starts from
  the middle: what you drank in a fight you lost comes back (`_fill_bag()` in `stage_boss.gd`).
- Nobody starts with fewer than two Ember Tonics (`TONICS`).
- The helpers a boss calls in drop healing two or three times as often (`supply_drop_mult`).
- A tonic gives 30 HP plus 15% of full health: `data/consumables/ember_tonic.tres`.

## Boss Editor (custom bosses in levels)

The **Boss Editor** plugin (`addons/boss_editor/`) adds a **Bosses** tab in the Godot Editor (also available via **Project > Tools > Open Boss Editor**). It lets you author data-driven bosses without writing a new GDScript per boss:

- **Resources**: bosses are saved as `BossData` `.tres` files under `data/bosses/`, with moves stored as `BossMoveData` entries.
- **Levels tab**: choose any level or area scene (`scenes/levels/`, `scenes/areas/`), set the arena bounds, trigger offset, and floor Y, and place, update, or remove a `CustomBossFight` node (syncing `Stage/BossArena` automatically).
- **Sprite Sheet tab**: attach an existing enemy `anims.json` or import a raw `.png` sprite sheet, configure cell size, anchor, and row-based animations, save `anims.json`, and preview animations live with the selected move's hitbox overlay.
- **Stats & Predictability tab**: tune HP, `power` (damage multiplier), `bite`, poise, Aegis, phase thresholds (`turns_at`, `last_stand_at`), habit counters, and **`predictability_multiplier`** (`0.0` = deterministic rotation with no late swings and forgiving patience; `1.0` = standard boss behaviour; `> 1.0` = higher feint/late-swing frequency and tighter adaptation).
- **Moves & Specials tab**: add, duplicate, reorder, and edit melee moves and specials (`Projectile Burst`, `Ground Shockwave`, `Strike Lines`, `Arena Dash-Cross`, `Phase Roar / Buff`, `Summon Helpers`), combo follow-ups, hitboxes, timings, and range/phase rules.
- **Entrance, Music & Rewards tab**: assign music tracks, `song_kicks_in`, choruses, entrance `meeting` lines, `weakness_hint`, XP, credits, and drops.

At runtime, `CustomBossFight` (extends `StageBoss`) spawns `scenes/enemies/custom_boss.tscn` (`CustomBoss extends BossBody`), which `CinderWardLevel._setup_boss()` wires up automatically.

## Tests

`boss_editor_test` checks `BossData` / `BossMoveData` validation and `.tres` round-trips, `BossSheetBuilder` `anims.json` generation, `CustomBoss` runtime (`predictability_multiplier`, habit answers, specials), `CustomBossFight` lifecycle, and `BossCatalogue` level placement.
`boss_entrances_test` checks the entrances, the timing, the retry and the basic rules.
`boss_progress_test` checks starting again from the middle, and the tonics.
`weakness_test` checks the bonuses, the weak points, finishers, the partner and the chorus. Each
fight's own test plays it to the end.
