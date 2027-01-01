# Editing a stage in Godot

Every floor, ledge, wall, checkpoint and zone in Cinder Ward is a node you can
see, drag and resize in Godot's 2D editor. No JSON, no code. This page walks
through it step by step.

![Noodle Street in the 2D editor: each block is labelled with its name and kind](stage-editor.png)

## First time: check the plugin is on

The orange resize handles come from a small editor plugin in
`addons/stage_tools/`. It is switched on in the project already. If you don't
see handles when you select a block:

1. **Project → Project Settings → Plugins**.
2. Tick **Enable** next to **Stage Tools**.

## Open the stage

1. In the **FileSystem** dock (bottom left), open `scenes/levels/` and
   double-click `cinder_ward.tscn`.
2. Click **2D** at the top of the window.
3. Find your way around:
   - **Scroll wheel** zooms. **Middle-mouse drag** (or Space + drag) pans.
   - Select a node in the **Scene** dock and press **F** to jump to it.
   - The thin grey cross is (0, 0): the street surface at the start of the
     level. Up is negative y, down is positive y.

The scene dock is laid out like this:

| Node | What it is |
| --- | --- |
| `Set3D` | The 3D background (built in Blender). Look at it in the **3D** tab. |
| `Level` | The **blocks**: everything the hero stands on or bumps into. |
| `Stage/Bounds` | How far the camera can scroll (light blue box). |
| `Stage/ArtZones` | Which art style each stretch uses (coloured bands). |
| `Stage/Zones` | Where zone names pop up, rain turns on/off, the light changes (green dashed lines). |
| `Stage/Checkpoints` | Respawn points (yellow flags). |
| `Stage/BossArena` | (when the stage has a boss) where the fight's walls close (red lines). |
| `Stage/Gates` | `FlameGate` barriers that shatter only on Renji's Flame Dash. |
| `Stage/Hazards` | `ArcHazard` timed electrical conduits and live rails. |
| `Stage/Pits` | `PitZone` rooftop chasms that deal fall damage and return the hero to a safe ledge. |
| `Stage/Ambushes` | `AmbushArena` temporary combat lock-ins that open once their wave is beaten. |
| `Stage/Platforms` | (Ward-7) `MovingPlatform` hoists and trays the hero rides. |
| `Stage/SearchLights` | (Ward-7) `SearchLight` beams that call in an enemy. |
| `Stage/Story` | `StoryBeat` talk that plays as you walk past, and `StoryScene` cutscenes. See [cutscenes.md](cutscenes.md). |
| `Decor` | Your own 2D sprites. Empty to start with. |
| `Enemies`, `Items` | Troopers and pickups. |
| `Hero` | Where the hero starts. |
| `Relay` | The goal. Touching it clears the mission. |

The blocks and markers are only drawn in the editor. In game they're
invisible (press **F1** while playing to see the blocks).

## Move or resize a block

1. Click a block in the view, or pick it under `Level` in the Scene dock.
   Its name and kind are written on it, e.g. `Dumpster (dumpster)`.
2. **Move it**: drag it with the mouse, or use the arrow keys for small steps.
3. **Resize it**: drag one of the **orange dots** on its edges and corners.
   It snaps to 4 px; hold **Alt** while dragging for 1 px steps. The size and
   position show above the block while it's selected.
4. Or type exact numbers: in the **Inspector** (right), set **Size**, and
   **Transform → Position** for the top-left corner.
5. **Ctrl+Z** undoes anything.

Block settings in the Inspector:

- **Size**: width and height in game pixels.
- **One Way**: tick it for a platform you can jump up through from below and
  drop down from (down + jump). Ledges, awnings and catwalks are one way.
