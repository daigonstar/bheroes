extends Node
## Headless test for the safehouse hub: every room can be reached (the hidden
## one too), and resting, buying, the city map and talking all work. Run:
##   godot --headless --path . res://tests/hub_test.tscn

const HUB := preload("res://scenes/hub/safehouse.tscn")

var failures: Array[String] = []
var hub: SafehouseHub
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func press(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await frames(3)


func stand_at(at: Vector2) -> void:
	hero.global_position = at
	hero.velocity = Vector2.ZERO
	input.axis = 0.0
	await frames(12)


## Jumps with a held button and steers towards dir until landing.
func jump(dir: float, land_y: float, what: String) -> void:
	input.axis = dir
	input.press(&"jump")
	for i in 150:
		await frames(1)
		if i > 8 and hero.is_on_floor():
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(6)
	check(hero.is_on_floor() and absf(hero.global_position.y - land_y) < 3.0,
		"%s (feet at %d, wanted %d)" % [what, hero.global_position.y, land_y])


func station(at: String) -> HubStation:
	return hub.get_node("Stations/" + at)


func _run() -> void:
	print("Safehouse hub test")
	Party.reset()
	hub = HUB.instantiate()
	add_child(hub)
	hero = hub.hero
	hero.input = input
	await frames(20)

	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(hub.layout_path))
	check((saved["solids"] as Array).size() == (hub.layout["solids"] as Array).size(), "layout.json matches the scene's blocks")
	check((hub.get_node("Set3D/Rooms") as Ps1Set).lamps.size() > 20, "the 3D rooms load with their lamps")
	check(hero.is_on_floor(), "the hero starts on the landing floor")

	# --- Walking through -------------------------------------------------
	await stand_at(Vector2(110, 0))
	input.axis = 1.0
	var door: HubDoor = hub.get_node("Set3D/Doors/ShelfDoor")
	var opened := 0.0
	for i in 1500:
		await frames(1)
		opened = maxf(opened, door.open)
		if hero.global_position.x > 2200:
			break
	input.axis = 0.0
	check(hero.global_position.x > 2200, "one walk goes from the lift through every room")
	check(opened > 0.95, "the bookshelf door slides open on the way")
	await frames(40)
	check(door.open == 0.0, "...and shuts again behind")

	# --- The climb to the hidden crawlspace -------------------------------
	await stand_at(Vector2(1625, 0))
	await jump(0.0, -50, "floor to the first stair")
	await stand_at(Vector2(1590, -50))
	await jump(-1.0, -100, "first stair to the second")
	await stand_at(Vector2(1520, -100))
	await jump(-1.0, -150, "second stair to the loft")
	await stand_at(Vector2(1196, -150))
	await jump(-1.0, -172, "loft to the lamp beam")
	await stand_at(Vector2(975, -172))
	await jump(-1.0, -190, "beam through the gap over the wall")
	check(not Party.owned.has(&"lucky_coin"), "the coin isn't picked up yet")
	var cover: SecretCover = hub.get_node("Secrets/Crawlspace")
	input.axis = -1.0
	for i in 400:
		await frames(1)
		if hero.global_position.x < 445:
			break
	input.axis = 0.0
	check(cover.modulate.a < 0.05, "the false wall fades once you're inside")
	check(Party.owned.has(&"lucky_coin"), "the lucky coin is in the crawlspace")
	await stand_at(Vector2(560, 0))
	await frames(40)
	check(cover.modulate.a > 0.95, "the false wall comes back when you leave")

	# --- Shop -------------------------------------------------------------
	check(hub.station == station("Subaru"), "standing at the counter offers the shop")
	Party.credits = 1000
	await press(&"move_up")
	check(hub.panel.is_open and get_tree().paused, "Up opens Subaru's talk box and pauses")
	for i in 6:
		if hub.panel.rows.is_empty():
			await frames(10)
			await press(&"ui_accept")
	check(hub.panel.rows.size() == Party.consumables.size(), "the shop lists every healing item")
	await frames(12)
	var before := Party.supplies.duplicate()
	await press(&"ui_accept")
	check(Party.credits < 1000 and Party.supplies != before, "buying takes credits and gives the item")
	Party.credits = 0
	await press(&"ui_down")
	hub.panel.pick("Noodles and sundries", hub._shop_rows)
	await frames(12)
	check(hub.panel.rows.all(func(r: Dictionary) -> bool: return not r["enabled"]), "nothing is for sale without credits")
	await press(&"ui_cancel")
	await frames(15)
	check(not hub.panel.is_open and not get_tree().paused, "B leaves the shop and unpauses")
	check(not hub.equip_menu.visible, "...without opening the pause menu")

	# --- Rest ---------------------------------------------------------------
	for id in Party.unlocked:
		Party.set_hp(id, 5)
	await stand_at(Vector2(1920, 0))
	await press(&"move_up")
	for i in 200:
		await frames(1)
		if not hub._busy:
			break
	check(Party.unlocked.all(func(id: StringName) -> bool: return Party.get_hp(id) == Party.max_hp_of(id)),
		"resting on the bunks heals the whole crew")
	check(hero.process_mode == Node.PROCESS_MODE_INHERIT, "the hero can move again after resting")

	# --- People -------------------------------------------------------------
	var sakura: HubNpc = hub.get_node("People/SakuraAtHome")
	var renji: HubNpc = hub.get_node("People/RenjiAtHome")
	check(sakura.sprite.visible and not renji.sprite.visible, "only the hero you aren't playing is at home")
	await stand_at(Vector2(1290, 0))
	check(hub.station == station("Sakura"), "you can talk to Sakura on the sofa")

	# --- No hero switching at home --------------------------------------------
	var lead := Party.lead
	input.tap(&"switch_hero")
	await frames(30)
	check(Party.lead == lead and hero.hero == lead, "Tab / RB doesn't switch hero in the hub")
	check((hub.get_node("UI/HUD/BenchLabel") as Label).text == "", "the HUD doesn't offer to switch")
	hub.equip_menu.open()
	await frames(3)
	await press(&"switch_hero")
	check(Party.lead == lead and hub.equip_menu._hero_id() != lead.id, "the equip menu shows the other hero's gear without switching")
	hub.equip_menu.close()
	await frames(5)
	# Whoever led the last stage is who you are at home.
	Party.cycle_lead()
	await stand_at(Vector2(1290, 0))
	await frames(30)
	check(renji.sprite.visible and not sakura.sprite.visible, "they swap when the other hero is leading")
	check(hub.station == station("Renji"), "...and so does who you talk to")

	# --- Lantern --------------------------------------------------------------
	await stand_at(Vector2(1144, 0))
	check(hub.station == station("Lantern"), "you can talk to Lantern")
	await press(&"move_up")
	var lantern: HubNpc = hub.get_node("People/Lantern")
	check(hub.panel.is_open and lantern.sprite.animation == &"talk", "Lantern answers")
	await frames(12)
	await press(&"ui_cancel")
	await frames(15)

	# --- City map -------------------------------------------------------------
	var missions := MissionData.all()
	check(missions.size() > 0, "there is a mission to play")
	check(MissionData.all().map(func(m: MissionData) -> StringName: return m.id) == [&"cinder_ward", &"ward7"], "Cinder Ward comes before Ward-7")
	check(missions.all(func(m: MissionData) -> bool: return ResourceLoader.exists(m.scene)), "every mission's scene exists")
	var map := hub.world_map
	for m in missions:
		check(map.wards.any(func(w: WardData) -> bool: return w.mission == m.id), "%s has a ward on the map" % m.id)
	for w in map.wards:
		check(w.links.all(func(id: StringName) -> bool: return map.ward(id) != null), "%s links to real wards" % w.id)
	await stand_at(Vector2(1040, 0))
	check(hub.station == station("MapTable"), "standing at the table offers the map")
	await press(&"move_up")
	check(map.is_open and get_tree().paused, "Up opens the city map and pauses")
	await frames(12)
	for w in map.wards:
		check(map._materials.has(w.id), "%s has its buildings in the 3D model" % w.id)
		check(Rect2(0, 0, 640, WorldMap.INFO.position.y).has_point(map.screen_spot(w)), "%s fits on the screen" % w.id)
	var home := map.ward(&"cinder_ward")
	check(map.selected == home and map.state_of(home) == WorldMap.State.OPEN, "it starts on the first mission to do")
	var reached := {home: true}
	var todo: Array[WardData] = [home]
	while not todo.is_empty():
		var from: WardData = todo.pop_back()
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			map.selected = from
			map.move(dir)
			if not reached.has(map.selected):
				reached[map.selected] = true
				todo.append(map.selected)
	check(reached.size() == map.wards.size(), "every ward can be reached with the direction keys")
	map.selected = map.ward(&"archon_spire")
	check(map.name_of(map.selected) == "???", "a ward that isn't in the game yet keeps its name hidden")
	await press(&"ui_accept")
	check(map.is_open and not hub._busy, "...and can't be entered")
	await press(&"ui_cancel")
	await frames(15)
	check(not map.is_open and not get_tree().paused, "B leaves the map and unpauses")
	Party.clear_mission(missions[0].scene)
	hub.open_map()
	check(map.state_of(home) == WorldMap.State.OURS, "clearing a mission turns its ward's relay into ours")
	map.close()
	await frames(15)

	# --- Ways out --------------------------------------------------------------
	for s in hub.get_node("Stations").get_children():
		if s.action == HubStation.Action.TRAVEL:
			check(ResourceLoader.exists(s.scene), "%s leads to a real scene" % s.name)
	check(ResourceLoader.exists(SafehouseTravel.HUB_SCENE), "the way back to the hub is a real scene")

	Sfx.stop_all()
	hub.queue_free()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)
