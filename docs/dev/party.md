# Who goes on a mission

The crew grows to four playable heroes, and **two go out at a time**. The words
used here (autoload, resource, Inspector) are in the [glossary](glossary.md).

## The rules

| Where | Who leads | Who comes along |
|---|---|---|
| A story mission that isn't finished yet | Renji, always | the player picks |
| A ward whose mission is finished | the player picks | the player picks |

- The player picks at the **city map** in the bunker. After choosing a ward, the
  "Who goes?" cards come up: left and right change card, up and down change
  hero, A or Enter goes, B or Esc goes back to the map. With nothing to choose
  (only Sakura has joined, say) the cards don't appear.
- Somebody who turns up *in the middle of* a mission's story can't be brought to
  it. Kuro and Volt both appear in Ward-7, so neither can be picked for it until
  it's finished.
- **Walking from one ward into another** skips the city map. The pair stays as it
  was, except that an unfinished story mission puts Renji in front.
- Tab / RB switches between the two. If the one in front falls, the other takes
  over. The ones at home still earn 75% of the XP.
- **Joining in the middle of a mission:** if there's a free place, the new hero
  can be switched to at once (Sakura, in the Cinder Ward boss fight). If both
  places are taken, they join the crew, a card says so, and they can be picked at
  the city map from then on.

![Picking who goes to a new ward](../images/party/pick_new.png)

## Changing the rules

It's all near the top of `scripts/heroes/party.gd`, in the part called "Who goes
on a mission".

| To change | Look at |
|---|---|
| How many go out | `PAIR_SIZE`. The cards on the map are drawn for two, so three also needs a place in `scripts/ui/crew_picker.gd` |
| Who leads the first time | `STORY_LEAD` |
| When a mission stops being "the first time" | `story_locked()` |
| Who can't be brought because the story brings them in | **Arrivals** on the mission, in `data/missions/` |
| The line about what a hero can do | **Field Note** on the hero, in `data/heroes/` |

## A side mission that belongs to one hero

Make a side quest as usual ([side-quests.md](side-quests.md#add-a-side-quest)) and
set **Hero** on the quest to `sakura`, `kuro` or `volt`. That's all it takes:

- whoever gives the quest only offers it while that hero is one of the two, in a
  ward whose story is finished;
- the "Who goes?" cards say that something there is waiting for them;
- once it has been started, anybody can carry it on.

To keep a door shut without that hero, set **Needs Hero** on the `BuildingDoor`,
and **Needs Hero Until** to the quest that opens it for everybody. The missions
themselves are in [hero-missions.md](hero-missions.md).

In code: `Party.quest_offered(quest_id)` and `Party.hero_quest(hero, ward)`.

## The four heroes

| Hero | Dash button | Gets through | Also |
|---|---|---|---|
| Renji | Flame Dash | flame gates | |
| Sakura | Sakura Wave | strike plates | a second jump in the air |
| Kuro | Smoke Vanish: nothing can hit him, and it hurts nobody | lasers and grates | light during or just after it is an Ambush, which does 80% more from behind. Up + heavy throws stars |
| Volt | Plasma Beam: crosses the screen | welded doors | no second jump: press jump again in the air **and hold it** to hover for up to 1.5 seconds. Up + heavy is EMP Pulse, all around her |

Volt floats instead of running. The game still calls that animation `run`.
**Hover Time** and **Hover Sink** on `data/heroes/volt.tres` set how long she
hovers and how fast she sinks meanwhile.

## Their art

- **Kuro**: his eight painted sheets are in `art_source/heroes/kuro/`.
- **Volt**: her eight painted sheets are in `art_source/heroes/volt/`. Her visor
  cuts out when she takes damage: you see her bare face for a moment in `hurt`,
  `knockdown` and `block_hit`, and on her portrait when her health is low. That's
  on purpose, so keep it if a sheet is ever painted again. `hurt` and
  `knockdown` play slower than other heroes' so you can see it before the white
  hit flash fades.

After changing a sheet or a manifest, pack that hero again:

```
python3 tools/pack_hero_sheets.py art_source/heroes/volt/manifest.json
```

A painted sheet can need a small correction: two frames that touch, a blade in the
wrong colour, one sheet drawn bigger than the rest. Those go in the hero's
`manifest.json`, never in the painting. The notes at the top of
`tools/pack_hero_sheets.py` list them, and Kuro's manifest uses most of them.

Test: `kuro_volt_test` for the rules and their moves, `hub_test` for the cards on
the map.
