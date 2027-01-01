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
	HubNpc.stay_home = true
	StoryScene.openings = false
	HubVisit.forced = 0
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

	# --- Walking through (Ground Floor: Lift -> Noodle Shop -> Operations) ---
	await stand_at(Vector2(110, 0))
	input.axis = 1.0
	var door: HubDoor = hub.get_node("Set3D/Doors/ShelfDoor")
	var opened := 0.0
	for i in 2000:
		await frames(1)
		opened = maxf(opened, door.open)
		if hero.global_position.x > 2360:
			break
	input.axis = 0.0
	check(hero.global_position.x > 2360, "one walk goes from the lift through the noodle shop across Operations")
	check(opened > 0.95, "the bookshelf door slides open on the way")
	await frames(40)
	check(door.open == 0.0, "...and shuts again behind")

	# --- Climbing the stairwell to 1st Floor Living Quarters ----------------
	var stairwell: HubStairwell = hub.get_node_or_null("Stairwell") as HubStairwell
	check(stairwell != null, "the bunker has a switchback stairwell controller")
	if stairwell:
		# Walking past the stairs on the ground floor never snags
		await stand_at(Vector2(1170, 0))
		check(stairwell.active_prompt() == "", "no stair prompt away from the stairwell")
		input.axis = -1.0
		for i in 120:
			await frames(1)
			if hero.global_position.x < 1000.0:
				break
		input.axis = 0.0
		check(not stairwell.climbing and hero.global_position.x < 1000.0 and absf(hero.global_position.y) < 3.0,
			"walking left past the stairwell on the ground floor stays on the ground floor")
		check(not stairwell._near_picture.visible, "...in front of the railings")

		# Prompt at bottom and smooth climb all the way up holding Up
		await stand_at(Vector2(1120, 0))
		check(stairwell.active_prompt() != "", "a stair prompt shows at the bottom of the stairs")
		var min_stair_x := hero.global_position.x
		input.press(&"move_up")
		for i in 300:
			await frames(1)
			min_stair_x = minf(min_stair_x, hero.global_position.x)
			if i > 10 and not stairwell.climbing:
				break
		input.release(&"move_up")
		await frames(6)
		check(not stairwell.climbing and hero.is_on_floor() and absf(hero.global_position.y - (-192.0)) < 3.0,
			"holding Up climbs smoothly from Operations to the 1st floor (feet at %d)" % hero.global_position.y)
		check(min_stair_x < 975.0, "...following the switchback through the mid-landing")

		# People step back onto the flight they're on, and off it again
		check(is_equal_approx(stairwell.depth_at(Vector2(1040, -48), 0.3), HubStairwell.LOWER_DEPTH)
			and is_equal_approx(stairwell.depth_at(Vector2(1040, -144), 0.3), HubStairwell.UPPER_DEPTH)
			and is_equal_approx(stairwell.depth_at(Vector2(1200, -192), 0.3), 0.3), "people on the stairs stand on the flight that's drawn there")
		await stand_at(Vector2(1040, -192))
		await frames(30)
		check(hero.visual.position.length() > 1.0, "...upstairs, people walk behind the gap the stairs come up through")
		await stand_at(Vector2(1300, -192))
		await frames(30)
		check(hero.visual.position.length() < 0.1, "...and come forward again past it")

		# Walking past the stairs on the 1st floor never snags
		await stand_at(Vector2(1170, -192))
		input.axis = -1.0
		for i in 120:
			await frames(1)
			if hero.global_position.x < 1000.0:
				break
		input.axis = 0.0
		check(not stairwell.climbing and hero.global_position.x < 1000.0 and absf(hero.global_position.y - (-192.0)) < 3.0,
			"walking left past the stairwell on the 1st floor stays on the 1st floor")

		# Prompt at top and smooth descent all the way down holding Down
		await stand_at(Vector2(1120, -192))
		check(stairwell.active_prompt() != "", "a stair prompt shows at the top of the stairs")
		input.press(&"move_down")
		for i in 300:
			await frames(1)
			if i > 10 and not stairwell.climbing:
				break
		input.release(&"move_down")
		await frames(6)
		check(not stairwell.climbing and hero.is_on_floor() and absf(hero.global_position.y) < 3.0,
			"holding Down walks smoothly from the 1st floor back to Operations (feet at %d)" % hero.global_position.y)

		# Pause, reverse direction, and jump off mid-stair
		await stand_at(Vector2(1120, 0))
		input.press(&"move_up")
		await frames(40)
		input.release(&"move_up")
		var mid_y := hero.global_position.y
		check(stairwell.climbing and mid_y < -20.0, "hero climbs mid-way up the stairs")
		check(stairwell._near_picture.visible and stairwell._near_picture.z_index > hero.z_index, "...behind the near railing")
		await frames(12)
		check(stairwell.climbing and absf(hero.global_position.y - mid_y) < 0.5, "releasing Up pauses cleanly on the stairs")
		input.press(&"move_down")
		await frames(20)
		input.release(&"move_down")
		check(stairwell.climbing and hero.global_position.y > mid_y + 10.0, "holding Down reverses direction mid-stair")
		input.tap(&"jump")
		await frames(3)
		check(not stairwell.climbing and hero.velocity.y < 0.0, "pressing Jump dismounts the stairs mid-climb")

		# Mid-landing entry in both directions
		await stand_at(Vector2(960, -96))
		check(stairwell.active_prompt() != "", "a stair prompt shows on the mid-landing")
		input.press(&"move_down")
		for i in 180:
			await frames(1)
			if i > 10 and not stairwell.climbing:
				break
		input.release(&"move_down")
		await frames(6)
		check(hero.is_on_floor() and absf(hero.global_position.y) < 3.0, "holding Down on the mid-landing walks down to Operations")

		await stand_at(Vector2(960, -96))
		input.press(&"move_up")
		for i in 180:
			await frames(1)
			if i > 10 and not stairwell.climbing:
				break
		input.release(&"move_up")
		await frames(6)
		check(hero.is_on_floor() and absf(hero.global_position.y - (-192.0)) < 3.0, "holding Up on the mid-landing walks up to the 1st floor")
	input.axis = 1.0
	for i in 1600:
		await frames(1)
		if hero.global_position.x > 2640:
			break
	input.axis = 0.0
	check(hero.global_position.x > 2640 and absf(hero.global_position.y - (-192.0)) < 3.0,
		"one walk crosses the 1st floor from the lounge through the barracks to the washroom")

	# --- The jump to the hidden crawlspace from the 1st floor ---------------
	await stand_at(Vector2(920, -192))
	input.axis = -1.0
	input.press(&"jump")
	for i in 150:
		await frames(1)
		if i > 8 and hero.is_on_floor():
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(6)
	# The sill is narrow, so the hero may already be over it and in the crawlspace.
	check(hero.is_on_floor() and hero.global_position.x < 906.0 and hero.global_position.y < -185.0,
		"1st floor to the crawlspace sill over the bookshelf wall (feet at %s)" % hero.global_position)
	check(not Party.owned.has(&"lucky_coin"), "the coin isn't picked up yet")
	var cover: SecretCover = hub.get_node("Secrets/Crawlspace")
	input.axis = -1.0
	for i in 450:
		await frames(1)
		if hero.global_position.x < 445:
			break
	input.axis = 0.0
	check(cover.modulate.a < 0.05, "the false wall fades once you're inside")
	check(Party.owned.has(&"lucky_coin"), "the lucky coin is in the crawlspace")
	await stand_at(Vector2(560, 0))
	await frames(40)
	check(cover.modulate.a > 0.95, "the false wall comes back when you leave")

	# --- The hidden room behind the 1st-floor washroom ----------------------
	var tiles: SecretCover = hub.get_node("Secrets/RunnersRoom")
	await stand_at(Vector2(2680, -192))
	check(tiles.modulate.a > 0.95 and station("RunnerWall").modulate.a < 0.05, "the end wall looks solid from the washroom")
	input.axis = 1.0
	for i in 240:
		await frames(1)
		if hero.global_position.x > 2875:
			break
	input.axis = 0.0
	check(tiles.modulate.a < 0.05, "...but you can walk through it")
	check(Party.owned.has(&"lantern_badge"), "the runner's pin is in the hidden room")

	# --- Things to read (both floors) ---------------------------------------
	var readable := 0
	for s: HubStation in hub.get_node("Stations").get_children():
		if s.lore_id == &"" or not s.usable():
			continue
		readable += 1
		await stand_at(s.global_position)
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
	check(MenuPage.first_row(0, LorePage.ROWS, 30) == 0, "the lore list starts at the top")
	check(MenuPage.first_row(29, LorePage.ROWS, 30) + LorePage.ROWS == 30, "...and scrolls to the last entry")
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
	check(hub.panel.rows.size() == Party.consumables.size(),
		"the shop opens on the Items tab with all consumables")
	check(hub._shop_rows(1).size() == Party.MEAL_ORDER.size(),
		"the Noodles tab lists all noodle specials")
	check(hub._shop_rows(2).size() == Party.shop_gear().size(),
		"the Gear tab lists unlocked bunker gear")
	await frames(12)
	var before := Party.supplies.duplicate()
	await press(&"ui_accept")
	check(Party.credits < 1000 and Party.supplies != before, "buying takes credits and gives the item")
	var base_hp := Party.max_hp_of(&"renji")
	check(Party.buy_meal(&"charred_miso") and Party.meal_buff == &"charred_miso" and Party.max_hp_of(&"renji") == base_hp + 15,
		"a hot noodle special boosts stats for the next run")
	check(not Party.buy_meal(&"charred_miso"), "...and you can't double-order the same bowl")
	Party.credits = 0
	await press(&"ui_down")
	hub.open_shop()
	await frames(12)
	check(hub.panel.rows.all(func(r: Dictionary) -> bool: return not r["enabled"]), "nothing is for sale without credits")
	await press(&"ui_cancel")
	await frames(15)
	check(not hub.panel.is_open and not get_tree().paused, "B leaves the shop and unpauses")
	check(not hub.equip_menu.visible, "...without opening the pause menu")

	# --- Jukebox (1st floor lounge) -----------------------------------------
	await stand_at(Vector2(1550, -192))
	check(hub.station == station("Jukebox"), "standing at the jukebox offers music")
	await press(&"move_up")
	check(hub.panel.is_open and hub.panel.rows.size() >= 2, "jukebox opens with default tracks")
	await frames(12)
	await press(&"ui_down")
	await press(&"ui_accept")
	check(hub.jukebox_track == &"title_theme" and Music.current == &"title_theme", "picking a track plays it on the jukebox")
	await press(&"ui_cancel")
	await frames(15)
	await stand_at(Vector2(1860, -192))
	check(Music.current == &"title_theme", "...and walking into another room keeps it playing")
	hub.play_jukebox(&"hub", "Bunker (Default)")
	check(hub.jukebox_track == &"" and Music.current == &"hub", "...until reset to Bunker (Default)")

	# --- Courier board --------------------------------------------------------
	hub.open_board()
	await frames(12)
	check(hub.panel.is_open and hub.panel.rows.size() == Party.board_quests().size(), "the courier board lists its contracts")
	hub.panel.close()
	await frames(15)
	hub.open_courier(station("Courier"))
	await frames(12)
	check(hub.panel.is_open, "the courier talks when there's nothing to hand in")
	hub.panel.close()
	await frames(15)

	# --- Rest & Soak Tub (1st floor barracks & washroom) --------------------
	for id in Party.unlocked:
		Party.set_hp(id, 5)
	HubVisit.forced = 1  # even forced, Ignis must not appear before Dock 19
	await stand_at(Vector2(1860, -192))
	await press(&"move_up")
	for i in 200:
		await frames(1)
		if not hub._busy:
			break
	check(Party.unlocked.all(func(id: StringName) -> bool: return Party.get_hp(id) == Party.max_hp_of(id)),
		"resting on the bunks heals the whole crew")
	check(hero.process_mode == Node.PROCESS_MODE_INHERIT, "the hero can move again after resting")
	check(not _shown("People/Ignis"), "resting before Dock 19 never brings Ignis in")
	HubVisit.forced = 0
	Party.set_hp(&"renji", 5)
	var def_before := Party.stats_for(&"renji").defense
	await stand_at(Vector2(2498, -192))
	check(hub.station == station("Tub"), "standing by the tub offers a soak")
	await press(&"move_up")
	for i in 12:
		if not hub.panel.is_open:
			break
		await frames(10)
		await press(&"ui_accept")
	for i in 200:
		await frames(1)
		if not hub._busy:
			break
	check(Party.soaked and Party.get_hp(&"renji") == Party.max_hp_of(&"renji") and Party.stats_for(&"renji").defense == def_before + 1,
		"soaking in the tub heals the crew and grants a light defence/speed boost")
	Party.clear_hub_buffs()
	check(Party.meal_buff == &"" and not Party.soaked, "clearing hub buffs resets both meal and soak")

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
		var most := 110 if prop.name.begins_with("Station") else 60  # the painted stations are furniture: lifts, bunks
		check(tall > 0 and tall <= most and (prop.sprite != null) == (prop.depth >= 0.0 and prop.here()), "%s is in the room, and no bigger than it should be" % prop.name)

	# --- People -------------------------------------------------------------
	var sakura: HubNpc = hub.get_node("People/SakuraAtHome")
	check(not sakura.sprite.visible and not station("Sakura").usable(), "nobody's on the sofa until Sakura joins")
	for who in ["Kuro", "Volt"]:
		check(not (hub.get_node("People/" + who) as HubNpc).sprite.visible and not station(who).usable(), "%s isn't here yet" % who)
	Party.join(&"sakura")
	await frames(3)
	check(sakura.sprite.visible, "...and then they live here")
	await stand_at(Vector2(1360, -192))
	check(hub.station == station("Sakura"), "you can talk to Sakura on the 1st-floor sofa")
	check(sakura.sprite.sprite_frames.has_animation(&"polish"), "...and they have their own at-home sheet")
	for who in ["OldRegular", "Courier"]:
		var npc: HubNpc = hub.get_node("People/" + who)
		await stand_at(npc.position)
		check(hub.station == station(who), "you can talk to %s" % who)
		await press(&"move_up")
		check(hub.panel.is_open and npc.sprite.animation == &"talk", "...and they answer")
		await frames(12)
		await press(&"ui_cancel")
		await frames(15)
	var cat: HubNpc = hub.get_node("People/Cat")
	var cat_home := cat.home_x
	cat.position.x = cat_home
	cat._heading = 1.0
	cat.act(&"walk")
	await frames(60)
	check(cat.position.x > cat_home + 5 and cat.global_position.distance_to(station("Cat").global_position) < 2.0, "the cat strolls about, and you can pet it wherever it goes")
	await stand_at(cat.position)
	await press(&"move_up")
	check(hub.panel.is_open and cat.sprite.animation == &"sit", "...it sits down for that")
	await frames(12)
	await press(&"ui_cancel")
	await frames(15)
	cat.position.x = cat_home + cat.walks - 1.0
	cat._step = cat.routine.find("walk")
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
	check(Party.lead == lead and hub.equip_menu.gear.hero != lead, "the equip menu shows the other hero's gear without switching")
	hub.equip_menu.close()
	await frames(5)
	# --- Lantern --------------------------------------------------------------
	await stand_at(station("Lantern").position)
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
	Settings.all_wards_open = false
	var map := hub.world_map
	for m in missions:
		check(map.wards.any(func(w: WardData) -> bool: return w.mission == m.id), "%s has a ward on the map" % m.id)
	for w in map.wards:
		check(w.links.all(func(id: StringName) -> bool: return map.ward(id) != null), "%s links to real wards" % w.id)
	await stand_at(Vector2(1460, 0))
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
	Party.credits = 500
	check(Party.shop_gear().any(func(g: EquipmentData) -> bool: return g.id == &"broth_apron"), "clearing Cinder Ward stocks the Waxed Broth Apron")
	check(Party.buy_equipment(&"broth_apron") and Party.owned.has(&"broth_apron"), "buying shop gear adds it to owned")
	check(not Party.buy_equipment(&"broth_apron"), "...and can only be bought once")
	hub.open_map()
	check(map.state_of(home) == WorldMap.State.OURS, "clearing a mission turns its ward's relay into ours")
	map.close()
	await frames(15)
	await _who_goes()

	# --- Ways out --------------------------------------------------------------
	for s in hub.get_node("Stations").get_children():
		if s.action == HubStation.Action.TRAVEL:
			check(ResourceLoader.exists(s.scene), "%s leads to a real scene" % s.name)
	check(ResourceLoader.exists(SafehouseTravel.HUB_SCENE), "the way back to the hub is a real scene")

	await _naming()
	await _story()
	await _ignis()

	Sfx.stop_all()
	Music.stop(0.0)
	hub.queue_free()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


