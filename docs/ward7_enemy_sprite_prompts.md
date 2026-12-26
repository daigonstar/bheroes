# Ward-7's other enemies: sprite-sheet prompts

**The samurai and rail-lancer are painted and in the game (26 December 2026).** Their prompts stay here in case a sheet ever needs redoing. Tam is the only one left.

| Order | Enemy | Sheets | Frames | Where they turn up |
|---|---|---|---|---|
| 1 | Red Circuit samurai | 3 | 53 | all over Ward-7, the captain fight, the metro |
| 2 | Rail-lancer | 2 | 32 | Ward-7's rooftops, the metro, the city centre |
| 3 | Tam | 3 | see below | Kuro's side mission |

**Tam's prompts are already written**: sheets 19 to 21 in [hero_missions_art_prompts.md](hero_missions_art_prompts.md). They already follow your finished reference sheet, `references/characters/tam.png`, so they need no rewrite. The background swap in step 3 below works for them too.

## How to run them

1. Make each enemy's sheet 1 first. The later sheets copy it, so ask again until it's right.
2. Each prompt is complete. Attach the pictures named above it, then paste the whole block. Use 16:9 at 2K or bigger (at least 2720 x 1530).
3. **If your version can't paint a transparent background** (Nano Banana 2.1 can't), swap the first rule for this one. The packing tool cuts the green out by itself:
   `- One flat, solid, pure green background (#00FF00) everywhere that isn't the character or a red arc. No green on the character and no green light on them.`
4. Save each sheet in `art_source/enemies/red_samurai/` or `art_source/enemies/rail_lancer/` with the name in its heading, then run `python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json`.
5. Add the id to `PACKED` near the bottom of `tools/build_placeholder_sprites.py`, so the stand-in can't come back over your art.

The first pose of every attack row is held during the wind-up. It's how the player knows what's coming, so make sure it reads clearly.

---

# Red Circuit samurai (`red_samurai`)

## `red_samurai_01.png` (Standing, running, guarding and the first two cuts)

Attach: `art_source/enemies/relay_captain/relay_captain_01.png`, `references/lodestone-beacon/games/streets/assets/enemies/s1_shinobi.png`. The second picture is the old stand-in: take only the idea of a masked rooftop swordsman from it.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines and shading contrast of the attached Relay Captain sprite sheet: this is one of his gang. Copy only the drawing style and the gang's colours from it, never the captain himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: charcoal armour, near-black undersuit, dull oxblood cord, dull steel. Bright red (#ff5c4d) is used ONLY on the visor line, the blade edge and its arcs, and the thin neck traces.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Leave a wide empty space around every sprite: no weapon, arc, cloth or limb touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- The fighter holds ONE katana. The scabbard at the left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: a Red Circuit samurai, a rooftop gang swordsman running stolen reflex ware. One of many, so nothing about them is personal.
- Build: lean, quick and wiry, about as tall as the captain's shoulder. Always slightly crouched.
- Head: a smooth dark faceplate covering the whole face, with ONE thin horizontal red visor line. No visible face, hair or skin. A short steel crest on the brow.
- Armour: light charcoal plates on the chest, shoulders, forearms and shins, laced with dull oxblood cord over a tight near-black undersuit.
- Neck: two thin red circuit traces running down from the helmet.
- Waist: a short, torn oxblood waist cloth, knee length at the back, and a dark sash.
- Feet: dark split-toe boots.
- Weapon: a single katana of normal length, dark steel with a red-lit cutting edge; a plain dark scabbard at the left hip.

