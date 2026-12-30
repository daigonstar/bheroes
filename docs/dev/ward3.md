# Ward-3

Chapter 5, "The Stopped Hour". The clocks in Ward-3 stopped at one minute to
six, and the avenue is torn open by a **Time Scar**. This page says where
everything is and how to change it. The words used here are in the
[glossary](glossary.md).

> This page gives away the whole chapter, the boss fight included.

## Where things are

| Place | Scene | Floor level in the stage |
|---|---|---|
| The barrier, the avenue, the square, the Scar and the relay yard | `scenes/levels/ward3.tscn` | y 0 |
| The Tenement Walkways, where the people who stayed live | `scenes/areas/ward3_tenements.tscn` | y 3000 |
| The Telephone Exchange | `scenes/areas/ward3_exchange.tscn` | y 5500 |
| Ward-3 Primary School | `scenes/areas/ward3_school.tscn` | y 8000 |
| The two rooms only one hero can open | `scenes/areas/ward3_hero_rooms.tscn` | y 10500 |
| Containment Post 1 | `scenes/areas/ward3_post.tscn` | y 13000 |

The main route runs left to right: the Hikari Barrier (x 0), Brick Avenue
(1800), Intake Square (3800), the Scar Rim (5800), the Fractured Crossing
(7440), the Stopped Square, where Chrono is (9400), and the relay yard (10680).

| Door | x | Goes to |
|---|---|---|
| Tenement door | 2100 | the Walkways, street end |
| Exchange door | 3620 | the Telephone Exchange |
| School door | 5520 | the primary school |
| Walkway door | 5700 | the Walkways, yard end |
| Post 1 | 6060 | the Containment Warden, once the last contract is taken |
| Laser cage | 8050 | the Temporal Lockbox (Kuro) |
| Welded depot door | 8480 | the Bus Depot Bay (Volt) |

The Walkways have a door at each end, so they are also a way round most of the
avenue. You get here through the barrier in Hikari Crossing once the City
Centre is cleared. Two more gates in the relay yard, to the East Monorail and
the mountain road, stay shut until those wards are built
([ward-connections.md](ward-connections.md)).

## The Time Scar's pieces

All in `scripts/world/ward3/`. Drag a script on to the node type in the second
column, and set it up in the Inspector. Everything the Scar does glows
**emerald** (`#34d399`, `StasisPocket.EMERALD`). `ward3_areas_test` fails if
something in the ward is violet.

| Piece | Node | What it does |
|---|---|---|
| `stasis_pocket.gd` | Node2D | a bubble of slow air. The hero, enemies and shots all crawl in it. **On Time** and **Off Time** make it come and go; **Holds** lists hanging slabs that it slows too |
| `debris_platform.gd` | AnimatableBody2D | a piece of street that is there for **Solid Time** and gone for **Ghost Time**. It flickers before it goes |
| `falling_slab.gd` | Node2D | a slab that hangs, shakes, drops and rises again |
| `containment_pylon.gd` | Node2D | hit it to switch it off. The debris in **Platforms** then stays solid for good |
| `slow_field.gd` | Node2D | the slow air from a thrown canister. Made by the enemies |
| `frozen_rain.gd` | Node2D | rain that has stopped in the air. Only a picture |
| `rift_tear.gd`, `stopped_clock.gd`, `ringing_phone.gd` | Node2D | the tear, clocks that stand at 5:59, and phone boxes that ring until a mark is set |

`slow_down()` on the hero is what makes anybody slow: call it again while it
should last. A slowed hero runs and jumps less, so nothing in the ward asks for
a full jump from inside a pocket.

## Side quests

| Quest | Who | What it takes | Reward |
|---|---|---|---|
| Blankets and Hot Food | Mrs. Oyama, the Walkways | pull the transponders off the four clinic vans in Intake Square | credits |
| The Ringing Box | Tomoe, the Exchange | mend two junctions (Walkways roof, school roof circuit breaker), then patch the line | Operator's Headset |
| Thirty Names | Mrs. Hane, the school | find three permission slips and ring the bell | Register Ribbon |

