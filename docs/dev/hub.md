# The bunker hub

![The main room of the bunker](../images/hub/safehouse.png)

`scenes/hub/safehouse.tscn` is the first hub: the crew's underground bunker
below Cinder-Ward, with Subaru's noodle shop inside it. From left to right:
the lift landing, the noodle shop, the bookshelf door, the main room (Lantern,
the map table, air shaft fan, sofa, loft, workbench), the barracks and the
washroom. Open the scene and press **F6** to play just this.

In the game you reach it by clearing Cinder Ward: press Up on the clear screen.

## What's in the scene

| Node | What it holds |
|---|---|
| `Level` | The solid blocks: floor, walls, loft, stairs. Same as any stage ([stage editing](stage-editing.md)) |
| `Stage` | Camera bounds, zone names and music |
| `Stations` | Things you can use with **Up**: Subaru, Lantern, the map table, the bunks |
| `People` | Who's standing around |
| `Items` | Pickups |
| `Secrets` | False walls that fade when you're behind them |
| `Props` | Small 2D things standing in the rooms: bowls, boots, the lucky cat |
| `Decor` | Your own 2D sprites, in front of the 3D rooms |
| `Set3D` | The 3D rooms, built by Blender. Don't edit these by hand |

## You're always Renji at home

Whoever was leading outside, the player is Renji in the bunker, and the other
hero leads again when you go out. Everybody else is one of the people there.
The `Hero` node's **Can Switch** box is off in this scene, which stops Tab / RB
and hides the bench on the HUD. In the pause menu, Tab / RB still shows the
other hero's gear so you can equip them.

## How the bunker follows the story

Several boxes in the inspector take **a point in the story**: a finished
mission (`cinder_ward`, `ward7`, `flooded_metro`, `dock19`, `city_centre`), a
mark (`sakura_joined`, `kuro_joined`, `volt_joined`, `centre_chiyo_gone`...) or
a finished quest. In code that's `Party.happened(id)`.

- **Appears After** on a person, station or prop: not there until then.
- **Gone After** on a prop: taken away again. Kuro's mat is two props: by the
  wall, and by the sofa once his side mission is finished.
- **Talks** on a station: what's said from each point on. Double-click a file in
  `data/hub/` to edit it. Each entry has **After**, **First** (the news, said
  once) and **Lines** (every time after that). **Move To**, **Routine**,
  **Strolls** and **Quiet** change where they stand and what they do. Before the first entry,
  the station's own **Lines** are used. A small amber light shows while there's
  news to hear.

Read [how everyone talks](../story/voices.md) before you write a line. A page
holds 190 letters.

### Cutscenes

![Sakura sees the bunker for the first time](../images/hub/scene_arrival.png)

The nodes under `Scenes` are cutscenes, written the same way as in the stages
(the list of `@` directions is at the top of `scripts/world/side/story_scene.gd`).
The people in the room are the actors, so there's no need for `@cast`: `@walk`,
`@act` and `@face` work on them by name. **After** is the point in the story it
waits for. When several wait at the same spot, only the newest plays. Use
`@camera x 66 seconds`: the 66 leaves room for the caption box under the floor.
**Starts** puts somebody elsewhere for the scene, and **Depths** nearer or further from us.

**One debrief between wards.** What happened and what's next is one scene with
Lantern, at 960, after each ward. Every other scene in here is about the people,
not the plot. `hub_test` counts the debriefs, so a new ward needs one.

### Naming Nine

Volt introduces herself as Nine. The first time home after Ward-7, the scene
`NamingNine` lets the player pick a name with `@name_nine`: Volt, Kyu, Rai or
Hikari. It can't be skipped, and old saves keep Volt.

**Write Volt in every line, quest and sign**, and `VOLT:` when she speaks.
`Party.with_names()` turns it into the right name as it's shown. A line has to
fit with the longest name too, which `story_test` checks. If you draw text in a
new place, pass it through `Party.with_names()`. The names are `VOLT_NAMES` in
`scripts/heroes/party.gd`, and Sakura's reasons are in `hub_scene.gd`.

### Ignis drops in

![Ignis at the noodle bar](../images/hub/scene_ignis.png)

The first time home after Dock 19 he's at the noodle bar with Sakura, in the
scene `IgnisDropsIn`. After that he's there on about one visit in three:
**Chance** on the `IgnisVisits` node. What they talk about is in
`data/hub/ignis_visits.tres`. Each visit picks one that hasn't been heard, and
newer chapters come first. To add one, give it an **Id** of its own.

Talk to him again on the same visit and he has a new excuse about Subaru's spoon.
Those are in `data/hub/ignis_spoon.tres`, told in the order written, one a visit.
To add one, copy another, give it its own **Id** and leave **Keep News** ticked.
A visit whose talk is ticked **Quiet** has no joke in it.

## Change what something says or does

Click a node under `Stations` and look at the inspector.

