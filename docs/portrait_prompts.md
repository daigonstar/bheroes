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
| 19 | Old Regular, Courier, Wick, Nadia | `portraits_cast_01.png` | `references/characters/cast_01.png` |
| 20 | Hana, Miss Imai, Mr. Okabe, Mags | `portraits_cast_02.png` | `references/characters/cast_02.png` |
| 21 | Mr. Lund, Ines, Dov, Mina | `portraits_cast_03.png` | `references/characters/cast_03.png` |
| 22 | Jiro, Sato, Kid, Bram | `portraits_cast_04.png` | `references/characters/cast_04.png` |
| 23 | Marek, Tove, Nell, Inga | `portraits_cast_05.png` | `references/characters/cast_05.png` |
| 24 | Sefa, Ruy, Ilse, Agda | `portraits_cast_06.png` | `references/characters/cast_06.png` |
| 25 | Otta, Remy, Ives, Pell | `portraits_cast_07.png` | `references/characters/cast_07.png` |
| 26 | Marn, Davi, Choir, Samurai | `portraits_cast_08.png` | `references/characters/cast_08.png` |
| 27 | Kit, Rei, Miki, Juno | `portraits_cast_09.png` | `references/characters/cast_09.png` |
| 28 | Mr. Arisugawa, Haruto, Nozomi, Gran | `portraits_cast_10.png` | `references/characters/cast_10.png` |
| 29 | Joss, Broker, Little Sakura, Trooper | `portraits_cast_11.png` | `references/characters/cast_11.png` |

1 to 10 can be made now, because those reference sheets exist.

---

# Part 1: the main cast, eight moods each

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

CHARACTER: Kuro, last blade of the Ash-Veil clan. Lean, compact and very still. Matte-black shinobi hood and lower face mask that show only the eyes, which are a piercing crimson red. A long deep-crimson scarf wound round the neck with two long torn tails hanging behind. Close-fitting layered black shinobi suit, dark graphite armour plates on chest, shoulders, forearms and shins, a crimson waist sash, small throwing-star pouches on the belt, fingerless dark gloves, black split-toe tabi boots. One straight short sword (ninjato), black steel with a crimson cutting edge, carried in a scabbard across the back.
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

Attach: `references/characters/astrella.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits of ONE character, 4 along the top and 4 along the bottom. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, the same scale and crop every time, over a plain dark navy-black backdrop (#120f1f).

CHARACTER: Astrella, the last Astral Mage: calm, ancient, serene, looks like a young woman. Very long flowing lavender-violet hair, a glowing golden crescent-moon ornament above the brow on the viewer's left, violet eyes. A deep midnight-indigo hooded cloak with gold filigree embroidery and tiny stars in its lining, over a layered indigo tunic-dress with gold trim, dark leggings, slim indigo-and-gold boots. A slender silver-lavender staff topped with an eight-pointed crystal star. She floats: both feet hang a little above the ground, toes down, in every full-body view. No machinery, no grime.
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

CHARACTER: The Relay Captain of the Red Circuit gang. Big, broad and unhurried, a man in his forties. Shaved head, a steel brow guard, a scarred jaw with short black stubble, contemptuous dark eyes. A long charcoal coat torn at the hem over bare-armed armour, bandaged forearms, a long red scarf, wooden sandals, crude red reflex implants bolted along the temples and spine. Carries an odachi (great sword) longer than he is tall, its edge glowing dull red.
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

CHARACTER: Chrono, a brilliant, arrogant young time-manipulator. Lean, tall, elegant posture. Slicked-back DARK GREEN hair, a wide opaque glowing mint-green visor that hides the eyes completely, dark earpieces, a pale sharp jaw, a small smug mouth. A long tall-collared dark emerald and charcoal trenchcoat with glowing green circuit lines on collar, lapels and shoulders, a diagonal dark chest strap, dark armoured gloves, dark combat trousers, armoured boots. A slim katana with a glowing emerald edge. No scarf.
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

CHARACTER: Vex, a cyber-samurai rebuilt by the Red Circuit gang and now free. Same height and build as Kuro, but armoured. Messy black hair falling over the brow, a glowing red strip visor across the eyes, a dark steel lower-face mask, round red-rimmed ear units. Battered charcoal samurai armour with layered shoulder and hip plates laced with dull red cord over a black undersuit, thin red circuit lines on the neck, a red waist sash, armoured split-toe boots. One katana with a red edge. Visor glass has one hairline crack.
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

CHARACTER: Seraphine, who escaped the Glass Choir. Slight, wary, moves as if not used to being looked at. The head is smooth and hairless, pale porcelain-chrome with fine cracks; on the viewer's left is an ordinary human face with one grey human eye, on the viewer's right a cracked white mask half that can be lifted away. Slim pale chrome forearms and hands with visible joints. A torn, soaked, near-black hooded robe with the hood down, over a plain dark wrap dress to the ankles. Holds a palm-sized violet crystal shard. No weapon.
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

# Part 2: the people in the wards, two moods each

## 19. `portraits_cast_01`: Old Regular, Courier, Wick, Nadia

Attach: `references/characters/cast_01.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Old Regular: a bent, wiry old dock worker in a patched olive raincoat and flat cap, white stubble, one plain dull-steel prosthetic hand, a tin mug, kind eyes. Expression for the bottom: laughing at an old story.
2. Courier: a lanky, cheerful courier of sixteen in a scuffed mustard rain jacket, knee pads, a brown cycle helmet pushed back, a big square delivery backpack with orange reflective tape. Expression for the bottom: panicking.
3. Wick: a child of nine, small and wiry, short untidy brown hair, a large dark green waterproof coat with rolled sleeves, bright yellow rubber boots, a satchel of empty glass bottles, a small brass oil lamp on the belt. Expression for the bottom: stubborn, about to cry and not doing it.
4. Nadia: a rooftop gardener in their sixties, small, sun-browned and tough, grey hair in a thick plait, a faded blue work shirt with rolled sleeves, a brown canvas apron with full pockets, muddy boots, a watering can. Expression for the bottom: furious.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 20. `portraits_cast_02`: Hana, Miss Imai, Mr. Okabe, Mags

