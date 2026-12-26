# Cinder Ward enemies and boss: sprite-sheet prompts (Nano Banana 3)

Ward-7's roster is in [ward7_art_prompts.md](ward7_art_prompts.md).

Final art for the Cinder Ward roster: 6 characters, 13 sheets, about 250 frames. The mag-van (boss phase 1) is 3D (`assets/3d/cinder_ward/kit/mag_van.glb`) and needs no sheet; its paint has a prompt of its own, [mag_van_art_prompt.md](mag_van_art_prompt.md).

Every row name below is the animation name the game plays, so a packed sheet drops straight in. Robb's sheets for all six are in `art_source/enemies/` and packed into the game (Dec 18). To redo one, regenerate it and run the packer again. An animation a sheet lacks falls back to a similar one.

## How to run them

1. For each character, generate **sheet 1 first** with the reference images listed under it attached. For that character's later sheets, attach **your finished sheet 1** too, so scale, palette and outline stay locked.
2. Paste the **Style block** first, then the character block, then the sheet's **Layout block**.
3. Save the PNGs under `art_source/enemies/<id>/` with the file names given (the manifest next to them expects those names).
4. Pack: `python3 tools/pack_hero_sheets.py art_source/enemies/<id>/manifest.json` (add `--debug /tmp/dbg` to see what it detected). It finds each sprite, scales it to the game height, snaps the palette, lines up the feet and writes `assets/enemies/<id>/sheet.png` and `anims.json`.
5. If a row comes out wrong, regenerate just that row with the Style block, the character block and that one row, with the good sheet attached.

Frame 1 of every attack row is the **anticipation pose**: the game holds it during the wind-up (the telegraph) and then plays the rest. Keep it clear and readable.

| Character | id | Height | Sheets | Frames |
|---|---|---|---|---|
| Archon trooper | `trooper` | 64 px | 2 | 41 |
| Riot trooper | `riot_trooper` | 72 px | 2 | 39 |
| Archon combat drone | `combat_drone` | 32 px | 1 | 18 |
| Syndicate exo-bruiser | `bruiser` | 96 px | 2 | 46 |
| Hollows (3 looks) | `hollow` | 64 px | 1 | 18 |
| Escort Sergeant (boss) | `escort_sergeant` | 120 px | 4 | 89 |

---

## Style block (paste at the top of every prompt)

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: matte navy and gunmetal armour, near-black undersuits, cool grey-blue rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

---

## Archon trooper (`trooper`, 64 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_trooper.png`.

```text
CHARACTER: an Archon Syndicate corporate trooper. Sleek matte-navy tactical armour over a black undersuit, a full helmet with a narrow glowing cyan visor slit, a compact pulse rifle slung on the back or held in two hands, a stun baton with a cyan-tipped head, and a forearm emitter on the left arm that projects a small translucent hexagonal cyan Phase-Weave Aegis shield. Disciplined, faceless, efficient. Accent colour: cyan (visor, baton tip, Aegis, rifle muzzle).
```

