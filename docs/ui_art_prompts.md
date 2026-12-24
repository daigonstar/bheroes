# In-game UI art: sheet prompts (Nano Banana 3)

Prompts for every piece of in-game UI in the Cinder Ward slice: the HUD,
hero portraits, the pause and equip menu, dialogue, the boss bar, the shop and
save screens, item icons, controller and keyboard glyphs, damage numbers and
banners. Same workflow as the hero and enemy sheets
([enemy_sprite_prompts.md](enemy_sprite_prompts.md)).

Right now the game draws all of this with plain rectangles and the default
font (`scripts/ui/hud.gd`, `equip_menu.gd`, `boss_bar.gd`,
`damage_number.gd`). These sheets replace that look.

## Sheets done so far

`ui_hud`, `portraits_hud`, `ui_icons`, `ui_icons_2`, `ui_glyphs`, `ui_numbers`, `ui_banners`, `ui_shop_save`, `ui_dialogue` and `ui_boss` are made and sliced (`tools/slice_ui.py`, pieces in `assets/ui/`). The caption box uses `dialogue_box` and `comms_box`; the boss bar uses `boss_frame`, `boss_fill`, `boss_trail` and `phase_notch`; the boss name card uses `boss_card`. Sliced but not used yet: the name plates, advance arrows, choice boxes, shout burst, poise strips, emblem and warning strip. Still to make: `ui_menu` and the per-hero dialogue portraits.

Banana 3 tends to draw a grid when a prompt mentions one. If a sheet comes back with grid lines or a flat magenta background, re-run it with the pieces placed in plain words (top-left, stacked under it) and no mention of a grid, rows or cells.

## How to run them

1. Paste the **Style block** first, then the sheet's **Layout block**.
   Set the aspect ratio named under the sheet's heading.
2. Generate **`ui_hud.png` first**. For every later sheet, attach your
   finished `ui_hud.png` so the metal, bevels, palette and pixel size stay
   locked. Portrait sheets also attach the character references listed.
3. Save the full-size PNGs in `art_source/ui/` with the file names given.
4. Check each sheet against its layout: right number of pieces, each one in
   its own cell, nothing touching. If one piece comes out wrong, regenerate
   just that piece's line with the sheet attached and paste it in an image
   editor (keep it in the same cell).
5. Hand them back (or push them). Slicing works like the Cinder Ward tile
   sheets: the canvas is cut into the grid below, every piece is cropped to
   its pixels, shrunk so one art pixel is one game pixel, snapped to the
   palette and saved as `assets/ui/<sheet>/<piece>.png`. Then the HUD and
   menus get wired to use them.

### How the grid works

Each sheet is an **invisible grid of equal cells** (no lines drawn). A piece
sits centred in its cell, or in a block of cells such as "rows 1-3,
columns 1-9". Rows count from the top, columns from the left, both from 1.
**Final size** is the size of the whole sheet after shrinking, at the game's
640 x 360 resolution, so you can work out any piece's size in game pixels:
cell size x cells it covers, minus a little gap.

Panels marked **9-slice** are stretched by Godot's `NinePatchRect`: the
corners stay as drawn and the sides and middle stretch. Keep their sides
plain and even, with all ornament in the corners.

