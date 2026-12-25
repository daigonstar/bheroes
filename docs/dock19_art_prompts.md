# Dock 19 art prompts (Nano Banana 3)

What Dock 19 still needs from you. The stage is playable now with stand-ins from the Lodestone references, so do these in any order; each one drops in on its own. **Ignis is done and in the game**; his prompts stay here in case you want to redraw a sheet.

| Character | id | Height | Sheets | Frames | Stand-in today |
|---|---|---|---|---|---|
| Ignis, the rival (boss) | `ignis_rival` | 72 px | 4 | 96 | none, his own art is in |
| Syndicate burner | `burner` | 72 px | 2 | 38 | `stage2_magma_trooper.png` |
| Cargo loader | `loader_mech` | 116 px | 2 | 45 | `stage1_boss_enforcer.png` |

Eight people and two environment sheets are further down. The barge, ships, cranes, lighthouse and water are 3D and need nothing.

## How to run them

1. For each character, make **sheet 1 first** with the reference image under it attached. For later sheets attach **your finished sheet 1** too, so the size, colours and outline stay the same.
2. Paste the **Style block**, then the character block, then the sheet's **Layout block**.
3. Save the PNGs next to the character's `manifest.json` (already made, in `art_source/enemies/<id>/`) with the file names given.
4. Pack: `python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json`. It writes `assets/enemies/<id>/`, and the game uses it straight away.
5. For the burner and the loader, add the id to `PACKED` near the bottom of `tools/build_placeholder_sprites.py`, so that script can't put the stand-in back over your art.

Frame 1 of every attack row is the **anticipation pose**: the game holds it during the wind-up. It is how the player knows what is coming, so keep it clear.

---

## Style block (paste at the top of every character prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: charcoal and tarred canvas, dull steel, near-black undersuits, warm orange rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

---

## Ignis, the rival (boss) (`ignis_rival`, 72 px)

Attach: `references/lodestone-beacon/games/sprites/ignis.png` and `references/lodestone-beacon/games/portraits/ignis.png`.

```text
CHARACTER: Ignis, a hotheaded young powerhouse brawler, broader in the shoulder than the other heroes. Wild spiky flame-orange hair and a fierce grin. Torn-sleeved crimson martial-arts vest with black and gold lapels, black belt, loose charcoal gi trousers, white cloth wraps from knuckle to elbow, dark boots with shin wraps. No weapon: he fights with his fists, and small flames lick around his knuckles. He trained in the same dojo as Renji, so his stances are the same school, only louder. Accent colour: orange fire on the fists and shins only.
```

