class_name TitleScreen
extends Node2D
## Title screen. The Cinder Ward 3D set sits behind, the camera drifting down
## the street in the rain while the Beacon's searchlight sweeps the sky. Renji
## watches from a rooftop in the foreground. The logo flickers on like a neon
## sign, then "Press start" opens the menu.
##
## Controller first: d-pad or stick to move, A to choose, B to go back.
## Keyboard: arrows or W/S, Enter, Esc. Left/right change options.
##
## Hooks for Robb's own assets. Drop a file at any of these paths and it is
## used instead of the placeholder:
##   assets/music/title_theme.ogg (or .mp3 / .wav)  looping title music (the
##                                                  Music field below; docs/dev/music.md)
##   assets/ui/title_logo.png                        logo art, centred
##   assets/ui/title_foreground.png                  640x360 rooftop layer with Renji
##   assets/sfx/ui_move.wav, ui_accept.wav, ui_back.wav  menu sounds (played
##                                                   through the Sfx autoload)

enum State { COMIC, INTRO, PRESS_START, MENU, OPTIONS, SLOTS, LEAVING }

const LOGO_PATH := "res://assets/ui/title_logo.png"
const FOREGROUND_PATH := "res://assets/ui/title_foreground.png"
const FOREGROUND_OFFSET_X := -80.0
const FONT := preload("res://assets/fonts/Silkscreen-Regular.ttf")
const RENJI := "res://assets/heroes/renji/anims.json"
const NEW_GAME_SCENE := "res://scenes/levels/cinder_ward.tscn"

const AMBER := Color("ff8426")
const AMBER_HOT := Color("ffc46b")
const STEEL := Color("bfe0ff")
const INK := Color(0.035, 0.03, 0.065)
const DIM := Color(0.45, 0.42, 0.55)

## The title track: a file in assets/music/ named this (any of .ogg/.mp3/.wav).
@export var music: StringName = &"title_theme"

const MENU := [&"new_game", &"continue", &"options", &"quit"]
const MENU_TEXT := {&"new_game": "New Game", &"continue": "Continue", &"options": "Options", &"quit": "Quit"}
const OPTIONS_TEXT := {&"all_wards": "All wards (test)", &"fullscreen": "Fullscreen", &"music": "Music volume", &"sfx": "Sound volume", &"back": "Back"}

## The rows on the Options screen. "All wards" is for testing, so a released
## game doesn't have it.
var options: Array[StringName] = [&"fullscreen", &"music", &"sfx", &"back"]

## The save slot screen: one card per slot.
const SLOT_CARD: Texture2D = preload("res://assets/ui/ui_shop_save/save_card.png")
const SLOT_BOX := Rect2(150, 74, 340, 76)  ## the first card; the rest go below it
const SLOT_STEP := 84.0

const INTRO_TIME := 3.2
const COMIC_PANEL_TIME := 3.4
const COMIC_HEADLINES := [
	"CINDER-WARD // THE LATE SHIFT",
	"BEACON // ENCRYPTED MESSAGE",
	"LINE 3 // ROUTE LOCKED",
	"ARCHON COURIER // INTERCEPT",
]
const COMIC_LINES := [
	["A burner comm breaks the rain-soaked silence.", "Lantern has a job that cannot wait."],
	["LANTERN: Archon courier on Line 3. Four minutes.", "Escort has active Aegis. Recover the relay drive."],
	["Renji accepts. Thermal core online. Katana lit.", "He heads for the tunnel before the van arrives."],
	["The mag-van enters the station under armed guard.", "Renji steps into the headlights. Intercept begins."],
]
const CAMERA_FROM := Vector3(10.0, 3.0, 32.0)  ## metres; the street plane is z = 0
const CAMERA_TRAVEL := 24.0  ## metres along the street
const CAMERA_TRIP := 70.0  ## seconds for one pass down the street

var state := State.INTRO
var time := 0.0
var state_time := 0.0
var comic_index := 0
var cursor := 0
var option_cursor := 0
var using_pad := false
var has_save := false  ## Is there a game to continue? If not, Continue stays locked.
## The slot screen: what each card shows (Saves.info), the one picked, whether
## it's for a new game, and whether it's asking to replace the save there.
var slot_cards: Array[Dictionary] = []
var slot_cursor := 0
var slots_for_new := false
var slot_confirm := false
var _new_game_slot := 1

