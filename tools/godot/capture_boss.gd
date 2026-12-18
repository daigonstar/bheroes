extends Node
## Screenshots of the Archon Escort fight and the new enemies, for review
## without playing. Needs a real renderer (not --headless):
##   godot --path . res://tools/godot/capture_boss.tscn -- out_dir

var level: CinderWardLevel
var hero: HeroController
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
		await get_tree().physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	await wait(10)
	for spot in [Vector2(1080, 0), Vector2(2300, 0), Vector2(3150, 0), Vector2(3560, 150)]:
		hero.global_position = spot
		level.camera.snap_to_target()
		await wait(70)
		snap("enemies_%d" % int(spot.x))
	for e in level.get_node("Enemies").get_children():
		e.queue_free()
	hero.global_position = Vector2(3930, 150)
	level.camera.snap_to_target()
	await wait(5)
	var van := level.boss.van
	await wait(60)
	hero.global_position = Vector2(van.global_position.x - 230.0, 150)
	level.camera.snap_to_target()
	await wait(40)
	snap("van_arrives")
	for i in 300:
		await get_tree().physics_frame
		if van._muzzle_time > 0.0:
			break
	await get_tree().process_frame
	await get_tree().process_frame
	snap("turret_fires")
	van.cut_turret()
	await wait(14)
	snap("turret_cut")
	hero.global_position = Vector2(van.global_position.x - 230.0, 150)
	van._enter(MagVan.Mode.REV)
	await wait(30)
	snap("van_revs")
	await wait(25)
	snap("van_ram")
	van.take_hit(_hit(999, true))
	van.take_hit(_hit(999))
	await wait(40)
	snap("van_crash_debris")
	await wait(150)
	hero.global_position = Vector2(4300, 150)
	level.camera.snap_to_target()
	await wait(60)
	snap("sergeant")
	await wait(90)
	snap("sergeant_2")
	get_tree().quit()


func _hit(d: int, breaks := false) -> HitInfo:
	var h := HitInfo.new()
	h.damage = d
	h.facing = 1
	h.breaks_aegis = breaks
	return h
