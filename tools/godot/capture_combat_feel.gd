extends Node
## Films a short fight in the test room, one picture per frame of real time, so the
## hit pauses, shake and throws can be judged without playing. Needs a real renderer:
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_combat_feel.tscn -- out_dir renji
## Then: ffmpeg -framerate 60 -i out_dir/%04d.jpg -pix_fmt yuv420p fight.mp4
##
## The pauses run on the wall clock and saving pictures is slow, so the film keeps
## its own clock: GameFeel.film_ms moves on by one frame per picture.

const TROOPER := preload("res://scenes/enemies/trooper.tscn")
const FRAME_MS := 1000.0 / 60.0

var hero: HeroController
var input := ScriptedInput.new()
var out_dir := "user://film"
var shot := 0


func _ready() -> void:
	_run.call_deferred()


func roll(frames: int) -> void:
	for i in frames:
		GameFeel.film_ms = shot * FRAME_MS + 1.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [out_dir, shot], 0.92)
		shot += 1


func trooper(x: float) -> Trooper:
	var t := TROOPER.instantiate() as Trooper
	t.position = Vector2(x, hero.global_position.y)
	t.aegis_max = 0
	t.sight_range = 0.0
	t.max_hp = 60
	hero.get_parent().add_child(t)
	return t


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var who := StringName(args[1]) if args.size() > 1 else &"renji"
	DirAccess.make_dir_recursive_absolute(out_dir)
	StoryScene.openings = false
	Party.join(who)
	var room: Node = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	hero.follow_party = false
	hero.apply_hero(Party.get_hero(who))
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	for i in 20:
		await get_tree().process_frame
	hero.global_position.x = 1080.0
	hero.facing = 1
	trooper(1150.0)
	trooper(1230.0)
	var cam := get_tree().get_first_node_in_group(&"game_camera") as GameCamera
	cam.snap_to_target()
	await roll(20)
	for swing in 3:  # the light combo; the last one throws the first into the second
		input.tap(&"attack_light")
		await roll(16)
	await roll(35)
	input.axis = 1.0
	await roll(12)
	input.axis = 0.0
	input.tap(&"attack_heavy")
	await roll(40)
	input.press(&"jump")
	await roll(14)
	input.tap(&"attack_light")
	await roll(10)
	input.tap(&"attack_light")
	await roll(40)
	get_tree().quit()
