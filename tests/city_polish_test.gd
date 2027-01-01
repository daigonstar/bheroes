extends Node
## Headless tests for City Centre white ambient, crowd platform avoidance,
## character quest tracker (Kuro, Volt, Sakura), and Chiyo's Recovery access.
##   godot --headless --path . --fixed-fps 60 res://tests/city_polish_test.tscn

var failures: Array[String] = []


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _run() -> void:
	Party.reset()
	var level: CityCentreLevel = load("res://scenes/levels/city_centre.tscn").instantiate()
	add_child(level)
	await frames(20)

	_test_white_ambient()
	await _test_crowd_platform_avoidance(level)
	_test_hero_quest_tracker()
	await _test_chiyo_recovery_access(level)

	level.queue_free()
	await frames(5)
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures else 0)


func _test_white_ambient() -> void:
	print("City Centre side areas: white ambient")
	var areas_white := true
	for area: SideArea in get_tree().get_nodes_in_group(&"side_area"):
		if not area.ambient.is_equal_approx(Color.WHITE):
			areas_white = false
	check(areas_white, "all City Centre side areas use white ambient")


func _test_crowd_platform_avoidance(level: CityCentreLevel) -> void:
	print("Crowd platform avoidance")
	var crowds := get_tree().get_nodes_in_group(Crowd.GROUP)
	check(not crowds.is_empty(), "City Centre has crowds")
	var clean_spans := true
	var clean_people := true
	for node in crowds:
		var crowd := node as Crowd
		var root := crowd.get_parent()
		while root and not (root is SideDistrict or root is CinderWardLevel):
			root = root.get_parent()
		var level_node := root.get_node_or_null(^"Level") as Node2D if root else null
		if level_node == null:
			continue
		var floor_y := crowd.global_position.y
		var head_y := floor_y - Crowd.PERSON_HEIGHT
		var spans := crowd.walk_spans()
		for child in level_node.get_children():
			var block := child as SolidBlock
			if block == null:
				continue
			var top := block.global_position.y
			var bottom := top + block.size.y
			if top >= floor_y or bottom <= head_y:
				continue
			var b_left := block.global_position.x
			var b_right := b_left + block.size.x
			for s in spans:
				var s_left := crowd.global_position.x + s.x
				var s_right := crowd.global_position.x + s.y
				if s_left < b_right and s_right > b_left:
					clean_spans = false
			for who in crowd._people:
				var px: float = crowd.global_position.x + who["x"]
				if px >= b_left and px <= b_right:
					clean_people = false
	check(clean_spans, "no crowd walk span overlaps a head-height platform or obstacle")
	check(clean_people, "no spawned crowd passer-by stands inside a platform or obstacle")


func _do_every_step(quest_id: StringName) -> void:
	for step in Party.get_quest(quest_id).steps:
		for id: StringName in step.needs:
			Party.mark(id)


func _test_hero_quest_tracker() -> void:
	print("Character quest tracker")
	Party.reset()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	check(HeroQuestTracker.entry_for(&"ward7").is_empty(), "empty before Ward-7 is cleared")

	# Kuro's quest (Thirty-Two) in Ward-7.
	Party.cleared_missions.append(&"ward7")
	Party.set_pair([&"renji", &"kuro"])
	var kuro_wait := HeroQuestTracker.entry_for(&"ward7")
	check(not kuro_wait.is_empty() and not kuro_wait.started and kuro_wait.title == "Thirty-Two", "tracks Kuro's waiting quest before it starts")
	Party.start_quest(&"thirty_two")
	var kuro_s1 := HeroQuestTracker.entry_for(&"ward7")
	check(kuro_s1.started and kuro_s1.step_label == "1/4" and kuro_s1.objective.contains("water tank"), "tracks Kuro step 1")
	Party.mark(&"tw_lio")
	var kuro_s2 := HeroQuestTracker.entry_for(&"ward7")
	check(kuro_s2.step_label == "2/4" and kuro_s2.objective.contains("Tailor"), "advances to Kuro step 2")
	_do_every_step(&"thirty_two")
	check(Party.finish_quest(&"thirty_two"), "it can be finished once every step is done")
	check(HeroQuestTracker.entry_for(&"ward7").is_empty(), "clears Kuro's tracker once finished")

	# Volt's quest (Good Morning, Nine) in City Centre.
	Party.cleared_missions.append(&"city_centre")
	Party.set_pair([&"renji", &"volt"])
	var volt_wait := HeroQuestTracker.entry_for(&"city_centre")
	check(not volt_wait.is_empty() and not volt_wait.started and volt_wait.title == "Good Morning, Nine", "tracks Volt's waiting quest before it starts")
	Party.start_quest(&"good_morning_nine")
	var volt_s1 := HeroQuestTracker.entry_for(&"city_centre")
	check(volt_s1.started and volt_s1.step_label == "1/6" and volt_s1.objective.contains("Silver Arcade"), "tracks Volt step 1")
	Party.mark(&"gn_shop")
	var volt_s2 := HeroQuestTracker.entry_for(&"city_centre")
	check(volt_s2.step_label == "2/6" and volt_s2.objective.contains("goods lift"), "advances to Volt step 2")
	_do_every_step(&"good_morning_nine")
	check(Party.finish_quest(&"good_morning_nine"), "it can be finished once every step is done")
	check(HeroQuestTracker.entry_for(&"city_centre").is_empty(), "clears Volt's tracker once finished")


func _test_chiyo_recovery_access(level: CityCentreLevel) -> void:
	print("Chiyo Recovery room access")
	Party.reset()
	var hero := level.hero
	var door := level.get_node("Stage/Doors/RecoveryDoor") as BuildingDoor
	var recovery := level.get_node("Areas/Recovery")
	var bed := recovery.get_node("Stage/Quests/Bed12") as ChiyoGoodbye
	var card := recovery.get_node("Stage/Quests/NameCard") as QuestGiver

	check(door.travel(hero), "RecoveryDoor in Ward Zero enters Recovery")
	await frames(5)
	check(level.side_area != null and level.side_area.title == "RECOVERY", "hero arrives inside Recovery")
	check(not bed.usable(), "Bed 12 is not usable before Chiyo's bench and cord")

	Party.start_quest(&"centre_walk_me")
	Party.mark(&"centre_chiyo_bench")
	Party.mark(&"centre_mem_cord")
	check(bed.usable(), "Bed 12 is usable once the cord is collected, even without clicking the bench ticket first")
	await bed.play(true)
	check(Party.has_mark(&"centre_chiyo_called") and Party.has_mark(&"centre_chiyo_gone"), "playing Bed 12 completes both called and gone marks")
	check(card.usable(), "Chiyo's name card is usable right after Bed 12")