| Sheet | Aspect | Grid | Cell | Final size | What it is |
|---|---|---|---|---|---|
| `ui_hud.png` | 16:9 | 16 x 9 | 20 px | 320 x 180 | health, ember, XP, quick item, bench, combo |
| `portraits_hud.png` | 4:3 | 4 x 3 | 40 px | 160 x 120 | 32 px HUD faces, 4 moods per hero |
| `portraits_<hero>.png` | 16:9 | 4 x 2 | 128 x 144 px | 512 x 288 | dialogue busts, 8 expressions |
| `ui_menu.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | pause, equip, options, title cursor |
| `ui_dialogue.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | text box, name plate, comms box |
| `ui_boss.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | boss bar, emblem, intro card |
| `ui_shop_save.png` | 16:9 | 16 x 9 | 40 px | 640 x 360 | shop panel, tags, save terminal |
| `ui_icons.png` | 4:3 | 8 x 6 | 32 px | 256 x 192 | 24 px item and slot icons |
| `ui_icons_2.png` | 4:3 | 8 x 6 | 32 px | 256 x 192 | icons for the newer items and the materials |
| `ui_glyphs.png` | 4:3 | 8 x 6 | 24 px | 192 x 144 | gamepad and keyboard prompts |
| `ui_numbers.png` | 21:9 | 12 x 5 | 16 px | 192 x 80 | damage number fonts |
| `ui_banners.png` | 16:9 | 2 x 4 | 160 x 45 px | 320 x 180 | LEVEL UP, WARNING and so on |

Text for names, descriptions and stats stays a real font drawn by the game
(AI-drawn letters can't be edited). Only short fixed words are drawn into the
art, and only where a layout spells them out.

---

## Style block (paste at the top of every prompt)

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
- Fully transparent alpha background (0% opacity everywhere that is not a piece, no colour fill, no checkerboard drawn in). No drop shadows or glow bleeding into the empty space.
- The canvas is an invisible grid of equal cells as given in the layout. Every piece sits centred in its cell or block of cells with a clear transparent gap all round. Nothing touches a cell border, the canvas edge or another piece. Do NOT draw grid lines.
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
EXACT LAYOUT: an invisible grid of 16 columns by 9 rows of square cells. Pieces:
- Rows 1-3, columns 1-9 - hud_plate: the main HUD backing plate, a wide angular gunmetal plate with a cut-off bottom-right corner. On its left, a square recessed socket for a face portrait, as tall as the plate minus its border. To the right of the socket, three EMPTY dark troughs stacked top to bottom: a long health trough (about two thirds of the plate's width, 4 pixels tall), a very thin XP trough of the same length directly under it, and a shorter ember trough (two thirds of the health trough's length) with a small flame emblem at its left end. A narrow blank strip above the health trough for the hero's name. Troughs are empty: no fill, no numbers.
- Row 1, columns 11-16 - hp_fill: the health bar fill strip that fits the health trough exactly: flat light grey with a 1-pixel white highlight along the top and small evenly spaced segment notches. Grey so the game can tint it in each hero's colour.
- Row 2, columns 11-16 - ember_fill: the ember meter fill, the length of the ember trough: hot orange with flickering flame-tongue texture along the top edge.
- Row 3, columns 11-16 - ember_full: the same ember strip when the super is ready: white-hot yellow core, orange edges, small hard pixel sparks.
- Row 4, columns 11-16 - xp_fill: the thin XP fill strip, warm gold, 1 pixel highlight.
- Rows 5-6, columns 1-2 - quick_slot: a small square item slot frame with a dark recessed centre (centre about 24x24 at final size), orange-lit corner brackets.
- Rows 5-6, columns 3-4 - quick_slot_empty: the same slot, unlit, corner brackets grey, a faint diagonal scratch across the centre.
- Rows 5-6, columns 5-6 - bench_frame: a smaller square frame for a benched hero's tiny face, plain steel, one small orange light.
- Rows 5-6, columns 7-8 - bench_frame_down: the same frame, red-tinted, the light dark, a cracked corner.
- Row 5, column 10 - credit_icon: a small credit chip: a hexagonal brass-and-steel coin with a glowing orange slot in the middle.
- Row 5, columns 12-13 - level_badge: a tiny plate reading exactly "LV" in blocky capitals.
- Rows 7-8, columns 1-6 - combo_plate: a slanted, forward-leaning steel plate with an orange speed-stripe along its bottom edge and an empty dark window for a number; the game writes the hit count.
- Rows 7-8, columns 8-16 - toast_ribbon (9-SLICE): a thin horizontal notice ribbon, dark interior, steel border, small orange diamond rivets only at both ends.
All other cells stay empty (transparent).
```

## 2. HUD faces: `portraits_hud.png`

4:3. Grid 4 x 3. Final 160 x 120 (cells of 40 px, faces 32 x 32).
Attach: `renji-sheets/renji_portrait_reference.png` (project files),
`references/lodestone-beacon/games/portraits/sakura.png` and `ignis.png`,
plus `ui_hud.png`. 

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

**Where they go now:** the dialogue box shows one square face per person, cut from the sprite sheet until there is a drawn one. Crop the first (calm) portrait to a square around the face and save it as `assets/ui/portraits_talk/<name>.png`, for example `renji.png` or `lantern.png`. Most wanted: renji, sakura, lantern, kuro, volt, ignis. The other moods wait until the box can show them.

