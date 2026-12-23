@tool
class_name LaserGrid
extends ArcHazard
## A curtain of security lasers across a corridor. Put the node on the floor;
## the beams stand height px tall. It blinks on a timer (idle, warning flicker,
## live), like ArcHazard. With sealed on it never switches off and blocks the
## way: a promise of a route for a hero who can slip through it later.

const BEAM := Color(1.0, 0.24, 0.26)

@export var sealed := false


func _ready() -> void:
	super._ready()
	if sealed and not Engine.is_editor_hint():
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(maxf(width - 8.0, 8.0), height)
		shape.shape = rect
		shape.position = Vector2(width / 2.0, -height / 2.0)
		wall.add_child(shape)
		add_child(wall)


func is_active() -> bool:
	return sealed or super.is_active()


func is_warning() -> bool:
	return not sealed and super.is_warning()


func _draw() -> void:
	# Emitter plates on the floor and ceiling.
	for y in [-4.0, -height]:
		draw_rect(Rect2(0, y, width, 4), Color(0.2, 0.18, 0.24))
		draw_rect(Rect2(0, y, width, 1), Color(0.5, 0.42, 0.48))
	var editor := Engine.is_editor_hint()
	var n := maxi(int(width / 8.0), 2)
	for i in n:
		var x := roundf(lerpf(3.0, width - 3.0, float(i) / (n - 1)))
		draw_rect(Rect2(x - 2, -6, 4, 3), Color(0.75, 0.2, 0.22))
		draw_rect(Rect2(x - 2, -height + 3, 4, 3), Color(0.75, 0.2, 0.22))
		if editor or is_active():
			var flicker := 0.85 + 0.15 * sin(_clock * 40.0 + i)
			draw_line(Vector2(x, -6), Vector2(x, -height + 6), Color(BEAM, 0.28), 5.0)
			draw_line(Vector2(x, -6), Vector2(x, -height + 6), Color(BEAM, flicker), 2.0)
			draw_line(Vector2(x, -6), Vector2(x, -height + 6), Color(1, 0.9, 0.85, flicker), 1.0)
		elif is_warning() and int(_clock * 18.0 + i) % 2 == 0:
			draw_line(Vector2(x, -6), Vector2(x, -height + 6), Color(BEAM, 0.45), 1.0)
	if editor:
		StageDraw.label(self, Vector2(2, -height - 4), "%s (%s)" % [name, "sealed lasers" if sealed else "lasers %d dmg" % damage], BEAM)
