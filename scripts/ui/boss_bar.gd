class_name BossBar
extends Control
## Bottom-centre boss name and HP bar, shown only in boss fights. Follows an
## Enemy's hp when track() is given one; otherwise set_value() drives it.
## For a BossBody a thin yellow line under it shows poise.
## say() shows one line of dialogue or a status over the bar (under it are the
## control hints).

const BAR_SIZE := Vector2(294, 10)
const POISE_COLOR := Color(1.0, 0.82, 0.35)
## The drawn frame (assets/ui/ui_boss/) and where its trough sits inside it.
const FRAME := preload("res://assets/ui/ui_boss/boss_frame.png")
const FILL := preload("res://assets/ui/ui_boss/boss_fill.png")
const TRAIL := preload("res://assets/ui/ui_boss/boss_trail.png")
const NOTCH := preload("res://assets/ui/ui_boss/phase_notch.png")
const TROUGH := Vector2(22, 9)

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


func _draw() -> void:
	var font := get_theme_default_font()
	var vp := get_viewport_rect().size
	var pos := Vector2(roundf((vp.x - BAR_SIZE.x) / 2.0), vp.y - 30.0)
	var a := _shown
	var frac := float(value) / max_value
	draw_string_outline(font, pos + Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.03, 0.02, 0.06, a))
	draw_string(font, pos + Vector2(0, -12), boss_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.6, 0.5, a))
	draw_string_outline(font, pos + Vector2(0, -12), subtitle, HORIZONTAL_ALIGNMENT_RIGHT, BAR_SIZE.x, 8, 3, Color(0.03, 0.02, 0.06, a))
	draw_string(font, pos + Vector2(0, -12), subtitle, HORIZONTAL_ALIGNMENT_RIGHT, BAR_SIZE.x, 8, Color(0.75, 0.72, 0.85, a))
	draw_texture(FRAME, pos - TROUGH, Color(1, 1, 1, a))
	_draw_part(TRAIL, pos, _trail, Color(1, 1, 1, 0.85 * a))
	_draw_part(FILL, pos, frac, Color(1, 1, 1, a))
	for n in _notches:
		draw_texture(NOTCH, (pos + Vector2(BAR_SIZE.x * n - NOTCH.get_width() / 2.0, (BAR_SIZE.y - NOTCH.get_height()) / 2.0)).round(), Color(1, 1, 1, a))
	if is_instance_valid(_tracked) and _tracked is BossBody:
		# Poise: how close the boss is to reeling. Blinks while it does.
		var boss := _tracked as BossBody
		var reeling := boss.state == Enemy.State.STAGGER
		var left := 0.0 if reeling else boss.poise / maxf(boss.poise_max, 1.0)
		var p := pos + Vector2(0, FRAME.get_height() - TROUGH.y + 1.0)  # under the frame
		draw_rect(Rect2(p, Vector2(BAR_SIZE.x, 2)), Color(POISE_COLOR, 0.9 * a) if reeling and int(_blink * 10.0) % 2 == 0 else Color(0.03, 0.02, 0.06, 0.85 * a))
		draw_rect(Rect2(p, Vector2(BAR_SIZE.x * left, 2)), Color(POISE_COLOR, 0.85 * a))
	if _line_time > 0.0:
		var la := clampf(_line_time * 2.0, 0.0, 1.0) * a
		draw_string_outline(font, pos + Vector2(0, -26), _line, HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, 10, 3, Color(0.03, 0.02, 0.06, la))
		draw_string(font, pos + Vector2(0, -26), _line, HORIZONTAL_ALIGNMENT_CENTER, BAR_SIZE.x, 10, Color(1, 0.75, 0.88, la))


## The left share of a fill strip, squeezed into the trough.
func _draw_part(art: Texture2D, at: Vector2, share: float, tint: Color) -> void:
	share = clampf(share, 0.0, 1.0)
	if share <= 0.0:
		return
	var src := Rect2(0, 0, art.get_width() * share, art.get_height())
	draw_texture_rect_region(art, Rect2(at, Vector2(roundf(BAR_SIZE.x * share), BAR_SIZE.y)), src, tint)
