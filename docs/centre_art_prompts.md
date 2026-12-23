# City Centre art prompts (Nano Banana)

What the City Centre still needs from you. The ward is playable now with stand-ins, so you can do these in any order and each one drops in on its own.

**Start with these three**, because they are on screen the most or carry the story: **Chiyo**, **Director Shirane**, and the first few of the **crowd**.

| Who | Sheets | Stand-in today |
|---|---|---|
| Director Shirane (boss) | 4 | the Escort Sergeant, tinted white |
| Chiyo, young Chiyo, Sakura as a child | 3 | simple drawn figures (`tools/make_centre_people.py`) |
| Twelve passers-by | 12 small ones | the same |
| Sixteen people with something to say | 16 small ones | the same |
| Screens, shopfronts, signs and surfaces | 5 | drawn by `tools/make_centre_textures.py` |

The buildings, lifts and gondola are 3D and need nothing.

## How to run them

1. Attach your finished Renji sheet 1, for pixel size only. For a second sheet of the same person attach **their finished sheet 1** too.
2. Paste the **Style block**, then the person's block.
3. Save the PNG in the person's folder, which is already there with its `manifest.json`: `art_source/npcs/<id>/<id>.png`.
4. Pack: `python3 tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json`. The game uses it straight away, and the stand-in script leaves packed people alone.

Names, ages and looks are my suggestion. Change the CHARACTER line if you see someone differently.

---

## Style block (paste at the top of every character prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

---

## Director Shirane (`clinic_director`, 112 px, boss)

Save the four sheets in `art_source/enemies/clinic_director/`, then run `python3 tools/pack_hero_sheets.py art_source/enemies/clinic_director/manifest.json`. Then open `scenes/enemies/clinic_director.tscn`, set **Sprite Sheet** to `res://assets/enemies/clinic_director/anims.json` and **Tint** to white.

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

## Chiyo (`centre_chiyo`, 64 px)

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

## Chiyo, eleven years ago (`centre_chiyo_young`, 66 px)

Attach the finished Chiyo sheet as well.

```text
CHARACTER: the SAME woman as the attached Chiyo sheet, about sixty years old. Same face and same wooden hairpin, dark hair going grey at the temples in the same low bun, straight-backed. A deep violet kimono with a gold sash, sleeves tied back for work with a cord. No weapons, no glowing parts.

EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - idle, looping (6): standing with hands folded, slow breathing. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): both hands held out in front at waist height, tying a cord round someone's wrist, fingers moving gently.
Row 3 - walk, looping (8): quick, quiet, practised steps.
Draw no wall, floor or second person.
```

## Sakura as a child (`centre_sakura_child`, 46 px)

Attach your finished Sakura sheet 1 for her colours.

```text
CHARACTER: Sakura from the attached sheet as a child of about eight. Same hair colour, cut in a short bob, same eyes. A white cotton practice jacket and dark red practice trousers, bare feet, small plasters on two fingers. Stubborn, tired, trying not to show it. Fully clothed, unhurt, no weapon, no glowing parts.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing still, one hand holding the other wrist, slow breathing, one blink. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): looking up, holding one hand out palm up.
Draw no wall, floor or second person.
```

---

## The crowd on Hikari Crossing

Twelve passers-by, one sheet of 26 frames each. They stand behind the hero, so shapes and colours matter more than faces. The game picks from every folder called `centre_crowd_01`, `_02` and so on, so you can stop after any number, or add a thirteenth.

Paste the Style block, then this with one CHARACTER line from the table:

```text
CHARACTER: <the line from the table>. An ordinary, comfortable city person on a night out. No weapons, no glowing parts except a phone screen. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - idle, looping (6): waiting at a crossing, small weight shift. Frame 1 is a plain upright standing pose.
Row 2 - walk, looping (8): relaxed city walk.
Row 3 - look, looping (6): head tipped back, looking up at a giant screen, face lit from above.
Row 4 - phone, looping (6): looking down at a phone held at chest height, thumb moving.
Draw no wall, floor or other people.
```

