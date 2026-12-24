class_name SaveLight
extends Control
## The little beacon that turns in the corner when the game has just saved, and
## the warning if it couldn't. Saves owns the only one.

const FRAMES: Array[Texture2D] = [
	preload("res://assets/ui/ui_shop_save/save_spin_1.png"),
	preload("res://assets/ui/ui_shop_save/save_spin_2.png"),
	preload("res://assets/ui/ui_shop_save/save_spin_3.png"),
	preload("res://assets/ui/ui_shop_save/save_spin_4.png"),
]
const FONT := preload("res://assets/fonts/Silkscreen-Regular.ttf")
const SHOW := 1.3
const SHOW_FAILED := 5.0

var _left := 0.0
var _ok := true


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_result(ok: bool) -> void:
	_ok = ok
	_left = SHOW if ok else SHOW_FAILED
	queue_redraw()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		queue_redraw()


func _draw() -> void:
	if _left <= 0.0:
		return
	var tint := Color(1, 1, 1, clampf(_left * 3.0, 0.0, 1.0))
	if _ok:
		UiKit.at(self, "ui_shop_save", "saved_banner", Vector2(382, 304), tint)
		draw_texture(FRAMES[int(_left * 8.0) % FRAMES.size()], Vector2(612, 306), tint)
		return
	var text := "Couldn't save. Is the disk full?"
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_rect(Rect2(622 - w, 308, w + 12, 16), Color(0.12, 0.02, 0.04, 0.9 * tint.a))
	draw_string(FONT, Vector2(628 - w, 319), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.5, 0.45, tint.a))
