extends Node
## Headless test that good gear never makes a hero untouchable and that beaten
## enemies stay beaten. It uses the levels and gear from a real save that had
## finished all five wards, where ordinary hits did 1 damage and troopers got
## back up after three seconds. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/damage_test.tscn

const GEAR := [&"directors_coat", &"watcher_lens", &"stoker_gloves", &"kindred_ring"]
const LEVEL := 13
## The practice trooper is meant to get up again.
const MAY_RETURN := ["res://scenes/rooms/test_room.tscn"]

var failures: Array[String] = []


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _run() -> void:
	print("Damage and staying down test")
	_nobody_gets_up()
	await _hits_hurt()
	print("Result: %s" % ("PASS" if failures.is_empty() else "%d FAILED" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)


## Every enemy placed in every stage and side area, and every enemy scene that a
## fight can call in.
func _nobody_gets_up() -> void:
	var looked_at := 0
	for dir: String in ["res://scenes/enemies", "res://scenes/levels", "res://scenes/areas", "res://scenes/rooms"]:
		for file in ResourceLoader.list_directory(dir):
			var path := dir.path_join(file)
			if not path.ends_with(".tscn") or MAY_RETURN.has(path):
				continue
			var scene: Node = (load(path) as PackedScene).instantiate()
			var back := PackedStringArray()
			for node: Node in [scene] + scene.find_children("*", "", true, false):
				if node is Enemy:
					looked_at += 1
					if not node.passive and node.respawn_time >= 0.0:
						back.append(node.name)
			scene.free()
			if not back.is_empty():
				check(false, "%s: beaten enemies stay down (these get up: %s)" % [file, ", ".join(back)])
	check(looked_at > 100, "looked at every placed enemy (%d)" % looked_at)


func _hits_hurt() -> void:
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	var hero: HeroController = room.get_node("Hero")
	hero.input = ScriptedInput.new()
	for node in get_tree().get_nodes_in_group(&"enemy"):
		node.queue_free()
	await get_tree().physics_frame

	Party.levels[&"renji"] = LEVEL
	for i in GEAR.size():
		Party.owned.append(GEAR[i])
		var item := Party.get_item(GEAR[i])
		var slot: StringName = [&"body", &"head", &"acc1", &"acc2"][i]
		check(item != null and Party.equip(&"renji", slot, GEAR[i]), "%s goes on" % GEAR[i])
	Party.restore_hp()
	hero.hp = Party.get_hp(&"renji")
	check(hero.stats.defense >= 15, "an hour's armour (defence %d, %d health)" % [hero.stats.defense, hero.hp])

	var last := 0
	for mission in MissionData.all():
		# A trooper standing in that ward's stage, without loading the stage.
		var stage := Node2D.new()
		stage.scene_file_path = mission.scene
		room.add_child(stage)
		var trooper: Trooper = load("res://scenes/enemies/trooper.tscn").instantiate()
		trooper.frozen = true
		trooper.position = Vector2(-4000, 0)
		stage.add_child(trooper)
		var lost := _take(hero, trooper, trooper.attack.damage)
		check(lost >= last and lost >= 3, "%s: a trooper's baton does %d damage" % [mission.id, lost])
		last = lost
		stage.queue_free()
	var full := Party.max_hp_of(&"renji")
	check(last * 30 >= full, "%d of the last ward's weakest hits are enough to go down" % ceili(float(full) / last))

	# The same hit again and again really does finish the hero.
	var blows := 0
	while hero.state != HeroController.State.DEAD and blows < 200:
		_take(hero, null, 14, false)
		blows += 1
	check(hero.state == HeroController.State.DEAD, "the hero can die (after %d hits)" % blows)


func _take(hero: HeroController, from: Node2D, damage: int, heal := true) -> int:
	if heal:
		Party.restore_hp()
		hero.hp = Party.get_hp(&"renji")
	hero._invulnerable = 0.0
	var hit := HitInfo.new()
	hit.damage = damage
	hit.source = from
	var before := hero.hp
	hero.take_hit(hit)
	return before - hero.hp
