# Environment art

Every place in the game that used a stand-in, in 16 pictures. **All 16 are painted and in the game since 25 December 2026.** The prompts stay here for when one needs doing again. The rest of Cinder Ward and Ward-7, the flooded metro, the city centre and the bunker are painted already.

The people of the side missions are in [hero_missions_art_prompts.md](hero_missions_art_prompts.md).

## How to run them

1. Pick the picture you want to do again. Each one stands on its own.
2. The prompts are written for Nano Banana 2.1. Set the size to 2K and the shape to 16:9, or 21:9 for the three skies. Attach the files named above each prompt **in that order**, because the prompt calls them the first, second and third picture. They are in the `attach` folder of the zip. Then paste the whole block.
3. Check that nothing touches its neighbour, and that every piece is there and in the right order. The order is how the game knows what each piece is. If one piece is missing or wrong, ask for that alone in the same chat: "Keep everything exactly as it is, and only change ..."
4. Banana 2.1 can't make a see-through background, so these ask for flat magenta or bright green instead. Leave that colour in and don't cut anything out yourself.
5. Send the pictures back in the thread, exactly as they came out. Claude removes the background colour, cuts them up and puts them in the game.

## The list

**The three hero side missions**

| # | Picture | Save as | |
|---|---|---|---|
| 1 | The Tailor's, the long hall and the high roof: furniture | `tailor_props.png`  done |
| 2 | The gate steps: gate, lantern and what was left behind | `gate_props.png`  done |
| 3 | The android works: machines and the paint room | `works_props.png`  done |
| 4 | Backgrounds: Kurogane House over the wall, and Ward-7 from the top | `mission_backdrops.png`  done |
| 5 | The Tailor's, the long hall and the high roof: walls and floors | `tailor_surfaces.png`  done |
| 6 | The gate steps: stone, walls and roof | `gate_surfaces.png`  done |
| 7 | The android works: walls and floors | `works_surfaces.png`  done |

**Dock 19**

| # | Picture | Save as | |
|---|---|---|---|
| 8 | Dock 19: walls, floors and water | `dock19_surfaces.png`  done |
| 9 | Dock 19: props and signs | `dock19_props.png`  done |

**Cinder Ward's alleys and the last pieces of Ward-7**

| # | Picture | Save as | |
|---|---|---|---|
| 10 | Cinder Ward's alleys and dojo: walls and floors | `alleys_surfaces.png`  done |
| 11 | Cinder Ward's alleys and dojo: doors, signs and props | `alleys_props.png`  done |

**Skies**

| # | Picture | Save as | |
|---|---|---|---|
| 12 | Dock 19: the sky | `dock19_sky.png`  done |
| 13 | Ward-7: the sky | `ward7_sky.png`  done |
| 14 | Cinder Ward: the sky | `cinder_sky.png`  done |

**The city map**

| # | Picture | Save as | |
|---|---|---|---|
| 15 | City map: a picture of every ward | `map_wards.png`  done |
| 16 | City map: markers | `map_icons.png`  done |

Left out on purpose: the word signs in the city centre and the fire at Dock 19. Code draws those so the spelling and the movement stay right.

# 1. The Tailor's, the long hall and the high roof: furniture

The dummies matter most: they're standing the way Kuro's family used to stand.

