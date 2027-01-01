# Dialogue and cutscenes

## Cutscene Director (no scripting needed)

Open the **Cutscenes** tab at the top of the Godot editor (next to `2D`, `3D`, `Script`) to browse and visually edit every cutscene in the game — `StoryScene`, `HubScene`, `ChiyoMeeting`, `StoryFilm` / `FilmShot`, `MemoryScene` and boss fight cutscenes — without touching GDScript or typing raw `@` commands:

- **Left — All Cutscenes:** Filter and click any cutscene across the project to open its scene and select it automatically.
- **Centre — Cue List:** Add, reorder, duplicate or delete dialogue lines, animations, walks, music, sound effects, camera moves, fades and story flags, with **Ctrl+Z / Ctrl+Y** undo/redo and inline warnings (such as lines that are too long or actors not yet cast).
- **Right — Cue / Film Shot / Scene Settings:** Edit every field using dropdowns populated from the project's real character sheets, `anims.json` animations, `assets/music/` tracks (with live audio preview), `Sfx.EVENTS` sounds and `StoryCaption` speakers.

Everything saves directly into the scene's existing properties, so the runtime and `story_test` work unchanged.

---

Three nodes do nearly all the talking, and all are edited in the Cutscene Director or Inspector:

| Node | What it does |
|---|---|
| `StoryBeat` | People talk while you keep playing. For banter. |
| `StoryScene` | The game stops and a cutscene plays, with film bars and actors. For big moments. |
| `StoryFilm` | Shots of other places, in 3D or painted, inside a cutscene. The start of a new game uses one. |

There is also [an app for all of this](story-editor.md), where you drag people about on the stage.
This page explains what it writes.

Before writing a line, read [how everyone talks](../story/voices.md).

## Lines

A line is `NAME: what they say`. On the radio it's `NAME (COMM): what they say`,
which gives a crackle and a cyan picture. A line has to fit two lines of the
box (about 130 letters). `story_test` finds any that don't.

**People who haven't joined can't talk.** In banter and quests a line from
Sakura, Kuro or Volt is left out until they are in the crew. Give somebody else
a line for that after a bar:

```
SAKURA: Is that a garden? On a roof? | RENJI: Somebody's growing tomatoes.
```

Somewhere the crew can come back to in any pair, turn on **Any Pair** on the
StoryScene. Whoever is at home is then on the comm, and two bars give the line
to whoever is along:

```
RENJI: How many. || SAKURA: Kuro... how many are there? || VOLT: I have counted them.
```

Cinder Ward can be played before Sakura joins, so check that her talks still
make sense without her.

### Lines that depend on what has happened

Put `?` and a quest, mission or mark in front to say a line only once that has
happened, or `!` to say it only until then:

```
!thirty_two KURO: ...Lovely.
?thirty_two KURO: ...I think that she means it kindly.
```

`thirty_two` is Kuro's side mission: Kuro stays cold until it's finished and
opens up afterwards. It works everywhere people talk, the bunker included, and
in front of `@` directions too. Two in a row (`?thirty_two !astrella_kuro_glad`)
means both. `story_test` finds a name that can never happen.

## Banter: StoryBeat

1. Open the stage, duplicate a node under `Stage/Story` (Ctrl+D) and drag it to
   where the talk should start, on the floor.
2. Rename it. The name is how the game remembers that it's been heard, so don't
   rename it after a release.
3. Edit **Lines**.

It waits until a fight is over, and is heard once per game. Everything said is in the pause
menu under **Comms** tab. Useful settings:

- **Return Visit**: only after the mission is finished.
- **Needs Mark**: only once something has happened, like `volt_joined` or
  `dock19_manifest`.
- **X Range**: for places you can walk into from both ends.

## Cutscenes: StoryScene

A `StoryScene` is one list. Lines are said in order, and entries that start
with `@` are stage directions. Positions are pixels from the node: right and
down are plus, left and up are minus, and 40 is one metre.

| Direction | What happens |
|---|---|
| `@cast KURO kuro 300 -40` | puts somebody on stage: name, sheet folder, x, y. Add an animation and `left` if you like |
| `@walk KURO 120 80` | walks to x at a speed. Under 90 walks if the sheet has a walk, otherwise runs |
| `@act KURO victory` | plays an animation from the sheet |
| `@face KURO left` | turns round |
| `@drop KURO 300 -40` | falls in from above |
| `@leap KURO 480 -300 0.8` | jumps to a place, in seconds |
| `@fly VOLT 380 -120 0.7` | moves through the air in a straight line |
| `@gone KURO` | leaves in a puff of smoke |
| `@hide hero` / `@hero 130` | the real hero disappears / comes back at x |
| `@camera 240 0 4` / `@camera hero` | moves there in 4 seconds (0 is a cut) / goes back |
| `@follow CHIYO` | the camera goes along with somebody until the next `@camera` |
| `@fade out 0.5` / `@fade in 0.5` | to black and back |
| `@wait 0.8` | a pause |
| `@clear 900` | hides enemies that near until the scene ends |
| `@shake 3 0.4`, `@sound van_crash`, `@music hub` | what it says |
| `@mark kuro_joined`, `@join sakura` | remembers something / adds a hero to the party |
| `@film prologue` | plays a film from `scenes/story/` (below), then stays black until `@fade in` |
| `@cue beam` | tells the fight that plays the scene to do its part |

