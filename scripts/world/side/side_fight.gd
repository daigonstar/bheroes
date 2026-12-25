class_name SideFight
extends RefCounted
## A big boss fight (StageBoss) inside a side area. A StageBoss works in the
## stage's own coordinates, so it has to stand directly in the stage: move_in()
## takes it out of the area's scene, puts it there, and hooks up the music.


## from: the area scene's corner, in the stage. left, right and trigger count
## from it. Returns false if there is no stage around it (the scene on its own).
static func move_in(fight: StageBoss, level: CinderWardLevel, area: SideArea, from: Vector2, left: float, right: float,
		trigger: float, floor_y: float, music: StringName) -> void:
	fight.reparent(level, false)
	fight.position = Vector2.ZERO
	fight.arena_left = from.x + left
	fight.arena_right = from.x + right
	fight.trigger_x = from.x + trigger
	fight.floor_y = floor_y
	fight.setup(level.hero, level.camera, level.get_node(^"Set3D"))
	fight.music_cue.connect(func(at: float) -> void:
		if at < 0.0:
			Music.stop(1.0)
		else:
			Music.play_from(music, at, 0.25))
	fight.beaten.connect(func() -> void:
		Music.play(area.music, 2.0)
		Saves.request())
	fight.fight_reset.connect(func() -> void: Music.play(area.music, 1.5))


## The stage a node in a side area's scene belongs to, or null.
static func stage_of(node: Node) -> CinderWardLevel:
	var up := node.get_parent()
	while up and not up is CinderWardLevel:
		up = up.get_parent()
	return up as CinderWardLevel
