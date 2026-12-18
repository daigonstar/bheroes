class_name StageDraw
extends RefCounted
## Small drawing helpers for the stage editor markers.


static func label(item: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	item.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0, 0, 0, 0.8))
	item.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