- **Action**: Talk, Shop, Map, Rest, Travel, Save, Jukebox or Soak.
- **Prompt**: the word next to "UP".
- **Lines**: one entry per page of talk. `Sakura: Hello` puts her name on the box.
- **Size**: how close the hero has to be.
- **Speaker**: the person whose "talk" animation plays.
- **Talks**: what they say as the story moves on, see above.
- **Lore Id**: something to read, see below.
- **Gift Item**, **Needs Item**, **Gift Lines**, **Done Lines**: hands over an
  item once, if the crew owns another one. The drinks machine works this way.

To add one, duplicate a station (Ctrl+D), drag it somewhere and change these.

![The barracks](../images/hub/barracks.png)
![The washroom](../images/hub/washroom.png)

## Things to read

Eight pieces of lore are in the bunker. A small light blinks on each one until
it has been read, and it stays in the pause menu under Ward Lore.

| Station | Entry in `data/lore/` |
|---|---|
| Plans | `bunker_plans` |
| Ledger | `subaru_ledger` |
| CommsDesk | `first_broadcast` |
| Rota | `barracks_rota` |
| BedRail | `bed_rail` |
| WashroomRules | `washroom_rules` |
| Hatch | `hatch_tag` |
| RunnerWall | `runner_letter` (hidden) |

**Add one.** Duplicate a file in `data/lore/`, change its id and text, then put
that id in a station's **Lore Id**. The station says its **Lines** first, if it
has any. Long text is cut into pages by itself. Season 1 lore must not give
away later seasons, so check it against the Story bible.

## Secrets (spoilers)

1. **The air duct** over the noodle shop hides the Lucky Coin. Climb from the
   loft and over the bookshelf wall.
2. **The runners' room** is behind the washroom's end wall. Wet footprints walk
   into it. Inside: Oda's letter and the Runner's Pin.
3. **The drinks machine** in the noodle shop takes the Lucky Coin, gives it
   back, and drops a Hot Can. Oda's letter hints at it.

## The city map

Press Up at the glowing table. After choosing a ward the player picks who goes
([party.md](party.md)). The map shows every ward in `data/wards/`:

| Looks like | Means |
|---|---|
| Red | the story has reached it, and its mission isn't finished |
| Gold | finished: that relay is ours, and you can go back |
| Blue, "???" | the story hasn't reached it yet, or its stage isn't in the game yet |

Finished missions are part of the save ([saving.md](saving.md)).

**Wards open in story order.** The first ward is open from the start. Every
other one opens when the mission before it is finished, going by **Order** in
`data/missions/`, and never shuts again. Two missions with the same Order open
together, and both must be finished before the next one opens. Picking a ward
that's too far on says which ward comes first.

**Going back.** A finished ward opens to walk around in: its boss stays beaten,
and the pause menu has **Back to the bunker**. To fight the boss again, reach
the relay and choose "run it again" (while testing, R does it at once).

**Testing a ward further on.** On the title screen, set **Options > All wards
(test)** to On. Every ward is then open on the map, and every pause menu has
**Back to the bunker**, so a new game can go anywhere in seconds. It's kept
until you turn it off, the map says when it's on, and players never see it: it
only exists when you run the game from Godot or as a debug build.

The rule is `Party.ward_open()` in `scripts/heroes/party.gd`, tested by
`tests/story_order_test`.

**Add a mission.** In the FileSystem dock, duplicate
`data/missions/cinder_ward.tres`, then change its id, title, briefing, scene
and order. The ward whose **Mission** is that id lights up by itself, once the
story gets there. All
eleven Season 1 wards are there already: look in `data/wards/` for the id.

**Move or add a ward.** Edit or duplicate a file in `data/wards/`. **At** is its
place on the map (x to the right, y to the back, which is north; the sea is along
the front) and **Layer** is the step it
stands on. Then run `python tools/blender/build_city_map.py` to move its
buildings. A new ward gets one plain block until you add a function with its
name to that script.

The ward pictures and markers are painted: `art_source/hub/map_wards.png` and
`map_icons.png`, cut by `python3 tools/slice_hub.py map_wards map_icons`.

The code is `scripts/ui/world_map.gd`, and the glow is `city_map.gdshader`.

## Lantern

Lantern stands by the table from the first visit, always hooded and masked.
The face, and the lab where gear gets upgraded, are kept for Episode 7.

## The shop

Subaru sells every healing item in `data/consumables/` at that item's **Price**,
three **Hot Noodle Specials** (one active at a time, giving a stat boost until
the next mission is cleared), and ward-unlocked gear from `data/items/` (any
`EquipmentData` with **Shop Price** > 0 once **Shop After** has been reached).
Credits come from enemies.

## The jukebox, bunks and soak tub

- **Jukebox**: plays the bunker theme, title theme, and ward/boss tracks from
  `assets/music/` unlocked as each ward is cleared. A chosen track stays on
  across hub rooms until you pick **Bunker (Default)** or leave.
