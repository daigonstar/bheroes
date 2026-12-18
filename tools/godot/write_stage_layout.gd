extends Node
## Writes a stage scene's layout.json without opening the editor (the editor
## does this itself on save when the Stage Tools plugin is on).
## Run:  godot --headless --path . res://tools/godot/write_stage_layout.tscn
##       (add  -- res://scenes/levels/<stage>.tscn  for a stage other than Cinder Ward)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://scenes/levels/cinder_ward.tscn"
	var root: Node = (load(scene_path) as PackedScene).instantiate()
	var path: String = root.get("layout_path")
	var err := StageLayout.write(StageLayout.collect(root, root.get("px_per_metre")), path)
	print("wrote " + path if err == OK else "error %d writing %s" % [err, path])
	root.free()
	get_tree().quit(0 if err == OK else 1)
