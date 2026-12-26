class_name BossBar
extends Control
## Bottom-centre boss name and HP bar, shown only in boss fights. Follows an
## Enemy's hp when track() is given one; otherwise set_value() drives it.
## For a BossBody the yellow bar under it is the stagger bar: it fills with every
## hit, and when it's full the boss reels while the bar runs down again.
## say() shows one line of dialogue or a status over the bar (under it are the
## control hints).

const BAR_SIZE := Vector2(300, 6)
const ART := "res://assets/ui/ui_boss/"
## Where the dark trough sits inside the drawn frame, and how big it is.
const TROUGH_AT := Vector2(22, 9)
const TROUGH := Vector2(272, 8)
const POISE_COLOR := Color(1.0, 0.82, 0.35)

var boss_name := ""
var subtitle := ""
var value := 1
var max_value := 1
var _shown := 0.0
var _blink := 0.0
var _trail := 1.0
var _line := ""
var _line_time := 0.0
var _tracked: Enemy
var _notches := PackedFloat32Array()
var _art_cache := {}  ## held so the pictures aren't freed between draws


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a scene holds the fight still, and the bar has to go
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_boss(p_name: String, p_sub: String, p_value: int, p_max: int) -> void:
	boss_name = p_name
	subtitle = p_sub
	value = p_value
	max_value = maxi(p_max, 1)
	_trail = float(value) / max_value
	_tracked = null
	_notches.clear()
	visible = true
	_shown = 0.0


## Small marks on the bar where the fight changes (shares of full health).
func notch(at: PackedFloat32Array) -> void:
	_notches = at


func track(enemy: Enemy) -> void:
	_tracked = enemy


func set_value(v: int, m: int) -> void:
	value = v
	max_value = maxi(m, 1)


func say(text: String) -> void:
	_line = text
	_line_time = 3.0 if text != "" else 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	modulate.a = 0.0 if StoryScene.showing else 1.0  # what's said goes in the same place
	if is_instance_valid(_tracked):
		value = _tracked.hp
		max_value = _tracked.max_hp
	_blink += delta
	_shown = minf(_shown + delta * 2.0, 1.0)
	var frac := float(value) / max_value
	_trail = move_toward(_trail, frac, delta * 0.4) if _trail > frac else frac
	_line_time = maxf(_line_time - delta, 0.0)
	queue_redraw()


