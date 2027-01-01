# Where we are and what's next

Written 26 December 2026, from `main` at `7a0319c` (after pull request 66), so the to-do list is older than
Ward-3 (chapter 5), which is built now. Rules for working on the
game are in [AGENTS.md](../../AGENTS.md). When you finish something here, tick it or delete it.

## Where we are

**Act 1 is playable from the start to the end of chapter 4c, which is the end of the demo.** Everything
is in `main`, and no game work is waiting in another pull request.

| Chapter | Ward | Boss | Scene |
|---|---|---|---|
| Intro | Film and tutorial | | `scenes/story/prologue.tscn` |
| 1 | Cinder Ward | Archon Escort (mag-van and sergeant) | `scenes/levels/cinder_ward.tscn` |
| 2 | Ward-7 | Relay Captain | `scenes/levels/ward7.tscn` |
| 3 | Flooded Metro | Arch-Cantor | `scenes/levels/flooded_metro.tscn` |
| 4 | Dock 19 | Duel with Ignis | `scenes/levels/dock19.tscn` |
| 4c | City Centre | Director Shirane | `scenes/levels/city_centre.tscn` |
| 5 | Ward-3 | Chrono | `scenes/levels/ward3.tscn` |

- **Heroes:** Renji, Sakura, Kuro and Volt are all playable, each with their own moves, gear and side mission.
- **The bunker:** noodle shop, Lantern, city map, rest and save. It changes as the story moves on.
- **Systems:** saving, per-hero gear with a shared inventory, materials, levels, quests, ward map,
  secrets only certain heroes can open, dialogue and cutscenes, music, sound effects.
- **Newest work (25 and 26 December):** crunchier combat, bosses with weak points that react to
  mashing, the painted Relay Captain, samurai, rail-lancer and mag-van, and no more texture flicker in the intro.

**Not known yet:** most fights and wards were tuned with scripted players, not by hand. A normal
playthrough by a person is the most useful test there is.

## What needs doing

Top of the list first. This order is a suggestion, so change it freely.

### 1. Fix what you can see now

- [ ] **Cinder Ward is too dark**, and heroes disappear into the street. Lift the light on the play
      layer or give heroes a rim of light, and keep the night mood. Compare the same spots before and after.
- [ ] **Everyone talks with weapons drawn.** Conversations need a relaxed standing pose for each hero.
      Write the sprite prompts for Robb, then use the pose in dialogue and cutscenes.
- [ ] **Play the whole demo by hand** and write down what feels wrong. The Escort Sergeant is the softest boss:
      a button-mashing script still beat him 3 times in 7.

### 2. Give the demo to a tester

- [ ] **Make a fresh Linux build from the latest `main`.** Robb's laptop has an exported `bheroes.x86_64` and
      `bheroes.zip` in the project folder, from a version before the newest combat and boss work. Use a release
      build, which turns off the "All wards (test)" option. Don't publish it anywhere public. The export settings
      (`export_presets.cfg`) are only on the laptop, because git ignores them.
- [ ] **Keep a save from that version** first, so later updates can be tested against it: [saving.md](saving.md).

### 3. Put in art as Robb paints it

Human bosses are packed at 72 px now, so ignore the older 112 px in the Arch-Cantor prompts.
Each prompt file says where to save the picture and how to pack it. Main characters and enemies come
first, townspeople last.

