# Conventions

The rules the project sticks to. Most come from decisions already made about
the game's look and feel; the rest keep the code easy to come back to.

## Look

- **Native resolution is 640 x 360.** The window opens at 1280 x 720 and only
  ever scales by whole numbers (`stretch/mode = canvas_items`,
  `scale_mode = integer`), so every pixel stays square. Lay out UI in
  640 x 360 coordinates.
- **Nearest filtering everywhere** (the project default), except the finer
  character sheets, which `SpriteSheet` smooths itself. Don't switch a texture
  to linear filtering by hand.
- **Draw art at the size it's shown.** Heroes are 72 game px tall, packed with
  3 picture pixels per game pixel ([density](art-pipeline.md)). Tile-set pieces
  in 2D are drawn at 2x (one art pixel = 2 game pixels). Don't scale sprites
  in the editor to make them fit.
- **32-bit / PS1 era.** 3D is low poly with vertex colour or small nearest
  textures, through the PS1 shaders. Backgrounds and buildings are 3D;
  foreground detail and characters are 2D sprites.
- **GL Compatibility renderer**, so it runs on older PCs and integrated graphics.
  Check new shaders and effects work in it.
- **Words stay inside their box.** For a name or number in a painted plate, pick the
  font size with `UiKit.fit_size()`. `text_fit_test` measures the game's words; if it
  fails after you add an item or a quest, shorten the words.

## Controller first

- **Every action has a keyboard key and a gamepad binding.** No exceptions,
  including debug-ish ones you expect players to use (only F1 hitboxes is
  keyboard-only).
- Gameplay reads input through the hero's `HeroInput`
  (`input.just_pressed(&"jump")`), never `Input` directly, so tests and future
  co-op can drive heroes.
- Menus use `ui_*` and `menu_*` actions, which players can't change, and must work with d-pad, stick and A/B.
- Where a screen shows button prompts, switch between key and pad labels on
  the last device used (see `using_pad` in `title_screen.gd`).
- Never write a game button's name into a prompt: ask `ButtonMap` ([controls.md](controls.md)).
- Update the controls table in [prototype.md](../prototype.md#controls)
  whenever bindings change.

## Data over code

- Numbers that tune the game go in resources (`HeroData`, `AttackData`,
  `EquipmentData`) or `@export` vars, so they can be changed in the inspector.
  A new move or item should never need a code change.
- Level geometry is edited as nodes in the stage scene; Godot writes
  `layout.json` from it on save for Blender. Don't edit `layout.json` by hand.
- New content directories that are scanned automatically (like
  `data/items/`) are preferred over lists in code.

## GDScript style

Match what's there:

- Tabs for indentation. Static typing everywhere: `var speed := 150.0`,
  `func take_hit(hit: HitInfo) -> bool:`.
- `class_name` on scripts other scripts refer to (`HeroController`,
  `AttackData`, `Trooper`).
- `##` doc comments at the top of each script and above public functions
  and exported vars. They show up in Godot's help and as inspector tooltips.
  Plain `#` comments say *why*, not what.
- `snake_case` for functions and variables, `_leading_underscore` for private
  ones, `UPPER_CASE` for constants, `PascalCase` for classes and node names.
- `StringName` literals for ids, actions and animation names: `&"light"`.
- Signals for "something happened" (`died`, `defeated`, `lead_changed`);
  direct calls for "do this".
- Groups for finding things: `hero`, `game_camera`, `cinder_enemy`, `cinder_item`.
- Keep the shared hero scene shared: per-hero differences go in `HeroData`,
  not in branches on `hero.id`.

## Story and spoilers

Anything players can read (item descriptions, zone names, lore text, NPC
lines) follows the story canon in the Story bible. Season 1 text must not hint
at the later-season twists. When unsure, keep it vague.

## Files and git

- **Commit**: everything under `scenes/`, `scripts/`, `data/`, `assets/`,
  `levels/`, `shaders/`, `tests/`, `tools/`, `art_source/`, `docs/`, plus
  `project.godot`, `.import` files next to assets, and `.uid` files next to
  scripts (Godot 4.4+ uses them to keep references working when files move).
- **Don't commit**: `.godot/` (cache), `export/`, `export_presets.cfg`,
  `*.blend1` backups. `.gitignore` handles these.
- **The repository is public.** Keep the raw Lodestone hero sheets and
  anything else private out of it. Licensing of AI-generated art and music
  needs to be settled before any release.
- Binary files (`.png`, `.glb`, `.blend`, ...) are marked binary in
  `.gitattributes`; line endings are normalised to LF.
- Move or rename files **inside the Godot editor** (FileSystem dock), so it
  updates the references in scenes and resources. Moving them in a file
  manager breaks paths.
- Branch for anything you might want to throw away; merge to `main` through a
  pull request so CI runs. Branches named `claude/...` are from Claude
  sessions; leave them alone unless you're picking that work up.

## Godot version

The project is tagged **4.5** (`config/features` in `project.godot`) and CI
runs **4.5.1**. Newer 4.x editors open it fine, with one catch: Godot 4.7
rewrites `.glb.import` files (and sometimes other `.import` files) with extra
lines when it opens the project. If `git status` shows a pile of changed
`.import` files you didn't touch, that's why. Either:

- don't commit them (`git restore '*.import'`), or
- move the whole project to 4.7 on purpose: commit the `.import` changes,
  bump `GODOT_VERSION` in `.github/workflows/smoke-test.yml`, and let Godot
  update `config/features`. Do it in one commit and check CI passes.

## CI

`.github/workflows/smoke-test.yml` runs on every pull request and every push to
`main`: it imports the project in headless Godot and runs every test in
`tests/`. A red cross on a PR means a test printed `FAIL` (open the run's log
and search for it) or Godot crashed. When you add a test scene, add a step for
it there.