**Sheet 1** (`trooper_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - idle, looping (6): alert stance, baton low, slight breathing, visor glint on frame 4.
Row 2 - walk, looping (8): disciplined tactical march, baton held low, the left forearm emitter forward.
Row 3 - guard, looping (4): left forearm raised, small hexagonal cyan Aegis shield in front of the chest, flickering slightly between frames.
Row 4 - attack (6): 1 baton raised back (anticipation), 2-3 fast diagonal baton slash with a cyan arc trail, 4 follow-through, 5-6 recover to stance.
Row 5 - shoot (6): 1 rifle snapped up to the shoulder (anticipation), 2-4 three-round burst with small cyan muzzle flashes and recoil, 5-6 lower the rifle.
```

**Sheet 2** (`trooper_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (11 sprites), left to right:
Row 1 - hurt (2): head snapped back, then a hunched flinch.
Row 2 - stagger, looping (4): Aegis emitter sparking and dead, trooper reeling off balance, arms out.
Row 3 - launched (2): knocked into the air, back arched, limbs flailing.
Row 4 - ko (3): hitting the ground, rolling onto the back, lying still with the visor dimmed.
```

## Riot trooper (`riot_trooper`, 72 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/stage3_riot_trooper.png` (pose reference only; restyle to the Archon colours).

```text
CHARACTER: an Archon Syndicate riot trooper. Heavier matte-navy armour with bulky shoulder plates, a full helmet with a wide cyan visor, a short shock baton in the right hand, and a tall rectangular riot shield on the left arm whose face is a translucent cyan Phase-Weave Aegis wall with a hexagonal pattern and a dark metal frame. Slow, braced, immovable. Accent colour: cyan (visor, shield field, baton tip).
```

**Sheet 1** (`riot_trooper_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - idle, looping (4): braced behind the shield, baton held low and back.
Row 2 - walk, looping (8): slow, heavy shuffle forward behind the shield.
Row 3 - guard, looping (4): shield planted, body tucked behind it, the hexagonal field shimmering.
Row 4 - attack (5): 1 baton drawn back over the shield (anticipation), 2-3 short jab over the shield rim with a cyan spark, 4-5 back behind the shield.
Row 5 - shield_charge (6): 1 low crouch with shoulder into the shield (anticipation), 2-4 driving forward in a running shield charge, 5-6 skidding to a halt.
```

**Sheet 2** (`riot_trooper_02_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - hurt (2): flinch behind the shield.
Row 2 - stagger, looping (5): shield field shattered into cyan hexagon shards, empty frame held wide, trooper stumbling backwards, dazed.
Row 3 - launched (2): knocked into the air, shield arm flung out.
Row 4 - ko (3): landing hard, shield clattering beside him, lying still.
```

## Archon combat drone (`combat_drone`, 32 px)

No reference sheet; this one is new.

```text
CHARACTER: a small Archon combat drone about the size of a briefcase. A hexagonal matte-navy armoured body with two short stubby rotor arms, a single round glowing cyan camera eye on the front, and a small pulse gun pod slung underneath. Menacing and mechanical. Accent colour: cyan (eye and gun pod); the eye turns red when it attacks.
```

**Sheet 1** (`combat_drone_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (18 sprites), left to right. The drone floats: draw every frame at the same height on its row, centred.
Row 1 - hover, looping (4): gentle bob, rotors blurred, the eye scanning.
Row 2 - shoot (4): 1 body tilts down and the eye turns red (anticipation), 2 gun pod flash, 3 recoil, 4 level again.
Row 3 - dive (4): 1 nose pitched down with a red eye (anticipation), 2-4 diving forward and down at a steep angle, rotors folded back.
Row 4 - hurt (2): knocked sideways, sparks from one rotor.
Row 5 - ko, looping (4): crashed on its side on the ground, eye flickering out, small sparks.
```

## Syndicate exo-bruiser (`bruiser`, 96 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_bruiser.png`.

```text
CHARACTER: a hulking Archon Syndicate industrial exo-suit bruiser. Weathered dark-gunmetal and hazard-amber hydraulic armour, massive piston gauntlets with glowing orange vents, a heavy chest reactor glowing orange, a small armoured head sunk between the shoulders. No shield; it relies on sheer armour. Slow and crushing. Accent colour: hot orange (gauntlet vents, reactor).
```

**Sheet 1** (`bruiser_01.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (29 sprites), left to right:
Row 1 - idle, looping (6): heavy breathing, pistons hissing, gauntlets hanging low.
Row 2 - walk, looping (8): heavy stomping walk, shoulders rolling.
Row 3 - haymaker (7): 1 huge wind-up with the right gauntlet drawn far back and its vents flaring (anticipation), 2-3 the piston punch extending forward, 4 full extension, 5-7 recover.
Row 4 - slam (8): 1-2 both gauntlets raised overhead (anticipation), 3-4 slamming down into the ground, 5 impact crouch, 6-8 straighten up.
```

**Sheet 2** (`bruiser_02.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (17 sprites), left to right:
Row 1 - grab (7): 1 arms spread wide, leaning forward, reactor glowing brighter (anticipation), 2-3 lunging forward with both hands open, 4 hands closing on empty air at chest height, 5 lifting, 6 hurling forward, 7 back to stance.
Row 2 - hurt (2): a slight rock backwards, armour sparking.
Row 3 - stagger, looping (4): reactor flickering, one knee buckling, swaying.
Row 4 - ko (4): toppling backwards, crashing down, lying still with the reactor dimmed.
```

## Hollows (`hollow`, 64 px, three looks)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_hollow.png`.

```text
CHARACTER: Hollows, ordinary Neo-Kurokawa civilians whose minds were taken: living shells standing motionless in the rain. Pale, gaunt faces, dull unfocused eyes, a small cracked neural jack behind one ear with a faint violet flicker, rain-soaked everyday clothes. Not monsters and not threatening; quiet and sad. Accent colour: faint violet (the neural jack only).
```

**Sheet 1** (`hollows_01.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (18 sprites), one person per row, left to right. Very subtle looping idles, almost still: a slow sway, a twitch of the lips, the jack flickering on one frame.
Row 1 - idle (6): an old woman in a long charcoal raincoat and headscarf, hands clasped, head tilted.
Row 2 - idle_b (6): a middle-aged man in a wet office shirt and loosened tie, one hand half raised as if mid-sentence.
Row 3 - idle_c (6): a young factory worker in a stained grey jumpsuit with a hard hat under one arm, shoulders slumped.
```

## Escort Sergeant, boss phase 2 (`escort_sergeant`, 120 px)

Attach: `references/lodestone-beacon/games/streets/assets/enemies/s1_boss_bruiser.png` (his placeholder: bulk, Aegis shield and pose reference) and `s1_trooper.png` (the uniform he commands, for colours).

```text
CHARACTER: the Escort Sergeant, commander of an Archon Syndicate mag-van escort. Much bigger and heavier than a trooper: matte-navy heavy armour with crimson command stripes on the shoulders, a full helmet with a single horizontal red visor, a long shock baton crackling with cyan electricity in the right hand, a heavy forearm Aegis projector on the left arm that throws a tall hexagonal cyan Phase-Weave wall, and a pulse sidearm holstered on the right thigh. Professional, merciless, nameless. Accent colours: red visor, cyan baton and Aegis.
```

**Sheet 1** (`escort_sergeant_01.png`)
```text
EXACT LAYOUT: 5 HORIZONTAL ROWS (28 sprites), left to right:
Row 1 - idle, looping (6): heavy stance, Aegis arm forward, baton crackling low.
Row 2 - walk, looping (8): deliberate, heavy advance behind the Aegis.
Row 3 - guard, looping (4): Aegis wall raised to full height in front, body braced behind it.
Row 4 - baton_1 (5): 1 baton cocked back (anticipation), 2-3 horizontal slash with a cyan arc, 4-5 recover into the next swing.
Row 5 - baton_2 (5): 1 baton raised (anticipation), 2-3 backhand slash the other way, 4-5 recover.
```

**Sheet 2** (`escort_sergeant_02.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - baton_3 (7): 1-2 baton lifted high overhead with electricity building (anticipation), 3-4 rising uppercut swing, 5 full extension overhead, 6-7 recover.
Row 2 - shield_bash (6): 1 shoulder lowered into the Aegis wall (anticipation), 2-4 lunging forward behind the wall, 5-6 skid to a halt.
Row 3 - shock_slam (8): 1-2 baton raised two-handed over the head, crackling (anticipation), 3-4 slamming it into the ground, 5 impact crouch, 6-8 rise.
Row 4 - sidearm (6): 1 pistol drawn from the thigh (anticipation), 2-4 three quick shots one-handed with red muzzle flashes, 5-6 holster.
```

**Sheet 3** (`escort_sergeant_03.png`)
```text
EXACT LAYOUT: 3 HORIZONTAL ROWS (19 sprites), left to right:
Row 1 - riposte (4): 1 Aegis snaps aside (anticipation), 2-3 instant short counter-thrust with the baton, 4 back behind the Aegis.
Row 2 - arc_sweep (7): 1 low crouch, baton trailing behind and blazing with electricity (anticipation), 2-4 dashing forward in a long low sweeping slash, 5-7 slide to a stop.
Row 3 - overcharge (8): 1-3 head thrown back, arms spread, electricity climbing up the baton and armour, 4-6 the armour seams and visor glowing brighter, 7-8 settling into a lower, more aggressive stance.
```

**Sheet 4** (`escort_sergeant_04_reactions.png`)
```text
EXACT LAYOUT: 4 HORIZONTAL ROWS (15 sprites), left to right:
Row 1 - hurt (2): a heavy flinch.
Row 2 - stagger, looping (6): Aegis projector shattered and sparking, the sergeant reeling, baton arm dropped, swaying.
Row 3 - launched (2): thrown back off his feet.
Row 4 - ko (5): falling to one knee, the baton dropping from his hand, head bowed, holding there (he is beaten, not killed).
```