16:9. Grid 4 x 2. Final 512 x 288 (cells 128 x 144, busts about 112 x 128).
One sheet per character: `portraits_renji.png`, `portraits_sakura.png`, and
later `portraits_escort_sergeant.png` and the rest. Attach that character's
references (as for the HUD faces) and `ui_hud.png`. 

```text
EXACT LAYOUT: 2 HORIZONTAL ROWS of 4 dialogue bust portraits (8 portraits) of ONE character: head, shoulders and upper chest, three-quarter view facing RIGHT, same scale and crop in every cell, bottom edge cut straight across. Detailed 32-bit pixel art like a late-90s visual-novel or action-game talk portrait, dark navy-black backdrop INSIDE a tall rectangle behind each bust, rim light in the character's accent colour.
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

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Used by the pause
and equip screen, the options screen and the title menu cursor.

```text
EXACT LAYOUT: an invisible grid of 16 columns by 9 rows of square cells. Pieces:
- Rows 1-5, columns 1-8 - menu_panel (9-SLICE): a large menu window, near-black navy interior, thick bevelled gunmetal border, riveted corner plates, a thin orange neon line just inside the top border.
- Row 1, columns 10-14 - panel_header: a header tab plate that sits on top of the window, angled ends, orange underline, empty (the game writes the title).
- Row 2, columns 10-15 - row_highlight (9-SLICE): a selection bar for the highlighted menu row: dark translucent-looking steel with a bright orange 2-pixel bar on its left end and a faint orange scanline sheen.
- Row 3, columns 10-15 - row_idle (9-SLICE): the same bar unlit, nearly invisible, grey.
- Row 4, column 10 - cursor_1, row 4, column 11 - cursor_2: a chunky right-pointing arrow cursor in orange neon, two frames (frame 2 nudged one pixel right and brighter) for a blink.
- Row 4, column 13 - stat_up: a small green up-arrow. Row 4, column 14 - stat_down: a small red down-arrow. Row 4, column 15 - stat_same: a small grey dash.
- Row 5, columns 10-15 - divider: a thin horizontal divider line with a small rivet at each end.
- Rows 6-7, columns 1-3 - hero_tab_on: a small tab plate with a lit orange edge (active hero tab). Rows 6-7, columns 4-6 - hero_tab_off: the same tab unlit.
- Row 6, column 8 - scroll_up and row 7, column 8 - scroll_down: small steel triangles pointing up and down.
- Row 6, columns 10-14 - slider_track: a thin horizontal slider trough. Row 6, column 16 - slider_knob: a small chunky steel knob with an orange notch.
- Row 7, column 10 - toggle_off: a small square switch, unlit. Row 7, column 11 - toggle_on: the same switch lit orange with a check mark.
- Rows 8-9, columns 1-6 - desc_panel (9-SLICE): a lower description box, slightly lighter interior than menu_panel, thin border.
- Rows 8-9, columns 8-12 - button_plate (9-SLICE): a rectangular menu button, unlit. Rows 8-9, columns 13-16 - button_plate_lit: the same button with orange edges and a pale glow inside the border.
All other cells stay empty (transparent).
```

## 5. Dialogue: `ui_dialogue.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). The text box runs along
the bottom of the screen with a bust portrait beside it.

```text
EXACT LAYOUT: an invisible grid of 16 columns by 9 rows of square cells. Pieces:
- Rows 1-3, columns 1-12 - dialogue_box (9-SLICE): a wide dialogue text box, near-black navy interior, bevelled gunmetal border, riveted corners, a thin orange line along the inner top edge. Empty.
- Rows 1-4, columns 14-16 - portrait_frame: a tall rectangular frame for a talking-head portrait (the inside about 112 x 128 at final size), thick steel border, orange corner brackets, empty dark centre.
- Row 5, columns 1-4 - name_plate: a small angled name tab that sits on the box's top-left corner, orange fill with a dark inner line, empty (the game writes the name).
- Row 5, columns 6-9 - name_plate_enemy: the same tab in Archon cyan.
- Row 5, column 11 - advance_1, column 12 - advance_2, column 13 - advance_3: a small down-pointing "next" arrow in orange, three frames bobbing down one pixel each.
- Rows 6-8, columns 1-12 - comms_box (9-SLICE): a radio / comms version of the dialogue box: the same shape but with a green-black CRT interior, faint horizontal scanlines and a small signal-strength icon in the top-right corner.
- Row 6, columns 14-16 - choice_box (9-SLICE): a small option box for a dialogue choice, unlit. Row 7, columns 14-16 - choice_box_lit: the same with orange edges.
- Row 9, columns 1-4 - shout_burst (9-SLICE): a jagged spiky speech-burst border for shouted lines, white-hot orange edge, dark interior.
All other cells stay empty (transparent).
```

