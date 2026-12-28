# Secrets only some heroes can reach

Every ward has places the crew can see on the first visit and can't get into
until the right hero is along. They're there so that coming back with a new
hero is worth it. None of them is on the main route.

The words used here (node, scene, resource, Inspector) are in the
[glossary](glossary.md).

## The one idea: field moves

A **field move** is something a hero can do to the world, and it's just a name.
Each hero's file in `data/heroes/` lists theirs under **Field Moves**:

| Field move | Whose | What it gets through |
|---|---|---|
| `flame_dash` | Renji | flame gates |
| `sakura_wave` | Sakura | strike plates out of a sword's reach |
| `petal_jump` | Sakura | steps 110 px apart |
| `smoke_vanish` | Kuro | laser grids, grates |
| `plasma_beam` | Volt | welded doors |

The right hero has to be **out on the mission**, one of the two picked at the
city map ([party.md](party.md)). For a new hero, add the name to their **Field
Moves**. A move that has to *hit* something (Volt's beam on a welded door) also
needs **Field Move** set on the attack itself, in the hero's **Moves**.

[Astral Sight](metro.md) isn't a hero's move but works the same way: star paths
appear in every ward once the crew has it, after Chapter 3.

## What's where

| Ward | Gate | Opens with | Behind it |
|---|---|---|---|
| Cinder Ward | mail shutter, the Quiet Block (x 15210) | Sakura's Wave from the balcony | Dead Letter Loft, a climb only she can make |
| | caged office, transformer yard (6620) | `smoke_vanish` | Evidence Office |
| | signal box, tunnel (10500) | `plasma_beam` | Signal Box 3 |
| | over the rooftops (18970) | Astral Sight | a shard |
| Ward-7 | the sixth pen (7724) | `smoke_vanish` | the pen itself |
| | welded cold room (8170) | `plasma_beam` | The Fitting Room |
| | over the third roof (2700) | Astral Sight | a shard |
| Flooded Metro | the grate, first platform (2430) | `smoke_vanish` | The Quiet Vestry |
| | behind the shrine (10140) | `plasma_beam` | Sub-level Five |
| Dock 19 | blue container, harbour gate (1370) | `smoke_vanish` | The Bonded Store |
| | orange container, burning quay (4700) | `plasma_beam` | The Last Container |
| | over the second gantry (1690) | Astral Sight | a shard |
| City Centre | the Night Market's vault | `smoke_vanish` | The Vault |
| | the Buried River's pump house | `plasma_beam` | The Pump House |
| | the High Platform's gate | Astral Sight | a shard |
| Ward-3 | laser cage, the Fractured Crossing (8050) | `smoke_vanish` | The Temporal Lockbox |
| | welded depot door, the same street (8480) | `plasma_beam` | The Bus Depot Bay |
| | over the Scar Rim (6190) | Astral Sight | a shard |

Each room holds an **Echo Shard** (a short overheard memory), one piece of gear
found nowhere else and a one-time cache of crafting material. The rooms are in
`scenes/areas/<ward>_hero_rooms.tscn`.

## What the player is told

- Pressing Up at a shut gate gets a line from whoever is there (**Look**).
- The gate is then listed in the pause menu under **Quests > Ways in**, with a
  note when somebody in the crew can open it now.
- The lamp over a door blinks when one of the two heroes here can open it, and turns
  green once it's open. An open gate stays open for everyone, and is saved.
- A shard that no playable hero can reach isn't counted in the ward's totals.
  It joins them when the hero does. Set **Behind** on the collectable to the
  field move for that.

## Add a gate

1. **The file.** Duplicate one in `data/gates/`. Fill in `id` (same as the file
   name), the ward's mission id, a title, the place, what the player sees, and
   the field move it needs. Once players have the game, don't rename the id:
   saves remember it.
2. **The door.** In the ward's scene, select `Stage/Doors` and add an `Area2D`
   with the script `hero_door.gd`. Put it on the floor. Set **Gate Id**, the
   **Seal** (what's in the way), the **Look** lines, and **Target Path** and
   **Label** like any door. **Housing** draws a small building around it, for
   places with no wall behind.
3. **The room.** Copy a room in one of the `*_hero_rooms` scenes, or link the
   door to any place with a `SideArea`. Its own door is an ordinary
   `BuildingDoor` that leads back.
4. **A shutter** also needs a `HeroSwitch` somewhere the right hero can hit it,
   with the same **Gate Id**.

A `LaserGrid` with **Sealed** on can have a **Gate Id** too. Then there's no
door: the right hero dashes through the beams and they stay off.

The 3D for the rooms is built by `tools/blender/build_hero_rooms.py`: one entry
in `LOOKS` and one function with the furniture for each room.

## Rules for a fair secret

- Show it before it can be opened. A lock nobody has seen isn't a promise.
- Never put one on the way to a mission's end, and never leave a hero stuck
  inside: the way out is always an ordinary door.
- Before Sakura joins (the Cinder Ward boss), only Renji speaks at a gate.
- Don't name a hero who hasn't joined, in a line or in the gate's hint.

Test: `hero_secrets_test`. It lends the other moves to Renji, opens every
gate, climbs every room and checks that every shard is placed once.
