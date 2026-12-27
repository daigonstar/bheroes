# Ignis ("Inferno Brawler"): sprite-sheet prompts

Six sheets that redo Ignis from the finished reference sheet, `references/characters/ignis.png`. The old painted Ignis stays in the game until the new set is ready.

**What changes from the Ignis in the game now:**

| | In the game now | Reference sheet |
|---|---|---|
| Hair | short, dark red-orange | big wild mane, bright flame orange |
| Fists | red gloves under the wraps | white wraps over the whole fist |
| Lapels | thin, plain gold line | wide black, gold edges and a gold zigzag |
| Feet | black foot straps | bare, with white wraps |

The three ward scenes (the old dojo, the pier and the clinic roof) and the dojo memory still show a small stand-in from the first prototype. Sheets 5 and 6 replace it, and sheet 5 also lets Ignis sit down and eat at the noodle bar.

## How to run them

1. Make sheet 1 first and check it against the reference sheet: hair, lapels, fists and feet. Every other sheet copies it, so ask again until it's right.
2. Each prompt is complete. Attach the pictures named above it, then paste the whole block. Use 16:9 and at least 2K (2720 x 1530 is what the other heroes came out at).
3. **If your version can't paint a transparent background** (Nano Banana 2.1 can't), swap the first rule for this one. The packing tool cuts the green out by itself:
   `- One flat, solid, pure green background (#00FF00) everywhere that isn't the character or his fire. No green on the character and no green light on him.`
4. Save each sheet with the name in its heading. Sheets 1 to 5 go in `art_source/enemies/ignis_rival/`, sheet 6 in `art_source/heroes/ignis/`. Keep the old ones until all of sheets 1 to 4 are done, or Ignis will change clothes in the middle of the fight.

| # | Sheet | Used for | Frames |
|---|---|---|---|
| 1 | `ignis_rival_01.png` | the duel, and every sheet after it | 28 |
| 2 | `ignis_rival_02.png` | the duel | 29 |
| 3 | `ignis_rival_03_reactions.png` | the duel | 20 |
| 4 | `ignis_rival_04_scene.png` | the duel and the bunker | 19 |
| 5 | `ignis_rival_05_story.png` | the three ward scenes and the noodle bar | 24 |
| 6 | `ignis_00_memory.png` | the dojo memory | 32 |

## Packing them (for whoever puts them in the game)

- Sheets 1 to 4 keep the rows and frame counts of the old ones, so `art_source/enemies/ignis_rival/manifest.json` still fits. Its `scale_fix` numbers belong to the old paintings: set them again.
- The painted run always comes out as one step repeated, so the game's run is built by `tools/build_run_cycles.py` from one painted run frame. The `ignis_rival` entry there traces the old painting: trace the new one, run the script, then pack ([art-pipeline.md](dev/art-pipeline.md)).
- Sheet 5 needs a new entry in that manifest. Then point the `@cast IGNIS ignis` lines in `cinder_side`, `dock19` and `city_centre` at `ignis_rival`, and the `Ignis` node in `safehouse.tscn` at `sit` and `talk`.
- Sheet 6 already has its manifest, `art_source/heroes/ignis/manifest.json`.

---

## Sheet 1: `ignis_rival_01.png` (Standing, run, jab and haymaker)

Attach: `references/characters/ignis.png`, `art_source/heroes/renji/renji_01_locomotion.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines, shading contrast and character height of the attached Renji sprite sheet (Ignis is the same height, 72 px, but much broader). Copy only the drawing style from it, never Renji himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis ("Inferno Brawler"), exactly as on the attached reference sheet `ignis.png`: a big, loud, hot-headed young brawler. Take only the character from that sheet, not its background, notes or drawing style.
- Build: tall and very muscular, wide shoulders, thick bare arms, broader than Renji.
- Hair: a big, wild mane of bright flame-orange spikes sweeping up and back, darker red-orange underneath, with loose spikes over the forehead. It is as wide as his neck and jaw together, never short or neat.
- Face: thick dark-orange eyebrows, amber eyes, a cocky toothy grin.
- Top: a crimson sleeveless martial-arts gi with ragged torn shoulders, open in a deep V over his chest. Wide black lapels edged in gold with a thin gold zigzag running down them.
- Waist: a black cloth belt knotted at the front with two hanging ends; the gi's crimson skirt reaches just below it.
- Legs: baggy charcoal trousers gathered at the calves.
- Arms: off-white cloth wraps from the knuckles to just below the elbow. The wraps cover his fists: no red gloves.
- Feet: BARE feet with off-white cloth wrapped around the ankle and the middle of the foot, toes and heel showing. No black shoes, boots or foot straps.
- No weapon. He fights with his fists, and fire burns on the wraps when he attacks.

EXACT LAYOUT: 4 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - idle, looping (6): loose boxing stance, fists up, bouncing on his toes, impatient, grinning. A small lick of flame on the fists, the same size in every frame.
Row 2 - run, looping (8): hard forward sprint, body leaning well into it, chin out, arms pumping with bent elbows. Fists NOT on fire. In every frame both arms and both legs are clearly separate from the body and from each other, with the hands never in front of the legs.
Row 3 - light (6): 1 fist cocked at the chin (anticipation), 2-3 fast straight jab with a short lick of flame, 4-6 fist back, weight already going into the next one.
Row 4 - heavy (8): 1-2 whole body wound up, fist behind the hip, flames building (anticipation, must be very clear), 3-4 huge sweeping haymaker dragging an arc of fire, 5-8 over-committed, stumbling half a step, recovering.
```

