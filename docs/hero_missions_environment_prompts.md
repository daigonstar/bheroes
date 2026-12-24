# Hero side missions: prompts for the places

The five places of Sakura's, Kuro's and Volt's missions, in seven pictures. They're built and playable now, but every wall, floor and prop is borrowed from another ward or made of plain blocks. The people are in [hero_missions_art_prompts.md](hero_missions_art_prompts.md).

## How to run them

1. Go in the order of the list. The first four change the most on screen.
2. Use 16:9 and the biggest size on offer (4K). Attach the files named above each prompt and paste the whole block. The files are in the project files under `hero-missions/attach/`.
3. Check that nothing touches its neighbour, and that every piece on the list is there and in the right order. The order is how the game knows what each piece is.
4. Send the pictures back in the thread. Claude cuts them up, puts them on the 3D sets and rebuilds the sets.

## The list

| # | Picture | Save as |
|---|---|---|
| 1 | The Tailor's, the long hall and the high roof: furniture | `tailor_props.png` |
| 2 | The gate steps: gate, lantern and what was left behind | `gate_props.png` |
| 3 | The android works: machines and the paint room | `works_props.png` |
| 4 | Backgrounds: Kurogane House over the wall, and Ward-7 from the top | `mission_backdrops.png` |
| 5 | The Tailor's, the long hall and the high roof: walls and floors | `tailor_surfaces.png` |
| 6 | The gate steps: stone, walls and roof | `gate_surfaces.png` |
| 7 | The android works: walls and floors | `works_surfaces.png` |

# 1. The Tailor's, the long hall and the high roof: furniture

The dummies matter most: they're standing the way Kuro's family used to stand.

Save as `tailor_props.png`. Attach: `ward7_props.png`, `tailor_now.png`, `hall_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a polite old tailor's workshop hidden under a slaughterhouse, a clan's empty training hall at night, and a wet rooftop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `ward7_props.png`. Use it ONLY for style: do not copy its pictures. The attached pictures `tailor_now.png` and `hall_now.png` show the places as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 14 separate props, on a fully transparent background with wide empty space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (4): 1) a jointed wooden tailor's dummy, as tall as a grown-up, posed in a low sword stance, a line of tiny amber lights sewn down its spine and along one arm; 2) the same dummy caught in a long lunge, wearing half a dark jacket held with pins; 3) the same dummy with both forearms raised to guard its face; 4) the same dummy standing with its arms at its sides, bare, no lights, a small one, the height of a teenager.
Row 2 (5): 1) a long cutting table with cloth, big shears, chalk and a coil of glowing amber thread, waist-high, twice as wide as tall; 2) a sturdy open shelf unit stacked with rolls of cloth in dull reds, blues and greens, with a flat, strong top board that somebody could stand on, a little wider than tall and half as tall again as a grown-up; 3) a polished shop counter with a brass bell, a thick closed order book and a pin cushion; 4) a tall three-part fitting mirror in a dark frame, reflecting nothing; 5) an old iron treadle sewing machine with amber thread in the needle.
Row 3 (5): 1) a plain flat cardboard box tied with string, one blank paper label, the sort a finished suit goes home in; 2) one hanging steel rail hook with a long strand of amber lights and a blank card tag at the bottom, as long as a grown-up; 3) one tall sliding paper screen in a dark wooden grid, lit softly from behind, as tall as a doorway; 4) a wooden wall rack of practice swords, one place empty; 5) an old round steel water tank on four legs, twice as tall as a grown-up.
```

Names in the game, row 1: `form_first`, `form_second`, `form_guard`, `form_plain`; row 2: `tailor_table`, `tailor_shelf`, `tailor_counter`, `tailor_mirror`, `tailor_machine`; row 3: `tailor_box`, `tailor_strand`, `hall_shoji`, `hall_rack`, `roof_tank`.

# 2. The gate steps: gate, lantern and what was left behind

The gate is what the whole mission looks at, and the things on the steps are what's left of three years of waiting.

