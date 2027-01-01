# Dialogue portraits: prompts for Nano Banana 3

Pixel-art faces for the dialogue box, drawn from the reference sheets in [character_sheet_prompts.md](character_sheet_prompts.md). Make a character's reference sheet first: the portrait prompt needs it.

These replace the portrait prompts in `ui_art_prompts.md` and `ui_art_prompts_banana3.md`.

## How to run them

1. 16:9, biggest size on offer, transparent background.
2. Attach the character's finished reference sheet. After the first portrait sheet, also attach that one and add this line: `Match the pixel size, outline weight and shading of the attached portrait sheet.` That keeps the whole cast looking like one set.
3. Save it in `art_source/ui/` with the name in the table.
4. From the project folder, run `python3 tools/slice_ui.py <name>`, for example `python3 tools/slice_ui.py portraits_renji`. Then open Godot once so it imports the new files.

The calm face goes to `assets/ui/portraits_talk/` and shows up in the dialogue box by itself. The other moods are cut out and kept in `assets/ui/<sheet name>/`, ready for when the box can change face with the line. It can't yet.

If your version can't make a transparent background, swap that rule for `Everything outside the 8 rectangles is one flat solid pure green (#00FF00)`. The tool cuts that out too.

**File names matter.** They match the speaker's name in the dialogue: the Escort Sergeant is `portraits_sergeant`, not `portraits_escort_sergeant`.

## What to make, in order

| # | Sheet | Save as | Attach |
|---|---|---|---|
| 1 | Renji | `portraits_renji.png` | `references/characters/renji.png` |
| 2 | Sakura | `portraits_sakura.png` | `references/characters/sakura.png` |
| 3 | Volt | `portraits_volt.png` | `references/characters/volt.jpg` |
| 4 | Kuro | `portraits_kuro.png` | `references/characters/kuro.png` |
| 5 | Ignis | `portraits_ignis.png` | `references/characters/ignis.png` |
| 6 | Lantern | `portraits_lantern.png` | `references/characters/lantern.png` |
| 7 | Subaru | `portraits_subaru.png` | `references/characters/subaru.png` |
| 8 | Takeda | `portraits_takeda.png` | `references/characters/takeda.png` |
| 9 | Astrella | `portraits_astrella.png` | `references/characters/astrella.png` |
| 10 | Voss | `portraits_voss.png` | `references/characters/voss.png` |
| 11 | Chiyo | `portraits_chiyo.png` | `references/characters/chiyo.png` |
| 12 | Escort Sergeant | `portraits_sergeant.png` | `references/characters/sergeant.png` |
| 13 | Relay Captain | `portraits_captain.png` | `references/characters/captain.png` |
| 14 | Arch-Cantor | `portraits_cantor.png` | `references/characters/cantor.png` |
| 15 | Dr. Shirane | `portraits_shirane.png` | `references/characters/shirane.png` |
| 16 | Chrono | `portraits_chrono.png` | `references/characters/chrono.png` |
| 17 | Vex | `portraits_vex.png` | `references/characters/vex.png` |
| 18 | Seraphine | `portraits_seraphine.png` | `references/characters/seraphine.png` |

**1 to 6, 8, 9, 11 and 16 are done** (Renji, Sakura, Volt, Kuro, Ignis, Lantern, Takeda, Astrella, Chiyo and Chrono are in the game). Attach one of them, such as `art_source/ui/portraits_renji.png`, with every new sheet so the cast matches.

Everyone except Dr. Shirane can be made now, because their reference sheets exist.

---

# The prompts: eight moods each

## 1. `portraits_renji`: Renji

