class_name WorldMap
extends Control
## The city map, opened from the map table in the hub. It shows every ward in
## data/wards/ on a small 3D model of the city. A ward with a mission can be
## picked once the story has reached it (Party.ward_open); a cleared one turns
## gold, its relay is ours, and it stays open to go back to. Wards further on, or
## not in the game yet, show as "No signal", without their name.
## Direction keys / stick to move, A or Enter to go, B or Esc to leave. Before
## leaving, the player picks who goes (CrewPicker), if there's a choice.

signal closed
## The ward, and who goes there, the main hero first.
signal ward_chosen(ward: WardData, heroes: Array[StringName])

enum State { DARK, OPEN, OURS }

const WARDS_DIR := "res://data/wards"
const MODEL := "res://assets/3d/hub/city_map.glb"
const SHADER := preload("res://scripts/ui/city_map.gdshader")
const ART := "res://assets/ui/map/"
const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")

const TINTS := {State.DARK: Color(0.34, 0.42, 0.72), State.OPEN: Color(1.0, 0.26, 0.2), State.OURS: Color(1.0, 0.66, 0.22)}
const STATE_NAMES := {State.DARK: "No signal", State.OPEN: "Syndicate relay", State.OURS: "Beacon relay"}
const AMBER := Color(1, 0.78, 0.45)
const PAPER := Color(0.93, 0.9, 0.98)
const DIM := Color(0.6, 0.56, 0.7)
const INFO := Rect2(16, 276, 608, 70)
const ENTRY := Rect2(180, 108, 280, 132)
const PICTURE := Vector2(96, 54)
## The bunker is under this ward.
const HOME: StringName = &"cinder_ward"
## How high above the ground a ward's marker floats.
const MARKER_LIFT := 0.35

var is_open := false
var entry_open := false
var start_halfway := false
var wards: Array[WardData] = []
var selected: WardData
var picker := CrewPicker.new()

var _missions := {}
var _view: SubViewport
var _camera: Camera3D
var _pivot: Node3D
var _materials := {}
var _notice := ""
var _time := 0.0
var _wait := 0.0
var _art := {}
var _entry_heroes: Array[StringName] = []
var _entry_from_picker := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_child(picker)
	picker.picked.connect(_on_crew_picked)
	picker.cancelled.connect(func() -> void: _wait = 0.1)  # or the same press would close the map
	for file in ResourceLoader.list_directory(WARDS_DIR):
		var w := load(WARDS_DIR.path_join(file)) as WardData
		if w:
			wards.append(w)


func open() -> void:
	if _view == null:
		_build()
	_missions.clear()
	for m in MissionData.all():
		_missions[m.id] = m
	for w in wards:
		_paint(w)
	selected = _first_choice()
	_notice = ""
	entry_open = false
	start_halfway = false
	_wait = 0.15
	is_open = true
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().paused = true
	Sfx.play(&"menu_open")
	queue_redraw()


## Unpauses a moment later, so the button that closed this isn't also a jump.
func close() -> void:
	if not is_open:
		return
	hide_now()
	Sfx.play(&"menu_close")
	await get_tree().create_timer(0.1).timeout
	if not is_open:
		get_tree().paused = false
		closed.emit()


## Gone at once, for when the hub is leaving for a stage.
func hide_now() -> void:
	picker.close()
	entry_open = false
	is_open = false
	visible = false
	if _view:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func mission_of(w: WardData) -> MissionData:
	return _missions.get(w.mission)


func state_of(w: WardData) -> State:
	if mission_of(w) == null or not Party.ward_open(w.mission):
		return State.DARK
	return State.OURS if Party.cleared_missions.has(w.mission) else State.OPEN


func ward(id: StringName) -> WardData:
	for w in wards:
		if w.id == id:
			return w
	return null


## Start on the next mission still to do, or on home.
func _first_choice() -> WardData:
	var best: WardData = null
	for w in wards:
		if state_of(w) == State.OPEN and (best == null or mission_of(w).order < mission_of(best).order):
			best = w
	return best if best else ward(HOME)


func _process(delta: float) -> void:
	if not is_open:
		return
	_time += delta
	_wait -= delta
	_pivot.rotation.y = sin(_time * 0.25) * 0.05
	queue_redraw()
	if _wait > 0.0 or picker.is_open:
		return
	if entry_open:
		_process_entry()
		return
	if Input.is_action_just_pressed(&"ui_cancel"):
		close()
	elif Input.is_action_just_pressed(&"ui_accept"):
		accept()
	else:
		for d: Array in [[&"ui_left", Vector2.LEFT], [&"ui_right", Vector2.RIGHT], [&"ui_up", Vector2.UP], [&"ui_down", Vector2.DOWN]]:
			if Input.is_action_just_pressed(d[0]):
				move(d[1])
				break