# ------------------------------------------------------------------ who goes

## Picking the pair at the city map (CrewPicker).
func _who_goes() -> void:
	var map := hub.world_map
	var picker := map.picker
	var chosen: Array = []
	map.ward_chosen.disconnect(hub._on_ward_chosen)  # stay here for now
	map.ward_chosen.connect(func(ward: WardData, heroes: Array[StringName]) -> void: chosen.assign([ward.id, heroes]))
	var ward7 := MissionData.find(&"ward7")
	Party.join(&"sakura")
	check(not CrewPicker.needed(ward7), "with only Sakura to bring there's nothing to ask")
	Party.join(&"kuro")
	Party.join(&"volt")
	check(not CrewPicker.needed(ward7), "nor for Ward-7, where Kuro and Volt turn up in the story")
	Party.clear_mission(ward7.scene)
	hub.open_map()
	await frames(15)
	map.selected = map.ward(&"flooded_metro")
	await press(&"ui_accept")
	check(picker.is_open and picker.locked(0) and picker.slot == 1 and chosen.is_empty(), "a new mission: who comes along with Renji?")
	await frames(10)
	await press(&"ui_left")
	check(picker.slot == 1, "Renji's card is locked")
	var seen := {}
	for i in 3:
		seen[picker.heroes[1]] = true
		await press(&"ui_down")
	check(seen.size() == 3 and not seen.has(&"renji") and picker.heroes[0] == &"renji", "up and down go through the other three")
	await press(&"ui_cancel")
	await frames(10)
	check(not picker.is_open and map.is_open, "B goes back to the map, not out of it")
	map.selected = map.ward(&"ward7")
	await press(&"ui_accept")
	await frames(10)
	check(picker.is_open and not picker.locked(0) and picker.slot == 0, "a finished one: pick both")
	while picker.heroes[0] != &"volt":
		picker.change_hero(1)
	picker.choose_slot(1)
	while picker.heroes[1] != &"kuro":
		picker.change_hero(1)
	picker.change_hero(1)
	check(picker.heroes == [&"kuro", &"volt"], "taking the hero on the other card swaps the two")
	await press(&"ui_accept")
	await frames(8)
	check(map.entry_open and chosen.is_empty(), "a finished ward asks where to start after picking the crew")
	await press(&"ui_accept")
	check(chosen == [&"ward7", [&"kuro", &"volt"]] and Party.lead.id == &"renji", "A sends them out, but at home it's still Renji")
	map.hide_now()
	get_tree().paused = false
	map.ward_chosen.connect(hub._on_ward_chosen)
	Party.start_over()
	Party.mark(&"hub_scene_arrival")
	Party.clear_mission(MissionData.all()[0].scene)
	await frames(5)