EXACT LAYOUT: 5 HORIZONTAL ROWS (25 sprites), left to right:
Row 1 - idle, looping (6): low ready stance, blade held out to the side, small restless weight shifts, never quite still.
Row 2 - walk, looping (6): a quick crouched run, blade trailing behind, feet barely lifting. Two full steps: in frames 1-3 the near leg swings forward and lands, in frames 4-6 the FAR leg does. The leading leg is different in the two halves.
Row 3 - guard, looping (4): formal parry stance, blade upright in front of the faceplate in both hands, a bright glint sliding up the edge from hilt to tip across the 4 frames.
Row 4 - cut_1 (5): 1 blade drawn back over the shoulder (anticipation, very clear), 2-3 fast downward diagonal cut with a thin red arc, 4-5 blade low, ready to turn.
Row 5 - cut_2 (4): 1 blade low behind the hip (anticipation), 2-3 rising return cut with a thin red arc, 4 blade high.
```

## `red_samurai_02.png` (The big cuts and the parry)

Attach: your finished new `red_samurai_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached sprite sheet `red_samurai_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: charcoal armour, near-black undersuit, dull oxblood cord, dull steel. Bright red (#ff5c4d) is used ONLY on the visor line, the blade edge and its arcs, and the thin neck traces.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Leave a wide empty space around every sprite: no weapon, arc, cloth or limb touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- The fighter holds ONE katana. The scabbard at the left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: a Red Circuit samurai, a rooftop gang swordsman running stolen reflex ware. One of many, so nothing about them is personal.
- Build: lean, quick and wiry, about as tall as the captain's shoulder. Always slightly crouched.
- Head: a smooth dark faceplate covering the whole face, with ONE thin horizontal red visor line. No visible face, hair or skin. A short steel crest on the brow.
- Armour: light charcoal plates on the chest, shoulders, forearms and shins, laced with dull oxblood cord over a tight near-black undersuit.
- Neck: two thin red circuit traces running down from the helmet.
- Waist: a short, torn oxblood waist cloth, knee length at the back, and a dark sash.
- Feet: dark split-toe boots.
- Weapon: a single katana of normal length, dark steel with a red-lit cutting edge; a plain dark scabbard at the left hip.

EXACT LAYOUT: 3 HORIZONTAL ROWS (16 sprites), left to right:
Row 1 - cut_3 (6): 1 deep wind-up, body coiled (anticipation, very clear), 2-4 full spinning cut at chest height with a wide red arc, 5-6 long recovery, off balance.
Row 2 - dash_cut (6): 1 crouched very low, hand on the hilt, blade sheathed (anticipation, very clear), 2-4 stretched long lunge with the draw cut, 5-6 skidding to a stop.
Row 3 - riposte (4): 1 the parry, blade turned across the body, a few small hard-edged sparks on it (anticipation), 2-3 instant straight cut, 4 settle.
```

## `red_samurai_03_reactions.png` (Getting hurt and beaten)

Attach: your finished new `red_samurai_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached sprite sheet `red_samurai_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: charcoal armour, near-black undersuit, dull oxblood cord, dull steel. Bright red (#ff5c4d) is used ONLY on the visor line, the blade edge and its arcs, and the thin neck traces.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Leave a wide empty space around every sprite: no weapon, arc, cloth or limb touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- The fighter holds ONE katana. The scabbard at the left hip is empty whenever the blade is out.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: a Red Circuit samurai, a rooftop gang swordsman running stolen reflex ware. One of many, so nothing about them is personal.
- Build: lean, quick and wiry, about as tall as the captain's shoulder. Always slightly crouched.
- Head: a smooth dark faceplate covering the whole face, with ONE thin horizontal red visor line. No visible face, hair or skin. A short steel crest on the brow.
- Armour: light charcoal plates on the chest, shoulders, forearms and shins, laced with dull oxblood cord over a tight near-black undersuit.
- Neck: two thin red circuit traces running down from the helmet.
- Waist: a short, torn oxblood waist cloth, knee length at the back, and a dark sash.
- Feet: dark split-toe boots.
- Weapon: a single katana of normal length, dark steel with a red-lit cutting edge; a plain dark scabbard at the left hip.

EXACT LAYOUT: 3 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2) + launched, looping (2) = 4 sprites: 1 struck in the chest, 2 a hunched flinch; 3-4 knocked into the air, back arched, limbs loose, still holding the sword.
Row 2 - stagger, looping (5): reeling off balance on their feet, blade dragging low, one hand out for balance, visor line flickering dark.
Row 3 - ko (3): 1 falling backwards, 2 landing flat, the katana sliding out of the hand, 3 lying still on their back, visor dark. No blood.
```

# Rail-lancer (`rail_lancer`)

## `rail_lancer_01.png` (Standing, walking, shooting and the shove)

Attach: `art_source/enemies/relay_captain/relay_captain_01.png`, `references/lodestone-beacon/games/streets/assets/enemies/s1_trooper.png`. The second picture is the old stand-in: it only shows how a gunner might stand. Copy nothing else from it.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the pixel size, crisp dark outlines and shading contrast of the attached Relay Captain sprite sheet: this is one of his gang. Copy only the drawing style and the gang's colours from it, never the captain himself.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: rain-dark charcoal coat, near-black clothes, dull oxblood, off-white bandage, worn copper, dull steel. Bright red (#ff5c4d) is used ONLY on the lens, the weapon's capacitor and coils when charged, and the muzzle.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Leave a wide empty space around every sprite: no weapon, arc, cloth or limb touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- The gunner carries ONE weapon, the same length and shape in every frame.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: a Red Circuit rail-lancer, the gang's rooftop marksman. Patient and very still.
- Build: thin and wiry, about as tall as the captain's shoulder.
- Head: a deep hood, always up. Under it, a dark cloth over the nose and mouth and a single round RED lens over one eye. No hair showing.
- Coat: a long, rain-dark charcoal coat to the shins, wet and heavy, torn at the hem, tied at the waist with an oxblood sash.
- Arms: off-white bandaged forearms, fingerless dark gloves.
- Legs: near-black trousers and scuffed dark boots.
- Weapon: a rail-lance, a home-made rail rifle a little longer than its owner is tall: a long dark steel barrel, exposed copper coils along it, a small red capacitor near the grip and a plain wooden stock.

EXACT LAYOUT: 4 HORIZONTAL ROWS (20 sprites), left to right:
Row 1 - idle, looping (4): standing with the rail-lance upright like a staff, coat moving in the wind.
Row 2 - walk, looping (6): slow careful walk, lance held upright against the shoulder. Two full steps: in frames 1-3 the near leg swings forward and lands, in frames 4-6 the FAR leg does. The leading leg is different in the two halves.
Row 3 - shoot (5): 1 kneeling, lance levelled straight ahead, coils beginning to glow (anticipation, held for a full second, must be very clear), 2 the shot, a small hard-edged muzzle flash and strong recoil, 3-4 barrel kicked up, coils cooling, 5 lowering the lance.
Row 4 - attack (5): 1 lance pulled back in both hands (anticipation, clearly different from aiming), 2-3 a two-handed shove with the wooden stock, 4-5 stepping back.
```

