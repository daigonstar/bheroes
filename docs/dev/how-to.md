# How to...

> If you haven't yet, do [your first change](first-change.md) before these:
> it walks through the editor, the Inspector and git step by step, which
> these recipes take for granted.

Recipes for the changes you'll make most. Each one ends with what to test.
For the why behind them, see [architecture.md](architecture.md).

- [Tune how a hero feels](#tune-how-a-hero-feels)
- [Add or change a move](#add-or-change-a-move)
- [Add a hero](#add-a-hero)
- [Add an enemy](#add-an-enemy)
- [Add an item](#add-an-item)
- [Add a healing item](#add-a-healing-item)
- [Add an input action](#add-an-input-action)
- [Change the level](#change-the-level)
- [Start a new level](#start-a-new-level)
- [Add a test](#add-a-test)
- Add a side quest, a collectable or a side area: see [side-quests.md](side-quests.md)
- Add music: see [music.md](music.md)

## Tune how a hero feels

Open `data/heroes/renji.tres` in the inspector.

- **Stats**: `run_speed`, `ground_accel` / `ground_decel`, `air_accel`,
  `jump_velocity`, `gravity`, `fall_gravity_scale` (snappier falls),
  `max_fall_speed`, `air_speed`, `body_size` (collision box).
- **Abilities**: `dash_speed`, `dash_time`, and the `can_*` switches.
  `ledge_reach` is how high the hands are above the feet in the last
  `ledge_grab` frame (the top of the raised hand, minus about 4 px for the
  grip). The hero hangs with the hands on the ledge, and only grabs ledges
  right at that height. `ledge_test` tells you if it doesn't match the art.

Constants shared by every hero are at the top of
`scripts/heroes/hero_controller.gd`: `COYOTE_TIME`, `JUMP_BUFFER`,
`DASH_COOLDOWN`, `DODGE_TIME`, `PERFECT_DODGE`, `PARRY_WINDOW`,
`COUNTER_WINDOW`, `HARD_LANDING_SPEED`, and the `EMBER_*` meter values. The
short-hop strength is the `0.45` in `_state_move`.

For hit pauses, shake, thrown enemies and how moves link together, see
[combat-feel.md](combat-feel.md).

Test: play the test room (F6 on `scenes/rooms/test_room.tscn`). If you change
jump height or distance, run `tests/combat_feel_test.tscn` (what every level
needs) and `tests/cinder_ward_test.tscn` (every jump on the Cinder Ward route).

## Add or change a move

A move is an `AttackData` inside the hero's `.tres`. No code needed unless
the move needs a new button combination.

1. Make sure the animation exists in the hero's `anims.json` (see
   [art-pipeline.md](art-pipeline.md#hero-sprite-sheets)). Note its frame count.
2. Open `data/heroes/<hero>.tres`, expand **Moves**, and either edit an entry
   or add one (**Add Element** → **New AttackData**). Fill in:
   - `id`: the name other fields refer to, e.g. `flame_kick`.
   - `animation`: the row name in `anims.json`.
   - `active_start` / `active_end`: the frames (counted from 0) the hitbox is live.
   - `hitbox`: relative to the feet, facing right; negative y is up.
   - `damage`, `knockback` (x forward, negative y up), `hitstun`, `launches`.
   - `hitstop`, `shake`: how hard it feels.
   - `lunge` (forward burst), `rise` (negative = upward), `airborne`
     (stays under gravity), `until_landing` (a dive).
   - `next_light` / `next_heavy` and `cancel_frame`: what it combos into and
     from which frame.
3. Hook it up. Either chain it from another move (`next_light` /
   `next_heavy`), or set one of the slot fields on the hero: `ground_light`,
   `ground_heavy`, `air_light`, `air_heavy`, `up_heavy`, `counter_move`,
   `super_move`, `dash_move`.
4. Play, press **F1**, and watch the red hitbox. Adjust `hitbox` and the
   active frames until it matches the swing.

**A new button combination** (say, down + light) needs a few lines in
`_state_move` in `hero_controller.gd`, next to the existing
`input.is_held(&"move_up")` check for `up_heavy`, plus a new slot field on
`HeroData` (`@export var down_light: StringName = &""`) so the move stays data.

Test: `tests/moves_test.tscn` covers Renji's specials; add a check there for a
new one (see [testing.md](testing.md)).

## Add a hero

1. **Art**: put `sheet.png` and `anims.json` in `assets/heroes/<id>/`, plus
   `portrait.png`. The packing tool does this for you from generated sheets
   ([art-pipeline.md](art-pipeline.md#hero-sprite-sheets)). The animation
   names the hero scene looks for are listed there too.
2. **Data**: in the FileSystem dock, right-click `data/heroes/renji.tres` →
   **Duplicate** → `<id>.tres`. The moves inside are copied with it, so
   editing them won't touch Renji. Change `id`, `display_name`, `accent`
   (spark colour), `sprite_sheet`, `portrait`, and `blade_key_hue` (the hue of
   the weapon glow on the new sheet, 0 to 1, for weapon recolouring), and
   `ledge_reach` (see above), then add the hero to `HEROES` in
   `tests/ledge_test.gd`. Then rework the moves.
3. **Register**: add the path to `ROSTER_PATHS` in `scripts/heroes/party.gd`.
   Add the id to `unlocked` there if the hero is available from the start.
   Hidden heroes (Vex) stay out of `unlocked` until earned.
4. **A starting weapon**: make one ([Add an item](#add-an-item)) with
   `hero_id` set, and add its id to `STARTING_ITEMS` in `party.gd`.

Test: run the smoke test; switch heroes in the test room with Q / RB.

## Add an enemy

> Enemy code is being reworked (new enemy types and the first boss are on
> the way, probably with a shared enemy base class). The steps below are how it
> works on `main` today. Check `scripts/enemies/` after pulling before you
> start something big.

**A variant of the trooper** (tougher, different colour, different swing):

1. Make its attack: duplicate `data/enemies/trooper_baton.tres` and edit it.
   It's the same `AttackData` heroes use.
2. Drag `scenes/enemies/trooper.tscn` into the level and set its exports in the
   inspector: `attack`, `max_hp`, `walk_speed`, `sight_range`,
   `attack_range`, `attack_cooldown`, `windup_time`, `tint`, `respawn_time`
   (negative means it stays dead), `drop_item`, `xp_reward`. The escort
   sergeant in Cinder Ward is exactly this.
3. In Cinder Ward, add the node to the `cinder_enemy` group (Node dock →
   Groups) so the mission-clear screen counts it.

**New art**: make `assets/enemies/<id>/sheet.png` + `anims.json` with rows
`idle`, `walk`, `attack`, `hurt`, `launched`, `ko`, and point the
`sprite_sheet` export at the new `anims.json`.

**New behaviour**: make `scripts/enemies/<name>.gd` with `extends Trooper` and
override `_think(delta)` (how it decides to move and when to wind up), or
copy `trooper.gd` if it needs a different state machine. Whatever you write,
an enemy needs:

- a `CharacterBody2D` on layer 3 (`enemy_body`), mask 33 (world + platform);
- a `Hurtbox` child (`scripts/combat/hurtbox.gd`) on layer 5 (`enemy_hurtbox`), mask 0;
- `func take_hit(hit: HitInfo) -> bool` (return false to ignore the hit);
- optionally `func stagger(time: float)` so parries work on it;
- `signal defeated(enemy)` and `Party.gain_xp(...)` when it dies;
- to attack: `Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX, already_hit)`
  on the active frames, then `box.receive(attack.make_hit(facing, self))`.
  Heroes are found through the `hero` group.

Copy `trooper.tscn` to `<name>.tscn` and swap the script to get the node
layout right.

Test: the smoke test beats the trooper in the test room; add a similar block
for the new enemy.

## Add an item

1. FileSystem dock → `data/items/` → right-click → **New Resource** →
   `EquipmentData`, save as `<id>.tres`. (Or duplicate `stormfang.tres`.)
2. Set `id` (same as the file name), `display_name`, `description`, `slot`,
   `icon_color`, and the stats. Weapons also need `hero_id` (whose weapon
   it is), and can set `blade_tint`, `element` and `element_color`.
3. Put it in the world: drag `scenes/items/item_pickup.tscn` into a level and
   set `item_id` (add it to the `cinder_item` group in Cinder Ward), or set
   an enemy's `drop_item`.

Every file in `data/items/` is loaded automatically, nothing to register.

Test: pick it up, open the menu (Esc / Start), equip it.

## Add a crafting material, or hide some

1. Duplicate a file in `data/materials/` and fill in `id` (same as the file
   name), the name, the description and where it comes from.
2. **An enemy drops it:** open the enemy's scene and set **Salvage** to the id
   and **Salvage Chance** to how often. An enemy with an Aegis drops Aegis Glass
   if you leave it empty.
3. **It's hidden in a ward:** place `scenes/items/item_pickup.tscn`, set
   **Item Id** and **Amount**, and give it a **Mark Id** nothing else uses, such
   as `cache_cinder_rooftop`. Without the mark it comes back every visit.

Test: `inventory_test`.

## Add a healing item

1. In the FileSystem dock, right-click `data/consumables/` > **Create New > Resource**, pick `ConsumableData`, save it (say `smoke_bomb.tres`).
2. Fill in the Inspector: `id` (same as the file name), `display_name`, `heal_amount` and/or `heal_fraction`, `price` for the shop, and `drop_weight` (0 = never drops, 0.1 = 10% per defeated enemy).
3. That's it: `Party` loads every file in that folder. Tick `revives` for an item that brings back a fallen hero instead.

Test: run `party_test`, then in the test room press **C** to use the quick-use item and **V** to cycle.

## Add an input action

Every action needs **both a keyboard key and a controller binding**. That's a
project rule ([conventions.md](conventions.md#controller-first)).

1. **Project → Project Settings → Input Map**: add the action, then add a
   key and a joypad button or axis to it. Keep deadzone at 0.3.
2. Read it through the hero's input object, not `Input` directly:
   `input.just_pressed(&"my_action")` or `input.is_held(&"my_action")`.
   That way tests and co-op can drive it.
3. Add it to the controls table in [prototype.md](../prototype.md#controls)
   with both bindings.
4. If the player should be able to change it, add it to `ACTIONS` and `NAMES` in
   `scripts/core/button_map.gd`. It then shows on the Controls screen by itself.
   Check that no other action has the same button: `controls_test` does that.

For menus, use the built-in `ui_accept`, `ui_cancel` and `ui_up` / `ui_down` /
`ui_left` / `ui_right`, which already cover keyboard and pad. If a screen
shows a button from the game itself, ask `ButtonMap.glyph()` or `ButtonMap.word()` for it
([controls.md](controls.md)), because the player may have changed it.

## Change the level

Stages are edited visually in Godot's 2D editor. Every floor, ledge, wall,
checkpoint, zone and the camera bounds are nodes in
`scenes/levels/cinder_ward.tscn` that you drag and resize; the **Stage Tools**
plugin (`addons/stage_tools/`) adds resize handles and labels.
**[stage-editing.md](stage-editing.md) walks through it step by step.** The short version:

1. Open `scenes/levels/cinder_ward.tscn`, click **2D**.
2. Move or resize blocks under `Level` (orange handles, snaps to 4 px),
   **Ctrl+D** to duplicate one. Tick **One Way** for platforms you can jump
   up through.
3. Checkpoints, zone titles, rain and lighting are under `Stage/`.
   Enemies and items are under `Enemies` and `Items`.
4. Save (**Ctrl+S**). Godot writes `levels/cinder_ward/layout.json` from the
   scene for you. Don't edit that file by hand any more; the Blender build
   reads it.
5. Rebuild the 3D background so it matches: **Project → Tools → Rebuild stage
   3D set (Blender)**, or from a terminal
   `blender --background --python tools/blender/build_cinder_ward.py`
   ([art-pipeline.md](art-pipeline.md#the-3d-set-blender)).

Keep jumps reachable: a full jump rises about 72 px and carries about 80 px
sideways when landing 55 px higher.

Test: `tests/cinder_ward_test.tscn` checks every jump on the route. If you
added a jump the route needs, add it to the test's list.

## Start a new level

Follow "Making a new stage" in [stage-editing.md](stage-editing.md#making-a-new-stage):
duplicate the scene, point the level root's `layout_path` at a new
`levels/<ward>/layout.json`, and copy the Blender build script for a 3D
background.

## Add a test

See [testing.md](testing.md#writing-a-test).
