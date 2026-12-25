# City Centre art that's finished

Kept so you can change a piece later. What's still missing is in [centre_art_prompts.md](centre_art_prompts.md). The Style block that goes on top of a single-person prompt is at the end.

---

## Director Shirane (`clinic_director`, 76 px, boss): done

Robb drew all four on 23 December 2026, and they are in the fight. To change one, save it over the sheet of the same name in `art_source/enemies/clinic_director/originals/`, then run `python3 tools/clean_director_sheets.py` and `python3 tools/pack_hero_sheets.py art_source/enemies/clinic_director/manifest.json`.

```text
CHARACTER: Director Shirane, who runs a private clinic and sincerely believes in it. A tall woman in her fifties, upright and tidy, silver-black hair pinned in a flat, exact bun, tired kind eyes, no smile. A spotless floor-length white medical coat over a slim, pale grey powered brace that covers the legs, spine and right arm, with thin violet light lines running along it. In the right hand a long white stun baton with a violet tip; on the left forearm a folded, see-through hexagonal shield projector. Nothing about her is dirty or torn. Accent colour: violet (brace lines, baton tip, shield).
```

**Sheet 1** (`clinic_director_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - idle, looping (6): standing straight, baton held low behind the back like a ward sister on her rounds, slow breathing.
Row 2 - walk, looping (8): unhurried, even walk, coat hem swaying.
Row 3 - guard, looping (4): left forearm raised, small shield projector lit.
Row 4 - baton_1 (5): 1 baton drawn back level with the shoulder (anticipation), 2-3 one short, exact horizontal strike, 4-5 baton returned to her side.
```

**Sheet 2** (`clinic_director_02.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - baton_3 (7): 1 baton low behind the hip, knees bent (anticipation), 2-4 a rising two-handed strike with a thin violet arc, 5-7 straightens her coat as she recovers.
Row 2 - shield_bash (6): 1 crouched, forearm shield up in front of her (anticipation), 2-4 a long gliding rush behind the shield, coat streaming, 5-6 stops upright.
Row 3 - shock_slam (8): 1-2 baton raised overhead in both hands, tip bright (anticipation, very clear), 3-4 driven straight down into the floor, 5-8 kneeling, then rising.
Row 4 - sidearm (6): 1 right arm brace opens at the wrist (anticipation), 2-5 arm level, three small needle-thin shots with tiny recoil, 6 arm lowers.
```

**Sheet 3** (`clinic_director_03.png`)
```text
EXACT LAYOUT: 1 HORIZONTAL ROW (8 sprites), left to right:
Row 1 - overcharge (8): 1-3 she reaches up, takes hold of a hanging violet cable and sets it into the socket at the back of her own neck, calm, eyes open; 4-6 head tips back, brace lines flare bright violet, coat lifts; 7-8 stands straight again, eyes violet.
```

**Sheet 4** (`clinic_director_04_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (14 sprites), left to right:
Row 1 - hurt (2): struck in the side, then a hunched flinch.
Row 2 - stagger, looping (5): down on one knee, shield flickering out, one hand on the floor.
Row 3 - launched, looping (2): knocked into the air, coat open, limbs loose.
Row 4 - ko (5): sinks to her knees, baton rolls from her hand, sits back against nothing with her head down, still breathing. She is beaten, not dead.
```

---

## Chiyo, younger Chiyo and Sakura as a child: done

Robb drew all three on 23 December 2026. On younger Chiyo's sheet the cord over the shoulders was missing from nine frames; `tools/clean_young_chiyo.py` copies it across, reading `originals/centre_chiyo_young.png`. The prompts, to change one:

### Chiyo (`centre_chiyo`, 64 px)

She is the heart of the ward's side quest. Nothing about her is comic. She walks beside the player across the whole crossing, so the walk matters most.

```text
CHARACTER: Chiyo, a small, neat woman of about seventy who spent her life looking after someone else's house. Silver hair in a low bun with one plain wooden pin, a soft, lined, attentive face, a slight stoop. A well-kept faded violet kimono with a pale gold sash, a grey shawl, flat sandals with white socks, a small cloth purse held in both hands. Everything mended, nothing new. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - idle, looping (6): standing with the purse in both hands, slow breathing, one blink on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): one hand lifted a little towards the person beside her, a small nod.
Row 3 - walk, looping (8): short, careful, even steps, purse held close.
Row 4 - sit, looping (6): sitting as if on a bench, back straight, hands folded over the purse in her lap, feet flat on the same baseline as the other rows, very slow breathing. The seat height is 18 pixels at final size.
Draw no bench, wall or floor.
```

### Chiyo, eleven years ago (`centre_chiyo_young`, 66 px)

Attach the finished Chiyo sheet as well.

```text
CHARACTER: the SAME woman as the attached Chiyo sheet, about sixty years old. Same face and same wooden hairpin, dark hair going grey at the temples in the same low bun, straight-backed. A deep violet kimono with a gold sash, sleeves tied back for work with a cord. No weapons, no glowing parts.

EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - idle, looping (6): standing with hands folded, slow breathing. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): both hands held out in front at waist height, tying a cord round someone's wrist, fingers moving gently.
Row 3 - walk, looping (8): quick, quiet, practised steps.
Draw no wall, floor or second person.
```

### Sakura as a child (`centre_sakura_child`, 46 px)

Attach your finished Sakura sheet 1 for her colours.

```text
CHARACTER: Sakura from the attached sheet as a child of about eight. Same hair colour, cut in a short bob, same eyes. A white cotton practice jacket and dark red practice trousers, bare feet, small plasters on two fingers. Stubborn, tired, trying not to show it. Fully clothed, unhurt, no weapon, no glowing parts.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing still, one hand holding the other wrist, slow breathing, one blink. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): looking up, holding one hand out palm up.
Draw no wall, floor or second person.
```

---

## The crowd on Hikari Crossing (3 sheets, 4 people on each): done

Twelve passers-by on three sheets. Each person gets one row of 10 frames. They stand behind the hero, so shapes and colours matter more than faces, and the game adds the small movements while they stand still. Four to a sheet is the most that keeps them sharp.

Robb drew all three on 23 December 2026. His files are in `art_source/npcs/centre_crowd/originals/`. `tools/clean_crowd.py` tidies them: it takes the soft glow off the phones and the blue off the lilac-haired person's face, gives the older man his cane and the man in green his shopping while they're on the phone, and picks the four walking frames that loop evenly. To change someone, save the new sheet over the same name in `originals/`, then:

```
python3 tools/clean_crowd.py
python3 tools/pack_hero_sheets.py art_source/npcs/centre_crowd_*/manifest.json
```

Each prompt below is complete, so it doesn't need the Style block.

### Crowd sheet 1: `art_source/npcs/centre_crowd/originals/crowd_1.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames:
Row 1: young woman, long dark hair, short rose-pink coat, cream handbag, navy trousers.
Row 2: office worker in a navy suit with a gold tie, short black hair, thin briefcase.
Row 3: person with a brown bob in a long cream coat and a big red scarf.
Row 4: student with spiky black hair, teal jacket, white headphones round the neck.

Every row has the same 10 frames, left to right:
1 - standing, waiting at a crossing, a plain upright pose.
2 - the same standing pose with the weight shifted slightly to the other leg.
3 - standing, head tipped back, looking up at a giant screen, face lit from above.
4 - standing, looking down at a phone held at chest height.
5 to 10 - a relaxed city walk, one complete looping step cycle in 6 even frames: contact, passing, push-off, then the same with the other leg.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: nobody, no bag, cane or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights.
- Ordinary, comfortable city people on a night out. No weapons. Nothing glows except the phone screen.
- No wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

### Crowd sheet 2: `art_source/npcs/centre_crowd/originals/crowd_2.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames:
Row 1: person with a lilac bob, violet jacket, yellow shoulder bag, platform shoes.
Row 2: man in his seventies, long grey coat, pale blue scarf, walking cane, slight stoop.
Row 3: delivery rider in an orange jacket and white cap, blue work trousers.
Row 4: doctor off shift, long white coat over dark clothes, long auburn hair, clip-on badge.

Every row has the same 10 frames, left to right:
1 - standing, waiting at a crossing, a plain upright pose.
2 - the same standing pose with the weight shifted slightly to the other leg.
3 - standing, head tipped back, looking up at a giant screen, face lit from above.
4 - standing, looking down at a phone held at chest height.
5 to 10 - a relaxed city walk, one complete looping step cycle in 6 even frames: contact, passing, push-off, then the same with the other leg.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: nobody, no bag, cane or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights.
- Ordinary, comfortable city people on a night out. No weapons. Nothing glows except the phone screen.
- No wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

### Crowd sheet 3: `art_source/npcs/centre_crowd/originals/crowd_3.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames:
Row 1: broad man in a dark green quilted jacket, short dark hair, shopping bag.
Row 2: person with a blonde bun in a bright pink evening dress with a white collar.
Row 3: tall security-firm manager in a dark blue suit, cyan tie, shaved head, earpiece.
Row 4: school student with a black bob, light blue uniform jacket, satchel.

Every row has the same 10 frames, left to right:
1 - standing, waiting at a crossing, a plain upright pose.
2 - the same standing pose with the weight shifted slightly to the other leg.
3 - standing, head tipped back, looking up at a giant screen, face lit from above.
4 - standing, looking down at a phone held at chest height.
5 to 10 - a relaxed city walk, one complete looping step cycle in 6 even frames: contact, passing, push-off, then the same with the other leg.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: nobody, no bag, cane or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights.
- Ordinary, comfortable city people on a night out. No weapons. Nothing glows except the phone screen.
- No wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

The rows become `centre_crowd_01` to `centre_crowd_12`, in order. The school student in sheet 3, row 4, also appears alone at the end of the chapter, the only person still looking at the footage.

---

## Sheets 1 to 4: screens, shopfronts, props and gardens (done)

Robb painted all four on 23 December 2026. They are `screens_sheet.png`, `shopfronts_sheet.png`, `props_sheet.png` and `gardens_sheet.png` in `art_source/tilesets/centre/`, and `tools/slice_centre_props.py` cuts them up. What it changes on the way:

- The words on the screens are added by the script, in the game's own fonts.
- Voss's two screens are now made by `tools/make_voss_screens.py` from the finished character sheet (`references/characters/voss.png`). Painted versions: [voss_screens_prompt.md](voss_screens_prompt.md).
- The ground line under the shopfronts is cut off, and so is the red brick behind the posters.
- The clinic doors are saved twice: `clinic_doors`, and `glass_doors` without the crosses, for the arcade and the gardens.
- The reception desk is one end of the painted desk and its mirror image, without the room behind it.

To change a piece, repaint it on its sheet and run `python3 tools/slice_centre_props.py` (needs `pip install pillow numpy scipy`). If you change a piece's size in that script, rebuild the 3D too: [the ward's guide](dev/city-centre.md) says how.

## Sheet 5: surfaces (done)

Painted and in the game since 23 December. The sheet is
`art_source/tilesets/centre/surfaces_sheet.png`, sliced by
`tools/slice_centre_surfaces.py`. To change one, repaint it on the sheet and run
the script again. If a tile looks too bright under the lamps, lower its level in
the script.

| File | Pixels |
|---|---|
| `tower_blue.png` | 96 x 108 |
| `tower_violet.png` | 96 x 108 |
| `tower_white.png` | 128 x 108 |
| `pale_stone.png` | 96 x 64 |
| `light_paving.png` | 64 x 64 |
| `wet_road.png` | 128 x 96 |
| `clinic_tile.png` | 64 x 64 |
| `clinic_floor.png` | 64 x 32 |
| `ward_panel.png` | 64 x 64 |
| `loom_weave.png` | 96 x 96 |
| `back_brick.png` | 64 x 48 |
| `station_tile.png` | 64 x 64 |

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a rich cyberpunk city centre and a private clinic (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, clean and well kept, never rusty. Every tile repeats seamlessly on all four edges.

EXACT LAYOUT: 3 ROWS of 4 tiles with clear transparent gaps:
Row 1: blue glass tower wall with lit and dark office windows (tower_blue); the same in violet glass (tower_violet); white-framed tower wall with a band of windows (tower_white); smooth pale stone panels (pale_stone).
Row 2: light square paving (light_paving); wet dark road with neon reflections (wet_road); white clinic wall tile with fine grey joints (clinic_tile); pale polished clinic floor strips (clinic_floor).
Row 3: dark violet-grey machine room panels (ward_panel); a black wall woven with thin violet glowing threads like a loom (loom_weave); dark blue-violet brick (back_brick); old cream and blue underground station tile with a red line (station_tile).
```

---

## People with something to say, sheets 1 and 2 (done)

Rei, Juno, Miki, Kit, Mr. Arisugawa, the gala guest, the waiter and the receptionist. Robb drew both on 23 December 2026. To change one, save it over the sheet of the same name in `art_source/npcs/centre_people/`, then run `python3 tools/pack_hero_sheets.py art_source/npcs/centre_*/manifest.json`. Sheets 3 and 4 are still on the [to-do list](centre_art_prompts.md); until they arrive, name only the people you changed.

### People sheet 1: `art_source/npcs/centre_people/people_1.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: Rei, late twenties, who puts up posters of missing people: dark bob, a mustard rain jacket, paste-stained gloves, a roll of posters under one arm.
  Frames 1-4, standing: shifting the roll of posters, glancing both ways.
  Frames 5-10, talking: holding one poster out, tapping the face on it.
Row 2: Juno, a street musician of about twenty: spiked hot-pink hair, a torn black jacket covered in tape, plum trousers, a battered cyan electric guitar slung low.
  Frames 1-4, standing: damping the strings, one foot tapping.
  Frames 5-10, talking: one hand off the guitar, pointing up at a dead amplifier.
Row 3: Miki, a teenager who lives at the arcade: bright aqua hair in a bun, an oversized blue bomber jacket with a white star badge, a clear yellow visor pushed up.
  Frames 1-4, standing: bouncing on the heels, fingers playing buttons that aren't there.
  Frames 5-10, talking: quick, proud gestures at head height.
Row 4: Kit, about nineteen, who runs a pirate radio station alone: spiky mint-green hair flattened by big taped headphones, a dark green jumper with a white badge, rolled sleeves.
  Frames 1-4, standing: nodding along to something only they can hear.
  Frames 5-10, talking: leaning in to a microphone that isn't there, one finger in the air.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: no hand, prop or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand and never disappears.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline, with the feet in the same place.
- Each frame is a small, even step from the one before, so the row loops smoothly.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. The same natural light on every frame.
- No weapons and nothing that glows.
- No stall, counter, wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

### People sheet 2: `art_source/npcs/centre_people/people_2.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: Mr. Arisugawa, in his sixties, very rich and only now ashamed of it: swept-back silver hair, a dark plum evening suit with a gold leaf pin.
  Frames 1-4, standing: holding a glass he isn't drinking from.
  Frames 5-10, talking: turning the leaf pin over between two fingers, eyes down.
Row 2: a gala guest in their forties: black hair in a high bun, a long crimson dress with a gold collar, a glass in one hand.
  Frames 1-4, standing: swaying a little to music.
  Frames 5-10, talking: a hand to the chest, sympathetic and not very interested.
Row 3: a young waiter: white jacket, black trousers, black bow tie, a tray held on the fingertips, scuffed outer-ward boots.
  Frames 1-4, standing: tray level, eyes on the floor.
  Frames 5-10, talking: leaning in, speaking behind the tray.
Row 4: a clinic receptionist in their thirties: brown hair in a perfect bun, a pale blue-white uniform, a cyan collar, a name badge.
  Frames 1-4, standing: hands folded, fixed pleasant smile.
  Frames 5-10, talking: a small bow of the head, one open hand, the same smile.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: no hand, prop or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand and never disappears.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline, with the feet in the same place.
- Each frame is a small, even step from the one before, so the row loops smoothly.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. The same natural light on every frame.
- No weapons and nothing that glows.
- No stall, counter, wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

---

## The cradle, tall screens, doors, train, walls, floors and sky (done)

Robb drew all five on 23 December 2026. They are in `art_source/tilesets/centre/` as `cradle.png`, `tall_screens_sheet.png`, `doors_train_sheet.png`, `surfaces_2_sheet.png` and `sky.png`. To change one, save it over the old one and run `python3 tools/slice_centre_set.py`. The boxes that say where each piece sits are at the top of that script. If a piece changes size, run the Blender builds again ([city-centre.md](dev/city-centre.md)).

### The clinic cradle

Everyone in these is a grown adult. Bed twelve uses the same picture with nobody in it, which the script draws.

```text
Create one 32-bit era pixel-art PROP for a cyberpunk city clinic (PlayStation 1 / Sega Saturn era), straight-on side view on a fully transparent background. One consistent chunky pixel size, hard edges, no soft glow, no words.

A long, low white medical pod, 2 metres long and about waist high, like a sleek hospital bed, not an incubator. A GROWN ADULT with dark hair lies flat on their back inside it, head on the left, feet reaching the right end, asleep under a pale sheet with the shoulders showing. The head is small next to the long body. A low curved clear hood over the whole length, a pale blue stripe along the side, a small green status light, short solid legs, no wheels. The whole pod is about twice as wide as it is tall.
```

### Sheet 6: tall street screens

Attach `references/lodestone-beacon/games/portraits/voss.png` for Voss's face. The words (HE SEES US ALL, NIGHT MODE, ZAP NOODLE, LIVE TONIGHT) are added afterwards.

```text
Create a 16:9 sheet of 32-bit era pixel-art VERTICAL VIDEO SCREENS for a rich cyberpunk city centre at night (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast shadows. One consistent chunky pixel size, hard edges, no soft glow. No words, letters or numbers anywhere.

Transparent background. EXACT LAYOUT: 1 ROW of 4 tall screens of identical size with clear gaps between them. Each is about 3 times as tall as it is wide, with a thin dark frame. Keep the picture in the top half and leave the bottom half a plain colour fade with nothing on it.
1 (tall_voss): the man from the attached portrait, charcoal hair streaked with silver, dark high collar, calm and kindly, looking slightly down at us, on deep violet fading to pink.
2 (tall_neon): a sleek pair of dark glasses with cyan light rings, on navy fading to cyan.
3 (tall_volt): a steaming cup of noodles struck by a cartoon lightning bolt, on orange fading to yellow.
4 (tall_music): a singer in silhouette at a microphone with sound waves behind, on hot pink fading to violet.
```

### Sheet 7: back doors, train and ticket gates

```text
Create a 16:9 sheet of 32-bit era pixel-art DOORS AND STATION PIECES for a rich cyberpunk city centre at night (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast shadows. One consistent chunky pixel size, hard edges, no soft glow. No words, letters or numbers anywhere.

Transparent background, clear gaps between pieces. EXACT LAYOUT: 2 ROWS.
Row 1 - three closed single doors of identical size, each 3 wide to 5 tall, flat bottom edge: a blue-grey steel service door with a small lit yellow window (door_service); a dark reddish-brown panelled wooden door with a brass handle (door_wood); a clean pale grey clinic ward door with a pale blue window (door_ward).
Row 2 - one long side view of part of a parked commuter train, a little more than twice as wide as tall: cream-grey body, one orange stripe, two warm lit windows and two pairs of doors, left and right ends cut straight so copies join into a longer train (train_side); a row of four waist-high steel ticket gates with small red lights and closed red barriers, about 5 wide to 2 tall (turnstiles).
```

### Sheet 8: walls and floors

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a rich cyberpunk city centre at night (PlayStation 1 / Sega Saturn era), at the largest resolution available. Flat, straight-on views, evenly lit, no perspective, no cast shadows. One consistent chunky pixel size, hard edges, no soft glow. No words, letters or numbers anywhere.

Fully opaque tiles with clear transparent gaps between them. Every tile repeats seamlessly on all four edges. EXACT LAYOUT: 2 ROWS of 3 tiles.
Row 1: deep violet games arcade wall with small scattered neon shapes in pink, cyan and yellow, square (arcade_wall); dark plum arcade carpet with looping pink and cyan curves, 2 wide to 1 tall (carpet); dark wine-red panelled ballroom wall with thin gold rails, 2 wide to 3 tall (gala_wall).
Row 2: polished mauve-grey marble with fine darker veins, 2 wide to 1 tall (marble); riveted grey steel quarantine barrier with a yellow and black hazard strip along the bottom, square (quarantine_wall); a pedestrian crossing seen from above, one worn off-white stripe on the left half and dark wet road on the right half, 5 wide to 8 tall (zebra).
```

### The night sky

```text
Create a 2:1 wide 32-bit era pixel-art NIGHT SKY PANORAMA for a rich cyberpunk city centre (PlayStation 1 / Sega Saturn era), at the largest resolution available. The left and right edges must join seamlessly. Top half: deep navy with a few small stars, falling through violet to layered purple and pink clouds lit from below by the city. A thin band of warm peach light sits exactly on the middle line. Bottom half: plain dark violet, fading darker, with nothing in it. One consistent chunky pixel size, hard edges, no soft blur. No buildings, no moon, no words.
```

---

## Style block (paste at the top of every character prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Draw big: a standing adult is at least 216 pixels tall on the sheet, and a child about 150.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```