Attach: `references/characters/renji.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Renji, exactly as on the attached reference sheet: spiky black hair, dark amber-brown eyes, sculpted dark gunmetal armour with thin orange-red piping, a charcoal scarf and a high-collared tattered black duster coat. Guarded and quiet.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in amber-orange (#ff8426) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, guarded; 2) determined, jaw set, eyes narrowed; 3) angry, teeth gritted; 4) amused, the smallest possible smirk.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, hurt, one eye shut; 7) soft, brow relaxed, almost a smile; 8) flustered, looking away, faint blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 2. `portraits_sakura`: Sakura

Attach: `references/characters/sakura.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Sakura, exactly as on the attached reference sheet: dark brown hair with pink streaks in a HIGH ponytail tied with red ribbon, long fringe, a red haori with cross-hatched collar over a dark inner collar, a jade magatama on a cord. MISMATCHED EYES in every portrait: the eye on the viewer's left is amber, the eye on the viewer's right is blue-green. Bright, warm, quick to tease.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in cherry pink (#ff7eb6) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, open and friendly; 2) determined, a confident battle grin; 3) angry, shouting; 4) amused, a wide teasing grin.
Bottom, left to right: 5) surprised, eyes wide, mouth open; 6) pained, gritted teeth, a scratch on the cheek; 7) soft, gentle, a small sad smile; 8) flustered, looking away, clear blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 3. `portraits_volt`: Volt

Attach: `references/characters/volt.jpg`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Volt, exactly as on the attached reference sheet: a combat android with a blue bob, a tall blue-and-white fin on each ear unit, synthetic skin with one fine seam down the cheek, blue eyes, a blue chin guard, white-and-blue armour with a black neck. Visor UP except where stated. Precise and calm.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in electric cyan (#38bdf8) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, level; 2) determined, visor DOWN and glowing cyan; 3) angry, brow barely lowered, eyes glowing brighter; 4) amused, one corner of the mouth up.
Bottom, left to right: 5) surprised, eyes a little wide, head tilted; 6) damaged, one eye flickering, small sparks at the ear; 7) soft, a small, unpractised smile; 8) puzzled by an own reaction, looking aside (no blush).
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 4. `portraits_kuro`: Kuro