Save as `tailor_props.png`. Attach: `ward7_props.png`, `tailor_now.png`, `hall_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a polite old tailor's workshop hidden under a slaughterhouse, a clan's empty training hall at night, and a wet rooftop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second and third attached pictures show the places as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 14 separate props, on a flat magenta background with wide empty magenta space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (4): 1) a jointed wooden tailor's dummy, as tall as a grown-up, posed in a low sword stance, a line of tiny amber lights sewn down its spine and along one arm; 2) the same dummy caught in a long lunge, wearing half a dark jacket held with pins; 3) the same dummy with both forearms raised to guard its face; 4) the same dummy standing with its arms at its sides, bare, no lights, a small one, the height of a teenager.
Row 2 (5): 1) a long cutting table with cloth, big shears, chalk and a coil of glowing amber thread, waist-high, twice as wide as tall; 2) a sturdy open shelf unit stacked with rolls of cloth in dull reds, blues and greens, with a flat, strong top board that somebody could stand on, a little wider than tall and half as tall again as a grown-up; 3) a polished shop counter with a brass bell, a thick closed order book and a pin cushion; 4) a tall three-part fitting mirror in a dark frame, reflecting nothing; 5) an old iron treadle sewing machine with amber thread in the needle.
Row 3 (5): 1) a plain flat cardboard box tied with string, one blank paper label, the sort a finished suit goes home in; 2) one hanging steel rail hook with a long strand of amber lights and a blank card tag at the bottom, as long as a grown-up; 3) one tall sliding paper screen in a dark wooden grid, lit softly from behind, as tall as a doorway; 4) a wooden wall rack of practice swords, one place empty; 5) an old round steel water tank on four legs, twice as tall as a grown-up.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `form_first`, `form_second`, `form_guard`, `form_plain`; row 2: `tailor_table`, `tailor_shelf`, `tailor_counter`, `tailor_mirror`, `tailor_machine`; row 3: `tailor_box`, `tailor_strand`, `hall_shoji`, `hall_rack`, `roof_tank`.

# 2. The gate steps: gate, lantern and what was left behind

The gate is what the whole mission looks at, and the things on the steps are what's left of three years of waiting.

Save as `gate_props.png`. Attach: `ward7_props.png`, `gate_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for the long stone stair and great gate of an old, rich Japanese family house at night in the rain, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 12 separate props, on a flat magenta background with wide empty magenta space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (4): 1) a pair of tall, closed wooden gate doors, shut tight, iron bands, two heavy ring handles, twice as tall as a grown-up and a little wider than tall; 2) a carved round wooden crest with one red five-petalled plum flower, as wide as a grown-up's arm is long; 3) a big round paper lantern on a short rope, lit warm yellow, one red plum flower painted on it, as tall as a grown-up; 4) the same lantern lying on its side, dark, torn open and wet.
Row 2 (4): 1) a stone garden lantern, taller than a child, unlit, moss on the cap; 2) an old garden pine with flat clouds of dark needles, three times as tall as a grown-up; 3) a clean white company notice board on a steel post, two rows of plain grey bars where the words would be, one pale-blue square light; 4) a cluster of small candle stubs melted onto a flat stone, all burnt out.
Row 3 (4): 1) a cloth bundle tied with rope beside an old suitcase, soaked; 2) a child's yellow umbrella, open and upside down, full of rain; 3) three empty rice bowls set neatly in a row on a step; 4) a wet grey blanket folded round nothing, the shape of somebody who sat there.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `gate_doors`, `gate_crest`, `gate_lamp`, `gate_lamp_down`; row 2: `gate_lantern`, `gate_pine`, `gate_notice`, `gate_candles`; row 3: `gate_bundle`, `gate_umbrella`, `gate_bowls`, `gate_blanket`.

# 3. The android works: machines and the paint room

The two benches are the same bench: one from Volt's first year, one from now.