var _logo_tex: Texture2D
var _foreground_tex: Texture2D
var _comic_panels: Array[Texture2D] = []
var _letters_on: Array[float] = []  ## per-letter "lit" time for the neon flicker

@onready var camera_3d: Camera3D = $Set3D/Camera3D
@onready var beam_pivot: Node3D = $Set3D/BeaconTower/BeamPivot
@onready var lamp: MeshInstance3D = $Set3D/BeaconTower/Lamp
@onready var foreground: Control = $Foreground/Canvas
@onready var ui: Control = $UI/Canvas
@onready var fade: ColorRect = $Fade/Black


func _ready() -> void:
	if OS.is_debug_build():
		options.insert(3, &"all_wards")
	foreground.draw.connect(_draw_foreground)
	ui.draw.connect(_draw_ui)
	if ResourceLoader.exists(LOGO_PATH):
		_logo_tex = load(LOGO_PATH)
	if ResourceLoader.exists(FOREGROUND_PATH):
		_foreground_tex = load(FOREGROUND_PATH)
	for i in range(1, COMIC_HEADLINES.size() + 1):
		var panel_path := "res://assets/ui/intro_panels/panel_%02d.png" % i
		if ResourceLoader.exists(panel_path):
			_comic_panels.append(load(panel_path) as Texture2D)
	# Each letter of BEACON lights at its own moment during the intro.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:
		_letters_on.append(0.6 + rng.randf() * 1.6)
	var img := Image.create(1, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		img.set_pixel(0, y, Color(0.75, 0.82, 1.0, 0.12 + 0.06 * y))
	$Rain/Particles.texture = ImageTexture.create_from_image(img)
	fade.modulate.a = 0.0
	Saves.leave()
	_read_slots()
	has_save = Saves.newest() > 0
	_start_music()
	_update_camera()


func _process(delta: float) -> void:
	time += delta
	state_time += delta
	match state:
		State.COMIC:
			if state_time >= COMIC_PANEL_TIME:
				_next_comic_panel()
		State.INTRO:
			fade.modulate.a = clampf(1.0 - state_time / 1.4, 0.0, 1.0)
			if state_time >= INTRO_TIME:
				_set_state(State.PRESS_START)
		State.MENU:
			_menu_input()
		State.OPTIONS:
			_options_input()
		State.SLOTS:
			_slots_input()
		State.LEAVING:
			fade.modulate.a = clampf(state_time / 0.9, 0.0, 1.0)
	_update_camera()
	foreground.queue_redraw()
	ui.queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false
	if not _is_press(event):
		return
	if state == State.COMIC:
		if _is_comic_skip(event):
			_finish_comic()
		else:
			_next_comic_panel()
		get_viewport().set_input_as_handled()
	elif state == State.INTRO:
		# Any button skips the intro straight to the lit logo.
		_set_state(State.PRESS_START)
		fade.modulate.a = 0.0
		get_viewport().set_input_as_handled()
	elif state == State.PRESS_START and state_time > 0.15:
		_play(&"accept")
		_set_state(State.MENU)
		cursor = MENU.find(&"continue") if has_save else 0
		get_viewport().set_input_as_handled()


func _is_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventJoypadButton or event is InputEventMouseButton:
		return event.pressed
	return false


func _set_state(s: State) -> void:
	state = s
	state_time = 0.0
	if state == State.INTRO:
		fade.modulate.a = 1.0


func _is_comic_skip(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.keycode == KEY_ESCAPE
	if event is InputEventJoypadButton:
		return event.button_index == JOY_BUTTON_B
	return false


func _next_comic_panel() -> void:
	if comic_index + 1 < COMIC_HEADLINES.size():
		comic_index += 1
		_set_state(State.COMIC)
	else:
		_finish_comic()


func _finish_comic() -> void:
	Saves.new_game(_new_game_slot)
	_set_state(State.LEAVING)
	Music.stop(0.9)
	_leave_to(NEW_GAME_SCENE)


# --- Menu -------------------------------------------------------------------

func _menu_input() -> void:
	if state_time < 0.1:
		return
	if _pressed_up():
		_move_cursor(-1)
	elif _pressed_down():
		_move_cursor(1)
	elif _pressed_accept():
		choose(MENU[cursor])
	elif Input.is_action_just_pressed(&"ui_cancel"):
		_play(&"back")
		_set_state(State.PRESS_START)


func _move_cursor(step: int) -> void:
	var next := cursor
	for i in MENU.size():
		next = wrapi(next + step, 0, MENU.size())
		if is_enabled(MENU[next]):
			break
	if next != cursor:
		cursor = next
		_play(&"move")


func is_enabled(item: StringName) -> bool:
	return item != &"continue" or has_save


## Run a menu entry. Public so tests can drive it.
func choose(item: StringName) -> void:
	if not is_enabled(item):
		return
	match item:
		&"new_game":
			_play(&"accept")
			if slot_cards.all(func(c: Dictionary) -> bool: return c.state == Saves.Slot.EMPTY):
				_start_new_game(1)
			else:
				_open_slots(true)
		&"continue":
			_play(&"accept")
			_open_slots(false)
		&"options":
			_play(&"accept")
			option_cursor = 0
			_set_state(State.OPTIONS)
		&"quit":
			_play(&"back")
			get_tree().quit()


func _leave_to(path: String) -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file(path)


# --- Save slots -------------------------------------------------------------

func _read_slots() -> void:
	slot_cards.clear()
	for i in range(1, Saves.SLOTS + 1):
		slot_cards.append(Saves.info(i))


## The cards, starting on the newest save, or on an empty slot for a new game.
func _open_slots(for_new: bool) -> void:
	slots_for_new = for_new
	slot_confirm = false
	slot_cursor = maxi(Saves.newest() - 1, 0)
	if for_new:
		for i in slot_cards.size():
			if slot_cards[i].state == Saves.Slot.EMPTY:
				slot_cursor = i
				break
	_set_state(State.SLOTS)


func _slots_input() -> void:
	if state_time < 0.1:
		return
	var step := int(_pressed_down()) - int(_pressed_up())
	if step != 0:
		slot_cursor = wrapi(slot_cursor + step, 0, slot_cards.size())
		slot_confirm = false
		_play(&"move")
	elif _pressed_accept():
		pick_slot(slot_cursor + 1)
	elif Input.is_action_just_pressed(&"ui_cancel"):
		_play(&"back")
		if slot_confirm:
			slot_confirm = false
		else:
			_set_state(State.MENU)


## Continue from a slot, or start over in it. Public so tests can drive it.
func pick_slot(slot: int) -> void:
	var used: bool = slot_cards[slot - 1].state != Saves.Slot.EMPTY
	if slots_for_new:
		_play(&"accept")
		if used and not slot_confirm:
			slot_confirm = true
		else:
			_start_new_game(slot)
		return
	var scene := Saves.load_game(slot)
	if scene == "":
		_play(&"back")
		return
	_play(&"accept")
	_set_state(State.LEAVING)
	Music.stop(0.9)
	_leave_to(scene)


## The story intro, then the first stage.
func _start_new_game(slot: int) -> void:
	_new_game_slot = slot
	comic_index = 0
	_set_state(State.COMIC)


func _options_input() -> void:
	if state_time < 0.1:
		return
	var item: StringName = options[option_cursor]
	if _pressed_up():
		option_cursor = wrapi(option_cursor - 1, 0, options.size())
		_play(&"move")
	elif _pressed_down():
		option_cursor = wrapi(option_cursor + 1, 0, options.size())
		_play(&"move")
	elif _pressed_left():
		change_option(item, -1)
	elif _pressed_right():
		change_option(item, 1)
	elif _pressed_accept():
		if item == &"back":
			_close_options()
		else:
			change_option(item, 1, true)
	elif Input.is_action_just_pressed(&"ui_cancel"):
		_close_options()


func change_option(item: StringName, step: int, wrap := false) -> void:
	match item:
		&"fullscreen":
			Settings.fullscreen = not Settings.fullscreen
		&"all_wards":
			Settings.all_wards_open = not Settings.all_wards_open
		&"music":
			Settings.music_volume = _step_volume(Settings.music_volume, step, wrap)
		&"sfx":
			Settings.sfx_volume = _step_volume(Settings.sfx_volume, step, wrap)
		_:
			return
	Settings.apply()
	Settings.save_settings()
	_play(&"move")


func _step_volume(v: int, step: int, wrap: bool) -> int:
	if wrap:
		return wrapi(v + step, 0, Settings.STEPS + 1)
	return clampi(v + step, 0, Settings.STEPS)


func _close_options() -> void:
	_play(&"back")
	_set_state(State.MENU)


func _pressed_up() -> bool:
	return Input.is_action_just_pressed(&"ui_up") or Input.is_action_just_pressed(&"move_up")


func _pressed_down() -> bool:
	return Input.is_action_just_pressed(&"ui_down") or Input.is_action_just_pressed(&"move_down")


func _pressed_left() -> bool:
	return Input.is_action_just_pressed(&"ui_left") or Input.is_action_just_pressed(&"move_left")


func _pressed_right() -> bool:
	return Input.is_action_just_pressed(&"ui_right") or Input.is_action_just_pressed(&"move_right")


func _pressed_accept() -> bool:
	return Input.is_action_just_pressed(&"ui_accept") or Input.is_action_just_pressed(&"jump")


# --- Audio ------------------------------------------------------------------

func _start_music() -> void:
	Music.play(music, 1.4)


## Menu sounds: move, accept or back, via the Sfx autoload (ui_move etc.).
func _play(key: StringName) -> void:
	Sfx.play(StringName("ui_" + key))


# --- Camera -----------------------------------------------------------------

## Slow dolly down Noodle Street, ping-ponging, looking up at the skyline
## where the Beacon tower stands. 1 unit = 1 metre.
func _update_camera() -> void:
	var t := fmod(time / CAMERA_TRIP, 2.0)
	var k := t if t < 1.0 else 2.0 - t
	k = k * k * (3.0 - 2.0 * k)
	camera_3d.position = CAMERA_FROM + Vector3(CAMERA_TRAVEL * k, 0.0, 0.0)
	camera_3d.rotation = Vector3(deg_to_rad(16.0), deg_to_rad(-6.0 + 6.0 * k), 0.0)
	# The Beacon's searchlight sweeps the clouds; its lamp pulses.
	var sway := sin(time * 0.31) * 0.5 + sin(time * 0.11) * 0.15
	beam_pivot.rotation = Vector3(-0.25 + sin(time * 0.23) * 0.12, 0.0, sway)
	lamp.scale = Vector3.ONE * (0.85 + 0.15 * sin(time * 2.4))


# --- Drawing ----------------------------------------------------------------

## A 2D rooftop in the foreground with Renji on the ledge, watching the light.
func _draw_foreground() -> void:
	# Vignettes first so the 2D art in front stays at full strength.
	var top := Color(0, 0, 0, 0)
	var bot := Color(0.02, 0.015, 0.04, 0.85)
	foreground.draw_polygon(PackedVector2Array([Vector2(0, 200), Vector2(640, 200), Vector2(640, 360), Vector2(0, 360)]), PackedColorArray([top, top, bot, bot]))
	var vtop := Color(0.02, 0.015, 0.04, 0.6)
	foreground.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 90), Vector2(0, 90)]), PackedColorArray([vtop, vtop, top, top]))
	if _foreground_tex:
		# Shifted left so Renji stands clear of the menu.
		foreground.draw_texture(_foreground_tex, Vector2(FOREGROUND_OFFSET_X, 0))
	else:
		_draw_placeholder_rooftop()


