class_name HeroQuestTracker
extends Control
## Compact on-screen tracker for character quests (Sakura, Kuro, Volt).
## Sits in the clear strip at top-centre between the hero plate and the minimap,
## showing the active (or waiting) character quest for the current ward, its
## current step, and live directional guidance toward the next objective or door.

const TOP := 6.0
const LEFT := 188.0
const MAX_WIDTH := 332.0
const MIN_WIDTH := 156.0
const HEIGHT := 30.0
const GOLD := Color(1.0, 0.78, 0.4)
const PIXELS_PER_METRE := 40.0
const CLOSE_PX := 90.0

## Optional ward override for headless tests. Empty reads the live WardAtlas.
var ward_override: StringName = &""

var _atlas: WardAtlas
var _entry: Dictionary = {}
var _direction: Dictionary = {}
var _dir_wait := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(LEFT, TOP)
	size = Vector2(MAX_WIDTH, HEIGHT)
	visible = false
	Party.quest_started.connect(func(_q: QuestData) -> void: refresh())
	Party.quest_advanced.connect(func(_q: QuestData) -> void: refresh())
	Party.quest_finished.connect(func(_q: QuestData) -> void: refresh())
	Party.marked.connect(func(_id: StringName) -> void: refresh())
	Party.pair_changed.connect(refresh)
	refresh()


func _process(delta: float) -> void:
	if ward_override == &"" and not is_instance_valid(_atlas):
		_atlas = get_tree().get_first_node_in_group(WardAtlas.GROUP) as WardAtlas
		if _atlas:
			refresh()
	var should_show := not _entry.is_empty() and not StoryScene.showing
	if visible != should_show:
		visible = should_show
		queue_redraw()
	if should_show and is_instance_valid(_atlas):
		_dir_wait -= delta
		if _dir_wait <= 0.0:
			_dir_wait = 0.12
			var next_dir := direction_for(_atlas.hero_world_pos(), _atlas.hero_quest_target())
			if next_dir.get("label", "") != _direction.get("label", ""):
				_direction = next_dir
				queue_redraw()


## Current ward being tracked.
func current_ward() -> StringName:
	if ward_override != &"":
		return ward_override
	return _atlas.mission_id() if is_instance_valid(_atlas) else &""


## Recomputes the tracked character quest entry and redraws.
func refresh() -> void:
	_entry = entry_for(current_ward())
	_direction = direction_for(_atlas.hero_world_pos(), _atlas.hero_quest_target()) if (not _entry.is_empty() and is_instance_valid(_atlas)) else {}
	visible = not _entry.is_empty() and not StoryScene.showing
	queue_redraw()


## Returns the tracked character quest info for `ward`, or {} if none applies:
## {quest, hero_name, title, step_label, objective, accent, started}.
static func entry_for(ward: StringName) -> Dictionary:
	if ward == &"":
		return {}
	# 1. Active character quest in this ward.
	for id: StringName in Party.quests_active:
		var q := Party.get_quest(id)
		if q == null or q.hero == &"" or q.ward != ward:
			continue
		return _build_entry(q, true)
	# 2. Unstarted character quest waiting in this ward for a hero in the pair.
	for hero_id: StringName in Party.pair:
		var q := Party.hero_quest(hero_id, ward)
		if q != null:
			return _build_entry(q, false)
	return {}


