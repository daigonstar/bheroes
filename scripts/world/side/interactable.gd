@tool
class_name Interactable
extends Area2D
## Something the hero can stand at and use with Up: the shared part of
## QuestGiver, QuestLamp and MemoryScene. It shows the prompt and calls _use().

@export var prompt := "TALK"
@export var size := Vector2(36, 56):
	set(v):
		size = v.max(Vector2(16, 16))
		_rebuild()
@export var accent := Color(1.0, 0.72, 0.35)
## Isn't there until this mark has been left. Empty: always there.
@export var appears_after: StringName = &""

var _hero: HeroController
var _shape: CollisionShape2D


var _scene_on := false  # so the prompt is redrawn when a cutscene starts or ends


func _ready() -> void:
	z_index = 30  # the prompt sits over people and their speech
	collision_layer = 0
	collision_mask = 2  # hero body layer
	monitorable = false
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _shape == null:
		_shape = CollisionShape2D.new()
		add_child(_shape)
	var rect := RectangleShape2D.new()
	rect.size = size
	_shape.shape = rect
	_shape.position = Vector2(0, -size.y * 0.5)
	queue_redraw()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if visible != present():
		visible = not visible
	if _hero and _scene_on != StoryScene.showing:  # no prompts over a cutscene
		_scene_on = StoryScene.showing
		queue_redraw()
	if visible and not StoryScene.showing and _hero and _hero.state == HeroController.State.MOVE and _hero.is_on_floor() \
			and usable() and Input.is_action_just_pressed(&"move_up"):
		use()


func present() -> bool:
	return appears_after == &"" or Party.has_mark(appears_after)


## Whether Up does anything right now. Change it in the script that extends this.
func usable() -> bool:
	return true


## How high the prompt floats.
func prompt_y() -> float:
	return -84.0


## Do the thing. Safe to call from tests.
func use() -> void:
	if _hero:
		_hero.velocity.x = 0.0
		_hero.play_action(&"interact")
	_use()
	queue_redraw()


func _use() -> void:
	pass


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_hero = body
		queue_redraw()


func _on_body_exited(body: Node) -> void:
	if body == _hero:
		_hero = null
		queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size.x * 0.5, -size.y, size.x, size.y), Color(accent, 0.7), false, 1.0)
		StageDraw.label(self, Vector2(-size.x * 0.5, -size.y - 26), String(name), accent)
	if (_hero and usable() and not StoryScene.showing) or Engine.is_editor_hint():
		draw_prompt(self, prompt if Engine.is_editor_hint() else Party.with_names(prompt), prompt_y(), accent)


## The "press Up" box, centred over the node, with a custom action icon.
static func draw_prompt(on: CanvasItem, text: String, y: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var icon := InteractIcons.get_icon(InteractIcons.interactable_icon(text))
	var icon_w := 14.0 if icon else 0.0
	var w := icon_w + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 32.0
	var left := roundf(-w * 0.5)
	on.draw_rect(Rect2(left, y - 12.0, w, 17.0), Color(0.04, 0.04, 0.08, 0.9))
	on.draw_rect(Rect2(left, y - 12.0, w, 17.0), Color(color, 0.75), false, 1.0)
	var x := left + 3.0
	if icon:
		on.draw_texture_rect(icon, Rect2(x, y - 10.0, 12.0, 12.0), false)
		x += icon_w
	on.draw_rect(Rect2(x, y - 10.0, 16.0, 12.0), Color(0.9, 0.85, 0.82))
	# An up arrow: the action is Up (W, the up arrow, the stick or the d-pad).
	var tip := Vector2(x + 8.0, y - 8.0)
	on.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4, 5), tip + Vector2(-4, 5)]), Color(0.04, 0.03, 0.07))
	on.draw_rect(Rect2(tip + Vector2(-1, 5), Vector2(2, 3)), Color(0.04, 0.03, 0.07))
	on.draw_string(font, Vector2(x + 21.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.93, 0.7))