| Still a stand-in | Prompts |
|---|---|
| Tam (3 sheets), the last stand-in enemy in Ward-7 | [hero missions](../hero_missions_art_prompts.md), 19 to 21 |
| Ten (5) and the Shepherd (2) | [hero missions](../hero_missions_art_prompts.md), 12 to 18 |
| Ignis redone from his new reference (6). Keep the old one until sheets 1 to 4 are all in | [Ignis](../ignis_sprite_prompts.md) |
| Choir zealot, Choir chanter, Astrella, and the Arch-Cantor's sheets 2 and 3 | [metro](../metro_art_prompts.md) |
| Syndicate burner and cargo loader | [Dock 19](../dock19_art_prompts.md) |
| Sakura in the bunker, still in her old pink look. The prompt needs updating to her new reference first | [bunker](../hub_sprite_prompts.md), 5 |
| Renji, Kuro and Volt in the bunker | [bunker](../hub_sprite_prompts.md), 6, 10 and 11 |
| Dr. Shirane's and Edda's reference sheets | [characters](../character_sheet_prompts.md), [hero missions](../hero_missions_art_prompts.md), 7 |
| 13 sheets of dialogue faces. Renji, Sakura, Volt, Kuro and Ignis are done | [portraits](../portrait_prompts.md) |
| Icons for 15 newer items | [hero missions](../hero_missions_art_prompts.md), 26 |
| Edda, Nao, Teo, Lio, the blank unit, Takeda, and the people of the wards | the ward and mission files above |

To list every sprite that is still a stand-in, run this from the project folder:

```
grep -L pack_hero_sheets assets/*/*/anims.json
```

- [ ] **Let the dialogue box change face.** All eight moods are cut for the five finished heroes, but it only shows the calm one.

### 4. Finish the music

- [ ] **21 tracks borrow another song** until the real one exists. The list is `BORROWED` in
      `scripts/core/music.gd`. Prompts are in the `docs/*_music_prompts.md` files, and in the two Cinder Ward
      art files. Save a song under the track's name in `assets/music/` and the game uses it: [music.md](music.md).
- [ ] The prompt for `boss_suzu` in [hero_missions_music_prompts.md](../hero_missions_music_prompts.md) is out of
      date. The newer version is in `private/two_winters.md`.

Style: cyberpunk metalcore led by guitars, with very little synth. Bosses have lyrics, and stages are instrumental.
Ward-7 adds Japanese instruments.

### 5. Build the rest of Act 1

Build one chapter at a time. The full plan is in the private Story bible (see below).

| Chapter | What it is |
|---|---|
| 4a | Ignis's own chapter, with him playable |
| 4b | Sakura's family sends for her; the foundry ward |
| 6 | Monorail escape; Vex joins |
| 6b | Kuro and Vex at the temple ruins |
| 7 | The bunker's inner levels and Lantern's lab, which brings in weapon upgrades |
| 8 | The aqueduct |
| 9 and 10 | The vault under Cinder Ward |
| 11 and 12 | The Archon Spire and the finale |

Also planned and not built: calling Ignis in to help after chapter 4, weapon upgrades, and the Time
Fractures endgame ([systems.md](../design/systems.md)).

When chapter 5 is ready, clear **Demo End** on the root of `city_centre.tscn` so the story carries on.

Every ward should be a full place where the mission is only one part: side quests, collectables, alleys, secrets
that fit the lore, ways into neighbouring wards, and a few spots only a later hero can reach. Each new crew member
also needs banter in every ward.

## Waiting for Robb to decide

- Should the Escort Sergeant be tougher, or stay kind because he's the first boss?
- Should there be a shorter demo for the public, or the whole of chapters 1 to 4c?
- Which game font? Pixelify Sans is in now. A painted font is also possible (UI prompts, number 12).
- Weapon upgrades: weapons only or armour too, and does every weapon get its own special trait at +3?

## The masters

There is one master for the story and one for the design. `AGENTS.md` in the repo explains the rules. On Robb's
laptop they are in `private/`, which git ignores, because the repository is public:

- `private/story-bible.md`: people, events, chapters and secrets.
- `private/game-design-doc.md`: how the game plays, looks and grows.
- `private/new-canon.md`: write new decisions here. The two files above are copies, so don't edit them.
- `private/two_winters.md` and `private/boss_songs_v2.md`: newer boss song prompts.

If that folder is missing, ask Robb for it before writing story for chapter 4a or later.

## A good first message for Antigravity

> Read AGENTS.md and docs/dev/HANDOFF.md. Then look at why heroes are hard to see in Cinder Ward, show me
> screenshots of three spots, and suggest a fix before you change anything.
