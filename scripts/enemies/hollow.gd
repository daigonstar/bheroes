class_name Hollow
extends Node2D
## A Hollow: a living shell whose mind was taken in the Hollowing. Not an
## enemy and can't be hurt. It stands in the rain repeating the last thing it
## was saying; the line shows when the hero comes close. A side quest can wake one
## (see QuestGiver).

@export_file("*.json") var sprite_sheet := "res://assets/enemies/hollow/anims.json"
@export_multiline var line := "—don't forget your umbrella, it's going to—"
@export var hear_range := 90.0
@export var repeat_every := 4.0
@export var face_left := false
## Which of the three Hollow looks to wear (idle, idle_b, idle_c on the sheet).
@export var anim: StringName = &"idle"
## For a Hollow who wears a townsperson's sheet: takes the colour out of them.
## It comes back when they wake.
@export var drained := false

## True once a side quest has given them their memory back (QuestGiver).
var awake := false

var _t := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var label: Label = $Line


func _ready() -> void:
	add_to_group(&"hollow")
	var sheet := SpriteSheet.load_sheet(sprite_sheet)
	if sheet:
		sheet.apply_to(sprite)
		sprite.scale = Vector2.ONE * sheet.scale  # a stand-in borrowed from somebody taller
		sprite.play(anim if sheet.frames.has_animation(anim) else &"idle")
	sprite.flip_h = face_left
	sprite.self_modulate = Color(0.8, 0.8, 0.9)
	if drained:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/drained.gdshader")
		sprite.material = mat
	label.text = line
	label.scale = Vector2.ONE / scale  # a child's words are as big as anybody's
	label.position.x *= label.scale.x
	label.modulate.a = 0.0
	_t = randf() * repeat_every


## Give them back to themselves: no more flicker, no line cut off mid-word.
func wake(new_line: String) -> void:
	awake = true
	line = new_line
	if not is_node_ready():  # woken on an earlier visit, before this one has loaded
		await ready
	label.text = new_line
	_t = 0.0
	sprite.self_modulate = Color(1.0, 0.96, 0.9)
	if drained:
		create_tween().tween_method(func(v: float) -> void: (sprite.material as ShaderMaterial).set_shader_parameter(&"drained", v), 1.0, 0.0, 2.5)


func _process(delta: float) -> void:
	label.visible = not StoryScene.showing
	_t = fmod(_t + delta, repeat_every)
	var near := false
	for h in get_tree().get_nodes_in_group(&"hero"):
		if (h as Node2D).global_position.distance_to(global_position) < hear_range:
			near = true
	# The line fades in, holds, cuts off mid-word, and starts again.
	var a := 0.0
	if near:
		a = clampf(_t * 4.0, 0.0, 1.0) * (1.0 if _t < repeat_every * 0.8 else 0.0)
	if awake:
		label.modulate.a = move_toward(label.modulate.a, 1.0 if near and line != "" else 0.0, delta * 4.0)
		return
	label.modulate.a = move_toward(label.modulate.a, a, delta * 6.0)
	# A flicker in the neural jack.
	sprite.self_modulate = Color(0.8, 0.8, 0.9) if int(_t * 7.0) % 9 != 0 else Color(0.85, 0.7, 1.0)