- **Kind**: tells the Blender build what to put there (see
  [the 3D background](#the-3d-background)). It doesn't change gameplay.

## Add a block

The easy way is to copy one that's close to what you want:

1. Select a block (say `Crate1`) and press **Ctrl+D** to duplicate it.
2. Drag the copy where you want it and resize it.
3. Rename it (double-click its name in the Scene dock). Names become ids in
   `layout.json`, so give each block its own name.

From scratch: right-click `Level` → **Add Child Node** → search
**SolidBlock** → **Create**. Then set its size and kind.

For stairs, search **StairBlock** instead. The box is the whole flight, climbing
to the right (or to the left with **Down Right** on). Keep it at least twice as
wide as it is tall. The hero walks up it without jumping. Turn **Walk Past** on
for a stair in the middle of a room with one hero, like the one to the bunker's
loft: the floor in front stays open, and Up at the foot takes the stairs.

To delete a block, select it and press **Delete**.

## How high can the hero jump?

So you don't build a ledge nobody can reach:

- A full jump rises about **72 px**.
- Landing on something **55 px higher**, the hero travels about **80 px**
  sideways.
- A short tap of jump is about half the height.

A grid helps: turn it on under **View → Grid**, and set its step (8 or 16 px
works well) with **Configure Snap** in the **⋮** menu next to the snap buttons.

## How low can a platform hang?

Heroes are 72 px tall. Put awnings and catwalks at least **100 px** above the
floor so nobody walks through them head first, and a crate about 50 px tall
beside them as the first step up. `tests/cinder_ward_test.tscn` names anything in
Cinder Ward that hangs too low or cuts into another platform.

## Checkpoints

Each yellow flag under `Stage/Checkpoints` is a respawn point.

- Drag the **flag** to where the hero should reappear. Put it on a floor.
- The **dashed yellow line** is the trigger: once the hero passes it, that
  flag becomes the respawn point. Move the line with **Trigger Offset** in the
  Inspector (negative = left of the flag).
- Add one with **Ctrl+D** on an existing flag.

## Zones (names, rain and light)

Each green dashed line under `Stage/Zones` starts a new zone when the hero
walks past it. In the Inspector:

- **Title** and **Subtitle**: the name that fades in. Leave Title empty for
  no name (handy for just changing the light).
- **Rain**: on or off.
- **Ambient**: the colour the whole scene fades to. Click the swatch to pick.
- **Music**: the track that crossfades in, by file name in `assets/music/`
  (e.g. `cinder_yard`). Empty keeps the previous zone's music. The boss arena
  has a **Music** field too, for the fight. See [music.md](music.md).

Only the line's left/right position matters; drag it up or down to wherever
is easy to see.

## Art zones

The coloured bands under `Stage/ArtZones` say which art style each stretch
uses: `street`, `yard`, `tunnel` or `rooftop`. Each one picks the 2D
foreground pieces for that stretch and the Blender build dresses its blocks
in that style.

- Drag the band to move where it starts. Its height (y) is the floor line
  the foreground pieces sit around.
- Drag the **orange dots** on its sides to make it longer or shorter.
- Change **Style** in the Inspector.

## Boss arena

If the stage has a boss, `Stage/BossArena` marks the fight: the two red lines
are where the walls close, the red band is the floor, and the dashed line is
where the fight starts when the hero walks past it.

- Drag the node to move the left wall and the floor.
- Drag the **orange dots** on its sides to move the walls apart or together.
- **Trigger Offset** in the Inspector moves the dashed line.

A block that a script brings to life, like the boss's van, has **Live**
ticked in the Inspector. The Blender build leaves live blocks out of the 3D
background, because the game places their model itself. Keep the block's
name as it is, since the boss script finds it by name.

## Gates, hazards, chasms and ambushes

- **Flame Dash gates (`Stage/Gates`, `FlameGate`)**: solid barriers that ignore
  normal attacks and shatter when Renji Flame Dashes through them. Set **Size**
  in the Inspector and place a solid ceiling block above the gate if you want to
  prevent jumping over it.
- **Electrical hazards (`Stage/Hazards`, `ArcHazard`)**: place on a floor
  surface (`y` = floor height). **Width** and **Height** set the arc area;
  **Idle Time**, **Warn Time**, **Active Time**, **Phase Offset** and **Damage**
  tune the discharge cycle.
- **Rooftop chasms (`Stage/Pits`, `PitZone`)**: place in the gap below two
  rooftops. Falling in deals **Fall Damage** and places a surviving hero back on
  **Fallback Spawn** (or the stage's last recorded safe floor spot when left at
  `(0, 0)`).
- **Ambush lock-ins (`Stage/Ambushes`, `AmbushArena`)**: works like a mini boss
  arena. When the hero passes `x + Trigger Offset`, glowing walls close at the
  left and right edges until every `cinder_enemy` inside `[x, x + Width]` is
  defeated.

## Moving platforms, lasers, searchlights and dialogue

These came with Ward-7 (`scenes/levels/ward7.tscn`). To use one in another
stage, copy the node from there, paste it under the same parent in yours and
change it in the Inspector.

- **Moving platforms (`Stage/Platforms`, `MovingPlatform`)**: the platform
  glides from where you put it to the **dashed box**. **Travel** sets how far:
  `(300, 0)` is 300 px right, `(0, -150)` is 150 px up. **Travel Time** is
  seconds for one way and **Wait Time** is the stop at each end. **Style** picks
  the 3D model: `hoist`, `meat_rail`, `gondola` or `lift`. Its cables are part of
  the model, so nothing needs rebuilding.
- **Lasers (`Stage/Hazards`, `LaserGrid`)**: like `ArcHazard`, but a curtain
  from the floor up. Tick **Sealed** for lasers that never switch off and can't
  be passed.
- **Searchlights (`Stage/SearchLights`, `SearchLight`)**: place the node at the
  lamp. **Swing** is how far it sweeps and **Spot Time** is how long the hero can
  stand in the beam before it calls in an enemy (at most **Max Calls** times).
- **Dialogue (`Stage/Story`, `StoryBeat`)**: open **Lines** in the Inspector and
  type each line as `NAME: what they say`. They play once, when the hero walks
  past the node, without stopping the game.

Saving the scene exports the gates, hazards, chasms, ambushes, platforms,
lasers and searchlights into `layout.json` so the Blender
build adds door frames, emitters and lighting around them.

## Ward-7's districts

The places around Ward-7's rooftops are scenes of their own in `scenes/areas/`
(`ward7_tenement_row.tscn` is the street and its night market). Open one and
edit it like a stage: blocks under `Level`, enemies under `Enemies`, people
under `People`, and doors, notes, side quests and pickups under `Stage`. Floor
level is y = 0.

`ward7.tscn` holds each one under `Areas`, far below the roofs, and a pair of
**BuildingDoor** nodes joins them. Keep `Enemies` above `Stage` in the tree, or
a **QuestFight** can't find its enemies. After moving blocks, save, rebuild the
3D set, and run `tests/ward7_areas_test.tscn`, which tries every jump.

## Camera bounds

`Stage/Bounds` (light blue box) is how far the camera may scroll. Drag its
orange dots. Keep it around everything the player can reach.

## Decorate with 2D art

`Decor` is for your own sprites on the play plane, e.g. a sign, a pipe, a pile
of crates.

1. In the FileSystem dock, open `assets/tiles/cinder_ward/` (or any folder
   with your PNGs).
2. Select `Decor` in the Scene dock, then **drag a PNG into the 2D view**.
   Godot makes a Sprite2D under `Decor` where you drop it.
3. Move it, and flip it with **Flip H** in the Inspector.
4. It draws behind the hero and enemies. To put it in front, set
   **Ordering → Z Index** to `10` in the Inspector.

New PNGs: save them anywhere under `assets/` and they show up in the
FileSystem dock. The project already draws every sprite with crisp pixels,
so there's nothing to set. Keep to the art pixel size in
[art-pipeline.md](art-pipeline.md) so they match the rest.

## Enemies and items

These were already normal nodes:

- **Move** a trooper or pickup by dragging it.
- **Add** a trooper: drag `scenes/enemies/trooper.tscn` from the FileSystem
  dock into the view, then in the **Node** tab (next to Inspector) → **Groups**,
  add it to `cinder_enemy` so the mission-clear screen counts it.
- **Add** an item: drag in `scenes/items/item_pickup.tscn`, set **Item Id**,
  and add it to the `cinder_item` group.

## Save and play

1. **Ctrl+S** saves the scene. The Output panel says
   `Stage Tools: wrote res://levels/cinder_ward/layout.json`.
2. **F6** plays the scene you have open (F5 plays from the title screen).
3. **F1** in game shows the blocks, so you can check they line up.
4. **R** in game restarts the stage. You keep your gear and levels.

## The 3D background

The 3D background is built in Blender from `levels/cinder_ward/layout.json`,
the file Godot writes when you save. So gameplay changes the moment you save,
but the 3D picture stays where it was until you rebuild it. Until then you
might stand on a crate that isn't drawn, or walk through one that is. That's
normal while you're working: press F1 to see where the blocks really are.

To rebuild:

1. The first time: **Editor → Editor Settings**, search `stage_tools`, and set
   **Blender Path** to your Blender program (Blender 4.2 or newer).
2. **Project → Tools → Rebuild stage 3D set (Blender)**. It takes a minute or
   so; Godot reimports the set when it's done.

Or from a terminal:
`blender --background --python tools/blender/build_cinder_ward.py`

What follows your edits when you rebuild:

- **Blocks** get 3D geometry where you put them, sized to match. Inside an art
  zone they're built in that zone's style.
- **Kind** picks the shape: `street`, `wall`, `awning`, `ac`, `balcony`,
  `skybridge`, `dumpster`, `transformer`, `crate`, `catwalk`, `step`,
  `tunnel_floor`, `ceiling`, `van`, `rooftop`, `plinth` (a solid raised floor),
  `bench` (a low ledge drawn as machinery behind the hero). Anything else becomes a plain
  concrete block.
- **The relay** mast moves with the `Relay` node.

What doesn't follow yet: the background dressing (buildings behind the
street, signs, the water tank, lamp posts) is placed by hand in
`tools/blender/build_cinder_ward.py`, in the `dress_*` functions. If you
move a big stretch of the level, those stay where they were.

## Check you haven't broken the route

Run the Cinder Ward test. It checks every jump on the main route and the
rooftop route, and that `layout.json` matches the scene:

```
godot --headless --path . res://tests/cinder_ward_test.tscn
```

If a jump you changed fails, either adjust the ledge or update the jump's
numbers in `tests/cinder_ward_test.gd`. If you only moved things off the
tested route, it should still pass.

If it says `layout.json` doesn't match, open the scene and save it (or run
`godot --headless --path . res://tools/godot/write_stage_layout.tscn`).

