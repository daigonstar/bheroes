# Chrono: sprite-sheet prompts

Five sheets that replace the frames Chrono uses now. Today he is put together by `tools/make_chrono_sheet.py` from the earlier fighting game's sprites, so he is the right person but has only one to four pictures for most moves. The fight works with them, so there is no hurry.

**Two things that must be right on every sheet:** his hair is white and slicked back, and all his light is **emerald** (`#34d399`), never violet.

## How to run them

1. Make sheet 1 first and check it against `references/characters/chrono.png`. Every other sheet copies it, so ask again until it's right.
2. Each prompt is complete. Attach the pictures named above it, then paste the whole block. Use 16:9 and at least 2K.
3. **If your version can't paint a transparent background**, swap the first rule for this one. It is magenta here, because he is full of green:
   `- One flat, solid, pure magenta background (#FF00FF) everywhere that isn't the character or his light. No magenta on the character.`
4. Save each sheet in `art_source/enemies/chrono/` with the name in its heading. Keep the old frames until sheets 1 to 4 are all in, or he'll change in the middle of the fight.

| Done | Sheet | Used for | Frames |
|---|---|---|---|
| [ ] | `chrono_01.png` | Standing, walk, guard and the first cut | 25 |
| [ ] | `chrono_02.png` | Second cut, surge and the cut from behind | 23 |
| [ ] | `chrono_03_time.png` | Casting, rewind, rift and fracture | 33 |
| [ ] | `chrono_04_reactions.png` | Reactions | 22 |
| [ ] | `chrono_05_scene.png` | The meeting and the leaving | 26 |

## Packing them (for whoever puts them in the game)

- Copy the manifest of the Clinic Director (`art_source/enemies/clinic_director/manifest.json`), with `"height": 74`, and pack with `tools/pack_hero_sheets.py` ([art-pipeline.md](dev/art-pipeline.md)).
- The row names are the animation names. The fight asks for most moves in two halves: the frames marked *anticipation* are `<name>_windup` and the rest are `<name>` (`slash_1_windup`, `slash_1`, and so on). `ANIMATIONS` in `tools/make_chrono_sheet.py` is the full list.
- Then delete `tools/make_chrono_sheet.py`, or running it again will write over the new sheet.

---

## Sheet 1: `chrono_01.png` (Standing, walk, guard and the first cut)

Attach: `references/characters/chrono.png`, `art_source/heroes/renji/renji_01_locomotion.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Chrono stands 74 px to Renji's 72, and is leaner). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his light, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos. Light is solid pixel shapes with hard edges: pale mint core, emerald body (about #34d399), dark green tips.
- Every glow, blade trail, crack and spark is EMERALD GREEN. No violet, purple, magenta or blue anywhere, in the light or on the clothes.
- Limited palette of about 32 colours.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: nothing touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate, and no afterimages. The game draws those.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: a high-born prodigy turned arrogant, theatrical Time Phantom — tall, lean, smug, and contemptuous, with a dangerous, splintered-mind edge underneath the aristocratic polish. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, opaque glowing mint-green visor covers both eyes; sharp pale jaw with a small smug, mocking smirk.
- Clothes, armour and blade: dark emerald and charcoal tall-collared trenchcoat with thin green circuit seams, diagonal chest strap, dark gloves and boots, slim emerald-edged katana (scabbard at left hip) — every piece on the same side in every frame. No scarf.
- Body language: effortless high-born swagger and theatrical Devil May Cry flair — chin lifted, free hand tucked behind his back or at his lapel, crisp one-handed flourishes, dismissive snaps, and dramatic coat-tail movement. He fights like an arrogant fencing genius mocking lesser beings.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - idle, looping (6): smug, upright aristocratic poise, chin slightly lifted, katana angled low in one hand, free hand tucked near the lapel, coat hem shifting lightly and mint visor gleaming.
Row 2 - walk, looping (8): unhurried, gliding high-born swagger, head tilted slightly in contempt, katana trailing effortlessly at his side, coat tails sweeping smoothly.
Row 3 - guard (4): blade raised casually across the body in one hand, the other hand tucked behind his back — parrying like it is beneath him.
Row 4 - slash_1 (7): 1-3 crisp, mocking one-handed wind-up at shoulder height, chin cocked (anticipation, must be very clear), 4-5 razor-fast flat cut at neck height with coat snapping back, 6-7 flicking the blade clean with a smug tilt of the head, already dismissing his target.
```

