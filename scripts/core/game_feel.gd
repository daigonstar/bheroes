extends Node
## Global game-feel helpers: hit-stop, screen shake and small hit effects.
## Autoloaded as GameFeel.

const DAMAGE_NUMBER := preload("res://scripts/ui/damage_number.gd")

var _hitstop_until_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# Checked against the wall clock, since delta shrinks while frozen.
	if _hitstop_until_ms > 0 and Time.get_ticks_msec() >= _hitstop_until_ms:
		_hitstop_until_ms = 0
		Engine.time_scale = 1.0


## Freeze the action for a moment so hits land with weight.
func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_hitstop_until_ms = maxi(_hitstop_until_ms, Time.get_ticks_msec() + int(seconds * 1000.0))
	Engine.time_scale = 0.02


func is_frozen() -> bool:
	return _hitstop_until_ms > 0


func shake(strength: float, duration: float = 0.15) -> void:
	for cam in get_tree().get_nodes_in_group("game_camera"):
		if cam.has_method("shake"):
			cam.shake(strength, duration)


## A burst of embers where a hit connects.
func spark(parent: Node, at: Vector2, color: Color, amount: int = 10) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.25
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	p.position = at
	p.z_index = 20
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A little dust kicked backwards off the floor. `facing` is the hero's.
func kick_dust(parent: Node, at: Vector2, facing: int, amount: int = 5) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = 0.3
	p.explosiveness = 0.9
	p.direction = Vector2(-facing, -0.5)
	p.spread = 22.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 75.0
	p.gravity = Vector2(0, 90)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color = Color(0.72, 0.72, 0.8, 0.55)
	p.position = at
	p.z_index = 1
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func damage_number(parent: Node, at: Vector2, amount: int, color: Color = Color.WHITE, style := "", note := "") -> void:
	var n := DAMAGE_NUMBER.new()
	n.position = at
	parent.add_child(n)
	n.setup(amount, color, style, note)
