extends Node
## Headless test for the bunker tutorial and custom interactable/pickup icons:
## every bunker lesson shows at its station, clears once performed, stays hidden
## during panels/map/cutscenes, respects Settings.hints, and every interactable
## action and pickup category resolves to a custom icon texture. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/bunker_tutorial_test.tscn

const HUB := preload("res://scenes/hub/safehouse.tscn")

var failures := 0
var hub: SafehouseHub
var hero: HeroController
var guide: LessonGuide


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func stand_at(x: float, y := 0.0) -> void:
	hero.global_position = Vector2(x, y)
	hero.velocity = Vector2.ZERO
	await frames(6)


func expect_lesson(x: float, teaches: String, label: String, y := 0.0) -> void:
	await stand_at(x, y)
	var got := guide.current.teaches if guide.current else "nothing"
	check(guide.current != null and guide.current.teaches == teaches,
		"%s (wanted %s, got %s)" % [label, teaches, got])


func expect_learned(teaches: String) -> void:
	await frames(4)
	check(LessonGuide.learned(teaches), "...doing it marks lesson/%s as learned" % teaches)
	check(guide.current == null or guide.current.teaches != teaches, "...and %s does not come back" % teaches)


func _ready() -> void:
	HubNpc.stay_home = true
	StoryScene.openings = false
	HubVisit.forced = 0
	_run.call_deferred()


func _run() -> void:
	print("Bunker tutorial & icons test")
	Settings.hints = true
	Party.start_over()
	Party.unlocked.assign([&"renji", &"sakura"])
	Party.mark(&"sakura_joined")
	Party.mark(&"hub_scene_arrival")
	hub = HUB.instantiate()
	add_child(hub)
	hero = hub.hero
	guide = hub.get_node_or_null(^"Stage/Lessons") as LessonGuide
	await frames(10)

	check(guide != null, "bunker has a Stage/Lessons LessonGuide")
	if guide == null:
		_finish()
		return

	check(guide.show_all_controls, "bunker LessonGuide leaves the HUD control bar unfiltered")
	check(guide.shows_control("MAP") and guide.shows_control("MOVE"), "HUD controls stay visible in the bunker")

	await _test_bunker_lessons()
	await _test_suppression_and_hints()
	_test_custom_icons()

	hub.queue_free()
	Sfx.stop_all()
	Music.stop(0.0)
	await frames(10)
	_finish()