Add `+` to carry on without waiting: `@camera+ 240 0 6` moves the camera while
people talk.

If the player skips, marks, joins, cues, music and where the hero ends up still
happen.

**Use actors, not the hero.** Start with `@hide hero` and `@cast RENJI renji 0`,
and end with `@hero 0` and `@camera hero`. The player may be Sakura when the
scene starts, and this way both of them are in the picture.

**Look at what is already standing there.** Actors go straight through crates
and tables, so leave room, or have them `@leap` over. `staging_test` finds
anybody who ends up inside something.

Settings: **Mark Id** (needed, so that it plays once), **Opening** (for the spot
where a stage begins: the picture starts black), **Freeze** (fighters stand
still), **By Hand** (a script plays it), **Needs Marks**, **After Clear**, **Needs Hero** (only while that hero is one of the two out there).

Good ones to copy: `Opening` in Cinder Ward, `LedgeTalk` in Ward-7,
`scenes/story/volt_joins.tscn` (played by the boss fight).

### See it without playing

```
godot --path . --script res://tools/godot/capture_story.gd -- out res://scenes/levels/ward7.tscn LedgeTalk sakura_joined
```

saves a picture of every line in the folder `out`.

## Films: StoryFilm

A film shows places the hero isn't in. The one at the start of the game is
`scenes/story/prologue.tscn`: the city centre and what people there believe,
then Lantern going round the wards by radio. `Opening` in Cinder Ward plays it
with `@film prologue`, and carries on with Renji when it's over. Esc / Start
skips the film, and pressing it again skips Renji's part too.

Open that scene and you see one `FilmShot` for each shot, in order. Click one and
the Inspector has everything about it:

| Setting | What it does |
|---|---|
| **Title**, **Status** | the words in the corner |
| **Lines** | who says what, as in a cutscene but without `@` directions |
| **Hold** | how many seconds the shot lasts at least |
| **Place** | the 3D set (`assets/3d/`), its texture folders, the sky and fog |
| **People** | `sheet animation x y z`, and `left` to face left, such as `hollow idle 1.5 0 -1` |
| **Mover** | a second set that moves through the picture, such as the train |
| **Camera** | where it starts and ends, what it looks at, and how many seconds that takes |
| **Picture** | a painting to show instead of the 3D set. Drop a 16:9 picture here and that's all |
| **Look and sound** | static at the start, street camera lines, rain, fade, music |

Places in 3D are in metres: x to the right, y up, z towards you. In a ward, a
game position of (400, -80) is x 10, y 2, and the street is at z 0.

To add a shot, duplicate one (Ctrl+D), drag it to its place in the list and
change it. To see all of them without playing:

```
godot --path . --script res://tools/godot/capture_film.gd -- out res://scenes/story/prologue.tscn
```

saves the start, middle and end of every shot in the folder `out`. Add a shot's
name at the end to get just that one.

A film's 3D sets don't wobble the way the wards do in play, and their textures are
smoothed in the distance, because a slow camera makes both look like flicker. This
is `steady` on the film's `Ps1Set`s, and you don't have to set it.

The wards that aren't in the game yet (the foundry, Ward-3, the aqueduct and the
door), the wall and the Spire are small sets made by
`tools/blender/build_prologue.py`. When one of those wards is built, point its
shot's **Place** at the real set. Prompts for painting them instead:
[intro_art_prompts.md](../intro_art_prompts.md).

## Faces

Faces are cut from each character's sprite sheet. For a drawn one, save it as
`assets/ui/portraits_talk/<name>.png` (square, 100x100 or larger, lower case, such as
`renji.png`) and it's used instead. No code to change.

## Editing every line in one place

The **Dialogue** tab in the Godot editor (`addons/dialogue_editor/`) lists every
line of dialogue across scenes, hub talks (`data/hub/*.tres`), quest arrival
lines (`data/quests/*.tres`), and hardcoded script calls (`scripts/`). Use it to
search by text or speaker, filter for lines that exceed the caption box, edit
`.tscn` and `.tres` lines inline (Save or `Ctrl+S`), or jump straight to the
underlying scene, resource, or script.
