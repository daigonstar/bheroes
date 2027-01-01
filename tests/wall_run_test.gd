extends Node
## Nobody runs on the spot: pushing against a wall stands a hero or an enemy
## still, and turning away from it sets them running again. Run:
## godot --headless --path . --fixed-fps 60 res://tests/wall_run_test.tscn

const STEPS: Array[StringName] = [&"run", &"walk", &"idle_to_run"]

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


## How many of the next `n` frames `who` spends taking steps.
func steps_taken(who: Node, n: int) -> int:
	var count := 0
	for i in n:
		await get_tree().physics_frame
		if who.sprite.animation in STEPS:
			count += 1
	return count


func _run() -> void:
	print("Running into walls")
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	var hero: HeroController = room.get_node("Hero")
	var input := ScriptedInput.new()
	hero.input = input
	room.get_node("Dummy").queue_free()
	room.get_node("Trooper").queue_free()
	await frames(20)

	for id: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		hero.apply_hero(Party.get_hero(id))
		for side: int in [1, -1]:  # the step's left face, then the room's left wall
			hero.global_position = Vector2(620.0 if side > 0 else 60.0, 319.0)
			hero.velocity = Vector2.ZERO
			input.axis = 0.0
			await frames(40)
			input.axis = side
			await frames(6)
			check(hero.sprite.animation in STEPS, "%s runs up to the wall (%s)" % [id, hero.sprite.animation])
			await frames(70)
			check(hero.is_on_wall() and hero.is_on_floor(), "...and reaches it")
			var steps := await steps_taken(hero, 40)
			check(steps == 0 and hero.sprite.animation == &"idle", "...then stands still, still pushing (%d frames of steps, %s)" % [steps, hero.sprite.animation])
			check(hero.sprite.is_playing() and hero.sprite.speed_scale == 1.0, "...breathing as usual")
			input.axis = side * 0.5
			steps = await steps_taken(hero, 20)
			check(steps == 0, "...with the stick half tilted too (%d)" % steps)
			input.axis = -side
			await frames(15)
			check(hero.sprite.animation == &"run", "...and runs when turning away")
	input.axis = 0.0

	for path: String in ["trooper", "ignis_rival"]:
		var enemy: Enemy = load("res://scenes/enemies/%s.tscn" % path).instantiate()
		enemy.position = Vector2(660, 319)
		room.add_child(enemy)
		enemy.set_physics_process(false)  # driven by hand below, without its thinking
		await frames(2)
		var walking := 0
		for i in 80:
			await get_tree().physics_frame
			enemy.velocity = Vector2(60, 60)
			enemy._play(&"run")
			if i < 5 and enemy.sprite.animation in STEPS:
				walking += 1
			enemy._move()
		check(walking == 5, "%s walks up to the wall (%d)" % [path, walking])
		check(enemy.is_on_wall() and enemy.sprite.animation == &"idle", "...and stands still against it (%s)" % enemy.sprite.animation)
		enemy.velocity = Vector2(-60, 60)
		enemy._move()
		enemy._play(&"run")
		check(enemy.sprite.animation in STEPS, "...and walks away from it")
		enemy.queue_free()

	print("ALL PASSED" if failures.is_empty() else "%d FAILED" % failures.size())
	get_tree().quit(0 if failures.is_empty() else 1)
