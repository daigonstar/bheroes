# 3D props

Every prop in the wards is a solid 3D model. The people, the heroes and the enemies are still painted sprites.

## Where they come from

| What | Where |
| --- | --- |
| Painted reference sheets, one or two per ward | `art_source/prop_refs/<name>_ref.png` |
| Prompts for painting a sheet | [prop_reference_prompts.md](../prop_reference_prompts.md) |
| Sheet to game texture | `tools/make_ref_textures.py` |
| Cinder Ward models | `tools/blender/ref_props.py` |
| Ward-7 models | `tools/blender/ref_props_ward7.py` |
| Ward-3 models | `tools/blender/ward3_props.py` |
| Everything without a sheet yet: the old painting wrapped round a solid shape | `tools/blender/solid_props.py` |
| Cinder Ward's neon signs, as whole Japanese words | `tools/make_street_signs.py` |
| What you see through lit windows, and small lanterns, bottles and goods | `tools/make_window_panes.py` |
| Street lamps (`blade_lamp` in the city centre, `ward_lamp` in Ward-3, `yard_lamp` at Dock 19) and wall lamps (`bulkhead_lamp`) | `tools/blender/build_cinder_ward.py` |
| Bunker props | `tools/blender/build_hub_props.py`, loaded by `scripts/world/hub/hub_prop.gd` |
| Gates, lasers, switches, falling rubble | `scripts/world/stage_model.gd` |

## Adding a ward's sheet

1. Save the sheet, on its magenta background, in `art_source/prop_refs/`.
2. Add it to `SHEETS` in `tools/make_ref_textures.py` and run that script.
3. Import in Godot with Mipmaps > Generate on. `tutorial_test` fails without it.
4. Write one function per prop, like those in `ref_props.py`. Sizes are in sheet pixels.
5. Call it from the ward's `build_*.py`, run that, and look at the ward in the game.

## Keep it calm

The first version put a new prop on every bare stretch of street, and it looked far too busy.

- Put props in small groups with empty floor between them. At most three groups on a screen, and at least half the floor bare.
- Swap an old prop for a new model. Don't add extra ones because the model exists.
- Scenery is darker than anything a hero can stand on. That is what `QUIET` in `build_cinder_ward.py`, and `WHITE` against `SOLID` in `ref_props_ward7.py`, are for.
- A lamp can light the hero without showing its post. In Ward-7 a post shows only every 20 metres.
- `place()` leaves out loose things such as crates, benches and planters if they would stand in a doorway.

To check doors, run `tools/godot/capture_doors.gd`.

## Put it where it belongs

- Nothing stands in front of the heroes, not even pipes or bins at the edge of the screen. The one exception is the near railing of the bunker stairs, while Renji is on them.
- Doors, signs and notice boards stay clear of lamps, ledges, rods and each other. Check both
  the picture on the ground and the one from the ledge above: things further back shift.
- Everything stands on the floor, hangs from something you can see, or is fixed to a wall.
- Cinder Ward's three small rooms are in `tools/blender/build_cinder_rooms.py`.

## Windows, lamps and signs

- **No blank coloured boxes.** A flat `"neon"` box as big as a window turns into a real one, with curtains, blinds or shelves. Pick the picture with `pane="pane_shop_1"`, or keep it plain with `pane=""`.
- **Lamps give the light you ask for.** `b.lamp(x, y, z, colour, range, energy)` is saved in the lamp's name, and Godot swaps dots in names for underscores. The builders write `4.5` as `4p5` so it survives. Before Dec 30, 2026 some lamps were ten times too bright and others were off. If a whole ward is too dark or bright, change `light_energy_scale` on its `Set3D/Ward` node, not every lamp.
- **Wet road.** Lights shine on the road below the kerb in Cinder Ward and Ward-7's Tenement Row. Turn it on or off with `wet_road`, on an `ArtZones` node or on a side area's top node.
- A sign, pane or lantern goes in `assets/textures/cinder_ward/` and works in every ward.
