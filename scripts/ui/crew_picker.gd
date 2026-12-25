class_name CrewPicker
extends MenuPage
## "Who goes?": two cards over the city map, once a ward has been chosen. The left
## hero leads. The first time through a story mission that card is locked on
## Renji. The rules themselves are in Party (docs/dev/party.md); this only asks
## it who may go. Left / right for the card, up / down for the hero, A or Enter
## to go, B or Esc back to the map.

signal picked(heroes: Array[StringName])
signal cancelled

const PANEL := Rect2(112, 38, 416, 298)
const CARD := Vector2(194, 200)
const CARDS_TOP := 86.0
## Where the hero's feet are, and how big they stand, inside a card.
const FEET := Vector2(97, 132)
const HERO_SCALE := 1.4
const ROLES: Array[String] = ["LEADS", "COMES ALONG"]

var is_open := false
var mission: MissionData
## The ward's name, for the title.
var place := ""
## Who is on the cards now, the main one first.
var heroes: Array[StringName] = []
## The card being changed: 0 or 1.
var slot := 0

var _sprites: Array[AnimatedSprite2D] = []
var _notice := ""
var _wait := 0.0
var _using_pad := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in Party.PAIR_SIZE:
		var sprite := AnimatedSprite2D.new()
		sprite.position = card(i).position + FEET
		sprite.scale = Vector2(-HERO_SCALE if i > 0 else HERO_SCALE, HERO_SCALE)  # facing each other
		add_child(sprite)
		_sprites.append(sprite)


## Whether there is anything to choose. Early on there isn't: Renji has to lead,
## and there's at most one other to bring.
static func needed(for_mission: MissionData) -> bool:
	var free := Party.can_bring(for_mission.id).size()
	return free > (Party.PAIR_SIZE if Party.story_locked(for_mission.id) else 1)


func open(for_mission: MissionData, ward_title: String) -> void:
	mission = for_mission
	place = ward_title
	heroes = Party.pair_for(mission.id)
	slot = 1 if locked(0) else 0
	_notice = ""
	_wait = 0.1
	is_open = true
	visible = true
	_show_heroes()
	Sfx.play(&"menu_open")


func close() -> void:
	is_open = false
	visible = false


func locked(i: int) -> bool:
	return i == 0 and Party.story_locked(mission.id)


func _process(delta: float) -> void:
	if not is_open:
		return
	queue_redraw()
	_wait -= delta
	if _wait > 0.0:
		return
	if pressed(&"ui_cancel"):
		close()
		Sfx.play(&"ui_back")
		cancelled.emit()
	elif pressed(&"ui_accept"):
		close()
		Sfx.play(&"ui_accept")
		picked.emit(heroes.duplicate())
	elif step_x() != 0:
		choose_slot(slot + step_x())
	elif step_y() != 0:
		change_hero(step_y())


func choose_slot(i: int) -> void:
	i = clampi(i, 0, heroes.size() - 1)
	if locked(i):
		_notice = "%s has to lead until this mission is done." % Party.get_hero(Party.STORY_LEAD).display_name
		Sfx.play(&"ui_back")
	elif i != slot:
		slot = i
		_notice = ""
		Sfx.play(&"ui_move")


## The next hero on this card. If they're on the other one, the two swap places.
func change_hero(step: int) -> void:
	var choices := Party.can_bring(mission.id)
	if locked(0):
		choices.erase(heroes[0])
	var next := choices[posmod(choices.find(heroes[slot]) + step, choices.size())]
	var other := heroes.find(next)
	if other >= 0:
		heroes[other] = heroes[slot]
	heroes[slot] = next
	_notice = ""
	_show_heroes()
	Sfx.play(&"ui_move")


func card(i: int) -> Rect2:
	return Rect2(Vector2(PANEL.position.x + 10 + i * (CARD.x + 8), CARDS_TOP), CARD)


## A line about a side mission waiting for one of the two, or "".
func quest_line() -> String:
	for id in heroes:
		if Party.hero_quest(id, mission.id):
			return "Something here is waiting for %s." % Party.get_hero(id).display_name
	return ""


func _show_heroes() -> void:
	for i in _sprites.size():
		_sprites[i].visible = i < heroes.size()
		if i < heroes.size():
			SpriteSheet.load_sheet(Party.get_hero(heroes[i]).sprite_sheet).apply_to(_sprites[i])
			_sprites[i].play(&"idle")


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_using_pad = true
	elif event is InputEventKey:
		_using_pad = false