- **Bunks**: heals the crew and re-rolls drop-in visitors (such as Ignis, once
  unlocked after Dock 19).
- **Soak tub**: shows the sign-up sheet, heals the crew, and adds a light
  defence and speed bonus until the next mission finishes (stacks with Subaru's
  noodle specials).

## Add a person

1. Duplicate a node under `People` and drag it where they stand.
2. Set **Sheet Id** to the name of their folder in `assets/npcs/`, and **Anim**
   to the row to loop (`idle`, `sit`...).
3. **Depth** is how many metres behind the hero they are. Subaru is at 2.2,
   behind the counter, so the counter hides their legs. **Lift** raises someone
   onto a stool.

**Routine** lists the rows they do in turn, like Subaru's wipe, idle, cook.
Leave it empty to just loop **Anim**. **After Talk** is a row they do once when
you stop talking: Lantern points at the map. **Walks** lets someone with a
`walk` row stroll that many pixels either way when `walk` comes up in their
routine, like the cat. **Strolls** is for someone with a place of their own: the
first `walk` in their routine takes them that many pixels away (minus is left),
the next one brings them home. Sakura goes to see what's on the map table and
comes back to the sofa. Write `walk` in pairs, with what they do there in between. Tick
**Follows** on their station either way, so you can talk to them wherever they are.

The bunker walks for Sakura, Kuro and Lantern are the built `_01b_walk.png` sheets
([art-pipeline.md](art-pipeline.md), "Walk cycles"). The painted ones
(`kuro_hub_walk.png` and so on) sit beside them. To use a painted one, put its
file name and row back in that person's `manifest.json` and pack again.

When a cutscene starts, whoever is out walks home. In a cutscene, `@walk KURO 200 75`
walks, and anything faster than 120 runs, if they have a hero sheet as **Stand In**.

If one frame of a sheet has a small mistake, `"fixes"` in its `manifest.json`
copies a box from another frame over it. Subaru's removes a second cloth that
was drawn in four of the wiping frames.

Borrowing a sheet: **Stand In** is any `anims.json`, **Stand In Anim** the row
to rest in and **Talk Anim** the one for speaking. Kuro, Volt and Ignis do this
until they have sheets of their own.

No sheet yet? They show up as a grey silhouette, so you can still place them.
Prompts for the first nine people are in
[hub_sprite_prompts.md](../hub_sprite_prompts.md).

## Add a small prop

Duplicate a node under `Props`, drag it so its bottom edge is where it should
stand, and pick a **Texture** from `assets/decor/hub/`. **Depth** is how many
metres behind the hero it is, so the counter hides what's behind it. A depth
below 0 puts it in front of the hero, nearly black; **Repeat** then makes a long
run of it. Props are drawn at one game pixel per picture pixel: 40 pixels are a
metre, so a 20 pixel cat is half a metre tall. Heights are set in
`tools/slice_hub.py`.

## Swap in your own art

| Art | Goes in | How |
|---|---|---|
| Textures and signs on the 3D models | `assets/textures/hub/` | `tools/slice_hub.py`, or save a PNG over one with the same name |
| Loose props | `assets/decor/hub/` | `tools/slice_hub.py`, then give one to a `Props` node |
| City map markers and ward pictures | `assets/ui/map/` | `tools/slice_hub.py` |
| People | `assets/npcs/<id>/` | `tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json` |
| Music | `assets/music/hub.ogg` | drop it in ([music](music.md)) |

## Move the furniture or rooms

Furniture is placed by the `FURNITURE` list in `tools/blender/build_hub.py`:
each line is a piece, then x (metres from the left; 40 game pixels = 1 metre),
how far back, and height. Change the numbers, then rebuild from **Project >
Tools** in Godot, the same way as Cinder Ward. If you move something you can
use, move its station too.

**Keep one scale.** Heroes are 72 px (1.8 m) tall. In `build_hub.py`, `panel()`
shows a picture at one game pixel per picture pixel, like the heroes, and
`trim()` shows Cinder Ward's tile pieces at two, like the walls. Both cut or
repeat a picture to fit; neither stretches it. So a picture in
`assets/textures/hub/` must keep its size in pixels: `tools/slice_hub.py` does
that for you. Doors people could use need to look taller than the heroes, even
at the back of a room.

Every piece is also its own model in `assets/3d/hub/kit/`, so you can drag a
sofa or a jukebox into another stage.

If you move blocks under `Level`, saving the scene updates
`levels/hub_safehouse/layout.json`. The room edges (`S0`, `M0`, `B0`, `W0`, `W1`, `B1` near
the top of the drawing code) have to follow if you move a wall between rooms.

## Not built yet

- The workbench, lockers, training post and hatch are only for show.
- The inner levels behind the locked hatch in the barracks (Lantern's lab and
  the rest), which open in Episode 7.
