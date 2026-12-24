# Volt ("Cyber Valkyrie"): sprite-sheet prompts (Nano Banana 3)

The full playable set, in the look of `references/characters/volt.jpg`: 8 sheets, **42 animations, 240 frames**, matching `art_source/heroes/volt/manifest.json`.

Volt is the crew's **Tech** hero and owns the **Hover**, a long thruster glide across gaps, and the **Plasma Beam**, which burns through welds:
- **Movement:** Volt doesn't run, she floats: a smooth thruster glide just above the ground, and no double jump: pressing jump again in the air and holding it makes her hover there for a moment. The game still calls that row `run`.
- **Attacks:** a 3-hit gauntlet chain ending in a thruster kick, an *Arc Discharge* palm strike, a rising uppercut, two air strikes, *Arc Slam* from the air, and *EMP Pulse* all around.
- **Plasma Beam:** the dash button. It crosses most of the screen and passes through everyone on the way. The game draws the beam, so the sheet only needs the pose and the flash at the hand.
- **Defence and super:** an arm guard with a small arc shield, a parry into *Static Counter*, a thruster side-slip for a dodge, and *Overclock Railbeam* as the super.
- **Recolouring:** the game recolours the bright cyan (`#00F0FF`) when the gauntlet module changes. The hair and blue panels have to stay a deeper blue.

These 8 sheets replace the single `volt_00_arrival.png` scene sheet in `ward7_art_prompts.md`. That one isn't needed any more: the story scenes use this set too.

## How to run them

1. Make sheet 1 first and check it against the reference sheet. Every other sheet copies it, so ask again until it's right.
2. Each prompt below is complete. Attach the files named above it and paste the whole block. Use the biggest size on offer: at least 2720 x 1530.
3. All 8 are painted and in the game. To replace one, put the new picture over the old one under the same name.
   - **Keep the visor going dark when Volt is hit.** The first frame of `hurt`, the first two of `knockdown` and the middle one of `block_hit` show the bare face. Robb likes it: the visor cuts out when Volt takes damage.
   - The painted sheets have a few counts that differ from the first plan, and the prompts below now ask for the painted ones: `hard_land` 6, `light3` 9, `air1` 5 and `tag_in` 7.
4. Save the 8 files in `art_source/heroes/volt/` under the names given, then run `python3 tools/pack_hero_sheets.py art_source/heroes/volt/manifest.json`. That puts them straight in the game.
5. If the packer says a row has the wrong number of frames, ask for that sheet again. The counts matter more than anything else on it.

---

## Sheet 1: `volt_01_locomotion.png` (Locomotion)
Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast and relative character scale of the attached Renji sprite sheet (Volt is exactly as tall as Renji, 72 px without the ear antennae, but slimmer). Use the Renji sheet ONLY for pixel style and size: do not copy Renji's face, clothes, sword or fire.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (10): standing upright and balanced, feet flat on the ground, leading forearm raised a little with a soft cyan glow in its seams, small precise head movements as if scanning, across 10 smooth frames. Thrusters off.
Row 2 - idle_to_run (3): lift-off: 1 feet together, heel thrusters light, 2 rises onto pointed toes, 3 both feet clear of the ground, body tipping slightly forward. No step is taken.
Row 3 - run, looping (10): floating travel, NOT running: gliding forward just above the ground, about a boot-height clear of the baseline in every frame. Upright and leaning forward only a little, legs together and trailing slightly behind, toes pointed down, knees almost straight, arms relaxed and a little out from the sides. Short steady cyan flames stream BACKWARD from the heels and lower back. Over 10 smooth frames ONLY the flames flicker, the hair ripples and the body drifts very gently up and down. The legs never cycle, step, bend or swap places.
Row 4 - run_stop (4): float to stand: 1-2 still in the air, body leaning back, a short cyan flame firing forward from the boots as a brake, 3 toes touch down softly, 4 standing upright, flames out. No skid and no steps.
Row 5 - turn (3): crisp half-turn on the spot with the feet together and just off the ground, hair swinging, finishing facing right in stance.
```

## Sheet 2: `volt_02_air_ledges.png` (Jumps, Hover and ledges)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 5 HORIZONTAL ROWS (35 sprites), left to right:
Row 1 - jump_squat (2) + rise (2) + apex (2) + fall (2) = 8 sprites: 1-2 short, exact knee bend before takeoff; 3-4 rising straight up with heel flames burning downward; 5-6 weightless at the top of the jump, thrusters off, arms slightly out; 7-8 falling upright, hair lifted, one arm forward.
Row 2 - hover, looping (6): Hover, looping: hanging in the air on her thrusters, upright, the body leaning only slightly forward, legs together and hanging a little behind, arms out a little for balance, two steady cyan thruster flames from the heels and two from the lower back, flames flickering over 6 frames while the body barely moves.
Row 3 - land (3) + hard_land (6) = 9 sprites: 1-3 light, exact landing, knees absorbing it, back to stance; 4-9 heavy landing on one knee and one fist with small cyan sparks at the ground, rising to stance on frame 9 (standing reference pose).
Row 4 - ledge_grab (3) + drop_through (3) = 6 sprites: 1-3 catching a wall edge with one hand above the head, then hanging straight from that hand; 4-6 stepping down through a thin catwalk, arms in, hair lifted.
Row 5 - climb_up (6): pulling up over the ledge with one arm and a short push from the heel thrusters, one foot onto the edge, then the standing stance.
```

