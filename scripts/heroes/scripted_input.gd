class_name ScriptedInput
extends HeroInput
## Input driven from code, for tests and demos.

var axis := 0.0
var held := {}
var _pressed := {}


func press(action: StringName) -> void:
	held[action] = true
	_pressed[action] = true

func release(action: StringName) -> void:
	held.erase(action)

func tap(action: StringName) -> void:
	_pressed[action] = true

func move_axis() -> float:
	return axis

func is_held(action: StringName) -> bool:
	return held.has(action)

func just_pressed(action: StringName) -> bool:
	return _pressed.has(action)

func end_frame() -> void:
	_pressed.clear()