func accept() -> void:
	if selected == null or state_of(selected) == State.DARK:
		Sfx.play(&"ui_back")
		var next := _first_choice()
		_notice = "Nothing coming through from there yet."
		if next and state_of(next) == State.OPEN:
			_notice = "Nothing from there yet. %s comes first." % next.title
		return
	Sfx.play(&"ui_accept")
	var mission := mission_of(selected)
	if CrewPicker.needed(mission):
		picker.open(mission, selected.title)
	elif state_of(selected) == State.OURS:
		_open_entry(Party.pair_for(mission.id), false)
	else:
		start_halfway = false
		ward_chosen.emit(selected, Party.pair_for(mission.id))


func _on_crew_picked(heroes: Array[StringName]) -> void:
	if state_of(selected) == State.OURS:
		_open_entry(heroes, true)
	else:
		start_halfway = false
		ward_chosen.emit(selected, heroes)


func _open_entry(heroes: Array[StringName], from_picker: bool) -> void:
	_entry_heroes = heroes.duplicate()
	_entry_from_picker = from_picker
	start_halfway = false
	entry_open = true
	_wait = 0.1
	Sfx.play(&"menu_open")


func _process_entry() -> void:
	if Input.is_action_just_pressed(&"ui_cancel"):
		entry_open = false
		_wait = 0.1
		Sfx.play(&"ui_back")
		if _entry_from_picker:
			picker.open(mission_of(selected), selected.title)
	elif Input.is_action_just_pressed(&"ui_accept"):
		confirm_entry()
	elif Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"ui_down") \
			or Input.is_action_just_pressed(&"move_up") or Input.is_action_just_pressed(&"move_down"):
		start_halfway = not start_halfway
		Sfx.play(&"ui_move")


func confirm_entry() -> void:
	if not entry_open:
		return
	entry_open = false
	Sfx.play(&"ui_accept")
	ward_chosen.emit(selected, _entry_heroes.duplicate())


## Goes to the closest ward in that direction, as seen on screen.
func move(dir: Vector2) -> void:
	var from := screen_spot(selected)
	var best: WardData = null
	var best_score := INF
	for w in wards:
		var to := screen_spot(w) - from
		var along := to.dot(dir)
		var across := absf(to.dot(dir.orthogonal()))
		if w == selected or along < 6.0 or across > along * 2.0:
			continue
		var score := along + across * 1.6
		if score < best_score:
			best_score = score
			best = w
	if best:
		selected = best
		_notice = ""
		Sfx.play(&"ui_move")


## Where a ward's marker is on the 640 x 360 screen.
func screen_spot(w: WardData) -> Vector2:
	return _camera.unproject_position(_pivot.to_global(w.spot() + Vector3(0, MARKER_LIFT, 0)))


# ------------------------------------------------------------------ the model

func _build() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(640, 360)
	_view.own_world_3d = true
	_view.transparent_bg = true
	add_child(_view)
	_pivot = Node3D.new()
	_view.add_child(_pivot)
	var model := (load(MODEL) as PackedScene).instantiate()
	_pivot.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		mesh.material_override = mat
		_materials[StringName(mesh.name)] = mat
	_look(&"ground", Color(0.3, 0.25, 0.52), 0.7, 0.26, 0.0)
	_look(&"sea", Color(0.2, 0.55, 0.7), 0.6, 0.24, 0.0)
	_look(&"filler", Color(0.32, 0.28, 0.55), 0.34, 0.3, 0.12)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 16.0
	_view.add_child(_camera)
	_camera.look_at_from_position(Vector3(-4.0, 12.3, 22.0), Vector3(0.3, -1.45, 0.3))


func _paint(w: WardData) -> void:
	var state := state_of(w)
	if state == State.DARK:
		_look(w.id, TINTS[state], 0.85, 0.32, 0.0)
	else:
		_look(w.id, TINTS[state], 1.0, 0.24, 0.65)


func _look(id: StringName, tint: Color, edge: float, fill: float, windows: float) -> void:
	var mat: ShaderMaterial = _materials.get(id)
	if mat:
		mat.set_shader_parameter(&"tint", tint)
		mat.set_shader_parameter(&"edge", edge)
		mat.set_shader_parameter(&"fill", fill)
		mat.set_shader_parameter(&"windows", windows)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.028, 0.02, 0.055))
	draw_texture(_view.get_texture(), Vector2.ZERO)
	_draw_links()
	for w in wards:
		if w != selected:
			_draw_marker(w)
	if selected:
		_draw_marker(selected)
	_say(Vector2(18, 28), "NEO-KUROKAWA", AMBER, 22, DISPLAY_FONT)
	var ours := 0
	for w in wards:
		ours += int(state_of(w) == State.OURS)
	_say(Vector2(19, 42), "Relays taken  %d / %d" % [ours, wards.size()], DIM)
	if Settings.all_wards_open:
		_say(Vector2(19, 54), "Testing: every ward is open", AMBER)
	_draw_info()
	if entry_open:
		_draw_entry()


