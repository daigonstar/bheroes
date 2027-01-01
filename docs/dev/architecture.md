# How the code fits together

> New to Godot? Read [Godot basics](learn-godot.md) first; it explains nodes,
> scenes, signals and resources, which this page uses throughout. Unfamiliar
> words are in the [glossary](glossary.md).

A tour of the moving parts, in the order a frame of gameplay touches them.
Script paths are relative to the repo root; every script also has `##` doc
comments at the top, which Godot shows in its built-in help (F1 in the script
editor, search the class name).

## The big picture

```
title_screen.tscn ──New Game──▶ cinder_ward.tscn
                                 ├─ Set3D (WorldEnvironment, Camera3D, the .glb set)   ← 3D, drawn behind
                                 ├─ Level (SolidBlock nodes: floors, ledges, walls)    ← invisible in game
                                 ├─ Enemies (trooper.tscn instances)
                                 ├─ Items (item_pickup.tscn instances)
                                 ├─ Hero (hero.tscn)
                                 ├─ Camera (GameCamera, Camera2D)
                                 ├─ Rain, UI (HUD, zone titles, mission clear)
                                 └─ Relay (Area2D: touching it ends the mission)

Autoloads (always present, see project.godot):
  Party     the crew, who's leading, HP, XP and levels, inventory and equipment
  Saves     the save slots, saving by itself, Continue. See saving.md
  GameFeel  hit-stop, screen shake, sparks, damage numbers
  Settings  fullscreen and volume, saved to user://settings.cfg; makes the Music and SFX buses
  Sfx       sound effects by name: Sfx.play(&"jump"). See sound-effects.md
  Music     plays the music: one track at a time, crossfades, loops (docs/dev/music.md)
```

Gameplay is **2D** (`CharacterBody2D`, `Area2D`, 2D physics). The 3D set is
scenery only: nothing in the hero or enemy code knows it exists.

## Data vs. code

Most of what makes the game feel the way it does is **data in `.tres`
resources**, edited in Godot's inspector, not code:

| Resource | Script | Where | What it holds |
|---|---|---|---|
| `HeroData` | `scripts/heroes/hero_data.gd` | `data/heroes/*.tres` | Name, sprite sheet, run/jump/gravity numbers, body size, level growth, which abilities the hero has, and the whole moveset |
| `AttackData` | `scripts/combat/attack_data.gd` | inside each hero `.tres`; `data/enemies/*.tres` | One attack: animation, active frames, hitbox, damage, knockback, hit-stun, launch, hit-stop, shake, lunge/rise, and what it chains into |
| `EquipmentData` | `scripts/items/equipment_data.gd` | `data/items/*.tres` | One item: slot, owner hero (weapons), stats, blade tint, element, lifesteal |

