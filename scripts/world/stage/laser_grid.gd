@tool
class_name LaserGrid
extends ArcHazard
## A curtain of security lasers across a corridor. Put the node on the floor;
## the beams stand height px tall. It blinks on a timer (idle, warning flicker,
## live), like ArcHazard. With sealed on it never switches off and blocks the
## way: a promise of a route for a hero who can slip through it later.

const BEAM := Color(1.0, 0.24, 0.26)

@export var sealed := false
## Sealed lasers with a file in data/gates/: the hero with that field move
## dodges or dashes through, and they stay off from then on.
@export var gate_id: StringName = &""

var _wall: StaticBody2D


func _ready() -> void:
	super._ready()
	if gate_id != &"" and not Engine.is_editor_hint():
		add_to_group(&"map_locked")
	if sealed and not Engine.is_editor_hint() and not map_open():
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
		_wall = wall


## True once the gate has been passed: the ward map takes its lock away.
func map_open() -> bool:
	return gate_id != &"" and Party.has_mark(HeroGateData.open_mark(gate_id))


func _physics_process(delta: float) -> void:
	super(delta)
	if _wall and gate_id != &"":
		_watch_gate()


func _watch_gate() -> void:
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null:
		return
	var off := hero.global_position - global_position - Vector2(width / 2.0, 0.0)
	if absf(off.y) > height or absf(off.x) > 90.0:
		return
	Party.mark(HeroGateData.seen_mark(gate_id))
	var gate := HeroGateData.find(gate_id)
	if gate and hero.hero.field_moves.has(gate.needs) and absf(off.x) < width / 2.0 + 24.0 \
			and hero.state in [HeroController.State.DASH, HeroController.State.DODGE]:
		Party.mark(HeroGateData.open_mark(gate_id))
		_wall.queue_free()
		_wall = null
		Sfx.play_at(&"aegis_break", global_position)
		GameFeel.spark(get_parent(), global_position + Vector2(width / 2.0, -height / 2.0), BEAM, 24)


func is_active() -> bool:
	return (sealed and not map_open()) or (not sealed and super.is_active())


func is_warning() -> bool:
	return not sealed and super.is_warning()


func _build_model(m: StageModel) -> void:
	_model = m
	for y: float in [-4.0, -height]:
		m.block(Rect2(-3, y, width + 6, 4), -0.12, 0.35, "metal", Color(0.44, 0.38, 0.46))
	var n := maxi(int(width / 8.0), 2)
	for i in n:
		var x := roundf(lerpf(3.0, width - 3.0, float(i) / (n - 1)))
		m.block(Rect2(x - 2, -7, 4, 3), -0.04, 0.08, "metal", Color(1.0, 0.26, 0.28))
		m.block(Rect2(x - 2, -height + 4, 4, 3), -0.04, 0.08, "metal", Color(1.0, 0.26, 0.28))


func _draw() -> void:
	# Emitter plates on the floor and ceiling.
	for y in ([] if _model else [-4.0, -height]):
		draw_rect(Rect2(0, y, width, 4), Color(0.2, 0.18, 0.24))
		draw_rect(Rect2(0, y, width, 1), Color(0.5, 0.42, 0.48))
	var editor := Engine.is_editor_hint()
	var n := maxi(int(width / 8.0), 2)
	for i in n:
		var x := roundf(lerpf(3.0, width - 3.0, float(i) / (n - 1)))
		if _model == null:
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
