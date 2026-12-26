class_name TenFight
extends StageBoss
## The Records room under the City Centre (Volt's side mission, "Good Morning,
## Nine"): Unit Ten, who has Volt's old job. She isn't killed. At the end Volt
## says good morning to her. GoodMorning sets this up.

const TEN_SCENE := preload("res://scenes/enemies/ten.tscn")

@export var mark_id: StringName = &""
@export var music: StringName = &"boss_ten"
@export var meeting := PackedStringArray()
## Halfway through ("@cue limiter" is the limiter correcting her).
@export var half := PackedStringArray()
## When she stops ("@cue kneel", then "@cue off").
@export var ending := PackedStringArray()
## What she asks in the second half, one each time. Two lines are parted by " / ".
@export var questions := PackedStringArray()

var ten: Ten


func _begin_fight() -> void:
	if not scene.cue.is_connected(_on_cue):
		scene.cue.connect(_on_cue)
	ten = TEN_SCENE.instantiate() as Ten
	ten.position = Vector2(arena_left + (arena_right - arena_left) * 0.64, floor_y)
	ten.facing = -1
	ten.frozen = true
	ten.arena = Vector2(arena_left, arena_right)
	get_parent().add_child(ten)
	ten.halfway.connect(_on_halfway)
	ten.stopped.connect(_on_stopped)
	ten.asked.connect(_on_asked)


## She has begun to wonder.
func _pick_up() -> void:
	ten.hp = ceili(ten.max_hp * part_health)
	ten.wonder()
	ten.frozen = true


func _entrance() -> void:
	await scene.perform(StoryCaption.for_crew(meeting))


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	ten.frozen = false
	bar.show_boss(boss_title, boss_subtitle, ten.max_hp, ten.max_hp)
	bar.notch(PackedFloat32Array([0.5]))
	watch(ten)


func _on_asked(which: int) -> void:
	if questions.is_empty():
		return
	StoryCaption.hush(get_tree())
	StoryCaption.say(get_tree(), questions[which % questions.size()].split(" / "))


func _on_halfway() -> void:
	var take := _take
	clear_shots()
	StrikeLine.clear(get_tree())
	scene.hold(hero)
	freeze_enemies(true)
	await scene.perform(StoryCaption.for_crew(half))
	if take != _take:
		return
	scene.release()
	hero._invulnerable = 1.0
	freeze_enemies(false)
	ten.wonder()
	reach(1, 0.5)
	to_chorus(0.5)


func _on_stopped() -> void:
	phase = 3
	clear_shots()
	StrikeLine.clear(get_tree())
	StoryCaption.hush(get_tree())
	Party.mark(mark_id)
	bar.visible = false
	Sfx.play_at(&"turret_cut", ten.global_position)
	GameFeel.shake(4.0, 0.4)
	var take := _take
	await get_tree().create_timer(0.8, false).timeout
	if take != _take:
		return
	scene.hold(hero)
	ten.position.y = floor_y
	await scene.perform(StoryCaption.for_crew(ending))
	scene.release()
	_open_arena()
	beaten.emit()


func _on_cue(what: StringName) -> void:
	if not is_instance_valid(ten):
		return
	match what:
		&"limiter":
			Sfx.play_at(&"turret_cut", ten.global_position)
			for i in 3:
				GameFeel.spark(get_parent(), ten.position + Vector2(-ten.facing * 8, -72 + i * 5), Ten.RED, 9)
			if not scene.skipped:
				ten._play(&"hurt", true)
		&"kneel":
			ten._play(&"kneel", true)
		&"off":
			Sfx.play_at(&"ui_back", ten.global_position)
			ten._play(&"kneel_off", true)


func _clear_fight() -> void:
	if is_instance_valid(ten):
		ten.queue_free()
	ten = null
	StrikeLine.clear(get_tree())
	StoryCaption.hush(get_tree(), true)
