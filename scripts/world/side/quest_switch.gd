@tool
class_name QuestSwitch
extends Interactable
## Something in the world to use once with Up, for a side quest step: a steam
## valve to turn, a letterbox to post through, a whistle to pull. Leaves its
## mark, and can wait until other marks have been left first. One that a Courier
## Board contract counts does nothing until it has been asked for.

@export var mark_id: StringName = &""
## Marks the party needs before this does anything.
@export var needs: Array[StringName] = []
## Said when it's tried too early. One "NAME: words" each.
@export var not_yet := PackedStringArray()
## Said when it works.
@export var lines := PackedStringArray()
@export_enum("valve", "letterbox", "whistle", "none") var style := "valve":
	set(v):
		style = v
		queue_redraw()
## A sound effect from docs/dev/sound-effects.md.
@export var sound: StringName = &"ui_accept"

var _turn := 0.0:
	set(v):
		_turn = v
		if _wheel:
			_wheel.rotation.z = -_turn * TAU
var _model: StageModel
var _wheel: Node3D


func _ready() -> void:
	super()
	if used():
		_turn = 1.0
	if style != "none":
		StageModel.on(self, _build)


func _build(m: StageModel) -> void:
	_model = m
	match style:
		"valve":
			m.block(Rect2(-7, -4, 14, 4), 0.02, 0.4, "metal", Color(0.34, 0.33, 0.4))
			m.turned(Vector2.ZERO, [[-40, 3.4], [-4, 3.4]], 0.2, "metal", Color(0.42, 0.42, 0.5))
			m.block(Rect2(-6, -50, 12, 12), 0.1, 0.34, "metal", Color(0.4, 0.4, 0.48))
			m.block(Rect2(8, -32, 8, 8), 0.06, 0.2, "metal", Color(0.3, 0.3, 0.36))
			_wheel = m.wheel(Vector2(0, -44), 12.0, 4.0, 0.02, "metal", Color(1.0, 0.34, 0.26))
			_wheel.rotation.z = -_turn * TAU
		"letterbox":
			m.block(Rect2(-3, -27, 6, 27), 0.12, 0.26, "metal", Color(0.4, 0.38, 0.4))
			m.block(Rect2(-13, -46, 26, 20), 0.02, 0.36, "metal", Color(0.95, 0.66, 0.42))
			m.block(Rect2(-14, -49, 28, 4), -0.02, 0.4, "metal", Color(0.75, 0.5, 0.32))
			m.block(Rect2(-9, -40, 18, 4), 0.0, 0.03, "metal", Color(0.08, 0.07, 0.1))
		"whistle":
			m.turned(Vector2(30, 0), [[-92, 3.2], [0, 3.2]], 0.2, "metal", Color(0.46, 0.45, 0.54))
			m.turned(Vector2(30, 0), [[-114, 0.5], [-111, 7], [-92, 8.5], [-90, 4]], 0.2, "metal", Color(1.0, 0.86, 0.5))
			m.turned(Vector2(30, 0), [[-104.5, 8.4], [-101, 8.9]], 0.2, "metal", Color(0.2, 0.17, 0.16))


func used() -> bool:
	return not Engine.is_editor_hint() and Party.has_mark(mark_id)


func usable() -> bool:
	return not used() and Party.objective_open(mark_id)


func _use() -> void:
	if not Party.objective_open(mark_id):
		return
	StoryCaption.hush(get_tree(), true)
	if not needs.all(Party.has_mark):
		Sfx.play(&"ui_back")
		StoryCaption.say(get_tree(), StoryCaption.for_crew(not_yet))
		return
	if not Party.mark(mark_id):
		return
	Sfx.play(sound)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -44), accent, 14)
	StoryCaption.say(get_tree(), StoryCaption.for_crew(lines))
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void:
		_turn = v
		queue_redraw(), 0.0, 1.0, 0.7)
	if style == "whistle":
		GameFeel.shake(3.0, 0.8)


func _draw() -> void:
	super()
	var dark := Color(0.09, 0.08, 0.12)
	var lamp := Color(0.45, 1.0, 0.6) if used() else accent
	match style:
		"valve" when _model:
			draw_rect(Rect2(10, -30, 4, 4), lamp)
		"letterbox" when _model:
			if used():
				draw_rect(Rect2(-6, -43, 12, 6), Color(0.94, 0.9, 0.8))
			draw_rect(Rect2(-1, -32, 3, 3), lamp)
		"whistle" when _model:
			var pull := 6.0 * sin(_turn * PI)
			draw_line(Vector2(22, -96), Vector2(12, -50 + pull), Color(0.8, 0.75, 0.65), 1.0)
			draw_rect(Rect2(9, -50 + pull, 6, 8), lamp)
		"valve":
			var hub := Vector2(0, -44)
			draw_rect(Rect2(-3, -36, 6, 36), Color(0.24, 0.23, 0.29))
			draw_arc(hub, 12.0, 0.0, TAU, 20, dark, 6.0)
			draw_arc(hub, 12.0, 0.0, TAU, 20, Color(0.72, 0.26, 0.2), 3.0)
			for i in 4:
				var arm := Vector2.from_angle(i * PI / 2.0 + _turn * TAU) * 11.0
				draw_line(hub, hub + arm, Color(0.72, 0.26, 0.2), 2.0)
			draw_rect(Rect2(-2, -46, 4, 4), Color(0.85, 0.75, 0.6))
			draw_rect(Rect2(10, -30, 4, 4), lamp)
		"letterbox":
			draw_rect(Rect2(-13, -46, 26, 20), dark)
			draw_rect(Rect2(-12, -45, 24, 18), Color(0.55, 0.42, 0.3))
			draw_rect(Rect2(-8, -39, 16, 3), dark)
			if used():
				draw_rect(Rect2(-6, -43, 12, 6), Color(0.94, 0.9, 0.8))
			draw_rect(Rect2(-1, -32, 3, 3), lamp)
		"whistle":
			draw_rect(Rect2(27, -92, 6, 92), Color(0.3, 0.29, 0.36))
			draw_rect(Rect2(22, -112, 16, 22), Color(0.78, 0.6, 0.32))
			draw_rect(Rect2(22, -104, 16, 3), dark)
			var pull := 6.0 * sin(_turn * PI)
			draw_line(Vector2(22, -96), Vector2(12, -50 + pull), Color(0.8, 0.75, 0.65), 1.0)
			draw_rect(Rect2(9, -50 + pull, 6, 8), lamp)
