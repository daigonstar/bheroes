extends Node
## Headless test for Cinder Ward's three tall areas (the Cinder Stack, the
## Downworks, Kiln Heights): every jump and lift on the way up, every drop on
## the way down, the locked fight in the sump, and the four side quests.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/heights_test.tscn

const LAYOUT := "res://levels/cinder_heights/layout.json"
## Each climb in order. "*" is a lift: ride it from one end to the other.
const STACK := ["StackHall", "StackCrate", "StackWalk1", "StackWalk2", "StackWalk3", "*FurnaceHoist", "StackWalk4", "StackWalk5",
	"StackWalk6", "StackWalk7", "StackWalk8", "StackWalk9", "StackWalk10", "ChimneyFloor", "FlueRung1", "FlueRung2", "FlueRung3",
	"FlueRung4", "*FlueHoist", "FlueRung5", "FlueRung6", "FlueRung7", "FlueRung8", "FlueRung9", "FlueRung10", "StackCrown"]
const KILN := ["KilnStreet", "KilnCrate", "KilnStep1", "KilnStep2", "KilnStep3", "KilnStep4", "KilnStep5", "KilnStep6", "*CradleEast", "KilnStep7",
	"KilnStep8", "KilnStep9", "KilnStep10", "KilnStep11", "KilnStep12", "KilnStep13", "KilnStep14", "*CradleAcross", "KilnStep15",
	"KilnStep16", "KilnStep17", "KilnStep18", "KilnStep19", "KilnStep20", "KilnStep21", "*CradleWest", "KilnRoofBridge", "KilnRoofRight"]
const SHORT := [["StackCrown", "CrownLeft"], ["FlueRung10", "StackCrownEast"], ["StackCrownEast", "CrownRight"], ["*CradleWest", "KilnRoofLeft"], ["SumpFloor", "SumpCrate"], ["SumpCrate", "SumpPipe"]]
## Drops: walk off at x, land on the next.
const DOWN := [["Drain1", 805.0, "Drain2"], ["Drain2", 1600.0, "Drain2Step"], ["Drain2Step", 1740.0, "Drain3"], ["Drain3", 230.0, "Drain3Step"],
	["Drain3Step", 380.0, "Drain4"], ["Drain4", 1540.0, "Drain4Step"], ["Drain4Step", 1700.0, "Drain5"], ["Drain5", 400.0, "Drain5Step1"],
	["Drain5Step1", 200.0, "Drain5Step2"], ["Drain5Step2", 360.0, "Drain5Step3"], ["Drain5Step3", 260.0, "SumpFloor"]]

var failures: Array[String] = []
var level: CinderWardLevel
var side: SideDistrict
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func can_move() -> void:
	for i in 120:
		if hero.state == HeroController.State.MOVE and hero.is_on_floor():
			return
		await get_tree().physics_frame


func rect_of(what: String, far := false) -> Rect2:
	if what.begins_with("*"):
		var lift := side.get_node("Stage/Platforms/" + what.substr(1)) as MovingPlatform
		return Rect2(lift._home + (lift.travel if far else Vector2.ZERO), lift.size)
	var b := side.get_node("Level/" + what) as SolidBlock
	return Rect2(b.position, b.size)


func put(x: float, y: float) -> void:
	hero.global_position = side.global_position + Vector2(x, y)
	hero.velocity = Vector2.ZERO
	await frames(3)
	await can_move()


func local() -> Vector2:
	return hero.global_position - side.global_position


## Hold a lift still at one end, the way it waits there.
func park(what: String, far: bool) -> void:
	var lift := side.get_node("Stage/Platforms/" + what.substr(1)) as MovingPlatform
	lift.set_cycle_time(lift.wait_time + lift.travel_time if far else 0.0)


