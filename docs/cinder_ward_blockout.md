# Cinder Ward vertical slice

A playable, 8 to 10 minute run (`17,600 px` / `440 m`) through Cinder Ward with a textured 32-bit-style 3D set behind the 2D heroes. Built from Robb's Cinder Ward tile set and character sprite sheets, it spans eight stretches from Noodle Street to the Beacon relay overlooking the Archon Spire.

![Noodle Street](images/cinder_ward/01_street.png)

## Play it

Open the project in Godot 4.5+ and press **F5**, then choose New Game on the [title screen](title_screen.md). The small test room is still at `scenes/rooms/test_room.tscn` (open it and press F6).

The route runs continuously across eight stretches:

1. **Noodle Street & Market Row (`0` – `2,800 px`)**: tenements, noodle counter, market stalls, fire escapes and the upper skybridge.
2. **Cinder Back-Alleys (`2,800` – `4,600 px`)**: service alleys, a Flame Dash courier vault and a perimeter ambush court before Sector 4.
3. **Sector 4: Transformer Yard (`4,600` – `7,200 px`)**: substation transformers, live arcing floor conduits and overhead gantry catwalks.
4. **Substation Core (`7,200` – `9,400 px`)**: alternating discharge coils, multi-tier catwalks, an Exo-bruiser patrol and a high control loft.
5. **Transit Tunnel & Abandoned Platform (`9,400` – `12,000 px`)**: steps under the overpass into Line 3's derelict concourse, live third-rail arcs and a sealed rectifier room.
6. **Rail Tunnel: Archon Escort Arena (`12,000` – `13,750 px`)**: the two-phase mag-van and Escort Sergeant boss fight.
7. **Deep Service Shaft (`13,750` – `14,480 px`)**: a two-stage ventilation riser climbing `470 px` (`11.75 m`) with a mid-shaft checkpoint landing.
8. **Rooftop Crossing & Relay Plaza (`14,480` – `17,600 px`)**: three tenement rooftops bridged across open chasms, a penthouse dish tower, a final rooftop ambush stand and the Beacon relay.

Touching the relay clears the mission and shows your time, Archon Escort status, enemies beaten (`43` across the ward, plus boss troops) and gear found (`7` pieces). R restarts, F1 shows hitboxes and collision shapes.

### Traversal gates, hazards and secrets

Switching between **Renji** and **Sakura** opens side caches and upgrades across the ward:

