# Hero side missions

One mission each for Sakura, Kuro and Volt. Each is offered only when that hero is one of the two you bring back to a finished ward ([party.md](party.md#a-side-mission-that-belongs-to-one-hero)). They're the darkest things in Act 1: nobody jokes at the end of one, and none of them is put right.

| Hero | Mission | Ward | State |
|---|---|---|---|
| Sakura | The Lamp at the Gate | Cinder Ward | built |
| Kuro | Thirty-Two | Ward-7 | not built yet |
| Volt | Good Morning, Nine | City Centre | not built yet |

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

## Pieces you can use again

- **StairBlock**: a flight of stairs, next to `SolidBlock` ([stage-editing.md](stage-editing.md)).
- **Drained** on a Hollow turns it grey. The colour comes back when it wakes.
- **StorySpot**: a place to press Up that a script switches on and off.
- **Needs Hero** on a `BuildingDoor`: it stays shut unless that hero is one of the two. **Needs Hero Until** names the quest that opens it for everybody.

## Still to come

Art and music: [hero_missions_art_prompts.md](../hero_missions_art_prompts.md). Test: `gate_steps_test`.
