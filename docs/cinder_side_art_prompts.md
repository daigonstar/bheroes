# Cinder Ward side areas: art and music prompts

What Lantern Row, the old dojo, Laundry Court, Market Row and the Line 3 siding still need from you. Everything is playable now with stand-ins, so do these in any order. Each one drops in on its own.

| What | Kind | Stand-in today |
|---|---|---|
| Ignis, three years ago | 1 sheet, 32 frames | Lodestone `ignis.png` |
| Takeda | 1 sheet, 10 frames | Lodestone `takeda.png` |
| Eight textures and signs | 1 sheet each | painted, cut by `tools/slice_alleys.py` |
| Three music tracks | Suno or Google | silence, or the street's track |

## People (Nano Banana 3)

Ignis and Takeda are only seen in Renji's memory of the dojo.

1. Attach the reference image under the character.
2. Paste the **Style block**, then the character block.
3. Save the PNG next to the character's `manifest.json` (already made) under the file name given.
4. Pack it with the command shown. The game uses it straight away.
5. Add the id to `PACKED` near the bottom of `tools/build_placeholder_sprites.py`, so that script can't put the stand-in back over your art.

### Style block

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: charcoal and rust-red cloth, worn leather, dull steel, warm orange rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

### Ignis (`art_source/heroes/ignis/ignis_00_memory.png`)

Attach: `references/lodestone-beacon/games/sprites/ignis.png`.

```text
CHARACTER: Ignis three years ago, a dojo student in his early twenties. Broad, quick and restless, with wild flame-red hair and an open grin. Rust-red sleeveless training jacket hanging open, charcoal training trousers, taped forearms and fists, bare feet. He fights with his hands and his strikes trail fire. No scars, no armour, no cybernetics yet. Accent colour: orange fire on the fists only.

EXACT LAYOUT: 6 HORIZONTAL ROWS (32 sprites), left to right:
Row 1 - idle, looping (6): loose boxing stance, bouncing on his toes, impatient.
Row 2 - light (6): a fast straight punch with a short lick of flame, fist back at his chin by the last frame.
Row 3 - heavy (8): a big sweeping hook that drags an arc of fire behind it, over-committed, then a grinning recovery.
Row 4 - block, looping (4): forearms crossed in front of his face, braced.
Row 5 - hurt (4): thrown back, one arm up against heat and falling ash.
Row 6 - crossed, looping (4): standing at ease with his arms folded, breathing, looking up, proud and trying to hide it.
```

`python3 tools/pack_hero_sheets.py art_source/heroes/ignis/manifest.json`

This sheet is for the memory only. When Ignis fights beside the crew he needs the full move set, and his own chapter may change how he looks by then.

### Takeda (`art_source/npcs/takeda/takeda.png`)

Attach: `references/lodestone-beacon/games/sprites/takeda.png`.

```text
CHARACTER: Takeda, an old dojo master in his sixties. Straight-backed and calm, short white hair, a lined and kind face that gives little away. A long worn grey-brown coat over a plain charcoal training robe, a cedar-coloured sash, simple sandals. No weapon and no cybernetics. No glowing accent colour.

EXACT LAYOUT: 2 HORIZONTAL ROWS (10 sprites), left to right:
Row 1 - stand, looping (6): standing with his arms folded, breathing slowly, one small nod.
Row 2 - kneel, looping (4): down on one knee, one hand pressed to the side of his head, the other held out to say stay back, trembling.
```

`python3 tools/pack_hero_sheets.py art_source/npcs/takeda/manifest.json`

## Textures and signs

> The newest version of this prompt is in [environment_art_prompts.md](environment_art_prompts.md). Use that one.

Save each one over the file of the same name in `assets/textures/cinder_side/`, at the size it has now, because the 3D set is built to those sizes. For the tiling ones a picture pixel is 2 game pixels, like the tile set. For the scroll, the drawing and the train door it is 1. Then don't run `tools/make_side_textures.py` for that name again, or the stand-in comes back. Start each prompt with:

```text
32-bit era pixel-art texture for a dark cyberpunk action game, seen flat from straight ahead, chunky crisp pixels, limited gritty palette, hard edges, no blur, no perspective, no shadows cast from outside the picture, no border.
```

