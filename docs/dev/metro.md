# The Flooded Metro

Chapter 3, "The Glass Choir". A drowned station, the people who live in the dry
half of it, and the cult in the wet half. This page says where everything is
and how to change it. The words used here are in the [glossary](glossary.md).

> This page gives away the whole chapter, the end of the boss fight included.

## Where things are

| Place | Scene | Floor level in the stage |
|---|---|---|
| The station, tunnel, server hall and shrine | `scenes/levels/flooded_metro.tscn` | y 0 |
| The Dry Concourse, where sixty-three people live | `scenes/areas/metro_concourse.tscn` | y 3000 |
| The Pump Rooms, a shaft | `scenes/areas/metro_pumps.tscn` | y 5500 |
| The Robing Cars, three train cars | `scenes/areas/metro_robing.tscn` | y 7500 |
| Meridian Halt, the old Line 4 station | `scenes/areas/metro_halt.tscn` | y 9500 |

The main route runs left to right: the station hall (x 0), the drowned platform
(2070), the Choir tunnel (4190), the server hall (6000), the Loom shrine (7600)
and the stairs behind it (8960).

| Door | x | Goes to |
|---|---|---|
| Station hall | 1040 | the Dry Concourse |
| Pump hatch | 2200 | the Pump Rooms |
| Side door of a stopped train | 4820 | the Robing Cars |
| Stair behind the shrine | 9560 | Meridian Halt; bolted until you have come up it |

The four side places also join each other: Concourse to Pump Rooms, Pump Rooms
to Meridian Halt, Robing Cars to Meridian Halt. So you can reach the far side of
the shrine without fighting the Cantor, but not the way out.

Two ways lead to other wards: the tunnel at the start, to Cinder-Ward, once its
wheel is turned, and Line 4 at Meridian Halt, to the city centre
([ward-connections.md](ward-connections.md)).

## Side quests

| Quest | Who | What it takes | Reward |
|---|---|---|---|
| Last Call | Otta, Concourse | thump three speakers: mezzanine, Robing Cars, Meridian Halt | Stationmaster's Whistle |
| What He Gave | Marn, Robing Cars | find Davi's three glass reeds | the Unpicked Habit |
| Low Water | Pell, Pump Rooms | clear the pump floor, then three valves, lowest first | Stillwater, a katana for Renji |
| Line 4 | Remy, Concourse | two breakers and the lever at Meridian Halt | Signal Edge, a blade for Sakura |
| The Ceiling | Ives, Concourse | read three scratched stars; needs Astral Sight | the Star Chart |

Each quest leaves a change behind: Otta's voice comes back, Davi wakes, the
water drops and shows an Ember Core under a sunken car, and Line 4 runs.

**Things to find:** eight return tickets that were never used, three reeds, one
station stamp for the stamp book in the city centre, and three Ember Cores.

## Astral Sight

What Astrella leaves with the crew. It is the mark `astral_sight`, set at the
end of the boss fight, and any ward can use it:

| Piece | Script | What it does |
|---|---|---|
| `StarPlatform` | `scripts/world/side/star_platform.gd` | a ledge of stars. Only a glint, and not solid, until the crew has the mark. Needs no 3D |
| `StarMark` | `scripts/world/side/star_mark.gd` | writing that can only be read with it. A `QuestSwitch` otherwise |
| Weak points | `scripts/enemies/enemy.gd` | an enemy that is winding up shows a star. A hit then does `STAR_DAMAGE` times as much |

To add a star path: drag `star_platform.gd` on to a StaticBody2D under
`Stage/Stars`, set its size, and keep to the usual jumps (54 px up).

## The Glass Choir

| Enemy | What it does | How to beat it |
|---|---|---|
| Zealot | long thrust, and a slow pulse that drains the super meter. With **Submerged** ticked it waits under the water | jump the pulse; hit it out of the thrust |
| Chanter | shields every ally near it with an Aegis | any hit stops the chant. Get to it first |
| Arch-Cantor | the boss, below | |

Any attack can drain the super meter: give its `EnemyMove` or `Bolt` an
`ember_drain`.

The boss fight is `scripts/enemies/choir_trap.gd`. Its timings and everything
said in it are in the Inspector, on the `ChoirTrap` node.

1. The Cantor sings **the Refrain** about every 15 seconds. One glass bell glows:
   strike it before the rings close and the Cantor is stunned. Miss it and the
   pulse hurts and empties the super meter.
2. At 60% two zealots and a Red Circuit blade join in, and both bells must be
   struck.
3. At 30% the shrine takes hold of the hero. Astrella breaks the bells and the
   shrine, then steps back: the player finishes the fight.

**Keep these as they are:** Astrella doesn't join and doesn't trust Lantern. The
Cantor is beaten, not killed, and nobody knows the Cantor's name. Three wall
notes hint that a Choir member ran away; who that was is for a later chapter.

## Change how it looks

The 3D sets are built from the scenes: `tools/blender/build_metro.py` for the
station, and `build_metro_concourse.py`, `_pumps`, `_robing` and `_halt` for the
rest. Move a platform in Godot, save, run the script, and the 3D follows
([stage-editing.md](stage-editing.md)).

The textures are Robb's two painted sheets in `art_source/metro/`. To change one,
redraw it in the same place on its sheet, then:

```
python3 tools/slice_metro.py        # cuts the sheets into assets/textures/metro/
```

Open Godot once so it loads the new pictures. If a piece changed its width, build
the five 3D sets again too. The heights are listed at the top of that script. Only
the yellow platform edge is still drawn by `tools/make_metro_textures.py`. The
stand-in people come from `tools/make_metro_people.py`.

The Arch-Cantor's sheet 1 is Robb's; `tools/clean_cantor_sheet.py` tidies it and
borrows its poses for the rows of sheets 2 and 3 that aren't painted yet.

Art still to make: [metro_art_prompts.md](../metro_art_prompts.md). Music still
to make, with the words to the boss song: [metro_music_prompts.md](../metro_music_prompts.md).

## Test it

```
godot --headless --path . --fixed-fps 60 res://tests/metro_areas_test.tscn
godot --headless --path . --fixed-fps 60 res://tests/metro_fights_test.tscn
```

The first makes every jump, goes through every door and finishes every quest.
The second plays the boss fight from start to finish. If you move anything, run
the first one.
