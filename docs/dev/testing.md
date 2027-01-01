# Testing

The tests are small Godot scenes that load the game, play it with scripted
input, print `ok` or `FAIL` per check, and quit with exit code 1 if anything
failed. They run headless (no window) in a few seconds each, and GitHub runs
all of them on every pull request.

## Run them

From the repo root (use your Godot binary's path in place of `godot`):

```
godot --headless --path . --import          # once after pulling new assets
godot --headless --path . res://tests/smoke_test.tscn
godot --headless --path . res://tests/moves_test.tscn
godot --headless --path . res://tests/cinder_ward_test.tscn
godot --headless --path . res://tests/stage_mechanics_test.tscn
godot --headless --path . res://tests/hub_test.tscn
godot --headless --path . res://tests/title_screen_test.tscn
```

All at once, stopping at the first failure:

```
for t in tests/*_test.tscn; do godot --headless --path . "res://$t" || { echo "FAILED: $t"; break; }; done
```

You can also open a test scene in the editor and press **F6** to watch it
play out with a window; the results are printed in the Output panel.

## What each covers

| Test | Scene it loads | Checks |
|---|---|---|
| `smoke_test` | test room | walk, jump, short hop, both combos and an air attack on the dummy, taking a hit, beating the trooper, picking up and equipping gear (damage and lifesteal), XP sharing, level-ups and the cap, switching heroes |
| `wall_run_test` | test room | nobody runs on the spot: every hero, a trooper and Ignis stand still when pushing against a wall, and move off again when they turn away. Add `--fixed-fps 60` |
| `moves_test` | test room | Renji's specials: Flame Dash, dodge, guard and parry into the counter, ledge grab and climb, rising flame, falling ember, Ashfall, death |
| `combos_test` | test room | for all four heroes: mixed light/heavy branches (`L-H`, `L-L-H`, `L-L-L-H`, `H-L-*`), pause/delay combos (`L-L-pause-L`), air `L-H` dive cancels, and sprite frame validity. Add `--fixed-fps 60` |
| `combat_feel_test` | test room | for every hero: jumps are quick but as high and far as the levels need, and swings link into jumps, running and the next hit. Hits freeze and shudder, thrown enemies splat on walls and bowl others over. Add `--fixed-fps 60` |
| `staging_test` | every ward | in every cutscene, nobody stands inside or walks through a crate or a wall, everyone who walks has a floor, and no item lies at anybody's feet. Add `--fixed-fps 60` |
| `crouch_test` | test room | for every hero: down crouches and lets go again, a stick held down while running doesn't, trooper and drone shots, zealot pulses and chest-high beams pass over but aimed shots and beams along the floor don't, attacks and jumps from a crouch. Add `--fixed-fps 60` |
| `ledge_test` | test room | for every hero: only ledges right at the hands are grabbed, the hands hang on the ledge top, and `ledge_reach` matches the hand in the `ledge_grab` art |
| `damage_test` | every stage and side area, test room | with an hour's levels and armour every ward still hurts and the hero can die, and no enemy placed in a ward gets back up after it's beaten. Add `--fixed-fps 60` |
| `leveling_test` | every stage and side area | adds up the XP of each ward's enemies, boss and side quests, and checks the level each ward ends at, on the main path and doing everything |
| `cinder_ward_test` | Cinder Ward | the 440 m stage blocks and layout, the 3D set and lights load, every jump, rooftop chasm bridge, Flame Dash vault and Sakura Petal Jump loft on the route can be cleared, a hero fits under every platform, and no platforms cut into each other |
| `side_areas_test` | Cinder Ward | every alley leads in and out, every climb in the side areas, coming back after a fall, Renji's memory, four side quests and nine collectables, the side quest page |
| `thirty_two_test` | Ward-7 | Kuro's side mission: only offered with him, the workshop on foot, the Tailor's four styles (the last one is Kuro's alone), the bell, Tam (hitting him does nothing, blocking tires him), and the ward afterwards. Add `--fixed-fps 60` |
| `kuro_opens_up_test` | four wards, the bunker | Kuro stays cold until "Thirty-Two" is finished and opens up afterwards: his scenes with Astrella, her coming to find him, and where he is in the bunker. Add `--fixed-fps 60` |
| `good_morning_test` | City Centre | Volt's side mission: only offered with Volt, the shop and the works on foot, Ten (stops halfway, asks questions, is never destroyed), drawer nine, waking Edda, and the ward and the bunker afterwards. Add `--fixed-fps 60` |
| `gate_steps_test` | Cinder Ward | Sakura's side mission: only offered with her, the whole stair on foot, the Shepherd's hooks and its half-health scene, starting over, Nao, and the visits afterwards. Add `--fixed-fps 60` |
| `boss_entrances_test` | all five stages | every boss's entrance and its timing, the second try, the stagger bar, parries, the roll, the signs before a boss. Add `--fixed-fps 60` |
| `boss_progress_test` | five stages | a defeat or a loaded save brings each boss back to the middle of its fight with the right health, the healing items from the first try are back, one drink is free, Kuro and Volt leave the captain's roof. Add `--fixed-fps 60` |
| `boss_read_test` | test room | human bosses are as tall as the heroes, high swings pass over a crouch, mashing is turned aside and answered, a parry of that leaves the boss open, and long guarding gets a move that goes through it. Add `--fixed-fps 60` |
| `weakness_test` | all five stages | the parry bonus, critical hits, backstabs, supers, each stage boss's weak point, the finisher, the partner, the hint and the jump to the chorus. Add `--fixed-fps 60` |
| `heights_test` | Cinder Ward | the Cinder Stack, the Downworks and Kiln Heights: every jump, lift and drop, the optional sump fight, four side quests and six postcards. Add `--fixed-fps 60` to run it faster |
| `hero_secrets_test` | every ward | the gates only one hero opens: the wrong hero is turned away, the right move opens it, every hidden room and star path can be climbed, every Echo Shard is placed once, ward totals, the pause menu's ways in, and saving. Add `--fixed-fps 60` |
| `connections_test` | every stage and the bunker | the whole game hangs together: every door leads somewhere and back, every quest can be finished, everything in `data/` can be found, a second visit remembers the first, and every stage leads on to its next stage or to the bunker. It also lists music still to make |
| `contracts_test` | all five stages | nothing a Courier Board contract counts can be met or done before it's asked for, and the contract or a side quest that shares it opens it. Add `--fixed-fps 60` |
| `ward_doors_test` | every ward | every way from one ward to another, walked in both directions: shut on a new game, open when it should be, and arriving at the right spot. Add `--fixed-fps 60` |
| `ward_map_test` | every ward and the bunker | the map on Select and the minimap: every place is on it, none overlap, it only shows what's been seen, and a save brings it back. Add `--fixed-fps 60` |
| `playthrough_test` | title screen, Cinder Ward, the bunker | where the big systems meet: a new game, the opening, Sakura joining halfway through the first boss, the menus afterwards, the relay, the bunker, a second visit, and a save from before Sakura had to join. Add `--fixed-fps 60`. Without `--headless`, `-- out_dir` saves a picture of each step |
| `story_order_test` | the bunker and two wards | wards open one by one in story order and stay open: on the map, in old saves and after an update adds a chapter. Also going back to a finished ward, the way home, and the testing option. Add `--fixed-fps 60` |
| `return_visit_test` | the bunker and two wards | returning visits to cleared wards: Start / Halfway picker on the city map, midpoint spawning and skipped story beats, and safe, seedable enemy position randomisation. Add `--fixed-fps 60` |
| `ward7_test` | Ward-7 | the layout and 3D set, every jump to the relay including the moving platforms, the Flame Dash hut, falls, lasers, searchlights, and mission clear |
| `ward7_fights_test` | Ward-7 | the samurai's stance, the rail-lancer's aimed shot, and the whole relay captain fight with Kuro and Volt, including starting over |
| `city_centre_test` | City Centre | every jump and lift in the street, on the roofs and in the ten side areas, and that every line of talk fits its caption. Add `--fixed-fps 60` to run it faster |
| `city_centre_story_test` | City Centre | Chiyo's quest from start to end, that nobody can miss how it starts, the other ten side quests, the night market's stalls, both locked fights, Director Shirane, the broadcast, and coming back afterwards. Add `--fixed-fps 60` |
| `demo_end_test` | City Centre, the bunker, the title screen | the thank-you screen after the broadcast, that the mission is saved before it shows, both ways out of it, carrying on afterwards, and closing the game halfway through. Add `--fixed-fps 60` |
| `metro_areas_test` | Flooded Metro | every jump in the station and its four side places, star paths included, every line of talk fits its caption, a round trip through every door, all five side quests, and a fall in the water. Add `--fixed-fps 60` |
| `metro_fights_test` | Flooded Metro | the zealot and the chanter, weak points with Astral Sight, and the whole Arch-Cantor fight: the bells, starting over, the Choir rising, Astrella, and the way out. Add `--fixed-fps 60` |
| `ward3_areas_test` | Ward-3 | every jump on the main route and in the five side areas, the Time Scar's rules (pockets slow you and let go, hanging debris, pylons), nothing in it is violet, and the three side quests and both contracts. Add `--fixed-fps 60` |
| `ward3_fights_test` | Ward-3 | the containment squads and their canisters, the Containment Warden, and the whole fight with Chrono: his weak points, the pockets, the rift, starting over, and the relay afterwards. Add `--fixed-fps 60` |
| `dock19_areas_test` | Dock 19 | every jump on the docks and in Harbour Row, the Drydock, the Quarantine Sheds and the Harbour Light, a round trip through every door, all five side quests, and a fall in the water |
| `dock19_fights_test` | Dock 19 | the burner, the loader's charge, and the whole Ignis duel: he reads a repeated attack, the lock, the burning deck, Renji falling, and Sakura ending it |
| `stage_mechanics_test` | synthetic arena | new Cinder Ward gear (`Gale Edge`, `Runner's Visor`, `Surge Coil`), `FlameGate`, Petal Jump loft height, `ArcHazard` cycle, `PitZone` rescue and lethal falls, `AmbushArena` lock-in/clear/reset, and `StageLayout` export |
| `title_screen_test` | title screen | intro skip, controller start, menu navigation, options, New Game loads Cinder Ward |
| `save_test` | every stage and the bunker | everything the party has comes back, continuing at checkpoints and in side areas, damaged, newer and older saves, the slot screen, and that a new variable in `party.gd` isn't forgotten |
| `tutorial_test` | Cinder Ward | the film at the start and how it's skipped, every lesson in Noodle Street, the row of controls filling up, and the Hints option. Add `--fixed-fps 60` |
| `bunker_tutorial_test` | the bunker hub | every bunker tutorial lesson shows at its station, clears once performed, hides while panels/map/cutscenes are open, respects Tutorial hints, and every interactable action and pickup category resolves to a custom icon. Add `--fixed-fps 60` |
| `story_test` | every stage | every line of dialogue fits its box, stage directions make sense, nobody talks before joining, and both mid-fight arrivals play and can be skipped |
| `dialogue_editor_test` | catalog & temp copies | the Dialogue Editor plugin scans every dialogue source (scenes, hub talks, quests, scripts), filters and checks caption-box fit, and saves `.tscn` and `.tres` edits cleanly |
| `creator_studio_test` | catalog & temp copies | Creator Studio lists/creates/duplicates/validates quests, lore, collectables, items, consumables and heroes, maps audio tracks/SFX, round-trips Play Tester overrides into `Party`, generates side-area scenes, and builds Stage Palette nodes |
| `text_fit_test` | every menu and panel | every item, quest, note, collectable, area and boss name fits the box it's drawn in, and so does the combo counter |
| `sfx_test` | test room | every sound effect has a file, the Sound volume option reaches them, and jumping, landing, attacking, Flame Dash, blocking, getting hurt, respawning and the equipment menu play their sounds |
| `music_test` | title screen, Cinder Ward | crossfades on the Music bus, missing tracks are silent, loops and jingles, the title and every zone and the boss fight pick the right track, and the music comes back after dying in the quiet stretch before a boss |
| `hub_test` | the bunker hub | every room can be walked to, the climb to the hidden crawlspace, the hidden room, the drinks machine, everything that can be read, the shop, resting, who's at home, no hero switching, Lantern, the city map, picking who goes |
| `party_test` | test room | healing items (use, stacks, shop, revive), the use key, a fallen lead handing over to the next hero, and the checkpoint only when everyone is down |
| `input_test` | test room | the real buttons instead of scripted input: RT does its move for every hero, also while its key is stuck down or the trigger doesn't spring all the way back. Add `--fixed-fps 60` |
| `controls_test` | test room | changing buttons on the Controls screen with real key, mouse and controller events, swaps, what is kept between games, damaged settings, and that menus keep their own buttons. Add `--fixed-fps 60` |
| `kuro_volt_test` | test room | who may go on a mission, a side mission for one hero, and Kuro's and Volt's own moves: smoke, ambush, stars, beam, pulse, hover |
| `inventory_test` | test room | gear belongs to one hero at a time, enemies drop the right materials, a marked cache is found once, and the pause menu driven by its buttons |
| `switch_test` | test room | switching back and forth repeatedly, mid-air and mid-attack, without locking up |

When a test fails, the `FAIL` line says what. Run that one test again while
you fix it.

## Writing a test

Copy the closest existing test (`.gd` and `.tscn`) and rename both. The
pattern:

```gdscript
extends Node

var failures: Array[String] = []
var input := ScriptedInput.new()
var hero: HeroController


func _ready() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _run() -> void:
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input            # the test now controls the hero
	await frames(20)

	input.axis = 1.0              # hold right
	await frames(30)
	input.axis = 0.0
	input.tap(&"attack_light")    # one press
	input.press(&"guard")         # hold until release(&"guard")
	await frames(10)
	check(hero.state == HeroController.State.GUARD, "guard goes up")

	print("%d failure(s)" % failures.size())
	Engine.time_scale = 1.0       # in case a hit-stop was running
	get_tree().quit(1 if failures.size() > 0 else 0)
```

Tips:

- Count time in **physics frames** (60 per second).
- Gameplay input goes through `ScriptedInput` (`axis`, `tap`, `press`,
  `release`). For **menus**, the safest way is to send real input events with
  `Input.parse_input_event` (see `title_screen_test.gd`); `Input.action_press`
  works for some screens but not ones that read `_input` /
  `_unhandled_input` events.
- `Party` is global and keeps its state between scenes; call `Party.reset()`
  at the start if your test depends on a fresh party.
- Teleport the hero (`hero.global_position = ...`) to skip to the part you're
  testing, like `cinder_ward_test` does for each jump.
- Add the new test to `.github/workflows/smoke-test.yml` as another step, so
  CI runs it.

## Screenshots

For looking at changes without playing, there are capture scripts (need a real
display, not `--headless`):

```
godot --path . --script res://tools/godot/capture_level.gd -- /tmp/shots 260,0 4350,150
godot --path . --rendering-driver opengl3 --script res://tools/godot/capture_title.gd -- /tmp/title
```

The numbers are hero positions (x,y in game pixels) to take a shot from.

To look over a whole ward, photograph every screen of it, side areas included, with its
people, enemies and pickups standing where they start:

```bash
godot --path . --fixed-fps 60 --script res://tools/godot/capture_ward.gd -- ward7 /tmp/ward
```

`tools/godot/audit_placement.gd` measures instead of drawing. It lists things in thin air,
inside something solid or on top of each other, and ledges too low to walk under. Drones and
presses are in the list too, so look at the place before you move anything.
