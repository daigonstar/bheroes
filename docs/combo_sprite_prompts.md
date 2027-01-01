# Hero Combo Finishers: Sprite-Sheet Prompts (Nano Banana 3)

Bespoke **Sheet 9** (`<hero>_09_combos.png`) for each of the four playable heroes, giving every signature branching combo and pause finisher its own custom painted animation.

All four sheets follow the exact same 16:9 4K layout, pixel density, baseline, transparent-background, and blade-recolouring rules as Sheets 1–8 (`docs/sakura_sprite_prompts.md`, `docs/kuro_sprite_prompts.md`, `docs/volt_sprite_prompts.md`).

## How to pack and wire them in

1. Generate each sheet at the largest resolution available (at least `2720 x 1530`), attaching the hero's Sheet 1 (`<hero>_01_locomotion.png`) and character reference image.
2. Save each file to `art_source/heroes/<hero>/<hero>_09_combos.png`.
3. Add the matching `"<hero>_09_combos.png"` entry from the **Manifest snippets** section below into `art_source/heroes/<hero>/manifest.json`.
4. Repack the hero sheet:
   ```
   python3 tools/pack_hero_sheets.py art_source/heroes/<hero>/manifest.json --debug /tmp/<hero>_debug
   ```
5. In `data/heroes/<hero>.tres`, update each combo move's `animation = &"..."` to its new animation name (listed in the table below), then run `combos_test.tscn` to verify every active frame fits cleanly.

---

## Renji — Sheet 9: `renji_09_combos.png` (Branching Combos)
Attach: `art_source/heroes/renji/renji_01_locomotion.png`, `references/characters/renji.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`renji_01_locomotion.png`) EXACTLY in character design, sprite height (72 px), pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a flame/slash effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours matching Sheet 1. Bright glowing ember-orange (#FF8426 with white-yellow cores) is used ONLY on the blade edge, flame arcs and sparks, because the game recolours that orange when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, jacket tail, flame or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

EXACT LAYOUT: 4 HORIZONTAL ROWS (27 sprites), left to right:
Row 1 - flare_launch (8): DMC-style rising flame corkscrew uppercut launcher (`L-L-H`): 1-2 deep coiled crouch gripping the blazing ember katana low behind his hip, 3-5 explosive spinning upward slash lifting cleanly off the baseline wrapped in a tight helical orange flame arc, 6-7 high airborne apex with blade pointing skyward and jacket whipping below, 8 poised mid-air follow-through ready to air-combo or dive.
Row 2 - cinder_cross (6): fast stepping horizontal backhand cross-cut (`H-L`): 1 quick tight pivot off the heavy swing, 2-3 fierce snapping reverse-forehand horizontal cleave tearing a wide bright ember streak forward, 4-5 weight carried forward on the front boot, 6 tight ready recovery.
Row 3 - ember_sweep (6): lunging low-to-high flame-drag finisher (`H-L-L`): 1-2 dropping low so the blade tip scrapes sparks off the floor behind him, 3-4 violent forward lunge ripping a huge blazing diagonal crescent from the ground up through chest height, 5-6 dramatic wide follow-through with sparks flying off the blade.
Row 4 - forge_breaker (7): heavy overhead Aegis-crushing pause finisher (`L-L-pause-L`): 1-2 both hands hoisting the katana high overhead as bright white-orange fire gathers along the edge, 3-4 crushing full-body vertical slam driving the blade down to the ground in a violent fiery shock-arc, 5-6 blade pinned low in a crouched power pose with jagged flame plumes bursting upward, 7 rising back to fighting stance.
```

---

