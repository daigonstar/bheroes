class_name Minimap
extends Control
## The small map in the top right corner of the HUD: the part of the place the
## hero is in that's nearest to them. The HUD adds one; it only shows in a stage
## (the bunker has no WardAtlas). Settings.minimap turns it off.

const SIZE := Vector2(104, 58)
const ZOOM := 1.0 / 20.0
## Seconds between looking up what to mark.
const MARKS_EVERY := 0.4

var _atlas: WardAtlas
var _marks: Array[Dictionary] = []
var _hero_target: Dictionary = {}
var _wait := 0.0
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -SIZE.x - 6.0
	offset_right = -6.0
	offset_top = 6.0
	offset_bottom = 6.0 + SIZE.y
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false


func _process(delta: float) -> void:
	if not is_instance_valid(_atlas):
		_atlas = get_tree().get_first_node_in_group(WardAtlas.GROUP) as WardAtlas
	visible = _atlas != null and _atlas.here != null and Settings.minimap
	if not visible:
		return
	_time += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = MARKS_EVERY
		_marks = _atlas.marks()
		_hero_target = _atlas.hero_quest_target()
	queue_redraw()


func _draw() -> void:
	if _atlas == null or _atlas.here == null:
		return
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.03, 0.02, 0.07, 0.78))
	var place := _atlas.here
	var middle := _atlas.hero_at() + Vector2(0, -40)
	var offset := (SIZE / 2.0 - middle * ZOOM).round()
	var span := SIZE / ZOOM + WardPlace.CELL
	var around := Rect2(middle - place.at + place.rect.position - span / 2.0, span)
	MapArt.draw_place(self, place, ZOOM, offset, true, around)
	for m in _marks:
		if m.place == place:
			MapArt.draw_mark(self, m.kind, m.at * ZOOM + offset, m.color, _time)
	if not _hero_target.is_empty() and _hero_target.next_place == place:
		MapArt.draw_edge_arrow(self, Rect2(Vector2.ZERO, SIZE), _hero_target.map_pos * ZOOM + offset, _hero_target.accent, _time)
	MapArt.draw_hero(self, _atlas.hero_at() * ZOOM + offset, Party.lead.accent if Party.lead else Color.WHITE, _time)
	if not UiKit.nine(self, "ui_menu", "detail_panel", Rect2(Vector2.ZERO, SIZE), 6):
		draw_rect(Rect2(Vector2(0.5, 0.5), SIZE - Vector2.ONE), Color(0.95, 0.54, 0.24, 0.8), false, 1.0)
