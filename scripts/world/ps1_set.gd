class_name Ps1Set
extends Node3D
## Dresses an imported low-poly set (a .glb from tools/blender/) for the game:
## swaps its "lit" and "neon" materials for the PS1-style shaders, gives
## "tex_<name>" materials the tiling texture assets/textures/cinder_ward/<name>.png
## (plain lit if that file is missing), and turns
## empties named lamp_RRGGBB_<range>_<energy>_<n> into omni lights.

const LIT_SHADER := preload("res://shaders/ps1_lit.gdshader")
const NEON_SHADER := preload("res://shaders/ps1_neon.gdshader")
const TEXTURE_DIR := "res://assets/textures/cinder_ward/"

@export var snap_lines := 180.0
@export var light_energy_scale := 1.0

var _lit := ShaderMaterial.new()
var _neon := ShaderMaterial.new()
var _textured := {}  # material name -> ShaderMaterial


func _ready() -> void:
	_lit.shader = LIT_SHADER
	_neon.shader = NEON_SHADER
	_lit.set_shader_parameter(&"snap_lines", snap_lines)
	_neon.set_shader_parameter(&"snap_lines", snap_lines)
	_dress(self)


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
		var use: Material = _lit
		if name.begins_with("neon"):
			use = _neon
		elif name.begins_with("tex_"):
			use = _textured_material(name)
		mi.set_surface_override_material(i, use)


func _textured_material(name: String) -> Material:
	# glTF import may suffix duplicate names (tex_brick.001), so strip that.
	var key := name.get_slice(".", 0)
	if not _textured.has(key):
		var path := TEXTURE_DIR + key.trim_prefix("tex_") + ".png"
		if ResourceLoader.exists(path):
			var mat := ShaderMaterial.new()
			mat.shader = LIT_SHADER
			mat.set_shader_parameter(&"snap_lines", snap_lines)
			mat.set_shader_parameter(&"use_texture", true)
			mat.set_shader_parameter(&"tex", load(path))
			_textured[key] = mat
		else:
			_textured[key] = _lit
	return _textured[key]


func _make_lamp(marker: Node3D) -> void:
	var parts := String(marker.name).split("_")
	if parts.size() < 4:
		return
	var light := OmniLight3D.new()
	light.light_color = Color.html(parts[1])
	light.omni_range = parts[2].to_float()
	light.light_energy = parts[3].to_float() * light_energy_scale
	light.omni_attenuation = 1.2
	light.shadow_enabled = false
	marker.add_child(light)