## `rail_lancer_02_reactions.png` (Getting hurt and beaten)

Attach: your finished new `rail_lancer_01.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available, for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era). Match the attached sprite sheet `rail_lancer_01.png` EXACTLY: same design, height, pixel size, outline weight, shading and colours.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a red arc, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: rain-dark charcoal coat, near-black clothes, dull oxblood, off-white bandage, worn copper, dull steel. Bright red (#ff5c4d) is used ONLY on the lens, the weapon's capacitor and coils when charged, and the muzzle.
- Every sprite faces RIGHT, keeps the exact same height, build and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Leave a wide empty space around every sprite: no weapon, arc, cloth or limb touches a neighbouring frame, another row or the canvas edge. Draw every figure at the same size even when that leaves part of a row empty.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before, and looping rows end one step before frame 1.
- The gunner carries ONE weapon, the same length and shape in every frame.
- SOLO character only: never draw an opponent, target or duplicate.
- No explosions, dust, shockwaves, ground shadows, text, numbers, labels or UI (the game draws effects). Between the sprites there is only empty background.

CHARACTER: a Red Circuit rail-lancer, the gang's rooftop marksman. Patient and very still.
- Build: thin and wiry, about as tall as the captain's shoulder.
- Head: a deep hood, always up. Under it, a dark cloth over the nose and mouth and a single round RED lens over one eye. No hair showing.
- Coat: a long, rain-dark charcoal coat to the shins, wet and heavy, torn at the hem, tied at the waist with an oxblood sash.
- Arms: off-white bandaged forearms, fingerless dark gloves.
- Legs: near-black trousers and scuffed dark boots.
- Weapon: a rail-lance, a home-made rail rifle a little longer than its owner is tall: a long dark steel barrel, exposed copper coils along it, a small red capacitor near the grip and a plain wooden stock.

EXACT LAYOUT: 3 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2) + launched, looping (2) = 4 sprites: 1 struck in the chest, 2 a hunched flinch; 3-4 knocked into the air, back arched, limbs loose, still holding the lance.
Row 2 - stagger, looping (5): reeling off balance, using the lance as a crutch, lens flickering dark.
Row 3 - ko (3): 1 falling backwards, 2 landing flat with the lance dropping beside them, 3 lying still on their back, lens dark. No blood.
```
