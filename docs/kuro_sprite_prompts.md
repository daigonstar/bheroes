# Kuro ("Shadow Shinobi"): sprite-sheet prompts (Nano Banana 3)

The full playable set, in the look of `references/characters/kuro.png`: 8 sheets, **42 animations, 235 frames**, matching `art_source/heroes/kuro/manifest.json`.

Kuro is the crew's **Stealth** hero and owns the **Smoke Vanish**, which slips through lasers, grates and enemies:
- **Movement:** a low, silent predator's run with the scarf streaming, and soundless landings.
- **Attacks:** a 3-hit reverse-grip light chain, a single clean *Ash Cut* heavy, a leaping launcher, two air cuts, *Shadow Drop* straight down onto a target, and three throwing stars.
- **Smoke Vanish and Ambush:** the dash button turns Kuro to smoke. Pressing light as Kuro comes out of it is the *Ambush*, which hurts most from behind.
- **Defence and super:** a one-armed blade guard, a parry into *Ash Counter*, a low slide for a dodge, and *Ash-Veil Requiem* as the super.
- **Blade recolouring:** the game recolours the bright neon crimson (`#FF1A3C`) when the weapon changes. The scarf has to stay a clearly darker red, or it changes colour with the blade.

These 8 sheets replace the single `kuro_00_arrival.png` scene sheet in `ward7_art_prompts.md`. That one isn't needed any more: the story scenes use this set too.

## How to run them

1. Make sheet 1 first and check it against the reference sheet. Every other sheet copies it, so ask again until it's right.
2. Each prompt below is complete. Attach the files named above it and paste the whole block. Use the biggest size on offer: at least 2720 x 1530.
3. Kuro is playable with stand-in art until then, so there's no rush to have all 8. Swap them in together, though: the game needs every sheet before it can use any of them.
4. Save the 8 files in `art_source/heroes/kuro/` under the names given, then run `python3 tools/pack_hero_sheets.py art_source/heroes/kuro/manifest.json`. That puts them straight in the game.
5. If the packer says a row has the wrong number of frames, ask for that sheet again. The counts matter more than anything else on it.

---

## Sheet 1: `kuro_01_locomotion.png` (Locomotion)
Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast and relative character scale of the attached Renji sprite sheet (Kuro is as tall as Renji when standing straight, but leaner, and the low fighting stance makes the head sit slightly lower than in the Renji sheet). Use the Renji sheet ONLY for pixel style and size: do not copy Renji's face, clothes, sword or fire.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (10): half turned away in a low, still stance, knees bent, ninjato in reverse grip low behind the hip, free hand loose in front, slow breathing and the scarf tails moving in the wind across 10 smooth frames.
Row 2 - idle_to_run (3): sinks lower and tips forward into a silent sprint, blade tucked back along the forearm.
Row 3 - run, looping (10): fast and very low predator's sprint, body leaning far forward, head level, long silent strides, free hand almost brushing the ground, both scarf tails streaming straight back across a 10-frame run cycle.
Row 4 - run_stop (4): low sideways slide to a stop on the edge of one foot, one hand touching the ground, scarf tails whipping forward, then rising into stance.
Row 5 - turn (3): quick low pivot on one foot, scarf circling, finishing facing right in stance.
```

## Sheet 2: `kuro_02_air_ledges.png` (Jumps and ledges)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 4 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - jump_squat (2) + rise (2) + apex (2) + fall (2) = 8 sprites: 1-2 deep coiled crouch before takeoff; 3-4 rising straight and narrow, scarf tails trailing below; 5-6 tight tucked shape at the top of the jump; 7-8 falling with knees drawn up and the blade ready, scarf tails streaming upward.
Row 2 - land (3) + hard_land (5) = 8 sprites: 1-3 soundless landing on the balls of the feet, one knee bending, back to stance; 4-8 heavy landing in a deep three-point crouch with one hand flat on the ground, rising to stance on frame 8 (standing reference pose).
Row 3 - ledge_grab (3) + drop_through (3) = 6 sprites: 1-3 catching a wall edge with one hand above the head, blade in the other, then hanging still by that hand; 4-6 dropping neatly down through a thin catwalk, arms in, scarf tails up.
Row 4 - climb_up (6): pulling up over the ledge in one smooth movement, one foot onto the edge, staying low, then rising into the standing stance.
```

