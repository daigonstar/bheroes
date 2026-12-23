# Cinder Ward's tall areas: art and music prompts

For the Cinder Stack, the Downworks and Kiln Heights. The game runs without any of this: stand-ins are used until a file is there.

## People

| Person | Where they are | Height | Save as | Then run |
|---|---|---|---|---|
| Wick | the top of the drains | 50 px | `art_source/npcs/cinder_wick/cinder_wick.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/cinder_wick/manifest.json` |
| Nadia | the roof garden | 66 px | `art_source/npcs/cinder_nadia/cinder_nadia.png` | `python3 tools/pack_hero_sheets.py art_source/npcs/cinder_nadia/manifest.json` |

Attach your finished Renji sheet 1 for pixel size only, paste this style block, then one of the characters. Their names, ages and looks are only a suggestion.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era, in the spirit of late-90s 2D action games), at the largest resolution available. If a sprite sheet of this character is attached, match its EXACT character design, sprite height, pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, anti-aliased halos or drop shadows bleeding into the background.
- Limited palette of about 32 colours, gritty and desaturated: charcoal and oxblood cloth, dull steel, near-black undersuits, warm red rim highlights. Glowing parts use ONE accent per character as named in the character block.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit above it).
- Generous empty space between every sprite and every row: no weapon, limb, cable or effect touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a small, even step from the one before (anticipation, contact, follow-through), and looping rows end one step before frame 1.
- Frame 1 of every attack row is a clear, readable anticipation pose.
- Body only: small sparks on a weapon are fine, but no large explosions, shockwaves, dust clouds or screen effects (the game draws those).
- SOLO character only: never draw an opponent, target, hero or duplicate.
- No grid lines, ground shadows, text, numbers, labels or UI.
```

### Wick

```text
CHARACTER: Wick, a child of about ten who lives in a dry corner of the storm drains and is very good at it. Small and wiry, short untidy brown hair, a large dark green waterproof coat with the sleeves rolled up, bright yellow rubber boots, a satchel of empty glass bottles, a small brass oil lamp on the belt. Fully clothed, cheerful, unhurt. No weapons. Accent colour: warm yellow in the lamp only. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): rocking on the heels, a glance down to the side as if at running water, one blink on frame 5. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): holding up a corked bottle with a paper inside, then hugging it.
Draw no pipe, water, wall or floor.
```

### Nadia

```text
CHARACTER: Nadia, a rooftop gardener in their sixties, small, sun-browned and tough. Grey hair in a thick plait, a faded blue work shirt with the sleeves rolled up, a brown canvas apron with full pockets, muddy boots, a tin watering can. No weapons, no glowing parts. Same pixel size and shading as the attached sheet, but a completely different person.

EXACT LAYOUT: 2 HORIZONTAL ROWS (12 sprites), left to right:
Row 1 - idle, looping (6): watering can held in both hands, slow breathing, a suspicious look up at the sky on frame 4. Frame 1 is a plain upright standing pose.
Row 2 - talk, looping (6): one arm sweeping round at the plants, then hands on hips.
Draw no plants, planter, wall or floor.
```

Mags and Mr. Lund use the Hollow sheet, like the ward's other Hollows. The Dredger is a tinted bruiser.

## Textures

None are needed. These areas reuse the ones in `assets/textures/cinder_side/`, `assets/textures/hub/` and the Cinder Ward tile set, so new art for those improves these too.

## Music (Suno and Google)

**Cyberpunk metalcore led by guitars.** The guitars carry the riff and the tune. Synth is a thin layer far behind them, or not there at all. All are instrumental. Until a track exists the street's music carries on.

1. **Suno:** turn on **Instrumental**. Paste the prompt into **Styles**, and this into **Exclude styles**: `vocals, screaming, speech, synth lead, synthwave, arpeggiator, EDM, fade out`.
2. **Google:** paste the same prompt and add: `For a 32-bit style action video game. Full-length track, steady energy, no fade out. Instrumental only.`
3. Cut a loop from the start of one bar to the start of another, 60 to 120 seconds later, and check the join by ear.
4. Save it in `assets/music/` under its name (`.ogg` is best). More in [dev/music.md](dev/music.md).

**`cinder_stack`** (a dead furnace hall, then a long climb inside a chimney)

```text
instrumental cyberpunk metalcore, guitar-led, 132 BPM, D minor, drop D tuning. A climb that never stops. A grinding palm-muted guitar riff turns over like machinery, each time round a second guitar adds a higher part, driving bass guitar, tight drums with anvil hits on the off beat. Every sixteen bars a wide open chorus with a soaring lead guitar, as if coming out into the sky. Real guitars in front, almost no synth, modern tight mix with room for game sound effects, video game loop
```

**`cinder_downworks`** (storm drains, deeper and deeper, and something big at the bottom)

```text
instrumental cyberpunk metalcore, guitar-led, 96 BPM, C minor, drop C tuning. Heavy, wet and slow. Low down-tuned guitar chugs with long gaps, a clean guitar with deep echo dripping notes above them, thick distorted bass guitar, half-time drums with a big room sound. Builds to a crushing slow breakdown, then sinks back to the dripping guitar. Menacing but not hopeless. Real guitars in front, almost no synth, modern tight mix with room for game sound effects, video game loop
```

**`cinder_kiln_heights`** (nine floors of balconies and washing lines, up to a roof garden)

```text
instrumental cyberpunk metalcore, guitar-led, 118 BPM, D minor moving to F major, drop D tuning. Rain, washing lines and stubborn people. A bright clean guitar plays a bouncing picked riff, a crunchy rhythm guitar joins underneath, melodic bass guitar, quick light drums. Every sixteen bars it opens into a warm, hopeful twin-guitar melody. The friendliest track in the ward, still with teeth. Real guitars in front, almost no synth, modern tight mix with room for game sound effects, video game loop
```

If your `cinder_street` or `cinder_tunnel` track is in another key, use that key, because the game fades from one to the other.