| id | Height | CHARACTER line |
|---|---|---|
| `centre_crowd_01` | 68 px | young woman, long dark hair, short rose-pink coat, cream handbag, navy trousers |
| `centre_crowd_02` | 72 px | office worker in a navy suit with a gold tie, short black hair, thin briefcase |
| `centre_crowd_03` | 66 px | person with a brown bob in a long cream coat and a big red scarf |
| `centre_crowd_04` | 70 px | student with spiky black hair, teal jacket, white headphones round the neck |
| `centre_crowd_05` | 66 px | person with a lilac bob, violet jacket, yellow shoulder bag, platform shoes |
| `centre_crowd_06` | 64 px | man in his seventies, long grey coat, pale blue scarf, walking cane, slight stoop |
| `centre_crowd_07` | 70 px | delivery rider in an orange jacket and white cap, blue work trousers |
| `centre_crowd_08` | 70 px | doctor off shift, long white coat over dark clothes, long auburn hair, clip-on badge |
| `centre_crowd_09` | 72 px | broad man in a dark green quilted jacket, short dark hair, shopping bag |
| `centre_crowd_10` | 64 px | person with a blonde bun in a bright pink evening dress with a white collar |
| `centre_crowd_11` | 74 px | tall security-firm manager in a dark blue suit, cyan tie, shaved head, earpiece |
| `centre_crowd_12` | 60 px | school student with a black bob, light blue uniform jacket, satchel; this one also appears alone at the end of the chapter, the only person still looking at the footage |

---

## People with something to say

One small sheet each, 12 frames. Paste the Style block, then this with the two lines from the table:

```text
CHARACTER: <the line from the table>. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): <idle>. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): <talk>.
Draw no stall, counter, wall or floor.
```

