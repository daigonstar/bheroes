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
| `QuestSwitch` | the hero uses it with Up: a valve, a letterbox, a whistle. **Needs** makes it wait for other marks first |
| `QuestPlace` | the hero gets there |
| `QuestFight` | every enemy that started inside its box is beaten |
| `AmbushArena` | the locked-in fight is won (**Mark Id**) |
| `QuestGiver` | they're spoken to the first time (**Talk Mark**) |

Marks are saved with the game and last until **New Game**. Once players have a
mark, don't rename it ([saving.md](saving.md)).

## What's in Cinder Ward

| Side quest | Who, where | What it takes | Reward |
|---|---|---|---|
| Two Bowls, Extra Egg | the man by the noodle shop | his photo, in Laundry Court | Lucky Egg |
| Leave One Lit | Hana Mori, Lantern Row | light four lanterns | Paper Lantern |
| Count to Nine | Miss Imai, Market Row | the drawings in Market Row and her register in the Line 3 siding | credits and XP |
| The Name Board | the board in the old dojo | six cedar name tags | Cedar Tag |
| Six O'Clock | Mags, the Cinder Stack | three valves, then the whistle at the top | Stoker's Gloves |
| Bottle Post | Wick, the Downworks | four bottles on the way down, then the fight in the sump (two drones; the Dredger joins them once its contract is taken) | Harbour Glass |
| The Last Round | Mr. Lund, Kiln Heights | his bag, then letters to doors 12, 23 and 31 | Postman's Strap |
| Mind the Tomatoes | Nadia, the roof of Kiln Heights | clear the patrol off the roof | credits and XP |

Ways in, from the street: Lantern Row (x 936), Laundry Court (2840), the
siding hatch (11320) and Market Row (15860 and 16496). The dojo is through the
gate at the far end of Lantern Row. Its back lane comes out at 2256, and stays
bolted from the street until you've left by it once.

The three tall areas are in `scenes/areas/cinder_heights.tscn`:

| Area | Way in | Way through | Shortcut back |
|---|---|---|---|
| The Cinder Stack | the works gate, x 8900 | **up** the furnace hall and the inside of the chimney, two lifts | an ash chute from the crown to the hall |
| The Downworks | the storm drain, x 3720 | **down** five floors of drains; the sump fight is optional | the outfall to the street, x 4560, bolted until you've used it |
| Kiln Heights | the alley, x 15520 | **up** nine floors of balconies, three lifts | the roof stair to the main rooftops, x 17800, bolted until you've used it |

Cinder Ward has these collectables: six name tags, six old postcards (two in each
tall area) and three Ember Cores.

