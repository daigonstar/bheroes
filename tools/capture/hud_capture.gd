extends Node
## Saves screenshots of the boss bar, the boss name card and the caption box.
##   godot --path . res://tools/capture/hud_capture.tscn -- <out_dir>

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://hud_capture"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.2, 0.3)
	bg.size = Vector2(640, 360)
	layer.add_child(bg)
	var bar := BossBar.new()
	layer.add_child(bar)
	bar.show_boss("ESCORT SERGEANT", "Archon Syndicate", 640, 1000)
	bar.notch(PackedFloat32Array([0.5, 0.25]))
	var caption := StoryCaption.new()
	layer.add_child(caption)
	StoryCaption.say(get_tree(), ["RENJI: Stay behind me. Whatever comes out of that van, it's coming for the Beacon first."])
	await _wait(1.0)
	bar.set_value(420, 1000)
	await _wait(0.4)
	await _shot(out + "/boss_bar.png")
	StoryCaption.say(get_tree(), ["LANTERN (COMM): Signal's weak down there. Follow the rail line north and keep your heads down."])
	await _wait(4.5)
	await _shot(out + "/comms.png")
	var card := BossCard.new()
	layer.add_child(card)
	card.show_name("ESCORT SERGEANT", "Archon Syndicate")
	await _wait(0.6)
	await _shot(out + "/boss_card.png")
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(path: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