Save as `works_props.png`. Attach: `centre_props_sheet.png`, `works_now.png`, `paint_room_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a spotless android factory hidden under a luxury shop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people, except the one in the photograph. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second and third attached pictures show the factory and the paint room as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 15 separate props, on a flat magenta background with wide empty magenta space round each one. Nothing touches a neighbour or the edge. Every prop is complete, in one piece, and stands on a flat bottom edge unless it hangs. Keep them in scale with each other: the sizes below compare each one with a grown-up, who isn't in the picture.
Row 1 (5): 1) a low round marble display plinth with one empty elegant dress stand on it; 2) a gold shop emblem: a simple smiling mouth inside a circle, nothing else; 3) closed double doors of a goods lift, steel, a row of five small round lights above, a little taller than a grown-up; 4) an open upright packing crate with foam cut in the shape of a standing person, empty; 5) a clean steel ceiling rail section with one padded hook hanging from it.
Row 2 (5): 1) a machine press with smooth padded jaws, open, a red light, wider than tall; 2) a wire rack with a row of unfinished pale grey mechanical hands; 3) a blank pale grey android head on a small turntable stand, no eyes painted yet; 4) a records desk with three small dark screens showing plain red bars; 5) one long records drawer pulled open, a pale blue light inside and nothing else.
Row 3 (5): 1) a warm wooden workbench crowded with paint pots, brushes in a jar, a green desk lamp lit, and a mug; 2) the same bench years later, cleared, wiped and grey, the lamp off, one brush left; 3) a wall shelf of small glass jars in every shade of skin tone and blue; 4) a wide window with warm yellow daylight behind it, white frame; 5) a small framed photograph, slightly crooked, of a laughing young woman with dark blue hair and an amber jumper, seen from the chest up.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `shop_plinth`, `shop_sign`, `works_lift`, `works_crate`, `works_hook`; row 2: `works_press`, `works_hands`, `works_head`, `works_console`, `works_drawer`; row 3: `paint_bench`, `paint_bench_bare`, `paint_shelf`, `paint_window`, `paint_photo`.

# 4. Backgrounds: Kurogane House over the wall, and Ward-7 from the top

Suzu always wanted to see all of Ward-7 from the top. This is what Kuro looks at in the last scene, so it should be worth it.

Save as `mission_backdrops.png`. Attach: `gate_now.png`, `roof_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art BACKGROUND STRIPS for a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available. Seen straight on from far away, no perspective lines, no people. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette of deep blues, purples and small bright lights. No words, letters or numbers anywhere.

The first and second attached pictures show the two places as they are now, with rough stand-ins: keep their colours and mood.

EXACT LAYOUT: 2 long horizontal strips, one above the other, both the full width of the picture, with a wide gap of flat green between them. In each strip the sky above the skyline is flat green and the bottom edge is one straight horizontal cut. The left and right ends of each strip join seamlessly, so copies can stand side by side:
Strip 1: the roofs of a big, old Japanese family house at night, seen from below over its garden wall: layered blue-black tiled roofs, dark pines between them, five or six small warm windows, nobody in them.
Strip 2: a poor, crowded city district at night seen from its highest rooftop: endless low roofs, water tanks and washing lines, thousands of tiny warm, pink and cyan lights fading into purple haze, beautiful from up here.

BACKGROUND: one flat, solid, pure green (#00FF00) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains bright green.
```

Names in the game: row 1: `back_house`; row 2: `back_ward7`.

# 5. The Tailor's, the long hall and the high roof: walls and floors

Kuro's mission. Three places, one sheet. The shop should feel cosy and wrong, the hall clean and quiet.

Save as `tailor_surfaces.png`. Attach: `ward7_surfaces.png`, `tailor_now.png`, `hall_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a polite old tailor's workshop hidden under a slaughterhouse, a clan's empty training hall at night, and a wet rooftop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second and third attached pictures show the places as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide gaps of flat magenta between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) faded brown wallpaper with a fine pinstripe, neat patches sewn over the holes with big careful stitches; 2) dark red-brown wooden wall panelling; 3) worn wooden floorboards seen from above, scattered with chalk marks, pins and cut thread; 4) old steel cold-store wall plates behind the shop, riveted, a little frost.
Row 2: 1) plain cream plaster between dark timber posts, very clean; 2) long polished floorboards seen from above, dark honey-brown, worn paler down the middle by many feet; 3) dark crossed ceiling timbers over boards; 4) wet concrete roof slabs seen from above, puddles, patched tar in the joints.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `tailor_wall`, `tailor_panel`, `tailor_boards`, `tailor_cold`; row 2: `hall_wall`, `hall_floor`, `hall_ceiling`, `roof_slab`.

# 6. The gate steps: stone, walls and roof

Sakura's mission. The stair, the garden wall and the gate borrow Cinder Ward's street and alley textures today.