Attach: `references/characters/kuro.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Kuro, last blade of the Broken Skulls clan. Lean, compact and very still. Matte-black shinobi hood and lower face mask that show only the eyes, which are a piercing crimson red. A long deep-crimson scarf wound round the neck with two long torn tails hanging behind. Close-fitting layered black shinobi suit, dark graphite armour plates on chest, shoulders, forearms and shins, a crimson waist sash, small throwing-star pouches on the belt, fingerless dark gloves, black split-toe tabi boots. One straight short sword (ninjato), black steel with a crimson cutting edge, carried in a scabbard across the back.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The hood and mask stay on in all 8, so every mood is told by the eyes, brows, head tilt and scarf.
LIGHT: soft light from the front, a crisp rim light in crimson red (#e5303f) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, eyes level; 2) determined, brow low, eyes blazing; 3) angry, eyes narrowed to slits, shoulders up; 4) amused, one eyebrow raised, eyes slightly curved.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, one eye squeezed shut, head dipped; 7) soft, eyes relaxed and lowered; 8) flustered, eyes turned sharply away, scarf pulled higher.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 5. `portraits_ignis`: Ignis

Attach: `references/characters/ignis.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Ignis, a loud, muscular young brawler, the broadest shoulders of the heroes. Wild spiky flame-orange hair, thick brows, strong jaw, amber eyes, a fierce confident grin. A torn-sleeved crimson martial-arts vest with black-and-gold trimmed lapels over bare arms and chest, black belt, loose dark charcoal gi trousers, white cloth wraps from knuckle to elbow with a red-orange glow at the knuckles, bare feet with white ankle wraps. No sword, no weapon, no scarf, no cape.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in fire orange (#ff6a1f) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral; 2) determined, jaw set, eyes narrowed; 3) angry, shouting, teeth showing; 4) amused, a small smirk, one eyebrow up.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, hurt, gritted teeth; 7) soft, gentle, a small sad smile; 8) flustered, looking away, faint blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 6. `portraits_lantern`: Lantern

Attach: `references/characters/lantern.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Lantern, the crew's guide, whose identity is a secret. Slim, upright, tired and precise. A deep weathered grey-brown hood over a sealed steel helmet with a wide glass visor edged in cyan; behind the glass there is only a small live orange flame in darkness. A long worn field coat with straps and buckles, dark trousers, heavy boots. BOTH hands in plain dark gloves. The hood and helmet are never removed: no face, eyes, hair or skin anywhere on the sheet, and both hands look exactly the same. No weapons.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The hood and sealed helmet stay on in all 8. No face, eyes or skin: every mood is told by the size and brightness of the flame and the tilt of the head.
LIGHT: soft light from the front, a crisp rim light in warm lantern orange (#ffb347) with a thin cyan visor edge along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, small steady flame; 2) determined, flame upright and brighter, chin raised; 3) angry, flame flaring hard against the glass; 4) amused, head tilted, flame flickering quickly.
Bottom, left to right: 5) surprised, flame jumping tall; 6) pained, flame guttering low, head bowed; 7) soft, flame warm gold and calm; 8) flustered, head turned away, flame uneven.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 7. `portraits_subaru`: Subaru

Attach: `references/characters/subaru.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Subaru, who runs the noodle shop in the underground bunker: a sturdy, unhurried person in their sixties who has seen everything twice. Short grey hair under a faded indigo headband knotted at the back, deep laugh lines, rolled sleeves over strong forearms with old burn scars, a cream work shirt, a long dark-indigo apron with a flour handprint, a checked towel over one shoulder, dark work trousers, worn brown boots. No weapons, no glowing parts.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in warm lamp amber (#ffc36b) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral; 2) determined, jaw set, eyes narrowed; 3) angry, shouting, teeth showing; 4) amused, a small smirk, one eyebrow up.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, hurt, gritted teeth; 7) soft, gentle, a small sad smile; 8) flustered, looking away, faint blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 8. `portraits_takeda`: Takeda

Attach: `references/characters/takeda.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Takeda, an old sword master in his sixties, as Renji remembers him. Straight-backed and calm. White hair swept back into a short low ponytail, a small pointed white beard, weathered, deeply lined skin, dark kind eyes that give little away. A long worn grey-brown coat over a plain charcoal training robe, a cedar-coloured sash, simple straw sandals. A plain wooden practice sword. No machinery, no armour, no glowing parts.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in soft warm cedar (#c98a5a), low and gentle along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral; 2) determined, jaw set, eyes narrowed; 3) angry, shouting, teeth showing; 4) amused, a small smirk, one eyebrow up.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, hurt, gritted teeth; 7) soft, gentle, a small sad smile; 8) flustered, looking away, faint blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 9. `portraits_astrella`: Astrella

Attach: `references/characters/astrella.png` and `art_source/npcs/astrella/astrella_01.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Astrella, the last Astral Mage: calm, ancient, serene, looks like a young woman. Long deep purple hair in loose waves, swept back at the crown, with a large pale gold crescent moon standing on top of her head (take hair and moon from her sprite sheet, not from the model sheet), violet eyes. A deep midnight-indigo hooded cloak with gold filigree embroidery and tiny stars in its lining, over a layered indigo tunic-dress with gold trim, dark leggings, slim indigo-and-gold boots. A slender silver-lavender staff topped with an eight-pointed crystal star. She floats: both feet hang a little above the ground, toes down, in every full-body view. No machinery, no grime.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in violet and pale gold (#c084fc) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral and serene; 2) determined, eyes faintly glowing; 3) angry, cold and very still, eyes glowing bright, mouth closed; 4) amused, the smallest hint of a smile.
Bottom, left to right: 5) surprised, eyes a little wider, lips parted; 6) pained, eyes closed, brow drawn; 7) soft, gentle and sad; 8) flustered, looking aside, puzzled (no blush).
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 10. `portraits_voss`: Voss