## Drawn like the pause menu (scripts/ui/equip_menu.gd): its frame, a steel tab
## for the title, item-cell cards with the orange corners on the chosen one, and
## button prompts along the bottom.
func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.7))
	if not nine("menu_frame", PANEL, 16):
		draw_rect(PANEL, Color(0.07, 0.06, 0.12, 0.97))
		draw_rect(PANEL, Color(0.36, 0.27, 0.3), false, 1.0)
	var x := PANEL.position.x + 12
	var top := PANEL.position.y + 5
	var title_text := "WHO GOES?"
	var tab := Rect2(x, top, DISPLAY_FONT.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 20, 20)
	var plated := plate("tab_on", tab)
	draw_string(DISPLAY_FONT, Vector2(tab.position.x, top + 13), title_text, HORIZONTAL_ALIGNMENT_CENTER, tab.size.x, 16, ON_TAB_TEXT if plated else GOLD)
	text(Vector2(PANEL.position.x, top + 12), place.to_upper(), GOLD, PANEL.size.x - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(PANEL.position.x + 1, top + 21, PANEL.size.x - 2, 1), LINE)
	text(Vector2(PANEL.position.x + 12, top + 36), "First time through: %s leads, you pick who comes along." % Party.get_hero(Party.STORY_LEAD).display_name \
		if locked(0) else "You've been here before. Take any two.", BODY)
	for i in heroes.size():
		_draw_card(i)
	var line := _notice if _notice != "" else quest_line()
	text(Vector2(PANEL.position.x + 12, PANEL.end.y - 26), line, GOLD)
	x = PANEL.position.x + 12
	# Keys on the left of each hint, or the one pad button.
	for hint: Array in [[["pad_dpad_up", "pad_dpad_down"], ["key_up", "key_down"], "HERO"], [["pad_dpad_h"], ["key_left", "key_right"], "CARD"],
			[["pad_a"], ["key_enter"], "GO"], [["pad_b"], ["key_esc"], "BACK"]]:
		for art: String in hint[0] if _using_pad else hint[1]:
			x = _glyph(art, Vector2(x, PANEL.end.y - 20)) + 1
		x += 3
		text(Vector2(x, PANEL.end.y - 9), hint[2], DIM)
		x += text_width(hint[2]) + 14


func _draw_card(i: int) -> void:
	var hero := Party.get_hero(heroes[i])
	var rect := card(i)
	var on := i == slot
	if not nine("item_cell_selected" if on else "item_cell", rect, 10 if on else 6):
		draw_rect(rect, Color(hero.accent, 0.1 if on else 0.04))
		draw_rect(rect, Color(hero.accent, 0.95) if on else LINE, false, 1.0)
	var role := Rect2(rect.position + Vector2(8, 7), Vector2(CARD.x - 16, 14))
	var plated := plate("subtab_on" if on else "subtab_off", role)
	var ink := (ON_TAB_TEXT if plated else hero.accent) if on else DIM
	text(role.position + Vector2(0, 10), ROLES[i], ink, role.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if locked(i):
		text(role.position + Vector2(0, 10), "LOCKED  ", ink if on else FAINT, role.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
	var stage := Rect2(rect.position + Vector2(8, 25), Vector2(CARD.x - 16, FEET.y - 25 + 8))
	box(stage)
	draw_rect(Rect2(stage.position.x + 1, stage.end.y - 9, stage.size.x - 2, 7), Color(hero.accent, 0.18))
	if on:
		var ax := stage.end.x - 12.0
		for way: float in [-1.0, 1.0]:  # up and down arrows: there's more to see
			var y := stage.position.y + stage.size.y / 2.0 + way * 12.0
			var arrow := menu_piece("scroll_up" if way < 0.0 else "scroll_down")
			if arrow:
				draw_texture(arrow, Vector2(ax - arrow.get_width() / 2.0, y - arrow.get_height() / 2.0))
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(ax - 5, y), Vector2(ax + 5, y), Vector2(ax, y + way * 6.0)]), hero.accent)
	heading(rect.position + Vector2(10, 160), hero.display_name.to_upper(), hero.accent)
	text(rect.position + Vector2(0, 158), "LV %d    HP %d" % [Party.get_level(hero.id), Party.max_hp_of(hero.id)], Color.WHITE if on else BODY, CARD.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	paragraph(hero.field_note, rect.position + Vector2(10, 174), CARD.x - 20, BODY if on else DIM)


## A button prompt for the device in use, as the pause menu draws them. Returns the x where it ends.
func _glyph(piece_name: String, at: Vector2) -> float:
	var art := picture("res://assets/ui/ui_glyphs/%s.png" % piece_name)
	if art == null:
		return at.x
	draw_texture(art, at)
	return at.x + art.get_width()
