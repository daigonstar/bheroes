extends Node
## Headless test for saving: everything the party has comes back, every
## checkpoint and side area can be continued from, damaged, newer and older
## saves are handled, and every save in tests/saves/ still loads in full.
##   godot --headless --path . res://tests/save_test.tscn
##
## Before a release, keep a save of that version, so later updates are tested
## against it (docs/dev/saving.md):
##   godot --headless --path . res://tests/save_test.tscn -- keep 0.2.0

const DIR := "user://test_saves"
const OLD_SAVES := "res://tests/saves"
## Variables in party.gd that a save leaves out on purpose. If this test sent
## you here: should your new variable still be there after quitting? If yes, add
## it to save_state() and load_state() in party.gd. If no, add its name here.
const NOT_SAVED: Array[String] = [
	"roster", "items", "consumables", "lore_items", "quests", "collectables", "materials", "weapon_parts",  # loaded from data/
	"_hp",  # everyone is healed on loading
	"fresh",  # only marks gear as NEW until the game is closed
	"_unknown",  # goes back into the lists it came from
	"_volt_word",  # only finds her name in text
]

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wait_for_scene(path: String) -> bool:
	for i in 600:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now and now.scene_file_path == path and now.is_node_ready():
			return true
	return false


func clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


func write(slot: int, text: String, ending := "") -> void:
	var f := FileAccess.open(Saves.path_of(slot) + ending, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## A party that has done everything there is.
func fill_party() -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	for id: StringName in Party.items:
		Party.give(id, false)
	for id: StringName in Party.lore_items:
		Party.discover_lore(id)
	for id: StringName in Party.collectables:
		Party.mark(id)
	Party.mark(&"a_mark_with_no_file")
	var last := &""
	for id: StringName in Party.quests:
		Party.start_quest(id)
		for step: QuestStep in Party.get_quest(id).steps:
			for need in step.needs:
				Party.mark(need)
		last = id
	for id: StringName in Party.quests:
		if id != last:  # one is left open
			Party.finish_quest(id)
	for m in MissionData.all():
		Party.clear_mission(m.scene)
	Party.add_supply(&"phoenix_ampoule", 2)
	Party.gain_xp(500)
	Party.credits = 1234
	Party.meal_buff = &"pepper_broth"
	Party.soaked = true
	Party.equip(&"renji", &"weapon", &"stormfang")
	Party.equip(&"renji", &"body", &"ward_coat")
	Party.equip(&"sakura", &"acc2", &"lucky_egg")
	Party.add_material(&"aegis_glass", 7)
	Party.upgrade_weapon_part(&"renji", &"blade")
	Party.give_weapon_part(&"ember_tassel")
	Party.equip_weapon_part(&"renji", &"charm", &"ember_tassel")
	Party.quick_item = &"phoenix_ampoule"
	Party.set_main(&"sakura")
	Party.lead = Party.get_hero(&"sakura")


## A save as text, so two can be compared.
func party_text() -> String:
	return JSON.stringify(Party.save_state(), "", true)


func check_party() -> void:
	print("The party")
	var state := Party.save_state()
	for p in (Party.get_script() as Script).get_script_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			check(state.has(p.name) or NOT_SAVED.has(p.name), "party.gd's %s is saved, or left out on purpose (see NOT_SAVED in this test)" % p.name)
	Saves.new_game(1)
	fill_party()
	var before := party_text()
	var hp := Party.max_hp_of(&"renji")
	check(Saves.save_now(), "a save is written")
	Saves.new_game(2)
	check(Party.credits == 0 and Party.keepsakes.is_empty() and Party.lead.id == &"renji", "a new game starts from nothing")
	check(Saves.info(1).state == Saves.Slot.OK and Saves.info(2).state == Saves.Slot.EMPTY, "and leaves the other slot alone")
	check(Saves.load_game(1) != "", "the save loads")
	check(party_text() == before, "everything comes back the same")
	check(Party.max_hp_of(&"renji") == hp and Party.get_hp(&"renji") == hp, "with the same max HP, healed")
	check(Party.equipped(&"renji", &"weapon").id == &"stormfang" and Party.equipped(&"sakura", &"acc2").id == &"lucky_egg", "wearing the same gear")
	check(Party.levels[&"renji"] is int and Party.credits is int, "numbers are whole again")
	Party.main_hero = &"renji"


func check_files() -> void:
	print("Files that aren't as they should be")
	clean()
	Saves.new_game(1)
	Party.credits = 10
	Saves.save_now()
	Party.credits = 20
	Saves.save_now()
	write(1, "{ \"version\": 1, \"par")
	Saves.new_game(2)
	check(Saves.load_game(1) != "" and Party.credits == 10, "a damaged save falls back to the one before")
	Party.credits = 30
	Saves.save_now()
	write(1, "")
	check(Saves.load_game(1) != "" and Party.credits == 10, "and saving again doesn't lose the good backup")
	write(1, "nonsense", ".bak")
	check(Saves.info(1).state == Saves.Slot.BROKEN and Saves.load_game(1) == "", "with both damaged it says so and stays shut")
	write(3, JSON.stringify({"version": Saves.VERSION + 1, "party": {}}))
	check(Saves.info(3).state == Saves.Slot.NEWER and Saves.load_game(3) == "", "a save from a newer game isn't opened")
	write(2, JSON.stringify({"version": 1, "party": {"credits": "lots", "owned": 7, "levels": [], "gear": {"body": "no_such_coat"}}, "place": 3}))
	check(Saves.load_game(2) == Saves.HUB_SCENE and Party.owned.has(&"ember_katana") and Party.get_level(&"renji") == 1, "odd values are skipped, not crashed on")

	print("Saves and updates")
	# What an update can do to an old save: things added since, things gone since.
	write(2, JSON.stringify({"version": 1, "party": {"owned": ["stormfang", "sword_from_the_future"], "quests_active": ["quest_from_the_future"],
		"supplies": {"ember_tonic": 1, "pill_from_the_future": 3}, "unlocked": ["renji", "sakura", "someone_new"]}, "place": {"place": "ward_from_the_future", "checkpoint": "X"}}))
	check(Saves.load_game(2) == Saves.HUB_SCENE, "a ward that isn't here leads to the bunker")
	check(Party.owned.has(&"stormfang") and not Party.owned.has(&"sword_from_the_future"), "unknown items stay out of the menus")
	check(Party.owned.has(&"kurogane_blade") and Party.unlocked.has(&"sakura"), "starting gear and heroes added since are there")
	check(Party.lore_found.is_empty() and Party.credits == 0, "lists the save never had start empty")
	check(Party.has_mark(&"sakura_joined") and not Party.has_mark(&"kuro_joined"), "whoever was playable has joined, as far as the story goes")
	Saves.save_now()
	var text := FileAccess.get_file_as_string(Saves.path_of(2))
	check(["sword", "quest", "pill"].all(func(s: String) -> bool: return text.contains(s + "_from_the_future")), "and what this version doesn't know is kept for one that does")

	var names: Dictionary[StringName, StringName] = {&"old_sword": &"stormfang", &"old_hero": &"renji"}
	Party.load_state(Saves._rename({"owned": ["old_sword"], "levels": {"old_hero": 7.0}, "weapons": {"old_hero": "old_sword"}}, names))
	check(Party.get_level(&"renji") == 7 and Party.equipped(&"renji", &"weapon").id == &"stormfang", "renamed ids are followed wherever they are")

	print("Gear from before each hero had their own")
	write(2, JSON.stringify({"version": 1, "party": {"main_hero": "sakura", "owned": ["ward_coat", "lucky_egg", "stormfang"],
		"weapons": {"renji": "stormfang"}, "gear": {"body": "ward_coat", "acc2": "lucky_egg"}, "cleared_missions": ["cinder_ward", "ward7"]}}))
	Saves.load_game(2)
	check(Party.equipped(&"sakura", &"body").id == &"ward_coat" and Party.equipped(&"sakura", &"acc2").id == &"lucky_egg", "the main hero keeps the shared gear on")
	check(Party.equipped(&"renji", &"body") == null and Party.equipped(&"renji", &"weapon").id == &"stormfang", "the others keep their weapon")
	check(Party.material_count(&"boss_core") == 2, "chapters finished before there were materials still give their Boss Core")
	Saves.save_now()
	Saves.load_game(2)
	check(Party.equipped(&"sakura", &"body").id == &"ward_coat" and Party.material_count(&"boss_core") == 2, "and it stays that way after saving again")

	print("The Dredger from before it waited for its contract")
	write(2, JSON.stringify({"version": 2, "party": {"keepsakes": ["sump_clear"]}}))
	Saves.load_game(2)
	check(Party.has_mark(&"dredger_beaten"), "an old save that beat it keeps that")
	write(2, JSON.stringify({"version": Saves.VERSION, "party": {"keepsakes": ["sump_clear"]}}))
	Saves.load_game(2)
	check(not Party.has_mark(&"dredger_beaten"), "a new save with only the drones beaten doesn't")

	print("Old saves")
	for file in DirAccess.get_files_at(OLD_SAVES):
		write(3, FileAccess.get_file_as_string(OLD_SAVES.path_join(file)))
		check(Saves.load_game(3) != "", "%s loads" % file)
		var lost: Array = []
		for list: String in Party._unknown:
			lost.append_array(Party._unknown[list])
		check(lost.is_empty(), "nothing in %s has gone missing or been renamed without a line in Saves.RENAMED %s" % [file, lost])

	Saves.new_game(1)
	Saves.dir = "user://test_saves/slot_3.json"  # a file, so no folder can be made here
	check(not Saves.save_now(), "a save that can't be written is reported")
	Saves.dir = DIR


## Leave the stage where it is and come back through a save.
func reload(level: Node, scene: String) -> CinderWardLevel:
	Saves.save_now()
	level.free()
	await frames(2)
	Party.start_over()
	check(Saves.load_game(1) == scene, "it leads back to the stage")
	var again: CinderWardLevel = load(scene).instantiate()
	add_child(again)
	await frames(3)
	return again


func check_stage(mission: MissionData) -> void:
	print(mission.title)
	clean()
	Saves.new_game(1)
	var level: CinderWardLevel = load(mission.scene).instantiate()
	add_child(level)
	await frames(3)
	check(level._checkpoints.size() > 1, "it has checkpoints")
	var talk: Array = level.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is StoryBeat)
	for cp in level._checkpoints:  # names are what the save remembers
		check(level.get_node(str(level.get_path_to(cp))) == cp, "%s can be found again" % cp.name)
	for i in [1, level._checkpoints.size() - 1]:
		var at := level._checkpoints[i].global_position
		var past_boss: bool = level.boss != null and at.x > level.boss.arena_left
		if past_boss:
			level.boss.mark_beaten()
		level.hero.global_position = at
		for f in 3:  # the stage looks at progress once per drawn frame
			await get_tree().process_frame
		level = await reload(level, mission.scene)
		check(level.hero.global_position.distance_to(at) < 80.0, "continues at checkpoint %d" % (i + 1))
		check(level.spawn == at, "and a fall leads back there")
		if past_boss:
			check(level.boss.phase == 3, "the boss is still beaten")
		await frames(20)
		check(not StoryCaption.talking(get_tree()) or talk.is_empty(), "old talk doesn't start again")
	# Side areas: in through a door, out of the game, and back.
	var tried := {}
	for i in get_tree().get_nodes_in_group(&"cinder_door").size():
		var door: BuildingDoor = get_tree().get_nodes_in_group(&"cinder_door")[i]
		var dest := door.target_door()
		var area := level.area_at(dest.global_position) if dest else null
		if area == null or tried.has(area.title) or door.bolted() or tried.size() >= 3:
			continue
		tried[area.title] = true
		var title := area.title
		door.travel(level.hero)
		await frames(3)
		level = await reload(level, mission.scene)
		check(level.side_area != null and level.side_area.title == title, "continues in %s" % title)
	level.mission_cleared = true
	Party.clear_mission(mission.scene)
	Saves.save_now()
	check(Saves.load_game(1) == Saves.HUB_SCENE and Party.cleared_missions.has(mission.id), "once it's cleared, Continue leads to the bunker")
	level.free()
	await frames(2)


