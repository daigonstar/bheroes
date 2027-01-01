# Art pipeline

How each kind of art gets from your image tool or Blender into the game. The
rule of thumb: **sources go in `art_source/`, game-ready files go in
`assets/`, and a script in `tools/` turns one into the other.** Godot ignores
`art_source/` and `tools/` (each has a `.gdignore`), so big sources don't slow
the editor down.

Python scripts need `pip install pillow`. Run them from the repo root.

## Hero sprite sheets

### The format the game reads

Every character (heroes and enemies) is one `sheet.png` plus an `anims.json`
next to it:

- one animation per row, left to right;
- every cell the same size;
- the feet at the same point (the anchor) in every cell.

```json
{
  "sheet": "sheet.png",
  "cell_w": 160, "cell_h": 112,
  "anchor_x": 80, "anchor_y": 108,
  "animations": {
    "idle": {"row": 0, "frames": 10, "fps": 10, "loop": true},
    "run":  {"row": 2, "frames": 10, "fps": 15, "loop": true}
  }
}
```

`scripts/core/sprite_sheet.gd` reads this; nothing else about the sheet is
hard-coded. You can draw a sheet straight into this grid by hand and write
`anims.json` yourself; the packing tool below is only for loose generated art.

**Size**: heroes are **72 px tall** on the 640 x 360 screen (Renji: 160 x 112
cells, feet at 80, 108). Those are *game pixels*, and so are all the numbers in
`anims.json` and `manifest.json`.

**Density**: how many picture pixels fill one game pixel, each way. At
`"density": 3` Renji is 72 game pixels tall but drawn with 216, so his face and
armour stay clear. He takes up the same space on screen and his hitboxes don't
change. Without a `density` it's 1, the old chunky look.

- The packing tool uses 3 (1:1 on a 1920 x 1080 screen). Put `"density": 2` in
  the manifest if the source sprites are small: the tool warns you when it has
  to enlarge them. Sakura and the Escort Sergeant are at 2 for that reason.
- For the full 3, a standing hero in the source sheet should be at least 216 px
  tall. Sheets about 2700 px wide with 8 to 10 sprites a row are right.
- Packed sheets are also trimmed: `boxes` in `anims.json` says where each frame
  is, so don't edit a packed `sheet.png` by hand. Change the source and repack.

**Animation names the hero scene uses** (missing ones are skipped, and the
ability that needs them switches off):

| Group | Names |
|---|---|
| Always | `idle`, `run`, `rise`, `apex`, `fall`, `land`, `hurt`, `knockdown` |
| Movement polish | `idle_to_run`, `run_stop`, `turn`, `hard_land`, `drop_through` |
| Crouch | `crouch` (last frame is held). Without one, `crouch_frames` in `data/heroes/<id>.tres` borrows frames from other animations, such as `"land:1"` |
| Abilities | `dodge`, `block`, `block_hit`, `parry`, `ledge_grab`, `climb_up`, `get_up`, `air_hurt`, `death` |
| One-offs | `tag_in` (switching in), `victory` (mission clear), anything passed to `play_action()` |
| Attacks | whatever the moves' `animation` fields name |

The trooper uses `idle`, `walk`, `attack`, `hurt`, `launched`, `ko`.

