@tool
class_name ButtonMap
extends RefCounted
## Which key and controller button does what, and the player's own changes to it
## (the Controls screen, scripts/ui/menu/controls_page.gd). The defaults are the
## ones in Project Settings > Input Map. Settings keeps the changes in
## user://settings.cfg. Guide: docs/dev/controls.md.
##
## Every prompt in the game asks here what to show (glyph, word), so it always
## names the button the player really has to press.
##
## Menus have their own actions (ui_*, menu_*), which never change. So nobody can
## lock themselves out of the menu that would put it right.

## Each action has two keys (or mouse buttons) and one controller button.
enum Slot { KEY, KEY_2, PAD }

## What can be changed, in the order the screen lists it.
const ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
	&"jump", &"attack_light", &"attack_heavy", &"dash", &"dodge", &"guard", &"super",
	&"switch_hero", &"use_item", &"cycle_item", &"map"]
const NAMES := {
	&"move_left": "Move left", &"move_right": "Move right", &"move_up": "Up, talk, go in", &"move_down": "Down, crouch",
	&"jump": "Jump", &"attack_light": "Light attack", &"attack_heavy": "Heavy attack", &"dash": "Special, dash",
	&"dodge": "Dodge", &"guard": "Guard", &"super": "Super", &"switch_hero": "Switch hero",
	&"use_item": "Use item", &"cycle_item": "Next item", &"map": "Map",
}
## These always pause the game (or belong to the console), so nothing else can have them.
const KEPT_KEYS: Array[Key] = [KEY_ESCAPE, KEY_META, KEY_NONE]
## Mouse buttons that can be used: [picture, name]. The wheel can't be held down.
const MOUSE := {
	MOUSE_BUTTON_LEFT: ["mouse_left", "Left click"], MOUSE_BUTTON_RIGHT: ["mouse_right", "Right click"],
	MOUSE_BUTTON_MIDDLE: ["mouse_wheel", "Wheel click"], MOUSE_BUTTON_XBUTTON1: ["", "M4"], MOUSE_BUTTON_XBUTTON2: ["", "M5"],
}
const KEPT_BUTTONS: Array[JoyButton] = [JOY_BUTTON_START, JOY_BUTTON_GUIDE]
## The left stick always moves.
const MOVE_AXES: Array[JoyAxis] = [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]
const SECTION := "controls"

