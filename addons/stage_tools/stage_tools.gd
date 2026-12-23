@tool
extends EditorPlugin
## Stage Tools: makes level scenes easy to edit by hand in the 2D editor.
##  - Select a SolidBlock, StageBounds, StageArtZone or StageBossArena and
##    drag the orange handles to resize it. Moves snap to 4 px; hold Alt for 1 px. Ctrl+Z undoes.
##  - Saving a stage scene (one whose root has a layout_path) rewrites its
##    layout.json, so the Blender set builder always sees what you placed.
##  - Project > Tools > "Rebuild stage 3D set (Blender)" runs the Blender build
##    for the open stage and reimports the result.

const HANDLE_RADIUS := 6.0
const SNAP := 4.0
const BLENDER_SETTING := "stage_tools/blender_path"

var _target: Node2D
var _drag := -1
var _drag_from_rect: Rect2
var _drag_from_pos: Vector2
var _building := false


func _enter_tree() -> void:
	scene_saved.connect(_on_scene_saved)
	add_tool_menu_item("Write stage layout.json", _write_current_layout)
	add_tool_menu_item("Rebuild stage 3D set (Blender)", _rebuild_set)
	var es := EditorInterface.get_editor_settings()
	if not es.has_setting(BLENDER_SETTING):
		es.set_setting(BLENDER_SETTING, "blender")
	es.add_property_info({"name": BLENDER_SETTING, "type": TYPE_STRING, "hint": PROPERTY_HINT_GLOBAL_FILE})


func _exit_tree() -> void:
	scene_saved.disconnect(_on_scene_saved)
	remove_tool_menu_item("Write stage layout.json")
	remove_tool_menu_item("Rebuild stage 3D set (Blender)")


# ------------------------------------------------------------------ handles

func _handles(object: Object) -> bool:
	return object is SolidBlock or object is StageBounds or object is StageArtZone or object is StageBossArena \
		or object is SideArea or object is QuestFight


func _edit(object: Object) -> void:
	_target = object as Node2D
	_drag = -1
	update_overlays()


func _make_visible(visible: bool) -> void:
	if not visible:
		_target = null
		_drag = -1
	update_overlays()


func _xform() -> Transform2D:
	return _target.get_viewport_transform() * _target.get_global_transform()


func _rect() -> Rect2:
	return Rect2(Vector2.ZERO, _target.size)


## Handle points in the node's own coordinates. Art zones only resize sideways.
func _handle_points() -> Array[Vector2]:
	var r := _rect()
	var mid := r.get_center()
	if _sideways():
		return [Vector2(r.position.x, mid.y), Vector2(r.end.x, mid.y)]
	return [r.position, Vector2(mid.x, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, mid.y), r.end, Vector2(mid.x, r.end.y),
		Vector2(r.position.x, r.end.y), Vector2(r.position.x, mid.y)]


