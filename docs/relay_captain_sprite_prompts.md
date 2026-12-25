# Relay Captain: sprite-sheet prompts

Five sheets (86 frames) that replace the Ward-7 boss's stand-in with the captain from the finished reference sheet, `references/characters/captain.png`. The stand-in stays in the game until all five are ready.

**What changes from the captain in the game now:** the stand-in is a masked ninja from the first prototype. The reference sheet is a bigger, broader man with a bare face, black ponytail and stubble, a sleeveless coat, bare arms and one shoulder guard, and a sword longer than he is tall. The stand-in also has only one or two pictures for most moves.

## How to run them

1. Make sheet 1 first and check it against the reference sheet: bare face, ponytail, no sleeves, very long sword. Every other sheet copies it, so ask again until it's right.
2. Each prompt is complete. Attach the pictures named above it, then paste the whole block. Use 16:9 at 2K or bigger (at least 2720 x 1530).
3. **If your version can't paint a transparent background** (Nano Banana 2.1 can't), swap the first rule for this one. The packing tool cuts the green out by itself:
   `- One flat, solid, pure green background (#00FF00) everywhere that isn't the character or his blade's red arc. No green on the character and no green light on him.`
4. Save each sheet in `art_source/enemies/relay_captain/` with the name in its heading.

Rows are short on purpose. The sword is so long that more frames in a row would overlap or shrink him.

| # | Sheet | Used for | Frames |
|---|---|---|---|
| 1 | `relay_captain_01.png` | everything outside the attacks, and every sheet after it | 16 |
| 2 | `relay_captain_02.png` | the close attacks | 16 |
| 3 | `relay_captain_03.png` | the long attacks and the red-flash hilt strike | 16 |
| 4 | `relay_captain_04.png` | the change at half health, the new halfway move, and the blade getting stuck | 21 |
| 5 | `relay_captain_05_reactions.png` | the reactions, the new stagger and the ending | 17 |

## Packing them (for whoever puts them in the game)

- `manifest.json` in that folder already matches these rows. Run `python3 tools/pack_hero_sheets.py art_source/enemies/relay_captain/manifest.json`, then add `relay_captain` to `PACKED` in `tools/build_placeholder_sprites.py`.
- New rows, named to match the reworked boss fight: `pommel` (with its own `pommel_windup`), `cleave_stuck`, `cleave_free`, `sheathed`, `blossom_dash`, `blossom_end` and `stagger_long`. `sheathed` is used by both the last stand and the halfway move, and the last frame of `blossom_end` is held.
- If the painted walk comes out as one step repeated, see `tools/build_run_cycles.py` ([art-pipeline.md](dev/art-pipeline.md)).

---

## Sheet 1: `relay_captain_01.png` (Standing, walking and guard)

Attach: `references/characters/captain.png`, `art_source/heroes/renji/renji_01_locomotion.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the crisp dark outlines, shading contrast and pixel-art style of the attached Renji sprite sheet. Copy only the drawing style from it, never Renji himself. The captain is much bigger and broader than Renji, so draw him larger on the sheet.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his blade's red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Red arcs are solid pixel shapes with hard edges.
- Limited palette of about 32 colours: charcoal coat, near-black armour, deep scarf red (about #8a1f2b), dull steel, off-white bandage. Bright red (#ff5c4d) is used ONLY on the blade edge, its arcs and the small implant lights.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- His sword is very long, so leave a wide empty space around every sprite: no blade, arc, scarf or coat hem touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- He holds ONE sword. The scabbard at his left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: the Relay Captain of the Red Circuit, exactly as on the attached reference sheet `captain.png`: a big, broad, unhurried swordsman in his forties. Take only the character from that sheet, not its background, notes or drawing style.
- Face: fully visible, NO mask and NO hood. Heavy jaw, short dark stubble, a thin scar by one eye, contemptuous dark eyes.
- Hair: rough black hair in a loose ponytail, strands falling round the face.
- Head: a plain steel brow guard across the forehead; small red-lit implants bolted along the temple.
- Coat: a long SLEEVELESS charcoal coat, ragged at the shoulders and torn at the hem, falling to the shins, open over near-black chest and belly armour.
- Scarf: a thick deep-red scarf round the neck with one long torn end trailing behind, and a red sash at the waist.
- Arms: bare and muscular, off-white bandages from the knuckles to the elbow, one black shoulder guard on his left arm.
- Back: a row of small red-lit implants down the spine.
- Legs: dark trousers, dark leg wraps, bare feet in tall wooden sandals.
- Weapon: an odachi longer than he is tall, dark steel with a red-lit cutting edge and a long wrapped hilt; a long dark scabbard at the left hip.

EXACT LAYOUT: 3 HORIZONTAL ROWS (16 sprites), left to right:
Row 1 - idle, looping (6): standing tall, odachi resting on his right shoulder with the blade pointing up behind him, slow heavy breathing, scarf end swaying.
Row 2 - walk, looping (6): a heavy, deliberate walk, odachi on the shoulder. Two full steps: frames 1-3 the near leg swings forward and lands, frames 4-6 the FAR leg swings forward and lands. The leading leg is different in the two halves.
Row 3 - guard, looping (4): odachi lowered and level in both hands, point toward the enemy, knees bent, watching.
```

