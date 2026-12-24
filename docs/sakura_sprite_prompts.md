# Sakura ("Blossom Ronin"): sprite-sheet prompts (Nano Banana 3)

**New look (24 December 2026).** Robb chose the design on `references/characters/sakura.png`: high ponytail, red haori, dark skirt, one amber and one blue-green eye. The sprites in the game still have the old pink look, so all 8 sheets need drawing again. The moves, the rows and the frame counts haven't changed.

Full 8-sheet hero pack for Sakura (`68 px` tall in `160 x 112` cells, feet at `80, 108`, 32-colour palette): **42 animations, 247 frames**, matching `art_source/heroes/sakura/manifest.json`.

Sakura is the crew's **Speed** archetype and owns the **Petal Jump** (mid-air double jump) traversal ability:
- **Movement:** swift low iaido sprint, nimble turn and slide-stop, and a 5-frame mid-air *Petal Jump* kick off a burst of compressed-air petals.
- **Attacks:** 4-hit rapid light chain ending in a *Sakura Wave* crescent slash, fast stepping *Iaido Flash* heavy cut, *Crescent Lift* launcher, 3-hit rapid air combo, steep *Petal Dive*, and *Blossom Spiral* rising corkscrew anti-air.
- **Defence & Super:** upright blade block, crisp parry into *Blossom Counter*, low *Petal Step* dash-evade, and *Kurogane Storm* 18-frame petal-flurry super.
- **Blade recolouring:** the game recolours the neon magenta (`#FF33CC`) on the blade and slashes when the weapon changes. The red haori must stay a true red: if it drifts towards pink, it changes colour with the blade.

## How to run them

1. Make sheet 1 first and check it against the reference sheet. Every other sheet copies it, so ask again until it's right.
2. Each prompt below is complete. Attach the files named above it and paste the whole block. Use the biggest size on offer: the old sheets were 1344 x 756, which is why Sakura looks softer than Renji. The new ones should be at least 2720 x 1530.
3. Keep the old sheets in the game until all 8 new ones are done. A mix would make Sakura change clothes in the middle of a move.
4. Save the 8 files over the old ones in `art_source/heroes/sakura/`. In `manifest.json` there, change `"density": 2` to `3` and delete the `scale_fix` line, which only corrected an old sheet. Then run `python3 tools/pack_hero_sheets.py art_source/heroes/sakura/manifest.json`.
5. After that, redo Sakura at home (sheet 5 in `hub_sprite_prompts.md`).

---

## Sheet 1: `sakura_01_locomotion.png` (Locomotion)
Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (10): poised agile iaido-ready ronin stance, knees lightly bent, katana held low forward, left hand near scabbard, subtle breathing and ribbon sway across 10 smooth frames.
Row 2 - idle_to_run (3): quick explosive lean forward from stance into a low high-speed sprint, sweeping katana back along her hip.
Row 3 - run, looping (10): fast, low, graceful ronin dash-sprint leaning sharply forward, katana held back in reverse/iaido carry at her hip, hair and ribbon streaming behind across a 10-frame run cycle.
Row 4 - run_stop (4): crisp agile slide-skid stop, front foot planted, haori and hair whipping forward then settling into stance.
Row 5 - turn (3): nimble pivot turn on the ball of her foot, hair and haori swirling, finishing facing right in stance.
```

## Sheet 2: `sakura_02_air_ledges.png` (Jumps, Petal Jump & Ledges)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (33 sprites), left to right:
Row 1 - jump_squat (2) + rise (2) + apex (2) + fall (2) = 8 sprites: 1-2 quick coiled crouch before takeoff; 3-4 rising swiftly upward with haori tails and ponytail trailing; 5-6 compact agile mid-air apex tuck; 7-8 graceful descent with katana held back and feet poised to land.
Row 2 - petal_jump (5): Sakura's signature mid-air double jump: 1 tucked mid-air coil, 2-3 springing sharply upward off a small crisp pixel ring of bright neon-magenta petals beneath her feet in a graceful mid-air spin, 4-5 rising tall out of the spin with trailing magenta petals.
Row 3 - land (3) + hard_land (5) = 8 sprites: 1-3 light springy knee-bend landing recovering to stance; 4-8 heavy crouch landing on one hand and both feet from a high drop, haori flaring, rising cleanly to stance on frame 8 (standing reference pose).
Row 4 - ledge_grab (3) + drop_through (3) = 6 sprites: 1-3 catching a wall edge with left hand while right hand holds katana, hanging poised; 4-6 nimble downward hop slipping cleanly through a thin catwalk platform.
Row 5 - climb_up (6): pulling smoothly up from a ledge hang, swinging one foot onto the ledge and rising cleanly into her standing stance.
```

