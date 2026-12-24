@tool
class_name ChiyoMemory
extends MemoryScene
## The bench, and what Sakura remembers sitting on it: the plum tree at
## Kurogane House, blistered hands, and Chiyo tying a cord. It says nothing
## about why Sakura left home: that belongs to Chapter 4b.

@export var garden := PackedStringArray()
@export var tying := PackedStringArray()
@export var promise := PackedStringArray()
## The ChiyoWalk node: the memory waits until she has reached the bench.
@export var chiyo: NodePath

const YOUNG := "res://assets/npcs/centre_chiyo_young/anims.json"
const CHILD := "res://assets/npcs/centre_sakura_child/anims.json"


func usable() -> bool:
	return super() and not Engine.is_editor_hint() and not Party.has_mark(mark_id) and _she_is_here()


func _she_is_here() -> bool:
	var walk := get_node_or_null(chiyo) as ChiyoWalk
	return walk != null and walk.at_bench()


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and not playing and not usable():
		return
	super(delta)


func _play_out() -> void:
	_level.rain.visible = false
	var child := actor(CHILD, 34, &"idle", true)
	var woman := actor(YOUNG, -250, &"walk")
	wash(Color(1.0, 0.8, 0.62, 0.13), 0.0)
	_petals()
	await fade(0.0, 1.4)
	await wait(0.8)
	var walk := create_tween()
	walk.tween_property(woman, ^"position:x", -8.0, 0.1 if _skip else 2.6)
	await walk.finished
	woman.play(&"idle")
	await say(garden)
	woman.play(&"talk")
	child.play(&"talk")  # holding her hand out for the cord
	await wait(0.6)
	await say(tying)
	_cord(child)
	await wait(1.0)
	woman.play(&"idle")
	await say(promise)
	await wait(1.0)


## Plum petals coming down.
func _petals() -> void:
	var p := CPUParticles2D.new()
	p.amount = 26
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = Vector2(0, -190)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(330, 10)
	p.direction = Vector2(-0.4, 1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 24.0
	p.initial_velocity_max = 46.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 2.0
	p.color = Color(1.0, 0.72, 0.84)
	_stage.add_child(p)


## The cord round her wrist: a thin band of plum red.
func _cord(child: AnimatedSprite2D) -> void:
	var cord := ColorRect.new()
	cord.color = Color(0.8, 0.2, 0.42)
	cord.size = Vector2(2, 4)
	cord.position = child.position + Vector2(-9, -30)
	_stage.add_child(cord)