## Jump from one block to the next, from the closest spot a player would pick.
func hop(from: String, to: String) -> void:
	var a := rect_of(from, true)
	var b := rect_of(to)
	var left := maxf(a.position.x, b.position.x)
	var right := minf(a.end.x, b.end.x)
	var x := (left + right) / 2.0
	var dir := 0.0
	if right - left < 24.0:
		dir = 1.0 if b.get_center().x > a.get_center().x else -1.0
		x = a.end.x - 14.0 if dir > 0.0 else a.position.x + 14.0
	elif not to.begins_with("*") and (side.get_node("Level/" + to) as SolidBlock).one_way == false:
		dir = 1.0  # a solid block: jump up at it from the side
		x = b.position.x - 24.0
	if from.begins_with("*"):
		park(from, true)
	await put(x, a.position.y)
	if from.begins_with("*"):
		park(from, true)
	if to.begins_with("*"):
		park(to, false)
	input.axis = dir
	input.press(&"jump")
	var landed := false
	for i in 90:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = absf(local().y - b.position.y) < 4.0
			break
	input.axis = 0.0
	input.release(&"jump")
	check(landed, "%s to %s (at %.0f, %.0f)" % [from, to, local().x, local().y])
	if to.begins_with("*") and landed:
		var lift := side.get_node("Stage/Platforms/" + to.substr(1)) as MovingPlatform
		lift.set_cycle_time(lift.wait_time)
		await frames(ceili(lift.travel_time * Engine.physics_ticks_per_second) + 4)
		check(local().distance_to(Vector2(local().x, rect_of(to, true).position.y)) < 4.0 and hero.is_on_floor(), "%s carries the hero to the far end" % to.substr(1))


func climb(names: Array) -> void:
	for i in names.size() - 1:
		await hop(names[i], names[i + 1])


func switch(id: StringName) -> QuestSwitch:
	for s in side.get_node("Quests").get_children():
		if s is QuestSwitch and s.mark_id == id:
			return s
	return null


func giver(n: String) -> QuestGiver:
	return side.get_node("Quests/" + n)


func beat(enemy: Enemy) -> void:
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 400:  # a boss can't be hurt past halfway until it has changed
		if enemy.state == Enemy.State.DEAD:
			return
		var hit := HitInfo.new()
		hit.damage = 200
		hit.source = hero
		hit.breaks_aegis = true
		enemy.take_hit(hit)
		await frames(1)


## Without the contract the Dredger isn't there, but Wick's quest still works.
func _before_the_contract() -> void:
	Party.reset()
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	await frames(3)
	hero = level.hero
	hero.input = input
	side = level.get_node("Heights")
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	var arena: AmbushArena = side.get_node("Stage/Ambushes/SumpAmbush")
	check(get_tree().get_nodes_in_group(&"cinder_enemy").all(func(e: Node) -> bool: return not e is Dredger), "no contract, no Dredger")
	check(arena._enemies.size() == 2, "only the two drones wait in the sump (%d)" % arena._enemies.size())
	await put(1510, 14100)
	check(not side.get_node("Stage/Story/SumpBeat").done, "nobody talks about something big down there")
	await put(700, 14100)
	check(arena.is_locked() and not arena.get_node("Boss").bar.visible, "the drones' fight starts without a boss bar")
	for enemy in arena._enemies:
		await beat(enemy)
	await frames(10)
	check(arena.is_cleared() and Party.has_mark(&"sump_clear"), "beating the drones clears the sump for Wick")
	check(not Party.has_mark(&"dredger_beaten"), "...but doesn't count for the contract")
	level.queue_free()
	await frames(3)


