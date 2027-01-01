# The ward map and the minimap

**Tab** (or M) or **Select** opens a map of the ward you're in and pauses the game. A
small map of the place around the hero sits in the top right corner while you
play. In the bunker the same button opens the [city map](hub.md) instead.

Neither is drawn by hand. The map is made from the stage's own nodes each time
the stage starts, so when you move a platform or add an alley, the map changes
with it.

## What the player sees

- Only what has been on screen is there. It fills in as you walk, one quarter of
  a screen's width at a time, and the save keeps it.
- Side areas sit above or below the main route, lined up with the door that
  leads to them. A dotted line joins the two doors once you've been through.
- A place you haven't been in is never shown, named or counted. The corner says
  how many you've found, not how many there are.

| On the map | Means |
|---|---|
| Blinking yellow door | You've stood at it but haven't been in |
| Red door | Locked, or bolted from the other side |
| Grey door | You've been through |
| Door with an arrow | A way to another ward. Grey while it's shut |
| Yellow diamond | A side quest. Filled in: go back, it's ready to finish |
| Pulsing hero-coloured diamond | Waiting or active character quest objective (or the next doorway leading to it); off-screen targets show an edge chevron on the minimap |
| Pale blue dot | Something you saw and didn't pick up or read |
| Padlock | Something only another hero can open (see below) |
| Mast with a light | The relay |

On the open map: move with the direction keys or the stick, **Enter / A** zooms,
**R / Y** turns the minimap on or off, **Esc / B** (or Tab / Select again) closes.

## I added something. Is it on the map?

| You added | What to do |
|---|---|
| A floor, wall or platform | Nothing, if it's a `SolidBlock` under `Level`. **Live** ones are left out |
| A side area | Nothing, if it's a `SideArea` with a **Title** and a door leads to it |
| A room with its own camera box | Nothing. It's named after the label of the door outside |
| A door, a way to another ward, a quest, a pickup | Nothing |
| A spot that needs a certain hero | Put it in the group `map_locked` (Node dock > Groups). It gets a padlock once it's been on screen. For the padlock to go away, its script needs `func map_open() -> bool:` that says true once it's open |
| A stage | Nothing, if its root uses `cinder_ward.gd` or extends it |

The save remembers a place by its node's name, so don't rename a `SideArea`
or the folder it's in once people are playing: they'd have to explore it again.
Moving it is fine.

## Where the code is

| File | Does |
|---|---|
| `scripts/world/map/ward_atlas.gd` | Reads the stage, remembers what's been seen, finds each place its spot, lists the marks |
| `scripts/world/map/ward_place.gd` | One place: its floors and which parts have been seen |
| `scripts/ui/ward_map.gd` | The full screen map and its buttons |
| `scripts/ui/minimap.gd` | The corner map. The HUD adds it |
| `scripts/ui/map_art.gd` | Colours and little drawings, shared by both |

To change the look, start with the colours at the top of `map_art.gd`.
`Minimap.SIZE` is the corner map's size and `ZOOM` how much fits in it.

`tests/ward_map_test` checks every ward: all places are there, none overlap,
only what's been seen shows, and a save brings it back.