# ------------------------------------------------------------------ company

## Waits for something to happen, for up to 20 seconds.
func until(done: Callable) -> void:
	for i in 1200:
		if done.call():
			return
		await frames(1)


## Talking on their feet or sitting down, chats, and Renji's seats.
func _company() -> void:
	print("Company")
	await _visit(3, true)
	var sakura: HubNpc = hub.get_node("People/SakuraAtHome")
	var cat: HubNpc = hub.get_node("People/Cat")
	var subaru: HubNpc = hub.get_node("People/Subaru")
	var regular: HubNpc = hub.get_node("People/OldRegular")
	sakura.talk(true, 1340.0)
	check(sakura.sprite.animation == &"talk", "on the sofa, Sakura talks sitting down")
	sakura.listen(true)
	check(sakura.sprite.animation == &"sit", "...and listens when it's Renji's turn")
	sakura.talk(false)
	check(sakura.sprite.animation == &"laugh", "...and laughs afterwards")
	sakura._step = Array(sakura.routine).find("go 1536 right")
	sakura._carry_on()
	await frames(30)
	sakura.talk(true, 1200.0)
	check(sakura.sprite.animation == &"talk_stand" and sakura.sprite.flip_h, "stopped on the way, Sakura talks standing up, facing you")
	var stopped := sakura.position.x
	await frames(20)
	check(sakura.position.x == stopped, "...and stands still for it")
	sakura.talk(false)
	await frames(20)
	check(sakura.position.x > stopped and sakura.sprite.animation == &"walk", "...then goes on")
	cat.position.x = 1580.0
	sakura.place(1500.0)
	sakura.home_x = 1382.0
	sakura._step = Array(sakura.routine).find("go Cat")
	sakura._carry_on()
	await frames(150)
	check(sakura.sprite.animation == &"kneel" and cat._host == sakura, "the cat waits to be stroked")
	cat.away = true
	sakura._step = Array(sakura.routine).find("go Cat")
	sakura._part()
	sakura._hold = 0.0
	sakura._carry_on()
	await frames(10)
	check(sakura.routine[sakura._step] == "home", "...and if it's gone, Sakura goes home")
	cat.away = false
	subaru._step = Array(subaru.routine).find("chat OldRegular")
	subaru._carry_on()
	await frames(5)
	check(subaru.sprite.animation == &"talk" and regular.sprite.animation == &"sit", "Subaru has a word with the old regular")
	await frames(140)
	check(subaru.sprite.animation == &"idle" and regular.sprite.animation == &"talk", "...who answers")
	await stand_at(Vector2(496, 0))
	await press(&"move_up")
	check(regular.sprite.animation == &"talk" and subaru._company == null, "...until you come and talk")
	await frames(12)
	await press(&"ui_cancel")
	await frames(15)
	check(regular._host == null and not regular._talking, "...and then everybody gets on with things")

	sakura.place(1382.0)
	sakura.new_routine(["sit"])
	await stand_at(Vector2(1336, -192))
	check(hub.station == station("Sofa"), "there's room on the sofa")
	await press(&"move_up")
	await frames(40)
	check(hub.seat == station("Sofa") and not hero.visible and hub.sitter.sprite.animation == &"listen_sit", "Renji sits down")
	check(hub.station == station("Sakura"), "...close enough to talk")
	input.axis = 1.0
	await frames(4)
	input.axis = 0.0
	await frames(40)
	check(hub.seat == null and hero.visible, "a step, and he's up again")
	await stand_at(Vector2(576, 0))
	Party.credits = 1000
	hub.open_shop()
	hub.buy_meal(Party.MEAL_ORDER[0])
	hub.panel.close()
	await frames(60)
	check(hub.seat == station("BarStool") and hub.sitter.sprite.animation == &"eat", "a bowl from Subaru is eaten at the bar")
	hub.stand_up()
	await _visit(3, true)