## Making a new stage

1. Right-click `scenes/levels/cinder_ward.tscn` → **Duplicate**, name it after
   the new stage.
2. Open the copy. On the root node, set **Layout Path** to a new file, e.g.
   `res://levels/<stage>/layout.json` (make the folder first in the FileSystem
   dock).
3. Delete the blocks, enemies and items you don't need, and build your own.
4. For a 3D background, copy `tools/blender/build_cinder_ward.py`, change its
   `LAYOUT` and output paths, set **Blender Script** on the root node to the
   copy, and point `Set3D/Ward`'s child at the new `.glb`.

Ward-7 was made this way, so its files are the example to copy:
`scenes/levels/ward7.tscn`, `scripts/world/ward7.gd` and
`tools/blender/build_ward7.py`. The root script extends Cinder Ward's
(`scripts/world/cinder_ward.gd`), which reads everything from the nodes.

On the root node, **Mission clear** in the Inspector sets the end panel: its
headline, the boss's name, and **Next Stage**, the scene it carries on to. The
party keeps its levels and gear. To list the stage on the bunker's mission
board too, see [hub.md](hub.md).

`Set3D/Ward` has a **Own Textures**: the stage's own texture folder. A texture
missing there comes from Cinder Ward's.

## Under the hood

For when you're curious:

- `scripts/world/solid_block.gd`: a block. Draws itself; makes its collision
  shape when the game starts.
- `scripts/world/stage/`: the markers (`stage_bounds.gd`, `stage_art_zone.gd`,
  `stage_zone.gd`, `stage_checkpoint.gd`, `stage_boss_arena.gd`) and `stage_layout.gd`, which reads
  them all into the layout and writes `layout.json`.
- `addons/stage_tools/stage_tools.gd`: the resize handles, writing
  `layout.json` on save, and the Blender menu item.
- `scripts/world/cinder_ward.gd`: reads the markers at the start of the game
  (checkpoints, zones, camera bounds, art zones).