## Art zones and boss arenas only resize sideways.
func _sideways() -> bool:
	return _target is StageArtZone or _target is StageBossArena


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return
	var xf := _xform()
	var corners := PackedVector2Array()
	var r := _rect()
	for p in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]:
		corners.append(xf * p)
	overlay.draw_polyline(corners, Color(1, 0.6, 0.2, 0.9), 1.0)
	for i in _handle_points().size():
		var p := xf * _handle_points()[i]
		overlay.draw_circle(p, HANDLE_RADIUS, Color(0.1, 0.05, 0.0))
		overlay.draw_circle(p, HANDLE_RADIUS - 2.0, Color(1, 0.6, 0.2) if i != _drag else Color.WHITE)
	var font := overlay.get_theme_default_font()
	var info := "%d x %d  at (%d, %d)" % [r.size.x, r.size.y, _target.global_position.x, _target.global_position.y]
	if _sideways():
		info = "width %d  from x %d" % [r.size.x, _target.global_position.x]
	overlay.draw_string_outline(font, xf * r.position + Vector2(0, -8), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
	overlay.draw_string(font, xf * r.position + Vector2(0, -8), info, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if not is_instance_valid(_target) or not _target.is_inside_tree():
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var xf := _xform()
			var points := _handle_points()
			for i in points.size():
				if (xf * points[i]).distance_to(event.position) <= HANDLE_RADIUS + 2.0:
					_drag = i
					_drag_from_rect = Rect2(_target.global_position, _target.size)
					_drag_from_pos = _target.global_position
					update_overlays()
					return true
		elif _drag >= 0:
			_commit_drag()
			return true
	elif event is InputEventMouseMotion and _drag >= 0:
		_drag_to(event.position, event.alt_pressed)
		return true
	return false


## Moves the dragged edges to the mouse, in world pixels, snapped.
func _drag_to(mouse: Vector2, fine: bool) -> void:
	var to_world := _target.get_viewport_transform().affine_inverse()
	var p := to_world * mouse
	var step := 1.0 if fine else SNAP
	p = p.snapped(Vector2(step, step))
	var r := _drag_from_rect
	var left := r.position.x
	var right := r.end.x
	var top := r.position.y
	var bottom := r.end.y
	var hx: float
	var hy: float
	if _sideways():
		hx = -1.0 if _drag == 0 else 1.0
		hy = 0.0
	else:
		# Handles go clockwise from the top-left corner.
		hx = [-1.0, 0.0, 1.0, 1.0, 1.0, 0.0, -1.0, -1.0][_drag]
		hy = [-1.0, -1.0, -1.0, 0.0, 1.0, 1.0, 1.0, 0.0][_drag]
	if hx < 0: left = minf(p.x, right - step)
	if hx > 0: right = maxf(p.x, left + step)
	if hy < 0: top = minf(p.y, bottom - step)
	if hy > 0: bottom = maxf(p.y, top + step)
	var pos := Vector2(left, _target.global_position.y if _sideways() else top)
	_target.global_position = pos
	_target.size = Vector2(right - left, bottom - top) if not _sideways() else Vector2(right - left, 16)
	update_overlays()


func _commit_drag() -> void:
	var new_pos := _target.position
	var new_size: Vector2 = _target.size
	# Put the old values back so undo/redo records the change from them.
	_target.global_position = _drag_from_pos
	_target.size = _drag_from_rect.size
	var old_pos := _target.position
	var old_size: Vector2 = _target.size
	var ur := get_undo_redo()
	ur.create_action("Resize %s" % _target.name)
	ur.add_do_property(_target, &"position", new_pos)
	ur.add_do_property(_target, &"size", new_size)
	ur.add_undo_property(_target, &"position", old_pos)
	ur.add_undo_property(_target, &"size", old_size)
	ur.commit_action()
	_drag = -1
	update_overlays()


# ------------------------------------------------------------------ layout.json

func _layout_path_for(root: Node) -> String:
	if root == null or not "layout_path" in root:
		return ""
	return String(root.get("layout_path"))


func _on_scene_saved(path: String) -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root and root.scene_file_path == path:
		_write_layout(root)


func _write_current_layout() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if _layout_path_for(root) == "":
		push_warning("Stage Tools: the open scene isn't a stage (its root has no layout_path).")
		return
	_write_layout(root)


func _write_layout(root: Node) -> void:
	var path := _layout_path_for(root)
	if path == "":
		return
	var ppm: float = root.get("px_per_metre") if "px_per_metre" in root else 40.0
	var err := StageLayout.write(StageLayout.collect(root, ppm), path)
	if err != OK:
		push_error("Stage Tools: couldn't write %s (error %d)" % [path, err])
	else:
		print("Stage Tools: wrote ", path)


# ------------------------------------------------------------------ Blender

func _rebuild_set() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null or not "blender_script" in root or String(root.get("blender_script")) == "":
		push_warning("Stage Tools: the open scene has no blender_script to build its 3D set.")
		return
	if _building:
		push_warning("Stage Tools: a Blender build is already running.")
		return
	_write_layout(root)
	var blender := String(EditorInterface.get_editor_settings().get_setting(BLENDER_SETTING))
	var script := ProjectSettings.globalize_path(String(root.get("blender_script")))
	print("Stage Tools: building the 3D set with ", blender, " (this takes a minute)...")
	_building = true
	var thread := Thread.new()
	thread.start(func() -> void:
		var output := []
		var code := OS.execute(blender, ["--background", "--python", script], output, true)
		_build_done.call_deferred(code, "\n".join(output), thread))


func _build_done(code: int, output: String, thread: Thread) -> void:
	thread.wait_to_finish()
	_building = false
	if code != 0:
		push_error("Stage Tools: Blender build failed (exit %d). Set the Blender path in Editor Settings > %s.\n%s" % [code, BLENDER_SETTING, output.right(2000)])
		return
	print(output.right(600))
	print("Stage Tools: 3D set rebuilt; reimporting.")
	EditorInterface.get_resource_filesystem().scan()
