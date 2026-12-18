extends Node
## Screenshots of attack lighting and particles (swings, hits, Flame Dash,
## enemy bolts) and the equip menu, for review without playing.
## Needs a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_attack_fx.tscn -- out_dir

var level: CinderWardLevel
var hero: HeroController
var input := ScriptedInput.new()
var out_dir := "user://captures"
var shot := 0


func _ready() -> void:
	_run.call_deferred()


func snap(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_png("%s/%02d_%s.png" % [out_dir, shot, name])
	shot += 1


func wait(n: int) -> void:
	for i in n:
		hero._invulnerable = 2.0
		Party.restore_hp()
		await get_tree().process_frame


## Wait until an attack light shows up (the swing or hit), then a frame more.
func wait_for_light(limit := 60) -> void:
	for i in limit:
		await wait(1)
		if not get_tree().get_nodes_in_group(&"attack_light").is_empty():
			break
	await wait(1)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	await wait(10)
	# Find the first enemy and stand next to it.
	var enemy: Node2D = null
	for e in level.get_node("Enemies").get_children():
		if e is Enemy and e.global_position.x > 600:
			enemy = e
			break
	for e in level.get_node("Enemies").get_children():
		if e != enemy:
			e.queue_free()
	enemy.aegis_max = 0
	enemy.aegis_hp = 0
	hero.global_position = enemy.global_position + Vector2(-40, 0)
	hero.facing = 1
	level.camera.snap_to_target()
	await wait(30)
	input.tap(&"attack_light")
	await wait_for_light()
	snap("light_swing")
	await wait(3)
	snap("light_hit")
	await wait(60)
	input.tap(&"attack_heavy")
	await wait_for_light()
	snap("heavy_swing")
	await wait(3)
	snap("heavy_hit")
	await wait(50)
	hero.global_position = enemy.global_position + Vector2(-120, 0)
	await wait(20)
	input.tap(&"dash")
	await wait(4)
	snap("flame_dash")
	await wait(60)
	# An enemy bolt flying through the dark.
	Bolt.fire(level, hero.global_position + Vector2(160, -30), Vector2(-200, 0), {"damage": 6, "source": enemy})
	await wait(20)
	snap("enemy_bolt")
	await wait(60)
	# The equip menu after equipping an item.
	level.get_node("UI/EquipMenu").open()
	level.get_node("UI/EquipMenu")._accept()
	level.get_node("UI/EquipMenu")._accept()
	await wait(4)
	snap("equip_menu")
	get_tree().quit()
