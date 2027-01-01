# The story editor

A desktop app for writing dialogue, directing cutscenes, editing the Story bible and finding
story mistakes. It reads and writes the game's real files, so there is nothing to export: save in
the app, and Godot has it.

![A cutscene open in the editor: the stage, the timeline and the list of steps](story-editor.png)

It's written in Rust, in `tools/story_editor/`. Everything it makes is the same as what
[cutscenes.md](cutscenes.md) describes, so you can always do the same thing by hand in Godot.

## Start it

- **The ready-made one (Linux, 64-bit):** put the file `beacon-story-editor` anywhere, make it runnable
  (right-click it, Properties, "Allow running as a program"; or `chmod +x beacon-story-editor`), and open it.
  GitHub also builds one for every change: on a pull request, open **Checks**, **Story editor**, and look
  under **Artifacts**.
- **From the code:** [install Rust](https://rustup.rs), then in the repo:

  ```
  cargo run --release --manifest-path tools/story_editor/Cargo.toml
  ```

  The first time takes a few minutes.

It looks for the game in `~/projects/bheroes` and for Godot in `~/Applications/Godot`. If yours are
elsewhere, tell it in **Settings**. There's also a button there that adds it to the applications menu.

If it doesn't open, start it from a terminal to see why. On X11 it needs the system package
`libxkbcommon-x11` (`libxkbcommon-x11-0` on Ubuntu and Debian).

## Scenes and dialogue

On the left is everything anybody says, by ward. The small pictures under the search box show only one
kind: cutscenes, banter, people, quests, notes, or names and signs. Search looks at names and at every word.

A **cutscene** has three parts:

| Part | What it's for |
|---|---|
| The stage | What the player sees at this moment. Drag people about. |
| The timeline | When things happen. Click to go to a moment. |
| The steps, on the right | Every line and direction in order. Click one to change it. |

### Moving people

Drag somebody on the stage. The two buttons under it say what that does:

- **sets their place** changes the step that put them there.
- **makes them move** adds a new step: a walk if you stay on the same level, a jump if you go up or
  down, a flight for those who fly.

Feet stick to a floor nearby. Hold Shift to stop that. The arrow keys move the chosen person by one
pixel, or by ten with Shift. Right-click somebody to turn them round, give them a move or a line, or
right-click an empty place to put somebody there.

**Whole stage** steps back from the camera. Drag to look around, use the wheel to zoom, and drag the
orange **camera** label to point the camera.

### Frame by frame, or step by step

| To do this | Button | Key |
|---|---|---|
| Play or stop | Play | Space |
| One frame back or on | ‹ frame, frame › | `,` and `.` |
| The step before or after | step | Page Up, Page Down |
| The scene before or after | ◀ ▶ at the top right | |

In the timeline, drag a block to put it earlier or later, and drag its right end to make it longer.
The step numbers in the list can be dragged too.

### Lines

A green note says how many of the two lines in the box a line fills, and turns red when it's too long.
**How RENJI talks** opens that person's part of [voices.md](../story/voices.md). **+ another version** and
**+ only if…** are the `|`, `||`, `?` and `!` from [cutscenes.md](cutscenes.md#lines). **Who's there** lets
you preview the scene with another crew, or as if a quest was finished.

### With the real game

- **Real stage** opens the game for a moment and photographs the place, for the background. Until then you
  see flat shapes. Do it again after you change the stage.
- **Play in game** saves, then plays the scene in the game itself.

Both need Godot, and the project has to have been opened in Godot once. Neither touches your saved games.

The preview is a good guess, not the game: smoke, flashes and what a fight does on its own aren't in it.

### A new scene

Open one like it, then **When and where it plays**, **Make a new one like this**. Then change its name
in Godot's scene tree if you like, before a release and not after: saves remember scenes by name.

## The Story bible

Needs `private/story-bible.md`, so it only works on a computer that has the private folder.

The bible is shown in blocks. Click one, change it, and press **Done**. You can add a block below or take one
out, and a changed block has an orange bar, so you can put it back.

The online document stays the master, and the app can't reach it. So it never writes in the copy. Each change
goes into `private/new-canon.md`, with what it said before and what it should say. Claude then moves it into the
online document, and when the refreshed copy has it, the app forgets it.

## To fix

- **Mistakes in the game's lines:** too long, somebody who hasn't joined yet, a name that doesn't exist. These
  are the same rules as `story_test`. Click one to go there.
- **Words that shouldn't be there any more:** give it an old name, and it lists every place that still says it.
- **Story inconsistencies:** the open questions at the end of the bible. Go with the suggestion or write your own
  answer. **Go to** opens the scene it's about.

## What it does to your files

- Saving changes only the lines you changed. The rest of the file stays exactly as it was.
- Before each save, the old version goes into `~/.local/share/beacon-story-editor/backups` (the newest 40 of each file).
- If Godot changed the same file meanwhile, the app asks whose version to keep.
- If the scene is open in Godot, let Godot reload it when it asks.
- It never commits anything. Look at your changes with `git diff` and commit them yourself.

## Changing the app

`src/main.rs` starts with a list of what each file does. Run its tests with
`cargo test --manifest-path tools/story_editor/Cargo.toml`. They read every line in the game and check that it
comes back the same. GitHub runs them when the app or the story changes (`.github/workflows/story-editor.yml`).

If you add a new `@direction` to the game, add it to `VERBS` in `src/line.rs` and to `src/play.rs`. Until then the
app keeps it as it is, and shows it as plain text.
