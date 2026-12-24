extends SceneTree
## Draws sample text in the painted font (assets/fonts/painted.fnt) so a freshly
## cut sheet can be checked by eye:
##   godot --path . --rendering-driver opengl3 --script res://tools/godot/capture_font.gd -- out.png

class Sample extends Control:
	var f := load("res://assets/fonts/painted.fnt") as Font  # held, or its picture is freed after the draw

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.08, 0.07, 0.13))
		var lines := ["ARCHON ESCORT", "Renji and Sakura: 1234567890", "Heal +40 / Guard 25% (Crit!) #3 & more", "abcdefghijklm nopqrstuvwxyz ?;'\"-=<>*"]
		var y := 30.0
		for line: String in lines:
			draw_string(f, Vector2(12, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color.WHITE)
			y += 34.0


func _initialize() -> void:
	var s := Sample.new()
	s.size = Vector2(640, 360)
	root.add_child(s)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
