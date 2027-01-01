class_name ControlsPage
extends MenuPage
## Change which key or controller button does what. The pause menu shows it from
## its System page, the title screen from Options. Pick a cell, press A, then
## press the new button. If something else had it, the two swap.
## What is kept and what may be used is up to ButtonMap.

signal done

const ROW_H := 20.0
const VISIBLE_ROWS := 12
const HEAD_H := 16.0
## Where each column starts: the two keys and the controller.
const COLUMNS: Array[float] = [196.0, 322.0, 448.0]
const CELL_W := 120.0
const COLUMN_NAMES: Array[String] = ["KEY", "SECOND KEY", "CONTROLLER"]
const GLYPH_DIR := "res://assets/ui/ui_glyphs/"
## How long it waits for a button, in seconds, before it gives up.
const LISTEN_TIME := 8.0
const PULLED := 0.6
const LET_GO := 0.3

var row := 0
var slot := ButtonMap.Slot.KEY
## Waiting for the new button.
var listening := false

var _time_left := 0.0
var _skip := 0  # frames to ignore, so the new button doesn't also move the cursor
var _notice := ""
var _notice_bad := false
## Triggers and sticks that were already pushed when it started to wait.
var _held := {}


func _init() -> void:
	super()
	title = "CONTROLS"


func enter() -> void:
	row = 0
	slot = ButtonMap.Slot.PAD if GameFeel.using_pad else ButtonMap.Slot.KEY
	listening = false
	_skip = 1
	_say("")


func _on_reset_row() -> bool:
	return row == ButtonMap.ACTIONS.size()


func _action() -> StringName:
	return ButtonMap.ACTIONS[row]


func handle_input() -> bool:
	queue_redraw()
	if _skip > 0:
		_skip -= 1
		return true
	if listening:
		_time_left -= get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		if _time_left <= 0.0:
			_stop("Nothing changed.")
		return true
	if step_y() != 0:
		row = wrapi(row + step_y(), 0, ButtonMap.ACTIONS.size() + 1)
		_say("")
		Sfx.play(&"ui_move")
	elif step_x() != 0 and not _on_reset_row():
		slot = wrapi(slot + step_x(), 0, ButtonMap.Slot.size()) as ButtonMap.Slot
		_say("")
		Sfx.play(&"ui_move")
	elif pressed(&"ui_accept"):
		Sfx.play(&"ui_accept")
		if _on_reset_row():
			ButtonMap.reset()
			_keep()
			_say("Everything is back to how it was.")
		else:
			listen()
	elif pressed(&"menu_extra") and not _on_reset_row():
		if ButtonMap.clear(_action(), slot):
			_keep()
			Sfx.play(&"ui_back")
			_say("Key taken off.")
	elif pressed(&"ui_cancel") or pressed(&"pause"):
		Sfx.play(&"ui_back")
		done.emit()
	return true


func listen() -> void:
	listening = true
	_time_left = LISTEN_TIME
	_held.clear()
	for pad in Input.get_connected_joypads():
		for axis: int in JOY_AXIS_SDL_MAX:
			if absf(Input.get_joy_axis(pad, axis)) > LET_GO:
				_held[axis] = true


## Every button, before anything else sees it.
func _input(event: InputEvent) -> void:
	if not listening or not is_visible_in_tree():
		return
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) < LET_GO:
			_held.erase(int(event.axis))
		if absf(event.axis_value) < PULLED or _held.has(int(event.axis)):
			return
	elif not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if (event is InputEventKey and event.physical_keycode == KEY_ESCAPE) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START):
		_stop("Nothing changed.")
		return
	if ButtonMap.is_pad(event) != (slot == ButtonMap.Slot.PAD):
		_say("This column is for the keyboard and mouse." if ButtonMap.is_pad(event) else "This column is for the controller.", true)
		return
	var fresh := ButtonMap.usable(event, slot)
	if fresh == null:
		_say("The left stick always moves." if event is InputEventJoypadMotion else "That one can't be used.", true)
		return
	take(fresh)


## Gives the chosen cell this button.
func take(event: InputEvent) -> void:
	var action := _action()
	var had := ButtonMap.event_of(action, slot)
	var other := ButtonMap.assign(action, slot, event)
	_keep()
	Sfx.play(&"equip")
	if other == &"":
		_stop("")
	elif ButtonMap.main_event(other, slot == ButtonMap.Slot.PAD) == null:
		_stop("%s has no button now. Give it a new one." % ButtonMap.NAMES[other], true)
	elif had == null:
		_stop("Taken from %s." % ButtonMap.NAMES[other])
	else:
		_stop("Swapped with %s." % ButtonMap.NAMES[other])


