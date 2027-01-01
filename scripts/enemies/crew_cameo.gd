class_name CrewCameo
extends Node2D
## A crew member who turns up in a scene without being played: Kuro and Volt
## at the Ward-7 relay. It drops in, strikes a pose and stays. Used for whoever
## isn't one of the two heroes out on the mission.

const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")

var sprite := AnimatedSprite2D.new()
## Who this is: the anims.json it was made from.
var sheet := ""
## Goes home as soon as this has happened: for a scene that puts everybody on
## stage itself, or there would be two of them.
var until: StringName = &""
var facing := 1:
	set(v):
		facing = v
		sprite.scale.x = v
var _fall_to := INF
var _speed := 0.0


## p_sheet: an anims.json. The actor falls from 220 px above `at` and lands there.
static func drop_in(parent: Node, p_sheet: String, at: Vector2, p_facing := 1, rim := Color.WHITE) -> CrewCameo:
	var c := CrewCameo.new()
	c.sheet = p_sheet
	var loaded := SpriteSheet.load_sheet(p_sheet)
	if loaded:
		loaded.apply_to(c.sprite)
	# A coloured edge light, so dark clothes stand out from a dark roof.
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	mat.set_shader_parameter(&"rim_color", rim)
	c.sprite.material = mat
	c.add_child(c.sprite)
	c.position = at + Vector2(0, -220)
	c.facing = p_facing
	c._fall_to = at.y
	c.z_index = 3
	parent.add_child(c)
	c.play(&"fall")
	return c


func play(anim: StringName) -> void:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)


func has_landed() -> bool:
	return position.y >= _fall_to


func _process(_delta: float) -> void:
	if until != &"" and Party.has_mark(until):
		queue_free()


func _physics_process(delta: float) -> void:
	if has_landed():
		return
	_speed = minf(_speed + 1400.0 * delta, 700.0)
	position.y = minf(position.y + _speed * delta, _fall_to)
	if has_landed():
		play(&"idle")
		GameFeel.shake(1.5, 0.15)
		Sfx.play_at(&"land_hard", global_position)


## Back up and out of the picture.
func leave() -> void:
	play(&"rise")
	set_physics_process(false)
	var t := create_tween().set_parallel()
	t.tween_property(self, ^"position", position + Vector2(-facing * 90.0, -230.0), 0.4).set_ease(Tween.EASE_OUT)
	t.tween_property(self, ^"modulate:a", 0.0, 0.4).set_delay(0.1)
	t.chain().tween_callback(queue_free)
