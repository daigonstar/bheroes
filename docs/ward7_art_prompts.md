# Ward-7 art prompts (Nano Banana 3)

What Ward-7 still needs from you. The stage is playable now with stand-ins from the Lodestone references, so you can do these in any order, and each one drops in on its own.

| Character | id | Height | Sheets | Frames | Stand-in today |
|---|---|---|---|---|---|
| Red Circuit samurai | `red_samurai` | 72 px | 3 | 56 | `s1_shinobi.png` |
| Rail-lancer | `rail_lancer` | 72 px | 2 | 37 | `s1_trooper.png` |
| Relay captain (boss) | `relay_captain` | 112 px | 4 | 73 | `s1_boss_shinobi.png` |
| Kuro (arrival only) | `kuro` | 72 px | 1 | 20 | `kuro.png` |
| Volt (arrival only) | `volt` | 72 px | 1 | 20 | `volt.png` |

The two environment sheets at the end are done: they are in `art_source/ward7/` and `tools/slice_ward7.py` cuts them up. Moving platforms, the rail-lance on the mast and the whole set are 3D and need nothing.

## How to run them

1. For each character, generate **sheet 1 first** with the reference image under it attached. For later sheets attach **your finished sheet 1** too, so scale, palette and outline stay locked.
2. Paste the **Style block**, then the character block, then the sheet's **Layout block**.
3. Save the PNGs next to the character's `manifest.json` (already made, in `art_source/enemies/<id>/`) with the file names given.
4. Pack: `python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json`. It writes `assets/enemies/<id>/`, and the game uses it straight away.
5. Add the id to `PACKED` near the bottom of `tools/build_placeholder_sprites.py`, so that script can't put the stand-in back over your art.

Frame 1 of every attack row is the **anticipation pose**: the game holds it during the wind-up. It is how the player knows what is coming, so keep it clear.

---

## Style block (paste at the top of every character prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: charcoal and oxblood cloth, dull steel, near-black undersuits, warm red rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

---

## Red Circuit samurai (`red_samurai`, 72 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_shinobi.png`.

```text
CHARACTER: a Red Circuit samurai, a rooftop gang blade running stolen reflex ware. Lean and fast. Charcoal armour plates laced with dull red cord over a black undersuit, a smooth faceplate with one thin red visor line, a tattered short waist cloth, and a single katana whose edge glows red. Thin red circuit traces run from the temples down the neck. Accent colour: red (visor, blade edge, traces).
```

