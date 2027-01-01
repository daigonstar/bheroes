# In-game UI art: sheet prompts (Nano Banana 2.1 / 3)

Prompts for every piece of in-game UI in the Cinder Ward slice: the HUD,
hero portraits, the pause and equip menu, dialogue, the boss bar, the shop and
save screens, item icons, controller and keyboard glyphs, damage numbers and
banners. Same workflow as the hero and enemy sheets
([enemy_sprite_prompts.md](enemy_sprite_prompts.md)).

Where a sheet is still missing, the game draws that part with plain rectangles
and the default font (`scripts/ui/boss_bar.gd`, `story_caption.gd`, the pause
menu in `scripts/ui/menu/`). These sheets replace that look.

**Using Nano Banana 3 again?** Ready-to-paste versions are in [ui_art_prompts_banana3.md](ui_art_prompts_banana3.md). Or It can make real transparency, so swap the
Style block's `Background:` line for: `Background: fully transparent alpha (0% opacity everywhere that is not a piece, no colour fill, no checkerboard drawn in), no drop shadows, and no glow bleeding into the empty space.` and drop the word "magenta" wherever the layout says "flat magenta" (everything else stays the same, and still never mention a grid). The slicer takes either kind of sheet.

**Solid background (Nano Banana 2.1):** the sheets still to make ask for a flat
magenta background instead of transparency, because 2.1 can't make alpha.
Save the PNG exactly as it comes out: `tools/slice_ui.py` cuts the background
away (including holes inside pieces) and trims the pink rim off the edges.
Sheets already made with a transparent background (the HUD, icons, glyphs and
so on) are used as they are, no need to redo them. If you use Banana 3 and get
real transparency, the same prompts work: the slicer handles both.

## Sheets done so far

`ui_hud`, `portraits_hud`, `ui_icons`, `ui_glyphs`, `ui_numbers`, `ui_banners`, `ui_shop_save` and `ui_menu` are made and sliced (`tools/slice_ui.py`, pieces in `assets/ui/`). Still to make, with the solid-background prompts below: `ui_icons_2` (icons for the newer items and the materials), `ui_dialogue` (fitted to the story caption box), `ui_boss` and the per-hero dialogue portraits.

## How to run them

1. Paste the **Style block** first, then the sheet's **Layout block**.
   Set the aspect ratio named under the sheet's heading. The two portrait
   sheets (HUD faces, dialogue busts) swap the background line as described
   under the Style block.
2. Generate **`ui_hud.png` first**. For every later sheet, attach your
   finished `ui_hud.png` so the metal, bevels, palette and pixel size stay
   locked. Portrait sheets also attach the character references listed.
3. Save the full-size PNGs in `art_source/ui/` with the file names given.
   Leave the background as it is: no need to cut it out yourself.
4. Check each sheet against its layout: right number of pieces, each one in
   its own space, nothing touching. If one piece comes out wrong, regenerate
   just that piece's line with the sheet attached and paste it in an image
   editor (keep it in the same place).
5. Hand them back (or push them). Slicing works like the Cinder Ward tile
   sheets: every piece on the canvas is found and cropped to
   its pixels, scaled to its game size and saved as
   `assets/ui/<sheet>/<piece>.png`. Then the screens get wired to use them.
   The sizes in `tools/slice_ui.py` for the new sheets are first guesses, so
   expect a round of tuning once the art arrives.

### How the layout works

The prompts describe where each piece goes in plain words (bands from top to
bottom, left to right inside a band) and never use the words "grid" or
"cell": image models draw whatever the prompt names, and an earlier version
that talked about an invisible grid got a visible one. The table below is for
us: the **final size** is the whole sheet at the game's 640 x 360 resolution,
and the **cell** column is only a rough size guide for how big a piece should
look compared with the others. `tools/slice_ui.py` finds pieces by their
shapes, so it never needs a grid.

Panels marked **9-slice** are stretched by Godot's `NinePatchRect`: the
corners stay as drawn and the sides and middle stretch. Keep their sides
plain and even, with all ornament in the corners.

| Sheet | Aspect | Grid | Cell | Final size | What it is |
|---|---|---|---|---|---|
| `ui_hud.png` | 16:9 | 16 x 9 | 20 px | 320 x 180 | health, ember, XP, quick item, bench, combo |
| `portraits_hud.png` | 4:3 | 4 x 3 | 40 px | 160 x 120 | 32 px HUD faces, 4 moods per hero |
| `portraits_<hero>.png` | 16:9 | 4 x 2 | 128 x 144 px | 512 x 288 | dialogue busts, 8 expressions |
| `ui_menu.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | pause menu frame, tabs, item grid, slots, rows, buttons |
| `ui_dialogue.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | caption box with face socket, name plate, comms box |
| `ui_boss.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | boss bar, poise bar, emblem, intro card |
| `ui_shop_save.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | shop panel, tags, save terminal |
| `ui_icons.png` | 4:3 | 8 x 6 | 32 px | 256 x 192 | 24 px item and slot icons |
| `ui_icons_2.png` | 4:3 | 8 x 6 | 32 px | 256 x 192 | icons for the newer items and the materials |
| `ui_icons_3.png` | 16:9 | 8 x 4 | 32 px | 256 x 128 | remaining equipment items, collectable sets, and lore terminals |
| `ui_icons_4.png` | 16:9 | 3 x 2 | 24 px | 72 x 48 | the six newest equipment items |
| `ui_glyphs.png` | 4:3 | 8 x 6 | 24 px | 192 x 144 | gamepad and keyboard prompts |
| `ui_numbers.png` | 21:9 | 12 x 5 | 16 px | 192 x 80 | damage number fonts |
| `ui_banners.png` | 16:9 | 2 x 4 | 160 x 45 px | 320 x 180 | LEVEL UP, WARNING and so on |
| `ui_weapon_bench.png` | 16:9 | 2 x 2 | 260 x 90 px | 640 x 360 | Weapon Upgrade Bench showcase weapons (Renji, Sakura, Kuro, Volt) |
| `ui_weapon_parts.png` | 16:9 | 8 x 2 | 24 px | 256 x 64 | Weapon Upgrade Bench Charm & Guard icons, part slot badges, bench icon |
| `ui_quest_wayfinder.png` | 4:3 | 8 x 6 | 32 px | 256 x 192 | character quest tracker plate, directional pill, map beacon and minimap edge chevrons |

