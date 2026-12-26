# Cinder Ward enemies and the Archon Escort

The Cinder Ward roster from the [vertical slice plan](https://claude.ai/artifact/Vs3p43vPKw1YVjwjsX1zHm): four Archon Syndicate enemy types, the Hollows, and the two-phase Archon Escort boss in the rail tunnel. Each enemy teaches one answer: close the distance, break the shield, or punish. The sprites are Robb's Nano Banana 3 sheets (prompts in [enemy_sprite_prompts.md](enemy_sprite_prompts.md)), kept in `art_source/enemies/<id>/` and packed with `tools/pack_hero_sheets.py`. The van is the 3D Blender kit model. `tools/build_placeholder_sprites.py` no longer touches them; it still writes the old Lodestone cut-outs if run, so don't run it for enemies.

![Noodle Street: an Aegis trooper, a combat drone and a rifle trooper](images/cinder_ward/enemies_street.png)

## The Phase-Weave Aegis

Bullets die on Aegis fields, so blades and fire are the answer. An Aegis soaks hits from the front (or from every side, if the enemy has a full shell). Ordinary hits wear it down. A hit that **breaks Aegis** shatters it at once and drops the enemy into a long stagger where it takes 30% more damage. The field comes back a few seconds later.

Moves that break Aegis: Renji's heavy, rising launcher, Flame Dash, rising flame, falling ember, Ember Counter and Ashfall; Sakura's heavy and rising. Set it per move with `breaks_aegis` on an `AttackData`.

## Roster

| Enemy | Where | What it does | The answer |
|---|---|---|---|
| **Archon trooper** (64 px) | everywhere | Baton up close; rifle variant fires 3-round pulse bursts from range. Its forearm Aegis snaps on when you're close and drops while it swings. | Bait the swing, or break the Aegis. Guard blocks bolts; parrying one staggers the shooter. |
| **Riot trooper** (72 px) | tunnel mouth, rooftop | A tall front Aegis wall, baton jab, and a telegraphed shield charge. Turns slowly. | Jump over and hit its back, or break the wall (long stagger). |
| **Combat drone** (32 px) | street, yard, shaft | Hovers to the side of you and fires a slow bolt. When hit, it dives at you and crashes. | Air attacks and launchers; finish it while it lies sparking. |
| **Exo-bruiser** (96 px) | tunnel, before the boss | Heavy armour: doesn't flinch, can't be launched. Haymaker, ground slam with shockwaves both ways, and a red-flashing grab. | Parry the haymaker, jump the shockwaves, dodge the grab (it goes through guard). |
| **Hollows** | Noodle Street, yard, tunnel mouth | Not enemies. They stand in the rain repeating the last thing they were saying. | Story and tone. Can't be hurt. |

A **red flash** during a wind-up means the move can't be guarded or parried.

## Boss: the Archon Escort

Passing the trigger in the rail tunnel closes the arena and locks the camera. The first time there is an entrance scene; the name lands as the song kicks in. If you fall you start just before the arena, at the last part you reached (the van, the van after Sakura arrives, or the sergeant). The rules every boss shares are in [dev/boss-fights.md](dev/boss-fights.md).

![The mag-van arrives](images/cinder_ward/boss_van.png)

**Phase 1, the mag-van** (3D, the Blender kit's `mag_van.glb`, driven in real time). It's a grav truck: no wheels, it floats on four grav pods with a gap under the body, bobs as it cruises, throws a cyan lift field onto the floor, and its rear thrusters flare when it revs and rams. When it crashes the body swaps to `mag_van_wreck.glb` (dead, grounded pods, burnt paint). Its picture is `assets/textures/cinder_ward/mag_van.png` ([how to repaint it](mag_van_art_prompt.md)). Its weak point is the Aegis projector on the roof, under a Phase-Weave dome.

- **Arrive:** grinds in from the dark and drops two troopers out the back.
- **Cruise:** rolls along the rail while the roof turret fires 3-shot bursts. The turret is its own 3D piece (`kit/mag_van_turret.glb` + `kit/mag_van_barrel.glb`): the housing swivels to track the hero, the barrel tilts, a red eye marks it, and each shot flashes at the muzzle.
- **Rev and ram:** headlights strobe and the horn blares, then it charges the length of the arena. Contact launches you. Get on the maintenance ledge or the van's roof, or Flame Dash through it.
- **Stunned:** after a ram it sits against the buffer with its dome down. That's the opening.
- **Deploy:** drops another trooper every second ram (never more than two at once).
- **The dome:** Flame Dash (or any Aegis-breaking hit) knocks it down for 3.4 seconds. Its hitbox is exactly the half-dome drawn on the roof (`MagVan.dome_polygon()`, radius `DOME_RADIUS`); with the dome down only the projector itself (`PROJECTOR_SIZE`) can be hit. Turn on `Combat.debug_draw` to see it outlined in red. The roof is a platform you can stand on; a launcher reaches the projector from the ground too.
- **Turret cut:** at half health the fight stops for a scene: Sakura arrives, joins the party, and cuts the turret's rifle in half, as in episode 1. The barrel snaps off and falls as a Jolt rigid body, leaving a sparking stump.
- **After the turret:** it rams twice in a row, and it lifts off its pods and drops, sending a shockwave each way. Jump those, or be on the roof.
- **Crash:** with the projector gone, the van slides back off the track against the wall, shedding armour plates (3D rigid bodies on Jolt). It stays there as background: nothing to climb over.

![The van crashes and sheds debris](images/cinder_ward/boss_van_crash.png)

**Phase 2, the Escort Sergeant** (2D, 120 px), the van's commander, fought in the wreck's headlights. Heavy armour and a tall front Aegis.

| Move | What it does |
|---|---|
| Baton string | Three hits; the third launches. |
| Shield bash | Armoured lunge behind the Aegis. **His weak point:** if it hits nobody, the shield is out of the way for a moment. |
| Shock slam | Overhead slam; a shockwave runs along the floor (jump it). |
| Sidearm | Three pulse-pistol shots when you keep your distance. |
| Grab | Red flash: goes straight through a guard. Roll it. |
| Riposte | Mash light hits into his Aegis three times and he counters instantly. |
| Overcharge | Once, below 45% HP: roars, his Aegis refills, a trooper drops from the van, and everything gets faster. Adds the **arc sweep**, a long electrified dash slash. |
| Last stand | Below 25%: three shock slams in a row. |

Two heavies (or Flame Dashes) break his Aegis and stagger him for 2 seconds. When he's beaten he goes down on one knee (no one dies in Chapter 1), the last trooper runs for the dark, the data drive is recovered, and he drops the **Aegis Shard** accessory (+3 defence, +10 HP).

![The Escort Sergeant](images/cinder_ward/boss_sergeant.png)

## Code map

```
scripts/enemies/enemy.gd           base: HP, Aegis, hit reactions, drops, timed moves
scripts/enemies/enemy_move.gd      one move: windup -> active -> recovery, in seconds
scripts/enemies/bolt.gd            pulse bolts and floor shockwaves
scripts/enemies/trooper.gd         baton, rifle, Aegis up close
scripts/enemies/riot_trooper.gd
scripts/enemies/combat_drone.gd
scripts/enemies/bruiser.gd
scripts/enemies/hollow.gd
scripts/enemies/mag_van.gd         boss phase 1 (3D model, roof platform, projector)
scripts/enemies/escort_sergeant.gd boss phase 2
scripts/enemies/archon_escort.gd   the fight: arena, phases, troopers, debris, reset
scripts/ui/boss_bar.gd             bottom-centre boss name and HP bar
scripts/fx/sakura_wave.gd          the turret-cutting crescent
art_source/enemies/<id>/manifest.json   how tools/pack_hero_sheets.py packs final sheets
```

Moves are timed in seconds, not frames, so a final sheet with a different frame count plays without code changes. During a wind-up the game plays `<move>_windup` if the sheet has it, or holds frame 1 of `<move>`. An animation the sheet lacks falls back to a close one (`stagger` to `hurt`, `guard` to `block` to `idle`, unknown attacks to `attack`).

Tuning lives at the top of each script (moves) and in the scene exports (HP, speed, Aegis, sight range). The arena's edges and trigger are under `boss_arena` in `levels/cinder_ward/layout.json`. The van's wreck collider is the `van_wreck` solid; it has `"live": true`, so the Blender build leaves the 3D wreck out and the boss van takes its place.

## Physics

3D physics runs on **Jolt** (`physics/3d/physics_engine` in `project.godot`, built into Godot 4.4+). It drives the van's debris now, and is the engine for ragdolls and destructible props later. 2D gameplay (heroes, enemies, platforms) stays on Godot's 2D physics; Jolt is 3D only.

## Tests

- `godot --headless --path . res://tests/enemies_test.tscn`: Aegis glance and break, rifle bolts, guard vs bolts, riot wall, drone dive, bruiser armour and grab, shockwaves, Hollows.
- `godot --headless --path . res://tests/boss_test.tscn`: the whole fight, including landing on the van roof and Flame Dashing the dome with real inputs, the turret cut, rams, debris on Jolt, the sergeant's Aegis and overcharge, the arena opening, and the reset on death.
- Screenshots: `xvfb-run godot --path . --rendering-driver opengl3 res://tools/godot/capture_boss.tscn -- /tmp/cap`.

## Attack lighting and particles

Every attack in the game, hero or enemy, goes through `scripts/fx/attack_fx.gd` (`AttackFx`):

- **Swing:** when a hitbox goes live, a glow fills the arc and streaks and embers fan out in the attack's colour (the hero's accent, or the weapon's element). Heavy, launching and Aegis-breaking moves are bigger.
- **Impact:** a hit that lands flashes light, throws sparks away from the attacker, leaves drifting embers and a shock ring. It scales with damage.
- **Guard impact:** blocks, parries and Aegis glances get a cooler, sharper burst.
- **Muzzle and bolts:** every shot flashes at the muzzle, and the bolt carries its own light through the level.
- **Flame Dash** carries a light with the hero for the whole dash. **Sakura's Wave** lights the tunnel as it flies.

Each light is a `PointLight2D` for the sprites, an `OmniLight3D` in the 3D set for the buildings and street (the level puts `Set3D` in the `set_3d` group; 40 px = 1 m), and a soft additive halo. Set `AttackFx.enabled = false` to switch all of it off. Godot docs: [2D lights](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html), [2D particles](https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html).

Screenshots: `godot --path . --rendering-driver opengl3 res://tools/godot/capture_attack_fx.tscn -- out_dir`.

![Heavy hit](images/cinder_ward/attack_fx_heavy.png)
![Flame Dash](images/cinder_ward/attack_fx_flame_dash.png)

## Menus

Menu accept and back are Enter / Space / gamepad A and Esc / Backspace / gamepad B (`ui_accept` and `ui_cancel` in Project Settings > Input Map). The equip menu shows "Equipped ..." when an item goes on.