func _stop(line: String, bad := false) -> void:
	listening = false
	_skip = 2
	_say(line, bad)


func _say(line: String, bad := false) -> void:
	_notice = line
	_notice_bad = bad
	queue_redraw()


func _keep() -> void:
	Settings.save_settings()
	Settings.changed.emit()


func hints() -> Array:
	if listening:
		return []
	if _on_reset_row():
		return [["pad_a", "key_enter", "RESET"]]
	var out := [["pad_a", "key_enter", "CHANGE"]]
	if ButtonMap.can_clear(_action(), slot):
		out.append(["pad_y", "R", "TAKE OFF"])
	return out


# --- Drawing ------------------------------------------------------------

func _draw() -> void:
	var at := AREA.position
	for i in COLUMNS.size():
		text(at + Vector2(COLUMNS[i], 9), COLUMN_NAMES[i], GOLD if i == slot and not _on_reset_row() else DIM, CELL_W, HORIZONTAL_ALIGNMENT_CENTER)
	var total := ButtonMap.ACTIONS.size() + 1
	var first := first_row(row, VISIBLE_ROWS, total)
	for i in VISIBLE_ROWS:
		_draw_row(first + i, Rect2(at + Vector2(0, HEAD_H + i * ROW_H), Vector2(AREA.size.x - 12, ROW_H - 1)))
	scroll_bar(Vector2(AREA.end.x - 4, at.y + HEAD_H), VISIBLE_ROWS * ROW_H, first, VISIBLE_ROWS, total)
	var line := _notice
	if line == "" and not _on_reset_row():
		line = "The left stick always moves." if String(_action()).begins_with("move_") else ""
	if listening and not _notice_bad:
		line = "Press the new %s for %s. %s keeps the old one.  %d" % ["button" if slot == ButtonMap.Slot.PAD else "key",
			String(ButtonMap.NAMES[_action()]).to_lower(), "Start" if GameFeel.using_pad else "Esc", ceili(_time_left)]
	text(Vector2(at.x + 8, AREA.end.y - 6), line, BAD if _notice_bad else GOLD if listening else BODY)


func _draw_row(i: int, rect: Rect2) -> void:
	var chosen := i == row
	if chosen:
		cursor(rect, accent, false)
	var ink := Color.WHITE if chosen else BODY
	if i == ButtonMap.ACTIONS.size():
		if chosen:
			cursor(rect, accent)
		text(rect.position + Vector2(8, 13), "Put everything back", ink)
		return
	var action := ButtonMap.ACTIONS[i]
	text(rect.position + Vector2(8, 13), ButtonMap.NAMES[action], ink)
	for s: int in ButtonMap.Slot.values():
		var cell := Rect2(rect.position.x + COLUMNS[s], rect.position.y, CELL_W, rect.size.y)
		var here := chosen and s == slot
		if here:
			cursor(cell, accent)
		if here and listening:
			if fmod(_time_left, 0.6) > 0.2:
				text(Vector2(cell.position.x, cell.position.y + 13), "PRESS IT", GOLD, CELL_W, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var event := ButtonMap.event_of(action, s)
		if event:
			_draw_button(event, cell)
		elif ButtonMap.main_event(action, s == ButtonMap.Slot.PAD) == null and s != ButtonMap.Slot.KEY_2:
			text(Vector2(cell.position.x, cell.position.y + 13), "NONE", BAD, CELL_W, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			text(Vector2(cell.position.x, cell.position.y + 13), "-", FAINT, CELL_W, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_button(event: InputEvent, cell: Rect2) -> void:
	var look := ButtonMap.glyph_of(event)
	var art := picture(GLYPH_DIR + look[0] + ".png")
	if art == null:
		text(Vector2(cell.position.x, cell.position.y + 13), ButtonMap.word_of(event), BODY, CELL_W, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var spot := (cell.get_center() - art.get_size() * 0.5).round()
	draw_texture(art, spot)
	if look[1] != "":
		text(spot + Vector2(0, 11), look[1], Color(0.85, 0.9, 0.95), art.get_width(), HORIZONTAL_ALIGNMENT_CENTER)