**Things to find:** seven stopped watches, the three slips, five things to read
and three Echo Shards ([hero-secrets.md](hero-secrets.md)).

## After the ward: two contracts

Both are on the Courier Board once the ward is cleared, and what they count is
locked until they're taken ([side-quests.md](side-quests.md#courier-board-contracts)).

| Contract | What it takes |
|---|---|
| Clear the Scar Perimeter | beat the squads in the Walkways, the Exchange and the school |
| Bounty: The Containment Warden | patch the phone line, take the four transponders, then beat the Warden in Post 1. Needs Silent Blades done |

The second shares its first two steps with side quests, so taking either one
opens them.

## The enemies

| Enemy | What it does | How to beat it |
|---|---|---|
| Containment unit | throws canisters of slow air, and swings a baton up close | after every throw it has to reload and just stands there: go in then |
| Containment Warden | a low and a high swing, an axe charge with a red flash, canisters | roll the rush: missing leaves the axe buried |
| Chrono | see below | |

## Chrono

`scripts/enemies/chrono_fight.gd` is the fight, `chrono_boss.gd` is Chrono, and
the numbers are in `scenes/enemies/chrono.tscn`. How bosses work in general:
[boss-fights.md](boss-fights.md).

| From | What's new |
|---|---|
| the start | two measured cuts, a low dash, a blink behind you, blades of light when you keep away |
| 65% | stasis pockets open in the arena, and he leaves a mark that he jumps back to |
| 30% | a ring of slowed time runs along the floor both ways |

- **Weak points:** the low dash when it hits nobody, and the mark: stand by it
  and hit him as he lands.
- His blades of light crawl through a pocket too, so a pocket is also a place to
  hide.
- He is beaten and walks away. The lines are on `Stage/BossArena`: **Meeting**
  and **Parting**.

The practice bots, with the crew at level 14: the one that defends won 9 fights
out of 9 in 42 to 54 seconds, and the one that only mashes lost 4 out of 5.

## The look

`tools/blender/build_ward3.py` builds the streets, buildings and rooms, one
function for each scene, and saves them to `assets/3d/ward3/` with the Blender
files in `art_source/blender/`. Run it after you move a block, so the 3D follows
([stage-editing.md](stage-editing.md)). The sky comes from
`tools/make_ward3_sky.py`.

**Props are 3D models, not flat pictures.** Each one is a function in
`tools/blender/ward3_props.py` (`phone_box`, `bench`, `pupil_desk`...), and its
surfaces are cut from the painted sheets. To repaint one, change the sheet, then run:

1. `python tools/slice_ward3.py`
2. `python tools/make_ward3_skins.py`, which packs the skins into
   `assets/textures/ward3/prop_skins.png`
3. `build_ward3.py -- school` (or `main`, `tenements`, `exchange`, `post`), and
   `--kit` for the things that move: rocks, slabs and pylons in `assets/3d/ward3/kit/`

The moving ones are put in the game by `scripts/world/ward3/ward3_model.gd`.

The Warden has one painted set of frames, and `reuse` in
`art_source/enemies/containment_warden/manifest.json` puts them together into a
different animation for each attack. Paint a real one under the same name and it
takes over.

Still stand-ins: Mrs. Oyama and the containment unit. Prompts:
[Ward-3 art](../ward3_art_prompts.md), [Chrono](../chrono_sprite_prompts.md),
[music](../ward3_music_prompts.md).

## Rules for writing here

- Nothing says where Chrono comes from, who he has met or where he goes next.
- Taking the relay lets go of the ward. It doesn't wake anybody.
- Kuro's lines have two versions, before and after "Thirty-Two"
  ([voices.md](../story/voices.md)).

## Tests

```
godot --headless --path . --fixed-fps 60 res://tests/ward3_areas_test.tscn
godot --headless --path . --fixed-fps 60 res://tests/ward3_fights_test.tscn
```
