extends Node
## Screenshots of the boss fights for review without playing: each entrance, the
## name card and a bit of the fight, plus the van's wreck and the signs along the
## way. Needs a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_boss.tscn -- out_dir [stage ...]
## Stages: cinder_ward ward7 flooded_metro dock19 city_centre ward3 (all if left out).

const STAGES := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]

var level: CinderWardLevel
var hero: HeroController
var out_dir := "user://captures"
var stage := ""
var shot := 0


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


func snap(what: String) -> void:
	RenderingServer.render_loop_enabled = true  # off in between: only the shots are drawn
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%02d_%s.png" % [out_dir, stage, shot, what])
	shot += 1
	RenderingServer.render_loop_enabled = false


func wait(n: int) -> void:
	for i in n:
		if hero.state != HeroController.State.DODGE:
			hero._invulnerable = 999.0
		await get_tree().physics_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	for id: String in (args.slice(1) if args.size() > 1 else STAGES):
		stage = id
		shot = 0
		await _capture()
	get_tree().quit()


func _capture() -> void:
	Party.reset()
	Party.unlocked = [&"renji"]
	if stage != "cinder_ward":
		Party.join(&"sakura")
	level = load("res://scenes/levels/%s.tscn" % stage).instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = ScriptedInput.new()
	await wait(10)
	for omen: BossOmen in level.get_node("Omens").get_children():
		if omen.kind == BossOmen.Kind.HUSH:
			continue
		var back := 330.0 if omen.kind == BossOmen.Kind.WATCHER else -5.0
		hero.global_position = omen.global_position - Vector2(back, 0)
		hero.velocity = Vector2.ZERO
		level.camera.snap_to_target()
		await wait(45)
		await snap("sign_" + omen.name.to_snake_case())
	var fight := level.boss
	hero.global_position = Vector2(fight.trigger_x + 5.0, fight.floor_y)
	level.camera.snap_to_target()
	await wait(150)
	await snap("entrance")
	await wait(200)
	await snap("entrance_2")
	for i in 6000:  # as long as the longest talk
		await wait(1)
		if fight.card.is_showing():
			break
	await wait(28)
	await snap("name")
	for i in 5:
		await wait(110)
		await snap("fight_%d" % i)
	if fight is ArchonEscort:
		await _van(fight)
	elif fight is RelayCaptainFight:
		fight.captain.hp = int(fight.captain.max_hp * 0.56)
		fight.captain.take_hit(_hit(200))
		await wait(330)
		await snap("kuro")
		fight.shots_fired = fight.lance_shots - 1
		await _arrival("volt")
	elif fight is ChronoFight:
		fight.chrono.hp = int(fight.chrono.max_hp * 0.66)
		fight.chrono.take_hit(_hit(200))
		for i in 6:
			await wait(75)
			await snap("pockets_%d" % i)
	level.queue_free()
	await get_tree().physics_frame


func _van(fight: ArchonEscort) -> void:
	fight.van.field_up = false
	fight.van.take_hit(_hit(fight.van.projector_max / 2))
	await _arrival("sakura")
	fight.van.field_up = false
	fight.van.take_hit(_hit(999))
	await wait(50)
	await snap("van_crash")
	await wait(90)
	await snap("sergeant_name")
	hero.global_position.x = fight.wreck_center_x - 60.0
	await wait(120)
	await snap("sergeant")


## Every couple of seconds of a mid-fight arrival, until the hero can move again.
func _arrival(who: String) -> void:
	for i in 1200:
		await wait(1)
		if StoryScene.showing:
			break
	var i := 0
	while StoryScene.showing and i < 30:
		await wait(100)
		await snap("%s_%02d" % [who, i])
		i += 1
	await wait(60)
	await snap("%s_after" % who)


func _hit(d: int) -> HitInfo:
	var h := HitInfo.new()
	h.damage = d
	h.facing = 1
	return h
