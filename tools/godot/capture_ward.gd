extends SceneTree
## Photographs a whole ward screen by screen: the main route and every side area,
## with its enemies, people and pickups standing where they start. Use it to look
## for things that float, clip or stand in the wrong place. Needs a real renderer
## (not --headless). Add area names to photograph only those, or x,y for one spot:
##   godot --path . --fixed-fps 60 --script res://tools/godot/capture_ward.gd -- ward7 /tmp/ward
##   godot --path . --fixed-fps 60 --script res://tools/godot/capture_ward.gd -- ward7 /tmp/ward Ward7Tailor 1200,0
## Each picture's name holds the place and the middle of the screen in game pixels.

const SCREEN := Vector2(640, 360)
## The hero's feet sit this far below the middle of the screen.
const FEET := 40.0

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var ward := args[0]
	var out := args[1]
	var only := args.slice(2)
	DirAccess.make_dir_recursive_absolute(out)
	var level: Node = load("res://scenes/hub/safehouse.tscn" if ward == "hub" else "res://scenes/levels/%s.tscn" % ward).instantiate()
	root.add_child(level)
	await process_frame
	for n in level.find_children("*", "", true, false):
		var s := n.get_script() as Script
		if s and s.get_global_name() in [&"StoryBeat", &"StoryScene", &"HubScene", &"LessonGuide"]:
			n.queue_free()
	level.get_node(^"UI").visible = false
	var hero: Node2D = level.get_node(^"Hero")
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	hero.visible = false
	hero.global_position = Vector2(-5000, -5000)
	for i in 40:  # everyone lands on their feet
		RenderingServer.render_loop_enabled = i == 39
		await process_frame
	for n in get_nodes_in_group(&"enemy"):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	level.set_process(false)
	var cam: Camera2D = level.get_node(^"Camera")
	cam.set_physics_process(false)
	cam.set(&"target", null)
	cam.position_smoothing_enabled = false
	var bounds: Dictionary = level.get(&"_default_bounds") if level.get(&"_default_bounds") else {}
	var places: Array = []
	var main := Rect2(float(bounds.get("left", 0)), float(bounds.get("top", -400)), 0, 0)
	main.end = Vector2(float(bounds.get("right", 2400)), float(bounds.get("bottom", 200)))
	places.append(["main", main, null])
	for a in get_nodes_in_group(&"side_area"):
		places.append([String(a.name), a.rect(), a])
	for d in get_nodes_in_group(&"cinder_door"):  # single rooms with a camera box of their own
		var r: Rect2 = d.interior_bounds
		if r.size != Vector2.ZERO and not level.area_at(d.global_position):
			places.append(["room_" + String(d.name), r, null])
	var tops: Array[Vector3] = []  # left, right, top of everything you can stand on
	for b in level.find_children("*", "", true, false):
		if b is SolidBlock or b is StairBlock:
			tops.append(Vector3(b.global_position.x, b.global_position.x + b.size.x, b.global_position.y))
	for p in places:
		var spots: Array[Vector2] = []
		var r: Rect2 = p[1]
		for o in only:
			if "," in o:
				var at := Vector2(o.get_slice(",", 0).to_float(), o.get_slice(",", 1).to_float())
				if r.has_point(at) and (p[2] != null or ward == "hub" or level.area_at(at) == null):
					spots.append(at)
		if only.is_empty() or String(p[0]) in only or (p[2] and p[2].district() and String(p[2].district().name) in only):
			var n := maxi(1, ceili((r.size.x - 40.0) / 600.0))
			for i in n:
				var x := r.position.x + 320.0 + i * ((r.size.x - 640.0) / maxi(1, n - 1))
				var here: Array[float] = []
				for t in tops:
					if t.x < x + 300 and t.y > x - 300 and t.z > r.position.y + 50 and t.z < r.end.y + 1:
						here.append(t.z)
				here.sort()
				here.reverse()
				var seen := INF
				for y in here:
					if y < seen - 170.0:
						var cy := clampf(y - FEET, r.position.y + 180.0, maxf(r.position.y + 180.0, r.end.y - 180.0))
						spots.append(Vector2(x, cy))
						seen = cy + FEET
		if spots.is_empty():
			continue
		if level.has_method(&"_enter_area"):
			level.call(&"_enter_area", p[2], r.get_center())
			level.rain.emitting = false
			(level.ambient as CanvasModulate).color = level._ambient_target
		cam.limit_left = int(r.position.x) ; cam.limit_right = int(r.end.x)
		cam.limit_top = int(r.position.y) ; cam.limit_bottom = int(r.end.y)
		for at in spots:
			cam.global_position = at
			cam.reset_smoothing()
			if p[2] == null and level.get(&"_zones"):
				for z in level._zones:
					if at.x >= float(z["x"]):
						level.ambient.color = Color.html("7a7692" if String(p[0]).begins_with("room_") else z.get("ambient", "ffffff"))
			for k in 4:
				RenderingServer.render_loop_enabled = k >= 2
				await process_frame
				cam.force_update_scroll()
				if level.has_method(&"_sync_3d_camera"):
					level.call(&"_sync_3d_camera")
			var c := cam.get_screen_center_position()
			root.get_texture().get_image().save_png("%s/%s__%s__%d,%d.png" % [out, ward, p[0], c.x, c.y])
	quit()