## Sheet 3: `sakura_03_ground_attacks.png` (4-Hit Speed Combo, Heavy & Launcher)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (42 sprites), left to right:
Row 1 - light1 (5) + light2 (5) = 10 sprites: 1-5 lightning-fast horizontal iaido flick-slash forward with a thin crisp neon-magenta arc (`#FF33CC`); 6-10 snappy reverse backhand slash across chest height with a neon-magenta streak.
Row 2 - light3 (7): rapid advancing twin-slash flurry: quick low diagonal cut followed immediately by a high cross-slash leaving a crisp twin neon-magenta X-streak and 2-3 small pixel petals.
Row 3 - light4 (8): Sakura Wave combo finisher: 1-2 low iaido coil at the hip with magenta energy glinting along the blade, 3-5 explosive stepping slash throwing a bold crescent arc of neon-magenta compressed air and petals right off the blade, 6-8 poised recovery.
Row 4 - heavy (9): Iaido Flash: 1-2 deep stepping draw stance, 3-5 wide high-speed two-handed horizontal crescent cleave with a thick bright neon-magenta arc, 6-9 low follow-through returning to stance.
Row 5 - rising (8): Crescent Lift: 1-2 low crouched wind-up, 3-5 sweeping upward vertical crescent slash from floor to overhead with a tall neon-magenta arc, 6-8 recovery to stance.
```

## Sheet 4: `sakura_04_air_specials.png` (3-Hit Air Combo, Petal Dive & Blossom Spiral)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (38 sprites), left to right:
Row 1 - air1 (4) + air2 (5) = 9 sprites: 1-4 quick mid-air upward diagonal katana flick with a neon-magenta streak; 5-9 fast mid-air reverse cross-slash with crisp magenta petals.
Row 2 - air3 (6): mid-air spinning wheel-slash finisher: full 360 aerial spin wrapping her in a crisp neon-magenta circular blade ring.
Row 3 - petal_dive (7): 1-2 mid-air coil pointing katana steeply downward and forward (45 degrees), 3-5 high-speed diagonal downward dive-thrust wrapped in a sharp neon-magenta petal cone, 6-7 landing slash follow-through.
Row 4 - petal_step (7): grounded high-speed iaido dash-cut: 1 low crouch, 2-4 streaking forward low to the ground in a blur of neon-magenta petals with blade extended, 5-7 crisp sliding recovery.
Row 5 - blossom_spiral (9): soaring anti-air uppercut: 1-2 deep coiled crouch, 3-6 rising corkscrew vertical slash spiralling upward wrapped in a ribbon of neon-magenta energy and petals, 7-8 descending cleanly, 9 standing stance on baseline.
```

