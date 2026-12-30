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