## 6. Boss bar: `ui_boss.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). The bar sits
bottom-centre in boss fights and is 300 px wide.

```text
EXACT LAYOUT: an invisible grid of 16 columns by 9 rows of square cells. Pieces:
- Row 1, columns 1-9 - boss_frame: a long, thin, ornate boss health bar frame with a heavy riveted end-cap on each side and a small red warning light on the left cap, EMPTY dark trough inside (the trough is 50 times longer than it is tall).
- Row 2, columns 1-9 - boss_fill: the fill strip that fits that trough exactly: deep health red (#e5404d) with a 1-pixel pink-white highlight on top and evenly spaced segment notches.
- Row 3, columns 1-9 - boss_trail: the same strip in pale cream-white (the "recent damage" trail).
- Rows 1-2, columns 11-12 - boss_emblem: a square Archon Syndicate emblem badge: a stylised cyan hexagon with a vertical slash through it, on a dark steel plate.
- Row 1, columns 14-16 - phase_pip_on: a small diamond pip lit red. Row 2, columns 14-16 - phase_pip_off: the same pip dark.
- Rows 5-7, columns 1-16 - boss_card: a wide boss intro name-card banner: a long dark steel plate with diagonal hazard stripes in red and black at both ends and an empty dark centre for the boss name.
- Rows 8-9, columns 1-6 - warning_strip (9-SLICE): a horizontal red-and-black hazard stripe strip with steel edges.
All other cells stay empty (transparent).
```

## 7. Shop and save: `ui_shop_save.png`

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). The shop reuses the
menu panel; this sheet adds what is special to buying and saving.

```text
EXACT LAYOUT: an invisible grid of 16 columns by 9 rows of square cells. Pieces:
- Row 1, columns 1-3 - tab_buy_on: a tab plate reading exactly "BUY", lit orange. Row 1, columns 4-6 - tab_buy_off: the same, unlit grey.
- Row 1, columns 8-10 - tab_sell_on: a tab plate reading exactly "SELL", lit orange. Row 1, columns 11-13 - tab_sell_off: the same, unlit grey.
- Row 2, columns 1-3 - price_tag: a small angled price tag plate with a hole punched at the left end, empty for a number.
- Row 2, columns 5-8 - sold_out: a tilted red rubber-stamp mark reading exactly "SOLD OUT".
- Rows 2-3, columns 10-11 - credit_big: a larger version of a hexagonal brass-and-steel credit chip with a glowing orange slot.
- Rows 3-4, columns 1-8 - wallet_plate: a small plate for the player's credits total, a credit chip icon on the left and an empty dark window for the number.
- Rows 5-7, columns 1-8 - save_card (9-SLICE): a save-slot card, dark interior, steel border, a small orange slot number badge in the top-left corner (empty), thin divider line across the middle.
- Rows 5-6, columns 10-16 - saved_banner: a small notice plate reading exactly "PROGRESS SAVED" with a check mark on the left.
- Row 8, columns 1-4 - save_spin: a small save-in-progress icon, a beacon-lamp shape with a rotating orange light, 4 frames in a row (one per cell), the light sweeping a quarter turn each frame.
- Rows 7-9, columns 10-16 - save_terminal: a street save point for the game world, drawn in the same pixel style at sprite scale: a battered roadside beacon terminal box on a short post, a cracked screen glowing orange, cables running into the ground, 4 frames left to right in this block (screen glow pulsing: dim, half, bright, half), each frame the same size and position.
All other cells stay empty (transparent).
```

## 8. Item and slot icons: `ui_icons.png`

4:3. Grid 8 x 6. Final 256 x 192 (cells of 32 px, icons 24 x 24). Used in
the quick-use slot, the equip list, the shop and pickup toasts.

