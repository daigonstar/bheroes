# Flooded metro art prompts (Nano Banana 3)

What Chapter 3 still needs from you. The ward is playable now with stand-ins from the Lodestone references, so do these in any order; each one drops in on its own. The Arch-Cantor is finished: all three sheets are in the game.

Your Arch-Cantor sheet 1 set the look of the Glass Choir: cream robes with gold edging and purple trim. The prompts below now ask for that instead of near-black violet.

| Character | id | Height | Sheets | Frames | Stand-in today |
|---|---|---|---|---|---|
| The Arch-Cantor (boss) | `arch_cantor` | 112 px | 3, all done | 0 left | none, painted and in the game |
| Choir zealot | `choir_zealot` | 72 px | 2 | 40 | `s1_choir.png` |
| Choir chanter | `choir_chanter` | 70 px | 2 | 43 | `s1_choir.png` |
| Astrella (story scene) | `astrella` | 72 px | 1 | 22 | `astrella.png` |

Nine people, three kneelers and two environment sheets are further down. The station, trains, water, server hall and shrine are 3D and need nothing.

## How to run them

1. For each character, make **sheet 1 first** with the reference image under it attached. For later sheets attach **your finished sheet 1** too, so the size, colours and outline stay the same.
2. Paste the **Style block**, then the character block, then the sheet's **Layout block**.
3. Save the PNGs next to the character's `manifest.json` (already made, in `art_source/enemies/<id>/`, or `art_source/npcs/<id>/` for Astrella and the people) with the file names given.
4. Pack: `python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json`. The game uses it straight away.
5. The Arch-Cantor's sheets go in `art_source/enemies/arch_cantor/originals/` instead. Run `python3 tools/clean_cantor_sheet.py` before packing: it takes the loose specks and glow off, and stops making the borrowed poses once your sheet is there. Then set that sheet's `ref_ratio` in the manifest so the size matches sheet 1 (the packer prints a scale for each sheet; it should be about the same for all three).

Frame 1 of every attack row is the **anticipation pose**: the game holds it during the wind-up. It is how the player knows what is coming, so keep it clear.

---

## Style block (paste at the top of every character prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: worn cream cloth with purple trim, tarnished gold and steel, mirror chrome, cold blue shadows and thin violet rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

---

## The Arch-Cantor (`arch_cantor`, 112 px)

Attach: your finished sheet 1, `art_source/enemies/arch_cantor/originals/arch_cantor_01.png`. Sheet 1 (idle, walk and the two tolls) is done. So are sheets 2 and 3, which `tools/build_cantor_sheets.py` gets ready from the paintings. Their prompts stay here in case one needs redoing.

```text
CHARACTER: the Arch-Cantor, exactly as on the attached sheet. The WHOLE face is one smooth mirrored chrome mask with no eyes, mouth or features at all, inside a cream hood. A tall crown of gold and purple crystal. Long cream robes with patterned gold edging, a purple collar, belt and centre panel, and a loose purple sash. Purple gloves, dark boots. Carries a great two-pronged tuning fork of violet crystal on a dark staff, with one thin ring of light round the prongs. The staff is always gripped in a closed hand unless a row says otherwise: it never floats beside an open hand. Calm, gentle, wrong. Accent colour: violet light on the fork only, with no soft glow around it.
```

