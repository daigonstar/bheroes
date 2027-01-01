# Ward-3 art still to make

Only what is missing. The whole ward is playable now: its buildings, streets and rooms are finished 3D sets built in Blender (`tools/blender/build_ward3.py`), and the people and enemies on this list use stand-ins. Do these in any order.

**5 pictures to make: 2 sheets of people, 2 of enemies and the sky. The containment unit is done, and its prompts stay here in case it needs redoing. Chrono has a page of his own: [chrono_sprite_prompts.md](chrono_sprite_prompts.md).**

One rule for all of it: the Time Scar and everything it touches glows **emerald** (`#34d399`). Never violet or purple.

### People (2 sheets, 4 people on each)

| Done | Who | Save as |
|---|---|---|
| [ ] | Mrs. Oyama, Tomoe, Mrs. Hane, a neighbour | `art_source/npcs/ward3_people/people_1.png` |
| [ ] | Two clinic volunteers, a resident in the queue, the man in the white shirt | `art_source/npcs/ward3_people/people_2.png` |

### Enemies (2, two sheets each)

| Done | Who | Save as |
|---|---|---|
| [x] | Containment unit, sheet 1 | `art_source/enemies/containment_unit/containment_unit_01.png` |
| [x] | Containment unit, sheet 2 | `art_source/enemies/containment_unit/containment_unit_02_reactions.png` |
| [ ] | Containment Warden, sheet 1 | `art_source/enemies/containment_warden/containment_warden_01.png` |
| [ ] | Containment Warden, sheet 2 | `art_source/enemies/containment_warden/containment_warden_02_reactions.png` |

### Sky (1 picture)

| Done | What | Save as |
|---|---|---|
| [ ] | The sky over the Time Scar | `assets/textures/ward3/ward3_sky.png` |

**Stand-ins until then:** Mrs. Oyama, Tomoe, Mrs. Hane and the neighbours wear borrowed sheets dressed to match the looks below (`tools/make_painted_people.py`). The Warden is the Escort Sergeant. The sky is the city centre's with its colours changed (`tools/make_ward3_sky.py`).

**Nothing needed for:** the cracks, stasis pockets, hanging rain, clocks and canisters, which are drawn by scripts, and the buildings, vans, bus and debris, which are 3D.

---

## People (2 sheets, 4 people on each)

Each person gets one row of 10 frames: four standing and six talking. They stand close to the hero, so faces and hands matter here.

Each prompt below is complete, so **don't** add a Style block. Attach your finished Renji sheet 1 (`art_source/heroes/renji/renji_01_locomotion.png`), for pixel size only. Save each picture under the name above it, or just send it here and I'll put it in. If your version can't paint a transparent background, ask for flat pure green (`#00FF00`) instead of the first rule.

Names, ages and looks are my suggestion. Change a row if you see someone differently.

### People sheet 1: `art_source/npcs/ward3_people/people_1.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: Mrs. Oyama, in her seventies, who runs the walkways: small and upright, silver hair pinned flat, a brick-red quilted jacket with a patched elbow, a flowered apron, a pencil behind one ear and a folded list in one hand.
  Frames 1-4, standing: weight on one hip, checking the list, looking up.
  Frames 5-10, talking: counting something off on her fingers, then a firm nod.
Row 2: Tomoe, a night telephone operator in her thirties: dark hair in a loose low bun, a heavy old headset with a curled cable, a mustard cardigan over a pale blouse, tired eyes, fingerless gloves.
  Frames 1-4, standing: one hand holding the headset to an ear, listening to somebody far away.
  Frames 5-10, talking: a hand up, 'one moment', then plugging an invisible cable in mid-air.
Row 3: Mrs. Hane, a school caretaker of about seventy: thin, stooped, grey hair in a bun, a work apron, the school bell in one hand and a book in the other.
  Frames 1-4, standing: holding the register, looking along a corridor that isn't there.
  Frames 5-10, talking: opening the register, running a finger down the page, closing it gently.
Row 4: a tenement neighbour of about forty: a green knitted hat, a thick grey jumper with rolled sleeves, a ladle in one hand, a tea towel over the shoulder.
  Frames 1-4, standing: stirring the air slowly with the ladle.
  Frames 5-10, talking: pointing the ladle up the stairs, then a shrug and a smile.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- In each row all 10 frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours per person. No soft glow, blur or halos.
