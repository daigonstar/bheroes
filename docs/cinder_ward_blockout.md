# Cinder Ward blockout

A playable, 3 to 5 minute run through Cinder Ward with a low-poly 3D set behind the 2D heroes. It's the first step of the [Cinder Ward vertical slice plan](https://claude.ai/artifact/Vs3p43vPKw1YVjwjsX1zHm): it checks scale, camera, jump distances and the 3D-behind-2D look before any final art is made. Noodle Street (the first 1500 px) is now detailed, textured 3D in a 32-bit style, built from Robb's Cinder Ward tile set; 2D art is used only in the foreground. The rest of the ward is still blockout geometry. Heroes and troopers are still the placeholder sprites.

![Noodle Street](images/cinder_ward/01_street.png)

## Play it

Open the project in Godot 4.5 and press **F5**, then choose New Game on the [title screen](title_screen.md). The old test room is still at `scenes/rooms/test_room.tscn` (open it and press F6).

The route: Noodle Street, the Sector 4 transformer yard, down the steps into the transit tunnel, past the van wreck and the escort sergeant, up the service shaft, and onto the rooftop with the Beacon relay. Touching the relay clears the mission and shows your time, troopers beaten and gear found. R restarts, F1 shows hitboxes and the collision shapes.

Two optional climbs hide gear: over the noodle-shop awning and up the fire escape to the skybridge (Stormfang), and up the yard's pipe bridge to the gantry (Ward Coat). One yard trooper drops the Kindred Ring.

| | |
|---|---|
| ![Skybridge](images/cinder_ward/02_skybridge.png) | ![Transformer yard](images/cinder_ward/03_yard.png) |
| ![Transit tunnel](images/cinder_ward/04_tunnel.png) | ![Service shaft](images/cinder_ward/05_shaft.png) |

![The relay and the Archon Spire](images/cinder_ward/06_relay.png)

## How it fits together

```
levels/cinder_ward/layout.json        every solid shape, checkpoint and zone name
tools/blender/build_cinder_ward.py    builds the 3D set from layout.json + set dressing
assets/3d/cinder_ward/cinder_ward_set.glb   the built set (what Godot loads)
assets/3d/cinder_ward/kit/*.glb       19 pieces on their own, for reuse in other wards
art_source/blender/cinder_ward_set.blend    the set, to open in Blender
scenes/levels/cinder_ward.tscn        the level: 3D set, hero, troopers, items, relay, UI
scripts/world/cinder_ward.gd          colliders from layout.json, 3D camera sync, checkpoints, zone titles, rain, mission clear
scripts/world/ps1_set.gd              PS1 materials and lights for any imported set
shaders/ps1_lit.gdshader, ps1_neon.gdshader   vertex-snapped, vertex-lit look
tests/cinder_ward_test.tscn           headless test of the level and every jump on the route
tools/godot/capture_level.gd          screenshots of the level from given positions
```

- **One layout, two builders.** `layout.json` lists every floor, ledge and wall in game pixels (y grows downward, the street is y = 0). Godot builds invisible colliders from it and the Blender script builds the 3D geometry from the same numbers, so what you see is what you stand on.
- **Scale.** 40 game pixels = 1 metre, so a 72 px hero is 1.8 m tall. The gameplay plane is Blender Y = 0 (Godot z = 0); scenery sits behind it at positive Blender Y.
- **Camera.** The 3D camera follows the 2D camera and looks straight ahead from 12 m, with a field of view worked out so the z = 0 plane lines up pixel for pixel with the 2D layer. Scenery further back moves slower on its own, so the depth is real parallax.
- **Look.** `lit` surfaces use the vertex colours with per-pixel lighting and screen-snapped vertices (the PS1 wobble). `neon` surfaces are unlit glow for signs, windows and lamps. Empties named `lamp_RRGGBB_<range>_<energy>_<n>` become omni lights in Godot. Fog and a dim moon come from the scene's `WorldEnvironment`.
- **Rain** is a 2D particle layer in front of everything, and stops inside the tunnel.

## Noodle Street: textured 3D from the tile set

Robb's direction after the 2D test: the environment is 3D and has to look 32-bit; 2D art is for the foreground only. `layout.json` lists Noodle Street under `art_zones`; there the Blender script skips the plain blockout blocks and `dress_street` builds the street in detail instead.

![The noodle shop](images/cinder_ward/07_noodle_shop.png)

| | |
|---|---|
| ![Fire escapes](images/cinder_ward/08_fire_escape.png) | ![Skybridge](images/cinder_ward/02_skybridge.png) |

