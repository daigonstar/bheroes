extends Node
## Triggers every pop-up banner the way the game does (the hero's own signals,
## the party's, the ward-clear relay, the save light) and saves a picture of
## each, to check none is missing. Needs a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_banners.tscn -- out_dir

var out_dir := "user://captures"
var level: CinderWardLevel
var shot := 0


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


func snap(what: String) -> void:
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/banner_%02d_%s.png" % [out_dir, shot, what])
	shot += 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Party.reset()
	Party.unlocked = [&"renji"]
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	var hero: HeroController = level.hero
	hero.input = ScriptedInput.new()
	for i in 20:
		await get_tree().physics_frame
	hero._invulnerable = 999.0
	hero.parried.emit()
	await snap("parry")
	hero.aegis_broken.emit()
	await snap("guard_break")
	Party.hp_changed.emit(Party.lead.id, 10, 100)
	await snap("warning")
	hero.ember_changed.emit(HeroController.EMBER_MAX)
	await snap("super_ready")
	Party.leveled_up.emit(Party.lead.id, 2)
	await snap("level_up")
	Party.hero_fell.emit(Party.lead, Party.lead)
	await snap("hero_down")
	hero.died.emit()
	await snap("mission_failed")
	level.call(&"_on_relay_entered", hero)
	await snap("ward_clear")
	Saves._light.show_result(true)
	await snap("saved")
	get_tree().quit()