func check_asking() -> void:
	print("Saving by itself")
	clean()
	Party.reset()
	Saves.slot = 0
	Saves.request()
	await get_tree().create_timer(1.2).timeout
	check(DirAccess.get_files_at(DIR).is_empty(), "with no slot open nothing is written")
	Saves.new_game(1)
	var level: CinderWardLevel = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	await frames(3)
	Party.mark(&"found_something")
	Party.give(&"stormfang", false)
	level.hero.global_position = level._checkpoints[1].global_position
	for f in 3:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	check(Saves.info(1).state == Saves.Slot.EMPTY, "entering a stage, marks, items and checkpoints don't autosave")
	Party.credits = 44
	level.boss.start_fight()
	await get_tree().create_timer(1.2).timeout
	check(Saves.info(1).state == Saves.Slot.OK, "starting a boss fight autosaves")
	level.boss.reset_fight()
	Party.credits = 77
	level.boss.start_fight()
	await get_tree().create_timer(1.2).timeout
	Saves.load_game(1)
	check(Party.credits == 44, "retrying a boss fight doesn't autosave again")
	clean()
	Saves.new_game(1)
	Party.credits = 88
	level._on_relay_entered(level.hero)
	await get_tree().create_timer(1.2).timeout
	check(Saves.info(1).state == Saves.Slot.OK and Saves.load_game(1) == Saves.HUB_SCENE and Party.credits == 88, "finishing a stage autosaves")
	level.free()
	await frames(2)
	Party.credits = 55
	Saves.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	Saves.load_game(1)
	check(Party.credits == 55, "closing the window saves")