# ------------------------------------------------------------------ the story

const CHAPTERS: Array[StringName] = [&"cinder_ward", &"ward7", &"flooded_metro", &"dock19", &"city_centre", &"ward3"]
const SCENES := ["Arrival", "FourOfUs", "WaterInTheLine", "ReturnsNone", "OnEveryScreen", "OneLine"]


## A fresh bunker with the story as far as this many chapters.
func _visit(chapters: int, scenes_seen := true) -> void:
	hub.queue_free()
	await frames(5)
	Party.unlocked.assign([&"renji"])
	Party.reset()
	if chapters > 0:
		Party.join(&"sakura")
	if chapters > 1:
		Party.mark(&"kuro_joined")
		Party.mark(&"volt_joined")
		Party.name_volt(&"volt")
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


func _seen(what: HubScene) -> void:
	for i in 60:
		await frames(1)
		if what.playing:
			break
	check(what.playing, "%s starts" % what.name)
	await press(&"pause")
	for i in 240:
		await frames(1)
		if not what.playing:
			break
	check(not what.playing and hero.input == input, "...and can be skipped")


func _ignis() -> void:
	print("Ignis drops in")
	await _visit(3)
	check(not _shown("People/Ignis") and not station("Ignis").usable(), "Ignis has never been here before the docks")
	await _visit(4, false)
	var first: HubScene = hub.get_node("Scenes/IgnisDropsIn")
	var bar := (hub.get_node("People/Subaru") as Node2D).position.x
	check(_shown("People/Ignis") and absf(station("Sakura").position.x - bar) < 100.0, "after Dock 19 he's at the noodle bar with Sakura, for certain")
	await stand_at(Vector2(445, 0))
	await _seen(first)
	await frames(40)
	check(not _shown("People/Ignis") and station("Sakura").position == Vector2(1382.0, -192.0), "...then he goes, and Sakura's back on the 1st-floor sofa")
	check((hub.get_node("Scenes/ReturnsNone") as HubScene).due(), "...with Lantern's scene still to come")
	await stand_at(Vector2(1265, 0))
	await _seen(hub.get_node("Scenes/ReturnsNone"))
	var heard := {}
	var excuses: Array[String] = []
	HubVisit.forced = 1
	for i in 7:
		hub.queue_free()
		await frames(5)
		if i == 3:
			Party.cleared_missions.append(&"city_centre")
			Party.mark(&"hub_scene_centre")
		if i == 5:
			Party.mark(&"centre_chiyo_gone")
		hub = HUB.instantiate()
		add_child(hub)
		hero = hub.hero
		hero.input = input
		await stand_at(Vector2(696, 0))
		if i == 0:
			check(_shown("People/Ignis") and hub.station == station("Ignis"), "another day he's back, and you can talk to him")
			await press(&"move_up")
			var ignis: HubNpc = hub.get_node("People/Ignis")
			check(hub.panel.is_open and ignis.sprite.animation == &"talk" and ignis.sitting(), "...and he answers with his mouth full")
			heard[hub.panel._pages[0] if "_pages" in hub.panel else ""] = true
			await frames(12)
			await press(&"ui_cancel")
			await frames(15)
			continue
		var ignis_at := station("Ignis")
		heard[ignis_at.words()[0]] = true
		var again: String = ignis_at.words()[0]
		if i == 5:
			check(again.begins_with("They're just sitting"), "no spoon jokes on a sad visit")
		else:
			check(again not in excuses, "a new excuse about the spoon each visit: %s" % again)
			excuses.append(again)
	var spoon: HubTalks = load("res://data/hub/ignis_spoon.tres")
	for t in spoon.talks:
		check(t.keep_news and t.id != &"", "%s waits for its turn" % t.id)
		for line in t.first:
			check(StoryCaption.fits(line), "it fits: %s" % line)
	check(excuses.size() >= 5 and excuses.all(func(line: String) -> bool: return spoon.talks.any(func(t: HubTalk) -> bool: return t.first[0] == line)), "...and they come from his list")
	check(heard.size() >= 6, "every visit is about something else until they've all been heard (%d)" % heard.size())
	HubVisit.forced = 0
	hub.queue_free()
	await frames(5)
	hub = HUB.instantiate()
	add_child(hub)
	hero = hub.hero
	await frames(5)
	check(not _shown("People/Ignis") and station("Sakura").position == Vector2(1382.0, -192.0), "some days he isn't there")
	HubVisit.forced = 1
	hub.rest()
	for i in 200:
		await frames(1)
		if not hub._busy:
			break
	check(_shown("People/Ignis") and station("Sakura").position.y == 0.0, "resting on the bunks after Dock 19 can bring Ignis in and Sakura downstairs")
	HubVisit.forced = 0
	hub.rest()
	for i in 200:
		await frames(1)
		if not hub._busy:
			break
	check(not _shown("People/Ignis") and station("Sakura").position == Vector2(1382.0, -192.0), "...and resting again can send him back out")

	print("Always Renji at home")
	hub.queue_free()
	await frames(5)
	Party.lead_with(&"sakura")
	hub = HUB.instantiate()
	add_child(hub)
	hero = hub.hero
	hero.input = input
	await frames(5)
	check(Party.lead.id == &"renji" and hero.hero.id == &"renji", "whoever was leading, you're Renji in the bunker")
	hub.queue_free()
	await frames(5)
	check(Party.lead.id == &"sakura", "...and Sakura leads again outside")
	hub = HUB.instantiate()
	add_child(hub)
	await frames(5)