Save as `gate_surfaces.png`. Attach: `ward7_surfaces.png`, `gate_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for the long stone stair and great gate of an old, rich Japanese family house at night in the rain, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide gaps of flat magenta between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) worn grey stair stone, cut in long blocks, damp, a little moss in the joints; 2) large square flagstones seen from above, pale blue-grey, wet, a few hairline cracks; 3) rough fitted boulders of a castle-style foundation wall, dark grey; 4) old grey-white garden wall plaster with long rain stains and one thin dark timber band across the middle.
Row 2: 1) neat rows of curved blue-grey roof tiles; 2) heavy, near-black gate planks, vertical, with rows of small iron studs; 3) the underside of a deep roof: dark rafters over boards; 4) dark timber and plaster house wall with narrow slatted windows, a few of them lit warm orange.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `gate_step`, `gate_flags`, `gate_rock`, `gate_wall`; row 2: `gate_roof`, `gate_wood`, `gate_eave`, `gate_house`.

# 7. The android works: walls and floors

Volt's mission. The factory is cold and perfect, and Edda's paint room is the only warm place in it. Everything there borrows the clinic's textures today.

Save as `works_surfaces.png`. Attach: `centre_surfaces_sheet.png`, `works_now.png`, `paint_room_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a spotless android factory hidden under a luxury shop, in a dark cyberpunk game (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second and third attached pictures show the factory and the paint room as they are now, with rough stand-ins: keep the same mood and colours, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide gaps of flat magenta between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) cream shop wall panelling with thin gold lines; 2) deep navy glossy machine-room panels with fine pale seams, spotless; 3) pale blue-grey polished factory floor strips seen from above; 4) rows of empty smooth moulds shaped like hands and forearms, set into navy steel.
Row 2: 1) a wall of small steel drawers, each with a blank white label and a tiny light, mostly red, a few blue; 2) warm terracotta plaster, hand-painted, with little test dabs of skin tones and blue; 3) old brick-red wall tiles, a few chipped; 4) old wooden floorboards seen from above, covered in fine drips of blue and cream paint.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `shop_panel`, `works_wall`, `works_floor`, `casting_wall`; row 2: `records_wall`, `paint_wall`, `paint_dado`, `paint_boards`.

# 8. Dock 19: walls, floors and water

The whole of Chapter 4 still uses rough textures drawn by code, so this sheet changes the most of all in the main story.

