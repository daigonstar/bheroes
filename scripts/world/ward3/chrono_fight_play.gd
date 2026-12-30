extends Node
## Playable shortcut straight to Chrono's boss fight in Ward-3 (The Stopped Square).
## Open scenes/rooms/chrono_fight_play.tscn in Godot and press F6, or run:
##   ~/Applications/Godot/Godot.x86_64 --path . res://scenes/rooms/chrono_fight_play.tscn

const WARD3_SCENE := "res://scenes/levels/ward3.tscn"


func _ready() -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	for h in Party.roster:
		Party.levels[h.id] = 14
	for id: StringName in [&"tide_cutter", &"directors_coat", &"oath_mask", &"knocking_stone", &"cedar_tag"]:
		Party.give(id, false)
	Party.equip(&"renji", &"weapon", &"tide_cutter")
	Party.equip(&"renji", &"body", &"directors_coat")
	Party.equip(&"renji", &"head", &"oath_mask")
	Party.equip(&"renji", &"acc1", &"knocking_stone")
	Party.equip(&"renji", &"acc2", &"cedar_tag")
	for _i in 3:
		Party.give(&"ember_tonic", false)
	Party.restore_hp()

	var level: CinderWardLevel = load(WARD3_SCENE).instantiate()
	add_child(level)
	_place_at_square.call_deferred(level)


func _place_at_square(level: CinderWardLevel) -> void:
	await get_tree().physics_frame
	var arena := level.get_node_or_null(^"Stage/BossArena") as StageBossArena
	var pos := Vector2(arena.global_position.x + 40.0, arena.global_position.y) if arena else Vector2(9550.0, 108.0)
	level.hero.global_position = pos
	level.hero.velocity = Vector2.ZERO
	level.spawn = pos
	level.last_safe_floor = pos
	# Skip earlier story beats so only Chrono's entrance plays.
	for beat: Node in level.get_node(^"Stage/Story").get_children():
		if beat is StoryBeat and beat.global_position.x < pos.x:
			beat.queue_free()
	level.camera.snap_to_target()
