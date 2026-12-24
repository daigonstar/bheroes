class_name CommsLog
extends Control
## The Comms Log page of the pause menu: everything people have said since the
## game was started, newest at the bottom. The equip menu opens it.
## Up / Down to scroll, B / Esc to go back. The lines come from StoryCaption.heard.

signal closed

const PANEL := Rect2(80, 40, 480, 270)
const TINT := Color(0.62, 0.9, 0.82)
const NAME_W := 96.0
const TEXT_SIZE := 13
const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")

var is_open := false
## How many lines up from the newest.
var back := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open() -> void:
	is_open = true
	visible = true
	back = 0
	queue_redraw()


func close() -> void:
	is_open = false
	visible = false
	closed.emit()


## The menu calls this each frame while the page is open.
func handle_input() -> void:
	if Input.is_action_just_pressed(&"ui_cancel") or Input.is_action_just_pressed(&"ui_left"):
		Sfx.play(&"ui_back")
		close()
		return
	var step := int(Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"move_up")) \
		- int(Input.is_action_just_pressed(&"ui_down") or Input.is_action_just_pressed(&"move_down"))
	var to := clampi(back + step * 3, 0, maxi(StoryCaption.heard.size() - 4, 0))
	if to != back:
		back = to
		Sfx.play(&"ui_move")
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.6))
	draw_rect(PANEL, Color(0.07, 0.06, 0.12))
	draw_rect(PANEL, TINT.darkened(0.3), false, 1.0)
	draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), TINT)
	var at := PANEL.position + Vector2(12, 10)
	draw_string(DISPLAY_FONT, at + Vector2(0, 14), "COMMS LOG", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TINT)
	var small := get_theme_default_font()
	draw_string(small, Vector2(at.x, PANEL.end.y - 6), "Up / Down  scroll      B / Esc  back", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.45, 0.43, 0.55))
	var log := StoryCaption.heard
	if log.is_empty():
		draw_string(StoryCaption.FONT, at + Vector2(0, 44), "Nobody has said anything yet.", HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, Color(0.8, 0.78, 0.9))
		return
	# From the bottom up, until the panel is full.
	var width := PANEL.size.x - 24.0 - NAME_W
	var y := PANEL.end.y - 24.0
	var i := log.size() - 1 - back
	while i >= 0:
		var line := log[i]
		var h := StoryCaption.FONT.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE).y
		if y - h < at.y + 24.0:
			break
		y -= h
		var top := y + StoryCaption.FONT.get_ascent(TEXT_SIZE)
		var who := String(line.who)
		if i == 0 or log[i - 1].who != line.who:
			draw_string(StoryCaption.NAME_FONT, Vector2(at.x, top), who, HORIZONTAL_ALIGNMENT_LEFT, NAME_W - 6.0, TEXT_SIZE, StoryCaption.color_of(who))
		draw_multiline_string(StoryCaption.FONT, Vector2(at.x + NAME_W, top), line.text, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE, -1,
			Color(0.8, 0.95, 1.0) if line.comm else Color(0.9, 0.88, 0.97))
		y -= 3.0
		i -= 1
	if i >= 0:
		draw_string(small, Vector2(PANEL.end.x - 60, at.y + 12), "^ more", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, TINT)