```text
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 square item icons (48 icons), each a single object, centred, filling about three quarters of its cell, drawn at a slight top-down three-quarter angle with a 1-pixel dark outline and the light from the top-left. Small, bold and readable.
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
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 square item icons (48 icons), each a single object, centred, filling about three quarters of its cell, drawn at a slight top-down three-quarter angle with a 1-pixel dark outline and the light from the top-left. Small, bold and readable, in the exact style of the attached icon sheet. No text on any icon.
Row 1 (weapons): 1 slim katana with pressure vents along the blade and a jade-green edge, 2 katana with a hot red glowing edge and a filed-off mark, 3 short sword made from a railway points lever with a green edge, 4 polished display katana with a pale ice-white blade, 5 plain matte grey-blue katana with no shine, 6 broad heavy blade cut from a ship's keel with a teal edge, 7 long rusty railway spike ground into a sword with an orange edge, 8 copper coil loop with violet sparks.
Row 2 (coats and gloves): 1 grey patched hooded cloak, 2 heavy black velvet cloak, 3 navy wool railway coat with brass buttons, 4 spotless white doctor's coat with a cyan lining, 5 brown waxed canvas coat with a steel hook, 6 cream robe with wool patches, 7 scorched hand wraps glowing orange at the knuckles, 8 thick brown leather furnace gloves.
Row 3 (head): 1 retro arcade visor with a pink lens, 2 dark blue oilskin hood, 3 navy conductor's cap with a brass badge, 4 round courier goggles with a leather strap, 5 big headphones taped at the hinge, 6 half of a mirrored glass face mask, 7 red lacquer warrior mask with a crack, 8 cracked amber visor.
Row 4 (accessories): 1 round amber searchlight lens in a steel ring, 2 shrine charm wrapped in grey silk, 3 small cedar wood name tag on a string, 4 small electronic breaker with a red switch, 5 pair of worn rope-handling gloves, 6 gold leaf-shaped pin, 7 square brass boat lantern, 8 smooth piece of sea-green glass.
Row 5 (accessories): 1 bright pink guitar pick, 2 round grey stone worn flat on one side, 3 wooden token with a painted egg, 4 steel soup ladle, 5 tiny glowing paper lantern, 6 braided plum-purple cord, 7 blue canvas shoulder strap with a buckle, 8 folded paper star chart with three bright stars.
Row 6 (whistle, scarf, materials, key items): 1 brass whistle on a chain, 2 knitted pink scarf, 3 jagged pane of cyan glass with a faint hexagon pattern, 4 spool of shining violet thread, 5 folded bar of grey layered steel, 6 cracked round machine core glowing orange, 7 small glowing ember in a brass cage, 8 small cloth pouch tied with string.
```

## 9. Button prompts: `ui_glyphs.png`

4:3. Grid 8 x 6. Final 192 x 144 (cells of 24 px, glyphs about 18 x 18).
Generic gamepad buttons drawn by letter and position, plus keyboard keys.

```text
EXACT LAYOUT: 6 HORIZONTAL ROWS of 8 small button-prompt icons (48 cells), each centred in its cell, flat front view, chunky pixel style, dark steel bodies with a 1-pixel light top edge, bold readable labels in white. Generic controller buttons, no brand logos.
Row 1 (face buttons, round): 1 A (green letter), 2 B (red letter), 3 X (blue letter), 4 Y (yellow letter), 5 bottom face button with no letter (the bottom dot of a 4-dot diamond lit white), 6 right face button the same way, 7 left face button the same way, 8 top face button the same way.
Row 2 (shoulders and triggers, rounded rectangles, wider): 1 LB, 2 RB, 3 LT, 4 RT, 5 Start (a small pill with three horizontal lines), 6 Back (a small pill with two overlapping squares), 7 L3 (left stick pressed: a circle with an L and a small down-arrow), 8 R3 (the same with an R).
Row 3 (sticks and d-pad): 1 left stick (a circle with L), 2 right stick (a circle with R), 3 left stick left-right (circle with L and arrows left and right), 4 left stick up-down, 5 d-pad (plus shape, no direction lit), 6 d-pad up lit, 7 d-pad down lit, 8 d-pad left-right lit.
Row 4 (keyboard keys, square keycaps with a dark front and a lighter top face): 1 blank keycap (no letter, the game prints the letter), 2 blank keycap pressed (one pixel lower, darker), 3 arrow up key, 4 arrow down key, 5 arrow left key, 6 arrow right key, 7 key reading "ESC", 8 key reading "TAB".
Row 5 (wide keys, each spanning 2 cells): columns 1-2 a wide blank keycap, columns 3-4 a key reading "SHIFT", columns 5-6 a key reading "ENTER", columns 7-8 a long key reading "SPACE".
Row 6 (mouse and misc): 1 mouse with left button lit, 2 mouse with right button lit, 3 mouse wheel, 4 a "hold" ring (a circular progress ring around nothing), 5-8 empty.
```

