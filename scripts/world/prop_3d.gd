class_name Prop3D
extends Sprite2D
## Shows one low-poly 3D prop between the 2D layers. It is drawn once into
## its own small see-through viewport at the game's pixel size, then used as a
## normal sprite. position is the middle of the prop's footprint.

@export var model: PackedScene
@export var size_px := Vector2i(220, 130)
@export var centre_x := 0.0
@export var px_per_metre := 40.0
@export var light_colour := Color(0.8, 0.82, 1.0)


func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = size_px
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.52, 0.7)
	env.ambient_light_energy = 1.4
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = light_colour
	sun.light_energy = 1.6
	sun.rotation_degrees = Vector3(-50, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size_px.y / px_per_metre
	cam.position = Vector3(centre_x, cam.size / 2.0, 20)
	vp.add_child(cam)
	var dress := Ps1Set.new()
	dress.snap_lines = 720.0
	dress.add_child(model.instantiate())
	vp.add_child(dress)
	texture = vp.get_texture()
	offset = Vector2(0, -size_px.y / 2.0)
