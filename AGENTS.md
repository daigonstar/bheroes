# Beacon Heroes: rules for AI agents

Story-driven 2D action Metroidvania in Godot 4 (GDScript), PC first, built from hand-made wards
and a hub. Antigravity and Claude Code load this file by themselves. Anybody else should read it first too.

**Where the project stands and what to do next: [docs/dev/HANDOFF.md](docs/dev/HANDOFF.md).** Read
it before starting work, and update it when you finish something on its list.

## One master for each kind of document

| About | Master | Where it is |
|---|---|---|
| **Story**: people, events, chapters, tone | Story bible | private, see below |
| **Design**: how the game plays, looks and grows | Game design doc | private, see below |
| **Everything else**: how it's built, art and music prompts, how people talk | [docs/README.md](docs/README.md) | this repo |

If two documents disagree, the master wins. Fix the other one or say so. Don't start a new story or design document: add to the master.

### Reading the private ones

- **On Robb's laptop:** `private/story-bible.md` and `private/game-design-doc.md`. They are copies, so don't edit them. An edit there is lost the next time they are copied.
- **In a Claude project thread:** the [Story bible](https://claude.ai/artifact/AsEEXvZ62Ve2qib2ebbSaU) and the [game design doc](https://claude.ai/artifact/McLz9gTvx7DNQMBGegRCTQ). These are the originals.
- **If you can reach neither,** ask Robb before you invent any story.

### When Robb decides something new

- **In a Claude project thread:** write it into the master the same day.
- **Anywhere else:** add it to `private/new-canon.md` with the date and Robb's own words. It is moved into the master later. Until then, a newer entry there wins over the master.
- **The part of `private/new-canon.md` between the `story-editor` marks** is written by [Robb's story editor](docs/dev/story-editor.md). Move those entries into the master too, but leave the part itself: the app clears it once the refreshed copy has them.

## Working with Robb

- Robb is a beginner developer who wants to learn and to be able to work without AI. Explain Godot
  terms the first time you use them. Keep things editable in the Godot editor, not only in code.
- Robb paints all the art (Nano Banana) and makes all the music (Suno and Google). When something
  new needs art or music, write a complete prompt to paste, and put it in the matching `docs/*_prompts.md`.
  Don't generate final art yourself, and don't spend credits on paid services.
- Use a clearly marked stand-in until the real art comes. Never change Robb's originals in
  `art_source/`: corrections go in that sheet's `manifest.json`.
- Don't invent big story facts. Suggest them and wait for a yes.

## Before you change anything

- Start from an up-to-date `main`, on a new branch. Merge through a pull request.
- Read the guide for the part you're touching. [docs/dev/README.md](docs/dev/README.md) lists them all.
- Find existing systems before writing new ones: most things (quests, saves, cutscenes, gates,
  bosses, music) already have one.

| Working on | Read first |
|---|---|
| Code style, look, git | `docs/dev/conventions.md` |
| A stage or its 3D set | `docs/dev/stage-editing.md`, `docs/dev/art-pipeline.md` |
| Dialogue, banter, cutscenes | `docs/story/voices.md`, `docs/dev/cutscenes.md` |
| The story editor app | `docs/dev/story-editor.md` |
| Buttons, prompts, menus | `docs/dev/controls.md` |
| A boss | `docs/dev/boss-fights.md` |
| Hits, jumps, movement | `docs/dev/combat-feel.md` |
| Heroes, who goes on a mission | `docs/dev/party.md`, `docs/dev/hero-secrets.md` |
| Anything the player keeps | `docs/dev/saving.md` |
| A new ward | `docs/dev/ward-connections.md`, `docs/dev/ward-map.md`, `docs/dev/side-quests.md` |
| Sprite sheets | `docs/dev/art-pipeline.md` |

## Rules that are easy to break

- 640 x 360 native, whole-number scaling, GL Compatibility renderer.
- Heroes and human bosses are 72 px tall. Only machines and monsters are bigger.
- Every action needs a keyboard key and a gamepad button.
- Interact is Up. Players can change every button, so never write a key or button name into a prompt: ask `ButtonMap`.
- Switching hero must stay instant.
- Volt floats. She never runs or walks.
- In the bunker the player only controls Renji.
- Two heroes per mission. On a story mission's first visit Renji is locked in as main.
- Nothing solid or hanging at head height on a path. A normal jump clears about 54 px.
- Ids, checkpoint names and door node names are permanent, because saves use them.
- Edit stages as nodes in the scene. Never hand-edit a `layout.json`.
- Godot 4.7 rewrites many `.import` files (and `project.godot`) when it opens the project, which is
  tagged 4.5. Don't commit those changes: `git restore '*.import'`, and check `git diff project.godot`.
- Keep `.uid` files, and the `.import` files of new assets, in commits.

## Privacy and spoilers

- **This repository is public.** Never commit keys, private notes or the raw Lodestone hero sheets.
- `private/` is ignored by git and must stay that way. Never copy from it into a file git tracks, a commit
  message or a pull request.
- Nothing in Act 1 may hint at later twists. `docs/story/voices.md` ends with what nobody may say.

## Checking your work

Run the tests that cover what you changed, then let GitHub run all of them on the pull request.

```
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://tests/smoke_test.tscn
```

On Robb's laptop `godot` is `~/Applications/Godot/Godot.x86_64`. `docs/dev/testing.md` says what each
test covers. A new test needs its own step in `.github/workflows/smoke-test.yml`. If a test fails, fix
the cause. Don't skip or loosen the test. Say plainly what you did not check, such as how a fight feels by hand.