- Everyone faces right, three-quarter view. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
```

### People sheet 2: `art_source/npcs/ward3_people/people_2.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: a clinic volunteer in their twenties: a clean white tabard over an orange-trimmed raincoat, a friendly badge with no writing on it, a folded grey blanket over one arm.
  Frames 1-4, standing: smiling, shifting the blanket from arm to arm.
  Frames 5-10, talking: holding the blanket out with both hands, head tilted kindly.
Row 2: a second clinic volunteer, about fifty: the same white tabard, short grey hair, a clipboard, comfortable shoes.
  Frames 1-4, standing: ticking the clipboard, glancing up.
  Frames 5-10, talking: one arm out towards a van, 'this way, take your time'.
Row 3: a resident in the queue, about sixty: a long brown coat buttoned wrong, a paper cup of soup held in both hands, unshaven.
  Frames 1-4, standing: blowing on the soup.
  Frames 5-10, talking: half a step forward, asking something, stepping back.
Row 4: a man in a white shirt and loosened tie, about thirty-five, a Hollow: blank pale eyes, a briefcase, one wrist lifted as if to read a watch. Standing perfectly still, only the shirt moves a little in all 10 frames.
  Frames 1-4, standing: the same frozen pose, the shirt hem stirring.
  Frames 5-10, talking: the same frozen pose, lips just moving.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- In each row all 10 frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours per person. No soft glow, blur or halos.
- Everyone faces right, three-quarter view. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
```

---

## Enemies

Attach the trooper sheet (`art_source/enemies/trooper/`, sheet 1) for pixel size and to keep them in the same army. For each second sheet, attach the first one too.

### Containment unit, sheet 1: `art_source/enemies/containment_unit/containment_unit_01.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available. Match the pixel size, outline weight, shading and character height of the attached sheet.

CHARACTER: an Archon containment trooper. Matte charcoal riot armour with worn off-white panels, a sealed full-face helmet with a narrow horizontal visor, a bandolier of finger-long emerald glass canisters across the chest, a short baton in the right hand and a stubby canister launcher under the left arm. Heavy boots with frost-pale dust to the knee.

