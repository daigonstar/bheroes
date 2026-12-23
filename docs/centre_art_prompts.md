# City Centre art still to make

Only what is missing. Checked against the game on 23 December 2026: every person, enemy and set piece in the ward is either painted or on this list. The ward is playable now with stand-ins, so do these in any order. What's finished is in [centre_art_done.md](centre_art_done.md).

**4 pictures to make: 2 sheets of people and 2 of the rail-lancer.**

### People (2 sheets, 4 people on each)

| Done | Who | Save as |
|---|---|---|
| [ ] | Haruto, Joss Arlen, the pawnbroker, the guard | `art_source/npcs/centre_people/people_3.png` |
| [ ] | Nozomi, Gran, stallholder in the mustard cap, stallholder with lilac hair | `art_source/npcs/centre_people/people_4.png` |

### Enemy (1, two sheets)

| Done | Who | Save as |
|---|---|---|
| [ ] | Rail-lancer, sheet 1 | `art_source/enemies/rail_lancer/rail_lancer_01.png` |
| [ ] | Rail-lancer, sheet 2 | `art_source/enemies/rail_lancer/rail_lancer_02_reactions.png` |

The rail-lancer is shared with Ward-7, and two of them are up here (the High Platform and the watching room). The prompt is in the [Ward-7 list](https://github.com/daigonstar/bheroes/blob/main/docs/ward7_art_prompts.md). The troopers, riot troopers, bruiser and drones already have finished art.

**Nothing needed for:** the name signs and hanging shop signs (they are only words, written by a script in the game's own fonts), or the buildings, lifts and gondola, which are 3D.

---

## People with something to say (2 sheets, 4 people on each)

Eight people on two sheets. Each person gets one row of 10 frames: four standing and six talking. They stand close to the hero, so faces and hands matter here.

Each prompt below is complete, so **don't** add a Style block. Attach your finished Renji sheet 1, for pixel size only. Save each picture under the name above it, or just send it here and I'll put it in. You can do one sheet at a time: people whose sheet isn't there yet keep their stand-in.

Names, ages and looks are my suggestion. Change a row if you see someone differently.

### People sheet 3: `art_source/npcs/centre_people/people_3.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: Haruto, about forty, a former train driver: short brown hair, a long slate coat, an orange knitted scarf, an old rail company cap in one hand.
  Frames 1-4, standing: head tilted, listening to a wall.
  Frames 5-10, talking: one finger raised for quiet, then knocking on the air three times.
Row 2: Joss Arlen, a broad dock crane fitter in his forties who has been very ill: cropped hair, hollow cheeks, an orange work jacket with a dock crew patch over a hospital gown and grey trousers.
  Frames 1-4, standing: swaying slightly, staring straight ahead, lips just moving.
  Frames 5-10, talking: blinking, looking at his own hands, then up.
Row 3: a pawnbroker in their sixties: white hair under a green cap, a brown cardigan with a brass loupe on a chain, broad and slow.
  Frames 1-4, standing: polishing the loupe on a sleeve.
  Frames 5-10, talking: holding something small up to the light, then lowering it.
Row 4: a clinic security guard: clean white armour vest over a blue-grey uniform, a white helmet with a cyan visor, hands behind the back, unarmed.
  Frames 1-4, standing: perfectly still, one slow turn of the head.
  Frames 5-10, talking: one flat palm raised: this way is closed.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row.
- Clear empty space between every sprite and every row: no hand, prop or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand and never disappears.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline, with the feet in the same place.
- Each frame is a small, even step from the one before, so the row loops smoothly.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. The same natural light on every frame.
- No weapons and nothing that glows.
- No stall, counter, wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```

### People sheet 4: `art_source/npcs/centre_people/people_4.png`

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. Match the pixel size, outline weight and shading of the attached sheet, but draw completely different people.

EXACT LAYOUT: 4 HORIZONTAL ROWS of 10 sprites, 40 sprites in all, in 10 evenly spaced columns. Each row is ONE person, the same person in all 10 frames. In every row, frames 1 to 4 are a slow looping standing pose (frame 1 is a plain upright pose, frame 3 is a blink) and frames 5 to 10 are a smooth looping talking gesture.

Row 1: Nozomi, a child of about nine from Cinder-Ward who has never been past the wall until today: dark bob, an orange raincoat too big for them, a cream scarf, mended boots, a smooth stone in one hand.
  Frames 1-4, standing: up on tiptoe to see further, then down again.
  Frames 5-10, talking: both arms out, telling a story much bigger than they are.
Row 2: Gran, in her seventies, Nozomi's grandmother: white hair in a bun, a long moss-green coat with an orange lining, a little stooped, a cloth bundle at her feet.
  Frames 1-4, standing: hands folded, looking slowly around the station.
  Frames 5-10, talking: a small nod, one hand resting on the air at a child's height.
Row 3: a stallholder in their fifties: a mustard flat cap, a rust-red apron over a grey jumper, broad, rolled sleeves.
  Frames 1-4, standing: wiping hands on the apron.
  Frames 5-10, talking: holding out something wrapped in paper.
Row 4: a stallholder in their sixties: pale lilac hair in a bun, a long navy work coat with an orange collar, pockets full of tools.
  Frames 1-4, standing: arms folded, watching the lane.
  Frames 5-10, talking: tapping a palm: that's the price.

RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Draw every person at the same large size, about 260 pixels tall, filling most of the height of the row, the child too (the game makes them small).
- Clear empty space between every sprite and every row: no hand, prop or coat touches the next frame, the next row or the canvas edge.
- Each person keeps exactly the same face, clothes, colours, belongings and size in all 10 frames. Anything they carry stays in the same hand and never disappears.
- Every sprite faces RIGHT. All 10 sprites in a row stand on one shared horizontal baseline, with the feet in the same place.
- Each frame is a small, even step from the one before, so the row loops smoothly.
- Chunky, crisp pixel art with one consistent pixel size. Hard edges only: no glow, blur, soft halos or drop shadows.
- Clean city-night colours: charcoal, navy, cream and off-white cloth with small bright accents, cool blue-white rim highlights. The same natural light on every frame.
- No weapons and nothing that glows.
- No stall, counter, wall, floor, other people, grid lines, ground shadows, text, numbers, labels or UI.
```
