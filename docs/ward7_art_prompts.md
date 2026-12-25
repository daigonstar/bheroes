# Ward-7 art prompts (Nano Banana 3)

What Ward-7 still needs from you. The stage is playable now with stand-ins from the Lodestone references, so you can do these in any order, and each one drops in on its own.

| Character | id | Height | Sheets | Frames | Stand-in today |
|---|---|---|---|---|---|
| Red Circuit samurai | `red_samurai` | 72 px | 3 | 53 | `s1_shinobi.png` |
| Rail-lancer | `rail_lancer` | 72 px | 2 | 32 | `s1_trooper.png` |
| Relay captain (boss) | `relay_captain` | 112 px | 5 | 86 | none, painted and in the game |

Kuro and Volt used to have a single "arrival" sheet each here. **Those aren't needed any more**: their full sets do that job ([Kuro](kuro_sprite_prompts.md), painted; [Volt](volt_sprite_prompts.md)).

The two environment sheets at the end are done: they are in `art_source/ward7/` and `tools/slice_ward7.py` cuts them up. Moving platforms, the rail-lance on the mast and the whole set are 3D and need nothing.

## Red Circuit samurai and rail-lancer (72 px)

All the prompts are in [ward7_enemy_sprite_prompts.md](ward7_enemy_sprite_prompts.md).

---

## Relay captain (boss) (`relay_captain`, 112 px)

All the prompts are in [relay_captain_sprite_prompts.md](relay_captain_sprite_prompts.md). He is painted and in the game; the prompts stay in case a sheet ever needs redoing.

---

## Environment sheet 1: surfaces

These become the textures on the 3D walls and floors. Send me the finished sheet and I'll slice it, or crop each square yourself and save it over the matching PNG in `assets/textures/ward7/` (names in brackets). No rebuild is needed if you keep the same pixel size as the file you replace.

```text
Create a 16:9 sheet of 32-bit era pixel-art TEXTURE TILES for the walls and floors of a dark cyberpunk rooftop and slaughterhouse level (PlayStation 1 / Sega Saturn era). Flat, straight-on views, evenly lit, no perspective, no cast light, no text. One consistent chunky pixel size, hard edges, limited palette, gritty and worn.

EXACT LAYOUT: 2 ROWS of 4 square tiles with clear transparent gaps. Every tile must repeat seamlessly on all four edges:
Row 1: wet tar-paper roof with overlapping seams (roof_tar); rusted corrugated wall with rivets (wall_rust); cracked, stained white slaughterhouse wall tile with a few missing tiles (abattoir_tile); worn steel and concrete floor with a slotted drain (abattoir_floor).
Row 2: red shipping-container side (container_red); teal shipping-container side (container_teal); dark brick apartment wall with three floors of windows, some lit orange and red, a few with a silhouette (facade_brick); slate-violet plaster apartment wall in the same layout (facade_slate).
```

## Environment sheet 2: signs and props

```text
Create a 16:9 sheet of 32-bit era pixel-art PROPS for a dark cyberpunk rooftop level (PlayStation 1 / Sega Saturn era), straight-on side views on a fully transparent background, each prop separate with generous empty space. One consistent chunky pixel size, hard edges, limited palette, no soft glow, no readable words.

EXACT LAYOUT: 2 ROWS:
Row 1 (5): vertical red neon gang sign, a broken ring crossed by a blade with circuit traces below (sign_red_circuit); old amber neon ox-head sign, half its tubes dead (sign_ox); wide violet neon billboard of a watching eye (billboard_eye); small red triple-chevron arrow sign (sign_arrow); a console screen of cyan and red data lines (relay_screen).
Row 2 (6): a bolted X-braced steel tower section (lattice_tower); a long bolted girder section (lattice_girder); a chain and meat hook (hook); a wrapped, tagged side of synthetic meat hanging from a hook (cold_slab); a heavy freezer door with a small window (freezer_door); a line of washing (laundry).
```

---

## People of the streets

Four people stand in Tenement Row's night market and one in the Freight Canyon. Today they borrow the Hollows' pictures. One small sheet each, 12 frames.

