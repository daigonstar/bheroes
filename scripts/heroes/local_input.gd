class_name LocalInput
extends HeroInput
## Player input from the input map. Player one listens to every device.
## (For co-op: give each player a device id and filter events by it.)

func move_axis() -> float:
	return Input.get_axis(&"move_left", &"move_right")

func down_strength() -> float:
	return Input.get_action_strength(&"move_down")

func is_held(action: StringName) -> bool:
	return Input.is_action_pressed(action)

func just_pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)
