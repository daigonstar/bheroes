class_name BossCard
extends Control
## The boss's name across the screen as the song kicks in: a dark band slams
## shut, the name slides in, holds for a moment and is gone. StageBoss shows it.

const TIME := 2.2
const BAND := 58.0
const CARD := preload("res://assets/ui/ui_boss/boss_card.png")

var _name := ""
var _sub := ""
var _age := TIME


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
	draw_rect(Rect2(0, mid - h / 2.0, vp.x, h), Color(0.03, 0.015, 0.05, 0.6 * a))
	var card := Vector2(CARD.get_width(), CARD.get_height() * open)
	draw_texture_rect(CARD, Rect2(((vp - card) / 2.0).round().x, roundf(mid - card.y / 2.0), card.x, card.y), false, Color(1, 1, 1, a))
	var slide := (1.0 - ease(clampf(_age / 0.22, 0.0, 1.0), 0.3)) * 160.0 - _age * 6.0
	draw_string_outline(font, Vector2(slide, mid + 4), _name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 28, 6, Color(0.5, 0.05, 0.12, a))
	draw_string(font, Vector2(slide, mid + 4), _name, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 28, Color(1, 0.96, 0.92, a))
	draw_string(font, Vector2(-slide * 0.6, mid + 17), _sub, HORIZONTAL_ALIGNMENT_CENTER, vp.x, 10, Color(1.0, 0.62, 0.55, a))
	if _age < 0.08:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(1, 1, 1, 0.35))
