# Saving

The game saves by itself into one of three slots. This page explains what is
kept, what you have to do when you add something new (usually nothing), and how
to keep old saves working when you release an update.

## What the player sees

- **New Game** starts in slot 1. If there are saves already, you pick a slot,
  and the game asks before it replaces one.
- **Continue** shows the slots, starting on the newest.
- A small turning beacon in the bottom right corner means it just saved. That
  happens at every checkpoint, when you find something, when a quest starts or
  ends, when the boss or a mission is beaten, when you rest or shop in the
  bunker, and when you close the window.
- The **terminal in the bunker** saves when you ask it to.
- **Pause > Back to the bunker** is there in a ward whose chapter is finished.
- **Pause > Save and quit** goes back to the title screen.
- Continue puts you at the last checkpoint, healed, with everything you had.
  Ordinary enemies are back; a beaten boss stays beaten. If the mission was
  already cleared, you start in the bunker.

If you run a stage on its own with **F6**, no slot is open, so nothing is
saved. Use **F5** (the title screen) to try saving.

## I added something. Is it saved?

| You added | What to do |
|---|---|
| An item, material, lore entry, quest, collectable, healing item or mission in `data/` | Nothing. Pick an id you won't want to change |
| A lamp, switch, fight or place with a **Mark Id** | Nothing. Marks are saved |
| A stage whose root uses `cinder_ward.gd` (or extends it) | Give it a mission in `data/missions/`. Checkpoints, side areas and the boss are then saved |
| A checkpoint or a door to a side area | Give the node a name you'll keep. The save remembers the name, not the spot, so moving it is fine |
| Something in a script that should be remembered | Leave a mark: `Party.mark(&"dock19_crane_down")`, and ask later with `Party.has_mark(&"dock19_crane_down")` |
| A new variable in `party.gd` | Add it to `save_state()` and `load_state()`, just below each other in that file. `save_test` fails until you do, or until you list it as not saved |

A variable on a node in a stage is **not** saved. It starts fresh each time the
stage loads, so use a mark for anything that has to last.

To save right after something of your own, call `Saves.request()`. It waits a
moment and does nothing if no slot is open, so it's always safe to call.

## Keeping old saves working

A save holds only names (ids) and numbers. It says you own `stormfang`, not how
strong it is. So you can change an item's stats, a quest's text or a level's
layout, and add as much as you like, without touching saves.

Three rules, once people are playing:

1. **Don't change an id.** If you must, tell the game in
   `scripts/core/saves.gd`, and never remove the line:
   ```gdscript
   const RENAMED: Dictionary[StringName, StringName] = {
       &"stormfang": &"storm_fang",
   }
   ```
   Old saves are corrected as they load. It works for items, quests, lore,
   marks, missions and heroes. Don't use an old id again for something else.
2. **Don't rename checkpoints.** A save made at one that's gone starts at the
   beginning of the stage. Nothing else is lost.
3. **Before each release, keep a save of it.** This writes one with everything
   in the game to `tests/saves/`:
   ```
   godot --headless --path . res://tests/save_test.tscn -- keep 0.2.0
   ```
   Commit the file. From then on the test loads it every time, and tells you if
   an id has gone missing.

You should rarely need more. If you ever change the *shape* of the file (say,
credits become a number per hero), raise `VERSION` in `saves.gd` and add a step
to `_upgrade()` that turns the old shape into the new one.

What happens in the odd cases:

- **A save from before wards opened in order** keeps every ward it had been to,
  and all the ones before it.
- **A save from before each hero had their own gear** (version 1) puts all of it
  on the main hero. It also gets a Boss Core for each chapter already finished.
- **A save from before the Dredger waited for its contract** (version 2) that had
  cleared the sump counts the Dredger as beaten.
- **An update that adds a chapter between two others** doesn't shut any ward
  that was open.
- **An id the game doesn't know** is set aside and written back into the next
  save, so it returns if the item does.
- **A save from a newer version** isn't opened; its card says to update.
- **A damaged save** is replaced by the backup from one save earlier. If both
  are damaged, the card says so.

## Where the files are

| | |
|---|---|
| Linux | `~/.local/share/BeaconHeroes/saves/` |
| Windows | `%APPDATA%\BeaconHeroes\saves\` |
| macOS | `~/Library/Application Support/BeaconHeroes/saves/` |

Or in Godot: **Project > Open User Data Folder**. `slot_1.json` is plain text,
so you can open it and look. `slot_1.json.bak` is the save before that one.

For testing you can edit a save by hand while the game is closed: give yourself
credits, or change `checkpoint` to start further on. Copy the file first.

The folder name is set in **Project Settings > Application > Config > Custom
User Dir Name**. Don't change it after release, or everyone's saves seem to
vanish.

## How it works

| File | What it does |
|---|---|
| `scripts/core/saves.gd` | The `Saves` autoload: slots, writing, reading, old versions |
| `scripts/heroes/party.gd` | `save_state()` and `load_state()`: everything the party has |
| `scripts/world/cinder_ward.gd` | `save_place()` and `_resume()`: where you are in a stage |
| `scripts/ui/title_screen.gd` | The slot screen |
| `scripts/ui/save_light.gd` | The beacon in the corner |
| `tests/save_test.gd` | Checks all of it |

1. Something calls `Saves.request()`. `Party`'s signals (`marked`,
   `item_received`, ...) are already connected to it.
2. `Saves` asks the party for its state, and whoever is in the group
   `save_place` (the stage or the bunker) where the player is.
3. It writes that to `slot_1.json.tmp`, and swaps the files only when that
   worked. A crash halfway can't cost you the save you had.
4. Continue does the reverse: `Party.load_state()`, open the scene, and the
   stage calls `Saves.take_place()` to learn where to put the hero.