## She comes in as Nine, and goes out with the name the player picked.
func _naming() -> void:
	print("Naming Nine")
	await _visit(2, false)
	Party.name_volt(&"")
	check(Party.with_names("Volt's here. VOLT! 40 volts.") == "Nine's here. NINE! 40 volts.", "until then every Volt reads Nine")
	var scene: HubScene = hub.get_node("Scenes/NamingNine")
	await stand_at(Vector2(405, 0))
	for i in 60:
		await frames(1)
		if scene.playing:
			break
	check(scene.playing, "the scene starts at the noodle shop")
	await press(&"pause")
	for i in 120:
		await frames(1)
		if hub.panel.is_open:
			break
	check(hub.panel.is_open and hub.panel.rows.size() == 4, "skipping it still asks for a name, out of four")
	await frames(15)
	await press(&"ui_cancel")
	await frames(30)
	check(hub.panel.is_open and Party.volt_name == &"", "...and backing out asks again")
	await press(&"ui_down")
	await press(&"ui_accept")
	for i in 240:
		await frames(1)
		if not scene.playing:
			break
	check(Party.volt_name == &"kyu" and not scene.playing and not get_tree().paused and hero.input == input, "she's Kyu, and the scene lets go")
	check(not scene.due() and Party.get_hero(&"volt").display_name == "Kyu", "...for good, on the HUD too")
	check(StoryCaption.name_of("VOLT") == "KYU" and StoryCaption.name_of("NINE") == "NINE", "...and over the caption box")
	var kept := Party.save_state()
	Party.start_over()
	check(Party.volt_called() == "Nine", "a new game starts with Nine")
	Party.load_state(JSON.parse_string(JSON.stringify(kept)))
	check(Party.volt_called() == "Kyu", "a save keeps the name")
	kept.erase("volt_name")
	Party.load_state(JSON.parse_string(JSON.stringify(kept)))
	check(Party.volt_called() == "Volt", "a save from before there was a choice has Volt")


