extends Control
## Pixel-space backplate for area and notice titles.

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if UiKit.nine(self, "ui_hud", "toast_ribbon", r, 8):
		return
	draw_rect(r, Color(0.035, 0.025, 0.075, 0.94))
	draw_rect(Rect2(0, 0, size.x, 2), Color(0.95, 0.28, 0.61))
	draw_rect(Rect2(0, size.y - 2, size.x, 1), Color(0.35, 0.32, 0.48, 0.9))
	draw_rect(Rect2(0, 2, 3, size.y - 3), Color(0.25, 0.88, 0.95))
	draw_rect(Rect2(12, 9, 18, 2), Color(1, 0.72, 0.36))
	draw_rect(Rect2(size.x - 26, size.y - 8, 14, 2), Color(0.25, 0.88, 0.95, 0.75))