EXACT LAYOUT: 5 HORIZONTAL ROWS (35 sprites), left to right:
Row 1 - idle, looping (6): standing guard, baton low, breathing, the canisters swaying a little.
Row 2 - walk, looping (8): a heavy, careful march, knees bent.
Row 3 - throw (8): 1-3 arm back with one glowing canister (anticipation, must be very clear), 4-5 lobbing it forward in an arc, 6-8 arm still out, empty-handed. Do not draw the canister once it has left the hand.
Row 4 - reload (6): head down, feeding a new canister from the bandolier into the launcher, not looking up.
Row 5 - baton swing (7): 1-3 baton raised behind the shoulder (anticipation), 4-5 a short flat swing, 6-7 recovering.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- The same height, build and pixel scale in every frame.
- In each row all frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours. No soft glow, blur or halos.
- Every sprite faces right. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
- Any light from the canisters is emerald green (about #34d399), solid pixel shapes with hard edges.
```

### Containment unit, sheet 2: `art_source/enemies/containment_unit/containment_unit_02_reactions.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available. Match the pixel size, outline weight, shading and character height of the attached sheet.

CHARACTER: an Archon containment trooper. Matte charcoal riot armour with worn off-white panels, a sealed full-face helmet with a narrow horizontal visor, a bandolier of finger-long emerald glass canisters across the chest, a short baton in the right hand and a stubby canister launcher under the left arm. Heavy boots with frost-pale dust to the knee.

EXACT LAYOUT: 5 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - hurt (4): rocked back on the heels, head snapping aside.
Row 2 - launched, looping (4): thrown in the air, back arched, limbs loose.
Row 3 - knocked down (6): landing on the back, bouncing once, lying still.
Row 4 - getting up (6): rolling over, one knee, standing.
Row 5 - beaten (8): dropping to the knees, baton falling, folding forward, lying still.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- The same height, build and pixel scale in every frame.
- In each row all frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours. No soft glow, blur or halos.
- Every sprite faces right. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
- Any light from the canisters is emerald green (about #34d399), solid pixel shapes with hard edges.
```

### Containment Warden, sheet 1: `art_source/enemies/containment_warden/containment_warden_01.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available. Match the pixel size, outline weight, shading and character height of the attached sheet.

CHARACTER: the Containment Warden, who runs the squads. A head taller and much broader than the troopers: an ankle-length charcoal storm coat over heavy armour, a tall curved shield with an emerald strip light down the middle, a long shock baton, a scratched full-face helmet with one cracked lens, six emerald canisters on the belt. The coat hem hangs a little wrong, as if it were moving slower than the rest.

EXACT LAYOUT: 5 HORIZONTAL ROWS (39 sprites), left to right:
Row 1 - idle, looping (6): shield planted, baton resting on its top edge, coat drifting too slowly.
Row 2 - walk, looping (8): slow and heavy, shield always in front.
Row 3 - baton, two swings (10): 1-2 baton high (anticipation), 3-4 a high flat swing, 5-6 baton low (anticipation), 7-8 a low swing at the shins, 9-10 recovering.
Row 4 - shield rush (8): 1-3 crouched behind the shield, leaning far back (anticipation, must be very clear), 4-6 charging with the shield flat in front, 7-8 stumbling to a stop with the shield swung wide open and the chest showing.
Row 5 - canisters (7): 1-3 two canisters pulled from the belt, 4-5 one tossed forward and one over the shoulder, 6-7 hand back on the baton. Do not draw a canister once it has left the hand.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- The same height, build and pixel scale in every frame.
- In each row all frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours. No soft glow, blur or halos.
- Every sprite faces right. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
- Any light from the canisters is emerald green (about #34d399), solid pixel shapes with hard edges.
```

### Containment Warden, sheet 2: `art_source/enemies/containment_warden/containment_warden_02_reactions.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available. Match the pixel size, outline weight, shading and character height of the attached sheet.

CHARACTER: the Containment Warden, who runs the squads. A head taller and much broader than the troopers: an ankle-length charcoal storm coat over heavy armour, a tall curved shield with an emerald strip light down the middle, a long shock baton, a scratched full-face helmet with one cracked lens, six emerald canisters on the belt. The coat hem hangs a little wrong, as if it were moving slower than the rest.

EXACT LAYOUT: 4 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - seal (9): 1-4 the shield lifted high in both hands, its strip light at full brightness (anticipation), 5-6 slammed edge-down into the floor, 7-9 leaning on it, getting up. No wave along the floor: the game draws it.
Row 2 - hurt (4): the shield jolts, the helmet turns aside.
Row 3 - reeling, looping (6): down on one knee, one hand on the floor, shaking the head.
Row 4 - beaten (9): the shield falls away, the helmet comes off in one hand, an ordinary exhausted face of about fifty, sitting down hard, looking around as if waking up.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- The same height, build and pixel scale in every frame.
- In each row all frames share the same feet position, height and pixel scale, and the feet stand on one straight line.
- Chunky, crisp pixel art, hard edges, dark outlines, about 32 colours. No soft glow, blur or halos.
- Every sprite faces right. Wide empty space between sprites; nothing touches a neighbour or the edge.
- No text, numbers, labels, ground shadows, frames or grid lines. No violet or purple anywhere.
- Any light from the canisters is emerald green (about #34d399), solid pixel shapes with hard edges.
```

---

## Sky: `assets/textures/ward3/ward3_sky.png`

Attach `assets/textures/centre/centre_sky.png` for the style. The game wants 1024 x 512, so any 2:1 picture can be made to fit. If you replace it, don't run `tools/make_ward3_sky.py` again: it writes over the file.

```text
Create a 2:1 wide 32-bit era pixel-art sky for the far background of a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), at the largest resolution available. Match the pixel size and painting style of the attached sky.

Heavy, layered storm clouds just before dawn, in deep blue-black and slate teal. The clouds are perfectly still, as if a photograph, and lit from below by a cold emerald glow (about #34d399) from somewhere low behind the city. A few long, thin breaks in the cloud follow the same direction, like cracks in glass, and are a little brighter. Darkest at the top, brightest low down.

RULES:
- Sky only: no buildings, no ground, no moon, no sun, no birds, no lightning, no rain, no text.
- The left and right edges must match, so the picture can repeat sideways without a visible join.
- About 48 colours, chunky crisp pixels, no soft gradients or blur.
- Only blue-black, teal and emerald. No violet, purple, pink or orange anywhere.
```

## Putting them in (for whoever packs them)

People go through `tools/pack_hero_sheets.py` with a manifest like the one in `art_source/npcs/centre_people/`. Then change **Sheet Id** on the people under `Stage/People` in the Ward-3 scenes. For the enemies, copy the `clinic_director` manifest, and point `sprite_sheet` in `scenes/enemies/containment_unit.tscn` and `containment_warden.tscn` at the new `anims.json`. Animation names have to match the ones the script asks for ([art-pipeline.md](dev/art-pipeline.md)).
