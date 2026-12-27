# Cutscene acting sprites: prompts for Nano Banana 3

Extra acting sheets for the four playable heroes (plus Lantern and Volt's unarmed walk) so characters feel dynamic, expressive, and true to their personalities in story scenes instead of standing around in stiff combat stances.

- **Set 1 (Done ✅)**: `talk_stand`, `shock`, `quiet`, `nod`, `look_up`, `draw` — packed into `assets/npcs/<hero>_hub/`.
- **Set 2 (Done ✅)**: `kneel`, `offer`, `shout`, `comm`, `point`, `back` — packed into `assets/npcs/<hero>_hub/`.
- **Set 3 (Done ✅)**: `exhausted`, `collapse`, `get_up`, `relieved`, `lean_wall` — packed into `assets/npcs/<hero>_hub/`.
- **Lantern acting (Done ✅)**: `shock`, `quiet`, `kneel`, `nod`, `look_up`, `back` — packed into `assets/npcs/lantern/`. *(Volt keeps her signature floating movement instead of an unarmed walk.)*
- **Set 4 (Done ✅)**: dedicated 8-frame `draw` + 7–10-frame `sheathe` for Renji, Sakura, Kuro, and Volt (replaces the old 3-frame `draw`).

## The list

### Set 1 — Core acting (Done ✅)

| # | Hero | Height | Frames | Save as | Attach |
|---|---|---|---|---|---|
| 1 | Renji | 72 px | 26 | `art_source/npcs/renji_hub/renji_cutscene.png` | `art_source/npcs/renji_hub/renji_hub.png` |
| 2 | Sakura | 68 px | 26 | `art_source/npcs/sakura_hub/sakura_cutscene.png` | `art_source/npcs/sakura_hub/sakura_hub.png`, `references/characters/sakura.png` |
| 3 | Kuro | 70 px | 26 | `art_source/npcs/kuro_hub/kuro_cutscene.png` | `art_source/npcs/kuro_hub/kuro_hub.png`, `references/characters/kuro.png` |
| 4 | Volt | 68 px | 26 | `art_source/npcs/volt_hub/volt_cutscene.png` | `art_source/npcs/volt_hub/volt_hub.png`, `references/characters/volt.jpg` |

### Set 2 — Dramatic & interactive acting (Done ✅)

| # | Hero | Height | Frames | Save as | Attach |
|---|---|---|---|---|---|
| 5 | Renji | 72 px | 25 | `art_source/npcs/renji_hub/renji_cutscene_2.png` | `art_source/npcs/renji_hub/renji_hub.png`, `art_source/npcs/renji_hub/renji_cutscene.png` |
| 6 | Sakura | 68 px | 25 | `art_source/npcs/sakura_hub/sakura_cutscene_2.png` | `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/npcs/sakura_hub/sakura_cutscene.png` |
| 7 | Kuro | 70 px | 25 | `art_source/npcs/kuro_hub/kuro_cutscene_2.png` | `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/npcs/kuro_hub/kuro_cutscene.png` |
| 8 | Volt | 68 px | 25 | `art_source/npcs/volt_hub/volt_cutscene_2.png` | `art_source/npcs/volt_hub/volt_hub.png`, `art_source/npcs/volt_hub/volt_cutscene.png` |

### Set 3 — Hurt, collapse, relief & lean (Done ✅)

| # | Hero | Height | Frames | Save as | Attach |
|---|---|---|---|---|---|
| 9 | Renji | 72 px | 24 | `art_source/npcs/renji_hub/renji_cutscene_3.png` | `art_source/npcs/renji_hub/renji_hub.png`, `art_source/npcs/renji_hub/renji_cutscene.png` |
| 10 | Sakura | 68 px | 24 | `art_source/npcs/sakura_hub/sakura_cutscene_3.png` | `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/npcs/sakura_hub/sakura_cutscene.png` |
| 11 | Kuro | 70 px | 24 | `art_source/npcs/kuro_hub/kuro_cutscene_3.png` | `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/npcs/kuro_hub/kuro_cutscene.png` |
| 12 | Volt | 68 px | 24 | `art_source/npcs/volt_hub/volt_cutscene_3.png` | `art_source/npcs/volt_hub/volt_hub.png`, `art_source/npcs/volt_hub/volt_cutscene.png` |

### Extras — Lantern acting (Done ✅)

| # | Character | Height | Frames | Save as | Attach |
|---|---|---|---|---|---|
| 13 | Lantern | 72 px | 25 | `art_source/npcs/lantern/lantern_cutscene.png` | `art_source/npcs/lantern/lantern.png`, `references/characters/lantern.png` |

### Set 4 — Dedicated Draw & Sheathe (Done ✅)

| # | Hero | Height | Frames | Save as | Attach |
|---|---|---|---|---|---|
| 14 | Renji (Done ✅) | 72 px | 20 | `art_source/npcs/renji_hub/renji_draw.png` | `art_source/npcs/renji_hub/renji_hub.png`, `art_source/heroes/renji/renji_01_locomotion.png` |
| 15 | Sakura | 68 px | 16 | `art_source/npcs/sakura_hub/sakura_draw.png` | `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/heroes/sakura/sakura_01_locomotion.png` |
| 16 | Kuro | 70 px | 16 | `art_source/npcs/kuro_hub/kuro_draw.png` | `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/heroes/kuro/kuro_01_locomotion.png` |
| 17 | Volt | 68 px | 16 | `art_source/npcs/volt_hub/volt_draw.png` | `art_source/npcs/volt_hub/volt_hub.png`, `art_source/heroes/volt/volt_01_locomotion.png` |

## How to run them

1. Use 16:9 and the biggest size on offer (2K/4K).
2. Attach the files listed for that hero, then paste the whole prompt block below.
3. Save the PNG next to that hero's hub `manifest.json` (`art_source/npcs/<hero>_hub/`).
4. Add the sheet to `manifest.json` and repack with `python3 tools/pack_hero_sheets.py art_source/npcs/<hero>_hub/manifest.json`.

---

## 1. Renji — Cutscene acting (`renji_cutscene.png`, 26 frames)

Attach: `art_source/npcs/renji_hub/renji_hub.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `renji_hub.png`.

CHARACTER: Renji, exactly as in `renji_hub.png`: spiky black hair, dark scarf, long black armoured coat with subtle red trim, dark boots, katana SHEATHED in its black scabbard at his hip. Quiet, guarded, understated — small gestures, never theatrical. Katana stays sheathed in Rows 1–3 and only comes partway out on the last frames of Row 4 (`draw`).

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - talk_stand, looping (6): standing upright with hands relaxed at his sides or one thumb hooked in his coat belt, speaking quietly, subtle head tilt and jaw movement, small gesture on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - shock (5): 1-2 sudden jolt backwards, eyes wide, shoulders tensing, 3-5 stepping half a pace back into a wary stance with his right hand dropping onto the sheathed hilt.
Row 3 - quiet (6): 1-2 shoulders dropping slightly, head lowering, 3-5 looking down in quiet grief or reflection, one hand resting near his scarf or clenched lightly at his side, 6 lifting his eyes slowly back up.
Row 4 - nod, look_up, draw (9): 1-3 nod (slow, deliberate single nod of agreement, hands still); 4-6 look_up (tilting head back to gaze high up at a tall building or sky, coat stirring); 7-9 draw (right hand gripping the hilt, knees bending slightly, drawing the katana halfway out of the scabbard into a ready stance — no bright glow).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `renji_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, subtle acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 2. Sakura — Cutscene acting (`sakura_cutscene.png`, 26 frames)

Attach: `art_source/npcs/sakura_hub/sakura_hub.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `sakura_hub.png` and `sakura.png`.

CHARACTER: Sakura, exactly as in `sakura_hub.png`: dark brown hair with thin dusty-pink streaks in a high ponytail tied with a long red ribbon, mismatched eyes (near eye amber, far eye blue-green), true warm RED haori (#b13437, never pink or magenta) with white-trimmed edges, red-and-white obi, short charcoal skirt, red arm wraps and steel gauntlets/shin guards, small jade-green magatama at the neck, katana SHEATHED in its black scabbard at her hip. Expressive and earnest; when hurt she goes quiet and still. Katana stays sheathed in Rows 1–3 and only comes partway out on the last frames of Row 4 (`draw`).

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - talk_stand, looping (6): standing upright talking earnestly, leaning slightly forward, gesturing with one open hand, lively expression, ponytail swaying. Frame 1 is a plain upright standing pose.
Row 2 - shock (5): 1-2 sudden gasp, hands lifting slightly to her chest, stepping back a half-step, 3-5 steadying herself with one hand dropping to her sheathed hilt, brows knitted.
Row 3 - quiet (6): 1-2 arms dropping to her sides, head bowing, 3-5 standing very still looking down in quiet grief (thumb tucked into her hand, shoulders drawn in), 6 wiping one eye quickly with the back of her sleeve.
Row 4 - nod, look_up, draw (9): 1-3 nod (firm, determined nod); 4-6 look_up (head tilted up toward a tall screen or skyline, hand shading her eyes slightly or resting at her side); 7-9 draw (dropping into an iaido ready stance, left hand on scabbard, right hand drawing the blade partway out — plain steel, no bright glow).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `sakura_hub.png` exactly (true warm red haori, never pink).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, expressive acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 3. Kuro — Cutscene acting (`kuro_cutscene.png`, 26 frames)

Attach: `art_source/npcs/kuro_hub/kuro_hub.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `kuro_hub.png` and `kuro.png`.

CHARACTER: Kuro, exactly as in `kuro_hub.png`: matte-black hood and face mask showing only sharp red eyes, long crimson scarf with two trailing ends, dark layered shinobi suit, twin curved blades SHEATHED on his back. Controlled, economical, and still — even his emotions are small, sharp shifts of posture. Blades stay sheathed in Rows 1–3 and only begin to be drawn on the last frames of Row 4 (`draw`).

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - talk_stand, looping (6): standing straight with arms folded or one hand raised in a brief, clipped gesture, scarf drifting lightly. Frame 1 is a plain upright standing pose.
Row 2 - shock (5): 1-2 eyes narrowing/widening sharply, weight dropping straight into a low guard, 3-5 one hand snapping up toward the hilt over his shoulder, scarf whipping slightly.
Row 3 - quiet (6): 1-2 arms uncrossing slowly, head bowing, 3-5 standing motionless with eyes closed or lowered in quiet grief (hands loose at his sides, scarf hanging still), 6 lifting his head slowly back to level.
Row 4 - nod, look_up, draw (9): 1-3 nod (one curt, formal dip of the chin); 4-6 look_up (chin raised looking up at rooftops or city lights, scarf drifting in the wind); 7-9 draw (knees sinking, hands reaching over his shoulder and pulling his blades partway free into a low shinobi stance).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `kuro_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, disciplined acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 4. Volt — Cutscene acting (`volt_cutscene.png`, 26 frames)

Attach: `art_source/npcs/volt_hub/volt_hub.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `volt_hub.png` and `volt.jpg`.

CHARACTER: Volt, exactly as in `volt_hub.png`: blue bobbed hair, pointed blue-and-white headset antennae, glowing cyan visor, sleek white-and-blue armoured suit with cyan seams, thruster boots, emitter gauntlets. Composed, analytical, precise — her emotions show in a slight head tilt, a pause, or her visor light shifting. Accent colour: cyan.

EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - talk_stand, looping (6): standing upright explaining calmly, one hand raised palm-up or gesturing concisely, visor steady. Frame 1 is a plain upright standing pose.
Row 2 - shock (5): 1-2 crisp halt, head snapping slightly back, visor brightening, 3-5 shifting into a balanced defensive stance with gauntlets raised to chest height.
Row 3 - quiet (6): 1-2 gauntlets lowering slowly to her sides, 3-5 head tilted slightly down looking at her own left hand/thumb in quiet thought (visor dimmer, posture unusually still), 6 looking back up.
Row 4 - nod, look_up, draw (9): 1-3 nod (neat, precise single nod); 4-6 look_up (tilting head up to scan a tall screen or spire, cyan visor scanning); 7-9 draw (hovering slightly up off the ground by a couple of pixels, emitter gauntlets locking forward with a crisp cyan spark at the palms — no large glow).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `volt_hub.png` exactly (crisp white, steel blue, dark undersuit, cyan accent).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (last 3 hover frames sit slightly above it).
- Smooth, composed acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

# Set 2 — Dramatic & interactive acting

## 5. Renji — Dramatic & interactive (`renji_cutscene_2.png`, 25 frames)

Attach: `art_source/npcs/renji_hub/renji_hub.png`, `art_source/npcs/renji_hub/renji_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `renji_hub.png` and `renji_cutscene.png`.

CHARACTER: Renji, exactly as in `renji_hub.png`: spiky black hair, dark scarf, long black armoured coat with subtle red trim, dark boots, katana SHEATHED in its black scabbard at his hip. Personality: stoic, grounded, protective, understated — heavy, deliberate body language, never theatrical. Katana stays sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - kneel (5): 1-2 controlled drop onto one knee, 3-5 kneeling steadily with one forearm resting on his raised knee and his other hand reaching gently forward as if checking on someone wounded or inspecting something on the ground.
Row 2 - offer (5): 1-2 stepping half a pace forward, 3-5 extending one solid, open hand forward at waist-to-chest height (helping someone up or handing over an item — calm, reliable posture, never pleading).
Row 3 - shout, looping (6): rare controlled anger — leaning forward into his weight, jaw set, brows hard, speaking/shouting sharply with one fist clenching and a curt downward chop of his hand, coat hem shifting slightly. Frame 1 is a tense upright standing pose.
Row 4 - comm, point, back (9): 1-3 comm (raising two fingers to his collar/earpiece beneath his scarf, head tilted slightly down listening intently); 4-6 point (curt, economical straight-arm point forward, chin level); 7-9 back (turning smoothly into a 3/4 rear view facing away, hands in coat pockets or resting near his hip, coat tails stirring quietly).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `renji_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT (except frames 7-9 of Row 4 turning to a 3/4 back view), keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, grounded acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 6. Sakura — Dramatic & interactive (`sakura_cutscene_2.png`, 25 frames)

Attach: `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/npcs/sakura_hub/sakura_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `sakura_hub.png` and `sakura_cutscene.png`.

CHARACTER: Sakura, exactly as in `sakura_hub.png`: dark brown hair with thin dusty-pink streaks in a high ponytail tied with a long red ribbon, mismatched eyes (near eye amber, far eye blue-green), true warm RED haori (#b13437, never pink or magenta) with white-trimmed edges, red-and-white obi, short charcoal skirt, red arm wraps and steel gauntlets/shin guards, small jade-green magatama at the neck, katana SHEATHED in its black scabbard at her hip. Personality: warm, big-hearted, earnest, energetic — expressive full-body gestures, ponytail and ribbon moving with her energy. Katana stays sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - kneel (5): 1-2 dropping quickly onto one knee leaning eagerly forward, 3-5 kneeling with both hands open and gentle as if comforting someone hurt or checking on them, ponytail falling forward over her shoulder.
Row 2 - offer (5): 1-2 stepping eagerly forward, 3-5 extending an open, warm hand forward (leaning slightly in, earnest expression — helping someone up or offering something).
Row 3 - shout, looping (6): fiery, earnest protest — leaning forward with conviction, brows knitted, mouth open mid-shout, gesturing emphatically with clenched fist and open hand, ponytail and haori flaring slightly. Frame 1 is a fired-up upright standing pose.
Row 4 - comm, point, back (9): 1-3 comm (pressing one hand intently to her ear, leaning slightly forward listening closely); 4-6 point (bold, energetic arm-straight-out point forward, chin up, ponytail swaying); 7-9 back (turning smoothly into a 3/4 rear view showing the back of her red haori, white obi bow, and long ponytail/red ribbon trailing in the breeze).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `sakura_hub.png` exactly (true warm red haori, never pink).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT (except frames 7-9 of Row 4 turning to a 3/4 back view), keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, lively acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 7. Kuro — Dramatic & interactive (`kuro_cutscene_2.png`, 25 frames)

Attach: `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/npcs/kuro_hub/kuro_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `kuro_hub.png` and `kuro_cutscene.png`.

CHARACTER: Kuro, exactly as in `kuro_hub.png`: matte-black hood and face mask showing only sharp red eyes, long crimson scarf with two trailing ends, dark layered shinobi suit, twin curved blades SHEATHED on his back. Personality: disciplined, economical, razor-sharp, quietly caring beneath a formal exterior — his red scarf carries the motion his masked face hides. Blades stay sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - kneel (5): 1-2 fluid, silent shinobi drop onto one knee balanced on the ball of his foot, 3-5 kneeling low with one gloved hand hovering lightly near the ground to inspect or check on someone, crimson scarf draping cleanly.
Row 2 - offer (5): 1-2 formal half-step forward, 3-5 extending one gloved hand palm-up in a measured, restrained gesture (helping someone up or handing over an item — controlled and steady).
Row 3 - shout, looping (6): rare sharp urgency — body coiled slightly forward, red eyes narrowed fiercely, one gloved hand snapping forward in a clipped warning gesture, crimson scarf whipping back. Frame 1 is a taut upright standing pose.
Row 4 - comm, point, back (9): 1-3 comm (two gloved fingers lightly touching the side of his black hood at his ear, head tilted fractionally, motionless); 4-6 point (crisp, razor-straight two-finger shinobi point forward); 7-9 back (turning cleanly into a 3/4 rear view showing the twin sheathed blades on his back and his long crimson scarf trailing behind him).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `kuro_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT (except frames 7-9 of Row 4 turning to a 3/4 back view), keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, disciplined acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 8. Volt — Dramatic & interactive (`volt_cutscene_2.png`, 25 frames)

Attach: `art_source/npcs/volt_hub/volt_hub.png`, `art_source/npcs/volt_hub/volt_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `volt_hub.png` and `volt_cutscene.png`.

CHARACTER: Volt, exactly as in `volt_hub.png`: blue bobbed hair, pointed blue-and-white headset antennae, glowing cyan visor, sleek white-and-blue armoured suit with cyan seams, thruster boots, emitter gauntlets. Personality: composed, analytical, polite, literal — crisp, precise posture where small head tilts and visor brightness carry her emotion. Accent colour: cyan (crisp pixels, no soft bloom).

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - kneel (5): 1-2 neat, precise drop onto one knee with torso kept upright, 3-5 kneeling attentively with one emitter gauntlet held slightly forward as if scanning vitals or inspecting an object, cyan visor angled down.
Row 2 - offer (5): 1-2 polite, measured half-step forward, 3-5 extending one open gauntlet hand cleanly at chest height, posture straight and attentive.
Row 3 - shout, looping (6): urgent alert mode — leaning slightly forward, cyan visor glowing brighter, one gauntlet raised in a crisp halt/warning gesture while delivering an urgent tactical callout, headset antennae angled sharply. Frame 1 is an alert upright standing pose.
Row 4 - comm, point, back (9): 1-3 comm (two fingers raised neatly to her blue-and-white headset earpiece, visor lit steadily receiving data); 4-6 point (precise, level arm extension pointing straight ahead with fingers together as if designating coordinates); 7-9 back (turning cleanly into a 3/4 rear view showing her sleek white-and-blue armoured backplate, cyan spine seam, and blue bobbed hair + headset antennae).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `volt_hub.png` exactly (crisp white, steel blue, dark undersuit, cyan accent).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT (except frames 7-9 of Row 4 turning to a 3/4 back view), keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, precise acting. Looping rows end one step before frame 1.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

# Set 3 — Hurt, collapse, relief & wall-lean

## 9. Renji — Hurt, collapse, relief & lean (`renji_cutscene_3.png`, 24 frames)

Attach: `art_source/npcs/renji_hub/renji_hub.png`, `art_source/npcs/renji_hub/renji_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `renji_hub.png` and `renji_cutscene.png`.

CHARACTER: Renji, exactly as in `renji_hub.png`: spiky black hair, dark scarf, long black armoured coat with subtle red trim, dark boots, katana SHEATHED in its black scabbard at his hip. Personality: stoic, stubborn, quietly endures pain, rarely lets his guard down. Katana stays sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - exhausted, looping (5): down on one knee, one palm braced against the ground, other hand clutching his ribs/side, head bowed and shoulders heaving subtly as he catches his breath.
Row 2 - collapse (5): 1-2 staggering half a pace back clutching his chest, 3 knees buckling beneath him, 4-5 dropping heavily onto his side/front with one arm trying to catch himself, long coat sprawled cleanly.
Row 3 - get_up (5): 1 lying/propped on one forearm, 2-3 planting his palm and knee to push himself doggedly upward, 4 rising to a low crouch with jaw set, 5 standing upright again, steady and unyielding.
Row 4 - relieved, lean (9): 1-5 relieved (shoulders visibly dropping for once, letting out a slow breath, one hand rubbing the back of his neck with a rare, tired small half-smile); 6-9 lean (leaning one shoulder back casually against an unseen wall, ankles crossed, arms folded over his chest, watchful, subtle breathing loop).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `renji_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and sits on one shared horizontal baseline per row.
- Smooth, weighted acting.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 10. Sakura — Hurt, collapse, relief & lean (`sakura_cutscene_3.png`, 24 frames)

Attach: `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/npcs/sakura_hub/sakura_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `sakura_hub.png` and `sakura_cutscene.png`.

CHARACTER: Sakura, exactly as in `sakura_hub.png`: dark brown hair with thin dusty-pink streaks in a high ponytail tied with a long red ribbon, mismatched eyes (near eye amber, far eye blue-green), true warm RED haori (#b13437, never pink or magenta) with white-trimmed edges, red-and-white obi, short charcoal skirt, red arm wraps and steel gauntlets/shin guards, small jade-green magatama at the neck, katana SHEATHED in its black scabbard at her hip. Personality: resilient, open-hearted, expressive — fights through exhaustion with grit and bounces back with genuine warmth. Katana stays sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - exhausted, looping (5): down on one knee catching her breath, both hands braced on her raised knee/thigh, head bowed, ponytail drooping slightly, shoulders rising and falling with heavy breaths.
Row 2 - collapse (5): 1-2 stumbling back with a gasp, 3 knees giving out beneath her, 4-5 falling onto her side with her red haori spreading around her and ponytail trailing.
Row 3 - get_up (5): 1 propped on one elbow, 2-3 planting her palm on the ground and pushing up with stubborn grit, 4 rising to her feet wiping her cheek with the back of her wrist, 5 standing upright again, determined.
Row 4 - relieved, lean (9): 1-5 relieved (whole posture softening, clasping her hands together near her chest or letting out a bright, genuine standing sigh/smile of relief, eyes crinkling happily); 6-9 lean (leaning lightly back against an unseen wall with hands resting behind her back or on her hips, one foot relaxed forward, subtle breathing loop).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `sakura_hub.png` exactly (true warm red haori, never pink).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and sits on one shared horizontal baseline per row.
- Smooth, expressive acting.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 11. Kuro — Hurt, collapse, relief & lean (`kuro_cutscene_3.png`, 24 frames)

Attach: `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/npcs/kuro_hub/kuro_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `kuro_hub.png` and `kuro_cutscene.png`.

CHARACTER: Kuro, exactly as in `kuro_hub.png`: matte-black hood and face mask showing only sharp red eyes, long crimson scarf with two trailing ends, dark layered shinobi suit, twin curved blades SHEATHED on his back. Personality: controlled and silent even when hurt; his relief is a quiet, rare loosening of posture. Blades stay sheathed in every frame.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - exhausted, looping (5): low shinobi knee-drop, one gloved hand gripping his wounded shoulder, other braced on the ground, head lowered, red scarf hanging heavy, subtle strained breathing.
Row 2 - collapse (5): 1-2 sharp silent flinch, 3 knees folding cleanly beneath him, 4-5 slumping sideways onto one shoulder, hood shadowed, crimson scarf settling beside him.
Row 3 - get_up (5): 1 rolling smoothly onto one forearm, 2-3 pulling his knee under him and bracing a palm, 4 rising smoothly from a low crouch, 5 standing back upright in composed shinobi posture.
Row 4 - relieved, lean (9): 1-5 relieved (subtle genuine exhale — shoulders loosening by a fraction, arms uncrossing, sharp eyes softening/closing briefly as he inclines his head in quiet relief); 6-9 lean (leaning one shoulder back against an unseen wall, arms crossed tightly, one ankle crossed over the other, watchful, scarf hanging still, subtle breathing loop).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `kuro_hub.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and sits on one shared horizontal baseline per row.
- Smooth, disciplined acting.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 12. Volt — Hurt, collapse, relief & lean (`volt_cutscene_3.png`, 24 frames)

Attach: `art_source/npcs/volt_hub/volt_hub.png`, `art_source/npcs/volt_hub/volt_cutscene.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `volt_hub.png` and `volt_cutscene.png`.

CHARACTER: Volt, exactly as in `volt_hub.png`: blue bobbed hair, pointed blue-and-white headset antennae, glowing cyan visor, sleek white-and-blue armoured suit with cyan seams, thruster boots, emitter gauntlets. Personality: composed, analytical, polite — when damaged her visor dims/flickers and her neat symmetry falters; when relieved her posture relaxes with a polite, pleased head tilt. Accent colour: cyan.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right:
Row 1 - exhausted, looping (5): kneeling with one gauntlet bracing the ground and her other hand pressed to her chest core, visor dimmer, posture unusually slumped, subtle breathing/recovery motion.
Row 2 - collapse (5): 1-2 system-overload stagger, head jerking back, 3 knees locking then buckling, 4-5 dropping cleanly onto her side with her cyan visor dimmed to dark blue-grey.
Row 3 - get_up (5): 1 visor lighting back up bright cyan, 2-3 pushing off the ground with both gauntlets in a controlled push-up, 4 rising smoothly from one knee, 5 standing straight and composed again.
Row 4 - relieved, lean (9): 1-5 relieved (neat exhale, shoulders relaxing, visor steady and warm, hands resting lightly clasped in front of her waist with a subtle, pleased head tilt); 6-9 lean (resting her back lightly against an unseen wall, hands folded neatly in front of her or one hand on her hip, visor scanning calmly, subtle idle loop).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `volt_hub.png` exactly (crisp white, steel blue, dark undersuit, cyan accent).
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and sits on one shared horizontal baseline per row.
- Smooth, precise acting.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

# Extras — Lantern cutscene acting & Volt unarmed walk

## 13. Lantern — Cutscene acting (`lantern_cutscene.png`, 25 frames)

Attach: `art_source/npcs/lantern/lantern.png`, `references/characters/lantern.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `lantern.png` (both sprite sheet and character reference).

CHARACTER: Lantern, exactly as in `lantern.png`: weathered brown-grey hooded trenchcoat with satchel strap and leather belt, dark trousers and laced work boots, dark gloves, dark helmet beneath the hood with a single warm orange-gold flame burning inside the dark glass visor (the flame IS their face and expression). Personality: tired, gentle, protective, carrying heavy secrets — never loud, always warm and understated; their visor flame flares on shock, dims on guilt/grief, and glows softly when comforting someone.

EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - shock (5): 1-2 sudden tense recoil, stepping half a pace back, visor flame flaring sharply brighter/taller inside the glass, 3-5 raising one gloved hand slightly in a protective/halting gesture, steadying themselves.
Row 2 - quiet (6): 1-2 shoulders slumping slightly, head bowing, 3-5 standing still with hands tucked deep into trenchcoat pockets and visor flame dimmed to a small low ember in quiet guilt or grief, 6 slowly lifting their head back up.
Row 3 - kneel (5): 1-2 dropping carefully onto one knee with coat hems folding neatly, 3-5 kneeling steadily and reaching one gloved hand gently forward to check on someone or inspect something on the floor, visor flame steady and warm.
Row 4 - nod, look_up, back (9): 1-3 nod (slow, reassuring single nod of the hooded head); 4-6 look_up (tilting hooded head up toward a tall screen or skyline, flame reflected cleanly inside the visor); 7-9 back (turning smoothly into a 3/4 rear view showing the weathered hooded trenchcoat back and strap, coat hems stirring lightly).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background (keep the visor flame crisp pixel art inside the glass).
- Limited palette of about 40 colours, matching `lantern.png` exactly.
- Generous empty space between every sprite and every row: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT (except frames 7-9 of Row 4 turning to a 3/4 back view), keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Smooth, understated acting.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

# Set 4 — Dedicated Weapon Draw & Sheathe (12 frames each)

## 14. Renji — Draw & Sheathe (`renji_draw.png`, 12 frames)

Attach: `art_source/npcs/renji_hub/renji_hub.png`, `references/characters/renji.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `renji_hub.png` and `renji.png`.

CHARACTER: Renji, exactly as in `renji_hub.png`: spiky black hair, dark scarf, long black armoured coat with subtle red trim, dark boots, katana in its black scabbard at his hip. Personality: stoic, grounded, controlled — heavy, deliberate swordsmanship.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites total, 6 per row), left to right:
Row 1 - draw (6):
  1: plain relaxed upright standing pose, katana fully sheathed at his hip.
  2: weight settling, right hand gripping the hilt, thumb nudging the guard (tsuba) open.
  3: knees bending slightly, drawing the katana halfway out of the black scabbard.
  4: blade clearing the scabbard in a clean low sweep, coat hem stirring.
  5: bringing the katana smoothly forward into a controlled low-ready guard, blade steel crisp with a subtle hard-edged amber glint on the edge (no soft bloom).
  6: locked, balanced combat-ready stance holding the drawn katana steadily.