**Sheet 2** (`arch_cantor_02.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (34 sprites), left to right:
Row 1 - procession (7): 1-2 fork levelled like a lance, body leaning back (anticipation, held), 3-5 a long forward glide with the fork straight out, robes streaming, 6-7 drifting to a stop.
Row 2 - shards (6): 1-3 free hand draws slivers of mirror out of the air beside the mask (anticipation), 4-5 hand flicked forward, 6 lowered. Draw no flying shards: the game draws them.
Row 3 - sink (6): 1-2 arms folded over the chest, 3-6 sinking straight down until only the crown is left.
Row 4 - rise (7): 1-2 only the crown and the tips of the fork showing (anticipation), 3-4 bursting straight up with the fork overhead, 5-7 settling.
Row 5 - refrain, looping (8): both arms raised, fork floating upright in front of the body, head tipped back, singing. Swaying in time.
```

**Sheet 3** (`arch_cantor_03_reactions.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (14 sprites), left to right:
Row 1 - hurt (2): mask knocked aside, then turned slowly back.
Row 2 - stagger, looping (6): bent over the fork, one hand feeling along the edge of the mask, a crack across the chrome.
Row 3 - ko (6): the fork falls, the figure sinks to its knees, the crown slips off, the hands come up to the mask and stay there. Last frame: kneeling, still, hands over the face. Alive.
```

The Cantor is beaten, not killed, so the last frame has to read as somebody kneeling, not a body.

## Choir zealot (`choir_zealot`, 72 px)

Attach: your finished Arch-Cantor sheet 1, for the cloth, the colours and the pixel size, and `references/lodestone-beacon/games/streets/assets/enemies/s1_choir.png` for the split face.

```text
CHARACTER: a Glass Choir zealot, an ordinary person who volunteered. A plain hooded cream robe with a narrow purple trim, wet and grey to the knee, with a purple rope belt: a poor copy of the Arch-Cantor's, with no gold, no crown and no pattern. The side of the face towards us is smooth mirrored chrome with no features; the far side is a tired human face, just visible. Chrome plates on the forearms. Holds a staff that ends in a two-pronged tuning fork. Accent colour: violet between the prongs only.
```

**Sheet 1** (`choir_zealot_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - idle, looping (6): standing in shallow water, staff upright, head tilted as if listening to something. The whole body sways a little.
Row 2 - walk, looping (8): slow gliding step, robe hem dragging, staff used like a walking stick.
Row 3 - thrust (7): 1-2 staff drawn far back level with the ear, knees bent (anticipation, must be very clear), 3-4 a long straight lunge with the two-pronged tip, arms fully stretched, 5-7 drawn back to standing.
Row 4 - pulse (6): 1-3 staff struck upright on the ground, both prongs shaking, head bowed (anticipation), 4 free hand opens towards the right, 5-6 hand lowered. Draw no ring or beam: the game draws it.
```

**Sheet 2** (`choir_zealot_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (13 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch, the chrome half of the face catching the light.
Row 2 - stagger, looping (5): reeling, staff used to stay up, one hand over the human half of the face.
Row 3 - launched, looping (2): knocked into the air, robe trailing, staff still in one hand.
Row 4 - ko (4): drops to the knees, the staff falls, folds forward and lies still on one side. No blood.
```

## Choir chanter (`choir_chanter`, 70 px)

Attach: your finished zealot sheet 1.

```text
CHARACTER: a Glass Choir chanter, the voice at the back. Same order and same cream cloth as the attached zealot, but no staff: a taller hood, a wide purple collar with a small grille at the throat, very long sleeves that hide the hands. It must be easy to tell from a zealot at a glance, so make the outline wide at the sleeves and collar. Accent colour: violet light behind the throat grille only.
```

**Sheet 1** (`choir_chanter_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (6): hands folded in the sleeves, head bowed, lips of the human half moving.
Row 2 - walk, looping (8): small backward-leaning steps, as if carried along.
Row 3 - chant_windup, looping (6): arms rising slowly to the sides, head tipping back, sleeves hanging, swaying.
Row 4 - chant (4): 1 arms thrown wide, mouth open, 2-4 arms slowly lowered.
Row 5 - shove (6): 1-2 both hands drawn back to the chest (anticipation), 3 both palms pushed out hard, 4-6 recover.
```

**Sheet 2** (`choir_chanter_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (13 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch, the chrome half of the face catching the light.
Row 2 - stagger, looping (5): reeling, staff used to stay up, one hand over the human half of the face.
Row 3 - launched, looping (2): knocked into the air, robe trailing, staff still in one hand.
Row 4 - ko (4): drops to the knees, the staff falls, folds forward and lies still on one side. No blood.
```

The chanter has no staff, so in sheet 2 leave the staff out.

## Astrella (`astrella`, 72 px)

She is on screen for about a minute, and has to look like she belongs to a different world from everybody else. Attach: `references/characters/astrella.png`.

```text
CHARACTER: Astrella, the last Astral Mage, a tall grown woman with a full, hourglass figure, her tunic closed to the neck. Match the attached model sheet exactly for face and outfit: long deep purple hair in loose waves, swept back at the crown, with a large pale gold crescent moon standing on top of her head (Robb's choice: take hair and moon from `art_source/npcs/astrella/originals/astrella_01_older.png`, not from the model sheet), a midnight-indigo hooded cloak with gold filigree edging and starlight in its lining, a violet tunic, dark leggings, violet boots. She holds a slim silver staff with an eight-pointed crystal star in the hand away from the viewer, upright and close to her body. That hand grips it in every sprite: the staff never floats. No chrome, no wires, no grime: she is the only clean thing in the picture. Ancient, calm, not unkind. Her feet never touch the ground. Accent colour: pale gold and violet starlight in the lining of the cloak only.
```

**Sheet 1** (`astrella_01.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (22 sprites), left to right:
Row 1 - idle, looping (8): floating just above the ground, cloak and hair drifting, one hand slightly raised. Eyes open. Unhurried.
Row 2 - super (8): 1-3 one hand lifted slowly, fingers opening, chin down (anticipation), 4-5 the hand turned over in one small gesture, cloak thrown back by the force, 6-8 the hand lowered. Draw no stars: the game draws them.
Row 3 - victory, looping (6): two fingers held out towards someone lower than she is, as if touching their forehead. Almost a smile.
```

---

## Environment sheet 1: surfaces

**Both environment sheets are drawn and in the game.** The prompts stay here in case you want to redraw one: save it over `art_source/metro/metro_surfaces.png` or `metro_props.png` and run `python3 tools/slice_metro.py` ([how](dev/metro.md#change-how-it-looks)). These become the textures on the 3D walls and floors.

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a flooded underground metro station taken over by a cult (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, limited palette, gritty and damp.

EXACT LAYOUT: 4 ROWS of 4 tiles with clear transparent gaps. Every tile must repeat seamlessly on all four edges:
Row 1: grey-green glazed station tile in a brick bond with one teal band, a few tiles missing (station_tile); warm sand tile with a brick-red band (concourse_tile); cream tile with a deep blue band (halt_tile); worn grey platform paving seen from above (platform_slab).
Row 2: bolted cast-iron tunnel rings with rust and lime streaks (tunnel_ring); dark track ballast (ballast); still black water with short broken violet and cold blue reflections (black_water); wet green-grey brick with three pale tide lines (pump_wall).
Row 3: dark violet-grey concrete with thin conduits running up it like organ pipes (nave_wall); large dark violet-grey floor slabs (nave_floor); polished chrome plates with blurred dark reflections (mirror); ribbed rubber train floor (car_floor).
Row 4: side of an old grey train car with a blue stripe, dark windows and a double door (car_side); inside wall of the same car, cream panels, windows with black water outside (car_inside). These two repeat left and right only.
```

## Environment sheet 2: props and signs

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a flooded underground metro station (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each prop separate with generous empty space. One consistent chunky pixel size, hard edges, limited palette, no soft glow. The only words allowed are the ones in quotes.

EXACT LAYOUT: 4 ROWS:
Row 1 (6): black server rack with violet lights (rack_violet); the same with cold blue and a few red lights (rack_cold); loops of thick black cable hanging from above (cables); a row of melted white candles with violet flames (candles); long violet banner with a face that is half mirror and half shadow above a tuning fork (fork_banner); wooden shelves of small glowing glass tubes in many colours (reed_shelf).
Row 2 (6): old ticket machine (ticket_machine); turnstile with a red light (turnstile); round station clock on a bracket stopped at 11:44 (station_clock); enamel map of one train line with eight stops, no words (line_map); a board with coloured string pinned out like a rail map (string_map); a bedroll on a pallet (bed_roll).
Row 3 (2): a washing line with six pieces of clothing (washing); a wide panel of hand-painted night sky with three constellations joined by thin lines (painted_sky).
Row 4 (6): signs: blue "LINE 3" (sign_line3); amber "LINE 4" (sign_line4); yellow "WAY OUT" (sign_way_out); cream "MERIDIAN HALT" (sign_meridian_halt); orange "SOUP" (sign_soup); green "PUMPS" (sign_pumps).
```

---

## People of the metro

Small stand-ins made by `tools/make_metro_people.py` are in the game now. One sheet each, 12 frames. Save each as `art_source/npcs/<id>/<id>.png`, then run `python3 tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json`.

| Person | id | Where they are | Height |
|---|---|---|---|
| Otta | `metro_otta` | stationmaster, the Dry Concourse | 70 px |
| Remy | `metro_remy` | ten years old, mapmaker | 52 px |
| Ives | `metro_ives` | painter of the ceiling | 70 px |
| Pell | `metro_pell` | keeper of the pumps | 70 px |
| Marn | `metro_marn` | waiting in the Robing Cars | 68 px |
| The soup cook | `metro_folk_1` | at the stall | 68 px |
| A sleepless neighbour | `metro_folk_2` | on the Concourse | 68 px |
| The reader | `metro_folk_3` | reads to the children | 66 px |
| A teenager | `metro_folk_4` | by the fire drum | 66 px |

Attach your finished Renji sheet 1 for pixel size only, paste the **Style block** from the top of this page, then one of these. Their names, ages and looks are my suggestion: change the CHARACTER line if you see them differently.

### Otta

```text
CHARACTER: Otta, a stationmaster somewhere past sixty, straight-backed in an old navy uniform greatcoat with brass buttons, polished though everything else is worn. A peaked cap, grey hair, a silver whistle on a chain. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing at ease, weight on the heels, a glance at an old wristwatch on frame 5. One blink.
Row 2 - talk, looping (6): one gloved hand lifted as if to hold back a crowd, then a polite nod.
Draw no walls, floor or furniture other than what is named above.
```

### Remy

```text
CHARACTER: Remy, a bright, restless ten-year-old in an oversized orange jumper with the sleeves rolled up. Messy brown hair, plasters on both knees, coloured string wound round one wrist. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): rocking on the toes, winding string round a finger. One blink.
Row 2 - talk, looping (6): pointing at things on the floor, both arms suddenly wide.
Draw no walls, floor or furniture other than what is named above.
```

### Ives

```text
CHARACTER: Ives, a tall, stooped, soft-eyed person around seventy with long white hair tied back and blue paint on every finger. A long grey smock, a brush behind the ear. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): looking up at the ceiling, head slowly turning, then down again. One blink.
Row 2 - talk, looping (6): tracing a shape in the air with one finger.
Draw no walls, floor or furniture other than what is named above.
```

### Pell

```text
CHARACTER: Pell, a broad, bald, tired mechanic around fifty in oiled green waders and rubber gloves. A big wrench through the belt, a rag over one shoulder. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): listening with the head on one side, wiping the hands on the rag. One blink.
Row 2 - talk, looping (6): shrugging, then one thumb jerked over the shoulder.
Draw no walls, floor or furniture other than what is named above.
```

### Marn

```text
CHARACTER: Marn, a worn-out person around forty, dark hair in a loose bun going grey at the front. A long rust-red coat, a folded blanket held against the chest. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): holding the blanket, looking to one side at someone sitting there. One blink.
Row 2 - talk, looping (6): speaking quietly to that side, then lifting the face to the front.
Draw no walls, floor or furniture other than what is named above.
```

### The soup cook

```text
CHARACTER: a cheerful cook in a mustard dress and a stained apron, sleeves pushed up, hair in a bun, holding a ladle. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): stirring slowly. One blink.
Row 2 - talk, looping (6): waving the ladle to make a point.
Draw no walls, floor or furniture other than what is named above.
```

### A sleepless neighbour

```text
CHARACTER: someone in a long blue-grey coat and a knitted red scarf, dark bobbed hair, socks and no shoes. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): arms folded, shifting from foot to foot. One blink.
Row 2 - talk, looping (6): rubbing one eye, then a small wave.
Draw no walls, floor or furniture other than what is named above.
```

### The reader

```text
CHARACTER: an elderly person in a plum cardigan with half-moon glasses, holding a battered book. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): turning a page. One blink.
Row 2 - talk, looping (6): reading aloud with one finger raised.
Draw no walls, floor or furniture other than what is named above.
```

### A teenager

```text
CHARACTER: a teenager in a teal work jacket too big in the shoulders, spiky black hair, hands always near the fire. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): warming the hands. One blink.
Row 2 - talk, looping (6): laughing, then looking back at the fire.
Draw no walls, floor or furniture other than what is named above.
```

### The kneelers

The people on their knees in the server hall. One picture each, 8 frames in one row, about 46 px tall kneeling. Attach your finished zealot sheet 1.

`metro_kneeler_1` (`metro_kneeler_1.png`)
```text
CHARACTER: somebody kneeling in shallow water, seen from the side, in a plain cream robe with a purple trim, hands pressed together. Hood up. Half the face is smooth mirrored chrome, the other half an ordinary tired human face. No weapon.

EXACT LAYOUT: 1 HORIZONTAL ROW (8 sprites), left to right:
Row 1 - idle, looping (8): swaying slowly forward and back, lips moving. Knees never move.
```

`metro_kneeler_2` (`metro_kneeler_2.png`)
```text
CHARACTER: somebody kneeling in shallow water, seen from the side, in a plain cream robe under a plum shawl, hands open on the knees. Hood up. Half the face is smooth mirrored chrome, the other half an ordinary tired human face. No weapon.

EXACT LAYOUT: 1 HORIZONTAL ROW (8 sprites), left to right:
Row 1 - idle, looping (8): swaying slowly forward and back, lips moving. Knees never move.
```

`metro_kneeler_3` (`metro_kneeler_3.png`)
```text
CHARACTER: somebody kneeling in shallow water, seen from the side, in a plain cream robe gone grey with damp, head bowed low. Hood up. Half the face is smooth mirrored chrome, the other half an ordinary tired human face. No weapon.

EXACT LAYOUT: 1 HORIZONTAL ROW (8 sprites), left to right:
Row 1 - idle, looping (8): swaying slowly forward and back, lips moving. Knees never move.
```
