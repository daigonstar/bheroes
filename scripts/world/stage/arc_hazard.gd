@tool
class_name ArcHazard
extends Node2D
## Timed electrical discharge along a floor conduit or live third rail.
## Cycles cleanly through three phases:
##   1. Dormant   [0, idle_time)
##   2. Warning   [idle_time, idle_time + warn_time)   sparks and glow build up
##   3. Active    [idle_time + warn_time, cycle)       unblockable shock arc
## Place the node on the floor surface (y = floor height); the arc rises upward
## by `height` pixels over `[0, width]`.

@export var width := 96.0:
	set(v):
		width = maxf(v, 16.0)
		queue_redraw()
@export var height := 26.0:
	set(v):
		height = maxf(v, 8.0)
		queue_redraw()
@export var idle_time := 1.6
@export var warn_time := 0.55
@export var active_time := 0.9
@export var phase_offset := 0.0
@export var damage := 14

var size: Vector2:
	get: return Vector2(width, height)
	set(v):
		width = maxf(v.x, 16.0)
		height = maxf(v.y, 8.0)

var _clock := 0.0
var _explicit_time := false
var _cooldowns := {}


var _model: StageModel


func _ready() -> void:
	_clock = phase_offset
	queue_redraw()
	StageModel.on(self, _build_model)
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not _explicit_time:
		_clock += delta
	else:
		# Advance naturally on subsequent frames while starting from the set phase.
		_clock += delta
	for target in _cooldowns.keys():
		var left: float = float(_cooldowns[target]) - delta
		if left <= 0.0 or not is_instance_valid(target):
			_cooldowns.erase(target)
		else:
			_cooldowns[target] = left
	if is_active():
		_shock_overlapping()
	queue_redraw()


## Sets the internal cycle clock directly (in seconds inside the cycle).
func set_cycle_time(t: float) -> void:
	_explicit_time = true
	_clock = maxf(t, 0.0)
	queue_redraw()


## Total duration of one full dormant -> warning -> active loop.
func cycle_length() -> float:
	return maxf(0.1, idle_time + warn_time + active_time)


## Current position inside `[0, cycle_length())`.
func phase_time() -> float:
	return fposmod(_clock, cycle_length())


## True during the pre-discharge telegraph window.
func is_warning() -> bool:
	var t := phase_time()
	return t >= idle_time and t < idle_time + warn_time


## True while live electrical arcs are discharging.
func is_active() -> bool:
	return phase_time() >= idle_time + warn_time


func _shock_overlapping() -> void:
	var rect := Rect2(global_position + Vector2(0, -height), Vector2(width, height))
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX):
		var target := box.get_parent()
		if target == null or _cooldowns.has(target):
			continue
		var hit := HitInfo.new()
		hit.damage = damage
		var push_dir := -1.0 if target.global_position.x < global_position.x + width * 0.5 else 1.0
		hit.knockback = Vector2(push_dir * 85.0, -145.0)
		hit.hitstun = 0.32
		hit.shake = 1.6
		hit.unblockable = true
		hit.source = self
		if box.receive(hit):
			_cooldowns[target] = 0.45
			GameFeel.spark(get_parent(), target.global_position + Vector2(0, -20), Color(0.4, 0.95, 1.0), 16)
			AttackFx.flash_light(get_parent(), target.global_position + Vector2(0, -20), Color(0.4, 0.95, 1.0), 1.4, 72.0, 0.2)


## The solid parts. The light and the danger are drawn over them.
func _build_model(m: StageModel) -> void:
	_model = m
	m.block(Rect2(0, -4, width, 4), -0.1, 0.35, "metal", Color(0.36, 0.42, 0.54))
	for x in range(4, int(width) - 4, 16):
		var brass := (x / 16) % 2 == 0
		m.turned(Vector2(x + 3, 0), [[-7.5, 0.5], [-7, 3], [-4, 3.6]], 0.12, "metal", Color(1.0, 0.74, 0.24) if brass else Color(0.42, 0.52, 0.66), 8)


func _draw() -> void:
	# Conduit base bar flush with the floor.
	if _model == null:
		draw_rect(Rect2(0, -4, width, 4), Color(0.16, 0.18, 0.24))
	for x in range(4, int(width) - 4, 16):
		if _model:
			break
		draw_rect(Rect2(x, -5, 6, 3), Color(0.85, 0.62, 0.18) if (x / 16) % 2 == 0 else Color(0.24, 0.3, 0.38))

	if Engine.is_editor_hint():
		draw_rect(Rect2(0, -height, width, height), Color(0.3, 0.9, 1.0, 0.18))
		draw_rect(Rect2(0, -height, width, height), Color(0.3, 0.9, 1.0, 0.7), false, 1.0)
		StageDraw.label(self, Vector2(2, -height - 4), "%s (arc %d dmg)" % [name, damage], Color(0.4, 0.95, 1.0))
		return

	if is_warning():
		var w := clampf((phase_time() - idle_time) / maxf(warn_time, 0.05), 0.0, 1.0)
		var alpha := 0.2 + 0.45 * w * (0.5 + 0.5 * sin(_clock * 32.0))
		draw_rect(Rect2(0, -8, width, 6), Color(0.35, 0.92, 1.0, alpha))
		for x in range(8, int(width) - 4, 20):
			var h := 4.0 + 8.0 * w * absf(sin(_clock * 19.0 + float(x)))
			draw_line(Vector2(x, -4), Vector2(x + 3, -4 - h), Color(0.75, 0.98, 1.0, 0.85), 1.0)
	elif is_active():
		draw_rect(Rect2(0, -height, width, height), Color(0.28, 0.88, 1.0, 0.22))
		var pts_a := PackedVector2Array()
		var pts_b := PackedVector2Array()
		var step := 12.0
		var x := 0.0
		var idx := 0
		while x <= width + 0.1:
			var cx := minf(x, width)
			var wave_a := sin(_clock * 43.0 + float(idx) * 2.1)
			var wave_b := cos(_clock * 37.0 + float(idx) * 1.7)
			pts_a.append(Vector2(cx, -5.0 - (height - 7.0) * (0.45 + 0.45 * absf(wave_a))))
			pts_b.append(Vector2(cx, -4.0 - (height - 9.0) * (0.35 + 0.5 * absf(wave_b))))
			x += step
			idx += 1
		if pts_a.size() >= 2:
			draw_polyline(pts_a, Color(0.35, 0.92, 1.0, 0.95), 2.0)
			draw_polyline(pts_b, Color(0.92, 0.98, 1.0, 0.9), 1.0)
