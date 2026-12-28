extends Node
## Where people stand in every cutscene: not inside a crate or a wall, not walking
## through one, not on thin air, and not with an item at their feet. It reads the
## stage directions and looks at the stage, without playing the scenes.
## (Bunker scenes and fights that bring their own scene aren't checked.)

const LEVELS := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]
const SOLID := 1
const ONE_WAY := 1 << 5
## Room for one person, a little above the floor.
const BODY := Vector2(16, 40)
const FLOOR_GAP := 8.0  # Astrella hovers this near the floor
const ITEM_GAP := 30.0

var failures := 0
var scenes := 0
var places := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL  ", what)


func _ready() -> void:
	StoryScene.openings = false
	for id: String in LEVELS:
		var level: Node = load("res://scenes/levels/%s.tscn" % id).instantiate()
		add_child(level)
		for i in 5:
			await get_tree().physics_frame
		for node in level.find_children("*", "Node2D", true, false):
			var scene := node as StoryScene
			if scene and not scene.lines.is_empty():
				_read(id, scene)
		level.queue_free()
		for i in 3:
			await get_tree().process_frame
	check(scenes >= 25 and places > 80, "there are cutscenes to look at (%d, %d places)" % [scenes, places])
	Sfx.stop_all()
	Music.stop()
	for i in 20:
		await get_tree().process_frame
	print("staging_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _read(level: String, scene: StoryScene) -> void:
	scenes += 1
	var from := scene.global_position
	var at := {}
	for line in scene.lines:
		var w := StoryCaption.bare(line).split(" ", false)
		var where := "%s %s, %s" % [level, scene.name, line]
		match w[0].trim_suffix("+"):
			"@hero":
				_stand(where, from + Vector2(w[1].to_float(), 0), scene)
			"@cast":
				at[w[1]] = from + Vector2(_num(w, 3), _num(w, 4))
				# Someone may come in from outside the stage, through its end wall.
				if _num(w, 4) == 0.0 and _solid_at(at[w[1]], scene) != "wall":
					_stand(where, at[w[1]], scene)
			"@walk":
				var start: Vector2 = at.get(w[1], from)
				at[w[1]] = Vector2(from.x + _num(w, 2), start.y)
				var knee := Vector2(0, -20)
				var ray := PhysicsRayQueryParameters2D.create(start + knee, at[w[1]] + knee, SOLID)
				var hit := scene.get_world_2d().direct_space_state.intersect_ray(ray)
				check(hit.is_empty(), "%s: walks through %s" % [where, hit["collider"].name if hit else &""])
				_stand(where, at[w[1]], scene)
			"@drop", "@leap", "@fly":
				at[w[1]] = from + Vector2(_num(w, 2), _num(w, 3))
				if _num(w, 3) == 0.0:  # higher up they are on their way somewhere
					_stand(where, at[w[1]], scene)


func _num(w: PackedStringArray, i: int) -> float:
	return w[i].to_float() if i < w.size() else 0.0


## The kind of block somebody here would be inside, or "".
func _solid_at(feet: Vector2, scene: StoryScene) -> String:
	var body := PhysicsShapeQueryParameters2D.new()
	var rect := RectangleShape2D.new()
	rect.size = BODY
	body.shape = rect
	body.transform = Transform2D(0.0, feet - Vector2(0, BODY.y * 0.5 + 4.0))
	body.collision_mask = SOLID
	for hit in scene.get_world_2d().direct_space_state.intersect_shape(body, 1):
		var block := hit["collider"] as SolidBlock
		return block.kind if block else String(hit["collider"].name)
	return ""


func _stand(where: String, feet: Vector2, scene: StoryScene) -> void:
	places += 1
	var solid := _solid_at(feet, scene)
	check(solid == "", "%s: is inside a %s" % [where, solid])
	var ray := PhysicsRayQueryParameters2D.create(feet - Vector2(0, 3), feet + Vector2(0, FLOOR_GAP), SOLID | ONE_WAY)
	check(solid != "" or not scene.get_world_2d().direct_space_state.intersect_ray(ray).is_empty(), "%s: has no floor" % where)
	for item: Node2D in get_tree().get_nodes_in_group(ItemPickup.ALL):
		var gap := (item.global_position - feet).abs()
		check(gap.x >= ITEM_GAP or gap.y >= ITEM_GAP, "%s: stands on %s" % [where, item.name])
