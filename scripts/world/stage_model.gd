class_name StageModel
extends Node3D
## A small textured 3D model put together in code, for things that belong to a node
## in the stage: valves, lanterns, conduits, locked doors. It stands in the stage's
## 3D set, follows its node, and hides and goes away with it.
##
##   func _ready() -> void:
##       StageModel.on(self, func(m: StageModel) -> void:
##           _model = m
##           m.block(Rect2(-3, -36, 6, 36), 0.0, 0.15, "metal"))
##
## Sizes across and up are in game pixels, as in _draw(). Depths are in metres, away
## from the player. A test room without a 3D set gets no model, so keep drawing the
## plain picture while _model is null.

const PX := 40.0
## Pixels of texture for a game pixel, the same as on the walls.
const GRAIN := 0.5
## The stage lights are set for painted textures that are darker than a plain colour.
const PAINT := 0.42
const LIT_SHADER := preload("res://shaders/ps1_lit.gdshader")
const TEXTURES := "res://assets/textures/cinder_ward/%s.png"

static var _materials := {}

var _near: Node2D


## Builds the model once the stage's 3D set is there.
static func on(near: Node2D, build: Callable) -> void:
	if Engine.is_editor_hint():
		return
	(func() -> void:
		if not is_instance_valid(near) or not near.is_inside_tree():
			return
		var set_3d := near.get_tree().get_first_node_in_group(&"set_3d")
		if set_3d == null:
			return
		var model := StageModel.new()
		model._near = near
		set_3d.add_child(model)
		near.tree_exiting.connect(model.queue_free)
		model._process(0.0)
		build.call(model)
		near.queue_redraw()).call_deferred()


func _process(_delta: float) -> void:
	if not is_instance_valid(_near):
		return
	visible = _near.is_visible_in_tree()
	position = Vector3(_near.global_position.x / PX, -_near.global_position.y / PX, 0.0)


## A box: rect is its front, near and far its depths. A name is a texture in Cinder
## Ward's folder, or pass a Texture2D. fit stretches the picture over the front.
func block(rect: Rect2, near: float, far: float, paint: Variant = "metal", tint := Color(0.4, 0.4, 0.44), fit := false, parent: Node3D = null) -> MeshInstance3D:
	var x0 := rect.position.x
	var x1 := rect.end.x
	var y0 := rect.position.y
	var y1 := rect.end.y
	var tex: Texture2D = paint if paint is Texture2D else load(TEXTURES % paint)
	var size := tex.get_size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u := func(at: float) -> float: return (at - x0) / (x1 - x0) * size.x if fit else at * GRAIN
	var v := func(at: float) -> float: return (at - y0) / (y1 - y0) * size.y if fit else at * GRAIN
	var deep := (far - near) * PX * GRAIN
	_face(st, [Vector3(x0, y0, near), Vector3(x1, y0, near), Vector3(x1, y1, near), Vector3(x0, y1, near)],
		[Vector2(u.call(x0), v.call(y0)), Vector2(u.call(x1), v.call(y0)), Vector2(u.call(x1), v.call(y1)), Vector2(u.call(x0), v.call(y1))], tint, Vector3(0, 0, 1))
	for side: Array in [[x0, Vector3(-1, 0, 0), 0.72], [x1, Vector3(1, 0, 0), 0.72]]:
		_face(st, [Vector3(side[0], y0, near), Vector3(side[0], y0, far), Vector3(side[0], y1, far), Vector3(side[0], y1, near)],
			[Vector2(0, v.call(y0)), Vector2(deep, v.call(y0)), Vector2(deep, v.call(y1)), Vector2(0, v.call(y1))], _dim(tint, side[2]), side[1])
	for side: Array in [[y0, Vector3(0, 1, 0), 1.15], [y1, Vector3(0, -1, 0), 0.5]]:
		_face(st, [Vector3(x0, side[0], near), Vector3(x1, side[0], near), Vector3(x1, side[0], far), Vector3(x0, side[0], far)],
			[Vector2(u.call(x0), 0), Vector2(u.call(x1), 0), Vector2(u.call(x1), deep), Vector2(u.call(x0), deep)], _dim(tint, side[2]), side[1])
	return _add(st, tex, parent)


## A round thing standing up, from its outline: [height in pixels, radius in pixels]
## from top to bottom. For lanterns, posts and pipes.
func turned(middle: Vector2, rings: Array, depth: float, paint: Variant = "metal", tint := Color(0.4, 0.4, 0.44), sides := 10, parent: Node3D = null) -> MeshInstance3D:
	var tex: Texture2D = paint if paint is Texture2D else load(TEXTURES % paint)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size() - 1:
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for k in sides:
			var pts: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for c: Array in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var turn: float = TAU * c[1] / sides
				var r: float = c[0][1]
				pts.append(Vector3(middle.x + cos(turn) * r, middle.y + c[0][0], depth + sin(turn) * r / PX))
				uvs.append(Vector2(c[1] * 4.0, c[0][0]) * GRAIN)
			var mid := TAU * (k + 0.5) / sides
			_face(st, pts, uvs, _dim(tint, 0.8 - 0.25 * sin(mid)), Vector3(cos(mid), 0.0, -sin(mid)))
	return _add(st, tex, parent)


## A hoop with spokes, facing the player. Turn it with .rotation.z.
func wheel(hub: Vector2, radius: float, thick: float, depth: float, paint: Variant = "metal", tint := Color(0.4, 0.4, 0.44), spokes := 4) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(hub.x / PX, -hub.y / PX, -depth)
	add_child(pivot)
	var bits := 12
	var long := TAU * (radius + thick * 0.5) / bits + 0.6
	for i in bits:
		var bit := block(Rect2(-long / 2.0, -radius - thick / 2.0, long, thick), -0.04, 0.05, paint, tint, false, pivot)
		bit.rotation.z = TAU * i / bits
	for i in spokes:
		var arm := block(Rect2(-thick * 0.35, -radius, thick * 0.7, radius), -0.02, 0.03, paint, tint, false, pivot)
		arm.rotation.z = TAU * i / spokes
	block(Rect2(-thick * 0.8, -thick * 0.8, thick * 1.6, thick * 1.6), -0.09, 0.05, paint, tint.lightened(0.25), false, pivot)
	return pivot


func _dim(c: Color, k: float) -> Color:
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))


## Corners in pixels (x right, y down) and metres deep, turned to look along out.
func _face(st: SurfaceTool, pts: Array, uvs: Array, col: Color, out: Vector3) -> void:
	var p: Array[Vector3] = []
	for q: Vector3 in pts:
		p.append(Vector3(q.x / PX, -q.y / PX, -q.z))
	# Godot's front faces go clockwise.
	var order := [0, 1, 2, 0, 2, 3]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(out) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		st.set_color(Color(col.r * PAINT, col.g * PAINT, col.b * PAINT))
		st.set_uv(uvs[i])
		st.set_normal(out)
		st.add_vertex(p[i])


func _add(st: SurfaceTool, tex: Texture2D, parent: Node3D) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = st.commit()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.material_override = _material(tex)
	(parent if parent else self).add_child(made)
	return made


static func _material(tex: Texture2D) -> ShaderMaterial:
	if not _materials.has(tex):
		var mat := ShaderMaterial.new()
		mat.shader = LIT_SHADER
		mat.set_shader_parameter(&"use_texture", true)
		mat.set_shader_parameter(&"tex", tex)
		_materials[tex] = mat
	return _materials[tex]
