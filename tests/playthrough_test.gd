extends Node
## Follows one new game through the places where the big systems meet: the
## opening, the first boss with Sakura joining halfway, the menus afterwards,
## the relay, the bunker, and a second visit to Cinder Ward. Then it continues
## a save from before Sakura had to join. Distances are teleported; everything
## else goes through the same scenes, buttons and saves as a player's game.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/playthrough_test.tscn
## For pictures of each step, run it without --headless and add:  -- out_dir

const DIR := "user://test_playthrough"
const TITLE := "res://scenes/ui/title_screen.tscn"
const CINDER := "res://scenes/levels/cinder_ward.tscn"
const OLD_SAVE := "res://tests/saves/0.1.0-cinder-ward.json"

var failures: Array[String] = []
var out_dir := ""
var shot := 0
var level: CinderWardLevel
var menu: PauseMenu
var map: WardMap


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func until(cond: Callable, limit := 1200) -> bool:
	for i in limit:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


func press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		for i in 2:
			await get_tree().process_frame


func snap(what: String) -> void:
	if out_dir == "":
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out_dir, shot, what])
	shot += 1


func arrive(path: String) -> bool:
	var there := await until(func() -> bool:
		var now := get_tree().current_scene
		return now != null and now.scene_file_path == path and now.is_node_ready())
	await frames(3)
	level = get_tree().current_scene as CinderWardLevel
	if level:
		menu = level.get_node(^"UI/EquipMenu")
		map = get_tree().get_first_node_in_group(WardMap.GROUP)
	return there


func put_hero(at: Vector2) -> void:
	level.hero.global_position = at
	level.hero.velocity = Vector2.ZERO
	level.camera.snap_to_target()


## Lets a cutscene run for a moment, then skips it.
func see_scene(name_of: String, seconds := 0.0) -> bool:
	if not await until(func() -> bool: return StoryScene.showing):
		return false
	await frames(int(seconds * 60.0))
	await snap(name_of)
	await press(&"map")
	await press(&"menu_page_next")
	var clean := not map.is_open and not menu.is_open and not get_tree().paused
	await press(&"pause")
	return await until(func() -> bool: return not StoryScene.showing) and clean


func hit(damage: int) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.source = level.hero
	return h


func new_game() -> void:
	print("A new game")
	get_tree().change_scene_to_file(TITLE)
	check(await arrive(TITLE), "the title screen")
	(get_tree().current_scene as TitleScreen)._start_new_game(1)
	check(await arrive(CINDER), "leads into Cinder Ward")
	check(await until(func() -> bool: return StoryScene.showing), "with the opening")
	await frames(120)
	await press(&"pause")  # skips the film first
	check(await until(func() -> bool: return level.find_child("Prologue", true, false) == null), "whose film can be skipped")
	check(await see_scene("opening", 9.0), "and Renji's part after it, with no menu or map over it")
	check(Party.available().size() == 1 and Party.lead.id == &"renji", "Renji is alone")
	await frames(40)
	await snap("street")
	put_hero(Vector2(1025, 0))
	check(await until(func() -> bool: return StoryCaption.talking(get_tree())), "and Lantern talks on the way")
	await frames(30)
	await snap("banter")
	await press(&"pause")
	check(menu.is_open and menu.gear.heroes().size() == 1, "the menu has gear for Renji alone")
	await snap("menu_alone")
	menu.show_page(menu.inventory)
	check(menu.inventory.entries.all(func(e: Dictionary) -> bool: return e.id != &"kurogane_blade"), "and nothing in it gives Sakura away")
	menu.show_page(menu.comms)
	await snap("menu_comms")
	menu.close()
	await frames(5)
	var before := Party.lead
	await press(&"switch_hero")
	check(Party.lead == before, "there's nobody to switch to")
	await press(&"map")
	check(map.is_open, "the ward map opens")
	await snap("map")
	map.close()
	await frames(5)


