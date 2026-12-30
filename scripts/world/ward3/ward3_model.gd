class_name Ward3Model
## Puts one of Ward-3's small 3D models (assets/3d/ward3/kit) into the stage's 3D
## set, for things that move or change while you play. The caller moves it:
##   _model = Ward3Model.add(self, "pylon")
##   Ward3Model.move(_model, global_position)

const KIT := "res://assets/3d/ward3/kit/%s.glb"
const PX_PER_M := 40.0


## Null when this scene has no 3D set (a test room), so the caller can draw something plain.
static func add(near: Node, model: String, texture_dir := "res://assets/textures/ward3") -> Ps1Set:
	var set_3d := near.get_tree().get_first_node_in_group(&"set_3d")
	if set_3d == null or not ResourceLoader.exists(KIT % model):
		return null
	var dressed := Ps1Set.new()
	dressed.own_textures = texture_dir
	dressed.more_textures = PackedStringArray(["res://assets/textures/centre"])
	dressed.add_child((load(KIT % model) as PackedScene).instantiate())
	set_3d.add_child(dressed)
	near.tree_exiting.connect(dressed.queue_free)
	return dressed


static func move(model: Node3D, at: Vector2) -> void:
	model.position = Vector3(at.x / PX_PER_M, -at.y / PX_PER_M, 0.0)
