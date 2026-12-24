# Hero side missions

One mission each for Sakura, Kuro and Volt. Each is offered only when that hero is one of the two you bring back to a finished ward ([party.md](party.md#a-side-mission-that-belongs-to-one-hero)). They're the darkest things in Act 1: nobody jokes at the end of one, and none of them is put right.

| Hero | Mission | Ward | State |
|---|---|---|---|
| Sakura | The Lamp at the Gate | Cinder Ward | built |
| Kuro | Thirty-Two | Ward-7 | built |
| Volt | Good Morning, Nine | City Centre | built |

## The Lamp at the Gate

Finish Cinder Ward, bring Sakura back, and walk past the market to the stone stair at the far end (x 16340). Sakura stops there.

1. **The stair.** Twenty-six Hollows stand on it, all facing the gate of Sakura's family. They've waited three years to be let in.
2. **The notice.** Archon will clear the steps tonight. The family asked for it.
3. **Nao and Teo** are at the top. Sakura told Nao to come to her gate if anything bad ever happened.
4. **The Shepherd** comes to collect them. Nobody is ever lost, whatever the player does.
5. **The clip.** Sakura gives Nao's hair clip back, and Nao wakes. Teo doesn't. Sakura cuts the lamp down.

Then it changes a little with each visit: leave soup, take the empty bowl back, and the visit after that the clip is on the bottom step.

**What it hides:** the order says "under the usual arrangement". That's the only clue in Act 1 that the family deals with Archon regularly. Sakura thinks they were frightened. Don't add another.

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

## Thirty-Two

Finish Ward-7 and bring Kuro back. Near the start of the rooftops he stops and listens (x 270).

1. **The water tank.** Lio's cousin Tam, fifteen, bought a cheap set of reflexes to feed the family. Now his feet run without him, and there's a small hop in the step.
2. **The hatch** with the thimble on it (x 6340, on the slaughterhouse roof) goes down to the Tailor's. Turning lamps, shelves to stand under, and thirty-one strands on hooks.
3. **The Tailor** wears Kuro's uncle, aunt and grandmother, one after another. Each time one breaks, Kuro says who it was.
4. **The box by the lift.** A child's practice bell with silk round the tongue: Suzu, Kuro's sister, nine. There are thirty-two.
5. **The high roof.** Tam can't be beaten by hitting him. Kuro blocks until he's out of breath.
6. **The form.** Kuro asks for it once more, corrects the left foot, says good night, and cuts it out.

Afterwards Tam and Lio are at the water tank, anybody can go down the hatch, and Kuro says a new number in the bunker (`data/hub/kuro.tres`).

**What it hides:** what Tam carries is movement, never memory. The mission says nothing about anybody from Kuro's clan being alive. Keep it that way.

### Where things are

| To change | Open |
|---|---|
| Kuro listening, Lio, Tam running past, the visit afterwards | `Quests` and `Stage/Story` in `scenes/levels/ward7.tscn` |
| The workshop, the hall, the roof, and their scenes and lines | `scenes/areas/ward7_tailor.tscn` |
| What the box and the last scene do | `scripts/world/side/thirty_two.gd` (on `Stage/Quests/Run`) |
| The Tailor's health and damage | `scenes/enemies/tailor.tscn`, moves in `scripts/enemies/tailor.gd` |
| Tam's breath, and what tires him | `scenes/enemies/tam.tscn` (Max Hp is breath), `scripts/enemies/tam.gd` |
| The 3D set | `tools/blender/build_ward7_tailor.py` |

### The two fights

The Tailor: **Genzo** hardly feels hits from the front and turns round slowly. **Ise** keeps away and throws, and can't throw at somebody next to her. **Haru** disappears and always comes back on your left.

Tam: a swing that is blocked costs him 8 breath, a parry 13, a miss 5. Hitting him gives him 3 back. He slows down as it goes. Only Kuro fights, and nobody can be switched in.

Tuned with the bots, party at level 13, three fights each. The Tailor: a careful player wins in about 90 seconds, a sloppy one wins two in three. Tam: a careful player needs about 35 seconds, a sloppy one often loses the first time. Neither has been tuned by hand.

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
