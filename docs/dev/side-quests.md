# Side quests, collectables and side areas

The optional half of a ward: people to help, things to find, and alleys that
lead to places off the main route. All of it is made of nodes and data files,
so you can add your own without writing code.

The words used here (node, scene, resource, Inspector) are in the
[glossary](glossary.md).

## The one idea: marks

A **mark** is just a name the party remembers, such as `lantern_1`. Things in
the world leave marks, and a quest step is done once the party has every mark
it needs. That's the whole system.

| Node | Leaves its mark when |
|---|---|
| `KeepsakePickup` | the hero touches it (the mark is the collectable's id) |
| `QuestLamp` | the hero lights it with Up |
| `QuestPlace` | the hero gets there |
| `QuestFight` | every enemy that started inside its box is beaten |
| `AmbushArena` | the locked-in fight is won (**Mark Id**) |
| `QuestGiver` | they're spoken to the first time (**Talk Mark**) |

Marks last until **New Game**. They aren't written to disk yet, because the
game has no saving. When it does, the lists to store are `keepsakes`,
`quests_active` and `quests_done` in `scripts/heroes/party.gd`.

## What's in Cinder Ward

| Side quest | Who, where | What it takes | Reward |
|---|---|---|---|
| Two Bowls, Extra Egg | the man by the noodle shop | his photo, in Laundry Court | Lucky Egg |
| Leave One Lit | Hana Mori, Lantern Row | light four lanterns | Paper Lantern |
| Count to Nine | Miss Imai, Market Row | the drawings in Market Row and her register in the Line 3 siding | credits and XP |
| The Name Board | the board in the old dojo | six cedar name tags | Cedar Tag |

Ways in, from the street: Lantern Row (x 936), Laundry Court (2840), the
siding hatch (11320) and Market Row (15860 and 16496). The dojo is through the
gate at the far end of Lantern Row. Its back lane comes out at 2256, and stays
bolted from the street until you've left by it once.

## Add a side quest

1. **The quest.** In the FileSystem dock, right-click `data/quests/` →
   **Create New → Resource** → `QuestData`. Save it as `<id>.tres` and set
   **Id** to the same name. Fill in the title, the giver, the place and a
   summary. **Ward** is the mission's id, e.g. `cinder_ward`.
2. **The steps.** Under **Steps** add a `QuestStep` for each line of the
   quest. Write what the player should do, and list the marks it **Needs**.
3. **The things to do.** Add the nodes from the table above to the stage scene
   and give each its mark. Press **Ctrl+A** in the Scene dock and type the
   node's name to find it.
4. **The person.** Add a `QuestGiver` where they stand and set its **Quest
   Id**. Write what they say in **Offer**, **Remind**, **Finish** and
   **After**, one line each as `NAME: words`. For a Hollow who wakes up, point
   **Hollow** at their node.
5. Play the stage. The quest shows in the pause menu under **Side quests**.

## Add a collectable

1. Create a `CollectableData` in `data/collectables/`, named after its id.
   **Kind** is a keepsake (one of a set), an Ember Core (+10 max HP for the
   whole crew, for good) or a memory (needed by a quest, not counted).
2. Add a `KeepsakePickup` to the stage and type the id into **Collectable Id**.

Keep Ember Cores to about three in a ward, or the crew gets too tough.

## Add a side area

Cinder Ward's five side areas live in one scene, `scenes/levels/cinder_side.tscn`,
placed inside `cinder_ward.tscn`. It is built like a stage and sits far below
the street (y 2000 and down), so the two never touch.

1. Open `cinder_side.tscn`. Under `Level`, add `SolidBlock`s for the floor and
   platforms, at least 600 px away from the other areas.
2. Under `Stage/Areas` add a `SideArea` and drag its orange handles round the
   place. It must be at least 640 x 360, one screen. Its title, light, rain
   and music are in the Inspector.
3. Add a `BuildingDoor` under `Stage/Doors` here and one in `cinder_ward.tscn`,
   and link them to each other. **Opens From Other Side** makes a shortcut
   that's bolted until someone comes through from the far end.
4. Save the scene. That writes `levels/cinder_side/layout.json`.
5. Rebuild the 3D with `python3.11 tools/blender/build_cinder_side.py` (needs
   `pip install bpy`; see [art-pipeline.md](art-pipeline.md)).

Falling in a side area puts the hero back at the door they came in by, or at
the area's last checkpoint. A `StoryBeat` in a side area should have an **X
Range**, so that it doesn't play for someone coming in from the far end.

Hero jump: safe steps are about 54 px up over a 40 px gap. More in
[stage-editing.md](stage-editing.md#how-high-can-the-hero-jump).

## Renji's memory

`Quests/Memory` in the dojo is a `DojoMemory` (`scripts/world/side/dojo_memory.gd`).
Its lines are in the Inspector, so you can rewrite them without code. It plays
by itself once, and again with Up. A / Enter moves a line on, and Esc / Start
skips it.

To make another memory for another place, write a script that extends
`MemoryScene` (`scripts/world/side/memory_scene.gd`) and fill in `_play_out()`:
put people on the stage with `actor()`, then `await say(lines)`,
`await wait(seconds)` and `await fade(amount, seconds)`.

**Keep these for later chapters:** what lies under the dojo, what happened to
Takeda, and why Ignis left. The memory stops at the fire on purpose.

## Test it

`godot --headless --path . res://tests/side_areas_test.tscn` goes through every
door, makes every climb, plays the memory, and finishes every quest. If you
move a platform, run this one.

Art and music still to make: [cinder_side_art_prompts.md](../cinder_side_art_prompts.md).
