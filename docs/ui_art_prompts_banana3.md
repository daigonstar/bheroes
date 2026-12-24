# Banana 3 prompts for the remaining UI sheets (transparent background)

Paste the **Style block** first, then one sheet's layout block. Attach your finished `ui_hud.png` (and `ui_menu.png`) so the style matches. Save each result in `art_source/ui/` with the file name shown. The same prompts are in `ui_art_prompts.md` with a magenta background for Banana 2.1.

## Style block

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
- Background: fully transparent alpha (0% opacity everywhere that is not a piece), no colour fill, no checkerboard drawn in, no drop shadows, no glow bleeding into the empty space.
- Layout: the pieces are placed in the areas the layout describes, each with a wide clear gap of empty transparent space all round, nothing touching another piece or the canvas edge. Between and around the pieces there is ONLY empty transparent space: no grid, no lines, no dividers, no boxes or frames around pieces, no table, no cell borders, no guides, no labels, no numbering.
- Bars, troughs, frames and panels are perfectly straight and axis-aligned with even border thickness. Shown head-on, flat, no perspective.
- Panels marked 9-SLICE have plain, uniform sides; ornaments only in the four corners.
- No text, letters or numbers unless the layout spells them out. When it does, spell it exactly, in bold blocky pixel capitals.
- Pieces only: no characters (unless asked), no backgrounds, no mock-up screens, no labels naming the pieces.
```

## ui_dialogue.png

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Matches the story caption
box in `scripts/ui/story_caption.gd`: one wide box (448 x 62) along the bottom
of the screen with a square face socket (50 x 50) inset at its left end and the
text to the right of it. The game draws the face, the name and the text.

```text
EXACT LAYOUT: a fully transparent canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide transparent gap on every side. Pieces:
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
Everything else stays empty and transparent: no lines, no boxes, no grid.
```

## ui_boss.png

16:9. Grid 16 x 9. Final 640 x 360 (cells of 40 px). Matches
`scripts/ui/boss_bar.gd` (bottom-centre, 300 px wide, a red bar with a pale
"recent damage" trail, phase notches along it and a thin poise bar under it)
and the name card in `scripts/ui/boss_card.gd`. The game writes the boss name.

```text
EXACT LAYOUT: a fully transparent canvas with the pieces below. Each piece is described with the area of the canvas it sits in (percent across from the left, percent down from the top). Pieces fill roughly their area but leave a wide transparent gap on every side. Pieces:
- [area 6-94% across, 0-11% down] boss_frame: a long, thin, ornate boss health bar frame, about 22 times longer than it is tall, a heavy riveted end-cap on each side and a small red warning light on the left cap, with an EMPTY dark trough inside.
- [area 6-94% across, 11-22% down] boss_fill: the fill strip that fits that trough exactly (same length as the trough, as thin as the trough): deep health red (#e5404d) with a 1-pixel pink-white highlight on top and evenly spaced segment notches.
- [area 6-94% across, 22-33% down] boss_trail: the same strip in pale cream-white (the recent-damage trail).
- [area 6-94% across, 33-44% down] poise_fill: a very thin strip of the same length, warm gold (#ffd14d) with a 1-pixel highlight.
- [area 6-94% across, 44-56% down] poise_flash: the same thin strip in near-white, for the moment the boss is staggered.
- [area 12-25% across, 56-78% down] boss_emblem: a square Archon Syndicate emblem badge: a stylised cyan hexagon with a vertical slash through it, on a dark steel plate.
- [area 44-50% across, 56-78% down] phase_notch: a thin vertical tick mark, pale steel with a dark edge, tall and very narrow (about 1 to 4), drawn over the bar to show where a boss phase changes.
- [area 62-100% across, 56-78% down] warning_strip (9-SLICE): a short horizontal red-and-black hazard stripe strip with steel edges.
- [area 0-100% across, 78-100% down] boss_card: a wide boss intro name-card banner, about 11 times wider than tall: a long dark steel plate with diagonal hazard stripes in red and black at both ends and an empty dark centre for the boss name.
Everything else stays empty and transparent: no lines, no boxes, no grid.
```

## ui_icons_2.png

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

## portraits_<hero>.png (one per character)

Attach that character's reference pictures. 16:9 canvas, 2 rows of 4 busts. Save as `portraits_renji.png`, `portraits_sakura.png` and so on: the slicer also writes the square face the dialogue box uses.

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

## ui_font.png (painted font, cut by tools/slice_font.py)

Paste the Style block above first and attach `ui_hud.png`. Extra lines for Banana 3: the background is transparent, as in the Style block.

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