## Sakura — Sheet 9: `sakura_09_combos.png` (Branching Combos)
Attach: `art_source/heroes/sakura/sakura_01_locomotion.png`, `references/characters/sakura.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`sakura_01_locomotion.png`) EXACTLY in character design, sprite height (68 px), pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash/petal effect, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours. The haori is a true warm red (about #b13437) with dark red shadows, never pink, rose or magenta. Bright neon magenta (#FF33CC, with white-pink cores) is used ONLY on the blade edge, slash arcs and petals, because the game recolours that magenta when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, ribbon, hair, petal or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

EXACT LAYOUT: 5 HORIZONTAL ROWS (31 sprites), left to right:
Row 1 - blossom_lift (7): graceful leaping crescent launcher (`L-L-H`): 1 low iaido coil, 2-4 spinning upward somersault slash rising off the baseline with a clean neon-magenta spiral arc and loose pixel petals, 5-6 airborne apex with ribbon streaming down, 7 poised mid-air stance ready to juggle.
Row 2 - crescent_finisher (6): back-stepping ranged iaido wave draw (`L-L-L-H`): 1-2 crisp half-step back sheathing hand on hilt, 3-4 blinding one-handed horizontal draw sweeping a razor-bright magenta crescent forward (the game spawns the travelling wave), 5-6 poised follow-through with haori sleeves flaring.
Row 3 - steel_draw (5): lightning-fast stepping thrust-cut (`H-L`): 1 tight low stance, 2-3 darting forward slash with a crisp thin magenta flash line, 4-5 smooth momentum carry into the next strike.
Row 4 - twin_petals (6): crossed double-arc flurry finisher (`H-L-L`): 1-2 quick backhand cut leaving a diagonal magenta trail, 3-4 immediate spinning forehand X-slash cutting the opposite diagonal with scattered petals, 5-6 balanced wide finish.
Row 5 - petal_cross (7): long-reach iaido dash-through pause finisher (`L-L-pause-L`): 1-2 crouched iaido stance with blade tucked at hip and a sharp glint at the guard, 3-4 explosive horizontal flash-step lunge carving a huge glowing magenta cross-arc across the front, 5-6 low sliding finish with red ribbon whipping forward, 7 snapping blade clean back to stance.
```

---

