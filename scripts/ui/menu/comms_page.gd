class_name CommsPage
extends MenuPage
## Everything people have said since the game was started, newest at the bottom.
## Up / Down scrolls. The lines come from StoryCaption.heard.

const NAME_W := 110.0
const TEXT_SIZE := 13

## How many lines up from the newest.
var back := 0


func _init() -> void:
	super()
	title = "COMMS"
	accent = Color(0.62, 0.9, 0.82)


func enter() -> void:
	back = 0
	queue_redraw()


func handle_input() -> bool:
	var to := clampi(back - step_y() * 3, 0, maxi(StoryCaption.heard.size() - 4, 0))
	if to != back:
		back = to
		Sfx.play(&"ui_move")
		queue_redraw()
	return false


func _draw() -> void:
	var at := AREA.position
	var log := StoryCaption.heard
	if log.is_empty():
		text(at + Vector2(0, 8), "Nobody has said anything yet.", BODY)
		return
	# From the bottom up, until the page is full.
	var width := AREA.size.x - NAME_W
	var y := AREA.end.y - (12.0 if back > 0 else 0.0)
	var i := log.size() - 1 - back
	while i >= 0:
		var line := log[i]
		var h := StoryCaption.FONT.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE).y
		if y - h < at.y + 12.0:
			break
		y -= h
		var top := y + StoryCaption.FONT.get_ascent(TEXT_SIZE)
		var who := String(line.who)
		if i == 0 or log[i - 1].who != line.who:
			draw_string(StoryCaption.NAME_FONT, Vector2(at.x, top), StoryCaption.name_of(who), HORIZONTAL_ALIGNMENT_LEFT, NAME_W - 6.0, TEXT_SIZE, StoryCaption.color_of(who))
		draw_multiline_string(StoryCaption.FONT, Vector2(at.x + NAME_W, top), line.text, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE, -1,
			Color(0.8, 0.95, 1.0) if line.comm else BODY)
		y -= 3.0
		i -= 1
	if i >= 0:
		text(Vector2(at.x, at.y + 8), "^ more", accent, AREA.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
	if back > 0:
		text(Vector2(at.x, AREA.end.y - 2), "v newer", accent, AREA.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