func _draw_placeholder_rooftop() -> void:
	var roof := PackedVector2Array([
		Vector2(0, 360), Vector2(0, 300), Vector2(40, 300), Vector2(40, 292), Vector2(70, 292),
		Vector2(70, 300), Vector2(168, 300), Vector2(168, 306), Vector2(186, 306), Vector2(186, 360),
	])
	foreground.draw_colored_polygon(roof, INK)
	# Rooftop clutter: vent unit, railing posts, antenna with a red blinker.
	foreground.draw_rect(Rect2(96, 286, 26, 14), INK)
	foreground.draw_rect(Rect2(100, 282, 18, 4), INK)
	for x in [8, 26, 44, 62]:
		foreground.draw_rect(Rect2(x, 288, 2, 12), INK)
	foreground.draw_rect(Rect2(6, 288, 60, 2), INK)
	foreground.draw_rect(Rect2(150, 244, 2, 56), INK)
	foreground.draw_rect(Rect2(144, 256, 14, 1), INK)
	foreground.draw_rect(Rect2(146, 266, 10, 1), INK)
	var blink := 1.0 if fmod(time, 2.0) < 0.12 else 0.15
	foreground.draw_rect(Rect2(150, 242, 2, 2), Color(1.0, 0.2, 0.25, blink))
	foreground.draw_circle(Vector2(151, 243), 4.0, Color(1.0, 0.2, 0.25, blink * 0.25))
	# Rim light along the roof edge from the city glow.
	foreground.draw_line(Vector2(70, 300), Vector2(168, 300), Color(AMBER, 0.35))
	foreground.draw_line(Vector2(168, 306), Vector2(186, 306), Color(AMBER, 0.35))
	foreground.draw_line(Vector2(186, 306), Vector2(186, 360), Color(AMBER, 0.18))
	# Renji: idle frames from his sheet, as a dark silhouette with a warm rim.
	var sheet := SpriteSheet.load_sheet(RENJI)
	var frame := int(time * 10.0) % sheet.frames.get_frame_count(&"idle")
	var pose := sheet.frames.get_frame_texture(&"idle", frame)
	var corner := Vector2(150, 300) - sheet.anchor
	foreground.draw_texture(pose, corner + Vector2(1, 0), Color(AMBER, 0.85))
	foreground.draw_texture(pose, corner, Color(0.06, 0.05, 0.1))


