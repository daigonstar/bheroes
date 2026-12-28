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

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: tall, lean and elegant, unhurried, a little bored. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, glowing mint-green visor covers both eyes. Calm mouth. Never smiling broadly.
- Clothes, armour and blade: exactly as on the reference sheet, every piece on the same side in every frame.
- He moves as little as he can. Even his attacks look like somebody straightening a picture on a wall.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - idle, looping (6): standing upright, blade low, weight on the back foot, almost still. Only the coat and the light on the visor move.
Row 2 - walk, looping (8): a slow, even stroll, back straight, as if crossing a gallery.
Row 3 - guard (4): blade raised across the body in one hand, the other hand behind the back.
Row 4 - slash_1 (7): 1-3 blade drawn back at shoulder height (anticipation, must be very clear), 4-5 one flat, high cut at neck height, 6-7 following through, already looking elsewhere.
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

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: tall, lean and elegant, unhurried, a little bored. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, glowing mint-green visor covers both eyes. Calm mouth. Never smiling broadly.
- Clothes, armour and blade: exactly as on the reference sheet, every piece on the same side in every frame.
- He moves as little as he can. Even his attacks look like somebody straightening a picture on a wall.

EXACT LAYOUT: 3 HORIZONTAL ROWS (23 sprites), left to right:
Row 1 - slash_2 (7): 1-3 blade low behind the hip (anticipation), 4-5 a rising cut from the shins, 6-7 recovering.
Row 2 - surge (8): 1-3 crouched, one hand on the floor, light gathering at the feet (anticipation, must be very clear), 4-6 a long, very low dash, blade trailing, 7-8 sliding to a stop on one knee, off balance and open.
Row 3 - drop (8): 1-3 in the air, knees up, blade over the head (anticipation), 4-5 falling blade first, 6-8 landed, crouched, blade in the ground.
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

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: tall, lean and elegant, unhurried, a little bored. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, glowing mint-green visor covers both eyes. Calm mouth. Never smiling broadly.
- Clothes, armour and blade: exactly as on the reference sheet, every piece on the same side in every frame.
- He moves as little as he can. Even his attacks look like somebody straightening a picture on a wall.

EXACT LAYOUT: 4 HORIZONTAL ROWS (33 sprites), left to right:
Row 1 - cast (7): 1-3 the open left hand drawn back beside the visor (anticipation), 4-5 three fingers flicked forward, 6-7 the hand closing. Do not draw the blades of light.
Row 2 - rewind (8): 1-3 standing still while the outline breaks into square emerald pieces (anticipation), 4-5 almost gone, only the pieces, 6-8 whole again, mid-lunge, sword first.
Row 3 - rift (9): 1-4 both hands lifting the blade point down, light running up it (anticipation, must be very clear), 5-6 driven into the floor, 7-9 leaning on it with both hands, head down, spent.
Row 4 - fracture (9): 1-4 one hand held out flat, the air in front of it cracking like glass (anticipation), 5-6 the hand closes and the crack bursts outward, 7-9 lowering the hand.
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

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: tall, lean and elegant, unhurried, a little bored. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, glowing mint-green visor covers both eyes. Calm mouth. Never smiling broadly.
- Clothes, armour and blade: exactly as on the reference sheet, every piece on the same side in every frame.
- He moves as little as he can. Even his attacks look like somebody straightening a picture on a wall.

EXACT LAYOUT: 4 HORIZONTAL ROWS (22 sprites), left to right:
Row 1 - hurt (4): head and shoulder knocked back, annoyed rather than hurt.
Row 2 - stagger, looping (6): bent forward, one hand on the knee, the visor flickering between bright and dark.
Row 3 - launched, looping (4): thrown in the air, coat spread, blade still in hand.
Row 4 - ko (8): dropping to one knee, the visor cracked at one corner, one hand flat on the ground to stay up. He stays kneeling. He is beaten, not dead.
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

CHARACTER: Chrono, exactly as on the attached reference sheet `chrono.png`: tall, lean and elegant, unhurried, a little bored. Take only the character from that sheet, not its background, notes or drawing style.
- Hair: WHITE, smooth and slicked straight back.
- Face: a wide, glowing mint-green visor covers both eyes. Calm mouth. Never smiling broadly.
- Clothes, armour and blade: exactly as on the reference sheet, every piece on the same side in every frame.
- He moves as little as he can. Even his attacks look like somebody straightening a picture on a wall.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - stand, looping (6): seen from the side, hands behind the back, looking up at something high above, the blade sheathed.
Row 2 - salute (6): drawing the blade, raising it upright in front of the face, lowering it.
Row 3 - turn_away (8): standing up from one knee, brushing off a sleeve, turning his back, walking two steps away. The last two frames show his back.
Row 4 - talk, looping (6): upright, one open hand turning over slowly as he explains something obvious.
```