**Sheet 1** (`ignis_rival_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - idle, looping (6): loose boxing stance, bouncing on his toes, impatient, fists smoking.
Row 2 - run, looping (8): hard forward sprint, shoulders low, chin out.
Row 3 - light (6): 1 fist cocked at the chin (anticipation), 2-3 fast straight jab with a short lick of flame, 4-6 fist back, weight already going into the next one.
Row 4 - heavy (8): 1 whole body wound up, fist behind the hip, flames building (anticipation, must be very clear), 2-4 huge sweeping haymaker dragging an arc of fire, 5-8 over-committed, stumbling half a step, recovering.
```

**Sheet 2** (`ignis_rival_02.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (29 sprites), left to right:
Row 1 - sweep (6): 1 dropping low, one hand on the floor (anticipation), 2-3 long low leg sweep with a trail of flame at the heel, 4-6 back up to standing.
Row 2 - special (8): Inferno Rush: 1-2 crouched like a sprinter, both fists alight (anticipation, held), 3-5 stretched full-length charge, shoulder first, 6-8 skidding to a stop on his heels.
Row 3 - special2 (7): rising uppercut: 1 coiled low (anticipation), 2-4 leaping straight up behind one burning fist, 5-7 hanging, then dropping.
Row 4 - super (8): Magma Ring: 1-3 both fists raised overhead, burning white at the core (anticipation, held for a full second), 4-5 both fists driven into the floor, 6-8 kneeling, breathing, standing up.
```

**Sheet 3** (`ignis_rival_03_reactions.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - block, looping (4): forearms crossed in front of the face, braced, grinning through the gap.
Row 2 - hurt (3): head snapped back, then a hunched flinch, then angry.
Row 3 - stagger, looping (5): reeling, flames gone out, one hand on his ribs.
Row 4 - knockdown (5): feet go out from under him, lands flat on his back, sits up looking around to see who saw.
Row 5 - rise (3): springing straight up into a high jump, one knee raised.
```

**Sheet 4** (`ignis_rival_04_scene.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (19 sprites), left to right:
Row 1 - lock, looping (4): leaning in with one forearm pressed hard against something unseen in front of his face, teeth bared, arms shaking.
Row 2 - flustered, looping (6): backing off with both palms up, blushing, looking anywhere but ahead, one sleeve still smouldering.
Row 3 - throw (5): pulls a small flat slate from his belt and throws it underarm without looking.
Row 4 - leave, looping (4): back turned, one hand lifted in half a wave, head slightly turned.
```

Sheet 4 is for the talking parts of the duel (`ignis_duel.gd` plays its rows). **All four sheets are drawn and in the game.** To change one, replace its PNG and pack again. The manifest splits the big attacks into a wind-up and a strike (`heavy_windup`, `heavy`), so the strike lands when the hit does.

## Syndicate burner (`burner`, 72 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/stage2_magma_trooper.png`.

```text
CHARACTER: a Syndicate burner, hired to destroy evidence. A stocky figure in a heavy soot-stained fireproof coat and rubber boots, a riveted helmet with one narrow amber eye slit, a big dented fuel tank strapped to the back (this is the weak spot, so it must be clearly visible from the side), a hose over the shoulder and a long flame lance held in both hands with a tiny pilot light at the tip. Accent colour: amber (eye slit, pilot light, tank gauge).
```

**Sheet 1** (`burner_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (26 sprites), left to right:
Row 1 - idle, looping (6): heavy breathing, lance held low, pilot light flickering.
Row 2 - walk, looping (8): slow flat-footed trudge, tank swaying.
Row 3 - spray (6): 1 leaning back, lance raised, pilot light flaring (anticipation, must be very clear), 2-5 leaning into the recoil with the lance level and shaking, 6 lance dripping. Draw no long flame: the game draws it.
Row 4 - splash (6): 1 lance swung back behind the hip (anticipation), 2-3 a wide underarm sling, 4-6 recover.
```

**Sheet 2** (`burner_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2): struck in the chest, then a hunched flinch.
Row 2 - stagger, looping (5): reeling off balance, one hand out, weapon hand hanging.
Row 3 - launched, looping (2): knocked into the air, back arched, limbs loose.
Row 4 - ko (3): hits the ground, rolls onto the back, lies still.
```

## Cargo loader (`loader_mech`, 116 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/stage1_boss_enforcer.png`.

```text
CHARACTER: a stolen dockside cargo loader, a squat walking machine with a driver inside. Scratched yellow-and-black hazard paint over dull steel, two thick stubby legs with wide flat feet, a caged cab in the chest where a small helmeted driver can just be seen, one huge hydraulic grab arm and one short arm with a hook, an exhaust stack on the back. Heavy, slow, dented. Accent colour: one red working lamp above the cab.
```

**Sheet 1** (`loader_mech_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - idle, looping (4): engine idling, whole frame shuddering slightly, exhaust puffing.
Row 2 - walk, looping (8): heavy side-to-side stomp.
Row 3 - swing (7): 1-2 the big arm drawn far back, hydraulics extended (anticipation), 3-4 a wide sideways swing, 5-7 dragged round by its own weight.
Row 4 - stomp (6): 1-2 one foot lifted high, body tilted back (anticipation), 3 foot slammed down, 4-6 settling.
```

**Sheet 2** (`loader_mech_02.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - haul_windup, looping (4): head and shoulders lowered like a bull, one foot scraping the ground, red lamp flashing.
Row 2 - haul, looping (6): flat-out lumbering charge, leaning forward, grab arm held in front like a ram.
Row 3 - hurt (2): a jolt, sparks at a joint.
Row 4 - stagger, looping (4): slumped forward, arms hanging, driver shaking their head.
Row 5 - ko (4): knees buckle, it sits down hard, the cab falls open, the lamp goes out. No driver visible.
```

---

## Environment sheet 1: surfaces

> The newest version of this prompt is in [environment_art_prompts.md](environment_art_prompts.md). Use that one.

These become the textures on the 3D walls and floors. Send me the finished sheet and I'll slice it, or crop each piece yourself and save it over the matching PNG in `assets/textures/dock19/` (names in brackets). Keep the same pixel size as the file you replace and nothing needs rebuilding.

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for a dark cyberpunk harbour at night (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, limited palette, gritty, wet and salt-worn.

EXACT LAYOUT: 3 ROWS of 4 tiles with clear transparent gaps. Every tile must repeat seamlessly on all four edges:
Row 1: large worn concrete quay slabs with cracks and puddles, seen from above (quay_slab); big stone harbour-wall blocks with green weed stains (quay_face); black water with short broken orange and pale reflections (water); wet dark planks (timber).
Row 2: weatherboard fishermen's loft wall with small paned windows, some lit warm orange (loft_front); riveted black ship plating with rust runs (hull_black); riveted dull red ship plating below the waterline (hull_red); ribbed blue-grey inside wall of a cargo hold (hull_inside).
Row 3: clean pale clinic wall panel with one thin teal stripe and water stains (shed_wall); pale clinic floor with drain slots (shed_floor); whitewashed lighthouse brick, streaked (light_white); the same brick painted faded red (light_red).
```

## Environment sheet 2: props and signs

> The newest version of this prompt is in [environment_art_prompts.md](environment_art_prompts.md). Use that one.

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a dark cyberpunk harbour level (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each prop separate with generous empty space. One consistent chunky pixel size, hard edges, limited palette, no soft glow. The only words allowed are the ones in quotes.

EXACT LAYOUT: 3 ROWS:
Row 1 (6): iron mooring bollard (bollard); worn tyre on a chain (tyre); fishing nets with orange floats hung to dry (nets); wooden rack of drying fish (fish_rack); red and white lifebelt (lifebelt); a small old fishing boat, side view (boat).
Row 2 (5): steel bunk bed three high with straps and a tag (berth); a rack of six glowing teal hexagonal power cores (core_rack); a pile of wooden crates and red drums (cargo); a bank of eight dock floodlights (flood_head); a round lit porthole (porthole).
Row 3 (5): amber dock sign "DOCK 19" (sign_dock19); white and teal ship's nameplate "MERIDIAN" (sign_meridian); teal clinic poster, a sun over a cupped hand, "CURE" (sign_cure); a steaming bowl in orange neon, no words (sign_canteen); two cold teal signs "HOLD 1" and "HOLD 2" (sign_hold1, sign_hold2).
```

---

## People of the harbour

Eight people live and work around the dock. Today they borrow the Hollows' pictures. One small sheet each, 12 frames. Save each as `art_source/npcs/<id>/<id>.png`, then run `python3 tools/pack_hero_sheets.py art_source/npcs/<id>/manifest.json`.

| Person | id | Where they are | Height |
|---|---|---|---|
| Bram | `dock19_bram` | docker, Harbour Row | 72 px |
| Marek | `dock19_marek` | cook at the canteen | 70 px |
| Tove | `dock19_tove` | lamplighter | 70 px |
| Inga | `dock19_inga` | net mender | 64 px |
| Sefa | `dock19_sefa` | shipwright, the Drydock | 70 px |
| Ruy | `dock19_ruy` | pump hand, the Drydock | 70 px |
| Sister Ilse | `dock19_ilse` | nurse, the Quarantine Sheds | 70 px |
| Agda | `dock19_agda` | keeper of the Harbour Light | 68 px |

Attach your finished Renji sheet 1 for pixel size only, paste the **Style block** from the top of this page, then one of these. Their names, ages and looks are my suggestion: change the CHARACTER line if you see them differently.

### Bram

```text
CHARACTER: Bram, the last docker of the day gang, a wide, weathered person around sixty. A tarred canvas coat, a flat wool cap, a short grey beard, a cargo hook through the belt, enormous hands. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): leaning back on the heels, thumbs in the belt, looking at the gate now and then. One blink on frame 5.
Row 2 - talk, looping (6): one hand turned up, a shrug, then a slow nod.
Draw no walls, floor or furniture other than what is named above.
```

### Marek

```text
CHARACTER: Marek, who runs the dock canteen, a round, cheerful person in their fifties with tired eyes. A striped apron over a thick jumper, rolled sleeves, a tea towel on one shoulder, a steel ladle. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): stirring a pot that isn't drawn, tasting, considering. One blink on frame 5.
Row 2 - talk, looping (6): pointing with the ladle, laughing with the whole body.
Draw no walls, floor or furniture other than what is named above.
```

### Tove

```text
CHARACTER: Tove, who used to light the lamps on Harbour Row, a tall, upright person in their seventies. A long navy oilskin, a knitted grey scarf, a long brass lighting pole held like a staff, white hair in a plait. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): both hands on the pole, watching the water. One blink on frame 5.
Row 2 - talk, looping (6): one hand off the pole, gentle, precise little gestures.
Draw no walls, floor or furniture other than what is named above.
```

### Inga

```text
CHARACTER: Inga, a net mender, a small, sturdy person in their sixties sitting on an upturned fish crate. A moss-green headscarf, thick glasses, a brown shawl, a wooden needle and a heap of net across the lap. She stays seated in every frame. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): mending, the needle going in and out. One blink on frame 5.
Row 2 - talk, looping (6): looks up over the glasses, wags the needle.
Draw no walls, floor or furniture other than what is named above.
```

### Sefa

```text
CHARACTER: Sefa, a shipwright in their late forties, lean and strong. Heavy leather apron over a patched blue boiler suit, welding goggles pushed up into cropped dark curls, a rivet hammer hanging from one hand, burn scars on the forearms. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): hammer tapping against the leg, weight on one hip. One blink on frame 5.
Row 2 - talk, looping (6): jabs a thumb over the shoulder, then folds the arms.
Draw no walls, floor or furniture other than what is named above.
```

### Ruy

```text
CHARACTER: Ruy, who keeps the drydock's pump running, a thin, sleepless person in their thirties. An oversized orange waterproof bib, bare arms streaked with grease, a woolly hat, both hands on a tall pump lever. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): slowly working the lever up and down. One blink on frame 5.
Row 2 - talk, looping (6): still pumping with one hand, waving the other.
Draw no walls, floor or furniture other than what is named above.
```

### Sister Ilse

```text
CHARACTER: Sister Ilse, a night nurse in their fifties, straight-backed and worn out. A pale grey-blue uniform dress with a darker cardigan, a plain cap, flat shoes, a clipboard with nothing on it, a torch in the pocket. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): listening, head a little to one side. One blink on frame 5.
Row 2 - talk, looping (6): quiet and firm, one palm held out to say stop, then lowered.
Draw no walls, floor or furniture other than what is named above.
```

### Agda

```text
CHARACTER: Agda, the lighthouse keeper, a stubborn, wiry person around eighty. A huge old sea coat with brass buttons, a pipe with no smoke, short white hair standing up in the wind, one hand holding the coat shut. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing against the wind, coat flapping. One blink on frame 5.
Row 2 - talk, looping (6): takes the pipe out to make a point, puts it back.
Draw no walls, floor or furniture other than what is named above.
```

## Music

Prompts for the eight Dock 19 tracks, with the words to the Ignis song, are in [dock19_music_prompts.md](dock19_music_prompts.md).
