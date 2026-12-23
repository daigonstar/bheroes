# City Centre art still to make

Only what is missing. Checked against the game on 23 December 2026: every person, enemy and set piece in the ward is either painted or on this list. The ward is playable now with stand-ins, so do these in any order. What's finished is in [centre_art_done.md](centre_art_done.md).

**38 pictures to make: 31 people, 1 enemy (2 sheets) and 5 for the set.** Start with Chiyo, who carries the story, then the tall screens and the first few of the crowd.

### People (31, one sheet each)

| Done | Who | Save as |
|---|---|---|
| [ ] | Chiyo | `art_source/npcs/centre_chiyo/centre_chiyo.png` |
| [ ] | Chiyo, eleven years ago | `art_source/npcs/centre_chiyo_young/centre_chiyo_young.png` |
| [ ] | Sakura as a child | `art_source/npcs/centre_sakura_child/centre_sakura_child.png` |
| [ ] | Rei, the Back Lanes | `art_source/npcs/centre_rei/centre_rei.png` |
| [ ] | Juno, Hikari Crossing | `art_source/npcs/centre_juno/centre_juno.png` |
| [ ] | Miki, Silver Arcade | `art_source/npcs/centre_miki/centre_miki.png` |
| [ ] | Mr. Arisugawa, Skyline Gardens | `art_source/npcs/centre_arisugawa/centre_arisugawa.png` |
| [ ] | Haruto, Meridian Station | `art_source/npcs/centre_haruto/centre_haruto.png` |
| [ ] | Joss Arlen, bed four, Recovery | `art_source/npcs/centre_joss/centre_joss.png` |
| [ ] | The receptionist, clinic lobby | `art_source/npcs/centre_receptionist/centre_receptionist.png` |
| [ ] | The guard, clinic lobby | `art_source/npcs/centre_guard/centre_guard.png` |
| [ ] | The pawnbroker, Back Lanes | `art_source/npcs/centre_broker/centre_broker.png` |
| [ ] | A guest, Skyline Gardens | `art_source/npcs/centre_guest/centre_guest.png` |
| [ ] | Nozomi, the Interchange | `art_source/npcs/centre_nozomi/centre_nozomi.png` |
| [ ] | Gran, the Interchange | `art_source/npcs/centre_nozomi_gran/centre_nozomi_gran.png` |
| [ ] | Kit, Dead Air | `art_source/npcs/centre_kit/centre_kit.png` |
| [ ] | Stallholder in a mustard cap, the Night Market | `art_source/npcs/centre_stall_1/centre_stall_1.png` |
| [ ] | Stallholder with lilac hair, the Night Market | `art_source/npcs/centre_stall_2/centre_stall_2.png` |
| [ ] | A waiter, Skyline Gardens | `art_source/npcs/centre_waiter/centre_waiter.png` |
| [ ] | Passer-by: young woman | `art_source/npcs/centre_crowd_01/centre_crowd_01.png` |
| [ ] | Passer-by: office worker | `art_source/npcs/centre_crowd_02/centre_crowd_02.png` |
| [ ] | Passer-by: person in a cream coat and red scarf | `art_source/npcs/centre_crowd_03/centre_crowd_03.png` |
| [ ] | Passer-by: student | `art_source/npcs/centre_crowd_04/centre_crowd_04.png` |
| [ ] | Passer-by: person with a lilac bob | `art_source/npcs/centre_crowd_05/centre_crowd_05.png` |
| [ ] | Passer-by: man in his seventies | `art_source/npcs/centre_crowd_06/centre_crowd_06.png` |
| [ ] | Passer-by: delivery rider | `art_source/npcs/centre_crowd_07/centre_crowd_07.png` |
| [ ] | Passer-by: doctor off shift | `art_source/npcs/centre_crowd_08/centre_crowd_08.png` |
| [ ] | Passer-by: broad man | `art_source/npcs/centre_crowd_09/centre_crowd_09.png` |
| [ ] | Passer-by: person in a pink evening dress | `art_source/npcs/centre_crowd_10/centre_crowd_10.png` |
| [ ] | Passer-by: tall security-firm manager | `art_source/npcs/centre_crowd_11/centre_crowd_11.png` |
| [ ] | Passer-by: school student | `art_source/npcs/centre_crowd_12/centre_crowd_12.png` |

### Enemy (1, two sheets)

| Done | Who | Save as |
|---|---|---|
| [ ] | Rail-lancer, sheet 1 | `art_source/enemies/rail_lancer/rail_lancer_01.png` |
| [ ] | Rail-lancer, sheet 2 | `art_source/enemies/rail_lancer/rail_lancer_02_reactions.png` |

The rail-lancer is shared with Ward-7, and two of them are up here (the High Platform and the watching room). The prompt is in the [Ward-7 list](https://github.com/daigonstar/bheroes/blob/main/docs/ward7_art_prompts.md). The troopers, riot troopers, bruiser and drones already have finished art.

### The set (5 pictures)

| Done | Picture | Save as |
|---|---|---|
| [ ] | The clinic cradle | `art_source/tilesets/centre/cradle.png` |
| [ ] | Sheet 6: four tall street screens | `art_source/tilesets/centre/tall_screens_sheet.png` |
| [ ] | Sheet 7: three back doors, the train, the ticket gates | `art_source/tilesets/centre/doors_train_sheet.png` |
| [ ] | Sheet 8: six walls and floors | `art_source/tilesets/centre/surfaces_2_sheet.png` |
| [ ] | The night sky | `art_source/tilesets/centre/sky.png` |

**Nothing needed for:** the name signs and hanging shop signs (they are only words, written by a script in the game's own fonts), or the buildings, lifts and gondola, which are 3D.

---

## How to run the people

1. Attach your finished Renji sheet 1, for pixel size only.
2. Paste the **Style block**, then the person's block.
3. Save the PNG in the person's folder, which is already there with its `manifest.json`.
4. Pack: `python3 tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json`. The game uses it straight away, and the stand-in script leaves packed people alone.

The heights below are sizes in the game. **Draw them at least three times that tall**, so a 72 px person is 216 px or more on the sheet. Smaller drawings look soft.

Names, ages and looks are my suggestion. Change the CHARACTER line if you see someone differently.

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

## The set

Send me these when they're painted: each needs a small slicing script before the game can use it, like the earlier sheets did.

### The clinic cradle

The first drawing was a baby in a hospital incubator. Everyone in these is a grown adult, one of them in the ward's saddest scene, so the simple stand-in is still in the game. Send this one on its own.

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
