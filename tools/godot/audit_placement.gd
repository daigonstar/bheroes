extends SceneTree
## Measures where everything stands, without drawing it, and lists what looks wrong:
## people, enemies, pickups and doors in thin air or inside something solid, two
## things on the same spot, platforms cutting into each other, and ledges too low
## to walk under. Not every line is a mistake: look at the place before moving it.
##   godot --headless --path . --script res://tools/godot/audit_placement.gd -- ward7 dock19

const WARDS := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]
const THINGS := ["HubNpc", "ItemPickup", "LorePickup", "KeepsakePickup", "QuestSwitch", "QuestGiver", "QuestLamp", "QuestPlace",
	"TalkSpot", "BuildingDoor", "HeroDoor", "WardDoor", "StageCheckpoint", "HeroSwitch", "Passerby", "Crowd", "StorySpot", "Interactable"]
const FREE := ["StageCheckpoint", "TalkSpot", "StorySpot", "QuestPlace", "Crowd", "QuestGiver"]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wards := OS.get_cmdline_user_args()
	if wards.is_empty():
		wards = PackedStringArray(WARDS)
	for ward in wards:
		var level: Node = load("res://scenes/levels/%s.tscn" % ward).instantiate()
		root.add_child(level)
		await process_frame
		print("== ", ward)
		_look(level)
		level.queue_free()
		await process_frame
	quit()


func _kind(n: Node) -> String:
	if n.is_in_group(&"enemy"):
		return "Enemy"
	var s := n.get_script() as Script
	while s:
		if String(s.get_global_name()) in THINGS:
			return s.get_global_name()
		s = s.get_base_script()
	return ""


func _look(level: Node) -> void:
	var blocks: Array = []
	var things: Array = []
	for n in level.find_children("*", "", true, false):
		if n is SolidBlock:
			blocks.append(n)
		elif n is MovingPlatform or n is StarPlatform or n is DebrisPlatform:
			continue
		elif n is Node2D and _kind(n) != "":
			things.append(n)
	var space: PhysicsDirectSpaceState2D = (level as Node2D).get_world_2d().direct_space_state
	for t: Node2D in things:
		var p := t.global_position
		var kind := _kind(t)
		var q := PhysicsPointQueryParameters2D.new()
		q.position = p + Vector2(0, -10)
		q.collision_mask = 1
		var gap := INF
		for b: SolidBlock in blocks:
			if p.x > b.global_position.x - 4 and p.x < b.global_position.x + b.size.x + 4:
				var g := b.global_position.y - p.y
				if g >= -6.0:
					gap = minf(gap, g)
				if not b.one_way and Rect2(b.global_position, b.size).grow(-3).has_point(p + Vector2(0, -10)):
					print("  INSIDE   %s %s at %s in %s (%s)" % [kind, level.get_path_to(t), p, b.name, b.kind])
		if absf(gap) > 3.0 and not (kind == "Enemy" and t.get(&"flying")):
			print("  GAP %5.0f %s %s at %s" % [gap, kind, level.get_path_to(t), p])
	for i in things.size():
		for j in range(i + 1, things.size()):
			var a: Node2D = things[i]
			var b: Node2D = things[j]
			var ka := _kind(a)
			var kb := _kind(b)
			if ka in FREE or kb in FREE:
				continue
			if absf(a.global_position.x - b.global_position.x) < 26.0 and absf(a.global_position.y - b.global_position.y) < 40.0:
				print("  CROWDED  %s %s + %s %s at %s / %s" % [ka, level.get_path_to(a), kb, level.get_path_to(b), a.global_position, b.global_position])
	for i in blocks.size():
		for j in blocks.size():
			if i == j:
				continue
			var a: SolidBlock = blocks[i]
			var b: SolidBlock = blocks[j]
			var ra := Rect2(a.global_position, a.size)
			var rb := Rect2(b.global_position, b.size)
			if i < j and ra.grow(-2).intersects(rb.grow(-2)) and not a.kind in ["wall", "ceiling", "void"] and not b.kind in ["wall", "ceiling", "void"]:
				var o := ra.intersection(rb)
				print("  OVERLAP  %s(%s) x %s(%s) %s by %s" % [level.get_path_to(a), a.kind, b.name, b.kind, o.position, o.size])
			# b hangs over a's top
			var room := ra.position.y - rb.end.y
			var wide := minf(ra.end.x, rb.end.x) - maxf(ra.position.x, rb.position.x)
			if room > 4.0 and room < 76.0 and wide > 20.0 and ra.size.x > 30.0:
				print("  LOW %4.0f  %s(%s) under %s(%s) x %d..%d" % [room, level.get_path_to(a), a.kind, b.name, b.kind, maxf(ra.position.x, rb.position.x), minf(ra.end.x, rb.end.x)])
