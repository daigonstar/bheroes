extends Label
## Floating damage number that rises and fades.

var _t := 0.0


func setup(amount: int, color: Color) -> void:
	text = str(amount)
	modulate = color
	z_index = 30
	add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	add_theme_constant_override("outline_size", 2)
	position -= Vector2(8, 8)


func _process(delta: float) -> void:
	_t += delta
	position.y -= 30.0 * delta
	modulate.a = clampf(1.4 - _t * 2.0, 0.0, 1.0)
	if _t > 0.7:
		queue_free()