| Person | Where they are | Height | Save as | Then run |
|---|---|---|---|---|
| Ines | broth seller | 66 px | `art_source/npcs/ward7_ines/ward7_ines.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_ines/manifest.json` |
| Sato | lantern keeper | 70 px | `art_source/npcs/ward7_sato/ward7_sato.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_sato/manifest.json` |
| The kid | lookout | 48 px | `art_source/npcs/ward7_kid/ward7_kid.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_kid/manifest.json` |
| Resident | shopper | 68 px | `art_source/npcs/ward7_resident/ward7_resident.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_resident/manifest.json` |
| Dov | crane operator | 70 px | `art_source/npcs/ward7_dov/ward7_dov.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_dov/manifest.json` |
| Mina | cook in the Cold Store | 68 px | `art_source/npcs/ward7_mina/ward7_mina.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_mina/manifest.json` |
| Jiro | Red Circuit recruit | 70 px | `art_source/npcs/ward7_jiro/ward7_jiro.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/ward7_jiro/manifest.json` |

Attach your finished Renji sheet 1 for pixel size only, paste the **Style block** from the top of this page, then one of these. Their names, ages and looks are my suggestion: change the CHARACTER line if you see them differently.

### Ines

```text
CHARACTER: Ines, who runs a broth stall at a night market, a short, broad person in their fifties with total authority over one pot. Dark hair under a mustard headscarf, a padded grey jacket with the sleeves pushed up, a stained rust-red apron, a ladle through the apron string. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): one hand on hip, ladle in the other, slow breathing, one blink on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): pointing with the ladle, then a small firm nod.
Draw no stall, counter, wall or floor.
```

### Sato

```text
CHARACTER: Sato, who looks after the paper lanterns on a tenement street, a tall, thin, stooped person in their seventies. White hair, round wire glasses, a long patched indigo coat, a coil of cord on one shoulder, fingertips dusted with lantern soot. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): hands folded behind the back, looking up now and then as if counting. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): one finger raised, telling a story, a slow smile.
Draw no stall, counter, wall or floor.
```

### The kid

```text
CHARACTER: A street kid of about ten, sharp-eyed and restless, in an adult's yellow rain jacket with the hem cut off, rolled trousers, mismatched boots, a transit whistle on a string. Fully clothed, cheerful, unhurt. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): shifting from one foot to the other, hands in the jacket pockets. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): both hands out describing something enormous.
Draw no stall, counter, wall or floor.
```

### Resident

```text
CHARACTER: A tired tenement resident on the way home from a shift, middle-aged, in a hooded grey-green rain cape over work overalls, carrying a net bag with two onions and a tin. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): weight on one leg, bag hanging, slow breathing, a glance over the shoulder on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): speaking quietly behind a raised hand.
Draw no stall, counter, wall or floor.
```

### Dov

```text
CHARACTER: Dov, a retired crane operator in their late sixties, big-framed and stiff-backed, in a faded orange work coat with torn reflective strips, thick grey beard or scarf, a flat cap, a clipboard tucked under one arm, bare hands wrapped in old tape. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): standing heavily, slow breathing, a glance down at the clipboard on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): tapping the clipboard, then a slow shake of the head.
Draw no hut, crate, wall or floor.
```

### Mina

```text
CHARACTER: Mina, a slaughterhouse cook in their forties who keeps the heaters on for the people left in the freezers, sturdy, tired and steady. Dark hair tied under a white cook's cap, a padded freezer coat over a stained white apron, thick wool gloves with the fingertips cut off, a paper list folded in the apron pocket. No weapons. No glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): arms crossed against the cold, small visible breath, a glance to the side on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): unfolding the paper list, reading from it, then folding it away.
Draw no bed, door, wall or floor.
```

### Jiro

```text
CHARACTER: Jiro, a frightened gang recruit, twenty years old and thin, trying to stand like someone tougher. Shaved sides and messy black hair, a black jacket with red piping that is a size too large, the sleeve badge half unpicked, wrapped hands, bare neck where a name tag used to hang. No weapons, no mask. No glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): shifting weight from foot to foot, a quick look over the shoulder on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): low, urgent hand gestures close to the chest, then a glance up at the rafters.
Draw no gate, lantern, wall or floor.
```

The Oathkeeper needs no sheet of their own: they use the Red Samurai's.

---

## Music

The prompts for every Ward-7 track are in [ward7_music_prompts.md](ward7_music_prompts.md).