- **Flame Dash barriers (`FlameGate`)**: Phase-Weave thermal locks that shrug off ordinary slashes and ranged waves, melting only when Renji dashes straight through them (**Runner's Visor** in the Cinder Back-Alleys; **Surge Coil** and a **Phase Draught** in the tunnel rectifier room).
- **Petal Jump high routes**: lofts placed `114–116 px` above the nearest platform, out of single-jump reach so Sakura's mid-air **Petal Jump** is needed (**Ember Tonic** on the Market Row terrace; Sakura's **Gale Edge** katana and a tonic in the Substation Core control loft; a **Phase Draught** atop the rooftop penthouse dish walk).
- **Classic climbs & drops**: **Stormfang** (Renji's lightning katana) on the Noodle Street skybridge, **Ward Coat** on the Sector 4 gantry, **Kindred Ring** dropped in the Substation Core, and **Aegis Shard** dropped by the Escort Sergeant.
- **Hazards & ambushes**: timed electrical `ArcHazard` conduits and live rails (telegraphed by warning sparks before discharging unblockable shocks), `PitZone` rooftop chasms that deal fall damage and return surviving heroes to the last safe roof lip, and `AmbushArena` lock-ins in the Back-Alleys and Relay Plaza.

| | |
|---|---|
| ![Skybridge](images/cinder_ward/02_skybridge.png) | ![Transformer yard](images/cinder_ward/03_yard.png) |
| ![Transit tunnel](images/cinder_ward/04_tunnel.png) | ![Service shaft](images/cinder_ward/05_shaft.png) |

![The relay and the Archon Spire](images/cinder_ward/06_relay.png)

## How it fits together

```
levels/cinder_ward/layout.json        written from the scene on save, read by the Blender build
tools/blender/build_cinder_ward.py    builds the 3D set from layout.json + set dressing
assets/3d/cinder_ward/cinder_ward_set.glb   the built set (what Godot loads)
assets/3d/cinder_ward/kit/*.glb       19 pieces on their own, for reuse in other wards
art_source/blender/cinder_ward_set.blend    the set, to open in Blender
scenes/levels/cinder_ward.tscn        the level: 3D set, hero, troopers, items, relay, UI
scripts/world/cinder_ward.gd          reads the stage nodes, 3D camera sync, checkpoints, zone titles, rain, mission clear
scripts/world/ps1_set.gd              PS1 materials and lights for any imported set
shaders/ps1_lit.gdshader, ps1_neon.gdshader   vertex-snapped, vertex-lit look
tests/cinder_ward_test.tscn           headless test of the level and every jump on the route
tools/godot/capture_level.gd          screenshots of the level from given positions
```

- **One layout, two builders.** Every floor, ledge and wall is a block node in the scene, in game pixels (y grows downward, the street is y = 0). Saving the scene writes them to `layout.json`, and the Blender script builds the 3D geometry from the same numbers, so once the set is rebuilt what you see is what you stand on.
- **Scale.** 40 game pixels = 1 metre, so a 72 px hero is 1.8 m tall. The gameplay plane is Blender Y = 0 (Godot z = 0); scenery sits behind it at positive Blender Y.
- **Camera.** The 3D camera follows the 2D camera and looks straight ahead from 12 m, with a field of view worked out so the z = 0 plane lines up pixel for pixel with the 2D layer. Scenery further back moves slower on its own, so the depth is real parallax.
- **Look.** `lit` surfaces use the vertex colours with per-pixel lighting and screen-snapped vertices (the PS1 wobble). `neon` surfaces are unlit glow for signs, windows and lamps. Empties named `lamp_RRGGBB_<range>_<energy>_<n>` become omni lights in Godot. The title and level share a pixel-art panorama sky with stars, a crescent moon and dusty horizon haze; fog blends the layered city into it. Distant facade textures use a tighter repeat so windows and panel seams remain visible behind the play plane.
- **Rain** is a 2D particle layer in front of everything, and stops inside the tunnel.

## Noodle Street: textured 3D from the tile set

Robb's direction after the 2D test: the environment is 3D and has to look 32-bit; 2D art is for the foreground only. `layout.json` lists Noodle Street under `art_zones`; there the Blender script skips the plain blockout blocks and `dress_street` builds the street in detail instead.

![The noodle shop](images/cinder_ward/07_noodle_shop.png)

| | |
|---|---|
| ![Fire escapes](images/cinder_ward/08_fire_escape.png) | ![Skybridge](images/cinder_ward/02_skybridge.png) |

- **The tile set.** Robb's four sheets live in `art_source/tilesets/cinder_ward/` (street, industrial, tunnel, rooftop). `python tools/slice_cinder_tiles.py` removes the guide grid and scales each sheet so one art pixel is one pixel. It writes every piece at 1x into `assets/textures/cinder_ward/` (textures for the 3D set) and at 2x into `assets/tiles/cinder_ward/` (2D foreground sprites), plus tiling textures for walls, pavement, kerb and road, and `pieces.json` with sizes. Add a piece by naming its cells in `PIECES` and rerunning. `python tools/make_cinder_size_variants.py` then makes the taller doors and half-size insulators.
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

Open `scenes/levels/cinder_ward.tscn` and edit it in Godot's 2D editor: every block, checkpoint, zone and art zone is a node you can drag and resize. Saving the scene rewrites `layout.json` for the Blender build. Step by step: [docs/dev/stage-editing.md](dev/stage-editing.md).

Keep jumps inside the hero's reach: a full jump rises about 72 px and carries about 80 px sideways when landing 55 px higher. The test checks every jump on the route.

## Test and screenshots

```
godot --headless --path . res://tests/cinder_ward_test.tscn
godot --path . --script res://tools/godot/capture_level.gd -- /tmp/shots 260,0 4350,150
```

The capture script needs a real display (on a server, run it under `xvfb-run` with `--rendering-driver opengl3`).

## Not in the slice yet

The safehouse hub and shop screen, saving, and the world map. The slice plan covers each of them.

Enemies and the Archon Escort boss are in [cinder_ward_enemies.md](cinder_ward_enemies.md).