---

## Sheet 2: `chrono_02.png` (Second cut, surge and the cut from behind)

Attach: `references/characters/chrono.png`, `art_source/heroes/renji/renji_01_locomotion.png`, and your finished `chrono_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Chrono stands 74 px to Renji's 72, and is leaner). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his light, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos. Light is solid pixel shapes with hard edges: pale mint core, emerald body (about #34d399), dark green tips.
- Every glow, blade trail, crack and spark is EMERALD GREEN. No violet, purple, magenta or blue anywhere, in the light or on the clothes.
- Limited palette of about 32 colours.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: nothing touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate, and no afterimages. The game draws those.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: a high-born prodigy turned arrogant, theatrical Time Phantom — tall, lean, smug, and contemptuous, with a dangerous, splintered-mind edge underneath the aristocratic polish. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, opaque glowing mint-green visor covers both eyes; sharp pale jaw with a small smug, mocking smirk.
- Clothes, armour and blade: dark emerald and charcoal tall-collared trenchcoat with thin green circuit seams, diagonal chest strap, dark gloves and boots, slim emerald-edged katana (scabbard at left hip) — every piece on the same side in every frame. No scarf.
- Body language: effortless high-born swagger and theatrical Devil May Cry flair — crisp flourishes, dramatic coat tails, and sharp arrogance that only slips when he overcommits.

EXACT LAYOUT: 3 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - slash_2 (7): 1-3 low theatrical fencing coil, blade tucked behind the hip with a smug grin (anticipation), 4-5 sweeping rising emerald cut from the shins with coat flaring wide, 6-7 effortless one-handed twirl back into aristocratic poise.
Row 2 - surge (8): 1-3 sleek fencing crouch, one gloved hand brushing the floor, emerald light gathering at the boots (anticipation, must be very clear), 4-6 blistering low dash forward with blade and coat streaming back, 7-8 skidding to a stop on one knee, off balance and visibly irritated that he missed.
Row 3 - drop (8): 1-3 poised airborne with knees tucked and emerald katana raised overhead like an executioner (anticipation), 4-5 diving blade-first, coat whipping straight up, 6-8 landing crouched with the blade driven cleanly into the ground before rising with a sneer.
```

---

## Sheet 3: `chrono_03_time.png` (Casting, rewind, rift and fracture)

Attach: `references/characters/chrono.png`, `art_source/heroes/renji/renji_01_locomotion.png`, and your finished `chrono_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Chrono stands 74 px to Renji's 72, and is leaner). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his light, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos. Light is solid pixel shapes with hard edges: pale mint core, emerald body (about #34d399), dark green tips.
- Every glow, blade trail, crack and spark is EMERALD GREEN. No violet, purple, magenta or blue anywhere, in the light or on the clothes.
- Limited palette of about 32 colours.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: nothing touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate, and no afterimages. The game draws those.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: a high-born prodigy turned arrogant, theatrical Time Phantom — tall, lean, smug, and contemptuous, with a dangerous, splintered-mind edge underneath the aristocratic polish. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, opaque glowing mint-green visor covers both eyes; sharp pale jaw with a small smug, mocking smirk that sharpens into manic intensity when he forces the Chronos-Fracture rig to its limit.
- Clothes, armour and blade: dark emerald and charcoal tall-collared trenchcoat with thin green circuit seams, diagonal chest strap, dark gloves and boots, slim emerald-edged katana (scabbard at left hip) — every piece on the same side in every frame. No scarf.
- Body language: theatrical, commanding, mocking — dismissive finger-snaps, smug temple taps, and unhinged grandeur when tearing time open.

EXACT LAYOUT: 4 HORIZONTAL ROWS (33 sprites), left to right:
Row 1 - cast (7): 1-3 open left hand raised beside the visor, fingers poised to snap with a mocking head-tilt (anticipation), 4-5 sharp dismissive finger-snap / three-finger flick forward, 6-7 smooth aristocratic wrist turn back to his side. Do not draw the blades of light.
Row 2 - rewind (8): 1-3 tapping two fingers smugly to his temple earpiece while his silhouette breaks into square emerald pixel slices (anticipation), 4-5 almost vanished, only drifting emerald slices, 6-8 snapping back whole mid-lunge, sword first, coat whipping around him.
Row 3 - rift (9): 1-4 the splintered mind showing — both hands lifting the emerald blade high overhead, head tipped back in manic arrogance, emerald circuit seams flaring bright (anticipation, must be very clear), 5-6 slamming the blade point-down into the floor, 7-9 hunched over the hilt with both hands, breathing hard and visor flickering as the rig taxes him.
Row 4 - fracture (9): 1-4 free hand thrust out palm-forward in cold contempt, emerald glass-like cracks splintering the air in front of it (anticipation), 5-6 clenching his fist sharply to detonate the crack outward, 7-9 lowering his hand with a satisfied sneer.
```