## Sheet 5: `sakura_05_defence.png` (Block, Parry, Blossom Counter & Petal Step Dodge)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 4 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - block (2) + block_hit (3) = 5 sprites: 1-2 braced upright katana guard held diagonally in front of chest; 3-5 absorbing an impact against the flat of the blade with small magenta/white guard sparks and sliding back slightly.
Row 2 - parry (5): 1 sharp upward deflection flick of the katana with a bright magenta-white star spark, 2-3 poised open counter-stance, 4-5 quick reset.
Row 3 - blossom_counter (7): 1 coiled iaido flash, 2-4 blistering lunging cross-slash forward leaving a razor-sharp neon-magenta slash streak and scattered petals, 5-7 snapping the blade cleanly back to ready stance.
Row 4 - dodge (6): swift low Petal Step dash-evade (not a clumsy tumble: a low, graceful shinobi-like ducking glide forward accompanied by 3-4 trailing neon-magenta pixel petals), finishing in standing stance on frame 6.
```

## Sheet 6: `sakura_06_damage.png` (Damage, Knockdown & Defeat)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - hurt (3) + air_hurt (3) = 6 sprites: 1-3 sharp standing flinch, head and hair snapped back; 4-6 knocked backward in mid-air, body arched.
Row 2 - knockdown (6): thrown off her feet in an arc, hitting the ground on her back, skidding to lie flat on frame 6.
Row 3 - get_up (5): pushing off the ground into an agile kip-up / knee-push recovery, landing cleanly in her standing combat stance on frame 5.
Row 4 - death (8): staggering from a heavy blow, dropping to both knees, katana slipping from her grip to rest beside her as she collapses forward onto one arm and lies still.
```

## Sheet 7: `sakura_07_super.png` (Super: Kurogane Storm)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 2 HORIZONTAL ROWS (18 sprites total, one continuous 18-frame super sequence across Row 1 then Row 2), left to right:
Row 1 - super part 1 (9): 1-3 focused iaido meditation pose, blade held vertically before her eyes as a crisp swirl of neon-magenta energy and petals gathers around her feet; 4-5 vanishing-fast low lunge forward; 6-9 rapid multi-angle neon-magenta cross-slashes erupting in front of her in a petal storm.
Row 2 - super part 2 (9): 1-4 massive wide neon-magenta X-crescent finishing cleave bursting outward with crisp pixel petals; 5-7 graceful upright flourish clicking the katana back toward its scabbard; 8-9 poised standing ronin stance as final petals drift clear.
```

## Sheet 8: `sakura_08_field_crew.png` (Field Actions, Tag & Victory)
Attach: your finished new `sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the EXACT pixel density, crisp dark outlines, shading contrast, and relative character scale of Renji's sprite sheets (Sakura is slightly shorter and more slender than Renji: 68 px vs 72 px). If Sakura's Sheet 1 (`sakura_01_locomotion.png`) is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Sakura ("Blossom Ronin"), exactly as on the attached reference sheet `sakura.png`, an agile, fiery nineteen-year-old ronin. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: long, dark brown with thin dusty-pink streaks, in a HIGH ponytail at the crown tied with a long red ribbon whose two ends trail behind; long fringe and side locks.
- Eyes: mismatched. The eye nearer to us is amber, the far eye is blue-green.
- Clothes: a red haori with wide sleeves, white-trimmed edges and long tails that open at the front and fall to the calves at the back; a dark charcoal inner collar; a red-and-white patterned obi tied with a pale grey cord; a short pleated charcoal skirt with dark shorts under it.
- Arms and legs: red cloth arm wraps under steel gauntlets, fingerless; round steel knee guards and layered steel shin guards over dark red wraps; brown sandals over dark tabi socks.
- Small jade-green magatama on a cord at the neck.
- Weapon: a slim steel katana with a red-wrapped hilt and a bright neon-magenta cutting edge (#FF33CC); black scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (38 sprites), left to right:
Row 1 - interact (6): stepping up to a terminal/relay, resting blade at hip and tapping/inspecting with left hand, returning to stance.
Row 2 - use_item (6): quick field recovery: touching a small glowing capsule/vial to her chest/wrist with a faint pink glint, returning to stance.
Row 3 - pick_up (4) + tag_out (4) = 8 sprites: 1-4 quick crouch picking an item from the ground and rising; 5-8 brisk backward leap vanishing upward out of the fight in a small swirl of magenta petals.
Row 4 - tag_in (8): dropping swiftly in from above with katana drawn, landing in a springy crouch with a scatter of magenta petals and rising into combat stance.
Row 5 - victory (10): spinning the katana gracefully in one hand, sliding it smoothly into her scabbard with a crisp hilt click, resting one hand on her hip with a bright confident smile as hair and ribbon blow in the breeze.
```