**Weapon recolouring**: keep the blade and slash glow in one distinct, bright,
saturated colour (Renji's is orange). Set that hue on the hero's
`blade_key_hue`, and weapon `blade_tint`s will recolour it automatically.

### Packing generated sheets

Image models give loose rows of sprites at random scales.
`tools/pack_hero_sheets.py` turns those into the format above.

1. Put the source sheets in `art_source/heroes/<id>/`.
2. Write `art_source/heroes/<id>/manifest.json` (copy Renji's). For each
   source sheet it lists every row and the animations in it, left to right:
   name, frame count, fps, `loop`, and `align` (`"row"` for climbs,
   knockdowns and leaps that move vertically; leave it out to put the feet on
   the ground line). `ref` picks a standing frame `[row, index]` used to set
   the scale. Top level: `output`, `cell`, `anchor`, `height` (72),
   `colours` (palette size; the tool allows 4 times as many above density 1).
3. Run:

   ```
   python3 tools/pack_hero_sheets.py art_source/heroes/<id>/manifest.json --debug /tmp/<id>_debug
   ```

4. If it stops with a count mismatch, a row in the image has more or fewer
   sprites than the manifest says: look at the `--debug` overlay (a numbered
   box on every sprite it found), then fix the manifest or the image. Stray
   sparks too far from a sprite can be counted as a frame; erase them.
5. If a sheet comes out too big or small, add `"scale_fix": 1.05` (or
   similar) to that sheet in the manifest.
6. Check it in game (F6 on the test room) and commit both the sources and
   `assets/heroes/<id>/`.

The prompts used for Renji's sheets are in the project files
(`renji-sheets/renji-sprite-prompts.md`), a good template for the rest of
the crew.

### Run cycles

Ask an image model for a 10-frame run and it draws one step, two and a half
times over: the same leg always leads and the loop hitches. So Renji's, Sakura's,
Kuro's and Ignis's runs are built from one painted run frame instead:

```
python3 tools/build_run_cycles.py renji
python3 tools/pack_hero_sheets.py art_source/heroes/renji/manifest.json
```

The first script cuts the frame into legs, body, arms and cloth, moves them
through a 12-frame run with both legs, and writes `renji_01b_run.png` beside the
painting (which it never changes). To adjust the run, change the numbers at the
top of the script: `SWING` is the path of the foot in the air, `stride` and
`foot_front` are how far a step reaches, `BOB` is how much the body rises and
falls, `LEAN` how far it tips forward and `PUSH` how high the heel comes up as the
foot leaves the ground. Frames 5 and 11 are the push-offs; the game kicks up a
little dust on them (`RUN_PUSHES` in `sprite_sheet.gd`).

The planted foot has to move back exactly as fast as the hero moves forward, or
the feet slide. The script prints the `fps` that does it for the hero's
`run_speed`; put that in the manifest, along with the `speed` and `pitch` it prints. If you change `run_speed` in
`data/heroes/<id>.tres`, run both scripts again. In between speeds are handled
for you: heroes and Ignis step faster or slower with how fast they're moving, in
fights and in cutscenes (`SpriteSheet.keep_step`).

If you'd rather paint a run by hand, put the painting in the manifest instead of
the `01b_run` sheet.

### Walk cycles

Everyone else has the same problem, so enemies, bosses, townspeople, Suzu and Tam
get their steps from a second script:

```
python3 tools/build_walk_cycles.py trooper
python3 tools/pack_hero_sheets.py art_source/enemies/trooper/manifest.json
```

It cuts one painted frame into a body and one leg, and walks twelve frames with
that leg and a darker copy behind it. Where each person is cut is in
`tools/walk_rigs.py`: `leg` goes round one leg, `hem` is the lower edge of the
body, `front` is anything that hangs in front of the legs (a baton, a shield), and
`hip`, `knee`, `ankle`, `heel` and `toe` are the joints. People in robes only have
a foot. `stride` is how far a planted foot travels; leave it out and it's worked
out from the length of the leg.

**If a walk looks odd**, check three things first. The legs should hang under the
middle of the body: `near_hip` and `far_hip` move them left and right. Keep the two within a
pixel or so of each other, or the thighs cross. The steps
may be too long: lower `stride`. And on someone who half faces us, a hand must
never cross the belly: keep `by` around 9 and use `rest` to turn the arm out.

**Arms** swing against the legs. `arm` goes round the near arm and `far_arm` round
the other, each with its shoulder. `by` is how many degrees it swings (small for
someone carrying a bag or a baton), `elbow` and `wrist` let it bend as it comes
forward, and `under` outlines the body behind the arm, which is painted in from
the colours beside it (or in one flat colour picked with `from`). When the far arm can't be seen in the painting, `copy_arm`
hangs a darker copy of the near one there. Arms that are crossed, in a pocket or
hold something in front (Kuro, the shield, the lance) stay as they were painted.

**To add someone new**: open their sheet in an image editor, pick a walk frame
where one leg is easy to see, copy a similar person's entry in `walk_rigs.py` and
move the points. Then run the first script with `--manifest`, which also swaps the
painted walk for the built one in their manifest. After changing `walk_speed`,
change `speed` in the rig too and run it the same way.

Every enemy steps as fast as it's moving by itself (`enemy.gd`). In a cutscene,
call `SpriteSheet.keep_step(sprite, speed)` after `play(&"walk")`, and set
`speed_scale` back to 1 when they stop.

Volt and Ten float, so they have no steps. The stray cat's painted walk is fine.

### Stand-in people

Ward people without a painted sheet of their own borrow one from `tools/make_painted_people.py`,
which makes them from people already painted. When a real sheet arrives, give it the same name.

## The Cinder Ward tile set

Your four sheets (street, industrial, tunnel, rooftop) are in
`art_source/tilesets/cinder_ward/`. `tools/slice_cinder_tiles.py`:

- removes the guide grid and scales each sheet so one art pixel = one pixel
  (40 px cells);
- writes each named piece at **1x** to `assets/textures/cinder_ward/`
  (textures for the 3D set) and at **2x** to `assets/tiles/cinder_ward/`
  (2D foreground sprites, where one art pixel = 2 game pixels, matching the
  72 px heroes);
- writes tiling textures for walls, pavement, kerb and road;
- writes `assets/tiles/cinder_ward/pieces.json` with every piece's size.

**To add a piece**: give it a name and its cells in the `PIECES` table near
the top of the script, then run `python3 tools/slice_cinder_tiles.py`. To add
a tiling texture, add it to `TEXTURES`. The Blender script and the 2D
foreground can then use it by name.

If you redraw a sheet, keep the same grid so the existing piece coordinates
still line up.

## The 3D set (Blender)

The Cinder Ward set is **generated by a script**, not modelled by hand:
`tools/blender/build_cinder_ward.py` reads `levels/cinder_ward/layout.json`
and `pieces.json` and writes:

- `assets/3d/cinder_ward/cinder_ward_set.glb`: what Godot loads;
- `assets/3d/cinder_ward/kit/*.glb`: each prop on its own, for reuse;
- `art_source/blender/cinder_ward_set.blend`: the set, to look at in Blender.

Run it:

```
blender --background --python tools/blender/build_cinder_ward.py
```

(or `pip install bpy` in a Python 3.11 venv and `python tools/blender/build_cinder_ward.py`).
Godot reimports the `.glb` when you switch back to the editor.

The title screen and Cinder Ward share `assets/textures/cinder_ward/cinder_ward_sky.tres`, a panorama sky made from `assets/textures/cinder_ward/cinder_sky.png`. The skies of Cinder Ward, Ward-7 and Dock 19 are painted: save a new painting (21:9) over the one in `art_source/tilesets/skies/` and run `python3 tools/slice_skies.py`. `LOOK_AT` in that script picks which part of the painting is straight ahead. `scripts/world/ps1_set.gd` adds extra texture repetition to distant city facades at runtime so the windows and panel seams remain visible at game distance.

**Heads-up**: the script overwrites the `.blend` every time. Hand edits in
that file are lost on the next build. To change the set, change the script
(each area has a `dress_*` function, and props like `crate`, `street_lamp`,
`fire_escape` are small functions), or model a separate piece in its own
`.blend`, export it as `.glb` to `assets/3d/`, and place it in the scene.

**Units and placement**: 40 game px = 1 m. The gameplay plane is Blender
Y = 0; scenery sits behind at positive Y. Blender X = game x / 40, Blender
Z = -game y / 40.

**Materials are picked by name** (`scripts/world/ps1_set.gd` swaps them for the
PS1 shaders on import), so a hand-made model follows the same names:

| Material name | Look |
|---|---|
| `lit` | vertex colours, lit (the PS1 look) |
| `neon` | vertex colours, unlit glow (signs, windows) |
| `tex_<name>` | lit, tiling texture `assets/textures/cinder_ward/<name>.png` |
| `cut_<name>` | lit, one tile-set piece with clear pixels cut out |
| `glow_<name>` | unlit, one tile-set piece, glowing |

An empty named `lamp_RRGGBB_<range>_<energy>_<n>` becomes an omni light with
that hex colour.

**Keep it 32-bit**: low poly counts, flat or vertex-coloured shading, small
textures with nearest filtering (0.05 m per texel). The shaders add the vertex
wobble.

**New textures for 3D sets**: click the picture in the FileSystem dock, open the
**Import** tab, tick **Mipmaps > Generate** and press **Reimport**. Mipmaps are
smaller copies of a picture for when it is far away. Films need them, or walls in
the distance sparkle as the camera moves (`steady` in `ps1_set.gd`).
`tests/tutorial_test` tells you if you forget one.

**The mag-van** wears one picture, thrown onto it from the side, front, back and
above: `assets/textures/cinder_ward/mag_van.png`. To repaint it, see
[mag_van_art_prompt.md](../mag_van_art_prompt.md).

**Keep one scale**: heroes are 72 px (1.8 m) tall and one tile-set pixel is 2
game pixels. In `build_cinder_ward.py`:

- never stretch or squash a piece to fit. `scale=depth_scale(y)` keeps its
  pixels the right size at depth `y`; `strip()` fills an area by repeating and
  cutting the piece; `src=` shows only part of it;
- doors people could use need to be taller than the heroes. The tile-set doors
  aren't, so use the `door_*_tall` pieces from
  `tools/make_cinder_size_variants.py` (run it after `slice_cinder_tiles.py`).
  It also makes the half-size `insulators_*_small`;
- the `city_*` pictures have windows painted on, so use them only for distant
  buildings. Near walls use `brick` or `concrete`;
- leave room for the hero. An awning's skirt hangs 21 px below the line you walk
  on, a catwalk's girder 27 px, so put them **100 px or more** above the floor.
  That is too high for one jump, so add a crate about 50 px tall beside it;
- a low ledge heroes walk past (boss arenas) gets the kind `bench`: machinery
  drawn behind the hero. A raised floor gets `plinth`, which is solid;
- crates and dumpsters taller than their picture stand on a pallet or stack up;
  the build does that for you;
- a railing or edge must end where its platform ends, or players will try to
  stand on it.

In `build_ward7.py` the helpers `place()`, `row()` and `edge()` work out the
scale from the depth for you. Copy those for a new stage.

Ward-7's pictures come from the two sheets in `art_source/ward7/`. To change
one, save the new sheet over the old one with the same layout, then:

1. Run `python tools/slice_ward7.py`, which cuts the pieces into
   `assets/textures/ward7/` and writes their sizes to `pieces.json`.
2. Open Godot once so it imports them. Walls, floors and containers update by
   themselves, here and in Dock 19, which borrows some of them.
3. If a sign or prop changed size, rebuild the set with its
   `tools/blender/build_*.py` script.

- Signs and props have finer pixels than the walls. Their entry in
  `pieces.json` says `"density": 2`, which means one picture pixel is 1 game
  pixel instead of 2.
- Masts and crane beams of any length come from `mast()` and `girder()`, which
  repeat the lattice picture instead of stretching it.
- An open window used as a way in replaces one of the painted windows. Its spot
  is in `OPEN_WINDOWS` in `slice_ward7.py`, so change it there if you move that
  way in.

Screenshots of the level without playing it:

```
godot --path . --script res://tools/godot/capture_level.gd -- /tmp/shots 260,0 4350,150
```

### Walls belong to their ward

Each ward has its own concrete, metal and brick in `assets/textures/<ward>/`. A
wall whose picture isn't there falls back on Cinder Ward's, which is how rusty
Cinder concrete once ended up in Ward-3's town hall. So:

- a new ward needs its own `concrete`, `metal` and `plate`, and any other
  `tex_<name>` its build script uses;
- `tools/make_wall_textures.py` makes them from paintings we have. Add a function
  for the ward, run the script, then open Godot once (Mipmaps > Generate on). No 3D
  set needs rebuilding, because the names stay the same;
- the untouched paintings it reads are in `art_source/walls/`. The slicing scripts
  write the plain, small version of some of these walls, so run
  `make_wall_textures.py` after them;
- a stain, poster or pipe shouldn't come back on the same screen. One screen is 16
  metres wide, or 320 texture pixels, so aim for about 200 or more, or leave it out;
- a coloured stripe goes round a room once, above head height. The bottom edge of
  the picture is the floor;
- pipes, cables and stripes must meet where the picture starts again. Put two copies
  side by side and look at the join. Cut a pipe from clamp to clamp, and make the
  picture a whole number of those lengths wide;
- walls stay darker and flatter than the hero, enemies, doors and ledges.

### Doors stand on the floor

The back wall is 2 to 5 m behind the line the hero walks on, so a door placed
there on its own looks like it floats. Every door you can use needs:

- **a step**: `doorstep()` in `build_cinder_ward.py` lays a slab from the door to
  the hero's feet. The `door()` helpers call it for you;
- **the right spot**: `door_x()` works out where to draw it, because things at
  the back slide sideways near the ends of an area;
- **a lamp**. A door that's only for show gets `step=False` and no lamp;
- **a clear front**: no crates, benches or planters across it.

`tools/godot/capture_doors.gd` photographs every door in a ward so you can check.

## In-game UI art

Prompts for the HUD, menus, dialogue, boss bar, shop, save, icons, button
glyphs, damage numbers and banners are in
[ui_art_prompts.md](../ui_art_prompts.md). Full-size sheets go in
`art_source/ui/`, then run `python3 tools/slice_ui.py` (or
`python3 tools/slice_ui.py ui_hud` for one sheet; needs Pillow, numpy and
scipy). It finds every piece on the sheet, names it in reading order, scales
it to game size and writes `assets/ui/<sheet>/<piece>.png`. To rename or
resize a piece, edit the `SHEETS` table at the top of the script.

A sheet with a solid magenta or green background (Nano Banana 2.1 can't make
transparency) is fine: the slicer cuts the background away itself. The sheets
not made yet (`ui_menu`, `ui_dialogue`, `ui_boss`, `portraits_<hero>`) already
have entries in the table; their sizes are first guesses, tune them once the
art arrives. For `portraits_<hero>.png` the slicer also writes the square
face the dialogue box uses (`assets/ui/portraits_talk/<hero>.png`).

The same portrait sheet makes the health bar faces in `assets/ui/portraits_hud/`:
normal (the calm portrait), hurt (pained), down (pained, greyed out) and super
(angry, with the backdrop lit in the hero's colour), plus small `_menu` and
`_bench` copies for the gear page and the resting hero. The `HUD_FACES` table in
`tools/slice_ui.py` says where the head is on each hero's portrait; a new hero
needs a line there.

Delivered and sliced so far: `ui_hud`, `ui_icons`,
`portraits_renji`, `portraits_sakura`, `portraits_volt`, `portraits_kuro`, `portraits_ignis`,
`ui_glyphs`, `ui_numbers`, `ui_banners`, `ui_shop_save`, `ui_menu`, `ui_dialogue`, `ui_boss`, `ui_icons_2`. In the game today:

- any screen can draw a piece with `UiKit` (`scripts/ui/ui_kit.gd`):
  `UiKit.nine(self, "ui_menu", "menu_frame", rect, 16)` stretches a panel,
  `UiKit.fill` / `UiKit.at` draw a flat piece, and each returns false if the
  piece is missing so the screen can fall back to plain rectangles. Keep any
  texture you load in a variable: a texture nobody holds is freed after the
  draw and shows up as a white box. Hub talk box and shop, the ward map, city
  map info box, minimap, area titles, save banner, title screen switches and
  sliders all use it;

- the HUD (`scripts/ui/hud.gd`) draws the plate, face, bars, quick slot and
  credits from `ui_hud`, `portraits_hud` and `ui_icons` (a consumable's icon
  file is named after its id, e.g. `ember_tonic.png`);
- damage numbers (`scripts/ui/damage_number.gd`) use the `ui_numbers` strips.

If a piece is missing, both fall back to the old plain drawing.
Still to do: menus, dialogue, boss bar (sheets not made yet), and wiring the
banners into toasts. The sheet `ui_icons_2` (newer items and materials) isn't made
yet; until then those items show a tinted slot icon.

## Title screen art, music and sounds

Drop a file in the right place and the game uses it. No code changes:

| File | Used for |
|---|---|
| `assets/music/title_theme.ogg` (or `.mp3` / `.wav`) | title music, looped, on the Music bus |
| `assets/ui/title_logo.png` | logo, about 320 x 90 |
| `assets/ui/title_foreground.png` | 640 x 360 foreground with transparent sky |
| `assets/sfx/ui_move.wav`, `ui_accept.wav`, `ui_back.wav` | menu sounds, on the SFX bus (see [sound-effects.md](sound-effects.md)) |

Full-size originals go in `art_source/title/`. `tools/shrink_title_art.py`
shows how they were scaled down cleanly (premultiplied box filter, hard alpha,
palette).

All music (title, zones, boss, jingles) goes through the `Music` autoload:
see [music.md](music.md) for the track list and how to add one. Every sound
effect in the game (combat, movement, menus, the boss) has a name and a
drop-in file in `assets/sfx/`: see [sound-effects.md](sound-effects.md) for
the full list and how to replace them.

## Legacy placeholder script

Renji, Sakura, Kuro, Volt and the Cinder Ward enemies all use packed Nano Banana 3 sheets
via `tools/pack_hero_sheets.py` (see [sakura_sprite_prompts.md](../sakura_sprite_prompts.md)
and [enemy_sprite_prompts.md](../enemy_sprite_prompts.md)). The older
`tools/build_placeholder_sprites.py` script only cut temporary stand-ins from
the Lodestone sheets and is no longer needed for current characters.

### Painted font

`ui_font.png` (prompt in `ui_art_prompts.md`, section 12) is one sheet of
letters. `python3 tools/slice_font.py` cuts it into `assets/fonts/painted.png`
and `painted.fnt`; Godot imports the `.fnt` as a normal font. A bitmap font
doesn't resize, so cut it at the size you will draw it (`--cap 14` is the
capital height in game pixels). Check it with `tools/godot/capture_font.gd`.

## The rail-lancer's gun

The sniper's gun turns with its laser. While it aims, the game draws two pieces from
`assets/enemies/rail_lancer/aim.png`: the kneeling body, and the head, arms and gun. After packing a
new rail-lancer sheet, run `python tools/make_lancer_aim.py preview.png` and look at the preview. If the
cut is off, change the shapes at the top of that script.
