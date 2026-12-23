# Godot basics, using this project

This page teaches the handful of Godot ideas you need to read and change
Beacon Heroes. Every idea comes with a real example from this repo, so you can
open the file and see it. You don't need to read Godot's whole manual first;
read this, try [your first change](first-change.md), and look things up as
they come up.

Words in **bold** are in the [glossary](glossary.md).

## 1. The editor in two minutes

Open the project (`project.godot`). The editor has five areas you'll use all
the time:

| Area | Where | What it's for |
|---|---|---|
| **FileSystem** dock | bottom left | Every file in the project. Double-click to open. Right-click to duplicate, rename, make new things. |
| **Scene** dock | top left | The tree of **nodes** in the scene you have open. |
| **Viewport** | middle | The scene, drawn. Tabs at the top switch between 2D, 3D and Script. |
| **Inspector** | right | The settings of whatever you selected: a node, or a resource file. This is where most tuning happens. |
| **Output** panel | bottom | Messages from the game, including your `print()`s and any errors. |

Three keys to remember: **F5** plays the game from the title screen, **F6**
plays only the scene you have open, **F8** stops it.

## 2. Nodes: the building blocks

Everything in a Godot game is a **node**. A node is one small thing that does
one job: draw a sprite, be a collision box, play a sound, follow the player
with a camera. Godot has hundreds of node types; you build something by
putting several together in a tree.

Open `scenes/heroes/hero.tscn` and look at the Scene dock:

```
Hero          CharacterBody2D    a body that moves and collides
├─ Body       CollisionShape2D   the shape it collides with
├─ Visual     Node2D             a holder, flipped to face left or right
│  └─ Sprite  AnimatedSprite2D   draws the animation frames
└─ Hurtbox    Area2D             the zone where it can be hit
   └─ Shape   CollisionShape2D   that zone's shape
```

A child node moves with its parent. When `Hero` moves, everything under it
moves too. That's why the sprite and boxes stay together.

**Try it**: click `Sprite` and look at the Inspector. Every setting there is a
**property** of that node.