func _run() -> void:
	await _before_the_contract()
	Party.reset()
	Party.start_quest(&"board_sump_dredger")
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	await frames(3)
	hero = level.hero
	hero.input = input
	side = level.get_node("Heights")
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	for beat_node in side.get_node("Stage/Story").get_children():
		beat_node.process_mode = Node.PROCESS_MODE_DISABLED
	for hazard in side.get_node("Stage/Hazards").get_children():
		hazard.process_mode = Node.PROCESS_MODE_DISABLED
	var arena: AmbushArena = side.get_node("Stage/Ambushes/SumpAmbush")
	var made = JSON.parse_string(JSON.stringify(StageLayout.collect(side, side.px_per_metre)))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
	made.erase("comment")
	saved.erase("comment")
	check(JSON.stringify(made, "", true) == JSON.stringify(saved, "", true), "layout.json matches the scene (if not: open and save cinder_heights.tscn)")
	check(arena._enemies.size() == 3, "the sump's fight waits for the Dredger and two drones (%d)" % arena._enemies.size())
	for person: HubNpc in side.get_node("People").get_children():
		check(person.sprite != null, "%s is standing there" % person.name)

	# Enemies are out of the way of the climbs.
	var homes := {}
	for enemy: Node2D in side.get_node("Enemies").get_children():
		homes[enemy] = enemy.position
		enemy.position.x -= 9000.0
	arena.process_mode = Node.PROCESS_MODE_DISABLED
	await climb(STACK)
	await climb(KILN)
	for pair in SHORT:
		await hop(pair[0], pair[1])
	for drop: Array in DOWN:
		var a := rect_of(drop[0])
		await put(clampf(drop[1], a.position.x + 12.0, a.end.x - 12.0), a.position.y)
		hero.global_position = side.global_position + Vector2(drop[1], a.position.y + 2.0)
		await frames(6)
		for i in 120:
			await get_tree().physics_frame
			if hero.is_on_floor():
				break
		check(absf(local().y - rect_of(drop[2]).position.y) < 3.0, "down from %s to %s (at %.0f, %.0f)" % [drop[0], drop[2], local().x, local().y])
	for enemy: Node2D in homes:
		enemy.position = homes[enemy]

	# The way out of the sump is this side of the fight.
	await put(100, 14100)
	arena.process_mode = Node.PROCESS_MODE_INHERIT
	await frames(5)
	check(not arena.is_locked(), "the outfall can be reached without the fight")
	await put(700, 14100)
	check(arena.is_locked(), "walking on starts it")
	for enemy in arena._enemies:
		await beat(enemy)
	await frames(10)
	check(arena.is_cleared() and Party.has_mark(&"sump_clear"), "beating the Dredger clears the sump")
	check(Party.has_mark(&"dredger_beaten"), "...and counts for the contract")

	# Quests.
	await put(1000, 9284)
	giver("Mags").use()
	switch(&"stack_whistle").use()
	check(not Party.has_mark(&"stack_whistle"), "no steam, no whistle")
	for id: StringName in [&"stack_valve_1", &"stack_valve_2", &"stack_valve_3", &"stack_whistle"]:
		switch(id).use()
	giver("Mags").use()
	check(not Party.quests_done.has(&"six_oclock") and not side.get_node("Quests/MagsHollow").awake, "Mags can't wake while the relay is up")
	Party.cleared_missions.append(&"cinder_ward")
	giver("Mags").use()
	check(Party.quests_done.has(&"six_oclock") and Party.owned.has(&"stoker_gloves") and side.get_node("Quests/MagsHollow").awake, "three valves and the whistle wake Mags")
	giver("WickQuest").use()
	giver("WickQuest").use()
	check(not Party.quests_done.has(&"bottle_post"), "Wick needs the bottles")
	giver("MrLund").use()
	switch(&"post_12").use()
	check(not Party.has_mark(&"post_12"), "nothing to post without the bag")
	for find in side.get_node("Finds").get_children():
		if find is KeepsakePickup:
			hero.global_position = find.global_position
			hero.velocity = Vector2.ZERO
			await frames(4)
	check(Party.collectable_count(&"cinder_ward") == Vector2i(6, 20), "all six postcards found")
	giver("WickQuest").use()
	check(Party.quests_done.has(&"bottle_post") and Party.owned.has(&"harbour_glass"), "Wick hands over the letters")
	for id: StringName in [&"post_12", &"post_23", &"post_31"]:
		switch(id).use()
	giver("MrLund").use()
	check(Party.quests_done.has(&"last_round") and Party.owned.has(&"post_strap") and side.get_node("Quests/LundHollow").awake, "three letters wake Mr. Lund")
	giver("NadiaQuest").use()
	for n in ["RoofDrone1", "RoofDrone2", "RoofTrooper"]:
		await beat(side.get_node("Enemies/" + n))
	giver("NadiaQuest").use()
	check(Party.quests_done.has(&"mind_the_tomatoes"), "Nadia gets her roof back")

	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)
