class_name QuestNotices
extends CanvasLayer
## Tells the player when a side quest starts, moves on or ends, and what they
## just collected: a small card at the top left, one at a time. Every stage
## that extends CinderWardLevel adds one.

const SHOW := 3.4
## Cards for the crew growing. %s: the buttons for it, as the player has them.
const JOINED := {
	&"sakura_joined": ["SAKURA JOINS THE PARTY", "%s to switch between heroes", Color(1.0, 0.66, 0.85)],
	&"kuro_joined": ["KURO JOINS THE CREW", "Pick who goes out at the city map", Color(0.72, 0.6, 1.0)],
	&"volt_joined": ["VOLT JOINS THE CREW", "Pick who goes out at the city map", Color(0.4, 0.95, 1.0)],
}
const BOX := Rect2(12, 142, 218, 32)

var _queue: Array[Dictionary] = []
var _now := {}
var _age := 0.0
var _card: Control


func _ready() -> void:
	layer = 3
	add_to_group(PauseMenu.COVERED)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)
	Party.quest_started.connect(func(q: QuestData) -> void: _add("SIDE QUEST", q.title, Color(1.0, 0.78, 0.4)))
	Party.quest_finished.connect(func(q: QuestData) -> void: _add("SIDE QUEST DONE", q.title, Color(0.6, 1.0, 0.7)))
	Party.quest_advanced.connect(_on_advanced)
	Party.marked.connect(_on_marked)


## Coming in by a door, not the city map, can change who's here (Party.enter_mission).
func pair_changed() -> void:
	var names := " and ".join(Party.pair.map(func(id: StringName) -> String: return Party.get_hero(id).display_name))
	_add("STORY MISSION", names + " go in", Party.lead.accent)


func _on_marked(id: StringName) -> void:
	if JOINED.has(id):
		_add(JOINED[id][0], String(JOINED[id][1]).replace("%s", ButtonMap.words(&"switch_hero")), JOINED[id][2])
		return
	var c := Party.get_collectable(id)
	if c == null:
		return
	match c.kind:
		CollectableData.Kind.EMBER_CORE:
			_add("EMBER CORE", "Everyone's max HP is up by %d" % Party.CORE_HP, c.color)
		CollectableData.Kind.MEMORY:
			_add("LOST MEMORY", c.title, c.color)
		_:
			var n := Party.set_count(c.set_name, c.ward)
			_add("%s  %d / %d" % [c.set_name.to_upper(), n.x, n.y], c.title, c.color)


func _on_advanced(quest: QuestData) -> void:
	var step := Party.current_step(quest)
	if step == null:
		_add(quest.title.to_upper(), "Go back to %s" % quest.giver, Color(1.0, 0.78, 0.4))
	elif Party.only_relay_left(quest.id):
		_add(quest.title.to_upper(), step.text, Color(1.0, 0.78, 0.4))
	elif step.needs.size() > 1:
		var p := Party.step_progress(step)
		_add(quest.title.to_upper(), "%s  %d / %d" % [step.text, p.x, p.y], Color(1.0, 0.78, 0.4))
	elif quest.hero != &"":
		var hero := Party.get_hero(quest.hero)
		_add(quest.title.to_upper(), step.text, hero.accent if hero else Color(1.0, 0.78, 0.4))


func _add(head: String, text: String, color: Color) -> void:
	head = Party.with_names(head)
	text = Party.with_names(text)
	# A newer count replaces one still waiting for the same thing.
	for item in _queue:
		if item.head == head:
			item.text = text
			return
	_queue.append({"head": head, "text": text, "color": color})


func _process(delta: float) -> void:
	_age += delta
	if (_now.is_empty() or _age > SHOW) and (not _queue.is_empty() or not _now.is_empty()):
		_now = _queue.pop_front() if not _queue.is_empty() else {}
		_age = 0.0
	_card.queue_redraw()


func _draw_card() -> void:
	if _now.is_empty():
		return
	var a := clampf(minf(_age, SHOW - _age) * 5.0, 0.0, 1.0)
	var font := _card.get_theme_default_font()
	var w := maxf(font.get_string_size(_now.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x,
		font.get_string_size(_now.head, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 20.0
	var box := Rect2(BOX.position + Vector2((a - 1.0) * 14.0, 0), Vector2(maxf(w, 120.0), BOX.size.y))
	var c: Color = _now.color
	_card.draw_rect(box, Color(0.035, 0.025, 0.075, 0.88 * a))
	_card.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), Color(c, a))
	_card.draw_string(font, box.position + Vector2(10, 12), _now.head, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(c, a))
	_card.draw_string(font, box.position + Vector2(10, 25), _now.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.95, 0.93, 1.0, a))
