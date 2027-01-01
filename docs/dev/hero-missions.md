# Hero side missions

One mission each for Sakura, Kuro and Volt. Each is offered only when that hero is one of the two you bring back to a finished ward ([party.md](party.md#a-side-mission-that-belongs-to-one-hero)). They're the darkest things in Act 1: nobody jokes at the end of one, and none of them is put right.

| Hero | Mission | Ward | State |
|---|---|---|---|
| Sakura | The Lamp at the Gate | Cinder Ward | built |
| Kuro | Thirty-Two | Ward-7 | built |
| Volt | Good Morning, Nine | City Centre | built |

While in a cleared ward with a waiting or active character quest, `WardAtlas.hero_quest_target()` resolves the next objective directly from the live scene and routes through `BuildingDoor` links when the target sits in another area. `HeroQuestTracker` shows the current step with a live directional arrow and distance or next doorway label, `Minimap` clamps a pulsing chevron to its border when off-screen, and `WardMap` marks the target with a pulsing hero-accent beacon. Test: `hero_quest_direction_test`.

## The Lamp at the Gate

Finish Cinder Ward, bring Sakura back, and walk past the market to the stone stair at the far end (x 16340). Sakura stops there.

1. **The stair.** Twenty-six Hollows stand on it, all facing the gate of Sakura's family. They've waited three years to be let in.
2. **The notice.** Archon will clear the steps tonight. The family asked for it.
3. **Nao and Teo** are at the top. Sakura told Nao to come to her gate if anything bad ever happened.
4. **The Shepherd** comes to collect them. Nobody is ever lost, whatever the player does.
5. **The clip.** Sakura gives Nao's hair clip back, and Nao wakes. Teo doesn't. Sakura cuts the lamp down.

Then it changes a little with each visit: leave soup, take the empty bowl back, and the visit after that the clip is on the bottom step.

**What it hides:** the order says "under the usual arrangement". That's the only clue in Act 1 that the family deals with Archon regularly. Don't add another.

**What Sakura believes afterwards:** the whole house was in on clearing the steps. Her mother keeps the gate shut, and nobody comes out. Nothing in Act 1 may tell her, or the player, anything else about them.

### Where things are

| To change | Open |
|---|---|
| The stair, people, scenes and lines | `scenes/areas/cinder_gate_steps.tscn` |
| The lamp, waking Nao, what's different on later visits | `scripts/world/side/gate_steps.gd` (on `Stage/Quests/Gate`) |
| The Shepherd's health, damage and timing | `scenes/enemies/shepherd.tscn`, moves in `scripts/enemies/shepherd.gd` |
| The rail, the hooks and the half-health scene | `scripts/enemies/shepherd_fight.gd`, `shepherd_hook.gd` |
| What each person repeats | **Line** on each node in `People` |
| The 3D set | `tools/blender/build_gate_steps.py` |

### The Shepherd

It lifts people on to a rail over its back. While anybody hangs there, hits do 50%, 35% or 25% of their damage. Cut the hooks with any attack, and it reels when the last one is cut. At half health it stops for the scene at the gate and takes Teo.

Tuned with the bots in `tools/godot/boss_bench.gd` (party at level 12, three fights each). A careful player wins in about 105 seconds, a sloppy one in about 115, and somebody who only mashes wins about two in three with a hero down. It hasn't been tuned by hand.

### Marks it leaves

`gate_asked`, `gate_foot`, `gate_order`, `gate_nao_found`, `gate_shepherd`, `gate_nao_awake`, `gate_soup`, `gate_bowl`. All are saved with everything else in `Party`.

## The painted scenery

Robb painted the walls, floors, furniture and backgrounds of all three missions. The sheets are in `art_source/tilesets/missions/`.

- **To change a picture:** save the new sheet over the old one and run `python3 tools/slice_mission_sets.py`. It cuts the sheets up, removes the background colour and writes `assets/textures/missions/`. Nothing else is needed.
- **To change a size:** change the number beside the piece's name in that script (metres, next to a hero of 1.8), run it, then run the Blender build of the place it's in.
- **To move something or add another:** the builds place them with `mp.prop(b, name, x, z, y)`: along, up, and how far back. `mp.wall` covers a wall with a painting that repeats. Both are in `tools/blender/mission_props.py`.

| Place | Build |
|---|---|
| The gate steps | `tools/blender/build_gate_steps.py` |
| The Tailor's, the long hall, the high roof | `tools/blender/build_ward7_tailor.py` |
| The shop, the works, the paint rooms | `tools/blender/build_centre_works.py` |

White and cream things turn into plain white under a strong lamp. Give them a darker `col` rather than turning the lamp down.

Dock 19's sheets are cut by `tools/slice_dock19.py`, the alleys' by `tools/slice_alleys.py`, and the three skies by `tools/slice_skies.py`.

## Thirty-Two

Finish Ward-7 and bring Kuro back. Near the start of the rooftops he stops and listens (x 270).

1. **The water tank.** Lio's cousin Tam, fifteen, stole a pair of reflex braces to sell. He put them on to see if they worked, and now his feet run without him. There's a small hop in the step.
2. **The hatch** with the thimble on it (x 6340, on the slaughterhouse roof) goes down to the Tailor's. Turning lamps, shelves to stand under, and thirty-one strands on hooks.
3. **The Tailor** wears Kuro's uncle, aunt and grandmother, one after another. Kuro feels nothing about any of them, and says why.
4. **Suzu.** The last style has the hop in it. Kuro remembers the long hall: teaching a younger sister to use an old rig that always fired before she did. She was the only person Kuro cared about. Kuro thought she died in the raid. She didn't. The clan was brought here alive, all thirty-two, and the Tailor took each of them apart piece by piece, with a question about the clan's techniques for every piece. The others lasted days. Suzu lasted two winters, and lied about the footwork all the way.
5. **Kuro loses it**, sends the other one out, and doesn't stop when the Tailor does. When Kuro does stop, a light gets up from the Tailor and goes to the box, step, step, hop. Nobody else sees it.
6. **The box by the lift.** The rig, and her practice bell with the silk taken off, so that it would be heard. Kuro slept on the roof above her once and took it for a loose tile. Then the night of the raid: she crosses the hall without a sound, and Kuro isn't there to hear it.
7. **The high roof.** Tam can't be beaten by hitting him. Kuro blocks until he's out of breath.
8. **The form.** Kuro asks for it once more, corrects the left foot, and for a moment it's Suzu standing there. Then Kuro cuts the braces off.
9. **The goodbye.** Kuro sits with the lights of Ward-7 and rings the bell, and what is left of Suzu comes to see them too. Kuro smiles, says her name out loud, and she does the whole hall without a sound.

Afterwards Tam and Lio are at the water tank, anybody can go down the hatch, and Kuro talks about Suzu in the bunker (`data/hub/kuro.tres`).

**What it changes:** Kuro. Until this is finished he stays cold to the crew and avoids Astrella, for the whole game. Afterwards he is a little warmer, and it should stay subtle ([his arc](../story/voices.md#kuro-the-mentor)):

- He sits down with the others in the bunker (`Scenes/KuroSitsDown` in `scenes/hub/safehouse.tscn`), his mat moves from the wall to the sofa, and he and Sakura have new things to say (`data/hub/`).
- His banter in the wards has a second version. Search the scenes for `?thirty_two`.
- Astrella is gentle with him in the metro (**Warning** on `ChoirTrap`), on the pier (`PierAstrella` in Dock 19) and over the city (`RoofAstrella` in the City Centre). Before, he gets away from her. After, he stays and she is happy for him.
- If they had already met, she comes to find him the next time he's out: `scenes/story/astrella_glad.tscn`, placed by the hatch and at the start of Ward-7, the metro, Dock 19 and the City Centre. It plays once, and not if she has been glad already (the mark `astrella_kuro_glad`).

Her hints never say what hurts him. Test: `kuro_opens_up_test`.

**The number:** Kuro says thirty-one names in the morning, there and in the bunker after Dock 19, because one of them is too hard to say. There were always thirty-two.

**Who paid:** Voss. The clan used to kill his business and political enemies for him, and never asked who was paying. Then they were loose ends, so he hired the Tailor to get rid of them. What they knew was the Tailor's to keep.

**How dark it gets:** what was done to Suzu and the others is only ever told, in the Tailor's polite shop talk, the labels, the order book and what Kuro works out. It is never shown. Keep it that way: it's worse in the player's head.

**Is she really there?** Nobody says, and the game mustn't answer. Only Kuro sees her, and she says nothing Kuro couldn't have imagined. She never explains where she is or how. That keeps the shock of chapter 6, where Vex turns out to have real memories in him, for chapter 6.

**What it hides:** what Tam and the Tailor carry is movement, never memory. Keep it that way.

**Nobody comes back.** All thirty-two are dead, Suzu included, and no later chapter may undo it (Robb). Vex, in chapter 6, is a stranger who carries some of the clan's memories. He isn't one of them.

### Where things are

| To change | Open |
|---|---|
| Kuro listening, Lio, Tam running past, the visit afterwards | `Quests` and `Stage/Story` in `scenes/levels/ward7.tscn` |
| The workshop, the hall, the roof, and their scenes and lines | `scenes/areas/ward7_tailor.tscn` |
| The two memories of the hall, the red light, the last scene | `scripts/world/side/thirty_two.gd` (on `Stage/Quests/Run`) |
| What is said in the Tailor's fight, and how much stronger Kuro gets | `Stage/Quests/TailorFight` in the same scene (**Her**, **Fury**) |
| The Tailor's health and damage | `scenes/enemies/tailor.tscn`, moves in `scripts/enemies/tailor.gd` |
| Tam's breath, and what tires him | `scenes/enemies/tam.tscn` (Max Hp is breath), `scripts/enemies/tam.gd` |
| The 3D set | `tools/blender/build_ward7_tailor.py` |

### The two fights

The Tailor: **Genzo** hardly feels hits from the front and turns round slowly. **Ise** keeps away and throws, and can't throw at somebody next to her. **Haru** disappears and always comes back on your left. **Suzu** is two quick cuts, a hop and a late one: hit her in the hop and the Tailor reels. Kuro says so in the memory. That part is Kuro's alone. Hits count 1.4 times, and blows hurt but don't stop anything (`fury` in `hero_controller.gd`). After a defeat the long scenes aren't played again.

Tam: a swing that is blocked costs him 8 breath, a parry 13, a miss 5. Hitting him gives him 3 back. He slows down as it goes. Only Kuro fights, and nobody can be switched in.

Tuned with the bots, party at level 13, three or four fights each. The Tailor: a careful player wins in about 80 seconds, a sloppy one wins about half. Tam: a careful player needs about 35 seconds, a sloppy one often loses the first time. Neither has been tuned by hand.

### Marks it leaves

`tw_asked`, `tw_lio`, `tw_seen`, `tw_shop`, `tw_racks`, `tw_tailor`, `tw_bell`, `tw_done`.

## Good Morning, Nine

Finish the City Centre and bring Volt back. By the big screens at Hikari Crossing (x 1580) an advert for household androids stops her. It has her hands.

1. **Polite Company**, a shop on the ground floor of the Silver Arcade. The goods lift says "Welcome back, Nine."
2. **The works**, under it: trays of hands, a belt of faces, and eight units on hooks. Each one is stamped "Fault: asks questions". There's a ninth hook.
3. **The school.** Volt was taught here to pick who wouldn't be missed. She was good at it. It's the room Lantern got her out of.
4. **The Paint Room.** Edda Marsh painted the faces, all of them her daughter's. Edda is Hollow. She complained when Nine was fitted with a limiter, so her name went on the clinic's list, and Unit Nine approved it in 0.4 seconds.
5. **Ten** has the job now. She starts to ask questions too. Nobody destroys her.
6. **Drawer nine** holds Volt's first year: 412 good mornings. They can't be copied, only moved.
7. **Volt gives them to Edda**, and Edda wakes. Volt has none of them left.

Afterwards the works are dark, Ten sits by the bench, and Edda lives in the bunker. Talk to Edda first, and Volt has something new to say later.

**What it says about Volt:** she was made, and was never a person before that. The daughter in the photograph is only where the face came from. Volt's memories of Edda stay gone until much later in the story, so nothing before then may give one back.

**What it hides:** Lantern has been in one room of the works, and changes the subject. Leave it at that.

### Where things are

| To change | Open |
|---|---|
| Volt and the advert | `Stage/Quests/VoltAtTheScreens` in `scenes/levels/city_centre.tscn` |
| The shop door | `ShopDoor` in `scenes/areas/centre_silver_arcade.tscn` |
| The shop, the works, the memory, and their scenes and lines | `scenes/areas/centre_works.tscn` |
| The drawer, the memories going across, the lights | `scripts/world/side/good_morning.gd` (on `Stage/Quests/Run`) |
| Ten's health and damage | `scenes/enemies/ten.tscn`, moves in `scripts/enemies/ten.gd` |
| What Ten asks | **Questions** on `Stage/Quests/TenFight` |
| Edda and Volt in the bunker | `data/hub/edda.tres`, `data/hub/volt.tres` |
| The 3D set | `tools/blender/build_centre_works.py` |

### Ten

She has Volt's moves. When she rises to read the list, each line falls where you'll be in 0.4 seconds, so turn round. The red flash can't be guarded. From half health she stops now and then to ask something, and that's the time to hit her.

Tuned with the bots, party at level 15, three fights each. A careful player wins two in three, in about two minutes, a sloppy one wins one in three, and mashing loses. She hasn't been tuned by hand. If she's too hard, turn **Power** down first: at 2.6 all of those players won.

### Marks it leaves

`gn_asked`, `gn_shop`, `gn_mould`, `gn_eight`, `gn_school`, `gn_edda`, `gn_list`, `gn_ten`, `gn_morning`, `gn_done`.

## Pieces you can use again

- **SideFight**: moves a boss fight that sits in a side area into place (`scripts/world/side/side_fight.gd`).
- **Passerby**: somebody drawn in 2D who is there after one mark and gone after another.
- **Any Pair** on a `StoryScene`: for places the crew comes back to. Whoever is at home speaks on the comm, and `RENJI: ... || SAKURA: ... || VOLT: ...` gives the line to whoever is along. `||` works in a quest giver's lines too.
- **scale** in a sheet's `anims.json`: draws that person smaller or larger.

- **StairBlock**: a flight of stairs, next to `SolidBlock` ([stage-editing.md](stage-editing.md)).
- **Drained** on a Hollow turns it grey. The colour comes back when it wakes.
- **StorySpot**: a place to press Up that a script switches on and off.
- **Needs Hero** on a `BuildingDoor`: it stays shut unless that hero is one of the two. **Needs Hero Until** names the quest that opens it for everybody.

## Still to come

Art and music: [hero_missions_art_prompts.md](../hero_missions_art_prompts.md). The boss songs and their words: [hero_missions_music_prompts.md](../hero_missions_music_prompts.md). Tests: `gate_steps_test`, `thirty_two_test`, `good_morning_test`.