func _art(name: String) -> Texture2D:
	if not _art_cache.has(name):
		var path := ART + name + ".png"
		_art_cache[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _art_cache[name]


## The drawn frame, fill, notches and poise line. False when the art isn't there.
func _draw_art(pos: Vector2, a: float, frac: float) -> bool:
	var frame := _art("boss_frame")
	var fill := _art("boss_fill")
	if frame == null or fill == null:
		return false
	var top := Vector2((get_viewport_rect().size.x - frame.get_width()) / 2.0, pos.y - 2.0)
	var at := top + TROUGH_AT
	draw_texture(frame, top, Color(1, 1, 1, a))
	var trail := _art("boss_trail")
	if trail:
		draw_texture_rect_region(trail, Rect2(at, Vector2(TROUGH.x * _trail, TROUGH.y)), Rect2(0, 0, trail.get_width() * _trail, trail.get_height()), Color(1, 1, 1, 0.8 * a))
	draw_texture_rect_region(fill, Rect2(at, Vector2(TROUGH.x * frac, TROUGH.y)), Rect2(0, 0, fill.get_width() * frac, fill.get_height()), Color(1, 1, 1, a))
	var notch := _art("phase_notch")
	for n in _notches:
		if notch:
			draw_texture_rect(notch, Rect2(at + Vector2(TROUGH.x * n - 1, 0), Vector2(3, TROUGH.y)), false, Color(1, 1, 1, a))
	if is_instance_valid(_tracked) and _tracked is BossBody:
		var boss := _tracked as BossBody
		var reeling := boss.is_broken()
		var left := boss.reel_left() if reeling else 1.0 - boss.poise / maxf(boss.poise_max, 1.0)
		var line := Rect2(at + Vector2(0, TROUGH.y + 5), Vector2(TROUGH.x, 5))
		draw_rect(line.grow(1), Color(0.03, 0.02, 0.06, a))
		var bar := _art("poise_flash" if reeling and int(_blink * 10.0) % 2 == 0 else "poise_fill")
		if bar:
			draw_texture_rect_region(bar, Rect2(line.position, Vector2(TROUGH.x * left, line.size.y)), Rect2(0, 0, bar.get_width() * left, bar.get_height()), Color(1, 1, 1, a))
		var font := get_theme_default_font()
		var name_at := line.end + Vector2(26, 1)
		draw_string_outline(font, name_at, "STAGGER", HORIZONTAL_ALIGNMENT_LEFT, 42, 8, 3, Color(0.03, 0.02, 0.06, a))
		draw_string(font, name_at, "STAGGER", HORIZONTAL_ALIGNMENT_LEFT, 42, 8, Color(POISE_COLOR, a))
	var emblem := _art("boss_emblem")
	if emblem:
		draw_texture(emblem, top + Vector2(-emblem.get_width() - 3, 1), Color(1, 1, 1, a))
	return true


func _draw() -> void:
	var font := get_theme_default_font()
	var vp := get_viewport_rect().size
	var pos := Vector2((vp.x - BAR_SIZE.x) / 2.0, vp.y - 30.0)
	var a := _shown
	var frac := float(value) / max_value
	if _art("boss_frame") != null:
		pos.y -= 20.0  # the drawn frame is taller; keep it clear of the control legend and put the name above it
	draw_string_outline(font, pos + Vector2(0, -5), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.03, 0.02, 0.06, a))
	draw_string(font, pos + Vector2(0, -5), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.6, 0.5, a))
	draw_string_outline(font, pos + Vector2(0, -5), subtitle, HORIZONTAL_ALIGNMENT_RIGHT, BAR_SIZE.x, 8, 3, Color(0.03, 0.02, 0.06, a))
	draw_string(font, pos + Vector2(0, -5), subtitle, HORIZONTAL_ALIGNMENT_RIGHT, BAR_SIZE.x, 8, Color(0.75, 0.72, 0.85, a))
	var drawn := _draw_art(pos, a, frac)
	if not drawn:
		draw_rect(Rect2(pos - Vector2(2, 2), BAR_SIZE + Vector2(4, 4)), Color(0.03, 0.02, 0.06, 0.85 * a))
		draw_rect(Rect2(pos, Vector2(BAR_SIZE.x * _trail, BAR_SIZE.y)), Color(1, 0.9, 0.7, 0.8 * a))
		draw_rect(Rect2(pos, Vector2(BAR_SIZE.x * frac, BAR_SIZE.y)), Color(0.9, 0.25, 0.3, a))
		for n in _notches:
			draw_rect(Rect2(pos + Vector2(BAR_SIZE.x * n, -1), Vector2(1, BAR_SIZE.y + 2)), Color(1, 0.95, 0.9, 0.7 * a))
	if not drawn and is_instance_valid(_tracked) and _tracked is BossBody:
		# Poise: how close the boss is to reeling. Blinks while it does.
		var boss := _tracked as BossBody
		var reeling := boss.is_broken()
		var left := boss.reel_left() if reeling else 1.0 - boss.poise / maxf(boss.poise_max, 1.0)
		var p := pos + Vector2(0, BAR_SIZE.y + 3)
		draw_rect(Rect2(p, Vector2(BAR_SIZE.x, 2)), Color(POISE_COLOR, 0.9 * a) if reeling and int(_blink * 10.0) % 2 == 0 else Color(0.03, 0.02, 0.06, 0.85 * a))
		draw_rect(Rect2(p, Vector2(BAR_SIZE.x * left, 2)), Color(POISE_COLOR, 0.85 * a))
	if _line_time > 0.0:
		var la := clampf(_line_time * 2.0, 0.0, 1.0) * a
		draw_string_outline(font, pos + Vector2(0, -19), _line, HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, 10, 3, Color(0.03, 0.02, 0.06, la))
		draw_string(font, pos + Vector2(0, -19), _line, HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, 10, Color(1, 0.75, 0.88, la))