func _draw_ui() -> void:
	if state == State.COMIC:
		_draw_comic()
		return
	if state == State.SLOTS:
		_draw_slots()
		_draw_footer()
		return
	_draw_logo(Vector2(320, 92))
	if state == State.MENU or state == State.OPTIONS:
		_draw_band(206, 104)
	match state:
		State.PRESS_START:
			if fmod(state_time, 1.1) < 0.75:
				_text_centered("PRESS START", Vector2(320, 262), 8, STEEL)
		State.MENU:
			_draw_list(MENU, MENU_TEXT, cursor, Vector2(320, 228))
		State.OPTIONS:
			_draw_options(Vector2(320, 220))
	_draw_footer()


func _draw_comic() -> void:
	if _comic_panels.is_empty():
		return
	var panel := mini(comic_index, _comic_panels.size() - 1)
	ui.draw_texture_rect(_comic_panels[panel], Rect2(0, 0, 640, 360), false)
	# Ink the art into a comic page and frame each beat like a printed panel.
	ui.draw_rect(Rect2(0, 0, 640, 360), Color(INK, 0.10))
	ui.draw_rect(Rect2(6, 6, 628, 348), Color(0.88, 0.77, 0.57), false, 2.0)
	ui.draw_rect(Rect2(9, 9, 622, 342), Color(0.04, 0.035, 0.07, 0.72), false, 1.0)
	ui.draw_rect(Rect2(0, 0, 640, 31), Color(INK, 0.92))
	ui.draw_rect(Rect2(0, 31, 640, 2), AMBER)
	ui.draw_string(FONT, Vector2(18, 22), COMIC_HEADLINES[panel], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, AMBER_HOT)
	ui.draw_string(FONT, Vector2(574, 22), "%02d / %02d" % [panel + 1, COMIC_HEADLINES.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, STEEL)

	if panel == 1:
		# Lantern's dispatch is a diegetic panel insert, with a small cyan signal pulse.
		var comm := Rect2(376, 63, 238, 128)
		ui.draw_rect(comm, Color(0.015, 0.035, 0.07, 0.88))
		ui.draw_rect(comm, Color("54d9ff"), false, 2.0)
		ui.draw_rect(Rect2(comm.position + Vector2(9, 10), Vector2(7, 7)), Color("54d9ff"))
		ui.draw_string(FONT, comm.position + Vector2(23, 17), "LANTERN // SECURE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("86e7ff"))
		ui.draw_line(comm.position + Vector2(10, 27), comm.position + Vector2(226, 27), Color("54d9ff", 0.65), 1.0)
		ui.draw_string(FONT, comm.position + Vector2(12, 49), "ARCHON COURIER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, STEEL)
		ui.draw_string(FONT, comm.position + Vector2(12, 66), "LINE 3 // 04 MIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, AMBER_HOT)
		ui.draw_string(FONT, comm.position + Vector2(12, 91), "RECOVER THE DRIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("86e7ff"))
		ui.draw_string(FONT, comm.position + Vector2(12, 112), "AEGIS ACTIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ff706c"))
	elif panel == 3:
		ui.draw_rect(Rect2(426, 210, 176, 23), Color(0.035, 0.025, 0.055, 0.9))
		ui.draw_rect(Rect2(426, 210, 176, 23), Color("ff706c"), false, 2.0)
		ui.draw_string(FONT, Vector2(437, 226), "AEGIS // ARMED", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffaaa2"))

	ui.draw_rect(Rect2(10, 245, 620, 105), Color(INK, 0.91))
	ui.draw_rect(Rect2(10, 245, 5, 105), Color("ff706c") if panel == 3 else AMBER)
	ui.draw_string(FONT, Vector2(28, 269), "FIELD RECORD // %02d" % (panel + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, DIM)
	for line_index in COMIC_LINES[panel].size():
		var tint := AMBER_HOT if line_index == 0 else STEEL
		ui.draw_string(FONT, Vector2(28, 293 + line_index * 17), COMIC_LINES[panel][line_index], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, tint)

	# Tiny progress blocks make the page count clear even while the image changes.
	for i in COMIC_HEADLINES.size():
		var col := AMBER if i == panel else Color(STEEL, 0.30)
		ui.draw_rect(Rect2(28 + i * 12, 326, 8, 3), col)
	var action_hint := "A / NEXT     B / SKIP" if using_pad else "ANY KEY / NEXT     ESC / SKIP"
	var hint_width := FONT.get_string_size(action_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	ui.draw_string(FONT, Vector2(612 - hint_width, 342), action_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(STEEL, 0.8))


## A soft dark band behind the menu so it reads over the lit windows.
func _draw_band(y: float, h: float) -> void:
	var clear := Color(INK, 0.0)
	var solid := Color(INK, 0.78)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(250, y), Vector2(390, y), Vector2(390, y + h), Vector2(250, y + h)]), solid)
	ui.draw_polygon(PackedVector2Array([Vector2(205, y), Vector2(250, y), Vector2(250, y + h), Vector2(205, y + h)]), PackedColorArray([clear, solid, solid, clear]))
	ui.draw_polygon(PackedVector2Array([Vector2(390, y), Vector2(435, y), Vector2(435, y + h), Vector2(390, y + h)]), PackedColorArray([solid, clear, clear, solid]))
	ui.draw_rect(Rect2(250, y, 140, 1), Color(AMBER, 0.35))
	ui.draw_rect(Rect2(250, y + h - 1, 140, 1), Color(AMBER, 0.35))


func _draw_logo(center: Vector2) -> void:
	var lit_all := state != State.INTRO
	if _logo_tex:
		var a := 1.0 if lit_all else clampf((state_time - 0.6) / 1.2, 0.0, 1.0)
		var pos := (center - _logo_tex.get_size() * 0.5).round() + Vector2(0, 6)
		ui.draw_texture(_logo_tex, pos, Color(1, 1, 1, a))
		var sub_a := 1.0 if lit_all else clampf((state_time - 2.3) / 0.5, 0.0, 1.0)
		_text_centered("SEASON ONE", Vector2(center.x, pos.y + _logo_tex.get_size().y + 12), 8, Color(DIM, sub_a))
		return
	var word := "BEACON"
	var size := 40
	var spacing := 4.0
	var widths: Array[float] = []
	var total := 0.0
	for c in word:
		var w := FONT.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		widths.append(w)
		total += w + spacing
	total -= spacing
	var x := roundf(center.x - total * 0.5)
	var base_y := center.y + 14.0
	for i in word.length():
		var on := _letter_level(i, lit_all)
		var pos := Vector2(x, base_y)
		var c := word[i]
		# Shadow, glow, outline, then the fill.
		ui.draw_string(FONT, pos + Vector2(3, 3), c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.7))
		if on > 0.0:
			ui.draw_string_outline(FONT, pos, c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(AMBER, 0.12 * on))
			ui.draw_string_outline(FONT, pos, c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(AMBER, 0.22 * on))
		ui.draw_string_outline(FONT, pos, c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, INK)
		var dead := Color(0.22, 0.13, 0.1)
		ui.draw_string(FONT, pos, c, HORIZONTAL_ALIGNMENT_LEFT, -1, size, dead.lerp(AMBER, on))
		x += widths[i] + spacing
	# HEROES, wide-spaced, between two rules.
	var sub_a := clampf((state_time - 2.3) / 0.5, 0.0, 1.0) if not lit_all else 1.0
	var sub_y := base_y + 22.0
	var sub := "H E R O E S"
	var sw := FONT.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var sx := roundf(center.x - sw * 0.5)
	ui.draw_string_outline(FONT, Vector2(sx, sub_y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 2, Color(INK, sub_a))
	ui.draw_string(FONT, Vector2(sx, sub_y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(STEEL, sub_a))
	var rule_y := sub_y - 6.0
	ui.draw_rect(Rect2(roundf(center.x - total * 0.5), rule_y, sx - 10 - roundf(center.x - total * 0.5), 1), Color(AMBER, 0.7 * sub_a))
	ui.draw_rect(Rect2(sx + sw + 10, rule_y, roundf(center.x + total * 0.5) - (sx + sw + 10), 1), Color(AMBER, 0.7 * sub_a))
	_text_centered("SEASON ONE", Vector2(center.x, sub_y + 16), 8, Color(DIM, sub_a))


## 0 = dark tube, 1 = fully lit. Letters stutter on during the intro, and one
## letter keeps a faint flicker afterwards, like a tired sign.
func _letter_level(i: int, lit_all: bool) -> float:
	if not lit_all:
		var t := state_time - _letters_on[i]
		if t < 0.0:
			return 0.0
		if t < 0.35:
			return 1.0 if fmod(t * 23.0 + i, 2.0) < 1.0 else 0.15
		return 1.0
	if i == 4:
		var f := fmod(time, 7.3)
		if f > 6.9 and fmod(f * 30.0, 2.0) < 1.0:
			return 0.3
	return 1.0


func _draw_list(items: Array, texts: Dictionary, selected: int, top_center: Vector2) -> void:
	var y := top_center.y
	for i in items.size():
		var item: StringName = items[i]
		var enabled := is_enabled(item)
		var col := AMBER if i == selected else (STEEL if enabled else Color(DIM, 0.6))
		_text_centered(texts[item].to_upper(), Vector2(top_center.x, y), 8, col)
		if i == selected:
			var w := FONT.get_string_size(texts[item].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var bob := 1.0 if fmod(time, 0.8) < 0.4 else 0.0
			_marker(Vector2(top_center.x - w * 0.5 - 12 - bob, y - 4), 1)
			_marker(Vector2(top_center.x + w * 0.5 + 8 + bob, y - 4), -1)
		y += 16.0
	if items == MENU and not has_save:
		_text_centered("No save yet", Vector2(top_center.x, y + 6), 8, Color(DIM, 0.8))


func _draw_slots() -> void:
	ui.draw_rect(Rect2(0, 0, 640, 360), Color(INK, 0.72))
	_text_centered("NEW GAME: PICK A SLOT" if slots_for_new else "CONTINUE", Vector2(320, 52), 16, AMBER)
	for i in slot_cards.size():
		var box := Rect2(SLOT_BOX.position + Vector2(0, i * SLOT_STEP), SLOT_BOX.size)
		var picked := i == slot_cursor
		ui.draw_style_box(_card_style(picked), box)
		if picked:
			_marker(box.position + Vector2(-12, 35), 1)
		_draw_slot(slot_cards[i], i + 1, box.position, picked)


## The card art's corners and badge keep their size; the middle stretches.
func _card_style(picked: bool) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = SLOT_CARD
	style.texture_margin_left = 60
	style.texture_margin_right = 12
	style.texture_margin_top = 50
	style.texture_margin_bottom = 12
	style.modulate_color = Color.WHITE if picked else Color(0.62, 0.62, 0.7)
	return style


func _draw_slot(card: Dictionary, slot: int, at: Vector2, picked: bool) -> void:
	var bright := STEEL if picked else DIM.lightened(0.2)
	_text_centered(str(slot), at + Vector2(32, 29), 16, AMBER_HOT if picked else AMBER)
	if picked and slot_confirm:
		_slot_text(at + Vector2(64, 27), "Start over in this slot?", AMBER_HOT)
		_slot_text(at + Vector2(16, 62), "The save here will be replaced.", STEEL)
		return
	match card.state:
		Saves.Slot.EMPTY:
			_slot_text(at + Vector2(64, 27), "Empty", bright)
		Saves.Slot.BROKEN:
			_slot_text(at + Vector2(64, 27), "This save is damaged", bright)
			_slot_text(at + Vector2(16, 62), "It can't be opened.", bright)
		Saves.Slot.NEWER:
			_slot_text(at + Vector2(64, 27), "From a newer version", bright)
			_slot_text(at + Vector2(16, 62), "Update the game to play it.", bright)
		_:
			_slot_text(at + Vector2(64, 27), card.title, Color.WHITE if picked else bright)
			_slot_text(at + Vector2(16, 62), "%s  Lv %d" % [card.hero, card.level], bright)
			_slot_text(at + Vector2(140, 62), "%d:%02d played" % [card.play_time / 3600, card.play_time / 60 % 60], bright)
			var local: int = card.saved_at + int(Time.get_time_zone_from_system().bias) * 60
			_slot_text(at + Vector2(244, 62), Time.get_datetime_string_from_unix_time(local).left(10), bright)


func _slot_text(at: Vector2, text: String, col: Color) -> void:
	ui.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)


func _draw_options(top_center: Vector2) -> void:
	var y := top_center.y
	var label_x := top_center.x - 90
	var value_x := top_center.x + 30
	for i in options.size():
		var item: StringName = options[i]
		var col := AMBER if i == option_cursor else STEEL
		if item == &"back":
			_text_centered("BACK", Vector2(top_center.x, y + 6), 8, col)
		else:
			ui.draw_string(FONT, Vector2(label_x, y), OPTIONS_TEXT[item].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
			match item:
				&"fullscreen":
					ui.draw_string(FONT, Vector2(value_x, y), "ON" if Settings.fullscreen else "OFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
				&"all_wards":
					ui.draw_string(FONT, Vector2(value_x, y), "ON" if Settings.all_wards_open else "OFF", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, col)
				&"music":
					_volume_bar(Vector2(value_x, y - 6), Settings.music_volume, col)
				&"sfx":
					_volume_bar(Vector2(value_x, y - 6), Settings.sfx_volume, col)
		if i == option_cursor and item != &"back":
			_marker(Vector2(label_x - 12, y - 4), 1)
		y += 16.0


func _volume_bar(pos: Vector2, steps: int, col: Color) -> void:
	for s in Settings.STEPS:
		var filled := s < steps
		ui.draw_rect(Rect2(pos + Vector2(s * 6, 0), Vector2(4, 6)), col if filled else Color(DIM, 0.35))


func _marker(pos: Vector2, facing: int) -> void:
	var pts := PackedVector2Array([pos, pos + Vector2(0, 6), pos + Vector2(4 * facing, 3)])
	if facing < 0:
		pts = PackedVector2Array([pos + Vector2(4, 0), pos + Vector2(4, 6), pos + Vector2(0, 3)])
	ui.draw_colored_polygon(pts, AMBER)


func _draw_footer() -> void:
	var version := "v" + str(ProjectSettings.get_setting("application/config/version", ""))
	ui.draw_string(FONT, Vector2(8, 352), version, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(DIM, 0.7))
	if state not in [State.MENU, State.OPTIONS, State.SLOTS]:
		return
	var hints: Array = [["A", "ENTER", "Select"], ["B", "ESC", "Back"]]
	if state == State.OPTIONS:
		hints.push_front(["<>", "<>", "Change"])
	var x := 632.0
	for i in range(hints.size() - 1, -1, -1):
		var h: Array = hints[i]
		var key: String = h[0] if using_pad else h[1]
		var label: String = h[2].to_upper()
		var lw := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		x -= lw
		ui.draw_string(FONT, Vector2(x, 352), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(STEEL, 0.75))
		var kw := FONT.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		x -= kw + 10
		ui.draw_rect(Rect2(x - 3, 343, kw + 6, 11), Color(AMBER, 0.85), false)
		ui.draw_string(FONT, Vector2(x, 352), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, AMBER)
		x -= 14


func _text_centered(text: String, pos: Vector2, size: int, col: Color) -> void:
	var w := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(roundf(pos.x - w * 0.5), pos.y)
	ui.draw_string_outline(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 2, Color(INK, col.a))
	ui.draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