## Sheet 3: `kuro_03_ground_attacks.png` (Light chain, heavy and launcher)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 4 HORIZONTAL ROWS (36 sprites), left to right:
Row 1 - light1 (5) + light2 (5) = 10 sprites: 1-5 very fast reverse-grip backhand cut across the chest with a thin crisp neon-crimson arc; 6-10 immediate return cut at waist height, stepping in, with a second thin neon-crimson arc.
Row 2 - light3 (8): chain finisher: 1-2 drops low and coils, 3-5 spins once and cuts at knee height and then rising, leaving one long crisp neon-crimson ribbon, 6-8 settles back into the low stance.
Row 3 - heavy (10): Ash Cut: 1-2 blade drawn right back, perfectly still (a clear wind-up pose), 3-6 one long step and one clean, full-reach cut with a thick neon-crimson arc, 7-10 flicks the blade and lowers it.
Row 4 - rising (8): 1-2 low crouch, 3-5 springs up on the toes with a vertical cut from the floor to overhead and a tall neon-crimson arc, 6-8 drops back to stance.
```

## Sheet 4: `kuro_04_specials.png` (Air cuts, Shadow Drop, Smoke Vanish, Ambush and throwing stars)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 5 HORIZONTAL ROWS (37 sprites), left to right:
Row 1 - air1 (4) + air2 (5) = 9 sprites: 1-4 quick mid-air reverse-grip cut forward with a thin neon-crimson arc; 5-9 mid-air turn into a second, wider cut.
Row 2 - shadow_drop (7): Shadow Drop: 1-2 hangs in the air, both hands on the hilt, blade pointing straight down, 3-5 plunges straight down feet tucked, blade first, with short neon-crimson speed lines above, 6-7 crouched landing with the blade in the ground.
Row 3 - smoke_vanish (8): Smoke Vanish: 1-2 leans forward as the edges of the body break into dark violet-grey smoke, 3-6 a stretched, half-dissolved dark silhouette rushing low to the right with two crimson eyes and a trail of smoke puffs, 7-8 the smoke tightens back into the solid crouched body. The silhouette is clearly visible and in one piece in EVERY frame, never an empty cloud.
Row 4 - ambush (6): Ambush: 1 bursts out of the last wisp of smoke, already mid-lunge, 2-4 a savage forward double cut leaving a sharp neon-crimson X, 5-6 slides into a low stance.
Row 5 - star_throw (7): Throwing stars: 1-3 free hand reaches to the belt pouch and draws back across the chest, 4-5 snaps the arm out level to the right with an open hand, 6-7 arm returns to stance. Do NOT draw any flying stars: the game adds them.
```

## Sheet 5: `kuro_05_defence.png` (Block, parry, Ash Counter and dodge)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 4 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - block (2) + block_hit (3) = 5 sprites: 1-2 forearm guard: ninjato held upright in reverse grip along the raised front forearm, body turned side-on behind it; 3-5 takes a blow on the blade with small white and crimson sparks, pushed back slightly.
Row 2 - parry (5): 1 sharp outward flick of the reverse-grip blade with a bright white star spark, 2-3 frozen, open, dangerously calm pose, 4-5 quick reset.
Row 3 - ash_counter (7): Ash Counter: 1 body blurs into smoke at the edges, 2-4 reappears in a deep lunge with one razor-straight neon-crimson cut across the whole reach, 5-7 snaps the blade back to stance.
Row 4 - dodge (6): very low forward slide on one leg, one hand trailing along the ground, scarf tails flat behind (not a roll), rising into the standing stance on frame 6.
```

## Sheet 6: `kuro_06_damage.png` (Damage, knockdown and defeat)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - hurt (3) + air_hurt (3) = 6 sprites: 1-3 sharp standing flinch, shoulder thrown back, scarf snapping forward; 4-6 knocked backward in mid-air, body arched.
Row 2 - knockdown (6): thrown off the feet, hitting the ground on the back, skidding to lie flat on frame 6.
Row 3 - get_up (5): rolls over one shoulder to a crouch, one hand on the ground, and rises into the standing stance on frame 5.
Row 4 - death (8): staggers, drops to one knee and plants the blade in the ground to stay up, the grip slips, and Kuro folds forward onto the ground and lies still. The mask and hood stay on. No blood.
```