func _draw_links() -> void:
	for w in wards:
		for id in w.links:
			var other := ward(id)
			if other == null:
				continue
			var lit := state_of(w) != State.DARK and state_of(other) != State.DARK
			draw_dashed_line(screen_spot(w).round(), screen_spot(other).round(),
				Color(AMBER, 0.75) if lit else Color(0.55, 0.55, 0.85, 0.28), 1.0, 4.0 if lit else 3.0)


func _draw_marker(w: WardData) -> void:
	var at := screen_spot(w).round()
	var state := state_of(w)
	var c: Color = TINTS[state]
	var picked := w == selected
	var art := _piece(["marker_dark", "marker_open", "marker_ours"][state])
	if art:
		draw_texture(art, at - (art.get_size() / 2.0).floor())
	else:
		var r := 3.0 if state == State.DARK else 5.0
		if state == State.OPEN:
			r += absf(sin(_time * 3.0)) * 1.5
		draw_colored_polygon(_diamond(at, r + 2.0), Color(0.03, 0.02, 0.06))
		draw_colored_polygon(_diamond(at, r), c.lightened(0.25) if state != State.DARK else Color(0.45, 0.48, 0.7))
	if state == State.OURS:
		var hq := Party.ward_hero_quest(w.mission)
		if hq:
			var hero := Party.get_hero(hq.hero)
			var accent := hero.accent if hero else AMBER
			var pulse := 2.4 + absf(sin(_time * 2.5)) * 0.8
			draw_circle(at + Vector2(9, -7), pulse + 1.0, Color(0.03, 0.02, 0.06, 0.9))
			draw_circle(at + Vector2(9, -7), pulse, accent.lightened(0.2))
	if picked:
		var cursor := _piece("cursor")
		var reach := 11.0 + sin(_time * 5.0)
		if cursor:
			draw_texture(cursor, at - (cursor.get_size() / 2.0).floor())
		else:
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := at + s * reach
				draw_line(corner, corner - Vector2(s.x * 5.0, 0), PAPER, 1.0)
				draw_line(corner, corner - Vector2(0, s.y * 5.0), PAPER, 1.0)
	if state != State.DARK or picked:
		_say(at + Vector2(-60, -16), name_of(w), PAPER if picked else c.lightened(0.45), 8, null, HORIZONTAL_ALIGNMENT_CENTER, 120)
	if w.id == HOME:
		var home := _piece("marker_home")
		if home:
			draw_texture(home, at + Vector2(-floorf(home.get_width() / 2.0), 15))
		_say(at + Vector2(-60, 38 if home else 26), "YOU ARE HERE", AMBER, 8, null, HORIZONTAL_ALIGNMENT_CENTER, 120)


func name_of(w: WardData) -> String:
	return w.title if state_of(w) != State.DARK else "???"