| File | Prompt |
|---|---|
| `char_planks.png` | Seamless tiling floorboards of a burned dojo: blackened boards running left to right, grey ash in the gaps, a few boards still brown at the ends. |
| `dojo_planks.png` | Seamless tiling floorboards of the same dojo before the fire: honey-brown cedar, worn smooth in the middle, every joint tight. |
| `plaster_old.png` | Seamless tiling old limewashed clay wall, hairline cracks, darker towards the bottom from years of rain. |
| `roof_tiles.png` | Seamless tiling dark grey overlapping clay roof tiles, wet, a little moss. |
| `long_scroll.png` | A tall hanging calligraphy scroll on aged paper, three large brushed characters, thin dark wooden rods at top and bottom. Transparent background. |
| `chalk_kids.png` | A child's chalk drawing on a dark shutter: nine small children holding hands in a row beside one tall teacher, and ahead of them a figure holding up a lamp. Shaky lines in white, yellow and pink chalk. |
| `train_panel.png` | Seamless tiling side of an old underground train: ribbed blue-grey steel, one faded orange stripe, grime along the bottom. |
| `train_door.png` | A pair of old underground train doors forced half a hand apart, scratched steel, two dark windows. |

## Music (Suno and Google)

**Cyberpunk metalcore led by guitars.** The guitars carry the riff and the tune in every track. Synth is only a thin layer far behind them, or not there at all. All are instrumental.

1. **Suno:** turn on **Instrumental**. Paste the prompt into **Styles**, and this into **Exclude styles**: `vocals, screaming, speech, synth lead, synthwave, arpeggiator, EDM, fade out`. Check that your plan allows use in a game you sell.
2. **Google:** paste the same prompt and add: `For a 32-bit style action video game. Full-length track, steady energy, no fade out. Instrumental only.` Check Google's terms for commercial use, which I haven't confirmed.
3. To loop a track, cut from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it in `assets/music/` under its name (`.ogg` is best; `.mp3` and `.wav` work). The game picks it up with no code to change. More in [dev/music.md](dev/music.md).

The speeds and keys are suggestions. If your Noodle Street track is in another key, use that key for `cinder_lantern_row`, because the game fades from one to the other.

**`cinder_lantern_row`** (Lantern Row: a street of paper lanterns and one person still waiting)

```text
instrumental cyberpunk metalcore, guitar-led, 84 BPM, D minor, drop D tuning. Quiet and watchful. Clean electric guitar picks a slow, sad melody with a little chorus and rain-like delay, a second guitar answers it, warm bass guitar, brushed half-time drums. Every sixteen bars a heavy down-tuned guitar swells up underneath and sinks away again. No breakdown. Real guitars in front, almost no synth, modern tight mix with room for game sound effects, video game loop
```

**`cinder_dojo`** (the old dojo: a burned hall in the rain that used to be home)

```text
instrumental cyberpunk metalcore, guitar-led, 72 BPM, D minor, drop D tuning. Grief held in. A lone clean baritone guitar plays a short, simple four-note theme with long gaps, muted palm hits like a slow heartbeat, low feedback and bowed guitar drones, very sparse toms. Halfway through, thick distorted guitars play the same theme once, slow and heavy, then drop back to the lone guitar. No synth lead, modern tight mix with room for game sound effects, video game loop
```

**`cinder_dojo_memory`** (Renji's memory: a warm evening, two names on a beam, then the fire). It lasts about a minute and a half and the length depends on how fast the lines are read, so let the heavy part arrive around 45 seconds and hold.

```text
instrumental cyberpunk metalcore, guitar-led, 72 BPM rising to 144 BPM, D major turning to D minor, drop D tuning. Starts warm: acoustic guitar and clean electric guitar play a simple hopeful four-note theme, light hand percussion. At 45 seconds it breaks: crushing down-tuned guitars, double kick and tremolo-picked lead guitar turn the same theme desperate. Ends on one ringing distorted chord. No synth lead, no vocals, modern tight mix with room for dialogue
```

The dojo and the memory share their four-note theme. Generate `cinder_dojo` first, then use it as the audio reference for the memory if your tool lets you.

Laundry Court, Market Row and the siding keep the street's or tunnel's track playing, so they need nothing. To give one its own, select its box in `cinder_side.tscn` and type a track name into **Music**.
