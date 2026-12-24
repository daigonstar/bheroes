class_name TailorFight
extends StageBoss
## The fight in the workshop under Ward-7 (Kuro's side mission, "Thirty-Two").
## The Tailor wears three of the family, one after another. When one breaks, the
## fight stops and Kuro says who it was. ThirtyTwo sets this up.

const TAILOR_SCENE := preload("res://scenes/enemies/tailor.tscn")

@export var mark_id: StringName = &""
@export var music: StringName = &"boss_tailor"
@export var meeting := PackedStringArray()
## Said when the first and the second one break ("@cue snap" is the thread going).
@export var uncle := PackedStringArray()
@export var aunt := PackedStringArray()
## Said when the last one does.
@export var grandmother := PackedStringArray()
@export_group("What gives them away")
## Kuro's hint, a few seconds into each part.
@export var hints := PackedStringArray()

var tailor: Tailor


func _begin_fight() -> void:
	if not scene.cue.is_connected(_on_cue):
		scene.cue.connect(_on_cue)
	tailor = TAILOR_SCENE.instantiate() as Tailor
	tailor.position = Vector2(arena_left + (arena_right - arena_left) * 0.62, floor_y)
	tailor.facing = -1
	tailor.frozen = true
	tailor.arena = Vector2(arena_left, arena_right)
	get_parent().add_child(tailor)
	tailor.style_broken.connect(_on_style_broken)
	tailor.defeated.connect(_on_defeated)


func _entrance() -> void:
	await scene.perform(StoryCaption.for_crew(meeting))


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	tailor.frozen = false
	bar.show_boss(boss_title, boss_subtitle, tailor.max_hp, tailor.max_hp)
	bar.notch(PackedFloat32Array([0.667, 0.333]))
	bar.track(tailor)
	_hint(0)


func _hint(style: int) -> void:
	var take := _take
	await get_tree().create_timer(6.0, false).timeout
	if take == _take and phase == 1 and is_instance_valid(tailor) and tailor.style == style and style < hints.size() and not StoryScene.showing:
		StoryCaption.say(get_tree(), StoryCaption.for_crew([hints[style]]))


func _on_cue(what: StringName) -> void:
	if what != &"snap" or not is_instance_valid(tailor):
		return
	# The reflex burns out: a thread of light, from the neck down.
	Sfx.play_at(&"turret_cut", tailor.global_position)
	AttackFx.impact(get_parent(), tailor.global_position + Vector2(0, -56), Tailor.THREAD, 40.0)
	for i in 4:
		GameFeel.spark(get_parent(), tailor.position + Vector2(0, -60 + i * 14), Tailor.THREAD, 10)
	GameFeel.shake(2.5, 0.25)
	if not scene.skipped:
		tailor._play(&"hurt", true)


func _on_style_broken(style: int) -> void:
	var take := _take
	clear_shots()
	scene.hold(hero)
	freeze_enemies(true)
	await scene.perform(StoryCaption.for_crew(uncle if style == Tailor.GENZO else aunt))
	if take != _take:
		return
	scene.release()
	hero._invulnerable = 1.0
	tailor.wear(style + 1)
	freeze_enemies(false)
	_hint(style + 1)


func _on_defeated(_e: Node) -> void:
	phase = 3
	clear_shots()
	Party.mark(mark_id)
	bar.visible = false
	var take := _take
	await get_tree().create_timer(1.0, false).timeout
	if take != _take:
		return
	scene.hold(hero)
	await scene.perform(StoryCaption.for_crew(grandmother))
	scene.release()
	_open_arena()
	beaten.emit()


func _clear_fight() -> void:
	if is_instance_valid(tailor):
		tailor.queue_free()
	tailor = null
	StoryCaption.hush(get_tree(), true)