func check_road() -> void:
	print("From the title screen")
	clean()
	Saves.new_game(2)
	Party.credits = 321
	Saves.save_now()
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")
	check(await wait_for_scene("res://scenes/ui/title_screen.tscn"), "the title opens")
	var title := get_tree().current_scene as TitleScreen
	check(title.has_save and Saves.slot == 0, "Continue is unlocked")
	title.choose(&"new_game")
	check(title.state == TitleScreen.State.SLOTS and title.slot_cursor == 0, "New Game offers an empty slot")
	title.pick_slot(2)
	check(title.state == TitleScreen.State.SLOTS and title.slot_confirm, "and asks before replacing a save")
	title.choose(&"continue")
	check(title.slot_cursor == 1, "Continue starts on the newest save")
	title.pick_slot(1)
	check(title.state == TitleScreen.State.SLOTS, "an empty slot can't be continued")
	title.pick_slot(2)
	check(await wait_for_scene(Saves.HUB_SCENE) and Party.credits == 321, "a save with no place opens in the bunker with everything")
	var hub := get_tree().current_scene as SafehouseHub
	await frames(5)
	Party.credits = 400
	hub.use(hub.get_node("Stations/SaveTerminal"))
	check(hub.panel.is_open and Saves.info(2).title == "The bunker", "the bunker's terminal saves")
	hub.panel.close()
	await get_tree().create_timer(0.3).timeout
	hub.equip_menu.open()
	hub.equip_menu.quit_to_title()
	check(await wait_for_scene("res://scenes/ui/title_screen.tscn") and not get_tree().paused, "Save and quit leads to the title")
	Saves.load_game(2)
	check(Party.credits == 400, "with the last of it saved")
	Saves.slot = 0


## Writes a save of this version's whole game for later versions to be tested with.
func keep(version: String) -> void:
	Saves.new_game(1)
	fill_party()
	Saves.save_now()
	DirAccess.make_dir_recursive_absolute(OLD_SAVES)
	var path := OLD_SAVES.path_join("%s.json" % version)
	print("Kept %s" % path if DirAccess.copy_absolute(Saves.path_of(1), path) == OK else "Couldn't write %s" % path)


func _run() -> void:
	get_tree().current_scene = null  # stay loaded while the scenes change
	Saves.dir = DIR
	clean()
	var args := OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "keep":
		keep(args[1])
		get_tree().quit()
		return
	check_party()
	check_files()
	await check_asking()
	for mission in MissionData.all():
		await check_stage(mission)
	await check_road()
	clean()
	Sfx.stop_all()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