## Sheet 3: `volt_03_ground_attacks.png` (Gauntlet chain, Arc Discharge and uppercut)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 4 HORIZONTAL ROWS (36 sprites), left to right:
Row 1 - light1 (5) + light2 (5) = 10 sprites: 1-5 straight jab with the leading gauntlet, one small cyan spark at the knuckles; 6-10 cross with the other gauntlet, stepping in, with a short crisp cyan arc.
Row 2 - light3 (9): chain finisher: 1-2 plants the front foot and turns, 3-5 a high roundhouse kick driven by a cyan heel flame that draws one long crisp curve, 6-9 foot down, back to stance.
Row 3 - heavy (9): Arc Discharge: 1-3 leading hand pulled back to the hip with cyan arcs crawling up the gauntlet (a clear wind-up pose), 4-6 steps in with an open-palm strike and a jagged burst of cyan lightning at the palm, 7-9 arm lowers, a last spark, stance.
Row 4 - rising (8): 1-2 crouch with the leading fist low, 3-5 uppercut from the floor to overhead, up on the toes, with a tall thin cyan arc, 6-8 back down to stance.
```

## Sheet 4: `volt_04_specials.png` (Air strikes, Arc Slam, Plasma Beam and EMP Pulse)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 4 HORIZONTAL ROWS (36 sprites), left to right:
Row 1 - air1 (5) + air2 (5) = 10 sprites: 1-5 quick mid-air jab forward with a small cyan spark; 6-10 mid-air spinning back-kick with a short crisp cyan curve from the heel.
Row 2 - arc_slam (7): Arc Slam: 1-2 turns in the air with one fist raised and glowing cyan, 3-5 drives straight down fist first, flames above the heels, 6-7 lands on one knee, fist on the ground, with small jagged cyan arcs along the ground.
Row 3 - plasma_beam (10): Plasma Beam: 1-3 leading arm rises level, the gauntlet opens and cyan light gathers in the palm (a clear wind-up pose), 4-7 braced side-on, arm straight out to the right at chest height, a compact bright cyan-white flash at the palm, body pushed back slightly, 8-10 gauntlet closes with a wisp of steam, arm lowers. Draw ONLY the flash at the hand, no beam: the game adds the beam.
Row 4 - emp_pulse (9): EMP Pulse: 1-3 crosses both forearms over the chest as all cyan seams light up, 4-6 throws both arms wide and stands tall with short jagged cyan arcs all around the body, 7-9 arms lower, stance. Do NOT draw a big ring or dome: the game adds it.
```

