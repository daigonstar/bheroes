class_name HeroInput
extends RefCounted
## Where a hero's commands come from. LocalInput reads the keyboard and pads;
## tests use ScriptedInput, and co-op later gives each player their own
## LocalInput bound to one device.

func move_axis() -> float:
	return 0.0

func is_held(_action: StringName) -> bool:
	return false

func just_pressed(_action: StringName) -> bool:
	return false

## Called once at the end of every physics frame.
func end_frame() -> void:
	pass