Attach: `references/characters/cast_02.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Hana: a brisk neighbour in their seventies, iron-grey hair in a tight knot, a dark plum house jacket with a paper-lantern pattern on the hem, a white apron, a feather duster through the belt, house slippers. Expression for the bottom: scolding fondly.
2. Miss Imai: a primary school teacher in their fifties, neat black hair with one white streak, round glasses on a chain, a moss-green cardigan over a cream blouse, a long grey skirt, a class register held to the chest. Expression for the bottom: delighted, hands together.
3. Mr. Okabe: a shy, soft father in his forties, thinning black hair, a round face, a rumpled brown work jacket over a checked shirt, a small photo held in both hands. Expression for the bottom: eyes full, smiling at the photo.
4. Mags: a furnace stoker in their sixties, half deaf, square and strong, cropped white hair, soot-dark skin, brass-rimmed goggles on the forehead, a scorched leather apron, thick stoker's gloves, a big pocket watch. Expression for the bottom: shouting cheerfully, one hand cupped to an ear.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 21. `portraits_cast_03`: Mr. Lund, Ines, Dov, Mina

Attach: `references/characters/cast_03.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Mr. Lund: an old postman, tall and thin, white moustache, a faded navy postal jacket and cap with a brass horn badge, a worn leather letter bag across the chest. Expression for the bottom: leaning in to share gossip.
2. Ines: a short, broad person in their fifties with total authority over one pot of broth, dark hair under a mustard headscarf, a padded grey jacket with the sleeves pushed up, a stained rust-red apron, a ladle through the apron string. Expression for the bottom: giving an order.
3. Dov: a retired crane operator in their late sixties, big-framed and stiff-backed, a faded orange work coat with torn reflective strips, thick grey beard, a flat cap, a clipboard under one arm, hands wrapped in old tape. Expression for the bottom: ashamed, looking down.
4. Mina: a cook in their forties, sturdy, tired and steady, dark hair under a white cook's cap, a padded freezer coat over a stained white apron, wool gloves with the fingertips cut off. Expression for the bottom: whispering, a finger to the lips.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 22. `portraits_cast_04`: Jiro, Sato, Kid, Bram