## Sheet 2: `ignis_rival_02.png` (The big attacks)

Attach: your finished new `ignis_rival_01.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Ignis sprite sheet `ignis_rival_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis ("Inferno Brawler"), exactly as on the attached reference sheet `ignis.png`: a big, loud, hot-headed young brawler. Take only the character from that sheet, not its background, notes or drawing style.
- Build: tall and very muscular, wide shoulders, thick bare arms, broader than Renji.
- Hair: a big, wild mane of bright flame-orange spikes sweeping up and back, darker red-orange underneath, with loose spikes over the forehead. It is as wide as his neck and jaw together, never short or neat.
- Face: thick dark-orange eyebrows, amber eyes, a cocky toothy grin.
- Top: a crimson sleeveless martial-arts gi with ragged torn shoulders, open in a deep V over his chest. Wide black lapels edged in gold with a thin gold zigzag running down them.
- Waist: a black cloth belt knotted at the front with two hanging ends; the gi's crimson skirt reaches just below it.
- Legs: baggy charcoal trousers gathered at the calves.
- Arms: off-white cloth wraps from the knuckles to just below the elbow. The wraps cover his fists: no red gloves.
- Feet: BARE feet with off-white cloth wrapped around the ankle and the middle of the foot, toes and heel showing. No black shoes, boots or foot straps.
- No weapon. He fights with his fists, and fire burns on the wraps when he attacks.

EXACT LAYOUT: 4 HORIZONTAL ROWS (29 sprites), left to right:
Row 1 - sweep (6): 1 dropping low, one hand on the floor (anticipation), 2-3 long low leg sweep with a trail of flame at the heel, 4-6 back up to standing.
Row 2 - special (8): Inferno Rush: 1-2 crouched like a sprinter, both fists alight (anticipation, held), 3-5 stretched full-length charge, shoulder first, 6-8 skidding to a stop on his heels.
Row 3 - special2 (7): rising uppercut: 1 coiled low (anticipation), 2-4 leaping straight up behind one burning fist, 5-7 hanging, then dropping.
Row 4 - super (8): Magma Ring: 1-3 both fists raised overhead, burning white at the core (anticipation, held for a full second), 4-5 both fists driven into the floor, 6-8 kneeling, breathing, standing up.
```

## Sheet 3: `ignis_rival_03_reactions.png` (Blocking and getting hit)

Attach: your finished new `ignis_rival_01.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Ignis sprite sheet `ignis_rival_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis ("Inferno Brawler"), exactly as on the attached reference sheet `ignis.png`: a big, loud, hot-headed young brawler. Take only the character from that sheet, not its background, notes or drawing style.
- Build: tall and very muscular, wide shoulders, thick bare arms, broader than Renji.
- Hair: a big, wild mane of bright flame-orange spikes sweeping up and back, darker red-orange underneath, with loose spikes over the forehead. It is as wide as his neck and jaw together, never short or neat.
- Face: thick dark-orange eyebrows, amber eyes, a cocky toothy grin.
- Top: a crimson sleeveless martial-arts gi with ragged torn shoulders, open in a deep V over his chest. Wide black lapels edged in gold with a thin gold zigzag running down them.
- Waist: a black cloth belt knotted at the front with two hanging ends; the gi's crimson skirt reaches just below it.
- Legs: baggy charcoal trousers gathered at the calves.
- Arms: off-white cloth wraps from the knuckles to just below the elbow. The wraps cover his fists: no red gloves.
- Feet: BARE feet with off-white cloth wrapped around the ankle and the middle of the foot, toes and heel showing. No black shoes, boots or foot straps.
- No weapon. He fights with his fists, and fire burns on the wraps when he attacks.

EXACT LAYOUT: 5 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - block, looping (4): forearms crossed in front of the face, braced, grinning through the gap.
Row 2 - hurt (3): head snapped back, then a hunched flinch, then angry.
Row 3 - stagger, looping (5): reeling, flames gone out, one hand on his ribs.
Row 4 - knockdown (5): feet go out from under him, lands flat on his back, sits up looking around to see who saw.
Row 5 - rise (3): springing straight up into a high jump, one knee raised.
```