| id | Who, where | Height | CHARACTER line | Idle | Talk |
|---|---|---|---|---|---|
| `centre_rei` | Rei, the Back Lanes | 66 px | Rei, late twenties, who puts up posters of missing people: dark bob, a mustard rain jacket, paste-stained gloves, a roll of posters under one arm | shifting the roll of posters, glancing both ways | holding one poster out, tapping the face on it |
| `centre_juno` | Juno, Hikari Crossing | 70 px | Juno, a street musician of about twenty: spiked hot-pink hair, a torn black jacket covered in tape, plum trousers, a battered cyan electric guitar slung low | damping the strings, one foot tapping | one hand off the guitar, pointing up at a dead amplifier |
| `centre_miki` | Miki, Silver Arcade | 64 px | Miki, a teenager who lives at the arcade: bright aqua hair in a bun, an oversized blue bomber jacket with a white star badge, a clear yellow visor pushed up | bouncing on the heels, fingers playing buttons that aren't there | quick, proud gestures at head height |
| `centre_arisugawa` | Mr. Arisugawa, Skyline Gardens | 72 px | Mr. Arisugawa, in his sixties, very rich and only now ashamed of it: swept-back silver hair, a dark plum evening suit with a gold leaf pin | holding a glass he isn't drinking from | turning the leaf pin over between two fingers, eyes down |
| `centre_haruto` | Haruto, Meridian Station | 70 px | Haruto, about forty, a former train driver: short brown hair, a long slate coat, an orange knitted scarf, an old rail company cap in one hand | head tilted, listening to a wall | one finger raised for quiet, then knocking on the air three times |
| `centre_joss` | Joss Arlen, bed four, Recovery | 72 px | Joss Arlen, a broad dock crane fitter in his forties who has been very ill: cropped hair, hollow cheeks, an orange work jacket with a dock crew patch over a hospital gown and grey trousers | swaying slightly, staring straight ahead, lips just moving | blinking, looking at his own hands, then up |
| `centre_receptionist` | the receptionist, clinic lobby | 68 px | a clinic receptionist in their thirties: brown hair in a perfect bun, a pale blue-white uniform, a cyan collar, a name badge | hands folded, fixed pleasant smile | a small bow of the head, one open hand, the same smile |
| `centre_guard` | the guard, clinic lobby | 74 px | a clinic security guard: clean white armour vest over a blue-grey uniform, a white helmet with a cyan visor, hands behind the back, unarmed | perfectly still, one slow turn of the head | one flat palm raised: this way is closed |
| `centre_broker` | the pawnbroker, Back Lanes | 68 px | a pawnbroker in their sixties: white hair under a green cap, a brown cardigan with a brass loupe on a chain, broad and slow | polishing the loupe on a sleeve | holding something small up to the light, then lowering it |
| `centre_guest` | a guest, Skyline Gardens | 70 px | a gala guest in their forties: black hair in a high bun, a long crimson dress with a gold collar, a glass in one hand | swaying a little to music | a hand to the chest, sympathetic and not very interested |
| `centre_nozomi` | Nozomi, the Interchange | 50 px | Nozomi, a child of about nine from Cinder-Ward who has never been past the wall until today: dark bob, an orange raincoat too big for them, a cream scarf, mended boots, a smooth stone in one hand | up on tiptoe to see further, then down again | both arms out, telling a story much bigger than they are |
| `centre_nozomi_gran` | Gran, the Interchange | 62 px | Gran, in her seventies, Nozomi's grandmother: white hair in a bun, a long moss-green coat with an orange lining, a little stooped, a cloth bundle at her feet | hands folded, looking slowly around the station | a small nod, one hand resting on the air at a child's height |
| `centre_kit` | Kit, Dead Air | 68 px | Kit, about nineteen, who runs a pirate radio station alone: spiky mint-green hair flattened by big taped headphones, a dark green jumper with a white badge, rolled sleeves | nodding along to something only they can hear | leaning in to a microphone that isn't there, one finger in the air |
| `centre_stall_1` | stallholder, the Night Market | 68 px | a stallholder in their fifties: a mustard flat cap, a rust-red apron over a grey jumper, broad, rolled sleeves | wiping hands on the apron | holding out something wrapped in paper |
| `centre_stall_2` | stallholder, the Night Market | 66 px | a stallholder in their sixties: pale lilac hair in a bun, a long navy work coat with an orange collar, pockets full of tools | arms folded, watching the lane | tapping a palm: that's the price |
| `centre_waiter` | a waiter, Skyline Gardens | 70 px | a young waiter: white jacket, black trousers, black bow tie, a tray held on the fingertips, scuffed outer-ward boots | tray level, eyes on the floor | leaning in, speaking behind the tray |

---

## Screens, shops, signs and surfaces

These are the pictures on the 3D set. Each one in the game is a PNG in `assets/textures/centre/`. Send me a finished sheet and I'll slice it, or crop each piece yourself and save it over the PNG of the same name **at the same pixel size**. Nothing needs rebuilding.

Image tools often misspell words. If a sign comes out wrong, keep the picture and leave the words to me, or keep the one that is in the game.

### Sheet 1: the big screens

| File | Pixels |
|---|---|
| `screen_voss.png` | 176 x 100 |
| `screen_cure.png` | 176 x 100 |
| `screen_soda.png` | 176 x 100 |
| `screen_fund.png` | 176 x 100 |
| `screen_truth.png` | 176 x 100 |
| `screen_wanted.png` | 176 x 100 |

```text
Create a 16:9 sheet of six 32-bit era pixel-art GIANT VIDEO BILLBOARD PICTURES for a glamorous cyberpunk city crossing (PlayStation 1 / Sega Saturn era). Flat, straight-on, each one a wide rectangle of exactly the same size (16:9), with clear transparent gaps. One consistent chunky pixel size, hard edges, faint horizontal scan lines, bright and glossy, no real brands.

EXACT LAYOUT: 2 ROWS of 3:
Row 1: a calm, handsome, silver-haired technology founder in a high dark collar, facing the viewer like a saint, violet and pink rings behind the head, room for words on the right (screen_voss); a clean blue medical cross in a ring on pale cyan, room for words (screen_cure); a fizzing can of soda on orange and pink with bubbles (screen_soda).
Row 2: a green and dark blue charity progress bar nearly full, with small hearts (screen_fund); dim security-camera footage of rows of people lying still in white beds under violet cables, room for words at the bottom (screen_truth); a red wanted screen with four dark head-and-shoulders silhouettes on white cards and a red band across the bottom (screen_wanted).
```