**Sheet 1** (`red_samurai_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - idle, looping (6): low ready stance, blade held out to the side, restless little weight shifts, never quite still.
Row 2 - walk, looping (8): quick crouched run, blade trailing behind, feet barely lifting.
Row 3 - guard, looping (4): formal parry stance, blade upright in front of the face in both hands, a bright glint sliding up the edge from hilt to tip across the 4 frames.
Row 4 - cut_1 (5): 1 blade drawn back over the shoulder (anticipation), 2-3 fast downward diagonal cut with a thin red arc, 4-5 blade low, ready to turn.
Row 5 - cut_2 (4): 1 blade low behind the hip (anticipation), 2-3 rising return cut, 4 blade high.
```

**Sheet 2** (`red_samurai_02.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (17 sprites), left to right:
Row 1 - cut_3 (7): 1 deep wind-up, body coiled (anticipation), 2-4 full spinning cut at chest height with a wide red arc, 5-7 long recovery, off balance.
Row 2 - dash_cut (6): 1 crouched very low, hand on the hilt, blade sheathed (anticipation), 2-4 stretched long lunge with the draw cut, 5-6 skidding to a stop.
Row 3 - riposte (4): 1 the parry, sparks on the blade (anticipation), 2-3 instant straight cut, 4 settle.
```

**Sheet 3** (`red_samurai_03_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch.
Row 2 - stagger, looping (5): reeling off balance, weapon dragging low, one hand out for balance.
Row 3 - launched, looping (2): knocked into the air, back arched, limbs loose.
Row 4 - ko (3): hits the ground, rolls onto the back, lies still.
```

---

## Rail-lancer (`rail_lancer`, 72 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_trooper.png`.

```text
CHARACTER: a Red Circuit rail-lancer, the gang's rooftop marksman. A wiry figure in a long rain-dark coat with the hood up, a single round red lens over one eye, bandaged forearms, and a rail-lance: a long, home-made rail rifle, taller than its owner, with exposed copper coils and a red capacitor glow. Patient, still. Accent colour: red (lens, capacitor, muzzle).
```

**Sheet 1** (`rail_lancer_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - idle, looping (4): standing with the rail-lance upright like a staff, coat moving in the wind.
Row 2 - walk, looping (8): slow careful walk, lance across the chest.
Row 3 - shoot (8): 1 kneeling, lance levelled, coils beginning to glow (anticipation, held for a full second, must be very clear), 2-3 coils bright, 4 the shot with a small muzzle flash and hard recoil, 5-8 venting steam and lowering the lance.
Row 4 - attack (5): 1 lance pulled back in both hands (anticipation), 2-3 a two-handed shove with the stock, 4-5 recover.
```

**Sheet 2** (`rail_lancer_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch.
Row 2 - stagger, looping (5): reeling off balance, weapon dragging low, one hand out for balance.
Row 3 - launched, looping (2): knocked into the air, back arched, limbs loose.
Row 4 - ko (3): hits the ground, rolls onto the back, lies still.
```

---

## Relay captain (boss) (`relay_captain`, 112 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_boss_shinobi.png`.

```text
CHARACTER: the Red Circuit captain who holds the Ward-7 relay. Big, broad and unhurried. A long charcoal coat torn at the hem over bare-armed armour, wooden sandals, bandaged forearms, a steel brow guard and a long red scarf, with crude red reflex implants bolted along the spine and temples. He carries an odachi longer than he is tall, its edge glowing dull red. Accent colour: red (blade edge, implants, scarf).
```

**Sheet 1** (`relay_captain_01.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (18 sprites), left to right:
Row 1 - idle, looping (6): odachi resting on one shoulder, slow heavy breathing, scarf moving.
Row 2 - walk, looping (8): heavy deliberate walk, odachi on the shoulder.
Row 3 - guard, looping (4): odachi lowered and level in both hands, point toward the enemy.
```

**Sheet 2** (`relay_captain_02.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (21 sprites), left to right:
Row 1 - sweep_1 (6): 1 odachi drawn far back to the left side (anticipation), 2-4 one huge level sweep with a wide red arc, 5-6 blade carried through.
Row 2 - sweep_2 (7): 1 weight reversed, blade behind the right side (anticipation), 2-4 the return sweep, lower and wider, 5-7 long recovery with the tip in the ground.
Row 3 - cleave (8): 1-2 odachi raised straight overhead in both hands (anticipation, very clear), 3-5 vertical chop into the ground, 6-8 wrenching the blade free.
```

**Sheet 3** (`relay_captain_03.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (21 sprites), left to right:
Row 1 - draw_cut (8): 1-2 blade sheathed at the hip, body low, one hand on the hilt (anticipation), 3-5 a stretched forward dash with the draw cut, 6-8 standing up out of it, blade held out.
Row 2 - leap (7): 1 deep crouch (anticipation), 2-4 airborne, odachi raised behind the head, 5 landing blade first, 6-7 rising.
Row 3 - overclock, looping (6): back arched, head thrown back, implants flaring bright red, coat blown outward, small sparks along the spine.
```

**Sheet 4** (`relay_captain_04_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (13 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch.
Row 2 - stagger, looping (5): reeling off balance, weapon dragging low, one hand out for balance.
Row 3 - launched, looping (2): knocked into the air, back arched, limbs loose.
Row 4 - ko (4): drops the odachi, falls to one knee, slumps, stays down breathing. He is beaten, not dead.
```

---

## Kuro (`kuro`, 72 px, arrival only)

Kuro only appears in the boss scene for now, so this one short sheet replaces the stand-in. The full playable set (about 40 animations, like Renji's) is its own job for when Kuro becomes playable: use this sheet as the reference for it.

Attach: `references/lodestone-beacon/games/sprites/kuro.png`.

```text
CHARACTER: Kuro, last blade of the Ash-Veil clan. A lean, silent swordsman in layered matte-black shinobi cloth, a cowl and mask that leave only the eyes, a torn red scarf and red sash, and a straight dark blade with a faint red edge. Economical, always half turned away. Accent colour: red (scarf, sash, blade edge), with a thin violet-grey rim light so he reads against dark roofs.
```

**Sheet** (`kuro_00_arrival.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - idle, looping (6): half turned away, blade low behind him, scarf moving in the wind.
Row 2 - fall, looping (4): dropping straight down, cloth and scarf streaming upward, blade ready.
Row 3 - heavy (10): 1-2 blade drawn back (anticipation), 3-6 one clean finishing cut with a thin dark-red arc, 7-10 flicks the blade and lowers it.
```

---

## Volt (`volt`, 72 px, arrival only)

Volt only appears in the boss scene for now, so this one short sheet replaces the stand-in. The full playable set (about 40 animations, like Renji's) is its own job for when Volt becomes playable: use this sheet as the reference for it.

Attach: `references/lodestone-beacon/games/sprites/volt.png`.

```text
CHARACTER: Volt, a combat android who speaks in percentages. Slim silver-white and pale blue plating over a dark flexible frame, a smooth face with two calm cyan eyes, fin-like antennae, small cyan thrusters at the heels, and a forearm that opens into a plasma emitter. Upright, precise, no wasted motion. Accent colour: cyan (eyes, seams, thrusters, plasma).
```

**Sheet** (`volt_00_arrival.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - idle, looping (6): standing perfectly upright, hovering a finger above the ground, seams pulsing softly.
Row 2 - fall, looping (4): descending upright, heel thrusters lit.
Row 3 - special (10): 1-3 forearm opens and charges (anticipation), 4-7 braced, arm out, emitter blazing (the game draws the beam), 8-10 emitter closes, arm lowers.
```

---

## Environment sheet 1: surfaces

These become the textures on the 3D walls and floors. Send me the finished sheet and I'll slice it, or crop each square yourself and save it over the matching PNG in `assets/textures/ward7/` (names in brackets). No rebuild is needed if you keep the same pixel size as the file you replace.

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for the walls and floors of a dark cyberpunk rooftop and slaughterhouse level (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, limited palette, gritty and worn.

EXACT LAYOUT: 2 ROWS of 4 square tiles with clear transparent gaps. Every tile must repeat seamlessly on all four edges:
Row 1: wet tar-paper roof with overlapping seams (roof_tar); rusted corrugated wall with rivets (wall_rust); cracked, stained white slaughterhouse wall tile with a few missing tiles (abattoir_tile); worn steel and concrete floor with a slotted drain (abattoir_floor).
Row 2: red shipping-container side (container_red); teal shipping-container side (container_teal); dark brick apartment wall with three floors of windows, some lit orange and red, a few with a silhouette (facade_brick); slate-violet plaster apartment wall in the same layout (facade_slate).
```

## Environment sheet 2: signs and props

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a dark cyberpunk rooftop level (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each prop separate with generous empty space. One consistent chunky pixel size, hard edges, limited palette, no soft glow, no readable words.

EXACT LAYOUT: 2 ROWS:
Row 1 (5): vertical red neon gang sign, a broken ring crossed by a blade with circuit traces below (sign_red_circuit); old amber neon ox-head sign, half its tubes dead (sign_ox); wide violet neon billboard of a watching eye (billboard_eye); small red triple-chevron arrow sign (sign_arrow); a console screen of cyan and red data lines (relay_screen).
Row 2 (6): a bolted X-braced steel tower section (lattice_tower); a long bolted girder section (lattice_girder); a chain and meat hook (hook); a wrapped, tagged side of synthetic meat hanging from a hook (cold_slab); a heavy freezer door with a small window (freezer_door); a line of washing (laundry).
```

---

## People of the streets

Four people stand in Tenement Row's night market and one in the Freight Canyon. Today they borrow the Hollows' pictures. One small sheet each, 12 frames.

| Person | Where they are | Height | Save as | Then run |
|---|---|---|---|---|
| Ines | broth seller | 66 px | `art_source/npcs/ward7_ines/ward7_ines.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_ines/manifest.json` |
| Sato | lantern keeper | 70 px | `art_source/npcs/ward7_sato/ward7_sato.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_sato/manifest.json` |
| The kid | lookout | 48 px | `art_source/npcs/ward7_kid/ward7_kid.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_kid/manifest.json` |
| Resident | shopper | 68 px | `art_source/npcs/ward7_resident/ward7_resident.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_resident/manifest.json` |
| Dov | crane operator | 70 px | `art_source/npcs/ward7_dov/ward7_dov.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_dov/manifest.json` |
| Mina | cook in the Cold Store | 68 px | `art_source/npcs/ward7_mina/ward7_mina.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_mina/manifest.json` |
| Jiro | Red Circuit recruit | 70 px | `art_source/npcs/ward7_jiro/ward7_jiro.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_jiro/manifest.json` |

Attach your finished Renji sheet 1 for pixel size only, paste the **Style block** from the top of this page, then one of these. Their names, ages and looks are my suggestion: change the CHARACTER line if you see them differently.

### Ines

```text
CHARACTER: Ines, who runs a broth stall at a night market, a short, broad person in their fifties with total authority over one pot. Dark hair under a mustard headscarf, a padded grey jacket with the sleeves pushed up, a stained rust-red apron, a ladle through the apron string. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): one hand on hip, ladle in the other, slow breathing, one blink on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): pointing with the ladle, then a small firm nod.
Draw no stall, counter, wall or floor.
```

### Sato

```text
CHARACTER: Sato, who looks after the paper lanterns on a tenement street, a tall, thin, stooped person in their seventies. White hair, round wire glasses, a long patched indigo coat, a coil of cord on one shoulder, fingertips dusted with lantern soot. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): hands folded behind the back, looking up now and then as if counting. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): one finger raised, telling a story, a slow smile.
Draw no stall, counter, wall or floor.
```

### The kid

```text
CHARACTER: A street kid of about ten, sharp-eyed and restless, in an adult's yellow rain jacket with the hem cut off, rolled trousers, mismatched boots, a transit whistle on a string. Fully clothed, cheerful, unhurt. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): shifting from one foot to the other, hands in the jacket pockets. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): both hands out describing something enormous.
Draw no stall, counter, wall or floor.
```

### Resident

```text
CHARACTER: A tired tenement resident on the way home from a shift, middle-aged, in a hooded grey-green rain cape over work overalls, carrying a net bag with two onions and a tin. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): weight on one leg, bag hanging, slow breathing, a glance over the shoulder on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): speaking quietly behind a raised hand.
Draw no stall, counter, wall or floor.
```

### Dov

```text
CHARACTER: Dov, a retired crane operator in their late sixties, big-framed and stiff-backed, in a faded orange work coat with torn reflective strips, thick grey beard or scarf, a flat cap, a clipboard tucked under one arm, bare hands wrapped in old tape. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing heavily, slow breathing, a glance down at the clipboard on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): tapping the clipboard, then a slow shake of the head.
Draw no hut, crate, wall or floor.
```

### Mina

```text
CHARACTER: Mina, a slaughterhouse cook in their forties who keeps the heaters on for the people left in the freezers, sturdy, tired and steady. Dark hair tied under a white cook's cap, a padded freezer coat over a stained white apron, thick wool gloves with the fingertips cut off, a paper list folded in the apron pocket. No weapons. No glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): arms crossed against the cold, small visible breath, a glance to the side on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): unfolding the paper list, reading from it, then folding it away.
Draw no bed, door, wall or floor.
```

### Jiro

```text
CHARACTER: Jiro, a frightened gang recruit, twenty years old and thin, trying to stand like someone tougher. Shaved sides and messy black hair, a black jacket with red piping that is a size too large, the sleeve badge half unpicked, wrapped hands, bare neck where a name tag used to hang. No weapons, no mask. No glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): shifting weight from foot to foot, a quick look over the shoulder on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): low, urgent hand gestures close to the chest, then a glance up at the rafters.
Draw no gate, lantern, wall or floor.
```

The Oathkeeper needs no sheet of their own: they use the Red Samurai's.

---

## Music

The prompts for every Ward-7 track are in [ward7_music_prompts.md](ward7_music_prompts.md).
