class_name LessonGuide
extends Node2D
## The tutorial: watches what the hero does, shows the Lesson under it that is
## useful right now, and remembers what has been learned (Party.mark
## "lesson/<name>"), so nothing is explained twice. It never stops the game.
## Doing something before its lesson comes up counts too.
##
## It is off once the stage's mission is finished, and when Hints are off
## (Options on the title screen). Guide: docs/dev/tutorial.md.

const GROUP := &"lesson_guide"
const GLYPH_DIR := "res://assets/ui/ui_glyphs/"
const FONT := preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const FONT_SIZE := 15
const GLYPH_HEIGHT := 17.0
## Real seconds the slow moment lasts at most, and how slow it is.
const SLOW_TIME := 1.3
const SLOW := 0.3
## Hits it takes to learn the light attack: enough to see the combo.
const COMBO_HITS := 3
const RUN_TO_LEARN := 140.0
const CLOSE := 150.0
const HURT_BELOW := 0.6

## The pictures for each button: [controller, keyboard, letter on the key].
const GLYPHS := {
	&"move_left": ["pad_lstick_h", "key_blank", "A"], &"move_right": ["", "key_blank", "D"],
	&"move_up": ["pad_dpad_up", "key_up", ""], &"move_down": ["pad_dpad_down", "key_down", ""],
	&"jump": ["pad_a", "key_space", ""], &"attack_light": ["pad_x", "key_blank", "J"], &"attack_heavy": ["pad_y", "key_blank", "L"],
	&"dash": ["pad_rt", "key_shift", ""], &"dodge": ["pad_b", "key_blank", "O"], &"guard": ["pad_lb", "key_blank", "U"],
	&"super": ["pad_lt", "key_blank", "H"], &"use_item": ["pad_r3", "key_blank", "E"], &"map": ["pad_back", "key_blank", "M"],
	&"pause": ["pad_start", "key_esc", ""],
}
## Which lessons put which controls in the row at the bottom of the screen.
const CONTROLS := {
	"MOVE": ["move"], "JUMP": ["jump"], "LIGHT": ["light"], "HEAVY": ["heavy"], "DASH": ["dash", "shield", "gate"], "DODGE": ["dodge"],
	"GUARD": ["guard"], "SUPER": ["super"], "ITEM": ["item"], "NEXT": ["item"], "MAP": ["map"],
}

## Everything on the row at the bottom shows once the hero is this far along.
@export var ends_at := 3200.0
## Keep the HUD control row unfiltered (used in the bunker hub).
@export var show_all_controls := false

## The lesson showing now.
var current: Lesson
var hero: HeroController

var _lessons: Array[Lesson] = []
var _front: Control
var _met := {}  # what has been shown or passed so far
var _alpha := 0.0
var _shown: Lesson
var _run := 0.0
var _last_x := 0.0
var _hits := 0
var _using_pad := false
var _slow_left := 0.0
var _slowed := {}
var _pictures := {}


func _ready() -> void:
	# Run even when paused so prompts clear immediately when a panel or menu opens.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	for child in get_children():
		if child is Lesson:
			_lessons.append(child)
	var layer := CanvasLayer.new()
	layer.layer = 2  # over the world, under the HUD
	add_child(layer)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_prompt)
	layer.add_child(_front)
	Party.consumable_used.connect(func(_item: ConsumableData, _who: StringName) -> void: learn("item"))


func _exit_tree() -> void:
	_end_slow()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.45):
		_using_pad = true
	elif event is InputEventKey:
		_using_pad = false


static func learned(what: String) -> bool:
	return Party.has_mark(StringName("lesson/" + what))


## They've got it: don't show this one again.
func learn(what: String) -> void:
	if active() and not learned(what):
		Party.mark(StringName("lesson/" + what))
		if current and current.teaches == what:
			Sfx.play(&"ui_accept")


## Is there still a tutorial here?
func active() -> bool:
	return Settings.hints and not StoryBeat.mission_over(self)


## Whether the row at the bottom of the screen shows this control yet.
func shows_control(control: String) -> bool:
	if show_all_controls or not active() or not CONTROLS.has(control) or learned("done"):
		return true
	return CONTROLS[control].any(func(what: String) -> bool: return learned(what) or _met.has(what))


func _physics_process(delta: float) -> void:
	hero = get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null or not active() or get_tree().paused:
		current = null
		return
	_connect_hero()
	if not StoryScene.showing:
		_watch(delta)
	current = _pick()
	if current:
		_met[current.teaches] = true
		if current.slow_down and not _slowed.has(current.teaches):
			_slowed[current.teaches] = true
			_slow_left = SLOW_TIME


