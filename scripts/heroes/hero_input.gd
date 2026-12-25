class_name HeroInput
extends RefCounted
## Where a hero's commands come from. LocalInput reads the keyboard and pads;
## tests use ScriptedInput, and co-op later gives each player their own
## LocalInput bound to one device.

func move_axis() -> float:
	return 0.0

func is_held(_action: StringName) -> bool:
	return false

## How far down is held, 0 to 1. A stick can be part way.
func down_strength() -> float:
	return 1.0 if is_held(&"move_down") else 0.0

func just_pressed(_action: StringName) -> bool:
	return false

## Called once at the end of every physics frame.
func end_frame() -> void:
	pass
