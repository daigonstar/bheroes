class_name BossCard
extends Control
## The boss's name across the screen as the song kicks in: a dark band slams
## shut, the name slides in, holds for a moment and is gone. StageBoss shows it.

const TIME := 2.2
const BAND := 58.0
## How wide the painted band is open between its striped ends.
const OPEN_W := 330.0

var _name := ""
var _sub := ""
var _age := TIME
var _art: Texture2D = load("res://assets/ui/ui_boss/boss_card.png") if ResourceLoader.exists("res://assets/ui/ui_boss/boss_card.png") else null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_name(title: String, subtitle: String) -> void:
	_name = title
	_sub = subtitle
	_age = 0.0
	queue_redraw()


func hide_name() -> void:
	_age = TIME
	queue_redraw()


func is_showing() -> bool:
	return _age < TIME


func _process(delta: float) -> void:
	if _age < TIME:
		_age += delta
		queue_redraw()


func _draw() -> void:
	if _age >= TIME:
		return
	var vp := get_viewport_rect().size
	var font := get_theme_default_font()
	var open := ease(clampf(_age / 0.14, 0.0, 1.0), 0.4)
	var a := clampf((TIME - _age) / 0.35, 0.0, 1.0)
	var mid := vp.y * 0.4
	var h := BAND * open
	var art := _art
	if art:
		draw_texture_rect(art, Rect2(0, mid - h / 2.0, vp.x, h), false, Color(1, 1, 1, a))
	else:
		draw_rect(Rect2(0, mid - h / 2.0, vp.x, h), Color(0.03, 0.015, 0.05, 0.82 * a))
		draw_rect(Rect2(0, mid - h / 2.0, vp.x, 1), Color(1.0, 0.35, 0.35, a))
		draw_rect(Rect2(0, mid + h / 2.0 - 1, vp.x, 1), Color(1.0, 0.35, 0.35, a))
	var slide := (1.0 - ease(clampf(_age / 0.22, 0.0, 1.0), 0.3)) * 160.0 - _age * 6.0
	var name_size := UiKit.fit_size(font, _name, OPEN_W, 26)
	draw_string_outline(font, Vector2(slide, mid + 3), _name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, name_size, 6, Color(0.5, 0.05, 0.12, a))
	draw_string(font, Vector2(slide, mid + 3), _name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, name_size, Color(1, 0.96, 0.92, a))
	draw_string(font, Vector2(-slide * 0.6, mid + 15), _sub, HORIZONTAL_ALIGNMENT_CENTER, vp.x, UiKit.fit_size(font, _sub, OPEN_W, 10), Color(1.0, 0.62, 0.55, a))
	if _age < 0.08:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1, 1, 1, 0.35))