Attach: `references/characters/cast_04.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Jiro: a thin, frightened gang recruit of twenty, shaved sides and messy black hair, a black jacket with red piping a size too large, the sleeve badge half unpicked, wrapped hands. Expression for the bottom: apologising, wincing.
2. Sato: a tall, thin, stooped person in their seventies who looks after paper lanterns, white hair, round wire glasses, a long patched indigo coat, a coil of cord on one shoulder, sooty fingertips. Expression for the bottom: complaining.
3. Kid: a street kid of about ten, sharp-eyed and restless, an adult's yellow rain jacket with the hem cut off, rolled trousers, mismatched boots, a transit whistle on a string, cheerful. Expression for the bottom: telling a secret, wide grin.
4. Bram: the last docker of the day gang, a wide, weathered person around sixty, a tarred canvas coat, a flat wool cap, a short grey beard, a cargo hook through the belt, enormous hands. Expression for the bottom: upset, blaming the smoke.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 23. `portraits_cast_05`: Marek, Tove, Nell, Inga

Attach: `references/characters/cast_05.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Marek: who runs the dock canteen, a round, cheerful person in their fifties with tired eyes, a striped apron over a thick jumper, rolled sleeves, a tea towel on one shoulder, a steel ladle. Expression for the bottom: gossiping happily.
2. Tove: who used to light the lamps, a tall, upright person in their seventies, a long navy oilskin, a knitted grey scarf, a long brass lighting pole, white hair in a plait. Expression for the bottom: grumbling.
3. Nell: Tove's neighbour of forty years, a small, round person in their seventies, short curly grey hair, a raspberry-red raincoat over a nightdress, big wellington boots, a lit hand lamp. Expression for the bottom: cross and pleased at once.
4. Inga: a net mender, a small, sturdy person in their sixties, a moss-green headscarf, thick glasses, a brown shawl, a wooden needle and a heap of net over one arm. Expression for the bottom: fretting kindly.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 24. `portraits_cast_06`: Sefa, Ruy, Ilse, Agda

Attach: `references/characters/cast_06.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Sefa: a shipwright in their late forties, lean and strong, a heavy leather apron over a patched blue boiler suit, welding goggles pushed up into cropped dark curls, a rivet hammer, burn scars on the forearms. Expression for the bottom: a threat that's really a thank you.
2. Ruy: who keeps a pump running, a thin, sleepless person in their thirties, an oversized orange waterproof bib, bare arms streaked with grease, a woolly hat, dark rings under the eyes. Expression for the bottom: straining, talking through gritted teeth.
3. Ilse: a night nurse in their fifties, straight-backed and worn out, a pale grey-blue uniform dress with a darker cardigan, a plain cap, flat shoes, an empty clipboard, a torch in the pocket. Expression for the bottom: voice gone, close to tears.
4. Agda: a lighthouse keeper, a stubborn, wiry person around eighty, a huge old sea coat with brass buttons, an unlit pipe, short white hair standing up in the wind. Expression for the bottom: sly and satisfied.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 25. `portraits_cast_07`: Otta, Remy, Ives, Pell

Attach: `references/characters/cast_07.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Otta: a stationmaster past sixty, straight-backed in an old navy uniform greatcoat with polished brass buttons, a peaked cap, grey hair, a silver whistle on a chain. Expression for the bottom: moved, a hand at the throat.
2. Remy: a bright, restless ten-year-old in an oversized orange jumper with rolled sleeves, messy brown hair, plasters on both knees, coloured string wound round one wrist. Expression for the bottom: correcting somebody, very serious.
3. Ives: a tall, stooped, soft-eyed person around seventy, long white hair tied back, blue paint on every finger, a long grey smock, a brush behind the ear. Expression for the bottom: lost in wonder, looking up.
4. Pell: a broad, bald, tired mechanic around fifty in oiled green waders and rubber gloves, a big wrench through the belt, a rag over one shoulder. Expression for the bottom: quiet, saying the thing that matters.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 26. `portraits_cast_08`: Marn, Davi, Choir, Samurai