Attach: `references/characters/voss.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Kaelen Voss, head of the Archon Syndicate, admired across the city as a genius. Tall, lean, aristocratic older man, very composed. Slicked-back CHARCOAL hair with silver streaks at the temples (mostly dark, never all silver), pale ice-blue eyes, sharp cheekbones, a calm courteous half-smile. A tailored long high-collared black coat with thin neon-violet circuit seams along the collar, shoulders and lapels, sleek black trousers, polished black boots, dark violet gloves. No weapon, no scarf.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in neon violet (#a855f7) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, courteous; 2) determined, quietly certain; 3) displeased, voice clearly not raised, eyes cold, mouth closed; 4) amused, a small polite smile.
Bottom, left to right: 5) surprised, one eyebrow lifted, nothing more; 6) weary, eyes closed, fingers at the bridge of the nose; 7) sympathetic, a convincing kind smile; 8) caught off guard, a glance aside, smile gone.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 11. `portraits_chiyo`: Chiyo

Attach: `references/characters/chiyo.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Chiyo, a small, neat woman of about seventy who spent her life looking after someone else's house. Silver hair in a low bun with one plain wooden pin, a soft, lined, attentive face, a slight stoop. A well-kept faded violet kimono with a pale gold sash, a grey shawl, flat sandals with white socks, a small cloth purse held in both hands. Everything mended, nothing new. No weapons, no glowing parts.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in soft violet (#d9b8f2) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, attentive; 2) determined, small chin lifted; 3) upset, eyes wet, holding it in; 4) fond, eyes creased.
Bottom, left to right: 5) surprised, one hand near the mouth; 6) tired and unwell, eyes half closed; 7) soft, a gentle smile; 8) lost for a word, looking aside.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 12. `portraits_sergeant`: Escort Sergeant

Attach: `references/characters/sergeant.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: The Escort Sergeant, commander of an Archon Syndicate convoy. Much bigger and heavier than an ordinary trooper: matte-navy heavy armour with crimson command stripes on the shoulders, a full helmet with a single horizontal RED visor, a long shock baton crackling with cyan electricity in the right hand, a bulky forearm shield projector on the left arm, a pistol holstered on the right thigh. Faceless and professional.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The helmet stays on in all 8, so the visor and the head tilt carry the mood.
LIGHT: soft light from the front, a crisp rim light in cold cyan (#59c8ff) with the red visor along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral; 2) barking orders, head forward; 3) visor flaring bright red; 4) smug, head tilted back.
Bottom, left to right: 5) surprised, head jerked back; 6) hurt, sparks at the neck seal; 7) visor cracked, half its light gone; 8) visor dark, head hanging, beaten.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 13. `portraits_captain`: Relay Captain

Attach: `references/characters/captain.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: The Relay Captain of the Red Circuit gang. Big, broad and unhurried, a man in his forties. Rough black hair tied back in a loose ponytail with strands falling round the face, a steel brow guard across the forehead, short black stubble, a thin scar by one eye, contemptuous dark eyes. A long sleeveless charcoal coat torn at the hem over black armour, bare muscled arms with one black shoulder guard on the left arm, bandaged forearms, a long red scarf, wooden sandals, crude red reflex implants bolted along the temples and spine. Carries an odachi (great sword) longer than he is tall, its edge glowing dull red, with a plain dark scabbard at the left hip.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in dull red (#e03a2f) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, bored; 2) determined, chin down; 3) angry, roaring; 4) amused, a sneer.
Bottom, left to right: 5) surprised, eyebrows up; 6) hurt, gritted teeth, implant sparking; 7) respectful, a slow nod, mouth level; 8) beaten, looking down.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 14. `portraits_cantor`: Arch-Cantor

Attach: `references/characters/cantor.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: The Arch-Cantor, exactly as in the attached game sprite. Very tall and narrow. The whole face is one smooth mirrored oval with no eyes, mouth or features. A tall jewelled crown of violet crystal panels in pale gold, a cream hood, long cream-and-violet robes with a wide jewelled collar and a violet crystal panel down the front, violet gloves, and a tall staff that ends in a two-pronged crystal tuning fork.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The face is always a blank mirror: never draw eyes or a mouth. Light, reflections and head tilt carry the mood.
LIGHT: soft light from the front, a crisp rim light in crystal violet (#b07cff) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, facing slightly right; 2) determined, chin raised, faint violet light on the mirror; 3) angry, bright violet light burning on the mirror; 4) amused, head tilted.
Bottom, left to right: 5) surprised, head drawn back, light flickering; 6) pained, a crack across the mirror; 7) soft, head bowed, pale warm light on the mirror; 8) turned aside, only the edge of the mirror showing.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 15. `portraits_shirane`: Dr. Shirane

Attach: `references/characters/shirane.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Director Shirane, who runs a private clinic and sincerely believes in it. A tall woman in her fifties, upright and tidy, silver-black hair pinned in a flat, exact bun, tired kind eyes. A spotless floor-length white medical coat over a dark high-necked top and a slim pale grey powered brace that covers the legs, spine and right arm, with thin violet light lines running along it. A long white stun baton with a violet tip in the right hand; a folded see-through hexagonal shield projector on the left forearm. Nothing about her is dirty or torn.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in clinical violet (#b48cff) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral; 2) determined, jaw set, eyes narrowed; 3) angry, shouting, teeth showing; 4) amused, a small smirk, one eyebrow up.
Bottom, left to right: 5) surprised, eyes wide; 6) pained, hurt, gritted teeth; 7) soft, gentle, a small sad smile; 8) flustered, looking away, faint blush.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 16. `portraits_chrono`: Chrono