Double-click a `.tres` in the FileSystem dock to edit it. Hover any field for
its description (that's the `##` comment above the `@export` in the script).

## The hero

`scenes/heroes/hero.tscn` + `scripts/heroes/hero_controller.gd` (`HeroController`).
There is **one hero scene for every hero**. Switching heroes calls
`apply_hero(data)`, which swaps the `HeroData`: the sprite frames, collision
size, HP and moves change, but the node, its position and its momentum stay.

Scene layout:

```
Hero (CharacterBody2D, layer 2 "hero_body", mask world + platforms)
├─ Body (CollisionShape2D)        sized from HeroData.body_size
├─ Visual (Node2D)                flipped with scale.x = facing
│  └─ Sprite (AnimatedSprite2D)   frames from SpriteSheet, hit_flash shader
└─ Hurtbox (Area2D, layer 4 "hero_hurtbox")
```

### The state machine

`HeroController.state` is one of:

`MOVE` (run, jump, fall, and where every action starts) · `ATTACK` ·
`DASH` · `DODGE` · `GUARD` · `LEDGE` · `CLIMB` · `ACTION` (a one-off
animation that holds the hero, like tag-in, parry or victory) · `HURT` ·
`KNOCKDOWN` · `DEAD`

Each physics frame `_physics_process` counts down the timers, runs the
`_state_*` function for the current state, then calls `move_and_slide()` and
handles landing. `_enter(state)` switches state and resets `_state_time`.
Animations ending (`_on_animation_finished`) is what returns most states to
`MOVE`, so **an animation's length is its move's length**.

Everything the player can start begins in `_state_move`, checked in this
order: jump/drop-through, light, heavy (up + heavy for the launcher), super,
dash, dodge, guard, switch hero, ledge grab. If you add a new action, that's
where it goes.

Crouching isn't a state of its own: it's `MOVE` with `_crouching` on, while down
is held on the ground. It only lowers the hurtbox (`crouch_height` in
`HeroData`); the body that touches walls keeps its size. Starting anything else
stands the hero up.

Abilities quietly switch off when a hero's sheet lacks the animation
(`has_anim`), or when `HeroData` turns them off (`can_dodge`, `can_guard`,
`can_grab_ledges`, an empty `dash_move`). That's why Sakura, on placeholder
art, can't dodge.

Tunable feel constants are at the top of `hero_controller.gd`: coyote time,
jump buffer, dash cooldown, dodge time and speed, parry and counter windows,
ember meter amounts.

### Attacks

1. `_try_attack(id)` looks the move up in `HeroData.moves` and calls
   `_start_attack`, which applies `lunge` and `rise` and plays the animation.
2. `_state_attack` runs each frame. While the sprite's frame is between
   `active_start` and `active_end`, `_do_hits` asks `Combat.query` for enemy
   hurtboxes inside the hitbox. Each target is hit once per attack.
3. Pressing light or heavy during an attack buffers `next_light` /
   `next_heavy`; it starts once the animation reaches `cancel_frame`. That's
   how combos are built: purely by data.
4. When the animation ends, back to `MOVE`. Dives (`until_landing`) end on
   touching the ground instead.

Which button starts which move is set on `HeroData`: `ground_light`,
`ground_heavy`, `air_light`, `air_heavy`, `up_heavy`, `counter_move`,
`super_move`, `dash_move`.

## Combat plumbing

```
attacker                                   defender
AttackData.make_hit() ──▶ HitInfo ──▶ Hurtbox.receive() ──▶ parent.take_hit(hit) -> bool
```

- `HitInfo` (`scripts/combat/hit_info.gd`): damage, knockback, hit-stun,
  launches, hit-stop, shake, source and facing.
- `Hurtbox` is an `Area2D` that forwards to its parent's `take_hit`. Anything
  with a `Hurtbox` child and a `take_hit(hit) -> bool` method can be hit.
- `Combat.query` (`scripts/combat/combat.gd`) does a direct physics shape
  query on the attack's active frames, so fast hits can't slip between frames.
  `Combat.hitbox_rect` mirrors a hitbox for facing left.
- Hitboxes are written **relative to the feet, facing right**: x forward,
  negative y up. `Rect2(8, -48, 40, 32)` is a box starting 8 px in front, 48 px
  above the feet.
- A parry calls `stagger(time)` on the attacker if it has that method.
- On a landed hit the attacker calls `GameFeel.hitstop`, `GameFeel.shake` and
  `GameFeel.spark`. Hit-stop works by dropping `Engine.time_scale` for a
  few hundredths of a second.

### Collision layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | `SolidBlock` floors and walls |
| 2 | hero_body | the hero's body |
| 3 | enemy_body | enemies' bodies |
| 4 | hero_hurtbox | the hero's `Hurtbox`; enemies query this |
| 5 | enemy_hurtbox | enemies' `Hurtbox`; heroes query this |
| 6 | (platform) | one-way platforms; the hero drops this from its mask to fall through |

Bodies use mask 33 (world + platform). In code these are
`Combat.LAYER_HERO_HURTBOX`, `Combat.LAYER_ENEMY_HURTBOX`,
`HeroController.LAYER_WORLD` and `LAYER_PLATFORM`.

## Input

Heroes never read the keyboard directly. They ask a `HeroInput`
(`scripts/heroes/hero_input.gd`): `move_axis()`, `is_held(action)`,
`just_pressed(action)`.

- `LocalInput` reads Godot's input map (any keyboard, mouse or pad). `ButtonMap` puts the
  player's own buttons into it ([controls.md](controls.md)).
- `ScriptedInput` is driven from code; the tests use it to play the game.
- For co-op later, each player gets a `LocalInput` filtered to one device.

Action names (`jump`, `attack_light`, `dash`, ...) live in **Project Settings
→ Input Map**. Menus use Godot's built-in `ui_*` actions.

## Party, gear and levels

`scripts/heroes/party.gd`, autoloaded as `Party`. Read its top comment and the
section headers; it's the game's state in one place.

- `ROSTER_PATHS`: every hero, in switch order. `unlocked`: everyone who has
  joined. `pair`: the two who are out now, picked at the city map
  ([party.md](party.md)).
  `lead`: who's on screen. `main_hero`: the player's chosen main.
- HP per hero (`get_hp` / `set_hp`), kept while benched.
- Items: every `.tres` in `data/items/` is loaded at start. `give(id)` adds to
  `owned`, the shared inventory. `equip(hero, slot, id)` puts it on one hero and
  takes it off anyone else; `wearer_of(id)` says who has it; `stats_for(hero)` adds up level growth and
  all gear into one `EquipStats`.
- Crafting materials: every `.tres` in `data/materials/`. `add_material(id, n)`,
  `material_count(id)`.
- XP: `gain_xp(amount)` gives the lead all of it and the bench 75%. Level cap
  `LEVEL_CAP` (40 in Season 1). `xp_to_next(level)` is the curve: 200 XP times
  the level you're leaving. Kills go through `gain_kill_xp`; see "How fast
  heroes level" below.
- Signals the UI and hero listen to: `lead_changed`, `hp_changed`,
  `equipment_changed`, `item_received`, `xp_changed`, `leveled_up`.

`Party.reset()` is a fresh game. `save_state()` and `load_state()` turn all of
this into a save and back; the `Saves` autoload does the rest. See
[saving.md](saving.md).

## Enemies

`scenes/enemies/trooper.tscn` + `scripts/enemies/trooper.gd` (`Trooper`). The
same shape as the hero (body, `Visual/Sprite`, `Hurtbox`) with a simple state
machine: `IDLE` → `CHASE` → `WINDUP` (flashes) → `ATTACK` → back, plus `HURT`,
`LAUNCHED`, `DOWN`, `DEAD`. Its one attack is an `AttackData` resource
(`data/enemies/trooper_baton.tres`). It finds heroes through the `hero` group.

Exported fields set per instance in the level: `passive` (training dummy),
`max_hp`, speeds and ranges, `respawn_time` (negative = stays dead), `tint`,
`drop_item`, `xp_reward`. On defeat it emits `defeated`, drops its item and
calls `Party.gain_kill_xp`.

**How much a hit hurts.** The move's damage, times the mission's `enemy_power`
(`data/missions/*.tres`: the one number to turn to make a whole ward's ordinary
enemies hit harder or softer), minus the hero's defence. Armour can never take
away more than 55% of a hit (`ARMOUR_LIMIT` in `hero_controller.gd`). Bosses
ignore `enemy_power` and use their own `power`.

**How fast heroes level.** Each mission has a `hero_level` (`data/missions/*.tres`):
the level a hero should be at by its end. Now it's 4, 6, 8, 10 and 12, so two
levels a chapter, which reaches about 30 by the end of Act 1. It does two things:

- An enemy's `xp_reward` is multiplied by `hero_level / 4`, so the same trooper
  pays 25 XP in Cinder Ward and 75 in the city centre.
- A hero above that level gets 75% less from kills and ward side quests there
  for each level they're ahead, down to 10%. Clearing side areas or replaying a
  ward stops running away with the levels. Hero quests and Courier Board
  contracts are still paid in full.

A new mission needs its own `hero_level`: usually two more than the one before.
Then run `tests/leveling_test`, which prints the level each ward ends at for the
main path alone and for doing everything.

**Coming back.** Beaten enemies stay down until the ward is entered again. Only
an enemy given a `respawn_time` of 0 or more gets up, like the practice trooper
in the test room.

This is the area most likely to change soon; see the note in the
[README](README.md#whats-still-moving).

## The level

`scenes/levels/cinder_ward.tscn` + `scripts/world/cinder_ward.gd`.

- **The scene is the source of truth.** Solid blocks are `SolidBlock` nodes
  (`scripts/world/solid_block.gd`, a `StaticBody2D` rectangle) under `Level`;
  checkpoints, zones, art zones and camera bounds are small marker nodes under
  `Stage/` (`scripts/world/stage/`). They draw themselves in the editor and
  are invisible in game unless F1 is on.
- When you save the scene, the Stage Tools editor plugin
  (`addons/stage_tools/`) writes `levels/cinder_ward/layout.json` (path set by
  `layout_path` on the level root). The Blender script reads that file to
  build the 3D set, so collision and visuals line up. How to edit a stage:
  [stage-editing.md](stage-editing.md).
- Zones carry a name, subtitle, rain on/off and a 2D ambient tint, shown as a
  title when you enter. Art zones pick which stretches get detailed 3D and
  which 2D foreground style.
- Enemies and items are normal nodes placed in the scene. They're in the
  `cinder_enemy` / `cinder_item` groups so the mission-clear screen can count them.
- Dying waits 1.5 s, then `hero.respawn(spawn)`. R reloads the scene.

### Side areas and side quests

Alleys and halls off the route sit in their own scene (a `SideDistrict`) placed
inside the stage. Quests, collectables and the marks that join them live in
`Party`. See [side-quests.md](side-quests.md).

### Bosses

A stage's boss is a `StageBoss` (`scripts/enemies/stage_boss.gd`) placed under
the stage's root; the level finds it by itself. `StageBoss` owns the trigger,
the walls, the camera lock, the boss bar and starting over. Each fight extends
it and fills in `_begin_fight()`, `_entrance()`, `_open_fight()` and
`_clear_fight()`: `archon_escort.gd` for Cinder Ward, `relay_captain_fight.gd`
for Ward-7. The boss itself is a `BossBody`, an `Enemy` with a stagger bar and a weak point. See
[boss-fights.md](boss-fights.md).

### 3D behind 2D

- `Set3D` holds a `WorldEnvironment` (fog, glow), a moon light, a `Camera3D`
  and the imported `assets/3d/cinder_ward/cinder_ward_set.glb`.
- `_sync_3d_camera` keeps the 3D camera 12 m in front of the play plane,
  following the 2D camera, with a field of view picked so the z = 0 plane lines
  up pixel for pixel with the 2D world. Things further back scroll slower on
  their own: real parallax, for free.
- **40 game pixels = 1 metre.** A 72 px hero is 1.8 m.
- `scripts/world/ps1_set.gd` (`Ps1Set`, on the `Ward` node) replaces the
  imported materials by name with the PS1 shaders (`shaders/ps1_lit.gdshader`,
  `ps1_neon.gdshader`: vertex snapping, per-pixel lighting) and turns empties
  named `lamp_RRGGBB_<range>_<energy>_<n>` into lights. See its top comment
  for the material naming rules.
- `scripts/world/street_2d.gd` adds the 2D foreground (cables, clutter) from
  the tile set, and a 2D light next to every 3D lamp so sprites pick up the
  same colours.

## UI

- `scenes/ui/hud.tscn` / `hud.gd`: HP, ember meter, level and XP, item toasts.
  It listens to `Party` and the hero's signals.
- `scripts/ui/equip_menu.gd`: the pause menu's frame and tabs (pauses the tree;
  the menu runs with `PROCESS_MODE_ALWAYS`). Each page is a script in
  `scripts/ui/menu/`: gear, inventory, quests, lore and system. They all extend
  `MenuPage`, which has the drawing helpers. To add a page, extend it and put it
  in the menu's `pages` list.
- `scripts/ui/title_screen.gd`: intro, press start, menu, options, keyboard
  vs. controller prompts. Drop-in hooks for logo, foreground, music and sounds
  are listed in [title_screen.md](../title_screen.md).
- Font: Pixelify Sans (was Silkscreen), set in `assets/ui_theme.tres` (the project's default theme).

## Helpers worth knowing

- `SpriteSheet.load_sheet("res://.../anims.json")` (`scripts/core/sprite_sheet.gd`)
  turns a sheet + `anims.json` into `SpriteFrames`, cached. Used by heroes and
  enemies alike.
- `GameFeel.hitstop(s)`, `.shake(strength, duration)`, `.spark(parent, at, color, amount)`,
  `.damage_number(parent, at, amount, color)`.
- `Combat.debug_draw` (F1) makes heroes and enemies draw their live hitboxes.