Row 2 - sheathe (6):
  1: combat-ready stance with katana drawn.
  2: crisp single flick of the blade (chiburi) to clear it, left hand finding the mouth of the scabbard.
  3: guiding the spine of the blade cleanly to the scabbard mouth.
  4: sliding the katana smoothly halfway back into the scabbard.
  5: thumb clicking the guard home against the scabbard, posture rising.
  6: plain relaxed upright standing pose, katana fully sheathed at his hip (matching Row 1 Frame 1).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `renji_hub.png` exactly.
- Generous empty space between every sprite and both rows: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- Silky, readable 6-frame swordsmanship.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 15. Sakura — Draw & Sheathe (`sakura_draw.png`, 16 frames)

Attach: `art_source/npcs/sakura_hub/sakura_hub.png`, `art_source/heroes/sakura/sakura_01_locomotion.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `sakura_hub.png` (true warm RED haori #b13437, never pink) and `sakura_01_locomotion.png`.

ENDPOINT TARGETS (CRITICAL):
- START POSE (unarmed): Row 1 Frame 1 of `sakura_hub.png` (relaxed upright standing, katana sheathed in her single black scabbard at her hip).
- END POSE (combat ready): Row 1 Frame 1 of `sakura_01_locomotion.png` (exact combat idle stance, grip, and blade colour/design from `sakura_01_locomotion.png`).

EXACT LAYOUT: 2 HORIZONTAL ROWS (16 sprites total, 8 per row), left to right:
Row 1 - draw (8): smoothly animate Sakura transitioning from the EXACT unarmed pose in `sakura_hub.png` (Frame 1) to the EXACT combat idle pose in `sakura_01_locomotion.png` (Frame 8):
  1: exact unarmed standing pose from `sakura_hub.png`, katana fully sheathed at her hip.
  2: dropping smoothly into a poised iaido stance, left hand bracing her single hip scabbard, right hand gripping the hilt.
  3: thumb nudging the guard open, beginning to pull the steel katana forward out of the hip scabbard.
  4: drawing the katana halfway forward-right out of the scabbard, ponytail swinging.
  5: blade clearing the scabbard in a clean upward-forward arc, red haori flaring slightly (single empty scabbard stays at her hip).
  6: bringing both hands cleanly onto the hilt as the blade settles into her combat angle.
  7: locking her feet and grip into combat stance, blade matching `sakura_01_locomotion.png` exactly.
  8: exact combat-ready idle pose from Row 1 Frame 1 of `sakura_01_locomotion.png`.
Row 2 - sheathe (8): smoothly animate Sakura transitioning from the EXACT combat idle pose in `sakura_01_locomotion.png` (Frame 1) back to the EXACT unarmed pose in `sakura_hub.png` (Frame 8):
  1: exact combat-ready idle pose from Row 1 Frame 1 of `sakura_01_locomotion.png`.
  2: lowering the blade in a crisp, formal iaido flourish while her left hand finds the mouth of her single hip scabbard.
  3: laying the spine of the blade cleanly onto the scabbard mouth at her hip (noto).
  4: sliding the blade halfway back-left into the hip scabbard.
  5: sliding the blade almost fully home into the scabbard.
  6: clicking the guard cleanly shut against the scabbard, rising out of her stance.
  7: releasing the hilt as her haori and ponytail settle cleanly.
  8: exact unarmed standing pose from Row 1 Frame 1 of `sakura_hub.png`.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `sakura_hub.png` exactly (true warm red haori, never pink).
- ONLY ONE katana and ONE black scabbard at her hip in every frame (never duplicate hilts or scabbards).
- Generous empty space between every sprite and both rows: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 16. Kuro — Draw & Sheathe (`kuro_draw.png`, 16 frames)

Attach: `art_source/npcs/kuro_hub/kuro_hub.png`, `art_source/heroes/kuro/kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `kuro_hub.png`, `kuro_01_locomotion.png`, and `kuro.png`.