Save as `dock19_surfaces.png`. Attach: `ward7_surfaces.png`, `dock19_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a dark cyberpunk harbour at night, wet, rusty and salt-worn (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, ignore any people, words and menus in it, and make everything richer and better drawn.

EXACT LAYOUT: 4 ROWS, 16 tiles, fully opaque, with wide gaps of flat magenta between them. All tiles in one row are the same size and shape. Every tile repeats seamlessly on all four edges, so it has no border and no single feature that would stand out when it repeats:
Row 1 (5, each square): 1) large worn concrete quay slabs seen from above, cracks and shallow puddles; 2) steel ship's deck plate with a raised diamond grip pattern, worn and rusting; 3) pale grey-green clinic floor seen from above with a slotted drain; 4) clean pale clinic wall panel with one thin teal stripe across it and water stains; 5) weatherboard fishermen's loft wall with small paned windows, some lit warm orange, some dark.
Row 2 (4, each 3 wide to 2 tall): 1) big stone harbour-wall blocks with green weed stains; 2) riveted black ship plating with rust runs; 3) riveted dull red ship plating; 4) ribbed, riveted grey-brown inside wall of a cargo hold.
Row 3 (4, each 4 wide to 3 tall): 1) black water with short, broken orange and pale reflections; 2) ribbed orange shipping-container side; 3) ribbed blue shipping-container side; 4) ribbed green shipping-container side.
Row 4 (3, each 2 wide to 1 tall): 1) wet dark planks; 2) whitewashed lighthouse stone blocks, streaked; 3) the same blocks painted faded red.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `quay_slab`, `deck_plate`, `shed_floor`, `shed_wall`, `loft_front`; row 2: `quay_face`, `hull_black`, `hull_red`, `hull_inside`; row 3: `water`, `container_orange`, `container_blue`, `container_green`; row 4: `timber`, `light_white`, `light_red`.

# 9. Dock 19: props and signs

Check the spelling on the signs before you keep it.

Save as `dock19_props.png`. Attach: `ward7_props.png`, `dock19_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS AND SIGNS for a dark cyberpunk harbour at night, wet, rusty and salt-worn (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. The only words allowed are the ones in quotes below, spelled exactly.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, ignore any people, words and menus in it, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 17 separate pieces, on a flat magenta background with wide empty magenta space round each one. Nothing touches a neighbour or the edge:
Row 1 (6): 1) an iron mooring bollard with rope round it, knee-high; 2) a worn tyre hanging on a short chain; 3) fishing nets with orange floats hung along a rope to dry, twice as wide as tall; 4) a wooden rack of drying fish, chest-high; 5) a red and white lifebelt; 6) a small old fishing boat, side view, on two wooden props, two and a half times as wide as tall.
Row 2 (5): 1) a steel bunk bed three high with straps and one blank tag, a little taller than a grown-up; 2) a rack of six glowing teal hexagonal power cores, three over three; 3) a pile of wooden crates and red drums on a pallet; 4) a bank of eight dock floodlights, four over four, lit warm yellow; 5) a round brass porthole, lit orange.
Row 3 (6): 1) a wide amber neon dock sign that reads "DOCK 19"; 2) a wide white and teal ship's nameplate that reads "MERIDIAN"; 3) an upright teal clinic poster, a sun over a cupped hand, that reads "CURE"; 4) a square orange neon sign of a steaming bowl, no words; 5) a wide cold teal sign that reads "HOLD 1"; 6) the same sign, but it reads "HOLD 2".

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `bollard`, `tyre`, `nets`, `fish_rack`, `lifebelt`, `boat`; row 2: `berth`, `core_rack`, `cargo`, `flood_head`, `porthole`; row 3: `sign_dock19`, `sign_meridian`, `sign_cure`, `sign_canteen`, `sign_hold1`, `sign_hold2`.

# 10. Cinder Ward's alleys and dojo: walls and floors

The dojo appears in Renji's memories, so its two floors are seen up close, before and after the fire.

Save as `alleys_surfaces.png`. Attach: `ward7_surfaces.png`, `alleys_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for old back alleys, a burned-down sword dojo and an abandoned underground train, with rooftops and a slaughterhouse next door, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, ignore any people, words and menus in it, and make everything richer and better drawn.

EXACT LAYOUT: 2 ROWS of 4 square tiles (8 tiles), all exactly the same size, fully opaque, with wide gaps of flat magenta between them. Every tile repeats seamlessly on all four edges, so it has no border, no frame and no single feature that would stand out when it repeats:
Row 1: 1) floorboards of a burned dojo seen from above: blackened boards running left to right, grey ash in the gaps, a few still brown; 2) the same floorboards before the fire: honey-brown cedar, worn smooth; 3) straw floor matting seen from above, dry gold, with one dark green cloth edge along the top; 4) old limewashed clay wall, hairline cracks, rain stains.
Row 2: 1) dark blue-grey overlapping clay roof tiles, wet, a little moss; 2) side of an old underground train: ribbed blue-grey steel, one faded orange stripe across the middle, grime; 3) dark red-brown wooden wall boards, long and level; 4) old factory roof windows, small panes in a dark steel grid, lit orange and red from inside, a few broken.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: row 1: `char_planks`, `dojo_planks`, `tatami`, `plaster_old`; row 2: `roof_tiles`, `train_panel`, `dark_boards`, `sawtooth_glass`.

# 11. Cinder Ward's alleys and dojo: doors, signs and props

The last three are the only Ward-7 props still drawn by code.

Save as `alleys_props.png`. Attach: `ward7_props.png`, `alleys_now.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS AND SIGNS for old back alleys, a burned-down sword dojo and an abandoned underground train, with rooftops and a slaughterhouse next door, in a dark cyberpunk city (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast light or shadow. One consistent chunky pixel size, hard edges, no soft glow, no blur, limited palette. No people. No words, letters or numbers anywhere.

Match the pixel size, outline weight and shading of the first attached picture. Use it ONLY for style: do not copy its pictures. The second attached picture shows the place as it is now, with rough stand-ins: keep the same mood and colours, ignore any people, words and menus in it, and make everything richer and better drawn.

EXACT LAYOUT: 3 ROWS, 12 separate pieces, on a flat green background with wide empty green space round each one. Nothing touches a neighbour or the edge:
Row 1 (4): 1) a tall sliding paper screen in a brown wooden grid, three panes wide, whole and lit warm from behind, a solid wooden panel at the bottom; 2) the same screen after a fire: grey-violet paper with big burnt holes with the background colour showing through, blackened frame; 3) a pair of old underground train doors forced half a hand apart, scratched steel, two dark windows, one faded orange stripe; 4) one wide train window, dark glass, cracked across, in a steel frame.
Row 2 (5): 1) a tall, narrow hanging scroll on aged paper with three large brushed ink marks that are not real letters, thin dark rods at top and bottom; 2) a child's chalk drawing with nothing behind it: nine small stick children holding hands in a row beside one tall teacher, and ahead of them a figure holding up a lamp, shaky lines in white, yellow and pink, two and a half times as wide as tall; 3) a tall, narrow dark red street sign with four orange neon marks that are not real letters, three times as tall as wide; 4) a wide dark blue neon laundry sign: three pale bubbles and three marks that are not real letters; 5) a very wide, low market sign with six amber neon marks that are not real letters, pink bars at both ends, five times as wide as tall.
Row 3 (3): 1) a big, round satellite dish on a short steel stand, seen from the front, one red light on its arm, twice as tall as a grown-up; 2) a section of rusty steel cattle pen, three bars between three posts, the background colour shows between the bars; 3) a square paper window in a dark wooden grid, four panes by four, one pane torn, lit warm.