Godot docs: [Nodes and scenes](https://docs.godotengine.org/en/stable/getting_started/step_by_step/nodes_and_scenes.html).

## 3. Scenes: saved groups of nodes

A **scene** is a tree of nodes saved to a `.tscn` file. A scene can be put
inside another scene as one node; that's called an **instance**.

In this project:

- `hero.tscn` is one scene. `cinder_ward.tscn` contains an instance of it
  called `Hero`.
- `trooper.tscn` is one scene, and Cinder Ward has eleven instances of it.
  Change `trooper.tscn` and all eleven change. Change one instance's
  properties in the level, and only that one changes (that's how the escort
  sergeant is red with more HP).

A whole level is a scene, the title screen is a scene, and so is a pickup.

Godot docs: [Creating instances](https://docs.godotengine.org/en/stable/getting_started/step_by_step/instancing.html).

## 4. Scripts: giving nodes behaviour

A **script** is code attached to a node. Godot's own language is
**GDScript**: it looks a lot like Python, with indentation (tabs here)
instead of braces.

Open `scripts/world/test_room.gd`. It's short, and shows most of what you'll
see everywhere else:

```gdscript
extends Node2D                       # this script goes on a Node2D

@onready var hero: HeroController = $Hero     # grab the child node called "Hero"
@onready var spawn: Marker2D = $Spawn

func _ready() -> void:               # Godot calls this once, when the scene starts
	hero.global_position = spawn.global_position
	hero.died.connect(_on_hero_died)  # when the hero dies, call _on_hero_died

func _on_hero_died() -> void:
	await get_tree().create_timer(1.5).timeout   # wait 1.5 seconds
	hero.respawn(spawn.global_position)
```

The parts:

- `extends Node2D`: which node type this script builds on.
- `var name := value`: a variable. `: HeroController` says what type it holds.
  The project always writes types; Godot then catches mistakes before you run.
- `$Hero`: shorthand for "my child node named Hero".
- `@onready`: fill this variable in once the scene is ready (children exist then).
- `func name() -> void:`: a function. `-> void` means it returns nothing.
- `#`: a comment for humans. `##` is a doc comment: Godot shows it as help.

### Functions Godot calls for you

You never call these yourself; Godot does, at the right moment:

| Function | When |
|---|---|
| `_ready()` | once, when the node enters the game |
| `_process(delta)` | every drawn frame. `delta` = seconds since the last one |
| `_physics_process(delta)` | 60 times a second, steady. Movement and combat go here |
| `_unhandled_input(event)` | when a key or button is pressed and nothing else used it |
| `_draw()` | when the node needs to draw shapes itself (`queue_redraw()` asks for it) |

The hero's whole behaviour runs from `_physics_process` in
`scripts/heroes/hero_controller.gd`.

### class_name

A script that starts with `class_name HeroController` becomes a named type you
can use anywhere: `var hero: HeroController`, `if h is HeroController`. Every
main script in this project has one.

Learn GDScript properly: the free interactive [Learn GDScript From Zero](https://gdquest.github.io/learn-gdscript/)
runs in your browser, no install. Then keep the official
[GDScript reference](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_basics.html) handy.

## 5. Exported variables: settings in the Inspector

Put `@export` in front of a variable and it shows up in the Inspector, so you
can change it without touching code. From `scripts/enemies/trooper.gd`:

```gdscript
@export var max_hp := 60
@export var walk_speed := 55.0
## Item dropped the first time this enemy is beaten (empty for none).
@export var drop_item: StringName = &""
```

Click a trooper in `cinder_ward.tscn` and those three appear in the
Inspector, with the `##` comment as a tooltip. Each trooper instance can have
its own values. This is how the project keeps tuning out of the code.

Godot docs: [GDScript exported properties](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_exports.html).

## 6. Resources: data in files

A **resource** is a bundle of data saved to a `.tres` file. A script that
`extends Resource` defines what fields it has; each `.tres` file fills them in.

This project uses resources for nearly all game data:

- `scripts/heroes/hero_data.gd` defines `HeroData`. `data/heroes/renji.tres`
  is Renji's copy, with his speed, jump height and every move.
- `scripts/items/equipment_data.gd` defines `EquipmentData`. Each file in
  `data/items/` is one item.

Double-click `data/items/stormfang.tres`: the Inspector shows the item's
fields. Change `attack` from 4 to 40, play, pick it up, and Renji hits much
harder. No code involved.

Godot docs: [Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html).

## 7. Signals: "something happened"

A **signal** is a message a node sends out when something happens. Other nodes
**connect** to it and get a function called. The sender doesn't need to know
who's listening.

The trooper declares one (`scripts/enemies/trooper.gd`):

```gdscript
signal defeated(enemy: Trooper)
...
defeated.emit(self)        # when its HP hits 0
```

And the level listens (`scripts/world/cinder_ward.gd`), to count kills for
the mission-clear screen:

```gdscript
enemy.defeated.connect(func(_e: Node) -> void: enemies_beaten += 1)
```

Other signals worth knowing here: the hero's `died`, and `Party`'s
`lead_changed`, `hp_changed`, `item_received`, `leveled_up`. The HUD redraws
itself by listening to those, instead of checking every frame.

Godot docs: [Using signals](https://docs.godotengine.org/en/stable/getting_started/step_by_step/signals.html).

## 8. Autoloads: always-there helpers

An **autoload** is a script Godot creates when the game starts and keeps
alive the whole time, reachable by name from any script. They're listed in
**Project → Project Settings → Globals → Autoload**. This project has six:

- `Party`: the crew, HP, XP, inventory, gear. `Party.gain_xp(25)` from anywhere.
- `Saves`: saving and loading. See [saving.md](saving.md).
- `GameFeel`: hit-stop, screen shake, sparks. `GameFeel.shake(2.0)`.
- `Settings`: volume and fullscreen.
- `Sfx`: sound effects. `Sfx.play(&"jump")`. See [sound-effects.md](sound-effects.md).
- `Music`: the music. See [music.md](music.md).

Use them for things the whole game shares. Most things shouldn't be one.

Godot docs: [Singletons (Autoload)](https://docs.godotengine.org/en/stable/tutorials/scripting/singletons_autoload.html).

## 9. Groups: finding nodes by tag

A **group** is a tag on a node (Node dock → Groups). Code can then find
every node with that tag: `get_tree().get_nodes_in_group(&"hero")`. Enemies
find the player this way, and the level counts enemies in `cinder_enemy`.

## 10. Physics in 2D

- `CharacterBody2D` (the hero, troopers): a body your code moves. You set
  `velocity` and call `move_and_slide()`; Godot slides it along floors and
  stops it at walls. `is_on_floor()` tells you if it's standing.
- `StaticBody2D` (`SolidBlock`, the floors and walls): never moves, things
  bump into it.
- `Area2D` (hurtboxes, pickups, the relay): doesn't block anything, just
  notices overlaps.
- **Collision layers and masks**: a layer is what something *is*, a mask is
  what it *looks for*. The hero's body is on layer 2 and its mask includes
  layer 1 (world), so it stands on floors. The full table is in
  [architecture.md](architecture.md#collision-layers).

In 2D, **y grows downward**: up is negative. A jump sets `velocity.y` to
something negative; gravity adds to it each frame until it's falling.

Godot docs: [Using CharacterBody2D](https://docs.godotengine.org/en/stable/tutorials/physics/using_character_body_2d.html),
[Physics introduction](https://docs.godotengine.org/en/stable/tutorials/physics/physics_introduction.html).

## 11. Input actions

Rather than checking "is the J key down", the game checks **actions** like
`attack_light`. Each action is bound to keys and controller buttons in
**Project → Project Settings → Input Map**. Add a binding there and every
script that uses the action picks it up.

Godot docs: [Input examples](https://docs.godotengine.org/en/stable/tutorials/inputs/input_examples.html).

## 12. Finding out what's going on

- `print("hp is ", hp)` writes to the Output panel. The fastest debugging
  tool there is.
- Click left of a line number in the script editor for a red dot (a
  **breakpoint**). The game pauses there and the **Debugger** panel shows every
  variable's value. F10 steps to the next line, F12 continues.
- While the game runs, the Scene dock's **Remote** tab shows the live tree;
  click a node to see its current values in the Inspector.
- Errors appear in red in the Debugger's Errors tab, with the file and line.
  Click them to jump there.
- In this game, **F1** draws hitboxes and collision.
- Ctrl+click (Cmd on Mac) any name in a script to jump to where it's defined.
  Search **Help** (F1 in the script editor) for any class, including this
  project's own (`HeroController`, `Party`, ...), to read their `##` docs.

Godot docs: [Overview of debugging tools](https://docs.godotengine.org/en/stable/tutorials/scripting/debug/overview_of_debugging_tools.html).

## Where to go next

1. Do [your first change](first-change.md): four small edits, from tuning a
   number to writing a few lines of code.
2. Read [architecture.md](architecture.md) for how the game's parts fit together.
3. Use [how-to.md](how-to.md) when you want to add something specific.

For a deeper grounding, Godot's own [Step by step](https://docs.godotengine.org/en/stable/getting_started/step_by_step/index.html)
series and [Your first 2D game](https://docs.godotengine.org/en/stable/getting_started/first_2d_game/index.html)
tutorial are short and good. Doing the 2D game in a separate scratch project
is the best afternoon you can spend before changing this one. More links are
in the [glossary](glossary.md#learning-resources).
