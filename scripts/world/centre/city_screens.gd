@tool
class_name CityScreens
extends Node
## Every big screen in the ward's 3D set, changed together. The wide screens
## are cards named glow_screen_<picture> in the Blender build; they are all the
## same size (176 x 100), so any of the pictures fits any of them. They take
## turns through ADVERTS until the story puts something else up.

const ADVERTS: Array[StringName] = [&"screen_voss", &"screen_soda", &"screen_cure", &"screen_fund"]
const FOLDER := "res://assets/textures/centre/"

## The Ps1Set holding the screens.
@export var set_path: NodePath
@export var seconds_each := 7.0

## What the screens are showing. Empty while the adverts run.
var showing: StringName = &""

var _materials: Array[ShaderMaterial] = []
var _own: Array[int] = []  # where in ADVERTS each one starts, so they never all match
var _clock := 0.0
var _turn := 0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for mesh_node: MeshInstance3D in get_node(set_path).find_children("*", "MeshInstance3D", true, false):
		for i in (mesh_node.mesh.get_surface_count() if mesh_node.mesh else 0):
			var source := mesh_node.mesh.surface_get_material(i)
			var picture := StringName(source.resource_name.get_slice(".", 0).trim_prefix("glow_")) if source else &""
			var mat := mesh_node.get_surface_override_material(i) as ShaderMaterial
			if ADVERTS.has(picture) and mat and not _materials.has(mat):
				_materials.append(mat)
				_own.append(ADVERTS.find(picture))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or showing != &"":
		return
	_clock += delta
	if _clock >= seconds_each:
		_clock = 0.0
		_turn += 1
		_adverts()


func count() -> int:
	return _materials.size()


## Put one picture on every screen, e.g. &"screen_truth".
func show_picture(picture: StringName) -> void:
	showing = picture
	for mat in _materials:
		mat.set_shader_parameter(&"tex", load(FOLDER + picture + ".png"))


func show_wanted() -> void:
	show_picture(&"screen_wanted")


func show_adverts() -> void:
	showing = &""
	_adverts()


func _adverts() -> void:
	for i in _materials.size():
		var picture := ADVERTS[(_own[i] + _turn) % ADVERTS.size()]
		_materials[i].set_shader_parameter(&"tex", load(FOLDER + picture + ".png"))