## Sheet 4: `ignis_rival_04_scene.png` (The talking parts of the duel)

Attach: your finished new `ignis_rival_01.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Ignis sprite sheet `ignis_rival_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis ("Inferno Brawler"), exactly as on the attached reference sheet `ignis.png`: a big, loud, hot-headed young brawler. Take only the character from that sheet, not its background, notes or drawing style.
- Build: tall and very muscular, wide shoulders, thick bare arms, broader than Renji.
- Hair: a big, wild mane of bright flame-orange spikes sweeping up and back, darker red-orange underneath, with loose spikes over the forehead. It is as wide as his neck and jaw together, never short or neat.
- Face: thick dark-orange eyebrows, amber eyes, a cocky toothy grin.
- Top: a crimson sleeveless martial-arts gi with ragged torn shoulders, open in a deep V over his chest. Wide black lapels edged in gold with a thin gold zigzag running down them.
- Waist: a black cloth belt knotted at the front with two hanging ends; the gi's crimson skirt reaches just below it.
- Legs: baggy charcoal trousers gathered at the calves.
- Arms: off-white cloth wraps from the knuckles to just below the elbow. The wraps cover his fists: no red gloves.
- Feet: BARE feet with off-white cloth wrapped around the ankle and the middle of the foot, toes and heel showing. No black shoes, boots or foot straps.
- No weapon. He fights with his fists, and fire burns on the wraps when he attacks.

EXACT LAYOUT: 4 HORIZONTAL ROWS (19 sprites), left to right:
Row 1 - lock, looping (4): leaning in with one forearm pressed hard against something unseen in front of his face, teeth bared, arms shaking.
Row 2 - flustered, looping (6): backing off with both palms up, blushing, looking anywhere but ahead, one fist wrap still smouldering.
Row 3 - throw (5): pulls a small flat grey slate from his belt and throws it underarm without looking.
Row 4 - leave, looping (4): walking away, back turned to us, one hand lifted in half a wave, head slightly turned.
```

## Sheet 5: `ignis_rival_05_story.png` (Ward scenes and the noodle bar (new))

Attach: your finished new `ignis_rival_01.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Ignis sprite sheet `ignis_rival_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis ("Inferno Brawler"), exactly as on the attached reference sheet `ignis.png`: a big, loud, hot-headed young brawler. Take only the character from that sheet, not its background, notes or drawing style.
- Build: tall and very muscular, wide shoulders, thick bare arms, broader than Renji.
- Hair: a big, wild mane of bright flame-orange spikes sweeping up and back, darker red-orange underneath, with loose spikes over the forehead. It is as wide as his neck and jaw together, never short or neat.
- Face: thick dark-orange eyebrows, amber eyes, a cocky toothy grin.
- Top: a crimson sleeveless martial-arts gi with ragged torn shoulders, open in a deep V over his chest. Wide black lapels edged in gold with a thin gold zigzag running down them.
- Waist: a black cloth belt knotted at the front with two hanging ends; the gi's crimson skirt reaches just below it.
- Legs: baggy charcoal trousers gathered at the calves.
- Arms: off-white cloth wraps from the knuckles to just below the elbow. The wraps cover his fists: no red gloves.
- Feet: BARE feet with off-white cloth wrapped around the ankle and the middle of the foot, toes and heel showing. No black shoes, boots or foot straps.
- No weapon. He fights with his fists, and fire burns on the wraps when he attacks.

EXACT LAYOUT: 4 HORIZONTAL ROWS (24 sprites), left to right. No fire anywhere on this sheet:
Row 1 - crossed, looping (4): standing tall with his arms folded, chin up, breathing, pretending not to care.
Row 2 - jump_squat (2) + apex (2) + fall (2) + land (2) = 8 sprites: 1-2 knees bending deep, arms back, about to leap; 3-4 at the top of a high jump, knees tucked; 5-6 dropping feet first, hair and belt streaming up; 7-8 landing in a deep crouch, then standing up.
Row 3 - sit, looping (6): sitting on a stool that is not drawn, side on, thighs level and feet hanging, hunched over a noodle bowl held close to his chin, shovelling noodles in with chopsticks, cheeks full.
Row 4 - talk, looping (6): sitting the same way, bowl in one hand, twisting round to shout happily, waving the chopsticks.
```

## Sheet 6: `ignis_00_memory.png` (Three years ago, in the dojo)

