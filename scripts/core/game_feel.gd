extends Node
## Global game-feel helpers: hit-stop, screen shake, rumble and small hit effects.
## Autoloaded as GameFeel.
##
## What makes a hit land, in the order the player feels it:
##   hitstop()  everything freezes for a few frames
##   jolt()     whoever was hit shudders on the spot during the freeze
##   kick()     the camera is knocked the way the blow went
##   shake()    the camera rattles, and a controller rumbles along
## All four run on the wall clock, because the game's own clock is what stops.
## How strong each attack is lives in its AttackData: docs/dev/combat-feel.md.

const DAMAGE_NUMBER := preload("res://scripts/ui/damage_number.gd")

## A jolt carries on this long after the freeze, so it doesn't stop dead.
const JOLT_TAIL := 0.05
## Seconds between one side and the other.
const JOLT_STEP := 0.028
## Shakes weaker than this don't reach the controller.
const RUMBLE_FROM := 0.8

## Set by tools/godot/capture_combat_feel.gd, which films slower than real time.
var film_ms := -1.0

var _hitstop_until_ms := 0
## Sprites shuddering now: {sprite, strength, start, end} (milliseconds).
var _jolts: Array[Dictionary] = []
## The controller last used, or -1 while the player is on the keyboard.
var _pad := -1
var using_pad: bool:
	get: return _pad >= 0


## Milliseconds by the wall clock, or by the film's while one is being made.
func now() -> int:
	return int(film_ms) if film_ms >= 0.0 else Time.get_ticks_msec()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# Checked against the wall clock, since delta shrinks while frozen.
	if _hitstop_until_ms > 0 and now() >= _hitstop_until_ms:
		_hitstop_until_ms = 0
		Engine.time_scale = 1.0
	_run_jolts()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		_pad = -1


## Freeze the action for a moment so hits land with weight.
func hitstop(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_hitstop_until_ms = maxi(_hitstop_until_ms, now() + int(seconds * 1000.0))
	Engine.time_scale = 0.02


func is_frozen() -> bool:
	return _hitstop_until_ms > 0


## Make a fighter's sprite shudder sideways while the hit holds. seconds is the
## length of the freeze. The sprite needs the hit_flash shader.
func jolt(sprite: CanvasItem, strength: float, seconds: float) -> void:
	if sprite == null or strength <= 0.0 or not sprite.material is ShaderMaterial:
		return
	var now := now()
	for j in _jolts:
		if j.sprite == sprite:
			_jolts.erase(j)
			break
	_jolts.append({"sprite": sprite, "strength": strength, "start": now, "end": now + int((seconds + JOLT_TAIL) * 1000.0)})
	(sprite.material as ShaderMaterial).set_shader_parameter(&"jolt", strength)


func _run_jolts() -> void:
	var now := now()
	for i in range(_jolts.size() - 1, -1, -1):
		var j := _jolts[i]
		if not is_instance_valid(j.sprite) or not j.sprite.material is ShaderMaterial:
			_jolts.remove_at(i)
			continue
		var x := 0.0
		if now >= j.end:
			_jolts.remove_at(i)
		else:
			var left := float(j.end - now) / float(maxi(j.end - j.start, 1))
			var side := 1.0 if int((now - j.start) / (JOLT_STEP * 1000.0)) % 2 == 0 else -1.0
			x = roundf(j.strength * (0.35 + 0.65 * left)) * side
		(j.sprite.material as ShaderMaterial).set_shader_parameter(&"jolt", x)


## Knock the camera a few pixels along direction. It springs straight back.
func kick(direction: Vector2, strength: float) -> void:
	if not Settings.screen_shake:
		return
	for cam in get_tree().get_nodes_in_group("game_camera"):
		if cam.has_method("kick"):
			cam.kick(direction.normalized() * strength)


## Buzz the controller, if that's what the player is holding. 0 to 1.
func rumble(strength: float, duration: float) -> void:
	if _pad >= 0 and Settings.rumble:
		var s := clampf(strength, 0.0, 1.0)
		Input.start_joy_vibration(_pad, s, s * s, duration)


func shake(strength: float, duration: float = 0.15) -> void:
	if strength >= RUMBLE_FROM:
		rumble(strength / 4.5, duration + 0.03)
	if not Settings.screen_shake:
		return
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
