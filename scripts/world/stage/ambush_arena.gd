@tool
class_name AmbushArena
extends Node2D
## A temporary combat lock-in along a stage route. When the hero crosses
## `position.x + trigger_offset`, Phase-Weave barrier walls close at the left
## and right edges and the camera clamps to the arena until every captured
## enemy inside is defeated. If the party wipes mid-ambush, the barriers open
## again so the hero can walk back in from the checkpoint.
##
## If a Courier Board contract counts its mark, the arena stays empty and open
## until the job has been asked for (Party.objective_open).

signal started
signal cleared
signal reset

## A mark to leave when the fight is won, for a side quest step (optional).
@export var mark_id: StringName = &""
## Other things that wait with the enemies while the job isn't open, such as the
## prize behind them.
@export var also_held: Array[NodePath] = []
@export var width := 560.0:
	set(v):
		width = maxf(v, 64.0)
		queue_redraw()
@export var trigger_offset := 120.0:
	set(v):
		trigger_offset = v
		queue_redraw()

var size: Vector2:
	get: return Vector2(width, 16)
	set(v): width = maxf(v.x, 64.0)

## How far above or below the arena an enemy can stand and still belong to it.
const REACH_Y := 600.0

var hero: HeroController
var camera: Camera2D
var _enemies: Array[Enemy] = []
var _walls: Array[StaticBody2D] = []
var _locked := false
var _cleared := false
var _await_reentry := false
var _hold: ObjectiveHold  # while the job hasn't been asked for
var _saved_limits := Vector2i.ZERO
var _t := 0.0


func _ready() -> void:
	queue_redraw()


## Wires the hero, camera and the wave of enemies that must be beaten to open
## the arena. If `wave` is empty, automatically captures any `cinder_enemy`
## positioned within `[global_position.x, global_position.x + width]` and near
## the arena's height, so districts stacked above or below keep their own.
func setup(p_hero: HeroController, p_camera: Camera2D, wave: Array = []) -> void:
	hero = p_hero
	camera = p_camera
	_enemies.clear()
	if not wave.is_empty():
		for e in wave:
			if e is Enemy:
				_enemies.append(e as Enemy)
	else:
		var left := global_position.x
		var right := left + width
		for node in get_tree().get_nodes_in_group(&"cinder_enemy"):
			if node is Enemy and node.global_position.x >= left and node.global_position.x <= right \
					and absf(node.global_position.y - global_position.y) < REACH_Y:
				_enemies.append(node as Enemy)
	if not is_instance_valid(_hold):
		_hold = ObjectiveHold.place(self, mark_id, _enemies + also_held.map(get_node))
	if hero and not hero.died.is_connected(_on_hero_died):
		hero.died.connect(_on_hero_died)


func is_locked() -> bool:
	return _locked


func is_cleared() -> bool:
	return _cleared


func trigger_x() -> float:
	return global_position.x + trigger_offset


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _cleared or hero == null or is_instance_valid(_hold):
		return
	_t += delta
	if not _locked:
		if _await_reentry:
			if hero.global_position.x < trigger_x():
				_await_reentry = false
			return
		if hero.state != HeroController.State.DEAD \
				and hero.global_position.x >= trigger_x() \
				and hero.global_position.x < global_position.x + width \
				and absf(hero.global_position.y - global_position.y) < 160.0 \
				and _has_living_enemies():
			_lock_arena()
		return

	queue_redraw()
	_gather_strays()
	if not _has_living_enemies():
		_clear_arena()


func _has_living_enemies() -> bool:
	for e in _enemies:
		if is_instance_valid(e) and e.state != Enemy.State.DEAD:
			return true
	return false


## Enemies chase, so one may have followed the hero out of the arena or into a
## chasm. Bring it back in, or the walls would never open.
func _gather_strays() -> void:
	for e in _enemies:
		if not is_instance_valid(e) or e.state == Enemy.State.DEAD:
			continue
		var x := e.global_position.x - global_position.x
		var dy := e.global_position.y - global_position.y
		if x < 0.0 or x > width or dy > 40.0 or dy < -340.0:
			var lift := 0.0 if e.uses_gravity else -90.0
			e.global_position = global_position + Vector2(clampf(x, 32.0, width - 32.0), lift)
			e.velocity = Vector2.ZERO


func _lock_arena() -> void:
	_locked = true
	_gather_strays()
	for x_local in [-16.0, width]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(16, 640)
		shape.shape = rect
		shape.position = Vector2(8, -320)
		wall.add_child(shape)
		wall.position = Vector2(x_local, 0)
		add_child(wall)
		_walls.append(wall)
	if camera:
		_saved_limits = Vector2i(camera.limit_left, camera.limit_right)
		camera.limit_left = int(global_position.x - 16.0)
		camera.limit_right = int(global_position.x + width + 16.0)
	Sfx.play_at(&"enemy_block", global_position + Vector2(width * 0.5, -40))
	GameFeel.shake(1.6, 0.22)
	started.emit()
	queue_redraw()


func _unlock_walls() -> void:
	for w in _walls:
		if is_instance_valid(w):
			w.collision_layer = 0
			w.queue_free()
	_walls.clear()
	if camera and _saved_limits != Vector2i.ZERO:
		camera.limit_left = _saved_limits.x
		camera.limit_right = _saved_limits.y
		_saved_limits = Vector2i.ZERO
	_locked = false
	queue_redraw()


func _clear_arena() -> void:
	_cleared = true
	_unlock_walls()
	Sfx.play_at(&"aegis_break", global_position + Vector2(width, -40))
	GameFeel.spark(get_parent(), global_position + Vector2(0, -48), Color(0.35, 0.95, 1.0), 18)
	GameFeel.spark(get_parent(), global_position + Vector2(width, -48), Color(0.35, 0.95, 1.0), 18)
	Party.mark(mark_id)
	cleared.emit()


func _on_hero_died() -> void:
	if _locked:
		_await_reentry = true
		_unlock_walls()
		reset.emit()


func _draw() -> void:
	if Engine.is_editor_hint():
		var c := Color(1.0, 0.58, 0.2)
		draw_rect(Rect2(0, 0, width, 12), Color(c, 0.18))
		draw_line(Vector2(0, -160), Vector2(0, 12), c, 2.0)
		draw_line(Vector2(width, -160), Vector2(width, 12), c, 2.0)
		for y in range(-160, 12, 10):
			draw_line(Vector2(trigger_offset, y), Vector2(trigger_offset, y + 5), Color(c, 0.7), 1.0)
		StageDraw.label(self, Vector2(6, -148), "%s (ambush lock-in)" % name, c)
		return
	if not _locked:
		return
	var pulse := 0.65 + 0.25 * sin(_t * 8.0)
	var wall_col := Color(1.0, 0.32, 0.38, 0.32 * pulse)
	var line_col := Color(0.4, 0.94, 1.0, 0.85 * pulse)
	for x_edge in [0.0, width]:
		draw_rect(Rect2(x_edge - 4.0, -180.0, 8.0, 180.0), wall_col)
		draw_line(Vector2(x_edge, -180.0), Vector2(x_edge, 0.0), line_col, 2.0)