### Sheet 2: shopfronts

| File | Pixels |
|---|---|
| `shop_clothes.png` | 112 x 62 |
| `shop_cafe.png` | 112 x 62 |
| `shop_screens.png` | 112 x 62 |
| `shop_sweets.png` | 112 x 62 |
| `clinic_doors.png` | 64 x 54 |
| `reception.png` | 120 x 26 |

```text
Create a 16:9 sheet of 32-bit era pixel-art SHOPFRONTS for a rich, spotless cyberpunk shopping street at night (PlayStation 1 / Sega Saturn era). Straight-on side views, transparent background, clear gaps, one consistent chunky pixel size, hard edges, warm light inside the windows, no real brands. A door in them is a little taller than a person.

EXACT LAYOUT: 2 ROWS of 3:
Row 1: fashion shop with three mannequins behind glass, plum sign band (shop_clothes); cafe with two people at a window bar, hanging lamps, brown sign band (shop_cafe); electronics shop with a wall of small coloured displays, blue sign band (shop_screens).
Row 2: sweet shop with shelves of jars, raspberry sign band (shop_sweets); wide frosted blue automatic clinic doors in a white frame (clinic_doors); long white clinic reception desk with a pale blue stripe (reception).
```

### Sheet 3: the arcade, the lanes and the clinic

| File | Pixels |
|---|---|
| `claw_pink.png` | 28 x 44 |
| `claw_blue.png` | 28 x 44 |
| `cabinet_a.png` | 24 x 40 |
| `cabinet_b.png` | 24 x 40 |
| `cabinet_c.png` | 24 x 40 |
| `capsule_machines.png` | 48 x 36 |
| `pawn_shelves.png` | 72 x 48 |
| `missing_posters.png` | 64 x 44 |
| `cradle.png` | 56 x 42 |
| `line_spool.png` | 30 x 26 |

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a cyberpunk city (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each separate with generous empty space. One consistent chunky pixel size, hard edges, no soft glow, no readable words, no real brands.

EXACT LAYOUT: 2 ROWS of 5:
Row 1: pink claw machine full of plush bears (claw_pink); the same machine in blue (claw_blue); three different upright arcade cabinets seen from the front, purple, red and teal (cabinet_a, cabinet_b, cabinet_c).
Row 2: a wall of six round capsule-toy machines (capsule_machines); pawnshop shelves crowded with clocks, a violin, a tea set and lamps (pawn_shelves); a patch of brick wall covered with overlapping paper posters of faces (missing_posters); a white hospital cradle with a curved clear hood and a person asleep under a sheet, seen from the side (cradle); a steel spool wound with thick violet cable (line_spool).
```

### Sheet 4: gardens and trees

| File | Pixels |
|---|---|
| `tree_lights.png` | 56 x 84 |
| `plum_tree.png` | 56 x 84 |
| `planter.png` | 48 x 24 |
| `hedge.png` | 64 x 32 |
| `garden_house.png` | 160 x 76 |
| `stone_lantern.png` | 22 x 36 |
| `bench.png` | 52 x 20 |

```text
Create a 16:9 sheet of 32-bit era pixel-art GARDEN PIECES (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each separate with generous empty space. One consistent chunky pixel size, hard edges, no soft glow.

EXACT LAYOUT: 2 ROWS:
Row 1 (4): a full round city tree threaded with tiny warm lights (tree_lights); an old plum tree in full pink blossom, bent trunk (plum_tree); a long dark planter with low clipped shrubs (planter); a stone garden lantern, lit (stone_lantern).
Row 2 (3): a long, wealthy traditional Japanese house wall with paper screens glowing amber and a deep tiled eave (garden_house); a seamless square of clipped dark green hedge (hedge); a slatted wooden city bench (bench).
```

### Sheet 5: surfaces (done)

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
