# Developer guide

This is the place to start if you're working on Beacon Heroes by hand. It
explains how the project is put together so you can change it without reading
every script first, and it doesn't assume you've used Godot before.

## New to Godot or to coding? Read in this order

1. **[Godot basics](learn-godot.md)**: nodes, scenes, scripts, resources,
   signals and the editor, each shown with a real example from this game.
2. **[Your first change](first-change.md)**: a guided half hour. Make Renji
   jump higher, add a weapon, tweak some code, react to a signal, run the
   tests, and keep or undo it all with git.
3. **[Glossary](glossary.md)**: every term in these docs in plain English,
   plus free courses and references to learn more.
4. Then the rest below, as you need it. Come back to the glossary whenever a
   word is unfamiliar.

You don't need to understand everything before you start. Pick something
small you want to change, find it in [how-to.md](how-to.md), and learn what
that step needs.

## All pages

| Page | What's in it |
|---|---|
| [learn-godot.md](learn-godot.md) | Godot basics, taught through this project |
| [first-change.md](first-change.md) | A step-by-step first session: four small changes, tests and git |
| [glossary.md](glossary.md) | Godot, project and git terms; learning resources |
| **This page** | Setting up, running the game, the daily loop, where everything lives |
| [architecture.md](architecture.md) | How the code fits together: scenes, autoloads, the hero state machine, combat, input, party and gear, levels, the 3D-behind-2D trick |
| [stage-editing.md](stage-editing.md) | Editing a stage visually: blocks, checkpoints, zones, decoration, the 3D rebuild |
| [props-3d.md](props-3d.md) | The 3D props: painted sheet to model to ward, and how to keep a street calm |
| [party.md](party.md) | Who goes on a mission: the two-hero rule, the "Who goes?" cards, what each hero can do, side missions for one hero |
| [hero-missions.md](hero-missions.md) | The side missions that belong to one hero, and the pieces they add |
| [hero-secrets.md](hero-secrets.md) | Places only some heroes can reach: what's where, how they open for a new hero, and how to add one |
| [cutscenes.md](cutscenes.md) | Dialogue, banter and cutscenes: how to write and stage them. How each character talks: [voices.md](../story/voices.md) |
| [tutorial.md](tutorial.md) | The lessons in Noodle Street: how they work, how to change one or add your own |
| [controls.md](controls.md) | The default buttons and why, how players change them, and how to show the right button in a prompt |
| [side-quests.md](side-quests.md) | Side quests, collectables, alleys and memory scenes: what's there and how to add your own |
| [metro.md](metro.md) | The Flooded Metro ward: its areas, quests, the Glass Choir, and Astral Sight |
| [city-centre.md](city-centre.md) | The City Centre ward: its areas, the crowd and big screens, Chiyo's quest, Director Shirane |
| [ward3.md](ward3.md) | Ward-3: its areas, the Time Scar's pieces, quests, contracts, Chrono |
| [ward-map.md](ward-map.md) | The map on Tab / Select and the minimap: what shows on them and what new places need |
| [ward-connections.md](ward-connections.md) | How the wards join up, and how to add a way from one to another |
| [hub.md](hub.md) | The bunker hub: moving things, people, shop, city map and missions, adding your art |
| [saving.md](saving.md) | What the game saves, what to do when you add something, and keeping old saves working after an update |
| [how-to.md](how-to.md) | Step-by-step recipes: add a hero, a move, an enemy, an item, an input action, change the level, add a test |
| [sound-effects.md](sound-effects.md) | Every sound effect, how to replace one with your own file, and how to add new ones |
| [combat-feel.md](combat-feel.md) | Why hits feel heavy or light, how jumps and thrown enemies are tuned, and which number to turn |
| [boss-fights.md](boss-fights.md) | How a boss fight works, making one harder or kinder, entrances timed to the song, the build-up |
| [music.md](music.md) | Adding your music: the track list, loops and intros, giving a zone or boss its track |
| [art-pipeline.md](art-pipeline.md) | Getting art into the game: hero sheets, the tile set, the Blender set, title art, music and sounds |
| [conventions.md](conventions.md) | The rules the project sticks to: resolution and pixels, controller support, code style, git and CI |
| [testing.md](testing.md) | The headless tests, what each covers, and how to write a new one |

Older pages that go deeper on one feature: [prototype.md](../prototype.md)
(heroes, combat, gear, levelling), [cinder_ward_blockout.md](../cinder_ward_blockout.md)
(the level and its 3D set), [title_screen.md](../title_screen.md), and the
game design side in [design/systems.md](../design/systems.md).

## Set up

You need:

