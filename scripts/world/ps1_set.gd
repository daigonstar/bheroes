class_name Ps1Set
extends Node3D
## Dresses an imported low-poly set (a .glb from tools/blender/) for the game.
## Materials by name:
##   lit           vertex colour, lit (PS1 look)
##   neon          vertex colour, unlit glow
##   tex_<name>    lit, tiling texture assets/textures/cinder_ward/<name>.png
##   cut_<name>    lit, fitted texture with clear pixels cut out (tile-set cards)
##   glow_<name>   unlit, fitted texture with clear pixels cut out (signs)
## A missing texture falls back to plain lit or neon. Empties named
## lamp_RRGGBB_<range>_<energy>_<n> become omni lights, listed in `lamps`.

const LIT_SHADER := preload("res://shaders/ps1_lit.gdshader")
const NEON_SHADER := preload("res://shaders/ps1_neon.gdshader")
## Textures every set can use. A set's own folder (own_textures) is looked in first.
const TEXTURE_DIR := "res://assets/textures/cinder_ward/"
## Tiling textures sit on the set's dark vertex colours; cards are drawn white.
const CARD_GAIN := 2.3
## Which surface wins where two lie in the same place (only when steady). Tiling
## textures count up from 0; painted details, cards and lights go on top of them.
const LAYER_LIT := 40.0
const LAYER_CARD := 44.0
const LAYER_NEON := 48.0

## This set's own texture folder. Anything missing there comes from Cinder Ward's.
@export_dir var own_textures := ""
## More folders to look in after that one, before Cinder Ward's.
@export var more_textures := PackedStringArray()
@export var snap_lines := 180.0
@export var light_energy_scale := 1.0
## No wobble and no sparkling textures, for a slow camera with time to look (StoryFilm).
@export var steady := false

## Every lamp made from a marker, so 2D layers can light the heroes to match.
var lamps: Array[OmniLight3D] = []

const BATCH_CHUNK_M := 24.0
const LIGHT_CULL_MIN_M := 42.0

var _lit := ShaderMaterial.new()
var _neon := ShaderMaterial.new()
var _textured := {}  # material name -> Material
var _last_cam_pos := Vector3(INF, INF, INF)


func _ready() -> void:
	_lit.shader = LIT_SHADER
	_neon.shader = NEON_SHADER
	_lit.set_shader_parameter(&"snap_lines", snap_lines)
	_neon.set_shader_parameter(&"snap_lines", snap_lines)
	_lit.set_shader_parameter(&"steady", steady)
	_neon.set_shader_parameter(&"steady", steady)
	_lit.set_shader_parameter(&"layer", LAYER_LIT)
	_neon.set_shader_parameter(&"layer", LAYER_NEON)
	_dress(self)
	_batch_static_meshes(self)
	set_process(lamps.size() > 12)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_3d()
	if cam == null:
		return
	var cam_pos := cam.global_position
	if cam_pos.distance_squared_to(_last_cam_pos) < 2.25:
		return
	_last_cam_pos = cam_pos
	var half_span := maxf(LIGHT_CULL_MIN_M, absf(cam_pos.z) * 2.8)
	for light in lamps:
		if not is_instance_valid(light):
			continue
		var lp := light.global_position
		var limit := half_span + light.omni_range
		light.visible = absf(lp.x - cam_pos.x) <= limit and absf(lp.y - cam_pos.y) <= limit


func _batch_static_meshes(parent: Node) -> void:
	var groups := {}
	var to_remove: Array[MeshInstance3D] = []
	for child in parent.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.get_child_count() > 0 or mi.mesh == null or mi.mesh.get_surface_count() != 1:
				_batch_static_meshes(child)
				continue
			var src_mat := mi.mesh.surface_get_material(0)
			if src_mat and src_mat.resource_name.begins_with("glow_screen_"):
				continue
			var mat := mi.get_surface_override_material(0)
			if mat == null:
				continue
			var center := mi.transform * mi.mesh.get_aabb().get_center()
			var chunk_x := int(floor(center.x / BATCH_CHUNK_M))
			var key := [mat.get_instance_id(), chunk_x]
			if not groups.has(key):
				groups[key] = {"mat": mat, "items": []}
			groups[key]["items"].append(mi)
		else:
			_batch_static_meshes(child)
	for entry: Dictionary in groups.values():
		var items: Array = entry["items"]
		if items.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in items:
			st.append_from(mi.mesh, 0, mi.transform)
			to_remove.append(mi)
		var combined := MeshInstance3D.new()
		combined.name = "Batch_%d" % items.size()
		combined.mesh = st.commit()
		combined.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		combined.set_surface_override_material(0, entry["mat"])
		parent.add_child(combined)
	for mi in to_remove:
		parent.remove_child(mi)
		mi.queue_free()


func _dress(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			_apply_materials(child)
		elif child is Node3D and String(child.name).begins_with("lamp_"):
			_make_lamp(child)
		_dress(child)


func _apply_materials(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := mi.mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		var name := mat.resource_name if mat else ""
		mi.set_surface_override_material(i, _material_for(name))


func _material_for(name: String) -> Material:
	# glTF import may suffix duplicate names (tex_brick.001), so strip that.
	var key := name.get_slice(".", 0)
	if key.begins_with("neon"):
		return _neon
	var mode := key.get_slice("_", 0)
	if not mode in ["tex", "cut", "glow"]:
		return _lit
	if _textured.has(key):
		return _textured[key]
	var file := key.trim_prefix(mode + "_") + ".png"
	var path := TEXTURE_DIR + file
	for folder: String in PackedStringArray([own_textures]) + more_textures:
		if folder != "" and ResourceLoader.exists(folder.path_join(file)):
			path = folder.path_join(file)
			break
	var result: Material = _neon if mode == "glow" else _lit
	if ResourceLoader.exists(path):
		var mat := ShaderMaterial.new()
		mat.shader = NEON_SHADER if mode == "glow" else LIT_SHADER
		mat.set_shader_parameter(&"snap_lines", snap_lines)
		mat.set_shader_parameter(&"steady", steady)
		mat.set_shader_parameter(&"layer", LAYER_CARD if mode != "tex" else minf(_textured.size(), LAYER_LIT - 1.0))
		mat.set_shader_parameter(&"use_texture", true)
		mat.set_shader_parameter(&"tex", load(path))
		if key.begins_with("tex_city_"):
			mat.set_shader_parameter(&"texture_uv_scale", 1.5)
		if mode == "cut":
			mat.set_shader_parameter(&"cutout", true)
			mat.set_shader_parameter(&"texture_gain", CARD_GAIN)
		elif mode == "glow":
			mat.set_shader_parameter(&"brightness", 1.25)
		result = mat
	_textured[key] = result
	return result


func _make_lamp(marker: Node3D) -> void:
	var parts := String(marker.name).split("_")
	if parts.size() < 4:
		return
	var light := OmniLight3D.new()
	light.light_color = Color.html(parts[1])
	# "3p6" means 3.6: Godot doesn't allow a "." in a node name.
	light.omni_range = parts[2].replace("p", ".").to_float()
	light.light_energy = parts[3].replace("p", ".").to_float() * light_energy_scale
	light.omni_attenuation = 1.2
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = maxf(28.0, light.omni_range * 3.0)
	light.distance_fade_length = 8.0
	marker.add_child(light)
	lamps.append(light)