Attach: `references/characters/chrono.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Chrono, a brilliant, arrogant young time-manipulator. Lean, tall, elegant posture. Slicked-back WHITE hair, a wide opaque glowing mint-green visor that hides the eyes completely, dark earpieces, a pale sharp jaw, a small smug mouth. A long tall-collared dark emerald and charcoal trenchcoat with glowing green circuit lines on collar, lapels and shoulders, a diagonal dark chest strap, dark armoured gloves, dark combat trousers, armoured boots. A slim katana with a glowing emerald edge, its black scabbard at the left hip. No scarf.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The visor stays on and hides the eyes in all 8, so the mouth, jaw and head tilt carry the mood.
LIGHT: soft light from the front, a crisp rim light in emerald green (#34d399) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, unreadable; 2) determined, jaw set; 3) angry, teeth bared, visor flaring; 4) amused, a smug one-sided smirk.
Bottom, left to right: 5) surprised, lips parted, visor flickering; 6) pained, gritted teeth, hand to the visor; 7) quiet, mouth relaxed, head slightly bowed; 8) caught out, looking aside, lips pressed thin.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 17. `portraits_vex`: Vex

Attach: `references/characters/vex.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Vex, a cyber-samurai rebuilt by the Red Circuit gang and now free. Same height and build as Kuro, but armoured. Messy black hair falling over the brow, a glowing red strip visor across the eyes, a dark steel lower-face mask, round red-rimmed ear units. Battered charcoal samurai armour with layered shoulder and hip plates laced with dull red cord over a black undersuit, thin red circuit lines on the neck, a red waist sash, armoured split-toe boots. One katana with a red edge, in a black scabbard at the left hip. Visor glass has one hairline crack.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art. The visor and lower-face mask stay on in all 8, so the light in the visor and the tilt of the head carry the mood.
LIGHT: soft light from the front, a crisp rim light in signal red (#ff3b3b) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, visor steady; 2) determined, visor bright; 3) angry, visor blazing, shoulders up; 4) amused, head tilted, visor flickering twice.
Bottom, left to right: 5) surprised, visor flaring wide; 6) pained, visor glitching, head down; 7) soft, visor low and warm; 8) flustered, head turned away, visor stuttering.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 18. `portraits_seraphine`: Seraphine

Attach: `references/characters/seraphine.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Seraphine, who escaped the Glass Choir. Slight, wary, moves as if not used to being looked at. The head is smooth and hairless, pale porcelain-chrome with fine cracks; on the viewer's left is an ordinary human face with one grey human eye, on the viewer's right a cracked white mask half whose eye is always an empty dark hole, and which can be lifted away. Slim pale chrome forearms and hands with visible joints. A torn, soaked, near-black hooded robe with the hood down, over a plain dark wrap dress to the ankles. Holds a palm-sized violet crystal shard. No weapon.
Match the attached reference sheet exactly for face, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft light from the front, a crisp rim light in violet (#c77dff) along the back edge.

EXPRESSIONS:
Top, left to right: 1) neutral, wary; 2) determined, chin up; 3) angry, voice breaking, the human eye wide; 4) amused, unsure whether smiling is allowed.
Bottom, left to right: 5) surprised, eye wide; 6) pained, eye closed, one tear; 7) soft, a very small smile; 8) flustered, hiding behind the mask half.
Keep the face, hair, clothes and lighting IDENTICAL across all 8; only the expression changes.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and light stay inside their own rectangle.
- No text, letters, numbers or labels.
```