The Flooded Metro's five are in [metro.md](metro.md#side-quests). The City Centre's seven are in [city-centre.md](city-centre.md#side-quests).

Cinder Ward also has four **Echo Shards**, three of them in rooms that only one
hero can open. Every ward has some: see [hero-secrets.md](hero-secrets.md).

## Add a side quest

1. **The quest.** In the FileSystem dock, right-click `data/quests/` →
   **Create New → Resource** → `QuestData`. Save it as `<id>.tres` and set
   **Id** to the same name. Fill in the title, the giver, the place and a
   summary. **Ward** is the mission's id, e.g. `cinder_ward`. Set **Hero** only
   for a side mission that belongs to one hero ([party.md](party.md)).
2. **The steps.** Under **Steps** add a `QuestStep` for each line of the
   quest. Write what the player should do, and list the marks it **Needs**.
3. **The things to do.** Add the nodes from the table above to the stage scene
   and give each its mark. Press **Ctrl+A** in the Scene dock and type the
   node's name to find it.
4. **The person.** Add a `QuestGiver` where they stand and set its **Quest
   Id**. Write what they say in **Offer**, **Remind**, **Finish** and
   **After**, one line each as `NAME: words`. For a Hollow who wakes up, point
   **Hollow** at their node.
   **A Hollow only wakes once their ward's relay is down.** Make the last step need the ward's id,
   e.g. `cinder_ward`, and write in **Held** what happens when everything else is done: they nearly
   wake, and slip back. `tests/story_test` checks that both are there.
   Two extras for longer stories: **Also Done** names another quest, and if
   that one is finished too, the lines in **Finish Extra** are added. **Finish
   Only** is for a quest that starts in one place and ends in another: that
   giver does nothing until every step is done.
5. Play the stage. The quest shows in the pause menu under **Side quests**.

## Courier Board contracts

A contract is a quest with **Board** ticked. Nothing it counts can be met or done
until somebody has asked for it: either the contract has been taken, or a side
quest that needs the same mark has. You don't set this up; the game works it out
from the marks in the contract's steps (`Party.objective_open()`).

| Node | Until it's asked for |
|---|---|
| `AmbushArena`, `QuestFight` | its enemies aren't in the ward and no walls close. They fade in when a side quest opens it on the spot |
| `AmbushBoss` | the boss isn't there |
| `QuestSwitch` | no prompt, and it does nothing |

Two extras: list a prize behind an arena in its **Also Held**, so it can't be
picked up early, and set **About Job** on a `StoryBeat` that talks about the fight.

Other nodes that leave marks (`QuestLamp`, `QuestPlace`, pickups) don't wait yet, so
don't use them for a contract. `contracts_test` checks every contract, and fails if
you do.

## Add a collectable

1. Create a `CollectableData` in `data/collectables/`, named after its id.
   **Kind** is a keepsake (one of a set), an Ember Core (+10 max HP for the
   whole crew, for good) or a memory (needed by a quest, not counted).
2. Add a `KeepsakePickup` to the stage and type the id into **Collectable Id**.

**Appears After** keeps one hidden until a mark has been left, e.g. until
someone has told you about it.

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

### A tall area

`cinder_heights.tscn` works the same way, with its own layout
(`levels/cinder_heights/layout.json`) and 3D script
(`tools/blender/build_cinder_heights.py`). Three things matter more when you
build upwards:

- Overlap platforms by at least 24 px and make them one way, so the hero can
  jump straight up through them. Keep each step to 56 px.
- For a long rise use a lift: a `MovingPlatform` under `Stage/Platforms`. Set
  **Travel** to `(0, -300)` to go up 300 px.
- Put a checkpoint every four or five steps. Falling costs a climb, so the
  shortcut back should open from the top.

Someone living there is a `HubNpc` under `People`, with a `QuestGiver` on the
same spot.

## Renji's memory

`Quests/Memory` in the dojo is a `DojoMemory` (`scripts/world/side/dojo_memory.gd`).
Its lines are in the Inspector, so you can rewrite them without code. It plays
by itself once, and again with Up. A / Enter moves a line on, and Esc / Start
skips it.

To make another memory for another place, write a script that extends
`MemoryScene` (`scripts/world/side/memory_scene.gd`) and fill in `_play_out()`:
put people on the stage with `actor()`, then `await say(lines)`,
`await wait(seconds)` and `await fade(amount, seconds)`. If somebody should stand
with the hero for the lines afterwards, put them there in `_back()` and take
them away in `_done()` (`chiyo_memory.gd` does this).

**Keep these for later chapters:** what lies under the dojo, what happened to
Takeda, and why Ignis left. The memory stops at the fire on purpose.

## Dock 19

The main stage is `scenes/levels/dock19.tscn` (Chapter 4). Its four side places
are scenes of their own, built like Ward-7's districts:

| Place | Scene | Ways in | Quests |
|---|---|---|---|
| Harbour Row | `scenes/areas/dock19_harbour_row.tscn` | the harbour gate, the Drydock, the breakwater | By Hand (Wick's letters), Keep The Kettle On, The Evening Boat |
| The Drydock | `scenes/areas/dock19_drydock.tscn` | the harbour gate, Harbour Row, the sheds' cellar | Names On The Hull |
| Quarantine Sheds | `scenes/areas/dock19_sheds.tscn` | the burning quay, the Drydock's outfall | Nobody Signed For |
| Harbour Light | `scenes/areas/dock19_light.tscn` | Harbour Row, and a cable down to Crane Four | (the great lamp, for The Evening Boat) |

The docks also added two pieces any stage can use. A `StoryScene`
(`scripts/world/side/story_scene.gd`) is a conversation the hero stands still
for: put it under `Stage/Story` and type its lines in the Inspector. A
`FireJet` (`scripts/world/stage/fire_jet.gd`) is a burst of fire from the floor:
put it under `Stage/Hazards`.

**Keep these for later chapters:** the letters stay unread, and what the clinics
do with the patients stays unsaid. The mark `wick_father_shipped` remembers that
the crew knows where Wick's father, Joss Arlen, was sent.

## Test it

`godot --headless --path . res://tests/side_areas_test.tscn` goes through every
door, makes every climb, plays the memory, and finishes every quest. If you
move a platform, run this one. `res://tests/heights_test.tscn` does the same for
the tall areas, lifts and the sump fight included, and
`res://tests/dock19_areas_test.tscn` for Dock 19.

Art and music still to make: [cinder_side_art_prompts.md](../cinder_side_art_prompts.md)
and, for the tall areas, [cinder_heights_art_prompts.md](../cinder_heights_art_prompts.md),
and for Dock 19, [dock19_art_prompts.md](../dock19_art_prompts.md) and
[dock19_music_prompts.md](../dock19_music_prompts.md).