- **The tile set.** Robb's four sheets live in `art_source/tilesets/cinder_ward/` (street, industrial, tunnel, rooftop). `python tools/slice_cinder_tiles.py` removes the guide grid and scales each sheet so one art pixel is one pixel. It writes every piece at 1x into `assets/textures/cinder_ward/` (textures for the 3D set) and at 2x into `assets/tiles/cinder_ward/` (2D foreground sprites), plus tiling textures for walls, pavement, kerb and road, and `pieces.json` with sizes. Add a piece by naming its cells in `PIECES` and rerunning.
- **How the 3D uses it.** Texture density is fixed at 0.05 m per art pixel (2 game pixels on the play plane, so the set matches the 72 px heroes). Walls, pavement, kerb and road use tiling textures (`tex_<name>` materials, box-projected UVs). Shutters, the noodle counter, railings, catwalks, ladders, AC fronts, crates and bins are tile-set pieces fitted onto 3D quads and solid bodies (`cut_<piece>`, clear pixels cut out). Signs and lanterns glow (`glow_<piece>`), each with a light in front so the walls pick up their colour. Contact shading is baked into the vertex colours near the ground.
- **Detail.** Shopfronts sit 0.6 m behind the play plane, so the awning, the AC unit (on L brackets) and the fire escapes (on wall braces) really hang off the walls. Buildings have pilasters, framed and recessed windows with sills, string courses, stepped cornices, parapets and drainpipes.
- **2D foreground.** `scripts/world/street_2d.gd` adds cables overhead and dark clutter along the bottom edge from the 2D tiles, and a `PointLight2D` for every 3D lamp near the play plane, so heroes and enemies are lit by the same colours as the walls. Street lamps also get a soft light cone.
- **Lighting.** Per-pixel 3D lighting, fog and glow from the `WorldEnvironment`; a `CanvasModulate` night tint on the 2D layer (`ambient` in the zone entry); a cool rim light on heroes and enemies from `hit_flash.gdshader`.

## The rest of the ward: yard, tunnel, shaft and rooftop

The whole level now uses the tile set the same way as Noodle Street. `art_zones` in `layout.json` covers all four stretches (street, yard, tunnel, rooftop), each with its own ground line, and `detailed_solid` builds every collision block in that stretch as textured 3D.

| | |
|---|---|
| ![Substation yard](images/cinder_ward/03_yard.png) | ![Gantry catwalks](images/cinder_ward/09_gantry.png) |
| ![Maglev tunnel](images/cinder_ward/04_tunnel.png) | ![Wrecked mag-van](images/cinder_ward/10_mag_van.png) |
| ![Service shaft](images/cinder_ward/05_shaft.png) | ![Rooftop relay](images/cinder_ward/06_relay.png) |

- **Substation yard** (`dress_yard3d`): riveted transformers with hazard trim and insulators, fence panels with barbed wire, junction boxes, control panels and cable trays from the industrial sheet. Concrete slab ground.
- **Maglev tunnel** (`dress_tunnel3d`): arch ribs, tiled walls, vault and hazard doors, graffiti and leak stains, cage and red lamps, rail track and pipe runs along the floor, fluorescent strips in the ceiling. Steps get hazard edges.
- **Mag-van wreck**: riveted plate body and armour bands, hazard trim, rubble either side, a work lamp over it.
- **Service shaft** (`dress_shaft3d`) and **rooftop** (`dress_rooftop3d`): framed catwalk platforms, parapets and roof edges, antennas, dishes, tarps, cabinets, smoke vents and the Tesla coils either side of the Beacon relay.
- Each zone has its own `ambient` tint for the 2D layer, and `street_2d.gd` picks foreground pieces by zone `style`.

## Change the level

1. Edit `levels/cinder_ward/layout.json` (move a ledge, add a crate). Kinds the Blender script knows (inside an `art_zones` stretch, the street-level kinds are built by that zone's detailed dressing instead): `street`, `wall`, `awning`, `ac`, `balcony`, `skybridge`, `dumpster`, `transformer`, `crate`, `catwalk`, `step`, `tunnel_floor`, `ceiling`, `van`, `rooftop`. Anything else becomes a plain concrete block.
2. Rebuild the set: `blender --background --python tools/blender/build_cinder_ward.py` (Blender 4.2 or newer), or `pip install bpy` and `python tools/blender/build_cinder_ward.py`.
3. Back in Godot, the new `.glb` reimports by itself. Troopers and items are ordinary nodes in `cinder_ward.tscn`; move them in the editor.

Keep jumps inside the hero's reach: a full jump rises about 72 px and carries about 80 px sideways when landing 55 px higher. The test checks every jump on the route.

## Test and screenshots

```
godot --headless --path . res://tests/cinder_ward_test.tscn
godot --path . --script res://tools/godot/capture_level.gd -- /tmp/shots 260,0 4350,150
```

The capture script needs a real display (on a server, run it under `xvfb-run` with `--rendering-driver opengl3`).

## Not in the blockout yet

The final art pipeline, Sakura's abilities, Flame Dash gates, the safehouse, secrets beyond the three pieces of gear, save and the map. The slice plan covers each of them.

Enemies and the Archon Escort boss are in [cinder_ward_enemies.md](cinder_ward_enemies.md).