Attach: your finished new `ignis_rival_01.png`, `references/characters/ignis.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached Ignis sprite sheet `ignis_rival_01.png` for height, pixel size, outline weight and shading. His clothes are different here, as described below.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or his fire, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background. Flames are solid pixel shapes with hard edges: yellow-white core, orange body, red tips.
- Limited palette of about 32 colours. The gi is a deep crimson (about #a81c2b); the hair is a much brighter flame orange (about #ff7a1a). Keep the two clearly apart: the hair is never red.
- Every sprite faces RIGHT unless its row says otherwise, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no fist, flame, belt end or foot touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

CHARACTER: Ignis three years ago at 17 years old — a lean, energetic teenage dojo student, clearly the same person as on the attached reference sheet `ignis.png` (where he is 20) but MUCH less muscular (slim, wiry athletic build, narrower shoulders, thinner arms) and with a softer, younger, more innocent-looking face. Take only the character likeness from that sheet, not his 20-year-old bulk, background, notes or drawing style.
- Hair and face: the same wild bright flame-orange spikes, but a softer, rounder, more innocent teenage face with bright amber eyes and an eager, open, good-natured grin (never hardened or cocky).
- Clothes: a plain rust-red sleeveless training jacket hanging open, clean and not torn, with no gold and no pattern; a plain black belt; charcoal training trousers gathered at the calves.
- Off-white cloth tape on his fists and forearms, bare feet with nothing on them.
- No weapon, scars or armour. Fire only on the fists, only when he strikes.

EXACT LAYOUT: 6 HORIZONTAL ROWS (32 sprites), left to right:
Row 1 - idle, looping (6): loose boxing stance, bouncing on his toes, impatient.
Row 2 - light (6): a fast straight punch with a short lick of flame, fist back at his chin by the last frame.
Row 3 - heavy (8): a big sweeping hook that drags an arc of fire behind it, over-committed, then a grinning recovery.
Row 4 - block, looping (4): forearms crossed in front of his face, braced.
Row 5 - hurt (4): thrown back, one arm up against heat and falling ash.
Row 6 - crossed, looping (4): standing at ease with his arms folded, breathing, looking up, proud and trying to hide it.
```

---

## Sheet 7: `renji_00_memory.png` (16-year-old Renji in the dojo — wooden bokken)

Save as: `art_source/npcs/renji_young/renji_00_memory.png`.
Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `references/characters/renji.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines and shading contrast of the attached Renji sprite sheet `renji_01_locomotion.png`. He is 3 years younger here (16 years old), slightly shorter and slimmer, in plain dojo training clothes with a wooden practice sword.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. NO fire, NO glowing blade, NO red ember effects anywhere on this sheet.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row.
- Generous empty space between every sprite horizontally and between every row vertically: no sword tip, foot or arm touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- SOLO character only: never draw an opponent, target or duplicate.
- No furniture, ground shadows, text, numbers, labels or UI.

CHARACTER: Renji three years ago at 16 years old — a lean teenage dojo student, clearly the same boy as in `renji.png` (where he is 19) but younger, slightly slimmer, and with a softer, earnest, less haunted face.
- Hair and face: spiky black hair (matching `renji.png`), dark focused eyes, youthful 16-year-old features — serious and determined in training, not yet worn down.
- Clothes: a plain dark charcoal/slate-navy cotton martial-arts training gi jacket tied with a simple worn cloth belt, sleeves pushed/rolled up slightly, loose dark training trousers, simple cloth wraps on his ankles / bare dojo feet (or plain dark tabi). NO long armoured coat, NO dark scarf, NO metal armour plates.
- Weapon: a plain warm-brown WOODEN practice sword (bokken) — solid wood, no scabbard, no steel, no fire or glow.

EXACT LAYOUT: 6 HORIZONTAL ROWS (32 sprites), left to right:
Row 1 - idle, looping (6): disciplined two-handed dojo stance holding the wooden bokken angled forward, knees bent, calm breathing.
Row 2 - light1 (6): quick diagonal downward wooden bokken slash, crisp wood motion arc (no fire), recovering cleanly.
Row 3 - light2 (6): swift horizontal-upward return slash with the wooden bokken, stepping slightly into it, recovering cleanly.
Row 4 - heavy (6): raising the wooden bokken high overhead with both hands (anticipation), then driving a strong two-handed vertical strike straight down, recovering cleanly.
Row 5 - block, looping (4): holding the wooden bokken braced diagonally across his chest/front with both hands, knees set, absorbing an impact.
Row 6 - hurt (4): knocked backward off balance, one arm shielding his face against heat and falling ash, still gripping the wooden bokken.
```