func _draw_info() -> void:
	if not UiKit.nine(self, "ui_menu", "menu_frame", INFO.grow(6), 16):
		draw_rect(INFO, Color(0.045, 0.035, 0.075, 0.95))
		draw_rect(INFO, Color(0.36, 0.27, 0.3), false, 1.0)
		draw_rect(Rect2(INFO.position, Vector2(INFO.size.x, 2)), AMBER)
	if selected == null:
		return
	var state := state_of(selected)
	var c: Color = (TINTS[state] as Color).lightened(0.3)
	var frame := Rect2(INFO.position + Vector2(8, 12), PICTURE)
	var picture := _piece("ward_" + String(selected.id)) if state != State.DARK else null
	draw_rect(frame, Color(0.02, 0.015, 0.04))
	if picture:
		draw_texture_rect(picture, frame, false)
	else:
		for i in 9:  # an empty screen, faintly rolling
			var y := fposmod(i * 6.0 + _time * 4.0, PICTURE.y - 1.0)
			draw_rect(Rect2(frame.position + Vector2(0, floorf(y)), Vector2(PICTURE.x, 1)), Color(c, 0.12))
	draw_rect(frame, Color(c, 0.6), false, 1.0)
	var x := frame.end.x + 12.0
	var text_w := INFO.end.x - x - 12.0
	var top := INFO.position.y
	_say(Vector2(x, top + 23), name_of(selected), PAPER, 16, DISPLAY_FONT)
	_say(Vector2(INFO.position.x, top + 20), "%s   %s" % [WardData.LAYER_NAMES[selected.layer], STATE_NAMES[state]], c, 8, null,
		HORIZONTAL_ALIGNMENT_RIGHT, INFO.size.x - 12)
	var m := mission_of(selected)
	if m and state != State.DARK:
		var hq := Party.ward_hero_quest(selected.mission) if state == State.OURS else null
		var subtitle := m.title
		var body := m.briefing
		if hq:
			var hero := Party.get_hero(hq.hero)
			subtitle = "%s  ·  %s" % [m.title, hero.display_name if hero else String(hq.hero)]
			if hq.map_note != "":
				body = hq.map_note
		_say(Vector2(x, top + 34), Party.with_names(subtitle), AMBER, 8, null, HORIZONTAL_ALIGNMENT_LEFT, text_w)
		draw_multiline_string(get_theme_default_font(), Vector2(x, top + 45), Party.with_names(body), HORIZONTAL_ALIGNMENT_LEFT, text_w, 8, 2, PAPER)
	else:
		_say(Vector2(x, top + 36), "The line is dead. Take more relays to reach it.", DIM, 8, null, HORIZONTAL_ALIGNMENT_LEFT, text_w)
	var go: String = ["", "A / ENTER go   ", "A / ENTER go back   "][state]
	var hint := go + "B / ESC leave"
	var hint_w := get_theme_default_font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_say(Vector2(x, top + 67), _notice, AMBER, 8, null, HORIZONTAL_ALIGNMENT_LEFT, maxf(text_w - hint_w - 10.0, 40.0))
	_say(Vector2(INFO.position.x, top + 67), hint, DIM, 8, null, HORIZONTAL_ALIGNMENT_RIGHT, INFO.size.x - 12)


func _draw_entry() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.04, 0.72))
	if not UiKit.nine(self, "ui_menu", "menu_frame", ENTRY.grow(6), 16):
		draw_rect(ENTRY, Color(0.045, 0.035, 0.075, 0.97))
		draw_rect(ENTRY, Color(0.36, 0.27, 0.3), false, 1.0)
		draw_rect(Rect2(ENTRY.position, Vector2(ENTRY.size.x, 2)), AMBER)
	var x := ENTRY.position.x + 14.0
	var w := ENTRY.size.x - 28.0
	_say(Vector2(x, ENTRY.position.y + 24), "WHERE TO START?", AMBER, 16, DISPLAY_FONT)
	_say(Vector2(x, ENTRY.position.y + 38), selected.title if selected else "", DIM, 8)
	var m := mission_of(selected) if selected else null
	var mid_note := m.midpoint_name if m and m.midpoint_name != "" else "Midpoint checkpoint"
	var options := [
		["At the start", "From the beginning of the ward"],
		["Halfway in", mid_note],
	]
	for i in options.size():
		var chosen := (i == 1) == start_halfway
		var row := Rect2(x - 4.0, ENTRY.position.y + 48.0 + i * 30.0, w + 8.0, 26.0)
		if not UiKit.nine(self, "ui_menu", "row_highlight" if chosen else "row_idle", row, 3):
			draw_rect(row, Color(AMBER, 0.22 if chosen else 0.06))
			draw_rect(Rect2(row.position, Vector2(2, row.size.y)), Color(AMBER, 1.0 if chosen else 0.3))
		_say(Vector2(x + 4.0, row.position.y + 11.0), options[i][0], AMBER if chosen else PAPER, 8)
		_say(Vector2(x + 4.0, row.position.y + 21.0), options[i][1], PAPER if chosen else DIM, 8)
	_say(Vector2(ENTRY.position.x, ENTRY.end.y - 10.0), "UP/DOWN choose   A/ENTER go   B/ESC back", DIM, 8, null,
		HORIZONTAL_ALIGNMENT_CENTER, ENTRY.size.x)


func _diamond(at: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])


func _say(at: Vector2, text: String, c: Color, font_size := 8, font: Font = null, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := font if font else get_theme_default_font()
	draw_string_outline(f, at, text, align, width, font_size, 3, Color(0.03, 0.02, 0.06))
	draw_string(f, at, text, align, width, font_size, c)


## Art from assets/ui/map/, or null while that piece hasn't been made.
func _piece(piece: String) -> Texture2D:
	if not _art.has(piece):
		var path := ART + piece + ".png"
		_art[piece] = load(path) if ResourceLoader.exists(path) else null
	return _art[piece]