## Computes a compact directional badge from the hero's world position and a
## WardAtlas.hero_quest_target() result: {arrow, label, distance_m, dir, here}.
static func direction_for(hero_pos: Vector2, target: Dictionary) -> Dictionary:
	if target.is_empty():
		return {}
	var delta := Vector2(target.next_pos) - hero_pos
	var dist := delta.length()
	var dist_m := int(roundf(dist / PIXELS_PER_METRE))
	var via_door: Variant = target.get("via_door", null)
	var door_label := str(target.get("door_label", ""))
	if via_door == null and dist <= CLOSE_PX:
		return {"arrow": "", "label": "HERE", "distance_m": 0, "dir": Vector2.ZERO, "here": true}
	var arrow := ""
	if absf(delta.y) > absf(delta.x) * 1.4:
		arrow = "↑" if delta.y < 0.0 else "↓"
	else:
		arrow = "←" if delta.x < 0.0 else "→"
	var label := ""
	if via_door != null:
		label = ("ENTER %s" % door_label) if dist <= CLOSE_PX else ("%s %s" % [arrow, door_label])
	else:
		label = "%s %dm" % [arrow, maxi(dist_m, 1)]
	return {
		"arrow": arrow,
		"label": label,
		"distance_m": dist_m,
		"dir": delta.normalized() if dist > 0.001 else Vector2.ZERO,
		"here": false,
	}


static func _build_entry(quest: QuestData, started: bool) -> Dictionary:
	var hero := Party.get_hero(quest.hero)
	var hero_name := hero.display_name.to_upper() if hero else String(quest.hero).to_upper()
	var accent := hero.accent if hero else GOLD
	var total := quest.steps.size()
	var step_label := ""
	var objective := ""
	if not started:
		var hint: Variant = quest.get(&"picker_hint")
		objective = str(hint) if (hint is String and hint != "") else quest.place
		if total > 0:
			step_label = "0/%d" % total
	elif Party.quest_ready(quest.id):
		objective = "Go back to %s" % quest.giver
		if total > 0:
			step_label = "%d/%d" % [total, total]
	else:
		var step := Party.current_step(quest)
		var done_count := 0
		for s in quest.steps:
			var prog := Party.step_progress(s)
			if prog.x == prog.y:
				done_count += 1
		if step:
			var p := Party.step_progress(step)
			objective = step.text + ("  %d/%d" % [p.x, p.y] if p.y > 1 else "")
		if total > 0:
			step_label = "%d/%d" % [mini(done_count + 1, total), total]
	return {
		"quest": quest,
		"hero_name": hero_name,
		"title": quest.title,
		"step_label": step_label,
		"objective": objective,
		"accent": accent,
		"started": started,
	}


func _draw() -> void:
	if _entry.is_empty():
		return
	var font := get_theme_default_font()
	var head := "%s  -  %s" % [_entry.hero_name, _entry.title.to_upper()]
	var step_text: String = _entry.step_label
	var body: String = _entry.objective
	var dir_text: String = str(_direction.get("label", ""))
	var head_w := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var step_w := font.get_string_size(step_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + (10.0 if step_text != "" else 0.0)
	var body_w := font.get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var dir_w := font.get_string_size(dir_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + (12.0 if dir_text != "" else 0.0)
	var w := clampf(maxf(head_w + step_w, body_w + dir_w) + 18.0, MIN_WIDTH, MAX_WIDTH)
	var box := Rect2(0.0, 0.0, w, HEIGHT)
	var accent: Color = _entry.accent
	draw_rect(box, Color(0.035, 0.025, 0.075, 0.84))
	draw_rect(Rect2(0.0, 0.0, 3.0, HEIGHT), accent)
	draw_rect(box, Color(accent.r, accent.g, accent.b, 0.35), false, 1.0)
	draw_string(font, Vector2(9.0, 11.0), head, HORIZONTAL_ALIGNMENT_LEFT, w - step_w - 14.0, 7, accent.lightened(0.15))
	if step_text != "":
		draw_string(font, Vector2(w - step_w, 11.0), step_text, HORIZONTAL_ALIGNMENT_RIGHT, step_w - 6.0, 7, GOLD)
	var body_max := maxf(w - dir_w - 14.0, 48.0)
	draw_string(font, Vector2(9.0, 23.0), body, HORIZONTAL_ALIGNMENT_LEFT, body_max, 7, Color(0.95, 0.93, 1.0))
	if dir_text != "":
		draw_string(font, Vector2(w - dir_w, 23.0), dir_text, HORIZONTAL_ALIGNMENT_RIGHT, dir_w - 6.0, 7, accent.lightened(0.3))
