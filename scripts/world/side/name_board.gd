@tool
class_name NameBoard
extends Node2D
## The dojo's board of cedar name tags: six pegs, each filled once its tag has
## been brought back (when the board's quest is finished).

@export var quest_id: StringName = &"name_board"
@export var tags := 6

var _hung := 0.0
var _model: StageModel


func _ready() -> void:
	StageModel.on(self, func(m: StageModel) -> void:
		_model = m
		var w := tags * 14.0 + 10.0
		m.block(Rect2(-w / 2.0, -34, w, 40), 0.1, 0.24, "fence_wood", Color(0.2, 0.13, 0.11))
		m.block(Rect2(-w / 2.0 - 3, -38, w + 6, 5), 0.0, 0.3, "fence_wood", Color(0.5, 0.34, 0.24))
		m.block(Rect2(-w / 2.0 - 3, 5, w + 6, 4), 0.02, 0.3, "fence_wood", Color(0.42, 0.28, 0.2)))


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var full := Party.quests_done.has(quest_id)
	var want := float(tags) if full else 0.0
	if _hung != want:
		_hung = move_toward(_hung, want, delta * 3.0)
		queue_redraw()


func _draw() -> void:
	var w := tags * 14.0 + 10.0
	if _model == null:
		draw_rect(Rect2(-w / 2, -34, w, 40), Color(0.13, 0.08, 0.07))
		draw_rect(Rect2(-w / 2, -34, w, 3), Color(0.42, 0.27, 0.18))
		draw_rect(Rect2(-w / 2 + 1, 4, w - 2, 2), Color(0.3, 0.19, 0.13))
	for i in tags:
		var x := -w / 2 + 12.0 + i * 14.0
		draw_rect(Rect2(x - 1, -27, 2, 3), Color(0.62, 0.5, 0.36))
		if i < int(ceilf(_hung)):
			var swing := (1.0 - clampf(_hung - i, 0.0, 1.0)) * 5.0
			draw_rect(Rect2(x - 5 + swing, -25, 10, 25), Color(0.24, 0.13, 0.08))
			draw_rect(Rect2(x - 4 + swing, -24, 8, 23), Color(0.86, 0.62, 0.38))
			if i < tags - 1:  # the last one is blank
				for k in 4:
					draw_rect(Rect2(x - 2 + swing + (k + i) % 2, -21 + k * 5, 4, 2), Color(0.2, 0.11, 0.08))
		else:
			draw_rect(Rect2(x - 4, -24, 8, 23), Color(0.17, 0.11, 0.09))
