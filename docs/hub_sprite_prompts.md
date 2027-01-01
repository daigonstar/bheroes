# Bunker hub: sprite and texture prompts (Nano Banana 3)

Everything 2D the first hub needs: `scenes/hub/safehouse.tscn`, the crew's underground bunker below Cinder-Ward, with Subaru's noodle shop inside it. The rooms and furniture are already 3D models. These sheets put your art **on** them (1 and 2), **in front** of them (3), and **people** in them (4 to 12). The last two are for the city map screen (13 and 14).

The game runs without any of them: plain shapes on the city map, and Renji borrows a pose from the fighting sheets.

## What to make, in order

| # | Sheet | What it is | Save as | Then run |
|---|---|---|---|---|
| 1 | `hub_surfaces` | 11 tiling textures | `art_source/hub/hub_surfaces.png` | `python3 tools/slice_hub.py` |
| 2 | `hub_panels` | 18 pictures on the furniture | `art_source/hub/hub_panels.png` | `python3 tools/slice_hub.py` |
| 3 | `hub_props` | 18 loose 2D props | `art_source/hub/hub_props.png` | `python3 tools/slice_hub.py` |
| 4 | `subaru` | Subaru, who runs the noodle shop, 68 px, 34 frames (the counter; sells supplies) | `art_source/npcs/subaru/subaru.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/subaru/manifest.json` |
| 5 | `sakura_hub` | Sakura at home, 68 px, 34 frames (the sofa, whenever someone else leads) | `art_source/npcs/sakura_hub/sakura_hub.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/sakura_hub/manifest.json` |
| 6 | `renji_hub` | Renji at home, 72 px, 30 frames (under the loft, whenever someone else leads) | `art_source/npcs/renji_hub/renji_hub.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/renji_hub/manifest.json` |
| 7 | `old_regular` | Old regular, 60 px, 24 frames (a bar stool) | `art_source/npcs/old_regular/old_regular.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/old_regular/manifest.json` |
| 8 | `courier` | Night courier, 64 px, 24 frames (the lift landing) | `art_source/npcs/courier/courier.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/courier/manifest.json` |
| 9 | `stray_cat` | Stray cat, 21 px to the tip of the tail, 30 frames (anywhere; it's a cat) | `art_source/npcs/stray_cat/stray_cat.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/stray_cat/manifest.json` |
| 10 | `kuro_hub` | Kuro at home, 70 px, 24 frames (joins after Episode 2) | `art_source/npcs/kuro_hub/kuro_hub.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/kuro_hub/manifest.json` |
| 11 | `volt_hub` | Volt at home, 68 px, 26 frames (joins after Episode 2) | `art_source/npcs/volt_hub/volt_hub.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/volt_hub/manifest.json` |
| 12 | `lantern` | Lantern, masked, 72 px, 32 frames (beside the map table) | `art_source/npcs/lantern/lantern.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/lantern/manifest.json` |

| 13 | `map_icons` | 5 markers for the city map | `art_source/hub/map_icons.png` | `python3 tools/slice_hub.py` |
| 14 | `map_wards` | 12 small ward pictures for the city map | `art_source/hub/map_wards.png` | `python3 tools/slice_hub.py` |
| 15 | `hub_rooms` | 4 pictures for the barracks, washroom and hidden room | `art_source/hub/hub_rooms.png` | `python3 tools/slice_hub.py` |
| 16 | `hub_props_2` | 14 loose props for those rooms | `art_source/hub/hub_props_2.png` | `python3 tools/slice_hub.py` |
| 17 | `hub_stations_1` | 9 ground-floor bunker stations (workbench, map table, terminal, etc.) | `art_source/hub/hub_stations_1.png` | `python3 tools/slice_hub.py hub_stations_1` |
| 18 | `hub_stations_2` | 8 first-floor & wall bunker stations (jukebox, bunks, tub, etc.) | `art_source/hub/hub_stations_2.png` | `python3 tools/slice_hub.py hub_stations_2` |

**Done and in the game (23 December 2026):** 1 to 5, 7 to 9, 12, 15 and 16. Next most visible: 6, `renji_hub`, Renji at home. 10 and 11 can wait until Kuro and Volt join the crew.

## How to run them

1. Attach the reference images listed above each prompt, then paste the whole prompt. Each one is complete, with no separate style block to add.
2. Save the PNG with the name in the table, then run the command beside it from the project folder.
3. Open Godot once so it imports the new files, and press F6 in the hub scene. Textures and people appear by themselves. Props go in by hand: give each one to a node under **Props** ([guide](dev/hub.md)).
4. If one row or piece comes out wrong, ask for just that one again with the good sheet attached.

**Keep out of these pictures** (Season 1 spoilers): Lantern's face or bare hands, anyone called Voss, and any sign of what happens to Ignis or Chrono later. Until Episode 7, Lantern is always hooded, masked and gloved.

---

## 1. `hub_surfaces`: tiling textures

Attach: `art_source/tilesets/cinder_ward/` street sheet (for pixel size and mood).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art texture sheet of seamless tiling materials for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 3 ROWS of equal SQUARE swatches, 4 + 4 + 3 (11 in total), left to right, with a wide empty transparent gap between all swatches:
Row 1: 1 old poured bunker concrete, grey-green, two tall panels with thin form lines, small round form holes and a few rust runs; 2 dark layered bedrock cut through sideways, broken brown-grey strata, a few lighter stones; 3 worn steel tread plate with a small raised diamond pattern, scuffed shiny in places; 4 brushed steel sheet with faint horizontal scratches and sparse rivets.
Row 2: 1 warm worn timber boards running left to right, staggered joints, a few nail heads, one darker board; 2 dark stained wall panelling, narrow upright boards, scuffed; 3 woven straw tatami mat, fine even weave, slightly faded, no border; 4 small square glazed kitchen tiles, pale green-grey, dark grout, a few chipped.
Row 3: 1 worn crimson rug with a simple repeating geometric border-free pattern in ochre and navy; 2 patched indigo quilt, small squares with sashiko-style white stitching; 3 cracked oxblood sofa leather, subtle creases.

RULES:
- Fully transparent alpha background around the swatches.
- Every swatch is a perfect square filled edge to edge with ONE material, seen flat from straight ahead, no perspective.
- Every swatch tiles seamlessly: its left edge continues into its right edge and its top into its bottom.
- Even lighting: no shadows, highlights, vignettes or gradients across a swatch (the game lights them).
- Chunky, crisp pixel art, about 40 x 40 large pixels per swatch, same pixel size on all of them. No blur.
- Mid-tone, slightly desaturated colours. No text, numbers, labels, borders or frames.
```

Names the slicer gives them, in reading order: `bunker_wall`, `rock`, `floor_plate`, `steel`, `planks`, `planks_dark`, `tatami`, `wall_tiles`, `rug`, `quilt`, `leather`.

## 2. `hub_panels`: pictures on the furniture

Attach: `art_source/tilesets/cinder_ward/` street sheet.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sheet of flat front-view panels, signs and screens for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 4 HORIZONTAL ROWS (18 separate pieces), left to right, with a wide empty transparent gap between all pieces. Keep each piece's width : height ratio as given:
Row 1 (3 pieces): 1 (2.5 : 1) a noodle shop's split door curtain in four indigo strips, one white ring crest on each strip; 2 (10 : 3) a row of nine narrow hanging paper menu strips on a dark rail, brush marks that suggest writing but aren't real letters; 3 (14 : 9) a cork board covered edge to edge: a dark city street map in the middle, pinned photos of buildings, paper notes, red string linking pins.
Row 2 (5 pieces): 1 (15 : 13) the inside of a kitchen shelf, three rows of sake bottles, jars and cups; 2 (15 : 13) the inside of a bookcase, three rows of battered books, tapes and a small plant; 3 (3 : 2) five small instant photos stuck up at angles: a street, a bowl of noodles, a rooftop, a cat, a sunset. No faces; 4 (7 : 10) a torn underground fight-night poster, two bold silhouettes facing off, red and yellow; 5 (7 : 10) a synth-band poster, one big neon-pink ring on purple, abstract.
Row 3 (4 pieces): 1 (14 : 9) an old monitor picture: amber wireframe street map with one blinking dot; 2 (14 : 9) an old monitor picture: a simple amber lantern emblem centred on black, one waveform line below. Emblem only, no face, no person; 3 (14 : 9) an old monitor picture: rows of green terminal marks that suggest text, not real letters; 4 (14 : 9) an old monitor picture: grey static with a faint rolling band.
Row 4 (6 pieces): 1 (10 : 21) the inside of a tall narrow shop shelf, five rows of cup noodles and coloured snack packs; 2 (1 : 2) a sliding paper door, dark timber grid over warm cream paper, one patched pane; 3 (9 : 26) a hanging scroll, cream paper on a dark red mount, one bold brush stroke of a flame; 4 (9 : 14) the front of a retro jukebox, arched top, chrome grille, yellow, pink and cyan light tubes; 5 (5 : 9) the front of a drinks machine, teal, three rows of bright cans behind glass, coin slot; 6 (4 : 9) the front of a home-made server rack, mismatched black units, small green and amber lights, tangled patch leads.

RULES:
- Fully transparent alpha background around the pieces.
- Every piece is one flat, solid, upright rectangle seen from straight ahead: no perspective, no side faces, no shadow behind it. The noren, menu strips and photos may have gaps, but keep their parts close together.
- Chunky, crisp pixel art, one pixel size across the sheet, hard edges, no glow or blur.
- Lived-in and slightly grimy. No readable words, letters, numbers, logos, faces or labels.
```

Names, in reading order: `noren`, `menu_board`, `mission_wall`, `shelf_bottles`, `shelf_books`, `photo_wall`, `poster_fight`, `poster_band`, `screen_map`, `screen_comms`, `screen_text`, `screen_static`, `shelf_noodles`, `shoji`, `scroll`, `jukebox_face`, `vending_face`, `server_face`.

## 3. `hub_props`: loose 2D props

These sit in front of the 3D rooms, by the hero or closer to the camera. The last row is for the very front, so it's almost black.

Attach: `art_source/tilesets/cinder_ward/` street sheet.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art prop sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 4 HORIZONTAL ROWS (18 separate props), left to right, resting on one baseline per row:
Row 1 (5 props): 1 a neat stack of three red noodle bowls; 2 a small tray with soy bottle, chilli jar and chopsticks; 3 a short rail with four ladles and a strainer hanging from it; 4 two stacked bamboo steamer baskets; 5 a chipped ceramic beckoning cat.
Row 2 (5 props): 1 a flat square indigo floor cushion; 2 a small leaning pile of empty takeout boxes; 3 a pair of muddy black boots, one fallen over; 4 a dented metal bin holding three wet umbrellas; 5 an open grey equipment case with cables spilling out.
Row 3 (5 props): 1 a stubborn leafy plant in a paint tin; 2 a trailing plant in a hanging tin, seen from the front with its cord; 3 a crooked standing lamp with a warm paper shade; 4 a taped-up heavy bag on a short chain; 5 a loose coil of thick black cable.
Row 4 (3 props): 1 a long horizontal run of near-black pipes and valves, about 4 times wider than tall, almost a silhouette; 2 a near-black stack of crates and sacks, almost a silhouette, dim warm edge light; 3 a long near-black steel girder with a loop of cable hanging off it, about 5 times wider than tall, almost a silhouette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Seen from the side at eye level, like a side-scrolling game, no perspective from above.
- Every prop is one connected piece. No people, no text, numbers, labels, floors or ground shadows.
```

Names and heights in game pixels, in reading order: `counter_bowls` (14), `sauce_caddy` (13), `hanging_ladles` (26), `steam_basket` (15), `lucky_cat` (18), `floor_cushion` (13), `takeout_boxes` (15), `boots_pair` (13), `umbrella_stand` (36), `ammo_case` (20), `potted_plant` (34), `hanging_plant` (40), `floor_lamp` (60), `punch_bag` (60), `cable_coil` (11), `foreground_pipes` (40), `foreground_crates` (56), `foreground_beam` (30).

---

## 4. `subaru`: Subaru, who runs the noodle shop

They stand behind the counter, so the game hides them below the waist, but draw the whole body. Their lines are on `Stations/Subaru` in the scene. Their age and look here are my guess, so change the CHARACTER paragraph if you see them differently.

Attach: `art_source/heroes/renji/renji_01_locomotion.png` (for pixel size and shading only).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: Subaru, who runs the noodle shop inside an underground bunker, a sturdy, unhurried person in their sixties who has seen everything twice. Grey hair tied up under a faded indigo headband, deep laugh lines, rolled sleeves over strong forearms with old burn scars, a cream work shirt, a long dark-indigo apron with a flour handprint, a checked towel over one shoulder. No weapons, no armour, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 5 HORIZONTAL ROWS (34 sprites), left to right:
Row 1 - idle, looping (6): standing relaxed, hands resting at waist height as if on a counter, slow breathing, one blink on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - wipe, looping (8): wiping a counter at waist height with a cloth in slow circles, glancing up on frame 6.
Row 3 - cook, looping (8): lifting noodles from a pot with long chopsticks, shaking off the water, lowering them again (draw the noodles and chopsticks, not the pot).
Row 4 - talk, looping (6): talking with one hand open, a dry half-smile, a small nod.
Row 5 - serve (6): 1-2 picks up a steaming bowl with both hands, 3-4 holds it out to the right, 5-6 lets go and lowers the hands.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 5. `sakura_hub`: Sakura at home

Attach: `art_source/heroes/sakura/sakura_01_locomotion.png`, `art_source/heroes/sakura/sakura_08_field_crew.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Sakura exactly as in the attached sheets, off duty: high ponytail with a red ribbon, red haori worn loose, one amber and one blue-green eye, katana sheathed at her hip or laid across her knees, never drawn.

EXACT LAYOUT: 5 HORIZONTAL ROWS (34 sprites), left to right:
Row 1 - idle, looping (6): standing at ease, weight on one leg, blade sheathed, hair ribbon swaying. Frame 1 is a plain upright standing pose.
Row 2 - sit, looping (8): sitting back comfortably, one leg tucked, the sheathed katana across her knees, slow breathing, tapping one finger on the scabbard.
Row 3 - talk, looping (6): sitting, leaning forward and talking, one hand waving, quick grin.
Row 4 - polish, looping (8): sitting, running a cloth along the sheathed katana's hilt and scabbard.
Row 5 - laugh (6): sitting, head thrown back in a real laugh, wiping one eye on the last frame.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 6. `renji_hub`: Renji at home

Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `art_source/heroes/renji/renji_08_field_crew.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Renji exactly as in the attached sheets, off duty but not relaxed: long black coat, scarf, katana sheathed, never drawn. He keeps a little distance. Any warmth is small: a softened brow, a look away.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (6): standing with arms folded, coat hem stirring, slow breathing. Frame 1 is a plain upright standing pose with arms folded.
Row 2 - lean, looping (6): leaning back against something unseen (do not draw it), one boot crossed over the other, eyes lowered.
Row 3 - sit, looping (6): sitting forward, elbows on knees, hands clasped, slow breathing.
Row 4 - talk, looping (4): arms folded, a glance up and a few quiet words.
Row 5 - eat, looping (8): sitting upright eating noodles from a bowl with chopsticks, one small pause on frame 6.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 7. `old_regular`: Old regular

Attach: your finished `subaru.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: a bent, wiry old dock worker in a patched olive raincoat and flat cap, white stubble, one simple dull-steel prosthetic hand, a tin mug. Kind eyes. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a different person.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - idle, looping (4): standing hunched, mug in hand, slow breathing. Frame 1 is a plain standing pose.
Row 2 - sit, looping (6): sitting hunched forward as if at a bar, both hands round the mug, a slow nod.
Row 3 - drink (8): sitting, lifts the mug, drinks, sets it down at chest height, sighs.
Row 4 - talk, looping (6): sitting, half turned, telling a story with the steel hand.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 8. `courier`: Night courier

Attach: your finished `subaru.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: a lanky, cheerful young courier in a scuffed mustard rain jacket, knee pads, a cycle helmet pushed back, a big square insulated delivery backpack with orange reflective tape. No weapons. Same pixel size and shading as the attached sheet, but a different person.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - idle, looping (6): standing, bouncing lightly on the heels, thumbs in the backpack straps. Frame 1 is a plain standing pose.
Row 2 - check, looping (6): reading a small cyan wrist screen, tapping it twice.
Row 3 - talk, looping (6): talking fast, pointing back over a shoulder with a thumb.
Row 4 - wave (6): a quick two-finger salute and back to standing.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 9. `stray_cat`: Stray cat

Attach: nothing.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: a scruffy small stray cat, charcoal with one white front paw and a torn left ear, amber eyes. A real cat: no robot parts, no clothes, no glow.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (6): standing side-on, tail swaying. Frame 1 is a plain standing pose with the tail up.
Row 2 - sit, looping (6): sitting upright, tail curled round the paws, one slow blink.
Row 3 - sleep, looping (4): curled up asleep, side rising and falling.
Row 4 - walk, looping (8): an unhurried walk cycle.
Row 5 - groom, looping (6): sitting, licking the white paw and rubbing an ear.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 10. `kuro_hub`: Kuro at home

For later: add a HubNpc for him once Kuro is playable (see the guide).

Attach: `references/lodestone-beacon/server-portraits/kuro.png`, `references/lodestone-beacon/games/portraits/kuro.png`, `art_source/heroes/renji/renji_01_locomotion.png` (for pixel size).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: Kuro, the crew's shinobi, exactly as in the attached portraits: matte-black hood and face mask showing only red eyes, long crimson scarf with two trailing ends, dark layered shinobi suit, twin curved blades sheathed at the lower back, never drawn. Economical and still; the scarf moves more than he does.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - idle, looping (6): standing perfectly balanced, arms folded, only the scarf ends drifting. Frame 1 is a plain upright standing pose.
Row 2 - lean, looping (6): leaning a shoulder on something unseen (do not draw it), head bowed, one eye opening on frame 5.
Row 3 - whittle, looping (8): sitting cross-legged, sharpening a small throwing star with a whetstone.
Row 4 - talk, looping (4): a slight turn of the head and one small hand sign.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 11. `volt_hub`: Volt at home

For later, like Kuro.

Attach: `references/lodestone-beacon/server-portraits/volt.png`, `references/lodestone-beacon/games/portraits/volt.png`, `art_source/heroes/sakura/sakura_01_locomotion.png` (for pixel size).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: Volt, the crew's tech, exactly as in the attached portraits: blue bobbed hair, a tall pointed blue-and-white antenna on each side of her headset, glowing cyan visor, sleek white-and-blue armoured suit with cyan seams, thruster boots, chunky emitter gauntlets. Cool and analytical, amused by things nobody else notices. Accent colour: cyan.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - idle, looping (6): standing, one hand on hip, visor lines flickering. Frame 1 is a plain upright standing pose.
Row 2 - work, looping (8): standing at bench height, soldering something small in her hands, two tiny cyan sparks on frames 3 and 6.
Row 3 - sit, looping (6): sitting straight-backed, one leg crossed over the other, scrolling a small cyan hologram above her gauntlet.
Row 4 - talk, looping (6): explaining something with both hands, visor tilting.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 12. `lantern`: Lantern, masked

Stands by the map table from the first visit. The mask is what keeps Episode 7 a surprise, so please check that no face, hair or metal hand has slipped in. Lines are on `Stations/Lantern` in the scene.

Attach: `references/lodestone-beacon/games/portraits/lantern.png` (the design), `art_source/heroes/renji/renji_01_locomotion.png` (for pixel size and shading only).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

CHARACTER: Lantern exactly as in the attached portrait: a deep weathered grey-brown hood over a sealed steel helmet, a wide cyan-edged glass visor with a small live orange flame burning behind it, a long worn field coat with straps and buckles, dark trousers, heavy boots. BOTH hands are in plain dark gloves. The helmet and hood never come off: no face, eyes, hair or skin anywhere. Slim, upright, tired, precise. No weapons.

EXACT LAYOUT: 5 HORIZONTAL ROWS (32 sprites), left to right:
Row 1 - idle, looping (6): standing, hands behind the back, coat hem stirring, the flame in the visor flickering. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): speaking, one gloved hand open and turning, the flame jumping a little higher on frames 2 and 5.
Row 3 - table, looping (8): leaning slightly forward, one hand sliding through the air at waist height as if moving a map (draw no map and no table).
Row 4 - listen, looping (6): two fingers against the side of the helmet, head tilted, listening to a radio call, the flame burning low.
Row 5 - point (6): 1-3 raises one arm and points to the right, 4-5 holds it, 6 lowers it.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D). A sitting character is drawn sitting on nothing, with both feet on the baseline.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 13. `map_icons`: markers for the city map

> The newest version of this prompt is in [environment_art_prompts.md](environment_art_prompts.md). Use that one.

They sit on a glowing 3D model of the city, so they have to read at a glance and very small.

Attach: `art_source/ui/` icons sheet (for style).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art icon sheet for the city map of a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: ONE HORIZONTAL ROW of 5 separate icons, left to right, evenly spaced, seen flat from the front:
1 a small dull slate-blue diamond with a dark centre: a dead signal; 2 a red diamond with a small angular radio mast inside: an enemy relay; 3 a gold diamond with a small lantern inside: our relay; 4 a small amber house shape with a downward arrow under it: home; 5 a square selection frame made of four separate-looking white corner brackets joined by a very thin line, empty in the middle, about twice as tall as icon 2.

RULES:
- Fully transparent alpha background, and a transparent middle in icon 5.
- Very chunky pixels, as if each icon were only 11 to 31 pixels tall, with a near-black outline round each one. Hard edges only: no glow, blur or shadow.
- Generous empty space between the icons. No text, letters or numbers.
```

Names and heights in game pixels: `marker_dark` (11), `marker_open` (17), `marker_ours` (17), `marker_home` (13), `cursor` (31).

## 14. `map_wards`: a picture of each ward

> The newest version of this prompt is in [environment_art_prompts.md](environment_art_prompts.md). Use that one.

Shown at the bottom of the map when a ward is picked. Only places in the game appear, so the later ones stay hidden until their stage is built.

Attach: `art_source/tilesets/cinder_ward/` street sheet (for pixel size and mood).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sheet of small location pictures for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 3 ROWS of equal 16:9 pictures, 4 + 4 + 3 (11 in total), left to right, with a wide empty transparent gap between all pictures:
Row 1: 1 a narrow rainy street of noodle shops and red neon at night; 2 stacked rooftops climbing to a rusted relay tower, cherry petals in the wind; 3 a dockside with two tall cranes, stacked containers and black water; 4 a sword foundry, furnace glow through tall windows, four chimneys.
Row 2: 1 a wide empty avenue with a perfectly round piece missing from the middle, violet light at its edge; 2 a raised monorail track curving between towers in the rain, one train; 3 a ruined mountain temple with a broken pagoda, ash drifting like snow; 4 one enormous black tower above the whole city, a thin red light at its tip.
Row 3: 1 a flooded underground metro station with arches like a cathedral, pale lights under the water; 2 a long brick aqueduct tunnel with violet and cyan pipes; 3 one huge round steel vault door in a dark concrete hall.

RULES:
- Fully transparent alpha background around the pictures.
- Every picture is one solid, upright 16:9 rectangle filled edge to edge, no frame or border.
- Bold, simple shapes and strong light: each picture is shrunk to 96 x 54 pixels, so nothing small will survive.
- Chunky, crisp pixel art, one pixel size across the sheet, no blur.
- Places only: no people, faces, text, letters, numbers or logos.
```

Names: `ward_cinder_ward`, `ward_ward7`, `ward_dock19`, `ward_foundry`, `ward_ward3`, `ward_monorail`, `ward_temple`, `ward_archon_spire`, `ward_flooded_metro`, `ward_aqueduct`, `ward_old_vault`.

## 15. `hub_rooms`: pictures for the barracks and washroom

These go on the 3D walls, like sheet 2.

Attach: your finished `hub_panels.png` if you have it, otherwise the `art_source/tilesets/cinder_ward/` street sheet.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sheet of flat front-view panels for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 2 HORIZONTAL ROWS of 2 separate pieces, left to right, with a wide empty transparent gap between all pieces. Keep each piece's width : height ratio as given:
Row 1: 1 (12 : 5) an old public bathhouse mural painted across square wall tiles: a blue snow-capped mountain over a calm bay, one small orange sun, dark green pines at the left edge, four tiles missing and showing bare cement; 2 (15 : 11) a dark green chalk duty board in a timber frame, six rows of chalk marks that suggest names but aren't real letters, small coloured ticks in columns, five of the six rows neatly struck through in red.
Row 2: 1 (8 : 5) a dark timber board, solid edge to edge, with twelve small instant photos pinned on it in two rows of six, each a simple dark head-and-shoulders silhouette against a different faded colour, no facial features; 2 (1 : 2) a hanging shower curtain, pale grey-green with vertical folds, a sparse pattern of small faded red flowers, brass rings along the top, a darker damp hem.

RULES:
- Fully transparent alpha background around the pieces.
- Every piece is one flat, solid, upright rectangle seen from straight ahead: no perspective, no side faces, no shadow behind it.
- Chunky, crisp pixel art, one pixel size across the sheet, hard edges, no glow or blur.
- Lived-in and slightly grimy. No readable words, letters, numbers, logos, faces or labels.
```

Names, in reading order: `bath_mural`, `rota_board`, `runner_photos`, `shower_curtain`.

## 16. `hub_props_2`: loose props for the new rooms

Like sheet 3: give each one to a node under `Props`. The last one is for the very front, so it's almost black.

Attach: your finished `hub_props.png` if you have it, otherwise the `art_source/tilesets/cinder_ward/` street sheet.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art prop sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 3 HORIZONTAL ROWS (14 separate props), left to right, resting on one baseline per row:
Row 1 (5 props): 1 a low wooden bathhouse stool; 2 a cedar bath bucket with one brass band and a cloth over the rim; 3 a neat pile of three folded towels, cream, crimson and navy; 4 a small yellow rubber duck with one chipped eye; 5 a pair of worn straw slippers.
Row 2 (5 props): 1 a wicker laundry basket overflowing with dark clothes; 2 a stuffed canvas kit bag with a rolled blanket strapped on top; 3 a battered acoustic guitar standing upright, one string missing, a strip of orange tape on the body; 4 a scatter of playing cards and two tin mugs, wide and flat; 5 a small dented tin radio with a bent aerial.
Row 3 (4 props): 1 a string mop standing in a steel pail; 2 a red metal fire bucket full of sand; 3 three stubby candles burning in glass jars, close together, small hard-edged flames; 4 the end of a steel bunk bed with a coat hung over it, near-black, almost a silhouette, dim warm edge light.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm browns, tarnished brass, faded reds and near-black, with small touches of neon orange or cyan.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Seen from the side at eye level, like a side-scrolling game, no perspective from above.
- Every prop is one connected piece. No people, no text, numbers, labels, floors or ground shadows.
```

Names and heights in game pixels, in reading order: `bath_stool` (14), `bath_bucket` (12), `towel_pile` (12), `rubber_duck` (7), `slippers_pair` (7), `laundry_basket` (20), `kit_bag` (24), `guitar` (42), `card_game` (9), `tin_radio` (14), `mop_and_pail` (52), `fire_bucket` (18), `candle_jars` (11), `foreground_bunk` (60).

## 17. `hub_stations_1`: ground-floor bunker stations

Interactive stations for the lift landing, noodle shop and Operations, drawn as 2D sprites so the 3D set stays strictly the stage.

Attach: your finished `hub_props.png` (for pixel size, shading and palette).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet of interactive bunker stations for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 3 HORIZONTAL ROWS of 3 separate stations (9 in total), left to right, resting on one baseline per row:
Row 1 (3 stations): 1 a heavy weapon-upgrade workbench with a worn timber worktop over steel drawers, a clamped vice, a slim glowing cyan calibration pad on the bench, a dark steel pegboard behind it holding a mounted katana and tools, and a warm overhead strip lamp; 2 a round steel holographic city-map table on a heavy pedestal, glowing amber wireframe miniature skyline with one tall spire rising above its rim and tiny amber/cyan rim buttons; 3 a Beacon save terminal: a dark steel pedestal with a small slanted cyan console screen and two curved steel arms cradling a bright floating cyan crystal.
Row 2 (3 stations): 1 Lantern's communications desk: a scarred timber desk on steel legs stacked with three mismatched boxy CRT monitors (one showing a green waveform, one amber lines, one dim cyan map), a squat radio receiver with dials and thin bent antennae, and a battered keyboard; 2 a dented vintage red drinks vending machine with three rows of brightly lit cans behind glass, a worn coin slot and a dark dispense tray; 3 an industrial freight-lift cage gate: heavy dark steel posts, vertical iron lattice bars, a bright cyan strip sign across the top beam, and a small amber call switch on the right post.
Row 3 (3 stations): 1 a heavy sealed steel bulkhead vault hatch set in a square iron frame, large spoked circular locking wheel in the centre, faded amber-and-black hazard markings along the bottom edge; 2 a wide timber-framed cork case wall with two green-shaded clip lamps on top, a dark ward map in the middle linked by red string and pins, and four pinned paper notes around it; 3 a smaller timber-framed cork courier noticeboard with one green clip lamp on top, five pinned contract slips linked by red thread and a narrow chalk tray along the bottom.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm worn wood, tarnished brass, scuffed dark steel, faded crimson and near-black, with crisp hard-edged neon amber and cyan accents.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Seen straight-on from the front at eye level, like a side-scrolling game, no perspective from above.
- Every station is one connected piece. No people, no readable text, letters, numbers, logos, floors or ground shadows.
```

Names and heights in game pixels, in reading order: `station_workbench` (74), `station_map_table` (76), `station_save_terminal` (78), `station_comms_desk` (78), `station_drinks_machine` (86), `station_lift` (104), `station_vault_hatch` (82), `station_case_wall` (68), `station_courier_board` (62).

## 18. `hub_stations_2`: first-floor & wall bunker stations

Interactive stations for the lounge, barracks, washroom, hidden runners' room and wall lore spots.

Attach: your finished `hub_props.png` or `hub_stations_1.png` (for pixel size, shading and palette).

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet of interactive bunker stations for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

EXACT LAYOUT: 2 HORIZONTAL ROWS of 4 separate stations (8 in total), left to right, resting on one baseline per row:
Row 1 (4 stations): 1 a retro-cyber arched jukebox with dark wood cabinet, violet and amber light tubes around the arch, a small vinyl window, coloured track buttons and a brass speaker grille; 2 a two-tier steel bunker bunk bed with a narrow side ladder, rumpled cream mattresses and pillows, a faded crimson blanket on top and a navy blanket on the bottom; 3 a wide round cedar-wood Japanese soak tub bound with two tarnished brass hoops, calm cyan-tinted steaming bathwater visible at the rim; 4 a small dojo keepsake shrine: a narrow hanging cream scroll with a single dark ink brush stroke above a timber wall shelf holding a cracked wooden practice sword and a tiny brass incense bowl with one amber ember.
Row 2 (4 stations): 1 a wide timber-framed architectural blueprint of bunker rooms in white lines on dark Prussian blue paper; 2 a wooden clipboard duty rota with a steel clip at the top and neat horizontal rows of tiny red and dark marks suggesting a schedule; 3 a dark timber memorial wall board with two rows of six tiny metal hooks, eleven of them holding gleaming polished brass pins and the last hook empty; 4 a small pinned paper notice sheet with a red thumbtack at the top and neat dark lines suggesting rules.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and lived-in: warm worn wood, tarnished brass, scuffed dark steel, faded crimson and near-black, with crisp hard-edged neon amber, cyan and violet accents.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Seen straight-on from the front at eye level, like a side-scrolling game, no perspective from above.
- Every station is one connected piece. No people, no readable text, letters, numbers, logos, floors or ground shadows.
```

Names and heights in game pixels, in reading order: `station_jukebox` (74), `station_bunk_bed` (86), `station_soak_tub` (46), `station_keepsake` (56), `station_plans` (38), `station_rota` (46), `station_runner_wall` (64), `station_washroom_rules` (32).

---

## Not in this list, on purpose

- **Lantern without the mask, the med-bay and Volt's lab** belong to the bunker's inner levels, behind the locked hatch, which open in Episode 7.
- **Ignis** at the noodle bar is sheet 5 in [ignis_sprite_prompts.md](ignis_sprite_prompts.md). **Astrella** only visits, so has no spot here.
- **Dialogue portraits, menu and shop frames** are already in `docs/ui_art_prompts.md`.

---

## 17 to 22. Company: sitting and talking

These fill the gaps left in the bunker: people who can sit but have no way of
talking while they do, and a few more things to do. Until they're painted,
people hold their pose while they speak sitting down. One picture per person, at 2K.

| # | Sheet | Who | Adds |
|---|---|---|---|
| 17 | `renji_company` | Renji | `talk_sit`, `listen_sit`, `tea` |
| 18 | `kuro_company` | Kuro | `talk_sit`, `meditate`, `tea` |
| 19 | `volt_company` | Volt | `talk_sit`, `float`, `puzzled` |
| 20 | `lantern_company` | Lantern | `sit`, `talk_sit`, `write` |
| 21 | `courier_company` | The courier | `walk`, `sit`, `talk_sit`, `pin` |
| 22 | `ignis_company` | Ignis | `idle`, `talk_stand`, `laugh_sit`, `spoon` |

Save each one as `art_source/npcs/<folder>/<sheet>.png` (the folder is named
above each prompt), add its rows to that folder's `manifest.json` like the
sheets already there, then pack it. The rows named `talk_sit` start working by
themselves. The others need adding to the person's **Routine** ([guide](dev/hub.md)).

## 17. `renji_company`: Renji, sitting and talking

Folder: `renji_hub`. Attach: `art_source/npcs/renji_hub/renji_hub.png`, `references/characters/renji.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Renji exactly as in the attached sheets, off duty: long black coat, scarf, katana sheathed at the hip, never drawn. Guarded. Any warmth is small.

EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - talk_sit, looping (6): sitting on a seat, elbows on knees, says a few quiet words, one hand turning over on frames 3 and 4, mouth moving.
Row 2 - listen_sit, looping (6): the same seat, head turned slightly to the right, listening, one slow nod on frame 4.
Row 3 - tea, plays once (8): the same seat, lifts a small cup with both hands, drinks, lowers it again. The cup is there in every frame.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 18. `kuro_company`: Kuro, sitting and talking

Folder: `kuro_hub`. Attach: `art_source/npcs/kuro_hub/kuro_hub.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Kuro exactly as in the attached sheets: matte-black hood and face mask showing only the eyes, long crimson scarf, dark layered shinobi suit, blades sheathed on the back, never drawn. Economical and still; the scarf moves more than Kuro does.

EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - talk_sit, looping (6): sitting cross-legged on the floor, head turned a little to the right, one small hand movement on frames 3 and 4.
Row 2 - meditate, looping (6): sitting cross-legged, hands resting on the knees, eyes closed, slow breathing.
Row 3 - tea, plays once (8): sitting cross-legged, lifts a small cup, turns it once, lowers it again. The mask stays on.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 19. `volt_company`: Volt, sitting and talking

Folder: `volt_hub`. Attach: `art_source/npcs/volt_hub/volt_hub.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Volt exactly as in the attached sheets: blue bobbed hair, pointed blue-and-white antennae, cyan visor, white-and-blue armoured suit with cyan seams. An android who floats instead of walking.

EXACT LAYOUT: 3 HORIZONTAL ROWS (18 sprites), left to right:
Row 1 - talk_sit, looping (6): in the same floating sitting pose as the attached sheet, without the screen, talking, one open hand explaining something.
Row 2 - float, looping (6): upright, gliding gently to the right a hand above the floor, legs together and trailing slightly, small cyan flames at the boots, arms relaxed.
Row 3 - puzzled, plays once (6): standing, tilts the head to one side, holds it, straightens up.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 20. `lantern_company`: Lantern, sitting and talking

Folder: `lantern`. Attach: `art_source/npcs/lantern/lantern.png`, `references/characters/lantern.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Lantern exactly as in the attached sheets: long worn coat, deep hood, mask with a small amber flame, gloves. The face and bare hands are never visible.

EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - sit, looping (6): sitting on a seat, tired, hands clasped between the knees, slow breathing.
Row 2 - talk_sit, looping (6): the same seat, leaning forward and talking gently, one gloved hand open.
Row 3 - write, looping (8): standing, writing in a small notebook held in one hand, looking up once on frame 6.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 21. `courier_company`: The courier, on the move

Folder: `courier`. Attach: `art_source/npcs/courier/courier.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: the courier exactly as in the attached sheet: scuffed mustard rain jacket, knee pads, cycle helmet pushed back, big square insulated delivery backpack.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - walk, looping (8): a brisk, bouncy walk to the right. A full cycle of two steps: the left leg leads in frames 1 to 4, the right leg in frames 5 to 8.
Row 2 - sit, looping (6): sitting on a stool, one heel bouncing, backpack still on.
Row 3 - talk_sit, looping (6): the same seat, telling a story fast with both hands.
Row 4 - pin, plays once (6): standing, takes a folded note from the jacket, pins it up at head height, steps back.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```

## 22. `ignis_company`: Ignis, standing around

Folder: `ignis_hub` (new). Attach: `art_source/enemies/ignis_rival/ignis_rival_05_story.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached sprite sheet.

CHARACTER: Ignis exactly as in the attached sheets: spiky orange hair, sleeveless red gi with a black belt, dark trousers, white wraps on forearms and shins, barefoot. Loud and proud, secretly kind. No fire.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - idle, looping (6): standing at ease, hands on hips, breathing.
Row 2 - talk_stand, looping (6): standing, talking loudly with big arm gestures.
Row 3 - laugh_sit, plays once (6): sitting on a seat, head back in a big laugh, slaps one knee.
Row 4 - spoon, plays once (6): standing, hides a spoon behind his back, looks left and right, innocent.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, the same ones as the attached sheet.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge. Leave at least half a sprite's height empty between rows.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and rests on one shared horizontal baseline per row.
- Smooth, small, calm movements. Each row is a continuous sequence; looping rows end one step before frame 1.
- SOLO character only: never draw a second person or a duplicate.
- Draw NO furniture: no chair, stool, counter, wall or floor (the game has those in 3D).
- No grid lines, ground shadows, text, numbers, labels or UI.
```