func _story() -> void:
	print("The bunker as the story moves on")
	var told := {}
	for n in 7:
		await _visit(n)
		check(_shown("People/SakuraAtHome") == (n > 0) and _shown("People/Kuro") == (n > 1) and _shown("People/Volt") == (n > 1),
			"chapter %d: the right people are here (Sakura %s, Kuro %s, Volt %s)" % [n, _shown("People/SakuraAtHome"), _shown("People/Kuro"), _shown("People/Volt")])
		for s: HubStation in hub.get_node("Stations").get_children():
			if s.talks == null or not s.usable():
				continue
			if s.speaker != ^"" and s.name != &"Cat":
				check(s.position.distance_to((s.get_node(s.speaker) as Node2D).position) < 30.0 or s.name == &"Subaru", "%s's prompt is where they stand" % s.name)
			var fresh := s.news() != null and (n == 0 or s.news().after == CHAPTERS[n - 1])
			var first := s.words()
			check(not first.is_empty(), "%s has something to say" % s.name)
			check(s.news() == null and not s.words().is_empty(), "...the news is said once, then the usual")
			if n > 0 and fresh:
				check(not told.has(first), "...and it's new")
				told[first] = true
	await _visit(5)
	check(_shown("Props/WantedSheet") and _shown("Props/KuroMat") and not _shown("Props/KuroMatByTheSofa"), "the rooms change too: posters go up. Kuro's mat stays by the wall (kuro_opens_up_test)")
	check(not _shown("Props/PlumCandle"), "no candle for Chiyo yet")
	Party.mark(&"centre_chiyo_gone")
	check(station("Sakura").news().after == &"centre_chiyo_gone" and station("Sakura").news() != null, "Sakura has news after Chiyo")

	print("Walks & floor transitions")
	HubNpc.stay_home = false
	await _visit(3, true)
	# Cross-floor route helper
	var up_route := hub.route_between(Vector2(1460, 0), Vector2(1360, -192))
	check(up_route.size() == 4 and up_route[0] == hub.stairs_bottom and up_route[1] == hub.stairs_mid and up_route[2] == hub.stairs_top,
		"route_between routes ground-to-1st via the stairwell")
	var down_route := hub.route_between(Vector2(1360, -192), Vector2(1460, 0))
	check(down_route.size() == 4 and down_route[0] == hub.stairs_top and down_route[1] == hub.stairs_mid and down_route[2] == hub.stairs_bottom,
		"route_between routes 1st-to-ground via the stairwell")
	var flat_route := hub.route_between(Vector2(1200, 0), Vector2(1500, 0))
	check(flat_route.size() == 1 and flat_route[0] == Vector2(1500, 0),
		"route_between stays direct on the same floor")

	for who: String in ["Lantern", "SakuraAtHome", "Kuro", "Volt"]:
		var npc: HubNpc = hub.get_node("People/" + who)
		var place := station(who.trim_suffix("AtHome"))
		var home := npc.home.x
		var trip := Array(npc.routine).find_custom(func(step: String) -> bool: return step.begins_with("go ") and step.get_slice(" ", 1).is_valid_float())
		var goal := npc.routine[trip].get_slice(" ", 1).to_float()
		npc.place(home, npc.home.y)
		npc._step = trip
		npc._carry_on()
		await frames(30)
		check(npc.sprite.animation == npc.travel_anim and npc.position.x != home, "%s goes off to do something" % who)
		check(npc.sprite.flip_h == (goal < home) and absf(place.position.x - npc.position.x) < 2.0, "...facing the way they go, and you can talk to them on the way")
		await frames(int(absf(goal - home) / npc.walk_speed * 60.0) - 15)
		check(npc.sprite.animation != npc.travel_anim and is_equal_approx(npc.position.x, goal), "...does it at the other end (%s)" % npc.sprite.animation)
		npc._step = Array(npc.routine).find("home", trip)
		npc._hold = 0.0
		npc._carry_on()
		await frames(int(absf(goal - home) / npc.walk_speed * 60.0) + 15)
		check(npc.sprite.animation != npc.travel_anim and is_equal_approx(npc.position.x, home) and npc.sprite.flip_h == npc.flip, "...and comes home again")
	await _company()
	# Over the stairs: Kuro goes down to the training post, and Lantern up to the sofa.
	var partway := hub.route_between(Vector2(1040, -48), Vector2(1460, 0))
	check(partway.size() == 2 and partway[0] == hub.stairs_bottom, "route_between turns back from halfway up")
	var climber: HubNpc = hub.get_node("People/Kuro")
	var climber_home := climber.home
	climber.walk_speed = 240.0
	climber._step = climber.routine.find("go downstairs 2264 left")
	climber._carry_on()
	await until(func() -> bool: return not climber._going)
	check(climber.position == Vector2(2264, 0) and climber.sprite.animation == &"light1", "Kuro takes the stairs down to the training post")
	var fighting := SpriteSheet.load_sheet("res://assets/heroes/kuro/anims.json")
	check(is_equal_approx(climber.sprite.offset.y, fighting.anchor.y - fighting.cell_size.y), "...with both feet on the floor")
	await frames(1)
	check(station("Kuro").global_position.distance_to(climber.global_position) < 2.0, "...and can be talked to there")
	climber._step = climber.routine.find("home")
	climber._carry_on()
	await until(func() -> bool: return not climber._going)
	check(climber.position == climber_home, "...then climbs back up")
	climber.walk_speed = 40.0
	var sitter: HubNpc = hub.get_node("People/Lantern")
	var sitter_home := sitter.home
	sitter.walk_speed = 240.0
	sitter._step = sitter.routine.find("go Sofa")
	sitter._carry_on()
	await until(func() -> bool: return not sitter._going)
	check(sitter.position == station("Sofa").position and sitter.sprite.animation == &"sit", "Lantern sits down on the sofa upstairs")
	check(not station("Sofa").usable(), "...so Renji can't take that seat")
	sitter.talk(true, 1300.0)
	check(sitter.sprite.animation == &"talk_sit", "...and Lantern talks sitting down")
	sitter.talk(false)
	sitter.place(sitter_home.x, sitter_home.y)
	sitter.walk_speed = 30.0
	check(station("Sofa").usable(), "...until Lantern goes")
	var walker: HubNpc = hub.get_node("People/Kuro")
	var at := walker.position
	walker.walk_to(at.x - 100.0, 60.0, func() -> bool: return false)
	await frames(30)
	check(walker.sprite.animation == &"walk" and walker.position.x < at.x - 20.0, "a cutscene can send Kuro across the room")
	walker.walk_to(at.x, 170.0, func() -> bool: return false)
	await frames(5)
	check(walker.sprite.animation == &"run", "...and hurry them")
	walker.walk_to_point(Vector2(1400, 0), 220.0, func() -> bool: return false)
	for i in 480:
		await frames(1)
		if not walker._on_the_way:
			break
	check(walker.position.distance_to(Vector2(1400, 0)) < 2.0, "walk_to_point can move any NPC across floors via the stairwell")
	walker.place(at.x, at.y)
	walker._step = walker.routine.find("go 1610 left")
	walker._carry_on()
	await frames(60)
	walker.busy = true
	await frames(90)
	check(walker.position.distance_to(at) < 1.0 and walker.sprite.animation != &"walk", "...whoever is out comes home when one starts")
	for i in walker.routine.size():
		walker._next()
		check(walker.sprite.animation != &"walk" and walker.position == at, "...and stays (%s)" % walker.sprite.animation)
	walker.busy = false
	walker.position.x = at.x + 0.01
	walker.flip = not walker.flip
	walker.busy = true
	await frames(4)
	check(walker.position == at and walker.sprite.flip_h == walker.flip, "...right to the spot, even from a hair away")
	walker.flip = not walker.flip
	walker.busy = false
	HubVisit.forced = 1
	await _visit(4, true)
	HubVisit.forced = 0
	var guest: HubNpc = hub.get_node("People/SakuraAtHome")
	for i in guest.routine.size():
		guest._next()
		check(guest.sprite.animation in [&"sit", &"polish", &"talk", &"laugh"] and guest.position.x == guest.home_x, "Sakura stays on the stool while Ignis is here (%s)" % guest.sprite.animation)
	HubNpc.stay_home = true

	print("Cutscenes")
	# One talk with Lantern after each ward, and nothing else about the plot.
	for chapter in CHAPTERS:
		var debriefs := hub.get_node("Scenes").get_children().filter(func(s: HubScene) -> bool: return s.after == chapter and s.position == Vector2(1260, 0))
		check(debriefs.size() == 1, "%s has one debrief" % chapter)
	for n in range(1, 7):
		await _visit(n, false)
		Party.mark(&"hub_scene_ignis")
		var scene: HubScene = hub.get_node("Scenes/" + SCENES[n - 1])
		await stand_at(Vector2(1230, 0))
		check(not scene.playing, "%s waits for Operations" % scene.name)
		input.axis = 1.0
		for i in 60:
			await frames(1)
			if scene.playing:
				break
		input.axis = 0.0
		check(scene.playing, "...and starts when you walk in")
		check(hub.get_node("Scenes").get_children().filter(func(s: HubScene) -> bool: return s.playing).size() == 1, "...alone")
		var sakura_npc: HubNpc = hub.get_node("People/SakuraAtHome")
		check(sakura_npc.standing and sakura_npc.sprite.animation != &"sit", "...Sakura stands in Operations instead of sitting in mid-air")
		if n >= 3:
			var kuro_npc: HubNpc = hub.get_node("People/Kuro")
			check(absf(kuro_npc.position.x - (scene.position.x + 190.0)) < 300.0, "...Kuro starts inside the Operations camera frame")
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
		check(not sakura_npc.standing and (hub.get_node("People/Kuro") as Node2D).position.distance_to(station("Kuro").position) < 2.0, "...and everybody's back in place")

	# 1st-floor Lounge cutscene: KuroSitsDown
	await _visit(5, true)
	Party.quests_done.append(&"thirty_two")
	Party.keepsakes.erase(&"hub_scene_kuro_sits")
	var kuro_sits: HubScene = hub.get_node("Scenes/KuroSitsDown")
	await stand_at(Vector2(1245, -192))
	for i in 60:
		await frames(1)
		if kuro_sits.playing:
			break
	check(kuro_sits.playing, "KuroSitsDown starts on the 1st-floor lounge")
	var lounge_sakura: HubNpc = hub.get_node("People/SakuraAtHome")
	var lounge_volt: HubNpc = hub.get_node("People/Volt")
	check(not lounge_sakura.standing, "...Sakura stays seated on the sofa")
	check(lounge_volt.standing and lounge_volt.sprite.animation != &"work", "...Volt stands in the lounge instead of working at an empty desk")
	check(absf(hero.global_position.x - lounge_volt.position.x) >= 40.0, "...Renji and Volt do not overlap")
	await press(&"pause")
	for i in 240:
		await frames(1)
		if not kuro_sits.playing:
			break
	await frames(30)
	check(not kuro_sits.playing and not lounge_volt.standing and is_equal_approx(lounge_volt.position.y, 0.0), "...and Volt returns downstairs afterwards")