## 10. Damage numbers: `ui_numbers.png`

21:9. Grid 12 x 5. Final 192 x 80 (cells of 16 px, digits about 10 x 12).
Every row is the same characters in the same order, so each row imports
straight into Godot as an **image font** (Import dock > Font Data (Image
Font), columns 12, rows 1, characters `0123456789+-`).

```text
EXACT LAYOUT: 5 HORIZONTAL ROWS of 12 characters each, in this exact order left to right: 0 1 2 3 4 5 6 7 8 9 + -. Every character exactly centred in its cell, all the same height on a shared baseline, bold chunky arcade-style pixel digits with a thick 1-pixel near-black outline, slightly italic forward lean, no background plate.
Row 1 - normal hit: white digits with a pale grey bottom half.
Row 2 - critical hit: bigger, bolder digits (filling the cell) in hot orange with a yellow top half.
Row 3 - damage to the hero: red digits with a dark red bottom half.
Row 4 - healing: green digits with a pale green top half.
Row 5 - guarded / chip damage: small grey-blue digits with a cyan outline.
```

## 11. Banners: `ui_banners.png`

16:9. Grid 2 x 4. Final 320 x 180 (cells 160 x 45). Big words that pop up
over play.

```text
EXACT LAYOUT: 4 HORIZONTAL ROWS of 2 word banners (8 banners). Each banner is bold blocky pixel capital lettering with a thick dark outline and a hard pixel glow, centred in its cell, slight forward slant, no background plate unless stated. Spell every word EXACTLY as written.
Row 1: 1 "LEVEL UP" in gold with white-hot cores, 2 "WARNING" in red on a short black-and-red hazard-stripe plate.
Row 2: 1 "PARRY!" in white with an orange edge, 2 "GUARD BREAK" in cyan cracking apart.
Row 3: 1 "SUPER READY" in amber-orange neon with tiny ember sparks, 2 "HERO DOWN" in desaturated red.
Row 4: 1 "WARD CLEAR" in amber-orange on a thin steel plate, 2 "MISSION FAILED" in grey-red on a thin steel plate.
```

If a word comes out misspelled, regenerate it alone: `exactly the words
LEVEL UP, spelled L-E-V-E-L U-P`.

---

## Where each sheet ends up

| Sheet | Replaces | Code that will use it |
|---|---|---|
| `ui_hud.png` + `portraits_hud.png` | plain bars, coloured square for the quick item, "TAB switch" text | `scripts/ui/hud.gd` |
| `ui_menu.png` + `ui_icons.png` | flat panels, tinted slot icons for items without art | `scripts/ui/equip_menu.gd`, `scripts/ui/menu/`, options and title menu in `title_screen.gd` |
| `ui_dialogue.png` + `portraits_<hero>.png` | the one line under the boss bar (`bar.say`) | a new dialogue box scene |
| `ui_boss.png` | plain red bar and default-font name | `scripts/ui/boss_bar.gd` |
| `ui_shop_save.png` | nothing yet (shop and save points are planned) | new shop and save screens |
| `ui_glyphs.png` | text like "E use  C next" | HUD hints, menus, tutorial prompts |
| `ui_numbers.png` | default font numbers | `scripts/ui/damage_number.gd` |
| `ui_banners.png` | the toast line | `hud.gd` toasts, level-up, boss warning |

Bindings the glyphs need to cover today (from `project.godot`): jump A /
Space, light attack X / J, heavy attack Y / L, dodge B / O, guard LB / U,
switch hero RB / Tab, dash RT / Shift, super LT / H, use item R3 / E, next
item L3 / C, pause Start / Esc, reset room Back / R.