Save as `gate_props.png`. Attach: `ward7_props.png`, `gate_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for the long stone stair and great gate of an old, rich Japanese family house at night in the rain, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `ward7_props.png`. Use it ONLY for style: do not copy its pictures. The attached picture `gate_now.png` shows the place as it is now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 12 separate props, on a fully transparent background with wide empty space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (4): 1) a pair of tall, closed wooden gate doors, shut tight, iron bands, two heavy ring handles, twice as tall as a grown-up and a little wider than tall; 2) a carved round wooden crest with one red five-petalled plum flower, as wide as a grown-up's arm is long; 3) a big round paper lantern on a short rope, lit warm yellow, one red plum flower painted on it, as tall as a grown-up; 4) the same lantern lying on its side, dark, torn open and wet.
Row 2 (4): 1) a stone garden lantern, taller than a child, unlit, moss on the cap; 2) an old garden pine with flat clouds of dark needles, three times as tall as a grown-up; 3) a clean white company notice board on a steel post, two rows of plain grey bars where the words would be, one pale-blue square light; 4) a cluster of small candle stubs melted onto a flat stone, all burnt out.
Row 3 (4): 1) a cloth bundle tied with rope beside an old suitcase, soaked; 2) a child's yellow umbrella, open and upside down, full of rain; 3) three empty rice bowls set neatly in a row on a step; 4) a wet grey blanket folded round nothing, the shape of somebody who sat there.
```

Names in the game, row 1: `gate_doors`, `gate_crest`, `gate_lamp`, `gate_lamp_down`; row 2: `gate_lantern`, `gate_pine`, `gate_notice`, `gate_candles`; row 3: `gate_bundle`, `gate_umbrella`, `gate_bowls`, `gate_blanket`.

# 3. The android works: machines and the paint room

The two benches are the same bench: one from Volt's first year, one from now.

Save as `works_props.png`. Attach: `centre_props_sheet.png`, `works_now.png`, `paint_room_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a spotless android factory hidden under a luxury shop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people, except the one in the photograph. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `centre_props_sheet.png`. Use it ONLY for style: do not copy its pictures. The attached pictures `works_now.png` and `paint_room_now.png` show the factory and the paint room as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 15 separate props, on a fully transparent background with wide empty space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (5): 1) a low round marble display plinth with one empty elegant dress stand on it; 2) a gold shop emblem: a simple smiling mouth inside a circle, nothing else; 3) closed double doors of a goods lift, steel, a row of five small round lights above, a little taller than a grown-up; 4) an open upright packing crate with foam cut in the shape of a standing person, empty; 5) a clean steel ceiling rail section with one padded hook hanging from it.
Row 2 (5): 1) a machine press with smooth padded jaws, open, a red light, wider than tall; 2) a wire rack with a row of unfinished pale grey mechanical hands; 3) a blank pale grey android head on a small turntable stand, no eyes painted yet; 4) a records desk with three small dark screens showing plain red bars; 5) one long records drawer pulled open, a pale blue light inside and nothing else.
Row 3 (5): 1) a warm wooden workbench crowded with paint pots, brushes in a jar, a green desk lamp lit, and a mug; 2) the same bench years later, cleared, wiped and grey, the lamp off, one brush left; 3) a wall shelf of small glass jars in every shade of skin tone and blue; 4) a wide window with warm yellow daylight behind it, white frame; 5) a small framed photograph, slightly crooked, of a laughing young woman with dark blue hair and an amber jumper, seen from the chest up.
```

Names in the game, row 1: `shop_plinth`, `shop_sign`, `works_lift`, `works_crate`, `works_hook`; row 2: `works_press`, `works_hands`, `works_head`, `works_console`, `works_drawer`; row 3: `paint_bench`, `paint_bench_bare`, `paint_shelf`, `paint_window`, `paint_photo`.

# 4. Backgrounds: Kurogane House over the wall, and Ward-7 from the top

Suzu always wanted to see all of Ward-7 from the top. This is what Kuro looks at in the last scene, so it should be worth it.

Save as `mission_backdrops.png`. Attach: `gate_now.png`, `roof_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art BACKGROUND STRIPS for a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Seen straight on from far away, no perspective lines, no people. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette of deep blues, purples and small bright lights. No words, letters or numbers anywhere.

The attached pictures `gate_now.png` and `roof_now.png` show the two places as they are now, with rough stand-ins: keep their colours and mood.

EXACT LAYOUT: 2 long horizontal strips, one above the other, both the full width of the picture, with a wide transparent gap between them. In each strip the sky above the skyline is fully transparent (0% opacity) and the bottom edge is one straight horizontal cut. The left and right ends of each strip join seamlessly, so copies can stand side by side:
Strip 1: the roofs of a big, old Japanese family house at night, seen from below over its garden wall: layered blue-black tiled roofs, dark pines between them, five or six small warm windows, nobody in them.
Strip 2: a poor, crowded city district at night seen from its highest rooftop: endless low roofs, water tanks and washing lines, thousands of tiny warm, pink and cyan lights fading into purple haze, beautiful from up here.
```

