# Glossary

Words you'll meet in the code, the docs and Godot itself, in plain English.
Godot terms first, then this project's own, then git. Links to learning
resources are at the bottom.

## Godot

**Anchor (sprite)**: the point in each sprite cell that sits on the
character's position, here the feet. Not the same as UI anchors.

**AnimatedSprite2D**: a node that plays frame-by-frame animations from a
`SpriteFrames` set. Every character's `Sprite` node is one.

**Area2D**: a 2D zone that notices when things enter or overlap it but doesn't
block them. Used for hurtboxes, pickups and the relay.

**Autoload**: a script Godot starts with the game and keeps running, callable
by name from anywhere. Here: `Party`, `Saves`, `GameFeel`, `Settings`.

**await**: pause this function until something happens (a timer, a signal,
the next frame), then carry on.

**Breakpoint**: a red dot you put on a line of code; the game pauses there so
you can inspect values.

**CanvasLayer**: draws its children on a separate layer, unaffected by the
camera. Used for the HUD and rain.

**CharacterBody2D**: a 2D body your code moves by setting `velocity` and
calling `move_and_slide()`. Heroes and enemies.

**class_name**: a line at the top of a script that turns it into a named type
other scripts can use (`HeroController`, `Trooper`).

**Collision layer / mask**: a node's layer is what it *is*; its mask is what
it *collides with or looks for*. See [the table](architecture.md#collision-layers).

**CollisionShape2D**: the shape (rectangle, circle...) of a body or area.

**Constant (`const`)**: a value in code that never changes while the game runs.

**delta**: the seconds since the last frame, passed to `_process` and
`_physics_process`. Multiply speeds by it so movement is the same at any
frame rate.

**Export (`@export`)**: marks a variable to show in the Inspector so it can be
set without code.

**`.gdignore`**: an empty file that tells Godot to skip a folder
(`art_source/`, `tools/`).

**GDScript**: Godot's own programming language. Python-like, indented with tabs here.

**GL Compatibility**: the simplest of Godot's renderers, which runs on older
and weaker PCs. This project uses it.

**Group**: a tag you give nodes so code can find all of them, e.g. `hero`.

**Headless**: running Godot with no window. Used by the tests and CI.

**Import / `.import` file**: when you add an image, model or sound, Godot
converts it for the game and keeps its settings in a `.import` file next to
it. Commit those.

**Inspector**: the right-hand panel that shows and edits the properties of
whatever is selected.

**Input action / Input Map**: named player actions (`jump`, `attack_light`)
bound to keys and controller buttons in Project Settings.

**Instance**: a copy of a scene placed inside another scene. Change the
original and every instance follows.

**Node**: the basic building block. Each does one job; you combine them in a tree.

**Node2D / Node3D**: the base for anything with a position in 2D or 3D space.

**`@onready`**: fill in this variable when the node is ready (once its
children exist). Usually paired with `$ChildName`.

**`_physics_process(delta)`**: called 60 times a second at a steady rate. All
movement and combat logic runs here.

**`_process(delta)`**: called once per drawn frame. For visuals and timers.

**Property**: a setting on a node or resource, like `position` or `max_hp`.

**`_ready()`**: called once when a node enters the game. Setup goes here.

**Resource / `.tres`**: a saved bundle of data (not a node). Hero stats, moves
and items are resources.

**`res://`**: the path to the project folder, from inside Godot.
`res://data/heroes/renji.tres` is `data/heroes/renji.tres` in the repo.

**Scene / `.tscn`**: a tree of nodes saved to a file. Levels, the hero, a
pickup and the title screen are all scenes.

**Shader / `.gdshader`**: a small program that runs on the graphics card to
decide how things look. The PS1 wobble and the hit flash are shaders.

**Signal**: a message a node sends when something happens (`died`,
`defeated`). Other code **connects** a function to it, and that function runs
each time it's sent (**emitted**).

**StaticBody2D**: a 2D body that never moves. Floors and walls.

**StringName (`&"jump"`)**: a text value Godot compares very quickly. Used for
ids, action names and animation names.

**SubViewport**: renders a separate scene into a texture. Not used yet, but
mentioned for future 3D tricks.

**Typed variable**: a variable that says what it holds (`var hp: int`, or
`var hp := 100`, which works it out). Godot catches more mistakes this way.

**`user://`**: a folder for save data and settings, outside the project.
Settings are saved to `user://settings.cfg`.

**Viewport**: what the game draws into. The game's viewport is 640 x 360,
scaled up to the window.

**WorldEnvironment**: holds fog, glow, ambient light and sky for a 3D scene.

## This project

**Active frames**: the animation frames (counted from 0) when an attack's
hitbox can hit. `active_start` to `active_end` on an `AttackData`.

**Art zone**: a stretch of the level that gets detailed 3D and a 2D
foreground style (a `StageArtZone` node under `Stage/ArtZones`).

**`anims.json`**: the file next to a sprite sheet listing its cell size,
anchor and animations.

**AttackData**: a resource describing one attack: animation, timing,
hitbox, damage, knockback and what it chains into.

**Bench**: the heroes in the party who aren't the one on screen. They get 75%
of XP.

**Cancel frame**: the frame from which a buffered follow-up attack can
interrupt the current one. How combos flow.

**Coyote time**: a short grace period after running off a ledge when jumping
still works. Makes platforming feel fair.

**Ember meter**: the super meter under the health bar. Hits and parries fill
it; full lets the super (Ashfall) come out.

**EquipmentData / EquipStats**: an item resource / all of a hero's gear and
level bonuses added up.

**GameFeel**: the autoload for hit-stop, screen shake, sparks and damage numbers.

**HeroController**: the script on the hero scene that runs movement, attacks
and the state machine for every hero.

**HeroData**: a resource with everything that makes one hero different:
stats, sprite sheet, abilities and moveset.

**HeroInput / LocalInput / ScriptedInput**: where a hero's commands come
from: the base type, the player's keyboard and pad, and code (for tests).

**HitInfo**: what a landed hit carries to its target: damage, knockback,
stun, launch.

**Hit-stop**: freezing the action for a few hundredths of a second when a hit
lands, so it feels heavy.

**Hitbox / hurtbox**: the zone an attack hits with / the zone a character
can be hit in.

**Jump buffer**: pressing jump just before landing still jumps when you land.

**Launch / knockdown**: an attack that sends the target flying / the state of
being on the ground after it.

**`layout.json`**: a file listing every floor, wall and ledge of a level.
Godot writes it from the stage scene when you save; Blender builds the 3D set
from it. Don't edit it by hand.

**Lead / main**: the hero on screen now / the hero the player picked as
their favourite (Renji by default).

**Party**: the autoload holding the crew, HP, XP, levels, inventory and gear.

**PS1 look / Ps1Set**: the 32-bit style: low-poly 3D, wobbly snapped vertices,
nearest-pixel textures / the script that applies it to imported 3D sets.

**Sfx**: the autoload that plays sound effects by name, like `Sfx.play(&"jump")`.
See [sound-effects.md](sound-effects.md).

**SolidBlock**: a rectangle of level collision you place and resize in the
stage scene. Drawn in the editor, invisible in game.

**Stage Tools**: the project's editor plugin (`addons/stage_tools/`) that adds
resize handles to stage nodes and writes `layout.json` on save.

**State machine**: code that is always in exactly one state (`MOVE`,
`ATTACK`, `HURT`...) and has rules for moving between them. Heroes and
enemies both work this way.

**Trooper**: the Archon Syndicate soldier, the only enemy script so far.

## Git and GitHub

**Branch**: a separate line of work. Make one per change; merge it into
`main` when it's done.

**CI**: Continuous Integration. GitHub runs the tests on every pull request
and shows a green tick or red cross.

**Clone / pull / push**: copy the repo to your computer / fetch others'
changes / send your commits up to GitHub.

**Commit**: a saved snapshot of your changes with a message saying what and why.

**`main`**: the main branch. What's on it should always run.

**Merge conflict**: when two branches changed the same lines. Git asks you to
pick. Ask for help the first time.

**Pull request (PR)**: a request to merge a branch into `main`, where you can
see the changes and the test results first.

**Repository (repo)**: the project folder with its full history.

## Learning resources

Godot (official, free):

- [Step by step](https://docs.godotengine.org/en/stable/getting_started/step_by_step/index.html):
  nodes, scenes, scripting, signals. Short; read it first.
- [Your first 2D game](https://docs.godotengine.org/en/stable/getting_started/first_2d_game/index.html):
  build a tiny game from scratch in a separate project. The single best
  exercise before changing this one.
- [GDScript reference](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html)
  and [style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html).
- [Using CharacterBody2D](https://docs.godotengine.org/en/stable/tutorials/physics/using_character_body_2d.html):
  how the hero and enemies move.
- [Debugging tools](https://docs.godotengine.org/en/stable/tutorials/scripting/debug/overview_of_debugging_tools.html).
- In the editor, **Help → Search Help** finds any class, including this
  project's own, with their `##` doc comments.

Learning to code:

- [Learn GDScript From Zero](https://gdquest.github.io/learn-gdscript/) by
  GDQuest: free, interactive, in the browser. For if you've never programmed.
  Source and downloads: [GitHub](https://github.com/GDQuest/learn-gdscript),
  [itch.io](https://gdquest.itch.io/learn-godot-gdscript).

Git:

- [Pro Git](https://git-scm.com/book/en/v2), free online. Chapters 1 to 3
  cover everything you need day to day.
- The cheat sheet: `git status`, `git diff`, `git add <file>`,
  `git commit -m "..."`, `git push`, `git pull`, `git switch -c <branch>`,
  `git restore <file>` (undo changes to a file).