Attach: `references/characters/cast_08.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Marn: a worn-out person around forty, dark hair in a loose bun going grey at the front, a long rust-red coat, a folded blanket held to the chest. Expression for the bottom: crying with relief.
2. Davi: Marn's partner, around forty, waking from a long trance, gentle hollow face, short brown hair flat on one side, a plain undyed Choir robe with Marn's rust-red scarf round the neck, bare feet. Expression for the bottom: surprised by the next word.
3. Choir: a Glass Choir chanter: tall hood, a wide pale collar with a small grille at the throat, very long sleeves that hide the hands, near-black violet robe wet to the knee; the side of the face on the viewer's right is smooth mirrored chrome, the other half an ordinary tired human face; violet light behind the throat grille. Expression for the bottom: singing, throat grille glowing.
4. Samurai: a Red Circuit samurai: lean and fast, charcoal armour plates laced with dull red cord over a black undersuit, a smooth faceplate with one thin red visor line, a short tattered waist cloth, a katana with a red edge. Expression for the bottom: visor flaring red.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 27. `portraits_cast_09`: Kit, Rei, Miki, Juno

Attach: `references/characters/cast_09.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Kit: about nineteen, who runs a pirate radio station alone, spiky mint-green hair flattened by big taped headphones, a dark green jumper with a white badge, rolled sleeves, olive trousers. Expression for the bottom: laughing into a microphone.
2. Rei: in their late twenties, who puts up posters of missing people, a dark bob, a mustard rain jacket, paste-stained gloves, a roll of posters under one arm. Expression for the bottom: trying not to hope.
3. Miki: a teenager who lives at the arcade, bright aqua hair in a bun, an oversized blue bomber jacket with a white star badge, a clear yellow visor pushed up, rolled jeans, white trainers. Expression for the bottom: suddenly serious.
4. Juno: a street musician of about twenty, spiked hot-pink hair, a torn black jacket covered in tape, plum trousers, a battered cyan electric guitar slung low. Expression for the bottom: singing, eyes shut.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 28. `portraits_cast_10`: Mr. Arisugawa, Haruto, Nozomi, Gran

Attach: `references/characters/cast_10.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Mr. Arisugawa: in his sixties, very rich and only now ashamed of it, swept-back silver hair, a dark plum evening suit with a gold leaf pin, a glass in one hand. Expression for the bottom: composure slipping.
2. Haruto: about forty, a polite former train driver who now sweeps the platform, short brown hair, a long slate coat, an orange knitted scarf, an old rail company cap in one hand. Expression for the bottom: listening, finger raised.
3. Nozomi: a child of seven from Cinder Ward, dark bob, an orange raincoat too big for them, a cream scarf, mended boots, a smooth stone in one hand. Expression for the bottom: amazed, mouth open.
4. Gran: Nozomi's grandmother, in her seventies, white hair in a bun, a long moss-green coat with an orange lining, a little stooped, a cloth bundle. Expression for the bottom: quietly proud.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```

## 29. `portraits_cast_11`: Joss, Broker, Little Sakura, Trooper

Attach: `references/characters/cast_11.png`

```text
Create a 16:9 sheet of dialogue portraits for a dark cyberpunk action Metroidvania, in detailed 32-bit era pixel art (late-90s PlayStation 1 / Sega Saturn action game talk portraits), at the largest resolution available.

EXACT LAYOUT: 8 portraits, 4 along the top and 4 along the bottom, showing FOUR different people twice. Every portrait is an upright rectangle, a little taller than wide, all exactly the same size, with a wide empty transparent gap on all sides. Inside each rectangle: head, shoulders and upper chest, three-quarter view facing RIGHT, the head near the top and centred left to right, over a plain dark navy-black backdrop (#120f1f).

PEOPLE, left to right, the same order along the top and along the bottom:
1. Joss: a broad dock crane fitter in his forties who has been very ill, cropped hair, hollow cheeks, an orange work jacket with a dock crew patch over a hospital gown and grey trousers. Expression for the bottom: remembering, eyes clearing.
2. Broker: a pawnbroker in their sixties, white hair under a green cap, a brown cardigan with a brass loupe on a chain, broad and slow. Expression for the bottom: sorry, looking at the counter.
3. Little Sakura: Sakura as a child of about eight: dark brown hair in a short bob tied with a small red ribbon, the eye on the viewer's left amber and the eye on the viewer's right blue-green, a white cotton practice jacket, dark red practice trousers, bare feet, small plasters on two fingers. Expression for the bottom: trying hard not to cry.
4. Trooper: an Archon trooper: sleek matte-navy tactical armour over a black undersuit, a full helmet with a narrow glowing cyan visor slit, a compact pulse rifle on the back, a stun baton with a cyan tip. Expression for the bottom: frightened, visor flickering, shoulders up.
TOP: each of the four, calm.
BOTTOM: the same four, now with the expression given for them above. Only the expression changes.
Match the attached reference sheet exactly for faces, hair, clothes and colours, redrawn as pixel art.
LIGHT: soft warm light from the front, a thin cool rim light along the back edge.

RULES:
- Crisp pixel art with one consistent pixel size, bold readable features (these are shown small in the game), hard edges, no blur.
- Everything outside the 8 rectangles is fully transparent (0% opacity): no fill, no checkerboard drawn in, no lines, no frames or borders.
- Hair, clothes and props stay inside their own rectangle.
- No text, letters, numbers or labels.
```