## Sheet 7: `kuro_07_super.png` (Super: Ash-Veil Requiem)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 2 HORIZONTAL ROWS (18 sprites, one continuous 18-frame sequence across Row 1 then Row 2), left to right:
Row 1 - super part 1 (9): 1-3 stands upright, blade raised in front of the face, eyes closed, dark violet-grey smoke rising from the ground; 4-5 eyes open bright crimson and the body starts to break into smoke; 6-9 a half-dissolved silhouette darting low, each frame leaving a long thin neon-crimson cut in a different direction.
Row 2 - super part 2 (9): 1-4 the solid body returns in a wide stance as all the cuts flash at once into one large crisp neon-crimson X-shaped burst in front; 5-7 turns away from it and slides the ninjato slowly into the scabbard on the back; 8-9 draws it again and settles into the standing stance while the last smoke thins out.
```

## Sheet 8: `kuro_08_field_crew.png` (Field actions, tag and victory)
Attach: your finished `kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and the slash arcs, because the game recolours that bright red when the weapon changes. Smoke is dark violet-grey with hard pixel edges.
- Kuro wears black and the levels are dark: give every sprite a thin, cool grey rim light along the head, shoulders, arm and leg facing the light, so the outline always reads.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Kuro ("Shadow Shinobi"), last blade of the Ash-Veil clan, exactly as on the attached reference sheet `kuro.png`: a lean, silent, very still young man who moves low, more animal than man. Take only the character from that sheet, not its background, notes or drawing style.
- Head: a matte-black shinobi hood and lower face mask. Only the eyes show, and they are crimson red.
- Scarf: a deep crimson scarf wound round the neck, with two long torn tails hanging behind. The tails always trail the movement.
- Clothes: a close-fitting black shinobi suit with dark graphite armour plates on the chest, shoulders, forearms, knees and shins; thin crimson straps crossed over the chest; a crimson waist sash; small pouches on the belt; fingerless dark gloves; black split-toe boots.
- Weapon: one short, straight, single-edged ninjato, black steel with a crimson cutting edge, usually held in REVERSE GRIP (the blade points back along the forearm). Its black scabbard sits diagonally across the back, handle end over the right shoulder.

EXACT LAYOUT: 5 HORIZONTAL ROWS (38 sprites), left to right:
Row 1 - interact (6): steps up to a terminal, taps it once with two fingers while looking over one shoulder, returns to stance.
Row 2 - use_item (6): takes a small glowing capsule from the belt pouch, presses it to the side of the neck with a faint glint, returns to stance.
Row 3 - pick_up (4) + tag_out (4) = 8 sprites: 1-4 low crouch, picks something small off the ground and rises; 5-8 leaps straight up and breaks into dark smoke, with the silhouette clearly visible in every frame.
Row 4 - tag_in (8): drops in fast from above, scarf tails streaming up, lands without a sound in a deep crouch with a ring of small dark smoke puffs, rises into stance.
Row 5 - victory (10): flicks the blade clean, slides it into the scabbard on the back, folds both arms and looks away to the side, scarf moving in the wind. Holds that pose, and on the last frames glances back for a moment.
```