func _process(delta: float) -> void:
	if get_tree().paused:
		current = null
		_alpha = move_toward(_alpha, 0.0, delta * 6.0)
		_front.queue_redraw()
		return
	if _slow_left > 0.0:
		_slow_left -= delta / maxf(Engine.time_scale, 0.01)
		if current == null or not current.slow_down or _slow_left <= 0.0:
			_end_slow()
		elif not GameFeel.is_frozen():
			Engine.time_scale = SLOW
	if current:
		_shown = current
	_alpha = move_toward(_alpha, 1.0 if current else 0.0, delta / maxf(Engine.time_scale, 0.01) * 6.0)
	_front.queue_redraw()


func _end_slow() -> void:
	if _slow_left > 0.0 or is_equal_approx(Engine.time_scale, SLOW):
		_slow_left = 0.0
		if not GameFeel.is_frozen():
			Engine.time_scale = 1.0


# ------------------------------------------------------------------ what the hero does

func _connect_hero() -> void:
	if not hero.hit_landed.is_connected(_on_hit):
		hero.hit_landed.connect(_on_hit)
		hero.parried.connect(learn.bind("guard"))
		hero.aegis_broken.connect(_on_shield_broken)
		_last_x = hero.global_position.x


func _on_hit(_target: Node, _hit: HitInfo) -> void:
	var move := hero.current_attack
	if move == null:
		return
	if move.id in [hero.hero.ground_heavy, hero.hero.air_heavy, hero.hero.up_heavy]:
		learn("heavy")
	elif hero.state == HeroController.State.ATTACK:
		_hits += 1
		if _hits >= COMBO_HITS:
			learn("light")


func _on_shield_broken() -> void:
	if hero.state in [HeroController.State.DASH, HeroController.State.ATTACK]:
		learn("shield")


func _watch(_delta: float) -> void:
	var at := hero.global_position
	var step := absf(at.x - _last_x)
	_last_x = at.x
	if step < 20.0:  # not a door or a respawn
		_run += step
	if _run > RUN_TO_LEARN:
		learn("move")
	if not hero.is_on_floor() and hero.velocity.y < -60.0:
		learn("jump")
	match hero.state:
		HeroController.State.DODGE:
			learn("dodge")
		HeroController.State.DASH:
			learn("dash")
			if current and current.teaches == "gate":
				learn("gate")
		HeroController.State.GUARD:
			learn("guard")
		HeroController.State.CLIMB:
			learn("climb")
		HeroController.State.ATTACK:
			if hero.current_attack and hero.current_attack.id == hero.hero.super_move:
				learn("super")
	if hero.is_crouching():
		learn("crouch")
	if _wears_found_gear():
		learn("gear")
	if hero._drop_timer > 0.0:
		learn("drop")
	if hero.input.just_pressed(&"map") or Input.is_action_just_pressed(&"map"):
		learn("map")
	if ends_at > 0.0 and at.x > ends_at and absf(at.y - global_position.y) < 500.0:
		learn("done")


## Has anyone put on something they found?
func _wears_found_gear() -> bool:
	for slot in GearPage.SLOTS:
		var item := Party.equipped(hero.hero.id, slot)
		if item and not Party.STARTING_ITEMS.has(item.id) and not Party.JOINING_ITEMS.values().has(item.id):
			return true
	return false


# ------------------------------------------------------------------ which lesson is useful

func _pick() -> Lesson:
	if StoryScene.showing or hero.state in [HeroController.State.DEAD, HeroController.State.KNOCKDOWN]:
		return null
	if owner is SafehouseHub and not (owner as SafehouseHub).is_free():
		return null
	for lesson in _lessons:
		if lesson.reaches(hero.global_position) and not learned(lesson.teaches) and _useful(lesson):
			return lesson
	return null


func _useful(lesson: Lesson) -> bool:
	var foe: Enemy = null
	if not lesson.enemy.is_empty():
		foe = lesson.get_node_or_null(lesson.enemy) as Enemy
		if foe == null or foe.state == Enemy.State.DEAD:
			return false
	var gap := foe.global_position.distance_to(hero.global_position) if foe else INF
	match lesson.when:
		Lesson.When.QUIET:
			return not StoryCaption.fighting(get_tree())
		Lesson.When.SHOT_COMING:
			return _shot_coming(lesson.teaches == "crouch")
		Lesson.When.SWING_COMING:
			return foe != null and gap < CLOSE and foe.state == Enemy.State.WINDUP
		Lesson.When.SHIELD_UP:
			return foe != null and gap < CLOSE * 1.6 and foe.aegis_hp > 0
		Lesson.When.ON_LEDGE:
			return hero.state == HeroController.State.LEDGE
		Lesson.When.ON_PLATFORM:
			return hero.is_on_floor() and hero._on_platform()
		Lesson.When.HURT:
			return hero.hp < Party.max_hp_of(hero.hero.id) * HURT_BELOW and Party.count_of(Party.quick_item) > 0
		Lesson.When.SUPER_READY:
			return hero.ember >= HeroController.EMBER_MAX and StoryCaption.fighting(get_tree())
		Lesson.When.NEW_GEAR:
			return Party.fresh_for(hero.hero.id) != null and not StoryCaption.fighting(get_tree())
		Lesson.When.UNREAD_LORE:
			return _near_unread_lore()
		Lesson.When.HAS_PARTNER:
			return Party.unlocked.size() > 1
	return true


