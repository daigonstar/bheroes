@tool
extends VBoxContainer
## 2D Stage Palette dock: one-click buttons to drop ready-made platforms,
## dialogue spots, quest givers, pickups, checkpoints, doors and enemies into
## the open scene with full Undo/Redo support.

const COLOR_MUTED := Color(0.68, 0.68, 0.74)

var undo_redo: EditorUndoRedoManager
var _status_lbl: Label


func _init() -> void:
	name = "Stage Palette"
	custom_minimum_size = Vector2(180, 0)
	add_theme_constant_override(&"separation", 4)
	_build_ui()


func _build_ui() -> void:
	var title := Label.new()
	title.text = "Add to Open Scene"
	add_child(title)

	var hint := Label.new()
	hint.text = "Drops under the selected node (or scene root)."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 4)
	scroll.add_child(list)

	var last_group := ""
	for item: Dictionary in StudioData.PALETTE_ITEMS:
		var grp: String = item.group
		if grp != last_group:
			last_group = grp
			var glbl := Label.new()
			glbl.text = grp
			glbl.add_theme_color_override(&"font_color", COLOR_MUTED)
			list.add_child(glbl)
		var btn := Button.new()
		btn.text = "+ " + String(item.label)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_spawn_item.bind(StringName(item.id), String(item.label)))
		list.add_child(btn)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_color_override(&"font_color", COLOR_MUTED)
	add_child(_status_lbl)


func _spawn_item(item_id: StringName, label: String) -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		_status_lbl.text = "Open a 2D scene first."
		return
	var parent: Node = root
	var selected := EditorInterface.get_selection().get_selected_nodes()
	if not selected.is_empty() and selected[0] is Node2D:
		parent = selected[0]

	var pos := Vector2.ZERO
	if parent is Node2D and parent != root:
		pos = Vector2(40, 0)

	var node := StudioData.make_palette_node(item_id, pos)
	if node == null:
		_status_lbl.text = "Could not create %s." % label
		return

	if undo_redo:
		undo_redo.create_action("Add %s" % label)
		undo_redo.add_do_method(parent, &"add_child", node, true)
		undo_redo.add_do_property(node, &"owner", root)
		undo_redo.add_do_reference(node)
		undo_redo.add_undo_method(parent, &"remove_child", node)
		undo_redo.commit_action()
	else:
		parent.add_child(node, true)
		node.owner = root

	EditorInterface.get_selection().clear()
	EditorInterface.get_selection().add_node(node)
	_status_lbl.text = "Added %s." % node.name
