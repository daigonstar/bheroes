extends Label
## Floating damage number that rises and fades. Uses the pixel digits from
## assets/ui/ui_numbers/ (strip_<style>.png, 12 cells of 16 px: 0-9 + -) when
## they exist; otherwise it falls back to the plain font.

const STRIP_DIR := "res://assets/ui/ui_numbers/"
const CELL := 16
const ADVANCE := 11

var _t := 0.0
var _digits := ""
var _strip: Texture2D
var _note := ""


## style: "normal", "crit", "hurt" (damage to the hero), "heal" or "guard".
## note: a word over the number ("BACK").
## Left empty, style depends on the colour: a red-ish one means "hurt" and anything else "normal".
func setup(amount: int, color: Color, style: String = "", note: String = "") -> void:
	_note = note
	z_index = 30
	if style == "":
		style = "hurt" if color.r > 0.9 and color.g < 0.6 else "normal"
	var path := STRIP_DIR + "strip_%s.png" % style
	if ResourceLoader.exists(path):
		_strip = load(path) as Texture2D
		_digits = str(amount)
		text = ""
		position -= Vector2(_digits.length() * ADVANCE / 2.0, 14)
		return
	text = str(amount)
	modulate = color
	add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	add_theme_constant_override("outline_size", 2)
	position -= Vector2(8, 8)


func _draw() -> void:
	if _note != "":
		var wide := maxf(_digits.length() * ADVANCE, 16.0)
		var at := Vector2(wide / 2.0 - 40.0, -1)
		draw_string_outline(get_theme_font(&"font"), at, _note, HORIZONTAL_ALIGNMENT_CENTER, 80, 8, 3, Color(0.05, 0.03, 0.08))
		draw_string(get_theme_font(&"font"), at, _note, HORIZONTAL_ALIGNMENT_CENTER, 80, 8, Color(1.0, 0.85, 0.35))
	if _strip == null:
		return
	for i in _digits.length():
		var cell := int(_digits[i])
		draw_texture_rect_region(_strip, Rect2(i * ADVANCE, 0, CELL, CELL), Rect2(cell * CELL, 0, CELL, CELL))


func _process(delta: float) -> void:
	_t += delta
	position.y -= 30.0 * delta
	modulate.a = clampf(1.4 - _t * 2.0, 0.0, 1.0)
	if _t > 0.7:
		queue_free()
