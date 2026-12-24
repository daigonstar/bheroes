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
	StoryScene.openings = false
	Party.join(&"sakura")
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
	Party.unlocked.assign([&"renji"])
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
	for i in 2000:
		await frames(1)
		opened = maxf(opened, door.open)
		if hero.global_position.x > 2800:
			break
	input.axis = 0.0
	check(hero.global_position.x > 2800, "one walk goes from the lift through every room")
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

	# --- The hidden room behind the washroom --------------------------------
	var tiles: SecretCover = hub.get_node("Secrets/RunnersRoom")
	await stand_at(Vector2(2820, 0))
	check(tiles.modulate.a > 0.95 and station("RunnerWall").modulate.a < 0.05, "the end wall looks solid from the washroom")
	input.axis = 1.0
	for i in 200:
		await frames(1)
		if hero.global_position.x > 3015:
			break
	input.axis = 0.0
	check(tiles.modulate.a < 0.05, "...but you can walk through it")
	check(Party.owned.has(&"lantern_badge"), "the runner's pin is in the hidden room")

	# --- Things to read -----------------------------------------------------
	var readable := 0
	for s: HubStation in hub.get_node("Stations").get_children():
		if s.lore_id == &"" or not s.usable():
			continue
		readable += 1
		await stand_at(Vector2(s.global_position.x, 0))
		await frames(20)
		check(hub.station == s and s.unread(), "%s can be read" % s.name)
		await press(&"move_up")
		for i in 30:
			await frames(6)
			if not hub.panel.is_open:
				break
			await press(&"ui_accept")
		await frames(15)
		check(not hub.panel.is_open and Party.lore_found.has(s.lore_id), "...to the end, and it's kept")
	check(readable == 7, "there are 7 pieces of lore in the bunker to begin with")
	for entry: LoreData in Party.lore_items.values():
		var pages := HubPanel.split_pages(entry.body)
		check(" ".join(pages) == entry.body and Array(pages).all(func(p: String) -> bool: return p.length() <= HubPanel.PAGE_CHARS),
			"%s fits the talk box without losing a word" % entry.id)

	# --- The drinks machine ---------------------------------------------------
	var machine := station("DrinksMachine")
	Party.owned.erase(&"lucky_coin")
	check(not machine.gift_ready(), "the drinks machine wants an old coin")
	Party.give(&"lucky_coin")
	await stand_at(Vector2(808, 0))
	check(hub.station == machine and machine.gift_ready(), "...and the Lucky Coin will do")
	await press(&"move_up")
	check(Party.owned.has(&"hot_can") and Party.owned.has(&"lucky_coin"), "it drops a hot can and gives the coin back")
	await frames(12)
	await press(&"ui_cancel")
	await frames(15)
	check(not machine.gift_ready(), "...only once")

	# --- The lore list scrolls --------------------------------------------------
	var menu := hub.equip_menu
	menu.lore_index = 0
	check(menu.lore_first_row(20) == 0, "the lore list starts at the top")
	menu.lore_index = 19
	check(menu.lore_first_row(20) + menu.LORE_ROWS == 20, "...and scrolls to the last entry")
	menu.lore_index = 0
	await stand_at(Vector2(560, 0))
	await frames(10)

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

	# --- Robb's art -----------------------------------------------------------
	var subaru: HubNpc = hub.get_node("People/Subaru")
	check(subaru.sprite.sprite_frames.has_animation(&"cook"), "Subaru has their own sheet")
	subaru._talking = false
	subaru._carry_on()
	var seen := {}
	for i in 900:
		await frames(1)
		seen[subaru.sprite.animation] = true
		if seen.size() == 3:
			break
	check(seen.has(&"wipe") and seen.has(&"idle") and seen.has(&"cook"), "...and keeps busy: wiping, resting, cooking")
	Party.credits = 1000
	Party.supplies.clear()
	hub.buy(Party.consumables.keys()[0])
	check(subaru.sprite.animation == &"serve", "...and serves when you buy")
	await frames(80)
	check(subaru.sprite.animation != &"serve", "...then goes back to work")
	Party.credits = 0
	for prop: HubProp in hub.get_node("Props").get_children():
		var tall := prop.texture.get_height() if prop.texture else 0
		check(tall > 0 and tall <= 60 and (prop.sprite != null) == (prop.depth >= 0.0 and prop.here()), "%s is in the room, no taller than a hero" % prop.name)

	# --- People -------------------------------------------------------------
	var sakura: HubNpc = hub.get_node("People/SakuraAtHome")
	var renji: HubNpc = hub.get_node("People/RenjiAtHome")
	check(not sakura.sprite.visible and not renji.sprite.visible and not station("Sakura").usable(), "nobody's on the sofa until Sakura joins")
	for who in ["Kuro", "Volt"]:
		check(not (hub.get_node("People/" + who) as HubNpc).sprite.visible and not station(who).usable(), "%s isn't here yet" % who)
	Party.unlocked.append(&"sakura")
	sakura._refresh()
	check(sakura.sprite.visible and not renji.sprite.visible, "only the hero you aren't playing is at home")
	await stand_at(Vector2(1290, 0))
	check(hub.station == station("Sakura"), "you can talk to Sakura on the sofa")
	check(sakura.sprite.sprite_frames.has_animation(&"polish"), "...and they have their own at-home sheet")
	for who in ["OldRegular", "Courier"]:
		var npc: HubNpc = hub.get_node("People/" + who)
		await stand_at(Vector2(npc.position.x, 0))
		check(hub.station == station(who), "you can talk to %s" % who)
		await press(&"move_up")
		check(hub.panel.is_open and npc.sprite.animation == &"talk", "...and they answer")
		await frames(12)
		await press(&"ui_cancel")
		await frames(15)
	var cat: HubNpc = hub.get_node("People/Cat")
	var cat_home := cat._home_x
	cat.position.x = cat_home
	cat._heading = 1.0
	cat.act(&"walk")
	await frames(60)
	check(cat.position.x > cat_home + 5 and absf(station("Cat").global_position.x - cat.global_position.x) < 2.0, "the cat strolls about, and you can pet it wherever it goes")
	await stand_at(Vector2(cat.position.x, 0))
	await press(&"move_up")
	check(hub.panel.is_open and cat.sprite.animation == &"sit", "...it sits down for that")
	await frames(12)
	await press(&"ui_cancel")
	await frames(15)
	cat.position.x = cat_home + cat.walks - 1.0
	cat._heading = 1.0
	cat.act(&"walk")
	await frames(30)
	check(cat.sprite.animation != &"walk" and cat.position.x == cat_home + cat.walks, "...and stops at the end of its walk")
	cat.act(&"walk")
	await frames(30)
	check(cat.sprite.flip_h and cat.position.x < cat_home + cat.walks, "...then turns round")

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
	check(lantern.sprite.animation == &"point", "...and points at the map table afterwards")
	await frames(60)
	check(lantern.sprite.animation != &"point", "...then goes back to work")

	# --- City map -------------------------------------------------------------
	var missions := MissionData.all()
	check(missions.size() > 0, "there is a mission to play")
	check(missions[0].id == &"cinder_ward", "Cinder Ward is the first mission")
	for i in range(1, missions.size()):
		check(missions[i - 1].order < missions[i].order, "%s comes before %s" % [missions[i - 1].title, missions[i].title])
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
	Party.mark(&"hub_scene_arrival")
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

	await _story()

	Sfx.stop_all()
	Music.stop(0.0)
	hub.queue_free()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