func first_boss() -> void:
	print("The first boss")
	var fight := level.boss as ArchonEscort
	var hero := level.hero
	put_hero(Vector2(fight.trigger_x + 10.0, fight.floor_y))
	check(await see_scene("boss_entrance", 2.0), "the van's entrance plays")
	check(await until(func() -> bool: return fight.bar.visible and fight.phase == 1), "and the fight opens")
	await frames(200)  # until the name card is gone
	hero._invulnerable = 999.0
	await snap("van_fight")
	fight.van.field_up = false
	fight.van.take_hit(hit(fight.van.projector_max / 2 + 1))
	check(await until(func() -> bool: return StoryScene.showing), "at half its health the fight stops for Sakura")
	for i in 6 if out_dir != "" else 0:
		await frames(330)
		await snap("sakura_arrives_%d" % i)
	if StoryScene.showing:
		await press(&"pause")
	check(await until(func() -> bool: return not StoryScene.showing), "her scene ends")
	await frames(20)
	check(Party.unlocked.has(&"sakura") and Party.has_mark(&"sakura_joined"), "and she's in the crew")
	check(Party.equipped(&"sakura", &"weapon").id == &"kurogane_blade" and Party.owned.has(&"kurogane_blade"), "with her own blade")
	check(not fight.van.turret_alive, "the turret is gone")
	await press(&"switch_hero")
	check(await until(func() -> bool: return Party.lead.id == &"sakura", 60), "she can be switched to in the middle of the fight")
	await frames(30)
	await snap("playing_sakura")
	await press(&"switch_hero")
	hero._invulnerable = 999.0
	fight.van.field_up = false
	fight.van.take_hit(hit(9999))
	check(await until(func() -> bool: return fight.phase == 2 and is_instance_valid(fight.sergeant) and not fight.sergeant.frozen, 1500), "the sergeant climbs out")
	await snap("sergeant")
	fight.sergeant.hp = 1
	fight.sergeant.state = Enemy.State.IDLE
	for i in 40:
		if fight.phase == 3:
			break
		fight.sergeant.take_hit(hit(200))
		await frames(30)
	check(await until(func() -> bool: return fight.phase == 3), "and loses")
	await frames(240)
	await snap("after_the_boss")
	var drops := get_tree().get_nodes_in_group(ItemPickup.DROPPED)
	for item: ItemPickup in drops:
		put_hero(item.global_position)
		await frames(20)
	check(not drops.is_empty() and get_tree().get_nodes_in_group(ItemPickup.DROPPED).is_empty(), "what it dropped can be picked up")


func menus() -> void:
	print("The menus afterwards")
	await until(func() -> bool: return not StoryScene.showing)
	await press(&"pause")
	check(menu.is_open and menu.gear.heroes().size() == 2, "the menu has gear for both")
	check(not (get_tree().get_first_node_in_group(StoryCaption.GROUP) as Control).visible, "and nobody's talk covers it")
	menu.show_page(menu.gear)
	await press(&"menu_tab_next")
	check(menu.gear.hero != Party.lead, "RB shows the other one")
	await snap("menu_sakura")
	menu.show_page(menu.inventory)
	check(menu.inventory.entries.any(func(e: Dictionary) -> bool: return e.id == &"kurogane_blade"), "her blade is in the inventory now")
	await snap("menu_inventory")
	menu.show_page(menu.quest_log)
	await snap("menu_quests")
	menu.show_page(menu.system)
	check(menu.system.rows() == ([&"resume", &"map", &"controls", &"quit"] as Array[StringName]), "no way back to the bunker until the ward is done")
	menu._on_system_chosen(&"map")
	await frames(2)
	check(map.is_open and not menu.is_open, "the menu's map row opens the map")
	await snap("map_after_boss")
	map.close()
	await frames(5)
	check(not get_tree().paused, "and closing it goes back to the game")
	check((get_tree().get_first_node_in_group(StoryCaption.GROUP) as Control).visible, "where people can talk again")


