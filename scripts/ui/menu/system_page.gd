class_name SystemPage
extends MenuPage
## The way out: back to the game, the ward map, the controls, the bunker or the title screen.

signal chosen(id: StringName)

const ROW_H := 40.0
const ROWS := {
	&"resume": ["Resume", "Back to the game."],
	&"map": ["Ward map", "Where you've been in this ward."],
	&"controls": ["Controls", "Change the keys and the controller buttons."],
	&"bunker": ["Back to the bunker", "Leave the ward and go home. Come back any time from the city map."],
	&"quit": ["Save and quit", "Back to the title screen. Continue starts at your last checkpoint."],
}

var index := 0
var notice := ""


func _init() -> void:
	super()
	title = "SYSTEM"


func enter() -> void:
	index = 0
	notice = ""
	queue_redraw()


## Which rows there are right now. The bunker is there once the ward is cleared.
func rows() -> Array[StringName]:
	var out: Array[StringName] = [&"resume"]
	if get_tree().get_first_node_in_group(&"ward_map"):
		out.append(&"map")
	out.append(&"controls")
	var level := get_tree().current_scene as CinderWardLevel
	if level and level.can_leave():
		out.append(&"bunker")
	out.append(&"quit")
	return out


func handle_input() -> bool:
	if step_y() != 0:
		index = wrapi(index + step_y(), 0, rows().size())
		Sfx.play(&"ui_move")
		queue_redraw()
	elif pressed(&"ui_accept"):
		Sfx.play(&"ui_accept")
		chosen.emit(rows()[index])
	return false


func hints() -> Array:
	return [["pad_a", "key_enter", "CHOOSE"]]


func _draw() -> void:
	var at := AREA.position
	var ids := rows()
	for i in ids.size():
		var rect := Rect2(at + Vector2(0, i * (ROW_H + 6)), Vector2(AREA.size.x, ROW_H))
		if not nine("button_plate_lit" if i == index else "button_plate", rect, 8, Color(0.62, 0.62, 0.7) if i != index else Color(0.78, 0.78, 0.86)):
			box(rect)
			if i == index:
				cursor(rect, accent)
		heading(rect.position + Vector2(14, 18), String(ROWS[ids[i]][0]).to_upper(), Color.WHITE if i == index else DIM)
		text(rect.position + Vector2(14, 32), ROWS[ids[i]][1], DIM)
	if notice != "":
		text(at + Vector2(0, ids.size() * (ROW_H + 6) + 14), notice, BAD)
