extends Node
## Screenshots of the hub's talk box and shop list, the toast ribbon, the save
## banner and the title options, for checking they use the painted UI kit.
## Needs a real renderer (not --headless):
##   godot --path . --rendering-driver opengl3 res://tools/godot/capture_panels.tscn -- out_dir

func _ready() -> void:
	_run.call_deferred()


func _save(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var layer := CanvasLayer.new()
	add_child(layer)
	var back := ColorRect.new()
	back.color = Color(0.1, 0.08, 0.16)
	back.size = Vector2(640, 360)
	layer.add_child(back)
	var panel := HubPanel.new()
	panel.size = Vector2(640, 360)
	layer.add_child(panel)
	panel.talk(PackedStringArray(["Subaru: Sit anywhere. The broth is hot and the stools are free. Don't touch the cat."]))
	for i in 6:
		await get_tree().process_frame
	panel._shown = 999.0
	await _save(out + "/panel_talk.png")
	panel.close()
	await get_tree().create_timer(0.3).timeout
	panel.pick("NOODLE SHOP", func() -> Array:
		return [
			{"text": "Ember Tonic", "note": "Heals a little.", "right": "40", "icon": &"ember_tonic", "enabled": true, "action": func() -> void: pass},
			{"text": "Surge Tonic", "note": "Fills the ember bar.", "right": "90", "icon": &"surge_tonic", "enabled": true, "action": func() -> void: pass},
			{"text": "Hot Broth", "note": "Not enough credits.", "right": "400", "enabled": false, "why": "Not enough credits.", "action": func() -> void: pass}])
	for i in 6:
		await get_tree().process_frame
	await _save(out + "/panel_shop.png")
	panel.close()
	await get_tree().create_timer(0.3).timeout
	# The hero picker at the city map.
	Party.join(&"sakura")
	var picker := CrewPicker.new()
	picker.size = Vector2(640, 360)
	layer.add_child(picker)
	var mission := load("res://data/missions/cinder_ward.tres") as MissionData
	picker.open(mission, "Cinder Ward")
	for i in 8:
		await get_tree().process_frame
	await _save(out + "/panel_picker.png")
	picker.close()
	# The thank-you screen.
	var end: Node = load("res://scenes/ui/demo_end.tscn").instantiate()
	add_child(end)
	await get_tree().create_timer(1.4).timeout
	await _save(out + "/panel_demo_end.png")
	get_tree().paused = false
	get_tree().quit()
