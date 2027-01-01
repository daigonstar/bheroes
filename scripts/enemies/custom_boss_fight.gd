class_name CustomBossFight
extends StageBoss
## StageBoss encounter driven by a BossData resource. Drop this under any level
## root (or place it via the Boss Editor) and CinderWardLevel._setup_boss() will
## wire up its arena bounds, music cues, boss bar and save state automatically.

const CUSTOM_BOSS_SCENE := preload("res://scenes/enemies/custom_boss.tscn")

@export var boss_data: BossData:
	set(value):
		boss_data = value
		_sync_from_data()

var boss: CustomBoss


func _ready() -> void:
	_sync_from_data()
	super()


func _sync_from_data() -> void:
	if boss_data == null:
		return
	boss_title = boss_data.display_name.to_upper()
	boss_subtitle = boss_data.subtitle
	song_kicks_in = boss_data.song_kicks_in
	choruses = boss_data.choruses.duplicate()
	weakness_hint = boss_data.weakness_hint.duplicate()


func _key() -> String:
	if boss_data != null and boss_data.id != &"":
		return "CustomBossFight:" + String(boss_data.id)
	return "CustomBossFight:" + name


func _begin_fight() -> void:
	_sync_from_data()
	boss = CUSTOM_BOSS_SCENE.instantiate() as CustomBoss
	boss.boss_data = boss_data
	var offset := boss_data.spawn_offset_x if boss_data else 200.0
	boss.position = Vector2(clampf(arena_right - offset, arena_left + 48.0, arena_right - 48.0), floor_y)
	boss.facing = -1
	boss.frozen = true
	boss.arena = Vector2(arena_left, arena_right)
	get_parent().add_child(boss)
	boss.defeated.connect(_on_boss_defeated)
	boss.turning.connect(_on_boss_turning)


func _pick_up() -> void:
	if boss == null:
		return
	phase = 2
	boss.hp = ceili(boss.max_hp * part_health)
	boss.turned = true


func _entrance() -> void:
	if boss_data != null and not boss_data.meeting.is_empty():
		await scene.perform(boss_data.meeting)


func _entrance_seconds() -> float:
	if boss_data == null or boss_data.meeting.is_empty():
		return 0.0
	return seconds_to_play(boss_data.meeting)


func _open_fight() -> void:
	if boss == null:
		return
	boss.frozen = false
	bar.show_boss(boss_title, boss_subtitle, boss.max_hp, boss.max_hp)
	var notches := PackedFloat32Array()
	if boss.turns_at > 0.0:
		notches.append(boss.turns_at)
	if boss.last_stand_at > 0.0:
		notches.append(boss.last_stand_at)
	if not notches.is_empty():
		bar.notch(notches)
	watch(boss)


func _on_boss_turning(_lead: float) -> void:
	if phase < 2:
		phase = 2
		if boss != null and boss.max_hp > 0:
			reach(1, float(boss.hp) / float(boss.max_hp))
		phase_changed.emit(2)


func _on_boss_defeated(_enemy: Node) -> void:
	if phase == 3:
		return
	phase = 3
	if is_instance_valid(boss):
		boss.clear_helpers()
	if is_inside_tree():
		StrikeLine.clear(get_tree())
	cues.stop()
	bar.visible = false
	_open_arena()
	phase_changed.emit(3)
	beaten.emit()


func _clear_fight() -> void:
	if is_instance_valid(boss):
		boss.clear_helpers()
		boss.queue_free()
	boss = null