## Kuro — Sheet 9: `kuro_09_combos.png` (Branching Combos)
Attach: `art_source/heroes/kuro/kuro_01_locomotion.png`, `references/characters/kuro.png`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`kuro_01_locomotion.png`) EXACTLY in character design, sprite height (72 px), pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or a slash arc, smoke puff or throwing star, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte black, graphite and dark grey, with a deep crimson scarf and sash (about #8a1a30, never brighter than #a01c3c). Bright neon crimson (#FF1A3C, with white-pink cores) is used ONLY on the blade's cutting edge and slash arcs, because the game recolours that bright red when the weapon changes. Keep the thin cool-grey rim light along the black armour so the silhouette reads cleanly.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no blade, scarf tail, smoke puff, throwing star or slash arc touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - backstep_fan (6): agile backward hop throwing a fan of three shuriken (`L-H`): 1-2 low spring leaning back as free hand fans three steel stars at chest height, 3-4 snapping wrist flick releasing the stars forward (the game spawns the projectiles) while scarf whips behind, 5-6 silent low landing back into stance.
Row 2 - shadow_reap (6): predatory low spinning reverse-grip rip (`L-L-H`): 1 crouched coil wrapped in a wisp of dark violet-grey smoke, 2-4 vicious low lunging horizontal spin dragging the reverse-grip ninjato through a wide crimson crescent, 5-6 predator crouch finish with scarf tails trailing.
Row 3 - swift_cut (5): rapid close-quarters upward flick (`H-L`): 1 tight step in from heavy, 2-3 razor-fast diagonal wrist slash with a thin crimson arc, 4-5 coiled ready transition.
Row 4 - rising_fang (6): leaping reverse-grip upward fang launcher (`H-L-H`): 1-2 deep crouch, 3-4 explosive upward leap slashing vertically with a tall crimson fang arc, 5-6 compact airborne tuck dropping cleanly back to feet.
Row 5 - ash_rend (7): brutal lunging X-slash pause finisher (`L-L-pause-L`): 1-2 dead-still crouched shinobi stance with red eyes glinting and ninjato drawn back, 3-4 blurred low lunge carving a massive jagged crimson X-cut across the front, 5-6 landing low with blade extended back and dark smoke curling from the heels, 7 silent rise to stance.
```

---

## Volt — Sheet 9: `volt_09_combos.png` (Branching Combos)
Attach: `art_source/heroes/volt/volt_01_locomotion.png`, `references/characters/volt.jpg`.

```text
Create a 16:9 widescreen 32-bit era 2D pixel-art sprite sheet, at the largest resolution available (4K), for a dark cyberpunk action Metroidvania (PlayStation 1 / Sega Saturn era), matching the attached Sheet 1 (`volt_01_locomotion.png`) EXACTLY in character design, sprite height (72 px without ear antennae), pixel size, outline weight, shading and colour palette.

BACKGROUND AND TECHNICAL RULES:
- Fully transparent alpha background (0% opacity everywhere that isn't the character or an arc, spark, plasma flash or thruster flame, no colour fill, no checkerboard drawn in).
- Chunky, crisp pixel art with one consistent pixel size across the whole sheet. Hard edges only: no soft glow, bloom, blur, or anti-aliased halos bleeding into the background.
- Limited palette of about 32 colours: matte white-grey armour plates, brushed mid-blue panels and hair (about #2f6fb5, dark #1d3f73), black undersuit. Bright neon cyan (#00F0FF, with white cores) is used ONLY on the glowing seams, visor, lightning arcs, plasma and thruster flames, because the game recolours that cyan when the weapon changes.
- Every sprite faces RIGHT, keeps the exact same height and proportions, and stands on one shared horizontal baseline per row (airborne frames sit cleanly above it).
- Generous empty space between every sprite horizontally and between every row vertically: no gauntlet, antenna, spark, thruster flame or plasma flash touches a neighbouring frame or the canvas edge.
- Smooth animation: each row is a continuous sequence where every frame is a clear step from the one before.
- SOLO character only: never draw an opponent, target or duplicate.
- No ground shadows, text, numbers, labels or UI. Between the sprites there is only empty background.

EXACT LAYOUT: 5 HORIZONTAL ROWS (30 sprites), left to right:
Row 1 - static_shock (6): close-range hovering EMP shock burst (`L-H`): 1-2 hovering slightly off the baseline drawing both gauntlets together at her chest as bright cyan sparks crackle between them, 3-4 snapping both arms wide open in a sharp shock-pulse discharge (the game draws the expanding EMP rings), 5-6 calm thruster recovery.
Row 2 - rail_finisher (6): braced double-gauntlet railbeam ender (`L-L-H`): 1-2 leaning back slightly on heel thrusters locking both gauntlets forward in a crisp rail-channel pose, 3-4 sharp cyan muzzle flare at the leading gauntlet (the game draws the railbeam), 5-6 recoiling slightly on thrusters then settling.
Row 3 - arc_jab (5): snapping thruster-boosted palm jab (`H-L`): 1 quick coil, 2-3 rapid straight forward gauntlet thrust crackling with cyan sparks, 4-5 poised hover recovery.
Row 4 - arc_upper (6): thruster-driven rising shock uppercut (`H-L-H`): 1-2 dipping low with heel thrusters flaring cyan, 3-4 explosive rising uppercut driving a lightning-wrapped gauntlet straight up, 5-6 hovering calmly down to baseline.
Row 5 - surge_strike (7): supercharged dash-punch pause finisher (`L-L-pause-L`): 1-2 hovering back with leading gauntlet pulled behind the hip surrounded by crackling cyan plasma, 3-4 full-thruster forward surge driving a massive electrified straight punch with a wide cyan shock flare, 5-6 follow-through with sparks trailing off the knuckles, 7 clean return to neutral stance.
```

---

## Manifest Snippets (`manifest.json`)

Add the matching sheet block to `sheets` in each hero's `art_source/heroes/<hero>/manifest.json` after saving `<hero>_09_combos.png`:

```json
// Renji (art_source/heroes/renji/manifest.json)
"renji_09_combos.png": {
  "rows": [
    [["flare_launch", 8, 16, false, "row"]],
    [["cinder_cross", 6, 16, false]],
    [["ember_sweep", 6, 15, false]],
    [["forge_breaker", 7, 14, false]]
  ]
}

// Sakura (art_source/heroes/sakura/manifest.json)
"sakura_09_combos.png": {
  "rows": [
    [["blossom_lift", 7, 16, false, "row"]],
    [["crescent_finisher", 6, 15, false]],
    [["steel_draw", 5, 18, false]],
    [["twin_petals", 6, 16, false]],
    [["petal_cross", 7, 15, false]]
  ]
}

// Kuro (art_source/heroes/kuro/manifest.json)
"kuro_09_combos.png": {
  "rows": [
    [["backstep_fan", 6, 16, false]],
    [["shadow_reap", 6, 16, false]],
    [["swift_cut", 5, 18, false]],
    [["rising_fang", 6, 16, false, "row"]],
    [["ash_rend", 7, 15, false]]
  ]
}

// Volt (art_source/heroes/volt/manifest.json)
"volt_09_combos.png": {
  "rows": [
    [["static_shock", 6, 15, false]],
    [["rail_finisher", 6, 15, false]],
    [["arc_jab", 5, 18, false]],
    [["arc_upper", 6, 16, false, "row"]],
    [["surge_strike", 7, 15, false]]
  ]
}
```

## `.tres` Animation Swaps (after packing)

Once packed, swap each move's `animation` field in `data/heroes/<hero>.tres` to match its `id` (e.g. `animation = &"forge_breaker"`, `animation = &"petal_cross"`, `animation = &"ash_rend"`, `animation = &"surge_strike"`). All hitboxes, active frames (`active_start`–`active_end`), `fx_style`, and `afterimages` are already configured and ready.
