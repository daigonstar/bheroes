@tool
class_name StoryScene
extends Node2D
## A conversation the hero stands still for, played where they are: film bars,
## one line at a time. A / Enter moves a line on, Esc / Start skips the rest.
## Place it on the floor where the talk should happen and write the lines in
## the Inspector, one "NAME: words" each. It plays once, the first time the hero
## walks past it. (For words over the action, use a StoryBeat. For a scene that
## goes somewhere else, use a MemoryScene.)
##
## Fights can use one too: add it from code, then await hold(), say() and
## release(). See ignis_duel.gd.

signal finished

## Remembers that it has been seen.
@export var mark_id: StringName = &""
@export var lines := PackedStringArray():
	set(v):
		lines = v
		queue_redraw()
@export_group("If something was found first")
## With this mark, the lines below are said too, before the last line.
@export var extra_mark: StringName = &""
@export var extra_lines := PackedStringArray()

var playing := false
var skipped := false

var _hero: HeroController
var _held: HeroInput
var _menu: Node
var _layer: CanvasLayer
var _bars: Array[ColorRect] = []


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or playing or lines.is_empty() or Party.has_mark(mark_id):
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero and hero.global_position.x >= global_position.x and absf(hero.global_position.y - global_position.y) < 120.0 \
			and hero.is_on_floor() and hero.state == HeroController.State.MOVE:
		play(hero)


func _process(_delta: float) -> void:
	if playing and Input.is_action_just_pressed(&"pause"):
		skipped = true


## The whole conversation. Tests can await it.
func play(hero: HeroController) -> void:
	Party.mark(mark_id)
	hold(hero)
	var all := lines.duplicate()
	if extra_mark != &"" and Party.has_mark(extra_mark) and not all.is_empty():
		var last := all[all.size() - 1]
		all.remove_at(all.size() - 1)
		all.append_array(extra_lines)
		all.append(last)
	await say(all)
	release()
	finished.emit()


# ------------------------------------------------------------------ building blocks

## The hero stops and listens: no buttons reach them until release().
func hold(hero: HeroController) -> void:
	if playing:
		return
	playing = true
	skipped = false
	_hero = hero
	_held = hero.input
	hero.input = HeroInput.new()
	hero.velocity.x = 0.0
	_menu = hero.get_parent().get_node_or_null(^"UI/EquipMenu")
	if _menu:
		_menu.process_mode = Node.PROCESS_MODE_DISABLED  # Esc / Start skips instead
	StoryCaption.hush(get_tree())
	_show_bars()


func release() -> void:
	if not playing:
		return
	playing = false
	if is_instance_valid(_hero):
		_hero.input = _held
	if is_instance_valid(_menu):
		_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	if is_instance_valid(_layer):
		var old := _layer
		var t := create_tween().set_parallel()
		t.tween_property(_bars[0], ^"position:y", -30.0, 0.3)
		t.tween_property(_bars[1], ^"position:y", 360.0, 0.3)
		t.chain().tween_callback(old.queue_free)


## Shows lines one after another and waits for them.
func say(what: PackedStringArray) -> void:
	for line in what:
		if skipped or not playing:
			break
		StoryCaption.say(get_tree(), [line])
		await get_tree().process_frame
		await get_tree().process_frame
		while playing and not skipped and StoryCaption.talking(get_tree()):
			if Input.is_action_just_pressed(&"ui_accept"):
				StoryCaption.next(get_tree())
			await get_tree().process_frame
	if skipped:
		StoryCaption.hush(get_tree())


func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and playing and not skipped:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _show_bars() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0  # over the world, under the caption box
	add_child(_layer)
	_bars.clear()
	for y in [-30.0, 360.0]:
		var bar := ColorRect.new()
		bar.position = Vector2(0, y)
		bar.size = Vector2(640, 30)
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(bar)
		_bars.append(bar)
	var t := create_tween().set_parallel()
	t.tween_property(_bars[0], ^"position:y", 0.0, 0.35)
	t.tween_property(_bars[1], ^"position:y", 330.0, 0.35)


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c := Color(1.0, 0.85, 0.6)
	draw_line(Vector2(0, -100), Vector2(0, 8), c, 2.0)
	StageDraw.label(self, Vector2(4, -90), "%s (scene): %s" % [name, lines[0] if lines.size() else "(no lines)"], c)
