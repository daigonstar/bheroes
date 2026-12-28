@tool
class_name StasisPocket
extends Node2D
## A sphere of stopped time in Ward-3's Scar. Enemy shots that fly into it crawl,
## so it's somewhere to stand in a gunfight, and whatever it holds stands still:
## a falling slab, a shock line on the floor.
##
## With an off_time it comes and goes on a steady beat. A thin ring closes in on
## it for the last moments before it changes, so there's always time to see it.
## Put the node at the middle of the sphere.

signal changed(on: bool)

## The Scar's own colour, and Chrono's.
const EMERALD := Color("34d399")
const PALE := Color(0.82, 1.0, 0.93)
## How much of its speed a shot keeps in here.
const CRAWL := 0.25
const HELD := &"stasis_speed"
const HELD_BY := &"stasis_by"
const WARNING := 0.7

@export var radius := 70.0:
	set(v):
		radius = maxf(v, 20.0)
		queue_redraw()
## Seconds it is there, and seconds it is gone. With 0 off it never goes.
@export var on_time := 3.0
@export var off_time := 0.0
@export var phase_offset := 0.0
## Things that stand still while the pocket is there (FallingSlab, ArcHazard...).
@export var holds: Array[NodePath] = []

var on := true
var _clock := 0.0
var _bolts: Array[Bolt] = []


func _ready() -> void:
	z_index = 6
	add_to_group(&"stasis_pocket")
	_clock = phase_offset
	if not Engine.is_editor_hint():
		# Deferred: what it holds may not be ready yet, and getting ready starts it.
		_set_on.call_deferred(_should_be_on(), true)


func _should_be_on() -> bool:
	return off_time <= 0.0 or fposmod(_clock, on_time + off_time) < on_time


## Seconds until it comes or goes. INF if it never does.
func until_change() -> float:
	if off_time <= 0.0:
		return INF
	var t := fposmod(_clock, on_time + off_time)
	return on_time - t if t < on_time else on_time + off_time - t


## Tests put the beat where they want it.
func set_cycle_time(seconds: float) -> void:
	_clock = seconds
	_set_on(_should_be_on())


func has(point: Vector2) -> bool:
	return on and point.distance_to(global_position) <= radius


func _set_on(v: bool, at_once := false) -> void:
	if on == v and not at_once:
		return
	on = v
	for path in holds:
		var thing := get_node_or_null(path)
		if thing:
			thing.set_physics_process(not on)
	if not on:
		_let_go_of_all()
	if not at_once:
		changed.emit(on)


func _exit_tree() -> void:
	_let_go_of_all()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_clock += delta
	_set_on(_should_be_on())
	if on:
		for node in get_tree().get_nodes_in_group(Bolt.GROUP):
			var bolt := node as Bolt
			if bolt and not bolt.has_meta(HELD_BY) and has(bolt.global_position):
				bolt.set_meta(HELD_BY, self)
				bolt.set_meta(HELD, bolt.velocity)
				bolt.velocity *= CRAWL
				_bolts.append(bolt)
	for i in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[i]
		if not is_instance_valid(bolt):
			_bolts.remove_at(i)
		elif not has(bolt.global_position):
			_let_go(bolt)
			_bolts.remove_at(i)
		else:
			bolt.life += delta * (1.0 - CRAWL)  # it isn't getting any older in there
	queue_redraw()


func _let_go(bolt: Bolt) -> void:
	bolt.velocity = bolt.get_meta(HELD, bolt.velocity)
	bolt.remove_meta(HELD)
	bolt.remove_meta(HELD_BY)


func _let_go_of_all() -> void:
	for bolt in _bolts:
		if is_instance_valid(bolt):
			_let_go(bolt)
	_bolts.clear()


func _draw() -> void:
	var editor := Engine.is_editor_hint()
	var left := until_change()
	if on or editor:
		draw_circle(Vector2.ZERO, radius, Color(EMERALD, 0.13))
		draw_circle(Vector2.ZERO, radius * 0.72, Color(EMERALD, 0.07))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(EMERALD, 0.75), 2.0)
		# A bright edge, as on glass, and a clock's twelve marks that don't move.
		draw_arc(Vector2.ZERO, radius - 4.0, -2.5, -1.3, 12, Color(PALE, 0.6), 2.0)
		for i in 12:
			var way := Vector2.from_angle(TAU * i / 12.0)
			draw_line(way * (radius - 9.0), way * (radius - (15.0 if i % 3 == 0 else 12.0)), Color(PALE, 0.4), 1.0)
	else:
		for i in 12:
			draw_arc(Vector2.ZERO, radius, TAU * i / 12.0, TAU * (i + 0.35) / 12.0, 4, Color(EMERALD, 0.3), 1.0)
	if left < WARNING and not editor:
		var t := left / WARNING
		draw_arc(Vector2.ZERO, radius * (1.0 + 0.45 * t), 0.0, TAU, 48, Color(PALE, 0.9 - 0.6 * t), 1.5)
	if editor:
		StageDraw.label(self, Vector2(-radius, -radius - 6), "%s (stasis pocket)" % name, EMERALD)