BACKGROUND: one flat, solid, pure green (#00FF00) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains bright green.
```

Names in the game: row 1: `shoji_lit`, `shoji_torn`, `train_door`, `train_window`; row 2: `long_scroll`, `chalk_kids`, `row_sign`, `laundry_sign`, `market_sign`; row 3: `big_dish`, `pen_bars`, `shoji`.

# 12. Dock 19: the sky

Its clouds are the roughest thing left in the ward.

Save as `dock19_sky.png`. Nothing to attach.

```text
Create a very wide (21:9) 32-bit era pixel-art NIGHT SKY PANORAMA for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), at the largest resolution available. The left and right edges must join seamlessly.

Top half: deep blue-black with a few faint stars and long banks of harbour smoke, lit dull orange from below by a fire out of sight. The smoke thins out towards the middle line, where a thin band of dirty orange light sits. Bottom half: plain dark red-brown, fading darker, with nothing in it.

One consistent chunky pixel size, hard edges, no soft blur, limited palette, dark enough that people and neon in front of it stand out. No buildings, no people, no words, letters or numbers.
```

Names in the game: `dock19_sky`.

# 13. Ward-7: the sky

The high roof in Kuro's mission is nearly all sky.

Save as `ward7_sky.png`. Nothing to attach.

```text
Create a very wide (21:9) 32-bit era pixel-art NIGHT SKY PANORAMA for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), at the largest resolution available. The left and right edges must join seamlessly.

Top half: near-black violet, falling through layered purple and crimson storm clouds. A thin band of burning orange-red light sits exactly on the middle line. Bottom half: plain dark wine-purple, fading darker, with nothing in it.

One consistent chunky pixel size, hard edges, no soft blur, limited palette, dark enough that people and neon in front of it stand out. No buildings, no people, no words, letters or numbers.
```

Names in the game: `ward7_sky`.

# 14. Cinder Ward: the sky

The oldest one. It also sits behind the title screen, so skip it if you like that as it is.

Save as `cinder_sky.png`. Nothing to attach.

```text
Create a very wide (21:9) 32-bit era pixel-art NIGHT SKY PANORAMA for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), at the largest resolution available. The left and right edges must join seamlessly.