func _test_bunker_lessons() -> void:
	print("Bunker lessons")
	# 1. Interact & cues at the lift landing.
	await expect_lesson(110, "hub_talk", "lift landing teaches UP to interact and amber/cyan cues")
	hub.use(hub.get_node(^"Stations/OldRegular") as HubStation)
	await hub.panel.close()
	await expect_learned("hub_talk")

	# 2. Unread lore glint at Plans.
	await expect_lesson(210, "hub_lore", "standing at unread lore teaches cyan glints")
	hub.use(hub.get_node(^"Stations/Plans") as HubStation)
	await hub.panel.close()
	await expect_learned("hub_lore")

	# 3. Courier board & contracts.
	await expect_lesson(216, "hub_board", "standing at the Courier Board teaches contracts")
	hub.open_board()
	await hub.panel.close()
	await expect_learned("hub_board")

	# 4. Subaru's shop.
	await expect_lesson(590, "hub_shop", "standing at Subaru's counter teaches the shop")
	hub.open_shop()
	await hub.panel.close()
	await expect_learned("hub_shop")

	# 5. City map & crew selection (Ground Floor Operations).
	await expect_lesson(1460, "hub_map", "standing at the map table teaches the city map")
	hub.open_map()
	hub.world_map.hide_now()
	hub.get_tree().paused = false
	hub.equip_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	await expect_learned("hub_map")

	# 6. Party & gear menu in Operations.
	await expect_lesson(1300, "hub_crew", "walking through Operations with a partner teaches equipping teammates")
	hub.equip_menu.open()
	await frames(4)
	hub.equip_menu.close()
	await expect_learned("hub_crew")

	# 7. Jukebox (1st Floor Lounge).
	await expect_lesson(1550, "hub_jukebox", "standing at the jukebox teaches unlocked music", -192.0)
	hub.open_jukebox()
	await hub.panel.close()
	await expect_learned("hub_jukebox")

	# 8. Save terminal (Ground Floor Operations).
	await expect_lesson(1760, "hub_save", "standing at the terminal teaches manual saving")
	hub.save_game()
	await hub.panel.close()
	await expect_learned("hub_save")

	# 8b. Weapon upgrade bench (Ground Floor Operations).
	await expect_lesson(2060, "hub_bench", "standing at the workbench teaches weapon upgrades")
	hub.open_bench()
	await hub.weapon_bench.close()
	await expect_learned("hub_bench")

	# 9. Bunks (rest, 1st Floor Barracks).
	await expect_lesson(1860, "hub_rest", "standing at the bunks teaches resting", -192.0)
	hub.rest()
	await expect_learned("hub_rest")
	# Wait for rest fade to finish so the hero is free again.
	for i in 140:
		if hub.is_free():
			break
		await frames(1)

	# 10. Soak tub (1st Floor Washroom).
	await expect_lesson(2490, "hub_soak", "standing at the tub teaches soaking for a buff", -192.0)
	hub.soak()
	await expect_learned("hub_soak")
	for i in 140:
		if hub.is_free():
			break
		await frames(1)


func _test_suppression_and_hints() -> void:
	print("Suppression & Tutorial hints toggle")
	Party.keepsakes.erase(&"lesson/hub_shop")
	await expect_lesson(590, "hub_shop", "unlearned lesson shows when free")

	hub.open_shop()
	await frames(4)
	check(guide.current == null, "lesson hides while HubPanel is open")
	Party.keepsakes.erase(&"lesson/hub_shop")  # opening the shop teaches it
	await hub.panel.close()
	await frames(6)
	check(guide.current != null and guide.current.teaches == "hub_shop", "lesson returns when HubPanel closes")

	Settings.hints = false
	await frames(4)
	check(guide.current == null, "Tutorial hints = false disables bunker lessons")
	Settings.hints = true


func _test_custom_icons() -> void:
	print("Custom interactable & pickup icons")
	for icon_name in [
		&"talk", &"shop", &"map", &"rest", &"travel", &"save", &"jukebox",
		&"soak", &"board", &"courier", &"bench", &"lore", &"pet", &"use", &"look",
		&"pickup_lore", &"pickup_ember_core", &"pickup_memory", &"pickup_echo_shard",
		&"pickup_capsule", &"pickup_stamp", &"pickup_ticket", &"pickup_tag",
		&"pickup_gear", &"pickup_consumable", &"pickup_material",
	]:
		var tex := InteractIcons.get_icon(icon_name)
		check(tex != null and tex.get_width() > 0, "icon '%s' loads cleanly" % String(icon_name))

	# Every station in the bunker resolves to a valid custom icon.
	for s: HubStation in hub.get_node(^"Stations").get_children():
		var name_id := InteractIcons.station_icon(s)
		var tex := InteractIcons.get_icon(name_id)
		check(tex != null, "station %s resolves to icon '%s'" % [s.name, String(name_id)])

	# Interactable prompt mapping.
	for pair in [["TALK", &"talk"], ["READ", &"lore"], ["REST", &"rest"], ["SHOP", &"shop"], ["EXIT", &"travel"], ["USE", &"use"], ["LOOK", &"look"]]:
		check(InteractIcons.interactable_icon(pair[0]) == pair[1], "Interactable '%s' maps to '%s'" % [pair[0], String(pair[1])])


func _finish() -> void:
	print("bunker_tutorial_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)