## Sheet 2: `relay_captain_02.png` (Sweeps and the overhead chop)

Attach: your finished new `relay_captain_01.png`, `references/characters/captain.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Relay Captain sprite sheet `relay_captain_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his blade's red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Red arcs are solid pixel shapes with hard edges.
- Limited palette of about 32 colours: charcoal coat, near-black armour, deep scarf red (about #8a1f2b), dull steel, off-white bandage. Bright red (#ff5c4d) is used ONLY on the blade edge, its arcs and the small implant lights.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- His sword is very long, so leave a wide empty space around every sprite: no blade, arc, scarf or coat hem touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- He holds ONE sword. The scabbard at his left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: the Relay Captain of the Red Circuit, exactly as on the attached reference sheet `captain.png`: a big, broad, unhurried swordsman in his forties. Take only the character from that sheet, not its background, notes or drawing style.
- Face: fully visible, NO mask and NO hood. Heavy jaw, short dark stubble, a thin scar by one eye, contemptuous dark eyes.
- Hair: rough black hair in a loose ponytail, strands falling round the face.
- Head: a plain steel brow guard across the forehead; small red-lit implants bolted along the temple.
- Coat: a long SLEEVELESS charcoal coat, ragged at the shoulders and torn at the hem, falling to the shins, open over near-black chest and belly armour.
- Scarf: a thick deep-red scarf round the neck with one long torn end trailing behind, and a red sash at the waist.
- Arms: bare and muscular, off-white bandages from the knuckles to the elbow, one black shoulder guard on his left arm.
- Back: a row of small red-lit implants down the spine.
- Legs: dark trousers, dark leg wraps, bare feet in tall wooden sandals.
- Weapon: an odachi longer than he is tall, dark steel with a red-lit cutting edge and a long wrapped hilt; a long dark scabbard at the left hip.

EXACT LAYOUT: 3 HORIZONTAL ROWS (16 sprites), left to right:
Row 1 - sweep_1 (5): 1 odachi drawn far back behind him at waist height (anticipation, very clear), 2-3 one huge level sweep with a wide red arc, 4-5 blade carried through to the far side.
Row 2 - sweep_2 (5): 1 weight reversed, blade behind his other side (anticipation), 2-3 the return sweep, lower and wider, red arc, 4-5 long recovery with the tip dragging on the ground.
Row 3 - cleave (6): 1 odachi raised straight overhead in both hands (anticipation, very clear), 2-3 vertical chop with a tall red arc, 4 the blade biting into the ground in front of him, 5-6 wrenching it free and straightening up.
```

## Sheet 3: `relay_captain_03.png` (Draw cut, leap and hilt strike)

Attach: your finished new `relay_captain_01.png`, `references/characters/captain.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Relay Captain sprite sheet `relay_captain_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his blade's red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Red arcs are solid pixel shapes with hard edges.
- Limited palette of about 32 colours: charcoal coat, near-black armour, deep scarf red (about #8a1f2b), dull steel, off-white bandage. Bright red (#ff5c4d) is used ONLY on the blade edge, its arcs and the small implant lights.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- His sword is very long, so leave a wide empty space around every sprite: no blade, arc, scarf or coat hem touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- He holds ONE sword. The scabbard at his left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: the Relay Captain of the Red Circuit, exactly as on the attached reference sheet `captain.png`: a big, broad, unhurried swordsman in his forties. Take only the character from that sheet, not its background, notes or drawing style.
- Face: fully visible, NO mask and NO hood. Heavy jaw, short dark stubble, a thin scar by one eye, contemptuous dark eyes.
- Hair: rough black hair in a loose ponytail, strands falling round the face.
- Head: a plain steel brow guard across the forehead; small red-lit implants bolted along the temple.
- Coat: a long SLEEVELESS charcoal coat, ragged at the shoulders and torn at the hem, falling to the shins, open over near-black chest and belly armour.
- Scarf: a thick deep-red scarf round the neck with one long torn end trailing behind, and a red sash at the waist.
- Arms: bare and muscular, off-white bandages from the knuckles to the elbow, one black shoulder guard on his left arm.
- Back: a row of small red-lit implants down the spine.
- Legs: dark trousers, dark leg wraps, bare feet in tall wooden sandals.
- Weapon: an odachi longer than he is tall, dark steel with a red-lit cutting edge and a long wrapped hilt; a long dark scabbard at the left hip.

EXACT LAYOUT: 3 HORIZONTAL ROWS (16 sprites), left to right:
Row 1 - draw_cut (5): 1 blade sheathed at the hip, body very low, hand on the hilt (anticipation, very clear), 2-3 a stretched forward dash with the draw cut and a thin red arc, 4-5 standing up out of it, blade held out.
Row 2 - leap (6): 1 deep crouch (anticipation), 2-3 airborne, odachi raised behind his head, coat flying, 4 landing blade first, 5-6 rising.
Row 3 - pommel (5): 1-2 hilt drawn back high beside his shoulder, hilt end toward the enemy, blade pointing up and back behind him (anticipation, must look nothing like the low waist-height wind-up of a sweep), 3-4 lunging forward and driving the end of the hilt straight ahead at chest height, whole body behind it, 5 stepping back to standing.
```

## Sheet 4: `relay_captain_04.png` (Half health, the halfway move and the stuck blade)

Attach: your finished new `relay_captain_01.png`, `references/characters/captain.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Relay Captain sprite sheet `relay_captain_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his blade's red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Red arcs are solid pixel shapes with hard edges.
- Limited palette of about 32 colours: charcoal coat, near-black armour, deep scarf red (about #8a1f2b), dull steel, off-white bandage. Bright red (#ff5c4d) is used ONLY on the blade edge, its arcs and the small implant lights.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- His sword is very long, so leave a wide empty space around every sprite: no blade, arc, scarf or coat hem touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- He holds ONE sword. The scabbard at his left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: the Relay Captain of the Red Circuit, exactly as on the attached reference sheet `captain.png`: a big, broad, unhurried swordsman in his forties. Take only the character from that sheet, not its background, notes or drawing style.
- Face: fully visible, NO mask and NO hood. Heavy jaw, short dark stubble, a thin scar by one eye, contemptuous dark eyes.
- Hair: rough black hair in a loose ponytail, strands falling round the face.
- Head: a plain steel brow guard across the forehead; small red-lit implants bolted along the temple.
- Coat: a long SLEEVELESS charcoal coat, ragged at the shoulders and torn at the hem, falling to the shins, open over near-black chest and belly armour.
- Scarf: a thick deep-red scarf round the neck with one long torn end trailing behind, and a red sash at the waist.
- Arms: bare and muscular, off-white bandages from the knuckles to the elbow, one black shoulder guard on his left arm.
- Back: a row of small red-lit implants down the spine.
- Legs: dark trousers, dark leg wraps, bare feet in tall wooden sandals.
- Weapon: an odachi longer than he is tall, dark steel with a red-lit cutting edge and a long wrapped hilt; a long dark scabbard at the left hip.

EXACT LAYOUT: 4 HORIZONTAL ROWS (21 sprites), left to right:
Row 1 - overclock, looping (6): back arched, head thrown back, roaring, sword held out low to one side, implants on temples and spine flaring bright red, coat and scarf blown outward, small hard-edged sparks along the spine.
Row 2 - cleave_stuck, looping (4) + cleave_free (2) = 6 sprites: 1-4 the odachi's tip is buried in the ground in front of him; both hands on the hilt, one foot braced, straining and heaving to pull it out, teeth bared, wide open to attack; 5 the blade wrenches free, 6 he stumbles back a step.
Row 3 - sheathed, looping (2) + blossom_end (4) = 6 sprites: 1-2 a very low, still stance, blade fully in the scabbard at his hip, thumb on the guard, other hand open above the hilt; 3-6 standing up with his back half turned to us, sliding the long blade slowly home into the scabbard, 6 fully sheathed, head bowed, perfectly still.
Row 4 - blossom_dash (3): crossing the whole roof in a single drawn cut, body stretched long and flat, one foot far behind, blade trailing straight out behind him with a thin red line. 1 bursting forward out of the low stance, 2 fully stretched, 3 still stretched, coat and scarf streaming. Leave a very wide gap between these three.
```

## Sheet 5: `relay_captain_05_reactions.png` (Getting hurt, staggered and beaten)

Attach: your finished new `relay_captain_01.png`, `references/characters/captain.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Relay Captain sprite sheet `relay_captain_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his blade's red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Red arcs are solid pixel shapes with hard edges.
- Limited palette of about 32 colours: charcoal coat, near-black armour, deep scarf red (about #8a1f2b), dull steel, off-white bandage. Bright red (#ff5c4d) is used ONLY on the blade edge, its arcs and the small implant lights.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- His sword is very long, so leave a wide empty space around every sprite: no blade, arc, scarf or coat hem touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- He holds ONE sword. The scabbard at his left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: the Relay Captain of the Red Circuit, exactly as on the attached reference sheet `captain.png`: a big, broad, unhurried swordsman in his forties. Take only the character from that sheet, not its background, notes or drawing style.
- Face: fully visible, NO mask and NO hood. Heavy jaw, short dark stubble, a thin scar by one eye, contemptuous dark eyes.
- Hair: rough black hair in a loose ponytail, strands falling round the face.
- Head: a plain steel brow guard across the forehead; small red-lit implants bolted along the temple.
- Coat: a long SLEEVELESS charcoal coat, ragged at the shoulders and torn at the hem, falling to the shins, open over near-black chest and belly armour.
- Scarf: a thick deep-red scarf round the neck with one long torn end trailing behind, and a red sash at the waist.
- Arms: bare and muscular, off-white bandages from the knuckles to the elbow, one black shoulder guard on his left arm.
- Back: a row of small red-lit implants down the spine.
- Legs: dark trousers, dark leg wraps, bare feet in tall wooden sandals.
- Weapon: an odachi longer than he is tall, dark steel with a red-lit cutting edge and a long wrapped hilt; a long dark scabbard at the left hip.

EXACT LAYOUT: 4 HORIZONTAL ROWS (17 sprites), left to right:
Row 1 - hurt (2) + launched, looping (2) = 4 sprites: 1 struck in the chest, 2 a hunched flinch; 3-4 knocked into the air, back arched, limbs loose, still holding the sword.
Row 2 - stagger, looping (5): reeling off balance on his feet, weapon dragging low, one hand out for balance, implants flickering dark.
Row 3 - stagger_long, looping (4): down on one knee, leaning his weight on the upright odachi, head hanging, shoulders heaving, implants gone dark.
Row 4 - ko (4): 1 the odachi slips from his hand, 2 he falls to both knees, 3 slumps forward, 4 sits slumped with his chin on his chest, breathing. He is beaten, not dead: no blood.
```
