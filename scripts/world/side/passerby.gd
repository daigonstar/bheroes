@tool
class_name Passerby
extends Node2D
## Somebody standing in a stage, drawn in 2D beside the hero, who is only there
## for part of the story. Put a TalkSpot or a StoryScene on them if they talk.
## (In a side area that has rooms to stand in, use a HubNpc: it's drawn in 3D.)

const FLASH_SHADER := preload("res://shaders/hit_flash.gdshader")

## Their folder in assets/npcs/ (or heroes, or enemies).
@export var sheet_id := "":
	set(v):
		sheet_id = v
		queue_redraw()
@export var anim: StringName = &"idle"
@export var flip := false
## There from this mark, mission or quest on. Empty: from the start.
@export var appears_after: StringName = &""
## Gone again from this one on. Empty: they stay.
@export var gone_after: StringName = &""

var sprite := AnimatedSprite2D.new()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	z_index = 2
	var path := StoryScene.sheet_path(sheet_id)
	if path == "":
		return
	var sheet := SpriteSheet.load_sheet(path)
	sheet.apply_to(sprite)
	var mat := ShaderMaterial.new()
	mat.shader = FLASH_SHADER
	mat.set_shader_parameter(&"rim_color", StoryScene.RIM)
	sprite.material = mat
	sprite.scale = Vector2(-sheet.scale if flip else sheet.scale, sheet.scale)
	add_child(sprite)
	sprite.play(anim)
	_process(0.0)


func here() -> bool:
	return (appears_after == &"" or Party.happened(appears_after)) and (gone_after == &"" or not Party.happened(gone_after))


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		visible = here()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-10, -60, 20, 60), Color(0.8, 0.9, 0.6, 0.5))
		StageDraw.label(self, Vector2(-20, -66), "%s (%s)" % [name, sheet_id], Color(0.8, 0.9, 0.6))