IMPORTANT WEAPON RULE:
- Kuro carries ONLY ONE SINGLE SWORD: a straight/slightly curved matte-black NINJATO with a deep CRIMSON-RED cutting edge (matching the NINJATO diagram in `kuro.png` — NEVER orange or gold like Renji's sword!), worn in ONE single diagonal black scabbard on his back.
- NEVER draw two swords, twin blades, or two scabbards!
- Once drawn, subtle crisp pixel-art SHADOW WISPS (dark charcoal / deep shadowy purple-black hard-edged pixels, NO soft blur or bloom) emanate quietly off the crimson-edged black blade.

ENDPOINT TARGETS (CRITICAL):
- START POSE (unarmed): Row 1 Frame 1 of `kuro_hub.png` (relaxed upright standing, arms folded, his SINGLE ninjato sheathed in the single scabbard on his back).
- END POSE (combat ready): Row 1 Frame 1 of `kuro_01_locomotion.png` stance, but holding his canonical MATTE-BLACK ninjato with DEEP CRIMSON-RED cutting edge and subtle crisp dark shadow wisps rising off the blade (with the single empty scabbard on his back).

EXACT LAYOUT: 2 HORIZONTAL ROWS (16 sprites total, 8 per row), left to right:
Row 1 - draw (8): smoothly animate Kuro transitioning from the EXACT unarmed pose in `kuro_hub.png` (Frame 1) to his single-sword combat stance (Frame 8):
  1: exact unarmed standing pose from `kuro_hub.png`, arms folded, SINGLE sword sheathed in his single back scabbard.
  2: arms uncrossing, knees sinking silently, right gloved hand reaching crisply up over his shoulder onto the single sword hilt (left hand balanced low).
  3: pulling the SINGLE matte-black blade halfway free upward and forward out of his single back scabbard.
  4: blade clearing the back scabbard cleanly in a sharp overhead-forward arc, crimson scarf whipping back (only the single empty scabbard remains on his back).
  5: sweeping the SINGLE blade smoothly downward and forward; deep crimson-red edge glinting cleanly as tiny crisp dark shadow wisps begin peeling off the blade.
  6: snapping into his low combat stance holding the SINGLE matte-black, crimson-edged ninjato cleanly.
  7: locking his weight and grip as subtle crisp dark shadow wisps drift off the blade.
  8: combat-ready idle stance (matching `kuro_01_locomotion.png` pose) with his matte-black, crimson-edged ninjato and subtle dark shadow wisps (ONE sword only).
Row 2 - sheathe (8): smoothly animate Kuro transitioning from his single-sword combat stance (Frame 1) back to the EXACT unarmed pose in `kuro_hub.png` (Frame 8):
  1: combat-ready idle stance with his SINGLE matte-black, crimson-edged ninjato and subtle dark shadow wisps.
  2: crisp, economical flick of the SINGLE blade as the dark shadow wisps disperse cleanly, reversing his grip.
  3: lifting the SINGLE blade smoothly up toward his shoulder (shadow wisps gone).
  4: aligning the blade tip cleanly into the mouth of his single back scabbard.
  5: sliding the SINGLE blade halfway home into the back scabbard.
  6: sliding the blade completely home into the back scabbard as he rises upright.
  7: releasing the hilt and folding his arms cleanly across his chest as his crimson scarf settles.
  8: exact unarmed standing pose from Row 1 Frame 1 of `kuro_hub.png` (arms folded, single sword sheathed on back).

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `kuro_hub.png` and `kuro.png` exactly (matte black, dark graphite, deep crimson red, dark shadow wisps — NO orange or yellow on the blade).
- STRICTLY ONE SWORD AND ONE SCABBARD in every single frame (never two swords or two hilts).
- Generous empty space between every sprite and both rows: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row.
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

---

## 17. Volt — Draw & Sheathe (`volt_draw.png`, 16 frames)

Attach: `art_source/npcs/volt_hub/volt_hub.png`, `art_source/heroes/volt/volt_01_locomotion.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available.

Match the EXACT character design, colours, sprite height, pixel size, outline weight and shading of the attached `volt_hub.png` and `volt_01_locomotion.png`.

ENDPOINT TARGETS (CRITICAL):
- START POSE (unarmed): Row 1 Frame 1 of `volt_hub.png` (relaxed upright standing on the ground, thrusters off, gauntlets at her sides).
- END POSE (combat ready): Row 1 Frame 1 of `volt_01_locomotion.png` (exact hovering combat idle stance, thruster glow, and emitter gauntlets from `volt_01_locomotion.png`).

EXACT LAYOUT: 2 HORIZONTAL ROWS (16 sprites total, 8 per row), left to right:
Row 1 - draw (8): smoothly animate Volt transitioning from the EXACT unarmed pose in `volt_hub.png` (Frame 1) to the EXACT combat idle pose in `volt_01_locomotion.png` (Frame 8):
  1: exact relaxed standing pose from `volt_hub.png`, feet on ground, thrusters off.
  2: posture snapping to tactical alert, cyan visor brightening slightly, gauntlets lifting from her sides.
  3: gauntlets rising to chest height as crisp cyan ignition sparks appear under her thruster boots.
  4: lifting smoothly off the ground into a hover, thruster flames crisp pixel cyan.
  5: emitter gauntlets rotating and locking forward with crisp hard-edged cyan charge pixels at her wrists/palms.
  6: settling into full combat hover altitude, visor steady bright cyan.
  7: locking her exact combat hover posture matching `volt_01_locomotion.png`.
  8: exact combat-ready idle pose from Row 1 Frame 1 of `volt_01_locomotion.png`.
Row 2 - sheathe (8): smoothly animate Volt transitioning from the EXACT combat idle pose in `volt_01_locomotion.png` (Frame 1) back to the EXACT unarmed pose in `volt_hub.png` (Frame 8):
  1: exact combat-ready idle pose from Row 1 Frame 1 of `volt_01_locomotion.png`.
  2: emitter gauntlet charge pixels snapping off cleanly, gauntlets unlocking.
  3: gauntlets lowering smoothly as boot thrusters dim.
  4: descending smoothly toward the baseline, thruster glow fading to small cyan pixels.
  5: feet touching down cleanly onto the baseline, knees absorbing neatly.
  6: thrusters completely off, posture straightening.
  7: gauntlets resting neatly at her sides, visor softening back to calm cyan.
  8: exact relaxed standing pose from Row 1 Frame 1 of `volt_hub.png`.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, matching `volt_hub.png` and `volt_01_locomotion.png` exactly (crisp white, steel blue, dark undersuit, cyan accent).
- Generous empty space between every sprite and both rows: nothing touches a neighbour or the canvas edge.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (hover frames sit cleanly above it).
- SOLO character only: never draw another person, floor, walls, shadows, text, grid lines or UI.
```

