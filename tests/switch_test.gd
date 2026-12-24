extends Node
## Switching Renji -> Sakura -> Renji (and more) in Cinder Ward must not crash.
##   godot --headless --path . res://tests/switch_test.tscn

var failures: Array[String] = []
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


func _run() -> void:
	var level: Node = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	var hero: HeroController = level.get_node("Hero")
	hero.input = input
	await frames(30)
	print("Hero switch test")
	var first := hero.hero.id
	var prev := first
	for i in 6:
		input.tap(&"switch_hero")
		await frames(45)
		check(hero.hero.id != prev, "switch %d: %s -> %s" % [i + 1, prev, hero.hero.id])
		check(hero.state == HeroController.State.MOVE, "switch %d: back in control after tag-in" % (i + 1))
		prev = hero.hero.id
	check(hero.hero.id == first, "back on %s after an even number of switches" % first)
	input.axis = 1.0
	var x0 := hero.global_position.x
	await frames(20)
	input.axis = 0.0
	check(hero.global_position.x - x0 > 20.0, "hero can still run after switching")
	# Switch mid-air and mid-attack too.
	input.press(&"jump")
	await frames(8)
	input.tap(&"switch_hero")
	await frames(40)
	input.tap(&"light")
	await frames(3)
	input.tap(&"switch_hero")
	await frames(40)
	check(is_instance_valid(hero) and hero.hero != null, "switching mid-air and mid-attack")
	print("%d failure(s)" % failures.size())
	get_tree().quit(1 if failures else 0)