---

## Sheet 4: `chrono_04_reactions.png` (Reactions)

Attach: `references/characters/chrono.png`, `art_source/heroes/renji/renji_01_locomotion.png`, and your finished `chrono_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Chrono stands 74 px to Renji's 72, and is leaner). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his light, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos. Light is solid pixel shapes with hard edges: pale mint core, emerald body (about #34d399), dark green tips.
- Every glow, blade trail, crack and spark is EMERALD GREEN. No violet, purple, magenta or blue anywhere, in the light or on the clothes.
- Limited palette of about 32 colours.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: nothing touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate, and no afterimages. The game draws those.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: a high-born prodigy turned arrogant, theatrical Time Phantom — tall, lean, smug, and contemptuous, with a dangerous, splintered-mind edge underneath the aristocratic polish. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, opaque glowing mint-green visor covers both eyes; sharp pale jaw — annoyed and insulted when hit, gritting his teeth when the rig glitches.
- Clothes, armour and blade: dark emerald and charcoal tall-collared trenchcoat with thin green circuit seams, diagonal chest strap, dark gloves and boots, slim emerald-edged katana (scabbard at left hip) — every piece on the same side in every frame. No scarf.

EXACT LAYOUT: 4 HORIZONTAL ROWS (22 sprites), left to right:
Row 1 - hurt (4): visor jarred aside, shoulder knocked back, sharp insulted wince — furious that you actually touched him.
Row 2 - stagger, looping (6): hunched forward off balance, one hand clutching his temple earpiece as the Chronos-Fracture rig glitches, teeth gritted, mint visor flickering wildly between bright and dark.
Row 3 - launched, looping (4): thrown into the air, coat tails flaring dramatically, blade still gripped tight.
Row 4 - ko (8): dropping to one knee, a sharp hairline crack across one corner of the visor, one hand flat on the ground, glaring up in cold aristocratic fury. He stays kneeling — beaten, unbroken, never dead.
```

---

## Sheet 5: `chrono_05_scene.png` (The meeting and the leaving)

Attach: `references/characters/chrono.png`, `art_source/heroes/renji/renji_01_locomotion.png`, and your finished `chrono_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Chrono stands 74 px to Renji's 72, and is leaner). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his light, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos. Light is solid pixel shapes with hard edges: pale mint core, emerald body (about #34d399), dark green tips.
- Every glow, blade trail, crack and spark is EMERALD GREEN. No violet, purple, magenta or blue anywhere, in the light or on the clothes.
- Limited palette of about 32 colours.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: nothing touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate, and no afterimages. The game draws those.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: a high-born prodigy turned arrogant, theatrical Time Phantom — tall, lean, smug, and contemptuous, with a dangerous, splintered-mind edge underneath the aristocratic polish. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, opaque glowing mint-green visor covers both eyes; sharp pale jaw with a small smug, mocking smirk.
- Clothes, armour and blade: dark emerald and charcoal tall-collared trenchcoat with thin green circuit seams, diagonal chest strap, dark gloves and boots, slim emerald-edged katana (scabbard at left hip) — every piece on the same side in every frame. No scarf.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - stand, looping (6): high-born stance, hands clasped behind his back, chin tilted up inspecting the frozen rain above him, blade sheathed, smug and completely unbothered.
Row 2 - salute (6): drawing the emerald katana smoothly, raising the blade upright past his visor in a theatrical mocking fencer's salute with a slight dip of the chin, then flicking it low.
Row 3 - turn_away (8): pushing up cleanly from one knee, brushing dust off his sleeve with aristocratic disdain, turning his back and striding two unhurried steps away. The last two frames show his back and high coat collar.
Row 4 - talk, looping (6): upright with chin lifted, one gloved hand gesturing with cool, condescending flourish as if lecturing children.
```