# ------------------------------------------------------------------ the story

const CHAPTERS: Array[StringName] = [&"cinder_ward", &"ward7", &"flooded_metro", &"dock19", &"city_centre"]
const SCENES := ["Arrival", "FourOfUs", "WaterInTheLine", "ReturnsNone", "OnEveryScreen"]


## A fresh bunker with the story as far as this many chapters.
func _visit(chapters: int, scenes_seen := true) -> void:
	hub.queue_free()
	await frames(5)
	Party.reset()
	Party.unlocked.assign([&"renji", &"sakura"] if chapters > 0 else [&"renji"])
	if chapters > 0:
		Party.mark(&"sakura_joined")
	if chapters > 1:
		Party.mark(&"kuro_joined")
		Party.mark(&"volt_joined")
	for i in chapters:
		Party.cleared_missions.append(CHAPTERS[i])
	hub = HUB.instantiate()
	add_child(hub)
	hero = hub.hero
	hero.input = input
	if scenes_seen:
		for s: HubScene in hub.get_node("Scenes").get_children():
			Party.mark(s.mark_id)
	await frames(10)


func _shown(what: String) -> bool:
	var sprite: Node3D = hub.get_node(what).sprite
	return sprite != null and sprite.visible


func _story() -> void:
	print("The bunker as the story moves on")
	var told := {}
	for n in 6:
		await _visit(n)
		check(_shown("People/SakuraAtHome") == (n > 0) and _shown("People/Kuro") == (n > 1) and _shown("People/Volt") == (n > 1),
			"chapter %d: the right people are here" % n)
		for s: HubStation in hub.get_node("Stations").get_children():
			if s.talks == null or not s.usable():
				continue
			if s.speaker != ^"" and s.name != &"Cat":
				check(absf(s.position.x - (s.get_node(s.speaker) as Node2D).position.x) < 60.0, "%s's prompt is where they stand" % s.name)
			var fresh := s.news() != null and (n == 0 or s.news().after == CHAPTERS[n - 1])
			var first := s.words()
			check(not first.is_empty(), "%s has something to say" % s.name)
			check(s.news() == null and not s.words().is_empty(), "...the news is said once, then the usual")
			if n > 0 and fresh:
				check(not told.has(first), "...and it's new")
				told[first] = true
	await _visit(5)
	check(_shown("Props/WantedSheet") and _shown("Props/KuroMatByTheSofa") and not _shown("Props/KuroMat"), "the rooms change too: posters go up, Kuro's mat comes closer")
	check(not _shown("Props/PlumCandle"), "no candle for Chiyo yet")
	Party.mark(&"centre_chiyo_gone")
	check(station("Sakura").news().after == &"centre_chiyo_gone" and station("Sakura").news() != null, "Sakura has news after Chiyo")

	print("Cutscenes")
	for n in range(1, 6):
		await _visit(n, false)
		var scene: HubScene = hub.get_node("Scenes/" + SCENES[n - 1])
		await stand_at(Vector2(930, 0))
		check(not scene.playing, "%s waits for the main room" % scene.name)
		input.axis = 1.0
		for i in 60:
			await frames(1)
			if scene.playing:
				break
		input.axis = 0.0
		check(scene.playing, "...and starts when you walk in")
		check(hub.get_node("Scenes").get_children().filter(func(s: HubScene) -> bool: return s.playing).size() == 1, "...alone")
		await press(&"move_up")
		check(not hub.panel.is_open, "...and nobody can be talked to meanwhile")
		await press(&"pause")
		for i in 240:
			await frames(1)
			if not scene.playing:
				break
		check(not scene.playing and hero.input == input, "...and can be skipped")
		await frames(30)
		check(hub.get_node("Scenes").get_children().all(func(s: HubScene) -> bool: return not s.due()), "...and nothing old plays after it")
		check((hub.get_node("Stations") as Node2D).visible and hub.camera.limit_bottom == int(hub.layout["bounds"]["bottom"]), "...the camera goes back to normal")
		check(absf((hub.get_node("People/Kuro") as Node2D).position.x - station("Kuro").position.x) < 2.0, "...and everybody's back in place")