## Standing close to an unread lore station in the bunker.
func _near_unread_lore() -> bool:
	var stations := owner.get_node_or_null(^"Stations") if owner else null
	if stations == null:
		return false
	for child in stations.get_children():
		if child is HubStation:
			var s := child as HubStation
			if s.usable() and s.unread() and absf(s.global_position.x - hero.global_position.x) <= 56.0 \
					and absf(s.global_position.y - hero.global_position.y) <= 60.0:
				return true
	return false


## A bolt that gets here in under half a second. over: only one that a crouch
## really gets under, so the prompt never promises what isn't true.
func _shot_coming(over := false) -> bool:
	for bolt: Bolt in get_tree().get_nodes_in_group(Bolt.GROUP):
		var gap := hero.global_position + Vector2(0, -30) - bolt.global_position
		if absf(gap.y) < 50.0 and gap.x * bolt.velocity.x > 0.0 and absf(gap.x) < absf(bolt.velocity.x) * 0.45:
			if over and not _goes_over(bolt):
				continue
			return true
	return false


## Does this bolt pass above a crouching hero, all the way across?
func _goes_over(bolt: Bolt) -> bool:
	var half := hero.hero.body_size.x / 2.0 + 3.0 + bolt.size.x / 2.0
	var top := hero.global_position.y - hero.hero.crouch_height - bolt.size.y / 2.0
	for side: float in [-half, half]:
		var time := (hero.global_position.x + side - bolt.global_position.x) / bolt.velocity.x
		if bolt.global_position.y + bolt.velocity.y * time > top:
			return false
	return true


# ------------------------------------------------------------------ the prompt

func _draw_prompt() -> void:
	if _alpha <= 0.0 or _shown == null or hero == null or StoryScene.showing or get_tree().paused:
		return
	var parts: Array = []  # [texture, letter, width]
	var wide := 0.0
	for button in _shown.buttons:
		var look: Array = GLYPHS.get(button, ["", "", ""])
		var file: String = look[0] if _using_pad else look[1]
		if file == "":
			continue
		# Kept: a texture nobody holds is freed after the draw and drawn blank.
		if not _pictures.has(file):
			_pictures[file] = load(GLYPH_DIR + file + ".png") as Texture2D
		var picture: Texture2D = _pictures[file]
		var w := GLYPH_HEIGHT * picture.get_width() / picture.get_height()
		parts.append([picture, "" if _using_pad else look[2], w])
		wide += w + 3.0
	var words := FONT.get_string_size(_shown.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var box := Vector2(wide + words + 16.0, 24.0)
	# Over the hero's head, but never off the screen or under the HUD.
	var head := get_viewport().get_canvas_transform() * (hero.global_position + Vector2(0, -92))
	var at := Vector2(clampf(head.x - box.x * 0.5, 8.0, 632.0 - box.x), clampf(head.y - box.y, 92.0, 280.0)).round()
	_front.draw_rect(Rect2(at, box), Color(0.03, 0.02, 0.07, 0.86 * _alpha))
	_front.draw_rect(Rect2(at + Vector2(0, box.y - 2.0), Vector2(box.x, 2.0)), Color(1.0, 0.62, 0.3, _alpha))
	var x := at.x + 7.0
	for part: Array in parts:
		var spot := Rect2(x, at.y + 3.0, part[2], GLYPH_HEIGHT)
		_front.draw_texture_rect(part[0], spot, false, Color(1, 1, 1, _alpha))
		if part[1] != "":
			_front.draw_string(ThemeDB.fallback_font, spot.position + Vector2(0, 11.5), part[1], HORIZONTAL_ALIGNMENT_CENTER, part[2], 9, Color(0.9, 0.94, 1.0, _alpha))
		x += part[2] + 3.0
	_front.draw_string(FONT, Vector2(x + 3.0, at.y + 16.5), _shown.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(1, 1, 1, _alpha))
