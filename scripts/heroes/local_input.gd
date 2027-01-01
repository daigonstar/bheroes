class_name LocalInput
extends HeroInput
## Player input from the input map. Player one listens to every device.
## (For co-op: give each player a device id and filter events by it.)
##
## Godot only calls an action "just pressed" when nothing else was already
## holding it down. A trigger that doesn't spring all the way back, or a stuck
## Shift key, would keep the dash held for good, and RT would do nothing for any
## hero. So every key, button and trigger of the actions below is also watched on
## its own: a fresh pull counts, whatever the others are doing.

const WATCHED: Array[StringName] = [&"jump", &"attack_light", &"attack_heavy", &"dash", &"dodge",
	&"super", &"switch_hero", &"use_item", &"cycle_item"]
## How far a trigger has to be pulled to count, from wherever it rests.
const PULL := 0.3
## How far it has to move back before it can be pulled again, and forward from there.
const TRAVEL := 0.25

## The last physics frame that was looked at.
var _frame := -10
## The actions with a fresh press in that frame.
var _fresh := {}
## For each InputEvent of a watched action: is it down, and the lowest it has been
## since it was let go (or the highest, while it's down).
var _down := {}
var _mark := {}


func move_axis() -> float:
	return Input.get_axis(&"move_left", &"move_right")

func down_strength() -> float:
	return Input.get_action_strength(&"move_down")

func is_held(action: StringName) -> bool:
	return Input.is_action_pressed(action)

func just_pressed(action: StringName) -> bool:
	_look()
	return Input.is_action_just_pressed(action) or _fresh.has(action)


## Once per physics frame: what has been pressed since the last one.
func _look() -> void:
	var now := Engine.get_physics_frames()
	if now == _frame:
		return
	# After a pause or a cutscene, a button that is already down isn't a new press.
	var missed := now != _frame + 1
	_frame = now
	_fresh.clear()
	for action in WATCHED:
		var known := missed or Input.is_action_just_pressed(action)
		for event in InputMap.action_get_events(action):
			if _pressed_now(event, known) and not known:
				_fresh[action] = true


## Whether this key, button or trigger went down just now. known: don't wait for
## the full travel, it has been counted already.
func _pressed_now(event: InputEvent, known: bool) -> bool:
	var value := _value(event)
	var was_down: bool = _down.get(event, false)
	var mark: float = _mark.get(event, value)
	if was_down:
		mark = maxf(mark, value)
		if value < PULL or value <= mark - TRAVEL:
			_down[event] = false
			mark = value
	else:
		mark = minf(mark, value)
		if value >= PULL and (known or value >= mark + TRAVEL):
			_down[event] = true
			_mark[event] = value
			return true
	_mark[event] = mark
	return false


## How far down it is, 0 to 1.
func _value(event: InputEvent) -> float:
	var device := maxi(event.device, 0)
	if event is InputEventJoypadMotion:
		return maxf(Input.get_joy_axis(device, event.axis) * signf(event.axis_value), 0.0)
	if event is InputEventJoypadButton:
		return 1.0 if Input.is_joy_button_pressed(device, event.button_index) else 0.0
	if event is InputEventMouseButton:
		return 1.0 if Input.is_mouse_button_pressed(event.button_index) else 0.0
	if event is InputEventKey:
		var down := Input.is_physical_key_pressed(event.physical_keycode) if event.physical_keycode != KEY_NONE \
			else Input.is_key_pressed(event.keycode)
		return 1.0 if down else 0.0
	return 0.0