func to_the_bunker() -> void:
	print("The relay and the bunker")
	var talk := level.get_node(^"Stage/Story/TunnelTalk") as StoryScene
	put_hero(talk.global_position + Vector2(4, 0))
	check(await see_scene("tunnel_talk", 6.0), "Renji and Sakura talk in the tunnel")
	talk = level.get_node(^"Stage/Story/RelayTalk")
	put_hero(talk.global_position + Vector2(4, 0))
	check(await see_scene("relay_talk", 6.0), "and at the relay")
	put_hero((level.get_node(^"Relay") as Node2D).global_position)
	check(await until(func() -> bool: return level.mission_cleared), "taking it clears the ward")
	await frames(90)
	await snap("cleared")
	check(Party.cleared_missions.has(&"cinder_ward") and Party.material_count(Party.BOSS_CORE) == 1, "with a Boss Core for the first time")
	Saves.save_now()
	await press(&"pause")
	check(menu.system.rows().has(&"bunker"), "now the menu leads home")
	menu.show_page(menu.system)
	await snap("menu_system")
	menu.go_to_bunker()
	check(await arrive(Saves.HUB_SCENE), "to the bunker")
	var hub := get_tree().current_scene as SafehouseHub
	await frames(60)
	await snap("bunker")
	await press(&"map")
	check(hub.world_map.is_open, "Select opens the city map")
	await frames(60)
	await snap("city_map")
	check(Party.ward_open(&"cinder_ward") and Party.ward_open(&"ward7") and not Party.ward_open(&"dock19"), "with Ward-7 open and the later wards shut")
	hub.world_map.close()
	await get_tree().create_timer(0.4).timeout
	hub.travel(CINDER)


func second_visit() -> void:
	print("Back in Cinder Ward")
	check(await arrive(CINDER), "it can be gone back to")
	await frames(90)
	check(not StoryScene.showing, "the opening doesn't play again")
	check(level.boss.phase == 3, "the boss is still beaten")
	check(level.atlas.main.seen.size() > 20, "the map remembers")
	put_hero(Vector2(335, 0))
	check(await until(func() -> bool: return StoryCaption.talking(get_tree()), 200), "there's something new to say")
	await frames(20)
	await snap("second_visit")
	var arena := level.boss
	put_hero(Vector2(arena.trigger_x + 20.0, arena.floor_y))
	await frames(120)
	check(arena.phase == 3 and not StoryScene.showing and not arena.bar.visible, "nothing starts in the arena")
	await snap("empty_arena")
	var pair := level.get_node(^"Stage/Secrets/LoftSwitch") as Node2D
	put_hero(pair.global_position + Vector2(-120, 0))
	await frames(60)
	await snap("loft_switch")


## Someone who was playing before Sakura had to join: she's in the crew already.
func old_save() -> void:
	print("A save from before")
	get_tree().change_scene_to_file(TITLE)
	await arrive(TITLE)
	DirAccess.copy_absolute(OLD_SAVE, Saves.path_of(2))
	var scene := Saves.load_game(2)
	check(scene == CINDER, "it still leads to Cinder Ward")
	get_tree().change_scene_to_file(scene)
	check(await arrive(CINDER), "which opens")
	await frames(60)
	check(not StoryScene.showing and level.hero.global_position.x > 1000.0, "at the checkpoint, without the opening")
	check(Party.unlocked.has(&"sakura") and Party.equipped(&"renji", &"body").id == &"ward_coat" and Party.equipped(&"sakura", &"body") == null, "the shared gear is Renji's now")
	await press(&"pause")
	menu.show_page(menu.gear)
	await snap("old_save_menu")
	menu.close()
	await frames(5)
	await snap("old_save")
	var fight := level.boss as ArchonEscort
	put_hero(Vector2(fight.trigger_x + 10.0, fight.floor_y))
	check(await see_scene("old_save_entrance", 1.0), "the boss still makes an entrance")
	await until(func() -> bool: return fight.bar.visible)
	await frames(90)
	level.hero._invulnerable = 999.0
	fight.van.field_up = false
	fight.van.take_hit(hit(fight.van.projector_max / 2 + 1))
	check(await until(func() -> bool: return not fight.van.turret_alive, 600), "and Sakura still cuts the turret")
	Saves.save_now()
	Party.start_over()
	check(Saves.load_game(2) == CINDER and Party.equipped(&"renji", &"head").id == &"runner_visor", "saved again, nothing is lost")


func _run() -> void:
	get_tree().current_scene = null  # stay loaded while the scenes change
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
		DirAccess.make_dir_recursive_absolute(out_dir)
	Saves.dir = DIR
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))
	await new_game()
	await first_boss()
	await menus()
	await to_the_bunker()
	await second_visit()
	await old_save()
	Saves.slot = 0
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))
	get_tree().paused = false
	Sfx.stop_all()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