Top half: deep navy with many small stars, thin torn clouds in violet and one small, warm crescent moon a little left of the middle, falling to violet near the middle line. Bottom half: violet fading into dark plum with a faint red warmth, with nothing in it.

One consistent chunky pixel size, hard edges, no soft blur, limited palette, dark enough that people and neon in front of it stand out. No buildings, no people, no words, letters or numbers.
```

Names in the game: `cinder_sky`.

# 15. City map: a picture of every ward

Shown when you pick a ward on the bunker's map. Wards that aren't built yet stay hidden.

Save as `map_wards.png`. Attach: `street_sheet.png`

```text
Create a 16:9 sheet of small 32-bit era pixel-art LOCATION PICTURES for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the pixel size and mood of the first attached picture. Use it ONLY for style: do not copy its pictures.

EXACT LAYOUT: 3 ROWS of 4 equal 16:9 pictures (12 in total), with wide gaps of flat green between them. Every picture is one solid, upright rectangle filled edge to edge, with no frame or border:
Row 1 (4): 1) a narrow rainy street of noodle shops and red neon at night; 2) stacked rooftops climbing to a rusted relay tower, cherry petals in the wind; 3) a dockside with two tall cranes, stacked containers and black water; 4) a sword foundry, furnace glow through tall windows, four chimneys.
Row 2 (4): 1) a wide empty avenue with a perfectly round piece missing from the middle, violet light at its edge; 2) a raised monorail track curving between towers in the rain, one train; 3) a ruined mountain temple with a broken pagoda, ash drifting like snow; 4) one enormous black tower above the whole city, a thin red light at its tip.
Row 3 (4): 1) a flooded underground metro station with arches like a cathedral, pale lights under the water; 2) a long brick aqueduct tunnel with violet and cyan pipes; 3) one huge round steel vault door in a dark concrete hall; 4) a huge, bright, rich crossing at night, giant glowing screens on glass towers, white stripes on wet road.

Bold, simple shapes and strong light: each picture is shrunk to 96 x 54 pixels, so nothing small will survive. Chunky, crisp pixels, no blur. Places only: no people, faces, words, letters, numbers or logos.

BACKGROUND: one flat, solid, pure green (#00FF00) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains bright green.
```

Names in the game: row 1: `ward_cinder_ward`, `ward_ward7`, `ward_dock19`, `ward_foundry`; row 2: `ward_ward3`, `ward_monorail`, `ward_temple`, `ward_archon_spire`; row 3: `ward_flooded_metro`, `ward_aqueduct`, `ward_old_vault`, `ward_city_centre`.

# 16. City map: markers

Tiny, so this one makes the least difference.

Save as `map_icons.png`. Attach: `ui_icons_2.png`

```text
Create a 16:9 sheet of 32-bit era pixel-art MAP MARKERS for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the style of the first attached picture, but do not copy its pictures.

EXACT LAYOUT: 1 ROW, 5 separate icons, evenly spaced, seen flat from the front, on a flat magenta background with wide empty magenta space between them:
Row 1 (5): 1) a small dull slate-blue diamond with a dark centre; 2) a red diamond with a small angular radio mast inside; 3) a gold diamond with a small lantern inside; 4) a small amber house shape with a downward arrow under it; 5) a square selection frame made of four white corner brackets joined by a very thin line, with flat magenta showing in the middle, about twice as tall as piece 2.

Very chunky pixels, as if each icon were only 11 to 31 pixels tall, with a near-black outline round each one. Hard edges only: no glow, blur or shadow. No text, letters or numbers.

BACKGROUND: one flat, solid, pure magenta (#FF00FF) fills everything that is not a piece, right to the edges of the picture. It is one single even colour, with no gradient, texture, shadow or checkerboard. Between the pieces there is only that flat colour: no grid, lines, boxes, frames, labels or numbers. Every piece has hard pixel edges against it, and any glow stays inside the piece's own outline. No piece contains magenta, hot pink or bright purple.
```

Names in the game: `marker_dark`, `marker_open`, `marker_ours`, `marker_home`, `cursor`.