const KEY_ART := {
	KEY_SPACE: "key_space", KEY_SHIFT: "key_shift", KEY_TAB: "key_tab", KEY_ENTER: "key_enter",
	KEY_UP: "key_up", KEY_DOWN: "key_down", KEY_LEFT: "key_left", KEY_RIGHT: "key_right",
}
## Keys whose own name is too long for a keycap, or hard to read.
const KEY_WORDS := {
	KEY_SEMICOLON: ";", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/", KEY_BACKSLASH: "\\", KEY_APOSTROPHE: "'",
	KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]", KEY_MINUS: "-", KEY_EQUAL: "=", KEY_QUOTELEFT: "`",
	KEY_CAPSLOCK: "Caps", KEY_BACKSPACE: "Back", KEY_DELETE: "Del", KEY_INSERT: "Ins", KEY_PAGEUP: "PgUp", KEY_PAGEDOWN: "PgDn",
	KEY_SCROLLLOCK: "ScrLk", KEY_NUMLOCK: "NumLk", KEY_PRINT: "PrtSc",
	KEY_KP_ENTER: "KpEnt", KEY_KP_ADD: "Kp+", KEY_KP_SUBTRACT: "Kp-", KEY_KP_MULTIPLY: "Kp*", KEY_KP_DIVIDE: "Kp/", KEY_KP_PERIOD: "Kp.",
}
## [picture, name in a sentence]
const BUTTONS := {
	JOY_BUTTON_A: ["pad_a", "A"], JOY_BUTTON_B: ["pad_b", "B"], JOY_BUTTON_X: ["pad_x", "X"], JOY_BUTTON_Y: ["pad_y", "Y"],
	JOY_BUTTON_LEFT_SHOULDER: ["pad_lb", "LB"], JOY_BUTTON_RIGHT_SHOULDER: ["pad_rb", "RB"],
	JOY_BUTTON_LEFT_STICK: ["pad_l3", "L3"], JOY_BUTTON_RIGHT_STICK: ["pad_r3", "R3"],
	JOY_BUTTON_BACK: ["pad_back", "Select"], JOY_BUTTON_START: ["pad_start", "Start"],
	JOY_BUTTON_DPAD_UP: ["pad_dpad_up", "D-pad up"], JOY_BUTTON_DPAD_DOWN: ["pad_dpad_down", "D-pad down"],
	JOY_BUTTON_DPAD_LEFT: ["pad_dpad_left", "D-pad left"], JOY_BUTTON_DPAD_RIGHT: ["pad_dpad_right", "D-pad right"],
}
## The same for triggers and the right stick: [axis, direction].
const AXES := {
	[JOY_AXIS_TRIGGER_LEFT, 1]: ["pad_lt", "LT"], [JOY_AXIS_TRIGGER_RIGHT, 1]: ["pad_rt", "RT"],
	[JOY_AXIS_RIGHT_X, -1]: ["pad_rstick_left", "Right stick left"], [JOY_AXIS_RIGHT_X, 1]: ["pad_rstick_right", "Right stick right"],
	[JOY_AXIS_RIGHT_Y, -1]: ["pad_rstick_up", "Right stick up"], [JOY_AXIS_RIGHT_Y, 1]: ["pad_rstick_down", "Right stick down"],
}

## {action: [key, second key, controller]}: an InputEvent each, or null.
static var _table := {}


# --- What is set now ----------------------------------------------------

static func event_of(action: StringName, slot: Slot) -> InputEvent:
	return _rows()[action][slot]


## The one to show in a prompt: its first key, or its controller button.
static func main_event(action: StringName, pad: bool) -> InputEvent:
	if not ACTIONS.has(action):
		for event in InputMap.action_get_events(action):
			if is_pad(event) == pad:
				return event
		return null
	var row: Array = _rows()[action]
	return row[Slot.PAD] if pad else (row[Slot.KEY] if row[Slot.KEY] else row[Slot.KEY_2])


## Is this key or button doing one of the player's actions?
static func in_use(event: InputEvent) -> bool:
	return not _owner(code(event)).is_empty()


static func changed(action: StringName) -> bool:
	return _codes(_rows()[action]) != _codes(_defaults(action))


# --- Changing it --------------------------------------------------------

## The key or button somebody pressed, ready to be given to an action. Null when
## it can't be used for that column.
static func usable(event: InputEvent, slot: Slot) -> InputEvent:
	return _from_code(code(event), slot)


## Gives an action this key or button. If another action had it, the two swap.
## Returns that other action, or &"".
static func assign(action: StringName, slot: Slot, event: InputEvent) -> StringName:
	var rows := _rows()
	var had: InputEvent = rows[action][slot]
	var from := _owner(code(event))
	rows[action][slot] = _from_code(code(event), slot)
	var other: StringName = &""
	if not from.is_empty() and from != [action, slot]:
		rows[from[0]][from[1]] = had
		other = from[0] if from[0] != action else &""
	apply()
	return other


## Takes a key off an action that has another one. Says whether it did.
static func clear(action: StringName, slot: Slot) -> bool:
	if not can_clear(action, slot):
		return false
	_rows()[action][slot] = null
	apply()
	return true


static func can_clear(action: StringName, slot: Slot) -> bool:
	var row: Array = _rows()[action]
	return slot != Slot.PAD and row[Slot.KEY] != null and row[Slot.KEY_2] != null


static func reset() -> void:
	_table.clear()
	apply()


## Puts the table into Godot's input map, which is what the game listens to.
static func apply() -> void:
	for action in ACTIONS:
		var row: Array = _rows()[action]
		if row[Slot.KEY] == null:  # the only key goes in the first column
			row[Slot.KEY] = row[Slot.KEY_2]
			row[Slot.KEY_2] = null
		Input.action_release(action)  # or a key that is down right now would stay down
		InputMap.action_erase_events(action)
		for event: InputEvent in row + _sticks(action):
			if event:
				InputMap.action_add_event(action, event)
	# P pauses too, until it is wanted for something else. Esc always does.
	InputMap.action_erase_events(&"pause")
	for event in _project_events(&"pause"):
		if not in_use(event):
			InputMap.action_add_event(&"pause", event)


# --- Keeping it ---------------------------------------------------------

## Only what was changed is kept, so that a better default still reaches everybody else.
static func save_to(cfg: ConfigFile) -> void:
	for action in ACTIONS:
		if changed(action):
			cfg.set_value(SECTION, action, _codes(_rows()[action]))


static func load_from(cfg: ConfigFile) -> void:
	_table.clear()
	var rows := _rows()
	var taken := {}
	var own: Array[StringName] = []
	for action in ACTIONS:
		var kept: Variant = cfg.get_value(SECTION, action, false)
		if not (kept is PackedStringArray and kept.size() == Slot.size()):
			continue
		own.append(action)
		for slot: int in Slot.values():
			rows[action][slot] = null if taken.has(kept[slot]) else _from_code(kept[slot], slot)
			if rows[action][slot]:
				taken[kept[slot]] = true
	# An update may have put something new on a button the player already uses: theirs wins.
	for action in ACTIONS:
		if not own.has(action):
			for slot: int in Slot.values():
				if taken.has(code(rows[action][slot])):
					rows[action][slot] = null
	apply()


# --- For prompts --------------------------------------------------------

## The picture for an action's button, and what to print on it:
## [file name in assets/ui/ui_glyphs/, letters].
static func glyph(action: StringName, pad: bool) -> Array:
	return glyph_of(main_event(action, pad))


static func glyph_of(event: InputEvent) -> Array:
	if event is InputEventKey:
		if event.physical_keycode == KEY_ESCAPE:
			return ["key_esc", ""]
		if KEY_ART.has(event.physical_keycode):
			return [KEY_ART[event.physical_keycode], ""]
		var name := word_of(event)
		return ["key_blank" if name.length() <= 2 else "key_wide", name]
	var look := _look(event)
	return [look[0], ""] if look[0] != "" else ["key_blank", look[1]]


## The button's name for a sentence: "Q", "RB".
static func word(action: StringName, pad: bool) -> String:
	return word_of(main_event(action, pad))


## Both of them, for text that stays up whatever is being used: "Q / RB".
static func words(action: StringName) -> String:
	return "%s / %s" % [word(action, false), word(action, true)]


static func word_of(event: InputEvent) -> String:
	if not event is InputEventKey:
		return _look(event)[1]
	var key := _on_this_keyboard(event.physical_keycode)
	return KEY_WORDS.get(key, OS.get_keycode_string(key).replace("Kp ", "Kp").left(6))  # six letters fit a wide keycap


## Draws the "press Up" keycap. It's an arrow while an up arrow or the stick does
## it, and the player's own key otherwise.
static func draw_up(on: CanvasItem, cap: Rect2) -> void:
	_draw_arrow_cap(on, cap, &"move_up", 1.0)


## The same for Down.
static func draw_down(on: CanvasItem, cap: Rect2) -> void:
	_draw_arrow_cap(on, cap, &"move_down", -1.0)


## dir: 1 points up, -1 points down.
static func _draw_arrow_cap(on: CanvasItem, cap: Rect2, action: StringName, dir: float) -> void:
	var ink := Color(0.04, 0.03, 0.07)
	on.draw_rect(cap, Color(0.9, 0.85, 0.82))
	on.draw_rect(cap, Color(0.22, 0.2, 0.3), false, 1.0)
	if _is_arrow(action):
		var tip := cap.position + Vector2(8, 2 if dir > 0.0 else 10)
		on.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(4, 5 * dir), tip + Vector2(-4, 5 * dir)]), ink)
		on.draw_rect(Rect2(tip + Vector2(-1, 5 if dir > 0.0 else -8), Vector2(2, 3)), ink)
		return
	var name := word(action, false)
	on.draw_string(ThemeDB.fallback_font, cap.position + Vector2(0, 9), name, HORIZONTAL_ALIGNMENT_CENTER, cap.size.x, 8 if name.length() <= 2 else 5, ink)


static func up_is_arrow() -> bool:
	return _is_arrow(&"move_up")


static func _is_arrow(action: StringName) -> bool:
	if Engine.is_editor_hint() or GameFeel.using_pad:
		return true
	var key := KEY_DOWN if action == &"move_down" else KEY_UP
	return _rows()[action].any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == key)


## "UP", or the player's own key for it.
static func up_word() -> String:
	return "UP" if up_is_arrow() else word(&"move_up", false).to_upper()


# --- Inside -------------------------------------------------------------

static func _rows() -> Dictionary:
	if _table.is_empty():
		for action in ACTIONS:
			_table[action] = _defaults(action)
	return _table


static func _project_events(action: StringName) -> Array:
	return ProjectSettings.get_setting("input/" + action)["events"]


static func _defaults(action: StringName) -> Array:
	var keys: Array = []
	var pad: InputEvent = null
	for event: InputEvent in _project_events(action):
		if not is_pad(event):
			keys.append(event)
		elif pad == null and not _is_stick(event):
			pad = event
	keys.resize(2)
	return keys + [pad]


static func _sticks(action: StringName) -> Array:
	return _project_events(action).filter(_is_stick)


static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func _is_stick(event: InputEvent) -> bool:
	return event is InputEventJoypadMotion and event.axis in MOVE_AXES


static func _owner(wanted: String) -> Array:
	if wanted != "":
		for action in ACTIONS:
			for slot: int in Slot.values():
				if code(_rows()[action][slot]) == wanted:
					return [action, slot]
	return []


static func _codes(row: Array) -> PackedStringArray:
	return PackedStringArray(row.map(code))


## A key or button as text: "key 65", "mouse 1", "button 0", "axis 5 1".
static func code(event: InputEvent) -> String:
	if event is InputEventKey:
		return "key %d" % (event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode)
	if event is InputEventMouseButton:
		return "mouse %d" % event.button_index
	if event is InputEventJoypadButton:
		return "button %d" % event.button_index
	if event is InputEventJoypadMotion:
		return "axis %d %d" % [event.axis, -1 if event.axis_value < 0.0 else 1]
	return ""


## Back again. Null if it's damaged, kept for something else, or for the other device.
static func _from_code(text: String, slot: Slot) -> InputEvent:
	var parts := text.split(" ")
	if parts.size() < 2 or (parts[0] in ["key", "mouse"]) == (slot == Slot.PAD) or not parts[1].is_valid_int():
		return null
	var number := int(parts[1])
	match parts[0]:
		"key":
			if number in KEPT_KEYS or number < 0:
				return null
			var key := InputEventKey.new()
			key.physical_keycode = number as Key
			return key
		"mouse":
			if not MOUSE.has(number):
				return null
			var click := InputEventMouseButton.new()
			click.button_index = number as MouseButton
			return click
		"button":
			if number in KEPT_BUTTONS or number < 0 or number >= JOY_BUTTON_MAX:
				return null
			var button := InputEventJoypadButton.new()
			button.button_index = number as JoyButton
			return button
		"axis":
			if parts.size() < 3 or not AXES.has([number, int(parts[2])]):
				return null
			var axis := InputEventJoypadMotion.new()
			axis.axis = number as JoyAxis
			axis.axis_value = float(parts[2])
			return axis
	return null


static func _look(event: InputEvent) -> Array:
	if event is InputEventMouseButton:
		return MOUSE.get(event.button_index, ["", "?"])
	if event is InputEventJoypadButton:
		return BUTTONS.get(event.button_index, ["", "B%d" % event.button_index])
	if event is InputEventJoypadMotion:
		return AXES.get([int(event.axis), -1 if event.axis_value < 0.0 else 1], ["", "?"])
	return ["", "-"]


## Keys are kept by where they are, so WASD stays under the same fingers on every
## keyboard. This is the letter printed there.
static func _on_this_keyboard(key: Key) -> Key:
	# Only letters and signs move about; asking about the number pad gives its other names.
	if key >= 128 or DisplayServer.get_name() == "headless" or not OS.get_name() in ["Windows", "macOS", "Linux"]:
		return key
	var printed := DisplayServer.keyboard_get_keycode_from_physical(key)
	return printed if printed != KEY_NONE else key