Names in the game, row 1: `back_house`; row 2: `back_ward7`.

# 5. The Tailor's, the long hall and the high roof: walls and floors

Kuro's mission. Three places, one sheet. The shop should feel cosy and wrong, the hall clean and quiet.

Save as `tailor_surfaces.png`. Attach: `ward7_surfaces.png`, `tailor_now.png`, `hall_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a polite old tailor's workshop hidden under a slaughterhouse, a clan's empty training hall at night, and a wet rooftop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `ward7_surfaces.png`. Use it ONLY for style: do not copy its pictures. The attached pictures `tailor_now.png` and `hall_now.png` show the places as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide clear transparent gaps between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) faded brown wallpaper with a fine pinstripe, neat patches sewn over the holes with big careful stitches; 2) dark red-brown wooden wall panelling; 3) worn wooden floorboards seen from above, scattered with chalk marks, pins and cut thread; 4) old steel cold-store wall plates behind the shop, riveted, a little frost.
Row 2: 1) plain cream plaster between dark timber posts, very clean; 2) long polished floorboards seen from above, dark honey-brown, worn paler down the middle by many feet; 3) dark crossed ceiling timbers over boards; 4) wet concrete roof slabs seen from above, puddles, patched tar in the joints.
```

Names in the game, row 1: `tailor_wall`, `tailor_panel`, `tailor_boards`, `tailor_cold`; row 2: `hall_wall`, `hall_floor`, `hall_ceiling`, `roof_slab`.

# 6. The gate steps: stone, walls and roof

Sakura's mission. The stair, the garden wall and the gate borrow Cinder Ward's street and alley textures today.

Save as `gate_surfaces.png`. Attach: `ward7_surfaces.png`, `gate_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for the long stone stair and great gate of an old, rich Japanese family house at night in the rain, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `ward7_surfaces.png`. Use it ONLY for style: do not copy its pictures. The attached picture `gate_now.png` shows the place as it is now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide clear transparent gaps between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) worn grey stair stone, cut in long blocks, damp, a little moss in the joints; 2) large square flagstones seen from above, pale blue-grey, wet, a few hairline cracks; 3) rough fitted boulders of a castle-style foundation wall, dark grey; 4) old grey-white garden wall plaster with long rain stains and one thin dark timber band across the middle.
Row 2: 1) neat rows of curved blue-grey roof tiles; 2) heavy, near-black gate planks, vertical, with rows of small iron studs; 3) the underside of a deep roof: dark rafters over boards; 4) dark timber and plaster house wall with narrow slatted windows, a few of them lit warm orange.
```

Names in the game, row 1: `gate_step`, `gate_flags`, `gate_rock`, `gate_wall`; row 2: `gate_roof`, `gate_wood`, `gate_eave`, `gate_house`.

# 7. The android works: walls and floors

Volt's mission. The factory is cold and perfect, and Edda's paint room is the only warm place in it. Everything there borrows the clinic's textures today.

Save as `works_surfaces.png`. Attach: `centre_surfaces_sheet.png`, `works_now.png`, `paint_room_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a spotless android factory hidden under a luxury shop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available (4K). Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the attached sheet `centre_surfaces_sheet.png`. Use it ONLY for style: do not copy its pictures. The attached pictures `works_now.png` and `paint_room_now.png` show the factory and the paint room as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide clear transparent gaps between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) cream shop wall panelling with thin gold lines; 2) deep navy glossy machine-room panels with fine pale seams, spotless; 3) pale blue-grey polished factory floor strips seen from above; 4) rows of empty smooth moulds shaped like hands and forearms, set into navy steel.
Row 2: 1) a wall of small steel drawers, each with a blank white label and a tiny light, mostly red, a few blue; 2) warm terracotta plaster, hand-painted, with little test dabs of skin tones and blue; 3) old brick-red wall tiles, a few chipped; 4) old wooden floorboards seen from above, covered in fine drips of blue and cream paint.
```

Names in the game, row 1: `shop_panel`, `works_wall`, `works_floor`, `casting_wall`; row 2: `records_wall`, `paint_wall`, `paint_dado`, `paint_boards`.
