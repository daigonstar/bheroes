@tool
class_name BuildingDoor
extends Area2D

## An enterable doorway or open window linking two points in the stage
## (e.g. street shop door <-> 2nd-floor upstairs interior <-> fire-escape window).
## Exterior portals are built directly on the 3D building facades in Blender
## (build_doors3d) and interior portals align with the room art, so in-game
## this node draws only a subtle threshold marker and the interaction prompt.

signal entered(door: BuildingDoor, target: BuildingDoor)

@export var target_path: NodePath
@export var label := "ENTER"
@export_enum("door", "window", "hatch") var style := "door"
@export var size := Vector2(36, 56):
	set(v):
		size = v.max(Vector2(16, 20))
		_rebuild()
@export var interior_bounds := Rect2()  # optional camera rect when arriving here
@export var inside_building := false
@export var accent := Color(1.0, 0.72, 0.35)

## Bolted from this side until someone comes through from the other one. Give
## the lock a name; opening it leaves that mark, so it stays open.
@export var opens_from_other_side: StringName = &""

## Locked until this quest is done or this mark has been left (someone gives the
## crew the key). Empty: no lock.
@export var locked_until: StringName = &""
@export var locked_label := "LOCKED"
## Locked unless this hero is one of the two on the mission. Empty: anybody can go in.
@export var needs_hero: StringName = &""
## This mark or finished quest does away with Needs Hero.
@export var needs_hero_until: StringName = &""

var _hero_inside := false
var _hero: HeroController
var _cooldown := 0.0
var _t := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	add_to_group(&"cinder_door")
	z_index = 30  # the prompt sits over people and their speech
	collision_layer = 0
	collision_mask = 2  # hero body layer
	monitoring = true
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_shape = get_node_or_null(^"Shape") as CollisionShape2D
	if _shape == null:
		_shape = CollisionShape2D.new()
		_shape.name = "Shape"
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y * 0.5)
	_shape.debug_color = Color(1.0, 0.72, 0.35, 0.22)
	queue_redraw()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if _hero_inside:
		queue_redraw()
	if _cooldown > 0.0:
		_cooldown -= delta
		return
	if _hero_inside and _hero and _hero.state == HeroController.State.MOVE and Input.is_action_just_pressed(&"move_up"):
		travel(_hero)


func bolted() -> bool:
	return opens_from_other_side != &"" and not Engine.is_editor_hint() and not Party.has_mark(opens_from_other_side)


func locked() -> bool:
	if Engine.is_editor_hint():
		return false
	if needs_hero != &"" and not Party.in_pair(needs_hero) and not (needs_hero_until != &"" and Party.happened(needs_hero_until)):
		return true
	return locked_until != &"" and not Party.has_mark(locked_until) and not Party.quests_done.has(locked_until)


func target_door() -> BuildingDoor:
	if target_path.is_empty():
		return null
	return get_node_or_null(target_path) as BuildingDoor


## Moves the hero through this door/window to its linked target. Safe for tests.
func travel(hero: HeroController) -> bool:
	var dest := target_door()
	if dest == null or hero == null:
		return false
	if bolted() or locked():
		Sfx.play_at(&"ui_back", global_position)
		return false
	if dest.bolted():
		Party.mark(dest.opens_from_other_side)
	dest._cooldown = 0.28
	_cooldown = 0.28
	hero.play_action(&"interact")
	hero.global_position = dest.global_position
	hero.velocity = Vector2.ZERO
	Sfx.play_at(&"ui_accept", dest.global_position)
	entered.emit(self, dest)
	return true


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_hero_inside = true
		_hero = body
		queue_redraw()


func _on_body_exited(body: Node) -> void:
	if body == _hero:
		_hero_inside = false
		_hero = null
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if Engine.is_editor_hint():
		draw_rect(Rect2(-w * 0.5, -h, w, h), Color(accent.r, accent.g, accent.b, 0.55), false, 1.5)
	else:
		# Subtle 2px floor threshold bar so players spot interactive portals without blocking art.
		var alpha := 0.75 if _hero_inside else 0.32
		draw_rect(Rect2(-12.0, -2.0, 24.0, 2.0), Color(accent.r, accent.g, accent.b, alpha))
	if _hero_inside or Engine.is_editor_hint():
		var font := ThemeDB.fallback_font
		var label := "BOLTED FROM THE OTHER SIDE" if bolted() else locked_label if locked() else self.label
		var text_width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var box_w: float = 20.0 + text_width + 14.0
		var prompt_y := -78.0
		var left: float = -box_w * 0.5
		draw_rect(Rect2(left, prompt_y - 12.0, box_w, 17.0), Color(0.04, 0.04, 0.08, 0.9))
		draw_rect(Rect2(left, prompt_y - 12.0, box_w, 17.0), Color(accent.r, accent.g, accent.b, 0.75), false, 1.0)
		var key_rect := Rect2(left + 3.0, prompt_y - 10.0, 16.0, 12.0)
		draw_rect(key_rect, Color(0.9, 0.85, 0.82))
		draw_rect(key_rect, Color(0.22, 0.2, 0.3), false, 1.0)
		# An up arrow: the action is Up (W, the up arrow, the stick or the d-pad).
		var tip := key_rect.position + Vector2(8, 2)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4, 5), tip + Vector2(-4, 5)]), Color(0.04, 0.03, 0.07))
		draw_rect(Rect2(tip + Vector2(-1, 5), Vector2(2, 3)), Color(0.04, 0.03, 0.07))
		var text_pos := Vector2(left + 23.0, prompt_y)
		draw_string(font, text_pos + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.9))
		draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.93, 0.7))
