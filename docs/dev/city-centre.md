# The City Centre

Chapter 4c, "The cure". It is the one ward so far that the Hollowing never
touched: bright, rich, crowded and almost without fights. This page says where
everything is and how to change it. The words used here are in the
[glossary](glossary.md).

> This page gives away the whole chapter, Chiyo's quest included.

## Where things are

| Place | Scene | Floor level in the stage |
|---|---|---|
| The street, clinic, roofs and Ward Zero | `scenes/levels/city_centre.tscn` | y 0 |
| The Silver Arcade, four floors | `scenes/areas/centre_silver_arcade.tscn` | y 3000 |
| The Back Lanes and the pawnshop | `scenes/areas/centre_backstreets.tscn` | y 5000 |
| The Skyline Gardens, a tower up to a roof garden | `scenes/areas/centre_skyline_gardens.tscn` | y 8000 |
| Meridian Station and the last platform | `scenes/areas/centre_last_platform.tscn` | y 11000 |
| Recovery, the ward visitors are shown | `scenes/areas/centre_recovery.tscn` | y 13000 |
| The Interchange, under the last platform | `scenes/areas/centre_interchange.tscn` | y 15000 |
| The High Platform, over Neon Heights | `scenes/areas/centre_high_platform.tscn` | y 17500 |
| The Night Market | `scenes/areas/centre_night_market.tscn` | y 19000 |
| Three hidden rooms: Dead Air, Flat 40-01, the watching room | `scenes/areas/centre_hidden_rooms.tscn` | y 21000 |
| The Buried River, under the plaza | `scenes/areas/centre_buried_river.tscn` | y 23500 |
| Polite Company and the android works (Volt's side mission) | `scenes/areas/centre_works.tscn` | y 27500 |

The main street runs left to right: the intake bay (x 0), Hikari Crossing
(1300), the plaza (4300), the clinic lobby (5200), up the staff stairs to Neon
Heights on the roofs (6900), down a lift into Ward Zero (8760), the Director
(10400) and the broadcast room (11300).

Two places are out of sight and only used by scenes: the Kurogane garden at
x -1600 (`GardenPlace`) and bed twelve, past the end wall of Recovery
(`Bed12Place`).

| Door on the street | x | Goes to |
|---|---|---|
| Back Lanes | 1420 | the lanes, which also join the station |
| Meridian Station | 3130 | the last platform |
| Silver Arcade | 3480, and an open window on the footbridge | the arcade's ground and top floors |
| Skyline Gardens | 4130 | the tower lobby |
| Clinic service lift | 5070 | Recovery; bolted until you have come out by it |
| Recovery | 9300, in Ward Zero | Recovery |

## The hidden half

The centre is also the way to most other wards: see
[ward-connections.md](ward-connections.md).

| Place | How you get in | What's there |
|---|---|---|
| Interchange | the locked stairs on the last platform. Haruto hands over the key when his quest is done | the train lines, a bench that heals and saves, the line map, the stamp book. Nozomi and Gran arrive once Line 3 runs |
| High Platform | the stairhead on the last roof of Neon Heights | Line 7, two gates for later, an aerial |
| Night Market | the drinks machine in the Back Lanes. A second door joins the Interchange, opened from there | five stalls, the bun stall, three collectors upstairs, an aerial |
| Dead Air | the door under the big screen, on the roofs | Kit's pirate radio station |
| Flat 40-01 | the gallery of the Skyline Gardens. Sakura has a key | the Kurogane family's flat. It never says why she left |
| The watching room | a door with no name on the clinic roof | screens on Renji. It is only about being watched, so keep it that way |
| Buried River | the hatch in the Interchange. Its ladder opens the drain on the plaza from below | a climb, an aerial, the grate to the aqueduct |

Three spots are for abilities the crew doesn't have yet and only say a line: a
laser grid in the market, a welded door by the river and a ledge past the High
Platform. The stuck clock in the Interchange is another.

A stall is a `MarketStall` (`market_stall.gd`): pick an **Item Id**, a **Price**
for gear, and **Opens After** to keep it shut until a mission is cleared. Up
asks the price and Up again pays it.

Anything you press Up on, and any person, can stay away until a mark is left
(**Appears After**). A `BuildingDoor` can be locked until a quest is done
(**Locked Until**).

## The crowd

`Crowd` nodes (`scripts/world/centre/crowd.gd`) fill a stretch of floor with
passers-by. Put one on the floor and set, in the Inspector, how **Width** it
is, the **Count**, and how many are **Walkers**. They stand behind the hero in
the 3D set and never get in the way.

They pick their looks from every folder in `assets/npcs/` called
`centre_crowd_01`, `centre_crowd_02` and so on. Add the next number and it
joins in. Three painted sheets hold four people each, one per row
(`art_source/npcs/centre_crowd/`), and each person's `manifest.json` says which
row is theirs. Poses with one picture still move a little: `crowd.gd` makes
everyone who stands still breathe.

## The big screens

`Screens` (`scripts/world/centre/city_screens.gd`) changes every screen in the
ward together. They take turns through four adverts, and the story can put one
picture on all of them with `show_picture(&"screen_truth")`. Every wide screen
picture is the same size, so any of them fits any screen.

After the broadcast the mark `centre_broadcast` is left. From then on the
screens show the crew's faces and the crowd turns to stare.

## The end of the demo

The broadcast is where the demo ends. Once the crew have said their last lines,
the mission is finished, the game saves, and a thank-you screen offers the way
back to the bunker or the title screen. After that everything stays open: the
wards, side quests and secrets, this ward included. It shows once per save.

- **Change the words:** open `scenes/ui/demo_end.tscn` and edit the labels.
- **Take it out** when the next chapter is ready: select the root of
  `scenes/levels/city_centre.tscn` and clear **Demo End**. The mission then ends
  at the relay past the broadcast room, as in the other wards.
- **Anything that should open after the demo** can wait for the mission
  `city_centre` to be cleared. There's no separate mark for it.

If the game is closed halfway through the broadcast, Continue leads back to the
ward and the footage can be sent again.

## Side quests

| Side quest | Who, where | What it takes | Reward |
|---|---|---|---|
| Walk Me to the Door | Chiyo, the crossing; starts by itself in a cutscene nobody can miss | see below | Plum Cord |
| Returns: None | Joss Arlen, bed four, Recovery | three feed valves and his card | credits and XP |
| Have You Seen Them | Rei, the Back Lanes | four posters around the ward | credits and XP |
| Unlicensed | Juno, the crossing | three power boxes | Juno's Pick |
| Continue? | Miki, the arcade | the fight on floor three, then the panel on floor four | Player One Visor |
| Receipts | Mr. Arisugawa, the gardens | three loose pages | Donor's Pin |
| The Other Side of the Wall | Haruto, the last platform | three places to knock | the key to the Interchange, credits and XP |
| All Wards | the stamp book, the Interchange | a stamp here, in Cinder-Ward, in Ward-7 and at Dock 19 | Conductor's Cap |
| Who Knocks | Nozomi, the Interchange, once Line 3 runs | a bun, a flower and something that lights up | Knocking Stone |
| Somebody Put the Prices Up | the bun stall, the Night Market | beat three collectors | Lucky Ladle |
| Good Morning, Nine | Volt, by the big screens, once the ward is finished ([hero-missions.md](hero-missions.md#good-morning-nine)) | the shop in the Silver Arcade, and what is under it | Edda's Brush |
| Dead Air | Kit, behind the big screen | three aerials | Dead Air Headphones |

Joss is the father Wick writes to in Cinder Ward's Bottle Post. If that quest
is done, Joss gets the letters (**Also Done** and **Finish Extra** on his
`QuestGiver`).

There are 32 things to find: twelve capsule toys, twelve Meridian tickets,
three Ember Cores, a station stamp and four lost memories. There are 26 notes to
read.

### Chiyo

Her quest ends with her death, and there are **no jokes anywhere in it**. Keep
it that way if you change a line.

| Step | Node | Script |
|---|---|---|
| She recognises Sakura, and Sakura walks her to the bench: one cutscene | `Stage/Story/ChiyoMeets` | `chiyo_meeting.gd` |
| Chiyo in the street before and after it | `Stage/Quests/Chiyo` | `chiyo_walk.gd` |
| The garden Sakura remembers on the bench. It follows the cutscene by itself | `ChiyoMemory` | `chiyo_memory.gd` |
| Her cord in the pawnshop. It appears once you've sat with her | `Backstreets/Stage/Keepsakes/Cord` | `keepsake_pickup.gd` |
| Her ticket on the empty bench | `BenchTicket` | `bench_ticket.gd` |
| Bed twelve | `Recovery/Stage/Quests/Bed12` | `chiyo_goodbye.gd` |
| Her name card, which ends the quest | `NameCard`, a `QuestGiver` with **Finish Only** | `quest_giver.gd` |

The first part, up to Sakura's "Don't go in without me", happens to every
player: the cutscene starts on the street or up on the footbridge, wherever the
hero first gets to. Finding the cord and everything after it is up to them.
Keep funny banter away from the street between the crossing and the clinic,
because this is where people walk with her on their mind.

Every line she says is in the Inspector on those nodes. The memory doesn't say
why Sakura left home, because that belongs to an earlier chapter.

A caption holds two lines, about 130 letters. Split anything longer into two;
the test tells you if one is too long.

## Director Shirane

The fight is `Stage/BossArena` (`clinic_director_fight.gd`) and she is
`scenes/enemies/clinic_director.tscn`. Three lines hang over the arena and
feed her Aegis. While any is whole nothing gets through. Cut all three and she
staggers, and after **Reconnect Time** seconds they're hooked up again. At half
health she hooks herself to the line: two orderlies come in, and strikes fall
wherever a violet thread shows first. All the timings are in the Inspector.

Her art is four sheets by Robb in `art_source/enemies/clinic_director/originals/`.
`tools/clean_director_sheets.py` makes the frames match each other, then
`tools/pack_hero_sheets.py` packs them. Run both after changing a sheet.

## Changing the ward

1. Open the scene, move blocks under `Level` or things under `Stage`, and
   save. That writes `levels/<name>/layout.json`.
2. Rebuild that place's 3D (needs `pip install bpy`):

| Place | Command |
|---|---|
| the main street | `python tools/blender/build_city_centre.py` |
| the five hidden areas | `python tools/blender/build_centre_hidden.py`, or add one name, e.g. `night_market` |
| any other area | `python tools/blender/build_centre_<name>.py`, e.g. `build_centre_backstreets.py` |

3. Run the two tests:

```
godot --headless --path . --fixed-fps 60 res://tests/city_centre_test.tscn
godot --headless --path . --fixed-fps 60 res://tests/city_centre_story_test.tscn
```

The first makes every jump and rides every lift. The second plays Chiyo's quest
from start to finish, every other side quest, both locked fights, the Director
and the broadcast.

In the main street, **Kind** `lockers` is a chest-high bank of parcel lockers:
use it for the first step up to an `awning`. A jump clears about 54 px and a
hero is 72 px tall, so an awning low enough to be the first step hangs at head
height.

**Floors under lamps burn out easily here**, because everything is pale. In the
build scripts, floor tops use the darker `FOOTING` colour for that reason.

## Still to make

- Art: 4 pictures (two sheets of people, two of the rail-lancer). The list,
  with prompts, is [centre_art_prompts.md](../centre_art_prompts.md). Until
  then those people come from `tools/make_centre_people.py`. What Robb has painted, and how to change it,
  is in [centre_art_done.md](../centre_art_done.md).
- Music: one track, `centre_arcade` for the Silver Arcade. The other twelve are
  Robb's. Prompt: [centre_music_prompts.md](../centre_music_prompts.md).