## Sheet 5: `volt_05_defence.png` (Block, parry, Static Counter and dodge)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 4 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - block (2) + block_hit (3) = 5 sprites: 1-2 both forearm gauntlets raised together in front of the face and chest with a small flat pane of cyan light across them; 3-5 takes a blow on it with small cyan-white sparks, pushed back slightly; on 4 the visor is OFF and the bare face shows.
Row 2 - parry (5): 1 sharp outward sweep of the leading forearm with a bright white star spark, 2-3 exact, open stance with a finger of cyan lightning between the hands, 4-5 quick reset.
Row 3 - static_counter (7): Static Counter: 1 weight shifts forward, 2-4 thruster-driven elbow and palm strike in one line with a sharp jagged cyan bolt along the arm, 5-7 returns to stance.
Row 4 - dodge (6): fast upright side-slip to the right: leaning far forward, feet together just clear of the ground, one short cyan flame straight back from the heels, finishing in the standing stance on frame 6.
```

## Sheet 6: `volt_06_damage.png` (Damage, knockdown and defeat)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - hurt (3) + air_hurt (3) = 6 sprites: 1-3 sharp standing flinch, head turned, a few cyan sparks at the shoulder, the visor OFF on 1 so the bare face shows, and back on by 2; 4-6 knocked backward in mid-air, body arched.
Row 2 - knockdown (6): thrown off the feet, hitting the ground on the back, skidding to lie flat on frame 6. The visor is OFF on 1-2 and flickers back on at 3.
Row 3 - get_up (5): pushes up on one arm, a short flame from the back thrusters helps the body upright, standing stance on frame 5.
Row 4 - death (8): staggers with sparks at the joints, drops to both knees, the cyan lights in the armour go out one by one, tips slowly onto one side and lies still. The body stays whole.
```

## Sheet 7: `volt_07_super.png` (Super: Overclock Railbeam)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 2 HORIZONTAL ROWS (18 sprites, one continuous 18-frame sequence across Row 1 then Row 2), left to right:
Row 1 - super part 1 (9): 1-3 rises to full height, arms slightly out, every seam lighting up bright cyan, short arcs jumping between the antennae; 4-6 leading arm swings level to the right, the other hand grips it at the elbow, the gauntlet opens wide; 7-9 a compact, blinding cyan-white ball gathers at the palm, feet dug in.
Row 2 - super part 2 (9): 1-4 fires: braced low, arm out straight, a large cyan-white flash at the hand, hair and antennae blown back, body pushed back a little further each frame; 5-7 the flash dies, steam comes from the gauntlet and shoulders, the arm lowers; 8-9 straightens into the standing stance. Draw ONLY the flash at the hand, no beam: the game adds the beam.
```

## Sheet 8: `volt_08_field_crew.png` (Field actions, tag and victory)
Attach: your finished `volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white plates with cool grey shadows, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing parts, arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes. The blue panels and hair must stay a clearly darker, deeper blue.
- Keep the white plates light grey rather than pure white, so they don't burn out against a bright spark.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no hand, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Volt ("Cyber Valkyrie"), an android built in a secret lab and now free, exactly as on the attached reference sheet `volt.jpg`: a tall, slim, precise young woman. Take only the full-body character from that sheet, not its background, notes, diagrams or drawing style.
- Head: chin-length swept blue hair; white and blue ear-pieces with one tall fin-shaped antenna each; a pale human face. The translucent cyan combat visor is DOWN over the eyes in every frame unless a row says otherwise.
- Body: matte-white armour plates with brushed-blue panels on the chest, shoulders, forearms, hips and shins over a black flexible undersuit; a dark collar; a small round cyan core at the lower back with a thruster on either side of it.
- Arms: heavy white and blue forearm gauntlets with thin cyan seams, over black mechanical hands. Plasma and arcs come from the LEADING hand and gauntlet, the one reaching forward to the right.
- Legs: white and blue armoured boots with small jump-thrusters at the heels.
- She NEVER runs, walks or strides. To travel along the ground she floats just above it on her thrusters, upright and calm, legs together and still.
- No sword, no gun and no cape: the gauntlets are the weapon.

EXACT LAYOUT: 5 HORIZONTAL ROWS (37 sprites), left to right:
Row 1 - interact (6): steps up to a terminal, lays the leading hand on it, two thin cyan threads of light run up the gauntlet, returns to stance.
Row 2 - use_item (6): takes a small glowing capsule, clicks it into the forearm gauntlet, the seams pulse once, returns to stance.
Row 3 - pick_up (4) + tag_out (4) = 8 sprites: 1-4 exact straight-backed crouch, picks something small off the ground, turns it over once, rises; 5-8 launches straight up out of the fight on four bright cyan thruster flames.
Row 4 - tag_in (7): descends upright from above on steady heel flames, slows, touches down softly as the flames go out, and takes the stance.
Row 5 - victory (10): the visor slides up to show calm blue eyes, tilts her head to one side as if working something out, copies a small, slightly awkward thumbs-up, looks at her own hand, and gives the smallest possible smile.
```
