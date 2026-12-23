class_name Astrella
extends CrewCameo
## Astrella, in the few minutes she lets anyone see her. She doesn't fall like
## the others: she comes down slowly and stops just above the floor.

const SHEET := "res://assets/heroes/astrella/anims.json"
const RIM := Color(0.86, 0.74, 1.0)

var _t := 0.0
var _floor := 0.0


static func descend(parent: Node, at: Vector2, p_facing := -1, height := 250.0) -> Astrella:
	var a := Astrella.new()
	var loaded := SpriteSheet.load_sheet(SHEET)
	if loaded:
		loaded.apply_to(a.sprite)
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	mat.set_shader_parameter(&"rim_color", RIM)
	a.sprite.material = mat
	a.add_child(a.sprite)
	a.position = at + Vector2(0, -height)
	a._floor = at.y - 4.0
	a.facing = p_facing
	a.z_index = 6
	parent.add_child(a)
	a.play(&"idle")
	return a


func has_landed() -> bool:
	return position.y >= _floor - 1.0


func _physics_process(delta: float) -> void:
	_t += delta
	position.y = move_toward(position.y, _floor, 95.0 * delta)
	sprite.position.y = sin(_t * 2.0) * 2.0
	queue_redraw()


## Gone, the way she came: starlight.
func vanish() -> void:
	set_physics_process(false)
	Sfx.play(&"heal")
	for i in 3:
		GameFeel.spark(get_parent(), global_position + Vector2(0, -20 - i * 22), AstralSight.GOLD if i % 2 else AstralSight.STAR, 18)
	var t := create_tween().set_parallel()
	t.tween_property(self, ^"modulate:a", 0.0, 0.7)
	t.tween_property(self, ^"position:y", position.y - 40.0, 0.7)
	t.chain().tween_callback(queue_free)


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.2))
	draw_arc(Vector2.ZERO, 24.0 + 3.0 * sin(_t * 2.0), 0.0, TAU, 32, Color(AstralSight.STAR, 0.6), 2.0)
	draw_set_transform(Vector2.ZERO)
	for i in 5:
		var a := _t * 0.7 + i * TAU / 5.0
		AstralSight.draw_star(self, Vector2(cos(a) * 40.0, -42.0 + sin(a) * 34.0), 3.0 + sin(_t * 4.0 + i), 0.8)
