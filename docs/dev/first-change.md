# Your first change

A guided half hour. You'll make four small changes, each a bit deeper than the
last, play each one, then either keep them with git or throw them away. Nothing
here can break the project for good: git can always put things back.

If a word is new, check the [glossary](glossary.md). If an idea is new, the
[Godot basics](learn-godot.md) page explains it.

## Before you start

1. Open a terminal in the project folder and make a branch, so these
   experiments stay separate from `main`:

   ```
   cd ~/projects/bheroes
   git switch main
   git pull
   git switch -c robb/first-change
   ```

2. Open the project in Godot (`~/Applications/Godot/Godot.x86_64 -e --path ~/projects/bheroes`).
3. In the FileSystem dock, open `scenes/rooms/test_room.tscn`. This is the
   small test room. Press **F6** to play it, walk around, hit the dummy, then
   press **F8** (or close the window) to stop.

## Change 1: make Renji jump higher (no code)

Goal: learn that most tuning lives in **resources** you edit in the Inspector.

1. FileSystem → `data/heroes/renji.tres` → double-click.
2. The Inspector now shows Renji's data. Open the **Stats** group.
3. Change `jump_velocity` from `435` to `535`. (Up is negative in 2D, so the
   code uses `-jump_velocity` to go up; you just pick how strong.)
4. Save with **Ctrl+S**, then **F6** on the test room.
5. Jump. He goes much higher. Try `gravity` too: lower is floatier.

Put it back to `435` when you're done (or keep a value you like better).
Cinder Ward's jumps were designed around 435, and its test checks them.

## Change 2: make a new weapon (no code)

Goal: learn how items are data files that the game finds by itself.

1. FileSystem → `data/items/` → right-click `stormfang.tres` → **Duplicate**,
   name it `frost_edge.tres`.
2. Open it. In the Inspector, set:
   - `id`: `frost_edge` (must be unique)
   - `display_name`: `Frost Edge`
   - `description`: anything you like
   - `attack`: `8`
   - `blade_tint` and `element_color`: click the colour and pick an icy white-blue
   - `element`: `ice`
3. Save. Now put it in the room: open `test_room.tscn`, then drag
   `scenes/items/item_pickup.tscn` from the FileSystem into the 2D viewport,
   near where the hero starts.
4. With the new pickup selected, set its `item_id` to `frost_edge` in the
   Inspector. Save the scene.
5. **F6**. Walk over the pickup, press **Esc** (or Start) for the menu, equip
   Frost Edge on Renji, and hit the dummy. His blade and the hit sparks take
   the new colour, and the numbers are bigger.

You didn't register the item anywhere: `Party` loads every file in
`data/items/` when the game starts.

## Change 3: tweak a constant in code

Goal: open a script and change something that isn't exposed to the Inspector.

1. Open `scripts/heroes/hero_controller.gd` (double-click it).
2. Near the top are `const` lines: fixed values the code uses. Find:

   ```gdscript
   const EMBER_PER_HIT := 5.0
   ```

   That's how much the super meter (the bar under the health bar) fills per hit.
3. Change it to `25.0` and save.
4. **F6**, hit the dummy four times, then press **H** (or LT) for Renji's
   Ashfall super.
5. Put it back to `5.0` afterwards. It's a fun test, not a balance change.

## Change 4: write some code with a signal

Goal: connect to a **signal** and run your own function when it fires.

The trooper sends a `defeated` signal when it's beaten. Let's make the room
react to it.

1. Open `scripts/world/test_room.gd`.
2. Under the other `@onready` lines near the top, add:

   ```gdscript
   @onready var trooper: Trooper = $Trooper
   ```

   `$Trooper` finds the child node named `Trooper` in the room scene.
3. At the end of `_ready()`, add one line (indented with a tab, like the
   lines above it):

   ```gdscript
   	trooper.defeated.connect(_on_trooper_defeated)
   ```

4. At the bottom of the file, add a new function:

   ```gdscript
   func _on_trooper_defeated(enemy: Trooper) -> void:
   	print("%s was beaten!" % enemy.name)
   	GameFeel.shake(4.0, 0.5)
   ```

   `print` writes to the Output panel. `GameFeel.shake` is the project's
   screen-shake helper, an **autoload** you can call from anywhere.
5. Save, **F6**, and beat the trooper (the one that fights back). The screen
   gives a big shake, and the Output panel at the bottom says
   `Trooper was beaten!`.

If something's wrong, Godot underlines it in red as you type, and the bottom of
the script editor says what. The most common slip is mixing spaces and tabs:
this project uses tabs.

## Run the tests

The tests play the game automatically and check that nothing broke. From the
terminal:

```
~/Applications/Godot/Godot.x86_64 --headless --path . res://tests/smoke_test.tscn
```

Every line should say `ok`, and the last line `0 failure(s)`. If you left
`jump_velocity` or `EMBER_PER_HIT` changed, you may see a `FAIL`; that's the
tests doing their job. More in [testing.md](testing.md).

## Keep it or throw it away

See what you changed:

```
git status          # which files changed
git diff            # the exact lines
```

You may see `.import` files listed that you didn't touch; your newer Godot
rewrites them. Undo those with `git restore '*.import'`
([why](conventions.md#godot-version)).

**To throw everything away** and go back to `main`:

```
git restore .
git clean -n        # lists new files that would be deleted (frost_edge.tres...)
git clean -f        # deletes them
git switch main
git branch -D robb/first-change
```

**To keep it** (say, the Frost Edge weapon):

```
git add data/items/frost_edge.tres scenes/rooms/test_room.tscn
git commit -m "Add Frost Edge, a test weapon for Renji"
git push -u origin robb/first-change
```

Then open the link git prints to make a pull request on GitHub. The tests run
on it automatically; merge it when the check is green.

## What you just used

- **Resources** (`renji.tres`, `frost_edge.tres`) and the **Inspector**
- **Scenes** and **instances** (dragging a pickup into the room)
- **Scripts**, **constants** and **GDScript**
- **Signals**, `connect`, and an **autoload** (`GameFeel`)
- `print` for debugging, the headless **tests**, and **git** branches

Next: pick something from [how-to.md](how-to.md), like adding a move or tuning
the trooper, and use [architecture.md](architecture.md) when you want to know
how a part works inside.