- **Godot 4.5 or newer**, standard build (not .NET). The project is tagged
  4.5 and CI runs 4.5.1. Newer 4.x versions open it fine. See
  [conventions](conventions.md#godot-version) for the one catch.
- **Git.**
- **Python 3.10+** with `pip install pillow numpy scipy`, only if you
  re-run the art scripts in `tools/`.
- **Blender 4.2+** (or `pip install bpy` in a Python 3.11 venv), only if you
  rebuild the Cinder Ward 3D set.

```
git clone https://github.com/daigonstar/bheroes.git
cd bheroes
```

Open Godot, choose **Import**, pick `project.godot` at the repo root. The first
import takes a minute while Godot builds its `.godot/` cache (never commit that
folder; it's in `.gitignore`).

On your laptop the repo is already at `~/projects/bheroes` and Godot is at
`~/Applications/Godot/Godot.x86_64`, so from a terminal:

```
~/Applications/Godot/Godot.x86_64 --path ~/projects/bheroes        # play
~/Applications/Godot/Godot.x86_64 -e --path ~/projects/bheroes     # open the editor
```

## Run it

- **F5** runs the main scene: the title screen, then New Game loads Cinder Ward.
- **F6** runs whatever scene is open. Useful ones:
  - `scenes/levels/cinder_ward.tscn`: the level, skipping the title.
  - `scenes/rooms/test_room.tscn`: a small room with a training dummy and one
    trooper. The fastest place to try a new move.
- In game: **F1** shows hitboxes and collision, **F2** resets, **Esc / P** opens the equip menu.

Full control list: [prototype.md](../prototype.md#controls).

## The daily loop

1. `git pull` on `main`, then make a branch for what you're doing:
   `git switch -c robb/flame-dash-gates`.
2. Make the change in the editor or in a text editor. Godot reloads scripts
   when you switch back to it.
3. Play it (F5 / F6). Press F1 if something about hits or collision looks off.
4. Run the tests (one command, see [testing.md](testing.md)).
5. Commit, push, and open a pull request. GitHub runs the same tests on it.
   Merge when it's green.

You can also commit straight to `main` if you prefer; CI runs on pushes to
`main` too. Branches just make it easy to throw an experiment away.

## Where things live

```
project.godot             settings, input map, autoloads, main scene
scenes/                   .tscn files: what's in the game
  heroes/hero.tscn          the one hero scene every hero uses
  enemies/trooper.tscn      the trooper (and the escort sergeant, tinted)
  items/item_pickup.tscn    an item lying in the world
  levels/cinder_ward.tscn   the Cinder Ward level
  rooms/test_room.tscn      the small test room
  ui/                       title screen, HUD
scripts/                  GDScript, by area
  heroes/                   HeroController, HeroData, Party, input sources
  enemies/                  Trooper
  combat/                   AttackData, HitInfo, Hurtbox, Combat
  items/                    EquipmentData, EquipStats, ItemPickup
  world/                    the level, camera, PS1 set materials, 2D foreground
  ui/                       title screen, HUD, equip menu, damage numbers
  core/                     SpriteSheet loader, GameFeel, Settings
data/                     .tres resources: the game's numbers
  heroes/                   one HeroData per hero, with its moveset inside
  enemies/                  enemy attacks
  items/                    one EquipmentData per item (auto-loaded)
levels/cinder_ward/layout.json   the level's shapes, written by Godot on save, read by Blender
addons/stage_tools/       editor plugin for visual stage editing
assets/                   what the game loads at runtime: sheets, tiles, textures, .glb, fonts
art_source/               source art and the .blend; Godot ignores this folder
shaders/                  PS1 look, hit flash, beacon beam
tests/                    headless tests, run by CI
tools/                    Python art scripts, the Blender build script, Godot capture scripts
docs/                     these docs, design notes, screenshots
references/               old Lodestone Beacon art, for reference only
```

A few things in `docs/` are leftovers from importing the Lodestone references
(the loose `.png` screenshots, `docs/docs/repo-map.md`,
`web.rs.reference-music-serving`). They don't describe this game and are safe
to ignore.

## What's still moving

The prototype is young and some areas are expected to change. Check `git log`
and the open pull requests before building on these:

- **Hero switching.** A fix for a lock-up when switching back to Renji is
  waiting in a pull request (it changes `hero_controller.gd` and adds
  `tests/switch_test`). Pull `main` once it lands.
- **Enemies and the first boss.** There is one enemy script today
  (`trooper.gd`); the escort sergeant is a tinted trooper. New enemy types and
  the Archon Escort boss are being worked on, and are likely to bring a shared
  enemy base class. Until then, [how-to](how-to.md#add-an-enemy) explains the
  current way.
- **Stage editing** moved from hand-edited `layout.json` to dragging nodes
  in the Godot editor (Stage Tools plugin, [stage-editing.md](stage-editing.md)).
  That arrives in its own pull request; until it's merged, `stage-editing.md`
  won't exist on `main` and levels still use the old JSON workflow
  described in [cinder_ward_blockout.md](../cinder_ward_blockout.md#change-the-level).
- **Physics engine.** Jolt was approved but isn't switched on in
  `project.godot` yet. Godot's Jolt only covers 3D physics; the gameplay is all
  2D, so expect little to change for you.
- **Sprite sheets for the other heroes** will be rebuilt with the expanded
  moveset. The sheet format ([art-pipeline](art-pipeline.md)) is stable.
