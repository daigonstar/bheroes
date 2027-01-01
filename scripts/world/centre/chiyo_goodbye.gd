@tool
class_name ChiyoGoodbye
extends MemoryScene
## Bed twelve. Chiyo has been through the cure. Sakura ties the cord back on;
## Chiyo knows her for a moment, and then she is gone. The scene happens once
## and is never replayed.

@export var needs: StringName = &"centre_chiyo_called"
@export var found := PackedStringArray()
@export var tying := PackedStringArray()
@export var knows := PackedStringArray()
@export var last := PackedStringArray()

const CHIYO := "res://assets/npcs/centre_chiyo/anims.json"
const SAKURA := "res://assets/heroes/sakura/anims.json"
const RENJI := "res://assets/heroes/renji/anims.json"


func usable() -> bool:
	var called := Party.has_mark(needs) or (Party.has_mark(ChiyoWalk.BENCH_MARK) and Party.has_mark(ChiyoWalk.CORD))
	return super() and not Engine.is_editor_hint() and called and not Party.has_mark(mark_id)


func play(skip := false) -> void:
	if not Party.has_mark(needs):
		Party.mark(needs)
	await super(skip)


func _process(delta: float) -> void:
	if not Engine.is_editor_hint() and not playing and not usable():
		return
	super(delta)


func _play_out() -> void:
	var chiyo := actor(CHIYO, 84, &"idle")
	if chiyo.sprite_frames.has_animation(&"sit"):
		chiyo.play(&"sit")
	chiyo.modulate = Color(0.74, 0.74, 0.86)
	var sakura := actor(SAKURA, -210, &"run")
	var renji := actor(RENJI, -262, &"idle")
	renji.modulate = Color(0.8, 0.8, 0.88)
	await fade(0.0, 1.4)
	SpriteSheet.keep_step(sakura, 248.0 / 1.5)
	var walk := create_tween()
	walk.tween_property(sakura, ^"position:x", 38.0, 0.1 if _skip else 1.5)
	await walk.finished
	sakura.speed_scale = 1.0
	sakura.play(&"idle")
	await say(found)
	sakura.play(&"interact")
	await wait(0.9)
	await say(tying)
	face(chiyo, true)
	create_tween().tween_property(chiyo, ^"modulate", Color.WHITE, 0.1 if _skip else 2.0)
	sakura.play(&"idle")
	await wait(1.4)
	await say(knows)
	await wait(0.8)
	await say(last)
	# She stops. Nothing plays, nobody speaks.
	chiyo.pause()
	create_tween().tween_property(chiyo, ^"modulate", Color(0.6, 0.6, 0.72), 0.1 if _skip else 3.0)
	Music.stop(2.5)
	await wait(4.0)
