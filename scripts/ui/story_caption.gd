class_name StoryCaption
extends Control
## The caption box for conversations during play: the speaker's name and line,
## near the bottom of the screen, without stopping the game. Any script can
## call StoryCaption.say(get_tree(), ["RENJI: ..."]). Lines queue up.

const GROUP := &"story_caption"
const BOX := Rect2(120, 268, 400, 34)
const COLORS := {
	"RENJI": Color(1.0, 0.62, 0.3), "SAKURA": Color(1.0, 0.66, 0.85), "KURO": Color(0.72, 0.6, 1.0),
	"VOLT": Color(0.4, 0.95, 1.0), "CAPTAIN": Color(1.0, 0.4, 0.36), "IGNIS": Color(1.0, 0.46, 0.26), "TAKEDA": Color(0.95, 0.88, 0.7),
	"HANA": Color(1.0, 0.78, 0.5), "MR. OKABE": Color(0.75, 0.9, 0.7), "MISS IMAI": Color(0.65, 0.85, 1.0),
	"CHIYO": Color(0.86, 0.72, 0.95), "LITTLE SAKURA": Color(1.0, 0.66, 0.85), "VOSS": Color(0.72, 0.5, 1.0),
	"SHIRANE": Color(0.8, 0.9, 1.0), "REI": Color(1.0, 0.85, 0.4), "JUNO": Color(1.0, 0.45, 0.62), "MIKI": Color(0.5, 0.95, 1.0),
	"MR. ARISUGAWA": Color(0.9, 0.78, 0.5), "HARUTO": Color(0.95, 0.65, 0.45), "NOZOMI": Color(1.0, 0.8, 0.45), "KIT": Color(0.6, 1.0, 0.75), "JOSS": Color(1.0, 0.7, 0.42),
	"CANTOR": Color(0.8, 0.62, 1.0), "CHOIR": Color(0.66, 0.6, 0.86), "ASTRELLA": Color(1.0, 0.88, 0.56), "OTTA": Color(0.56, 0.72, 1.0),
	"REMY": Color(1.0, 0.72, 0.4), "IVES": Color(0.72, 0.8, 1.0), "PELL": Color(0.64, 0.9, 0.6), "MARN": Color(1.0, 0.7, 0.66), "DAVI": Color(0.7, 0.85, 0.9),
}

var _queue: Array[String] = []
var _speaker := ""
var _text := ""
var _left := 0.0
var _age := 0.0


static func say(tree: SceneTree, lines: PackedStringArray) -> void:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box:
		for line in lines:
			box._queue.append(line)


## Drops whatever is showing or waiting (a fight started over).
static func hush(tree: SceneTree) -> void:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box:
		box._queue.clear()
		box._left = 0.0
		box.queue_redraw()


## Whether anything is being said or waiting to be.
static func talking(tree: SceneTree) -> bool:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	return box != null and box.is_talking()


## Cut the line that's showing short and go on to the next.
static func next(tree: SceneTree) -> void:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box and box._left > 0.12:
		box._left = 0.12


func _ready() -> void:
	add_to_group(GROUP)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_talking() -> bool:
	return _left > 0.0 or not _queue.is_empty()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_age += delta
		queue_redraw()
	elif not _queue.is_empty():
		var line: String = _queue.pop_front()
		_speaker = line.get_slice(":", 0).strip_edges() if ":" in line else ""
		_text = line.substr(line.find(":") + 1).strip_edges()
		_age = 0.0
		_left = 1.6 + _text.length() * 0.045  # time to read it
		queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	var a := clampf(minf(_age, _left) * 6.0, 0.0, 1.0)
	var col: Color = COLORS.get(_speaker, Color(0.85, 0.85, 0.95))
	var font := get_theme_default_font()
	draw_rect(BOX, Color(0.035, 0.025, 0.075, 0.88 * a))
	draw_rect(Rect2(BOX.position, Vector2(3, BOX.size.y)), Color(col, a))
	draw_rect(Rect2(BOX.position, Vector2(BOX.size.x, 1)), Color(col, 0.5 * a))
	draw_string(font, BOX.position + Vector2(10, 11), _speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(col, a))
	draw_multiline_string(font, BOX.position + Vector2(10, 21), _text, HORIZONTAL_ALIGNMENT_LEFT,
		BOX.size.x - 18, 8, 2, Color(0.95, 0.93, 1.0, a))
