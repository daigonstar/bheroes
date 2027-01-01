# Renji prototype

First playable build of Beacon Heroes. The game boots to the [title screen](title_screen.md), and New Game starts [Cinder Ward](cinder_ward_blockout.md), an 8 to 10 minute (`440 m`) level with a textured 32-bit-style 3D set. This page covers the hero, combat and equipment systems, first built for Renji in one test room with a training
dummy and an Archon Syndicate trooper. Renji and Sakura both use their full 32-bit sprite sheets (see [Renji's sheet](#renjis-sheet) below and [sakura_sprite_prompts.md](sakura_sprite_prompts.md)).

![Renji's light combo on the dummy](images/prototype-2_combo.png)

## Run it

1. Install [Godot 4.5](https://godotengine.org/download) (standard build, not .NET).
2. In the project manager, **Import** and pick `project.godot` at the repo root.
3. Press **F5**: the game boots to the [title screen](title_screen.md), and New Game starts Cinder Ward. To play the test room, open `scenes/rooms/test_room.tscn` and press **F6**.

## Controls

These are the defaults. Players can change them under Controls, in the pause menu or the title screen's Options: [controls.md](dev/controls.md).

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A / D or arrows | Left stick, d-pad |
| Jump (hold for higher; Sakura can **Petal Jump** once in mid-air) | Space | A |
| Crouch (ducks under rifle shots and high swings) | Hold S or Down | Hold down |
| Drop through a thin ledge | Down + Jump | Down + A |
| Light attack | Left click or J | X |
| Heavy attack | Right click or K | Y |
| Rising flame (launch up) | Up + heavy | Up + Y |
| Falling ember (dive) | Heavy in the air | Y in the air |
| Special: Renji's Flame Dash, Sakura's Sakura Wave (once in the air) | E or I | RT |
| Dodge roll | Shift or L | B |
| Guard (tap just before a hit to parry, then light to counter) | Hold F or U | Hold LB |
| Ashfall (super, when the ember meter is full) | R or O | LT |
| Switch hero | Q | RB |
| Use the quick-use item (healing) | C or H | Right stick click |
| Next quick-use item | V or N | Left stick click |
| Map (the city map in the bunker) | Tab or M | Select |
| Pause / equip menu | Esc or P | Start |
| Menu: move, choose, back | Arrows or WASD, Enter, Esc | D-pad or stick, A, B |
| Menu: turn the page | Q / E | LT / RT |
| Menu: change hero or tab | Z / X | LB / RB |
| Reset room (testing only) | F2 | |
| Show hitboxes | F1 | |

Moves: falling against a wall's top edge grabs it; press jump or up to climb,
down or away to let go. Landing hits and parries fills the ember meter under
the health bar; a full meter lets Ashfall come out. Light, light, light is a three-hit chain ending in a flame lunge that
knocks down. Heavy is a slow, big swing; press heavy again for a rising
launcher. Light in the air is an air slash.

The dummy never fights back and heals when left alone. The trooper chases,
flashes before it swings its baton, staggers when hit, gets knocked down by
launchers and respawns a few seconds after it's beaten.

## Equipment

Three items are hidden in the test room: **Stormfang**, a lightning katana for Renji, on the high ledge; the **Kindred Ring**, dropped by the trooper the first time you beat it; and the **Ward Coat** on top of the far pillar. Cinder Ward adds **Gale Edge** (a wind-vented katana for Sakura), **Runner's Visor** (head gear), **Surge Coil** (accessory) and the Escort Sergeant's **Aegis Shard**. Open the pause menu to equip them. Stormfang adds 4 attack, turns hit sparks blue and recolours Renji's blade and slash glow; Gale Edge boosts Sakura's attack and speed and tints her blade jade; the ring heals 10% of the damage you deal; the coat and visor add defence and max HP.

![The gear page of the pause menu](images/prototype-6_equip_menu.png)

- Items are `EquipmentData` resources in `data/items/`. Every file there is picked up automatically.
- Weapons belong to one hero and stay within that hero's weapon type. Body, head and the two accessory slots fit anyone, but there is one of each item: giving it to another hero takes it off the first.
- `Party` holds the inventory and what's equipped, and combines it into `EquipStats` (attack, defence, max HP, speed, lifesteal, blade tint, element colour).
- Blade recolouring is a shader: it shifts bright, saturated pixels near the hero's `blade_key_hue` (orange for Renji) to the weapon's tint, so weapon variants reuse the same animations. New sheets that keep the blade glow in one distinct colour get this for free.
- Drop an item into the world with `scenes/items/item_pickup.tscn` (set `item_id`), or give an enemy a `drop_item`.

## Healing items

Consumables are shared by the whole crew and live in `data/consumables/` as `ConsumableData` resources (every file there is picked up automatically). The HUD shows the quick-use item under the bars; **E** uses it on the lead hero, **C** moves to the next item you carry. Using one at full health does nothing and costs nothing.

- **Ember Tonic**: heals 30 HP plus 15% of the hero's full health. You start with two; common enemy drop.
- **Phase Draught**: heals 50% of max HP. Rare drop.
- **Phoenix Ampoule**: revives a fallen hero at 30% HP. Shop only for now.

Sources: enemies roll each item's `drop_weight` when beaten (`supply_drop_mult` on an enemy scales it, handy for bosses), and every enemy adds `credit_reward` credits. `Party.buy(id)` spends credits for the hub shop (the shop screen itself arrives with the hub). To place one in a level, use `scenes/items/item_pickup.tscn` and set `item_id` to the consumable's id.

## When a hero falls

When the lead's HP hits 0, they drop and, after a short beat, the next living hero in switch order tags in right where the fight is, with a second and a half of invulnerability. The checkpoint only happens when nobody is left. Fallen heroes stay down (HP 0, can't be switched to) until a Phoenix Ampoule, a checkpoint or a full restore brings them back. Code: `Party.fall_back()` and `HeroController._fall()`.

## Levelling

Beating the trooper gives 25 XP in Cinder Ward, and more in later wards ([how fast heroes level](dev/architecture.md)). The lead gets it all and benched heroes get 75%, so switching never leaves anyone behind. Fallen heroes still earn it, but levelling up doesn't revive them. Each level raises attack, defence and max HP using the growth rates on the hero's `HeroData`, and tops up HP by the new max. Season 1 caps at level 40 (`Party.LEVEL_CAP`). The HUD shows the level and an XP bar under the health bar. The plan for levels and gear across all five seasons is in [design/systems.md](design/systems.md).

## Look

- The game's world is measured on a **640x360** screen, scaled up by whole
  numbers only (1280x720, 1920x1080, 2560x1440). Everything is drawn at the
  window's real size (stretch mode `canvas_items`), so art can be finer than one
  game pixel.
- Characters are packed at **3 picture pixels per game pixel** (their `density`),
  which is exactly 1:1 at 1920x1080. Scenery and HUD art keep their chunky
  pixels, with nearest-neighbour filtering.
- GL Compatibility renderer, so it runs on older PCs and integrated graphics.
- Game feel: hit-stop, screen shake, white hit flash, ember sparks, damage
  numbers, camera look-ahead, coyote time and jump buffering.
- 3D later: a low-poly 3D set can render into a `SubViewport` at the same
  640x360 and sit behind or inside the 2D layers, replacing `Backdrop` in the
  room. Nothing in the hero or enemy code depends on how the room is drawn.

## How it's put together

```
project.godot
data/heroes/*.tres         HeroData: stats, sprite sheet, moveset (one per hero)
data/enemies/*.tres        enemy attacks
assets/heroes/<id>/        sheet.png + anims.json per hero
assets/enemies/<id>/       same for enemies
scenes/heroes/hero.tscn    the one hero scene every hero uses
scenes/enemies/trooper.tscn
scenes/rooms/test_room.tscn
scripts/heroes/            HeroController, HeroData, Party, input sources
data/items/*.tres          EquipmentData: weapons, armour, accessories
scripts/items/             EquipmentData, EquipStats, ItemPickup
scripts/ui/                HUD, equip menu, damage numbers
scripts/combat/            AttackData, HitInfo, Hurtbox, Combat (hit queries)
scripts/core/              SpriteSheet loader, GameFeel (hit-stop, shake, sparks)
tests/smoke_test.tscn      headless test that plays the room
tools/build_placeholder_sprites.py   cuts the old sheets into the new layout
tools/pack_hero_sheets.py            packs generated hero sheets (Renji) into the game layout
```

### Hero switching

`Party` (an autoload) holds the roster, who's unlocked, the player's chosen
main and who's leading. Renji is the default main. Each hero keeps their own
HP while on the bench. Switching swaps the `HeroData` on the one hero node, so
position and momentum carry over. Each hero fills a combat archetype and brings
their own traversal ability: Renji (Balance, **Flame Dash**) and Sakura (Speed,
**Petal Jump** double-jump, 4-hit light flurry, 3-hit air combo and the
**Sakura Wave** special: a crescent of compressed air and petals that flies
about 340 px, hits everything it passes once and breaks on walls; it works in
mid-air once per jump).

To add a hero: make `assets/heroes/<id>/sheet.png` and `anims.json`, create
`data/heroes/<id>.tres` (duplicate `renji.tres` in the editor and edit it),
and add its path to `Party.ROSTER_PATHS`. Hidden heroes like Vex stay out of
`Party.unlocked` until earned.

### Movesets

Each attack is an `AttackData` resource: which animation it plays, the frames
its hitbox is live, the hitbox rectangle, damage, knockback, hit-stun, whether
it launches, hit-stop, shake, lunge, and what light or heavy chains into.
Everything is editable in the inspector on the hero's `.tres`, so new moves for
the expanded moveset are data, not code. Press F1 in game to see hitboxes.

### New sprite sheets

The game reads one simple layout: **one animation per row, every cell the same
size, feet at the same point in every cell.** `anims.json` describes it:

```json
{
  "sheet": "sheet.png",
  "cell_w": 94, "cell_h": 74,
  "anchor_x": 47, "anchor_y": 72,
  "animations": {
    "idle": {"row": 0, "frames": 4, "fps": 7, "loop": true},
    "run":  {"row": 1, "frames": 6, "fps": 12, "loop": true}
  }
}
```

New, smoother sheets can have any cell size and as many frames per row as you
like; just update the numbers. Animation names the hero scene uses: `idle`,
`run`, `rise`, `apex`, `fall`, `land`, `hurt`, `knockdown`, plus whatever the
moveset names (`light`, `sweep`, `special`, `heavy`, `special2`, `air` today).

Placeholder characters are about 60 px tall on the 640x360 screen (the old sheets at half
size); new heroes are 72 px, like Renji. A sheet can be finer than that: add `"density": 3` to `anims.json`,
draw everything three times as big, and keep every other number in game pixels.

`tools/build_placeholder_sprites.py` rebuilds the placeholder sheets (Sakura and the trooper) from the
references (needs Python and Pillow). It isn't needed for new art.

### Renji's sheet

Renji is 72 px tall in 160x112 cells, feet at (80, 108): 41 animations, 239
frames, one 128-colour palette, at 3 picture pixels per game pixel. The sources are eight Nano Banana 3 sheets in
`art_source/heroes/renji/` (locomotion, air and ledges, ground attacks, air
attacks and specials, defence, damage, the Ashfall super, field and crew),
generated from the prompts in the project files. `manifest.json` next to them
lists every row: animation names, frame counts, fps, loop, and how each one is
aligned.

To rebuild after changing or regenerating a source sheet:

```
pip install pillow numpy scipy
python3 tools/pack_hero_sheets.py art_source/heroes/renji/manifest.json --debug /tmp/renji_debug
```

The script finds each sprite on the loose sheet, checks the count in every row
against the manifest (and stops if one is off), scales each sheet so a standing
pose is 72 px, puts the torso centre on the anchor and the feet on the ground
line, snaps everything to one palette and writes `assets/heroes/renji/sheet.png`
and `anims.json`. `--debug` saves an overlay per source sheet with a numbered
box on every sprite it found. If a reference pose gives the wrong size, set
`scale_fix` on that sheet in the manifest. `align: "row"` keeps a frame's height
within its row (climbs, knockdowns, leaps); the default puts the feet on the
ground line.

The game plays every combat, movement and damage row, plus pick up, victory and
tag in. A few of the field and crew rows are still waiting for their gameplay.

### Co-op later

Heroes read commands through a `HeroInput` object rather than straight from
the keyboard. Player one uses `LocalInput`; a second player would get their own
`LocalInput` bound to one gamepad, and enemies already look for any node in the
`hero` group. The smoke test drives the hero through `ScriptedInput`.

## Testing

```
godot --headless --path . --import
godot --headless --path . res://tests/smoke_test.tscn
```

It walks, jumps, short-hops, runs both combos and an air attack on the dummy,
lets the trooper land a hit, beats the trooper, picks up and equips gear through the menu (checking the extra damage and lifesteal), checks XP sharing, level-ups and the cap, and switches heroes, then exits
with code 1 if anything failed. GitHub Actions runs it on every pull request.

## Placeholder credits

- Sprites and background: Lodestone Beacon art, as reference stand-ins only.
- Font: [Silkscreen](https://github.com/googlefonts/silkscreen) by Jason Kottke, SIL Open Font License (`assets/fonts/OFL.txt`).