Text for names, descriptions and stats stays a real font drawn by the game
(AI-drawn letters can't be edited). Only short fixed words are drawn into the
art, and only where a layout spells them out.

---

## Style block (paste at the top of every prompt)

For the two portrait sheets (HUD faces, dialogue busts) replace the magenta
background line with: `Background: one flat solid pure green (#00FF00) filling everything that is not a portrait. Never use green inside a portrait.` (Sakura's pink would clash with the magenta key.)

```text
Create a 32-bit era 2D pixel-art game UI sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era HUDs and menus), at the largest resolution available. If a finished UI sheet from this game is attached, match its EXACT pixel size, outline weight, bevel style, metal texture, wear and colour palette.

LOOK:
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. This sheet will be shrunk to a small game resolution, so every piece must read at a glance: bold shapes, thick borders, no hairline detail, no tiny text.
- Material: dark gunmetal and blackened steel plates with bevelled edges (a 1-pixel light edge on the top and left, a dark edge on the bottom and right), small rivets and screw heads in the corners, chipped paint and faint scratches. Gritty and worn, never glossy or sci-fi clean.
- Panel and trough interiors are near-black navy (#120f1f).
- Main accent: ember amber-orange neon (#ff8426 with pale-yellow hot cores). Archon cyan (#59c8ff) and health red (#e5404d) only where the layout asks for them.
- Limited palette of about 32 colours, gritty and desaturated apart from the glows.
- Glows are hard pixel glows (one or two lighter pixel rings), never soft blur, bloom or lens flare.

TECHNICAL RULES:
- Background: one flat solid pure magenta (#FF00FF) filling everything that is not a piece. No gradient, texture, noise, vignette, shadow, floor or checkerboard. Never use magenta or hot pink inside a piece. Nothing glows or fades into the background: a glow stays inside the piece's own outline, every piece edge is hard pixels against the magenta, with no soft halo.
- Layout: the pieces are placed in the areas the layout describes, each with a wide clear gap of plain magenta all round, nothing touching another piece or the canvas edge. Between and around the pieces there is ONLY flat magenta: no grid, no lines, no dividers, no boxes or frames around pieces, no table, no cell borders, no guides, no labels, no numbering.
- Bars, troughs, frames and panels are perfectly straight and axis-aligned with even border thickness. Shown head-on, flat, no perspective.
- Panels marked 9-SLICE have plain, uniform sides; ornaments only in the four corners.
- No text, letters or numbers unless the layout spells them out. When it does, spell it exactly, in bold blocky pixel capitals.
- Pieces only: no characters (unless asked), no backgrounds, no mock-up screens, no labels naming the pieces.
```

---

## 1. HUD: `ui_hud.png`

16:9. Grid 16 columns x 9 rows. Final 320 x 180 (cells of 20 px).
Sits in the top-left corner of the screen during play.

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 0-56% across, 0-33% down] hud_plate: the main HUD backing plate, a wide angular gunmetal plate with a cut-off bottom-right corner. On its left, a square recessed socket for a face portrait, as tall as the plate minus its border. To the right of the socket, three EMPTY dark troughs stacked top to bottom: a long health trough (about two thirds of the plate's width, 4 pixels tall), a very thin XP trough of the same length directly under it, and a shorter ember trough (two thirds of the health trough's length) with a small flame emblem at its left end. A narrow blank strip above the health trough for the hero's name. Troughs are empty: no fill, no numbers.
- [area 62-100% across, 0-11% down] hp_fill: the health bar fill strip that fits the health trough exactly: flat light grey with a 1-pixel white highlight along the top and small evenly spaced segment notches. Grey so the game can tint it in each hero's colour.
- [area 62-100% across, 11-22% down] ember_fill: the ember meter fill, the length of the ember trough: hot orange with flickering flame-tongue texture along the top edge.
- [area 62-100% across, 22-33% down] ember_full: the same ember strip when the super is ready: white-hot yellow core, orange edges, small hard pixel sparks.
- [area 62-100% across, 33-44% down] xp_fill: the thin XP fill strip, warm gold, 1 pixel highlight.
- [area 0-12% across, 44-67% down] quick_slot: a small square item slot frame with a dark recessed centre (centre about 24x24 at final size), orange-lit corner brackets.
- [area 12-25% across, 44-67% down] quick_slot_empty: the same slot, unlit, corner brackets grey, a faint diagonal scratch across the centre.
- [area 25-38% across, 44-67% down] bench_frame: a smaller square frame for a benched hero's tiny face, plain steel, one small orange light.
- [area 38-50% across, 44-67% down] bench_frame_down: the same frame, red-tinted, the light dark, a cracked corner.
- [area 56-62% across, 44-56% down] credit_icon: a small credit chip: a hexagonal brass-and-steel coin with a glowing orange slot in the middle.
- [area 69-81% across, 44-56% down] level_badge: a tiny plate reading exactly "LV" in blocky capitals.
- [area 0-38% across, 67-89% down] combo_plate: a slanted, forward-leaning steel plate with an orange speed-stripe along its bottom edge and an empty dark window for a number; the game writes the hit count.
- [area 44-100% across, 67-89% down] toast_ribbon (9-SLICE): a thin horizontal notice ribbon, dark interior, steel border, small orange diamond rivets only at both ends.
Everything else stays plain flat magenta: no lines, no boxes, no grid.
```

## 2. HUD faces: `portraits_hud.png`

**Not needed any more.** The health bar faces are now cut from each hero's portrait sheet (see [art-pipeline.md](dev/art-pipeline.md)). The old painted sheet is kept in `art_source/ui/old/`.

4:3. Grid 4 x 3. Final 160 x 120 (cells of 40 px, faces 32 x 32).
Attach: `renji-sheets/renji_portrait_reference.png` (project files),
`references/lodestone-beacon/games/portraits/sakura.png` and `ignis.png`,
plus `ui_hud.png`. Uses the green background line.

```text
EXACT LAYOUT: 3 HORIZONTAL ROWS of 4 square face portraits (12 portraits), head and shoulders, facing three-quarter right, filling the square. Pixel-art portraits in the same dark gritty style, strong rim light in the character's accent colour, dark background INSIDE each square is near-black navy (#120f1f), square hard-edged crop, no frame.
Row 1 - Renji (dark spiky hair, long dark coat, amber-orange accent #ff8426).
Row 2 - Sakura (accent pink #ff7eb6; match the attached reference).
Row 3 - Ignis (accent fire red-orange; match the attached reference).
Columns, same for every row: 1 normal (calm, focused), 2 hurt (wincing, eyes squeezed, a scratch), 3 down (eyes closed, desaturated to grey-blue, dim), 4 super ready (fierce, eyes lit in the accent colour, accent glow brighter).
Keep each character's face IDENTICAL across their four squares apart from the expression.
```

For a new hero later, run the same prompt with one row.

## 3. Dialogue portraits: `portraits_<hero>.png`

**Where they go now:** the dialogue box shows one square face per person, cut from the sprite sheet until there is a drawn one. Crop the first (calm) portrait to a square around the face and save it as `assets/ui/portraits_talk/<name>.png`, for example `renji.png` or `lantern.png`. Most wanted: renji, sakura, lantern, kuro, volt, ignis. The other moods wait until the box can show them. `tools/slice_ui.py` does the crop for you: save the finished sheet as `art_source/ui/portraits_<hero>.png` (for example `portraits_renji.png`) and run `python3 tools/slice_ui.py portraits_renji`. It writes all 8 busts to `assets/ui/portraits_renji/` and the calm one, cropped square, to `assets/ui/portraits_talk/renji.png`.

16:9. Grid 4 x 2. Final 512 x 288 (cells 128 x 144, busts about 112 x 128).
One sheet per character: `portraits_renji.png`, `portraits_sakura.png`, and
later `portraits_escort_sergeant.png` and the rest. Attach that character's
references (as for the HUD faces) and `ui_hud.png`. Uses the green background line.

```text
EXACT LAYOUT: 2 HORIZONTAL ROWS of 4 dialogue bust portraits (8 portraits) of ONE character: head, shoulders and upper chest, three-quarter view facing RIGHT, same scale and crop in every portrait, bottom edge cut straight across. Detailed 32-bit pixel art like a late-90s visual-novel or action-game talk portrait, dark navy-black backdrop INSIDE a tall rectangle behind each bust, rim light in the character's accent colour.
CHARACTER: <paste a short description of the character and their accent colour>.
Row 1: 1 neutral, 2 determined (jaw set, eyes narrowed), 3 angry (shouting, teeth showing), 4 amused (small smirk, one eyebrow up).
Row 2: 5 surprised (eyes wide), 6 pained (hurt, gritted teeth), 7 soft (gentle, a small sad smile), 8 flustered (looking away, faint blush).
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.
```

Character lines to paste in:
- Renji: `Renji, a young swordsman with dark spiky hair, a long dark coat with a high collar, guarded and quiet; accent amber-orange (#ff8426).`
- Sakura: `Sakura, match the attached reference exactly; bright and warm, quick to tease; accent pink (#ff7eb6).`
- Escort Sergeant: `the Archon Escort Sergeant, a helmeted corporate officer in matte-navy armour with a cyan visor; replace the 8 expressions with: 1 neutral, 2 barking orders, 3 visor flaring, 4 smug, 5 surprised, 6 hurt, 7 visor cracked, 8 visor dark (defeated); accent cyan (#59c8ff).` Attach `cinder_ward_enemies/boss_sergeant.png`.

## 4. Menus: `ui_menu.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Matches the pause menu
as rebuilt in `scripts/ui/equip_menu.gd` and `scripts/ui/menu/`: one big
frame (612 x 340) with six page tabs along the top (Gear, Inventory, Quests,
Lore, Comms, System), and inside it a hero tab, sub-tabs, a 9 x 6 item grid, a
details panel, equipment slot rows, list rows and plain buttons. The game
writes every word and draws the accent colour lines, scroll bars and button
prompts itself, so the plates stay **empty** and neutral (steel, with orange only on the
"lit" or "selected" versions).

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 0-50% across, 0-33% down] menu_frame (9-SLICE): the whole pause-menu window, near-black navy interior, thick bevelled gunmetal border, riveted corner plates, a thin pale-grey line just inside the top border. Empty.
- [area 56-100% across, 0-33% down] detail_panel (9-SLICE): a details box, slightly lighter navy interior than the frame, thin steel border, small corner rivets. Empty.
- [area 0-19% across, 33-44% down] tab_on: a page tab plate, about 3 times wider than tall: lit, orange bar along the bottom edge, pale top face. Empty.
- [area 19-38% across, 33-44% down] tab_off: the same tab unlit, dark steel.
- [area 44-62% across, 33-44% down] hero_tab_on: a hero-select tab plate of the same size with a lit orange edge. Empty.
- [area 62-81% across, 33-44% down] hero_tab_off: the same unlit.
- [area 0-19% across, 44-56% down] subtab_on: a slimmer sub-tab plate, lit with an orange underline.
- [area 19-38% across, 44-56% down] subtab_off: the same unlit.
- [area 44-62% across, 44-56% down] button_plate (9-SLICE): a rectangular menu button, unlit, bevelled steel.
- [area 62-81% across, 44-56% down] button_plate_lit (9-SLICE): the same button with orange edges and a pale glow just inside the border.
- [area 0-38% across, 56-67% down] row_highlight (9-SLICE): a long thin selection bar for the highlighted list row, about 12 times wider than tall: dark steel with a bright orange 2-pixel bar on its left end and a faint orange sheen.
- [area 44-81% across, 56-67% down] row_idle (9-SLICE): the same bar unlit, nearly invisible, dark grey.
- [area 0-25% across, 67-78% down] slot_row (9-SLICE): an equipment slot row, about 4 times wider than tall: dark interior, steel border, a small empty square socket recessed at its left end for an item icon.
- [area 27-52% across, 67-78% down] slot_row_selected (9-SLICE): the same row lit, orange border.
- [area 56-94% across, 67-78% down] slider_track: a thin horizontal slider trough with end caps, empty.
- [area 2-8% across, 78-89% down] item_cell: a square inventory slot with a dark recessed centre and steel border.
- [area 14-21% across, 78-89% down] item_cell_selected: the same slot with orange corner brackets lit.
- [area 27-33% across, 78-89% down] item_cell_empty: the same slot, dimmer, a faint diagonal scratch.
- [area 39-46% across, 78-89% down] item_cell_equipped: the same slot with a small bright flag or check tab in one corner.
- [area 56-62% across, 78-89% down] slider_knob: a small chunky steel knob with an orange notch.
- [area 69-75% across, 78-89% down] toggle_off: a small square switch, unlit.
- [area 81-88% across, 78-89% down] toggle_on: the same switch lit orange with a check mark.
- [area 2-8% across, 89-100% down] cursor_1: a chunky right-pointing arrow in orange.
- [area 12-17% across, 89-100% down] cursor_2: the same arrow drawn as a double chevron, brighter (blink frame).
- [area 21-27% across, 89-100% down] stat_up: a small green up-arrow.
- [area 31-37% across, 89-100% down] stat_down: a small red down-arrow.
- [area 41-46% across, 89-100% down] stat_same: a small grey dash.
- [area 50-56% across, 89-100% down] stat_same_lit: a small lighter grey dash.
- [area 60-66% across, 89-100% down] scroll_up: a small steel triangle pointing up.
- [area 70-75% across, 89-100% down] scroll_down: a small steel triangle pointing down.
- [area 79-85% across, 89-100% down] check_off: a small empty checkbox.
- [area 89-95% across, 89-100% down] check_on: the same checkbox with an orange check mark.
Everything else stays plain flat magenta: no lines, no boxes, no grid.
```

If the sheet comes out with a different number of pieces, the slicer says so;
fix the count and run it again (or regenerate just the band that went wrong,
with the sheet attached).

## 5. Dialogue: `ui_dialogue.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Matches the story caption
box in `scripts/ui/story_caption.gd`: one wide box (448 x 62) along the bottom
of the screen with a square face socket (50 x 50) inset at its left end and the
text to the right of it. The game draws the face, the name and the text.

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 0-94% across, 0-22% down] dialogue_box (9-SLICE): a very wide, short dialogue text box (about 7 times wider than tall), near-black navy interior, bevelled gunmetal border, riveted corners, a thin orange line along the inner top edge. At its LEFT end an empty square recessed face socket (as tall as the box minus its border) with its own thin steel frame; the rest of the box is empty. Keep the middle of the box plain so it can be stretched.
- [area 0-94% across, 22-44% down] comms_box (9-SLICE): the same box for radio / comms lines: the same shape and face socket, but with a green-black CRT interior, faint horizontal scanlines and a small signal-strength icon at the right end.
- [area 0-19% across, 44-56% down] name_plate: a small angled name tab about 4 times wider than tall, orange fill with a dark inner line, empty.
- [area 21-39% across, 44-56% down] name_plate_enemy: the same tab in Archon cyan.
- [area 50-56% across, 44-56% down] advance_1: a small down-pointing next arrow in orange.
- [area 58-64% across, 44-56% down] advance_2: the same arrow one pixel lower.
- [area 66-72% across, 44-56% down] advance_3: the same arrow two pixels lower.
- [area 0-25% across, 56-78% down] choice_box (9-SLICE): a small option box for a dialogue choice, unlit, about 4 times wider than tall.
- [area 28-52% across, 56-78% down] choice_box_lit (9-SLICE): the same with orange edges.
- [area 56-94% across, 56-78% down] shout_burst (9-SLICE): a jagged spiky speech-burst border for shouted lines, white-hot orange edge, dark interior.
Everything else stays plain flat magenta: no lines, no boxes, no grid.
```

## 6. Boss bar: `ui_boss.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Matches
`scripts/ui/boss_bar.gd` (bottom-centre, 300 px wide, a red bar with a pale
"recent damage" trail, phase notches along it and a thin poise bar under it)
and the name card in `scripts/ui/boss_card.gd`. The game writes the boss name.

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 6-94% across, 0-11% down] boss_frame: a long, thin, ornate boss health bar frame, about 22 times longer than it is tall, a heavy riveted end-cap on each side and a small red warning light on the left cap, with an EMPTY dark trough inside.
- [area 6-94% across, 11-22% down] boss_fill: the fill strip that fits that trough exactly (same length as the trough, as thin as the trough): deep health red (#e5404d) with a 1-pixel pink-white highlight on top and evenly spaced segment notches.
- [area 6-94% across, 22-33% down] boss_trail: the same strip in pale cream-white (the recent-damage trail).
- [area 6-94% across, 33-44% down] poise_fill: a very thin strip of the same length, warm gold (#ffd14d) with a 1-pixel highlight.
- [area 6-94% across, 44-56% down] poise_flash: the same thin strip in near-white, for the moment the boss is staggered.
- [area 12-25% across, 56-78% down] boss_emblem: a square Archon Syndicate emblem badge: a stylised cyan hexagon with a vertical slash through it, on a dark steel plate.
- [area 44-50% across, 56-78% down] phase_notch: a thin vertical tick mark, pale steel with a dark edge, tall and very narrow (about 1 to 4), drawn over the bar to show where a boss phase changes.
- [area 62-100% across, 56-78% down] warning_strip (9-SLICE): a short horizontal red-and-black hazard stripe strip with steel edges.
- [area 0-100% across, 78-100% down] boss_card: a wide boss intro name-card banner, about 11 times wider than tall: a long dark steel plate with diagonal hazard stripes in red and black at both ends and an empty dark centre for the boss name.
Everything else stays plain flat magenta: no lines, no boxes, no grid.
```

## 7. Shop and save: `ui_shop_save.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). The shop reuses the
menu panel; this sheet adds what is special to buying and saving.

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 0-19% across, 0-11% down] tab_buy_on: a tab plate reading exactly "BUY", lit orange. [area 19-38% across, 0-11% down] tab_buy_off: the same, unlit grey.
- [area 44-62% across, 0-11% down] tab_sell_on: a tab plate reading exactly "SELL", lit orange. [area 62-81% across, 0-11% down] tab_sell_off: the same, unlit grey.
- [area 0-19% across, 11-22% down] price_tag: a small angled price tag plate with a hole punched at the left end, empty for a number.
- [area 25-50% across, 11-22% down] sold_out: a tilted red rubber-stamp mark reading exactly "SOLD OUT".
- [area 56-69% across, 11-33% down] credit_big: a larger version of a hexagonal brass-and-steel credit chip with a glowing orange slot.
- [area 0-50% across, 22-44% down] wallet_plate: a small plate for the player's credits total, a credit chip icon on the left and an empty dark window for the number.
- [area 0-50% across, 44-78% down] save_card (9-SLICE): a save-slot card, dark interior, steel border, a small orange slot number badge in the top-left corner (empty), thin divider line across the middle.
- [area 56-100% across, 44-67% down] saved_banner: a small notice plate reading exactly "PROGRESS SAVED" with a check mark on the left.
- [area 0-25% across, 78-89% down] save_spin: a small save-in-progress icon, a beacon-lamp shape with a rotating orange light, 4 frames in a row (one after another), the light sweeping a quarter turn each frame.
- [area 56-100% across, 67-100% down] save_terminal: a street save point for the game world, drawn in the same pixel style at sprite scale: a battered roadside beacon terminal box on a short post, a cracked screen glowing orange, cables running into the ground, 4 frames left to right in this block (screen glow pulsing: dim, half, bright, half), each frame the same size and position.
Everything else stays plain flat magenta: no lines, no boxes, no grid.
```

## 8. Item and slot icons: `ui_icons.png`

4:3. Grid 8 x 6. Final 256 x 192 (cells of 32 px, icons 24 x 24). Used in
the quick-use slot, the equip list, the shop and pickup toasts.

```text
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 square item icons (48 icons), each a single object, centred, filling about three quarters of its own space, drawn at a slight top-down three-quarter angle with a 1-pixel dark outline and the light from the top-left. Small, bold and readable.
Row 1 (consumables): 1 Ember Tonic (small corked glass vial of warm coral-red liquid with a clinic label), 2 Phase Draught (slim cyan stim injector), 3 Phoenix Ampoule (glass ampoule of glowing golden liquid in a steel cage), 4 Smoke Pellet (black ball with a fuse), 5 Shock Grenade (cyan-banded canister), 6 Ration Bar (wrapped bar), 7 Noodle Cup (steaming takeaway noodle cup), 8 Cleanse Patch (white med patch with a green cross).
Row 2 (weapons): 1 Ember Katana (katana, amber-orange glowing edge), 2 Stormfang (katana, crackling blue lightning edge), 3 Kurogane Blade (light katana with a pink tassel), 4 Rusted Blade (plain chipped katana), 5 Archon Baton (stun baton with a cyan tip), 6 Ember Cleaver (heavy curved blade, orange), 7 Frost Edge (katana with a pale ice-blue edge), 8 Void Edge (katana with a deep violet edge).
Row 3 (body armour): 1 Ward Coat (dark patrol coat with blue-violet weave lining), 2 Street Jacket (worn leather jacket), 3 Archon Vest (navy armoured vest), 4 Ember Haori (dark coat with an orange flame hem), 5 Riot Plate (heavy navy chest plate), 6 Rain Cloak (hooded black cloak), 7 Weave Mesh (cyan hexagon-pattern undershirt), 8 Scrap Rig (patched armour of scrap plates).
Row 4 (head): 1 Headband, 2 Visor Goggles (orange lenses), 3 Archon Helm (cyan visor slit), 4 Hood, 5 Rebreather Mask, 6 Comms Headset, 7 Bandana, 8 Cracked Halo-Band (thin glowing ring).
Row 5 (accessories): 1 Aegis Shard (a jagged cyan crystal shard humming with hexagon light), 2 Kindred Ring (a plain silver ring with a deep rose-red stone), 3 Ember Charm (small flame-shaped pendant), 4 Dog Tags, 5 Prayer Beads, 6 Data Chip, 7 Lucky Coin, 8 Lantern Badge (small beacon-lamp pin).
Row 6 (system and key items): 1 Data Drive (a battered corporate drive with a cyan light), 2 Ward Keycard (orange keycard), 3 Credit Chip (hexagonal brass coin), 4 slot icon WEAPON (a sword silhouette in flat grey), 5 slot icon BODY (a coat silhouette in flat grey), 6 slot icon HEAD (a helmet silhouette in flat grey), 7 slot icon ACCESSORY (a ring silhouette in flat grey), 8 locked (a padlock in flat grey).
```

Rows 2-5 include spare icons for items that don't exist yet: rename them
freely, the names above are just suggestions.

## 8b. More item icons: `ui_icons_2.png`

4:3. Grid 8 x 6. Final 256 x 192 (cells of 32 px, icons 24 x 24). Every item
that still shows a tinted slot icon in the inventory, plus the crafting
materials. Attach the finished `ui_icons.png` so the style matches. Save it as
`art_source/ui/ui_icons_2.png` and run `python3 tools/slice_ui.py ui_icons_2`:
the menu finds the icons by itself.

```text
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 square item icons (48 icons), each a single object, centred, filling about three quarters of its own space, drawn at a slight top-down three-quarter angle with a 1-pixel dark outline and the light from the top-left. Small, bold and readable, in the exact style of the attached icon sheet. No text on any icon.
Row 1 (weapons): 1 slim katana with pressure vents along the blade and a jade-green edge, 2 katana with a hot red glowing edge and a filed-off mark, 3 short sword made from a railway points lever with a green edge, 4 polished display katana with a pale ice-white blade, 5 plain matte grey-blue katana with no shine, 6 broad heavy blade cut from a ship's keel with a teal edge, 7 long rusty railway spike ground into a sword with an orange edge, 8 copper coil loop with violet sparks.
Row 2 (coats and gloves): 1 grey patched hooded cloak, 2 heavy black velvet cloak, 3 navy wool railway coat with brass buttons, 4 spotless white doctor's coat with a cyan lining, 5 brown waxed canvas coat with a steel hook, 6 cream robe with wool patches, 7 scorched hand wraps glowing orange at the knuckles, 8 thick brown leather furnace gloves.
Row 3 (head): 1 retro arcade visor with a pink lens, 2 dark blue oilskin hood, 3 navy conductor's cap with a brass badge, 4 round courier goggles with a leather strap, 5 big headphones taped at the hinge, 6 half of a mirrored glass face mask, 7 red lacquer warrior mask with a crack, 8 cracked amber visor.
Row 4 (accessories): 1 round amber searchlight lens in a steel ring, 2 shrine charm wrapped in grey silk, 3 small cedar wood name tag on a string, 4 small electronic breaker with a red switch, 5 pair of worn rope-handling gloves, 6 gold leaf-shaped pin, 7 square brass boat lantern, 8 smooth piece of sea-green glass.
Row 5 (accessories): 1 bright pink guitar pick, 2 round grey stone worn flat on one side, 3 wooden token with a painted egg, 4 steel soup ladle, 5 tiny glowing paper lantern, 6 braided plum-purple cord, 7 blue canvas shoulder strap with a buckle, 8 folded paper star chart with three bright stars.
Row 6 (whistle, scarf, materials, key items): 1 brass whistle on a chain, 2 knitted pink scarf, 3 jagged pane of cyan glass with a faint hexagon pattern, 4 spool of shining violet thread, 5 folded bar of grey layered steel, 6 cracked round machine core glowing orange, 7 small glowing ember in a brass cage, 8 small cloth pouch tied with string.
```

## 8c. Pickup & remaining item icons: `ui_icons_3.png`

16:9. Grid 8 x 4. Final 256 x 128 (cells of 32 px, icons fit inside 24 x 24).
Covers the remaining 19 equipment items, 11 collectable pickup sets (Ember Cores
already use `ember_core.png` from `ui_icons_2`), and unread/read lore terminals.
Sliced into `assets/ui/ui_icons_3/`.

- Row 1: `ash_veil_ninjato`, `valkyrie_gauntlet`, `broth_apron`, `evidence_coat`, `harbour_grease_coat`, `cinder_headband`, `practice_mask`, `welders_mask`
- Row 2: `borrowed_reflex`, `cold_core`, `customs_gloves`, `eddas_brush`, `green_lamp`, `hand_drill`, `lot_forty`, `metro_gaiters`
- Row 3: `naos_clip`, `suzus_bell`, `wing_pin`, `collect_memory`, `collect_echo_shard`, `collect_capsule_toy`, `collect_station_stamp`, `collect_meridian_ticket`
- Row 4: `collect_dojo_tag`, `collect_paper_charm`, `collect_postcard`, `collect_docker_tally`, `collect_return_ticket`, `collect_glass_reed`, `lore_terminal`, `lore_terminal_read`

## 8d. The newest item icons: `ui_icons_4.png`

16:9. 2 rows of 3, icons fit inside 24 x 24. Done. Attach the finished `ui_icons_2.png` for
the style. Sliced into `assets/ui/ui_icons_4/` with `python3 tools/slice_ui.py ui_icons_4`.

```text
Create a 16:9 sheet of inventory item icons for a dark cyberpunk action Metroidvania, in 32-bit era pixel art, at the largest resolution available, in the EXACT style, pixel size, outline and shading of the attached icon sheet `ui_icons_2.png`. Use it only for style: do not copy its items.

EXACT LAYOUT: 2 HORIZONTAL ROWS of 3 icons (6 icons), each a single object, centred in its own equal square space, filling about three quarters of it, drawn at a slight top-down three-quarter angle with a dark outline and the light from the top-left. Small, bold and readable: chunky shapes that still read at 24 x 24 pixels.
Row 1: 1 a heavy armoured gauntlet built from the brake of an old city bus: a round steel brake drum on the back of the hand, worn amber-yellow paint, grey steel fingers; 2 one single splinter of mint-green glass, a sharp curved shard of a broken visor, mint and emerald with a bright edge; 3 a folded patchwork quilt, big mismatched squares in faded red, cream, mustard and blue with visible stitches.
Row 2: 1 an old telephone operator's headset: one round earpiece on a thin steel headband and a thin microphone arm, black and worn with a small pale-blue light; 2 a red silk bookmark ribbon tied in a small loop with two forked tails; 3 a short straight ninja sword with a plain square guard, a dull steel blade with a pale mint-green shimmer along the edge and a worn grey cloth grip, lying on the diagonal.

RULES:
- Fully transparent background (0% opacity): no fill, no checkerboard drawn in, no boxes, no grid, no lines.
- Wide empty space between all icons. Every object is in one piece.
- Hard edges, no glow, no blur, no ground shadows.
- No text, letters or numbers on anything.
```

## 9. Button prompts: `ui_glyphs.png`

4:3. Grid 8 x 6. Final 192 x 144 (cells of 24 px, glyphs about 18 x 18).
Generic gamepad buttons drawn by letter and position, plus keyboard keys.

```text
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 small button-prompt icons (48 icons), each centred in its own space, flat front view, chunky pixel style, dark steel bodies with a 1-pixel light top edge, bold readable labels in white. Generic controller buttons, no brand logos.
Row 1 (face buttons, round): 1 A (green letter), 2 B (red letter), 3 X (blue letter), 4 Y (yellow letter), 5 bottom face button with no letter (the bottom dot of a 4-dot diamond lit white), 6 right face button the same way, 7 left face button the same way, 8 top face button the same way.
Row 2 (shoulders and triggers, rounded rectangles, wider): 1 LB, 2 RB, 3 LT, 4 RT, 5 Start (a small pill with three horizontal lines), 6 Back (a small pill with two overlapping squares), 7 L3 (left stick pressed: a circle with an L and a small down-arrow), 8 R3 (the same with an R).
Row 3 (sticks and d-pad): 1 left stick (a circle with L), 2 right stick (a circle with R), 3 left stick left-right (circle with L and arrows left and right), 4 left stick up-down, 5 d-pad (plus shape, no direction lit), 6 d-pad up lit, 7 d-pad down lit, 8 d-pad left-right lit.
Row 4 (keyboard keys, square keycaps with a dark front and a lighter top face): 1 blank keycap (no letter, the game prints the letter), 2 blank keycap pressed (one pixel lower, darker), 3 arrow up key, 4 arrow down key, 5 arrow left key, 6 arrow right key, 7 key reading "ESC", 8 key reading "TAB".
Row 5 (wide keys, each twice as wide as a normal key, four in a row): a wide blank keycap, a key reading "SHIFT", a key reading "ENTER", a long key reading "SPACE".
Row 6 (mouse and misc): 1 mouse with left button lit, 2 mouse with right button lit, 3 mouse wheel, 4 a "hold" ring (a circular progress ring around nothing), 5-8 empty.
```

## 10. Damage numbers: `ui_numbers.png`

21:9. Grid 12 x 5. Final 192 x 80 (cells of 16 px, digits about 10 x 12).
Every row is the same characters in the same order, so each row imports
straight into Godot as an **image font** (Import dock > Font Data (Image
Font), columns 12, rows 1, characters `0123456789+-`).

```text
EXACT LAYOUT: 5 HORIZONTAL ROWS of 12 characters each, in this exact order left to right: 0 1 2 3 4 5 6 7 8 9 + -. Every character exactly centred in its own space, all the same height on a shared baseline, bold chunky arcade-style pixel digits with a thick 1-pixel near-black outline, slightly italic forward lean, no background plate.
Row 1 - normal hit: white digits with a pale grey bottom half.
Row 2 - critical hit: bigger, bolder digits (filling its space) in hot orange with a yellow top half.
Row 3 - damage to the hero: red digits with a dark red bottom half.
Row 4 - healing: green digits with a pale green top half.
Row 5 - guarded / chip damage: small grey-blue digits with a cyan outline.
```

## 11. Banners: `ui_banners.png`

16:9. Grid 2 x 4. Final 320 x 180 (cells 160 x 45). Big words that pop up
over play.

```text
EXACT LAYOUT: 4 HORIZONTAL ROWS of 2 word banners (8 banners). Each banner is bold blocky pixel capital lettering with a thick dark outline and a hard pixel glow, centred in its own space, slight forward slant, no background plate unless stated. Spell every word EXACTLY as written.
Row 1: 1 "LEVEL UP" in gold with white-hot cores, 2 "WARNING" in red on a short black-and-red hazard-stripe plate.
Row 2: 1 "PARRY!" in white with an orange edge, 2 "GUARD BREAK" in cyan cracking apart.
Row 3: 1 "SUPER READY" in amber-orange neon with tiny ember sparks, 2 "HERO DOWN" in desaturated red.
Row 4: 1 "WARD CLEAR" in amber-orange on a thin steel plate, 2 "MISSION FAILED" in grey-red on a thin steel plate.
```

If a word comes out misspelled, regenerate it alone: `exactly the words
LEVEL UP, spelled L-E-V-E-L U-P`.

---

## 12. Painted font: `ui_font.png`

16:9. One alphabet painted as seven lines of letters. `tools/slice_font.py` cuts
it into a game font (`assets/fonts/painted.fnt`) that any screen can draw with.
Use it for titles, banners, names, numbers and button labels. Long dialogue text
can use it too if the lowercase comes out clear (check at the real size with
`tools/godot/capture_font.gd`); otherwise keep a plain font for sentences.

Paste the **Style block** first (the magenta background rule stays), then this.
Attach your finished `ui_hud.png` so the colours match.

```text
Create ONE font sheet: the whole alphabet and the symbols the game needs, painted as chunky pixel-art lettering in the exact style of the attached HUD sheet. 16:9.

THE LETTERS (every one a separate piece, drawn once, in this exact order, left to right, in seven lines from top to bottom):
- Line 1: A B C D E F G H I J K L M
- Line 2: N O P Q R S T U V W X Y Z
- Line 3: a b c d e f g h i j k l m
- Line 4: n o p q r s t u v w x y z
- Line 5: 0 1 2 3 4 5 6 7 8 9
- Line 6: . , ! ? : ; ' " - +
- Line 7: / % ( ) & # > < = *

LOOK OF THE LETTERS:
- Bold, simple, easy-to-read letter shapes, like a heavy block typeface for an action game: no serifs, no swirls, no ornaments, no gaps cut into strokes. Slight forward slant is fine, but the same slant on every letter.
- Fill: pale warm cream-white with a lighter top edge and a 2-pixel ember-orange (#ff8426) lower edge, like lit metal. Around every letter a thick 2-pixel near-black navy (#120f1f) outline. A few chipped-paint specks are fine but never hide the shape.
- Hard pixel edges, one consistent pixel size across the sheet. No glow, no shadow, no blur.

SIZE AND SPACING:
- All capital letters and digits are exactly the same height (about one eleventh of the image height). Lowercase letters are about three quarters of that height, except tall ones (b d f h k l t) which reach capital height. Letters like g j p q y hang below the line.
- Every line of letters sits on its own straight, level baseline, and all seven lines are the same distance apart.
- Every letter has a wide empty gap on all sides: no two letters touch, and nothing touches the edge of the image. The two dots of ":" and ";" and the two ticks of the quote mark stay close together so they read as one symbol.
- Nothing else on the image: no frames, no lines, no boxes, no labels, no guides, no sample words.
```

If one letter comes out wrong, regenerate the sheet or fix it by asking for that
one line again; the cutter wants all seven lines in one picture. With **Nano
Banana 3** swap the background line for the transparent one in the Banana 3
note above.

Cut it with `python3 tools/slice_font.py` (needs Pillow, numpy and scipy). The
default letter height is 14 game pixels; `--cap 18` makes it bigger. The size
you cut is the size to draw at (a bitmap font doesn't stretch). The tool prints
what it found and stops with a plain message if a line has the wrong number of
letters.

---

## 13. Character Quest Wayfinder: `ui_quest_wayfinder.png`

4:3. Final 256 x 192. Art for the character quest HUD tracker
(`scripts/ui/hero_quest_tracker.gd`) and directional map/minimap markers
(`scripts/ui/map_art.gd`, `scripts/ui/minimap.gd`, `scripts/ui/ward_map.gd`).

Paste the **Style block** first (keep the magenta background rule for Nano
Banana 2.1, or swap to transparent alpha for Nano Banana 3), then this layout.
Attach your finished `ui_hud.png` so the gunmetal bevels, pixel size and wear
match.

```text
EXACT LAYOUT: a plain flat magenta canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide magenta gap on every side. Pieces:
- [area 4-96% across, 6-30% down] tracker_plate (9-SLICE): a wide, slim horizontal gunmetal HUD plate for the top-centre character quest objective tracker, matching hud_plate's worn bevelled steel border, corner rivets, and cut-off bottom-right corner. Interior is flat near-black navy (#120f1f) with plain uniform top and bottom edges so it stretches cleanly. Along the inner left edge sits a crisp 3-pixel-wide vertical neutral pale-silver strip (kept greyscale so the game tints it in Sakura's, Kuro's or Volt's accent colour). No text, no icons inside.
- [area 4-48% across, 36-56% down] dir_badge_plate (9-SLICE): a compact recessed gunmetal pill frame for the directional distance or doorway cue inside the tracker, dark navy interior (#120f1f), thin bevelled steel rim, slightly chamfered right corners, plain horizontal sides. No text.
- [area 56-76% across, 36-56% down] hero_beacon: a bold, chunky pixel-art diamond waypoint emblem for the ward map and minimap. Pure neutral bright silver-white fill with a lighter top-left facet and a crisp 2-pixel near-black navy (#120f1f) outer outline (kept neutral white/silver so the game tints it in each hero's colour).
- [area 78-96% across, 36-56% down] hero_beacon_ring: a hollow pixel-art diamond pulse ring slightly larger than hero_beacon, 1-2 pixels thick, bright neutral white-silver with a crisp dark pixel edge, for the expanding beacon pulse animation.
- [area 6-26% across, 64-88% down] minimap_chevron_left: a chunky, sharp pixel-art directional arrow chevron pointing LEFT for the minimap edge indicator. Neutral bright silver-white with a bevelled highlight and thick 1-pixel near-black navy outline (tinted in the hero's accent colour at runtime).
- [area 28-48% across, 64-88% down] minimap_chevron_right: the exact matching pixel-art directional chevron pointing RIGHT.
- [area 50-70% across, 64-88% down] minimap_chevron_up: the exact matching pixel-art directional chevron pointing UP.
- [area 72-92% across, 64-88% down] minimap_chevron_down: the exact matching pixel-art directional chevron pointing DOWN.
- [area 4-24% across, 89-99% down] door_wayfinder_icon: a tiny, bold pixel-art doorway frame with a small right-pointing arrow inside it, bright neutral silver-white with dark outline, used next to doorway labels when a quest step is in another area.
- [area 30-50% across, 89-99% down] here_marker: a tiny, bold pixel-art four-point star / target pip, bright neutral silver-white with dark outline, shown when the hero is standing at the objective.
```

Save as `art_source/ui/ui_quest_wayfinder.png`. Because the beacon, chevrons,
accent strip and micro-icons are drawn in neutral bright silver-white, Godot can
modulate them into Sakura's, Kuro's or Volt's accent colour without needing
separate sheets per hero.

---

## Where each sheet ends up

| Sheet | Replaces | Code that will use it |
|---|---|---|
| `ui_hud.png` + `portraits_hud.png` | plain bars, coloured square for the quick item, "TAB switch" text | `scripts/ui/hud.gd` |
| `ui_menu.png` + `ui_icons.png` + `ui_icons_2.png` | flat panels, tinted slot icons for items without art | `scripts/ui/equip_menu.gd` and the pages in `scripts/ui/menu/`, options and title menu in `title_screen.gd` |
| `ui_dialogue.png` + `portraits_<hero>.png` | the plain caption box and the faces cut from sprite sheets | `scripts/ui/story_caption.gd` |
| `ui_boss.png` | plain red bar, poise bar and name card | `scripts/ui/boss_bar.gd`, `scripts/ui/boss_card.gd` |
| `ui_shop_save.png` | nothing yet (shop and save points are planned) | new shop and save screens |
| `ui_glyphs.png` | text like "E use  C next" | HUD hints, menus, tutorial prompts |
| `ui_numbers.png` | default font numbers | `scripts/ui/damage_number.gd` |
| `ui_banners.png` | the toast line | `hud.gd` toasts, level-up, boss warning |
| `ui_font.png` | the plain pixel font for titles, names and numbers | `assets/fonts/painted.fnt` (cut by `tools/slice_font.py`) |
| `ui_weapon_bench.png` + `ui_weapon_parts.png` | procedural weapon blueprint & part icons in the bunker workbench | `scripts/ui/weapon_bench.gd` |
| `ui_quest_wayfinder.png` | procedural HUD tracker box, map beacon diamond and minimap edge chevrons | `scripts/ui/hero_quest_tracker.gd`, `scripts/ui/map_art.gd`, `scripts/ui/minimap.gd`, `scripts/ui/ward_map.gd` |

---

## `ui_weapon_bench.png` — Weapon Upgrade Bench showcase weapons (16:9, Nano Banana 3)

Attach: your finished `ui_menu.png` or `hub_stations_1.png` (for pixel size, metal shading and palette).
Save as: `art_source/ui/ui_weapon_bench.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art UI showcase sheet of four horizontal hero weapons for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 2 HORIZONTAL ROWS of 2 wide weapons (4 in total), left to right, each laid horizontally pointing right with generous empty space around every weapon:
Row 1 (2 weapons):
1 Renji's Ember Katana: a curved cyber-samurai katana seen flat from the side, pommel on the left and blade pointing right — small brass pommel loop for a hanging charm, dark charcoal diamond-wrapped hilt, tarnished brass handguard (tsuba), a bright glowing orange core crystal inlaid near the collar of the blade, and a long brushed-steel curved blade with a fiery orange-gold cutting edge.
2 Sakura's Kurogane Iaido Blade: a sleek, slim curved iaido katana seen flat from the side, pommel on the left and blade pointing right — small silver pommel loop, crimson-wrapped hilt, delicate floral steel handguard, a glowing neon-magenta core jewel near the collar, and a slender polished-steel blade with a bright neon-magenta cutting edge.
Row 2 (2 weapons):
1 Kuro's Ash-Veil Ninjato: a straight, compact tactical stealth ninjato seen flat from the side, pommel on the left and blade pointing right — dark steel pommel ring, tight black-and-slate wrapped hilt, angular gunmetal square guard, a narrow glowing crimson core slit near the collar, and a straight dark-steel blade with a razor-sharp crimson edge glint.
2 Volt's Valkyrie Gauntlet Arm: a heavy cybernetic armoured forearm and gauntlet seen flat from the side, cuff on the left and fist pointing right — articulated dark-steel forearm cuff with straps and a tiny wrist lug underneath for a charm, layered cobalt-and-steel vambrace shield plating along the top, a bright glowing circular cyan arc-capacitor core set into the side of the forearm, and reinforced dark-steel knuckles with glowing cyan plasma emitter prongs at the front.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across all four weapons. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Rich 32-bit era shading matching dark cyberpunk steel, warm brass, worn wraps and crisp neon accents.
- Generous empty space between every weapon and the canvas edges: nothing touches a neighbour.
- Seen flat from the side, straight-on, zero perspective distortion. No hands, no people, no stands, no text, no labels, no callout lines.
```

## `ui_weapon_parts.png` — Weapon Bench Charms, Guards & Slot Badges (16:9, Nano Banana 3)

Attach: your finished `ui_icons.png` or `ui_weapon_bench.png` (for 24 px icon style and palette).
Save as: `art_source/ui/ui_weapon_parts.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art icon sheet for a Weapon Upgrade Bench in a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 2 HORIZONTAL ROWS of 8 crisp square-ish icons (16 icons in total), left to right, well spaced with wide empty gaps between every icon:
Row 1 (8 icons — 5 findable Charms + 3 Basic Story Guards):
1 Ember Tassel charm: braided copper-wire knot with a small glowing orange ember bead;
2 Glass Fang charm: jagged translucent cyan Phase-Weave glass shard hung on a copper wire loop;
3 Siphon Bead charm: dark clinic crimson-violet glass capacitor bead with metallic caps;
4 Fracture Prism charm (rare): cracked luminous violet-and-white crystal prism with tiny geometric shards floating tight to it;
5 Crimson Pendulum charm (rare): sleek dark-steel pointed pendulum glowing bright crimson at its heart;
6 Iron Guard: thick hammered dockyard steel oval sword guard (tsuba) with rivets;
7 Mirror Guard: gleaming polished golden-brass reflective sword guard;
8 Feather Guard: lightweight hollowed mint-silver aerodynamic sword guard.
Row 2 (8 icons — 2 Rare Fracture Guards + 5 Part Slot Badges + 1 Bench Interact Icon):
1 Aegis Guard (rare): hexagonal glowing cyan Phase-Weave energy shield guard;
2 Duelist Guard (rare): razor-thin black-and-neon-magenta curved duelist handguard;
3 Charm slot badge: clean tarnished-gold emblem of a hanging charm tassel;
4 Hilt slot badge: clean steel-and-amber emblem of a wrapped sword grip;
5 Guard slot badge: clean steel-and-amber emblem of a sword handguard;
6 Blade slot badge: clean steel-and-cyan emblem of a sharp katana tip;
7 Core slot badge: clean glowing amber-and-cyan diamond power core emblem;
8 Weapon Bench interact icon: tiny iron anvil with a glowing cyan katana resting across it.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp 24 x 24 style pixel art with dark indigo outlines and one consistent pixel size across all 16 icons. Hard edges only: no soft glow, bloom, blur or drop shadows bleeding into the background.
- Generous empty space between every icon and row: nothing touches a neighbour or the canvas edge.
- No frames, no boxes, no text, no letters, no numbers, no labels.
```

Bindings the glyphs need to cover today (from `project.godot`): jump A /
Space, light attack X / J, heavy attack Y / L, dodge B / O, guard LB / U,
switch hero RB / Tab, dash RT / Shift, super LT / H, use item R3 / E, next
item L3 / C, pause Start / Esc, reset room Back / R.
