class_name CrewPicker
extends MenuPage
## "Who goes?": two cards over the city map, once a ward has been chosen. The left
## hero leads. The first time through a story mission that card is locked on
## Renji. The rules themselves are in Party (docs/dev/party.md); this only asks
## it who may go. Left / right for the card, up / down for the hero, A or Enter
## to go, B or Esc back to the map.

signal picked(heroes: Array[StringName])
signal cancelled

const PANEL := Rect2(112, 40, 416, 296)
const CARD := Vector2(194, 192)
const CARDS_TOP := 102.0
## Where the hero's feet are, and how big they stand, inside a card.
const FEET := Vector2(97, 128)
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
		var q := Party.known_hero_quest(id, mission.id)
		if q:
			return q.picker_hint if q.picker_hint != "" else "Something here is waiting for %s." % Party.get_hero(id).display_name
	return ""


func _show_heroes() -> void:
	for i in _sprites.size():
		_sprites[i].visible = i < heroes.size()
		if i < heroes.size():
			SpriteSheet.load_sheet(Party.get_hero(heroes[i]).sprite_sheet).apply_to(_sprites[i])
			_sprites[i].play(&"idle")


func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.04, 0.72))
	if not UiKit.nine(self, "ui_menu", "menu_frame", PANEL.grow(6), 16):
		draw_rect(PANEL, Color(0.045, 0.035, 0.075, 0.97))
		draw_rect(PANEL, Color(0.36, 0.27, 0.3), false, 1.0)
		draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), GOLD)
	# The title sits on the kit's ribbon, below the frame's inner line.
	var ribbon := Rect2(PANEL.position + Vector2(10, 14), Vector2(PANEL.size.x - 20, 26))
	if not UiKit.nine(self, "ui_hud", "toast_ribbon", ribbon, 8):
		draw_rect(ribbon, Color(0.1, 0.08, 0.16))
	heading(Vector2(PANEL.position.x + 24, ribbon.position.y + 19), "Who goes to %s?" % place, GOLD)
	text(PANEL.position + Vector2(14, 56), "First time through: %s leads, you pick who comes along." % Party.get_hero(Party.STORY_LEAD).display_name \
		if locked(0) else "You've been here before. Take any two.", BODY)
	for i in heroes.size():
		_draw_card(i)
	var foot := PANEL.end.y - 12.0
	var line := _notice if _notice != "" else quest_line()
	text(Vector2(PANEL.position.x + 14, foot - 22), line, GOLD)
	# Button prompts with the kit's key and pad glyphs.
	var x := PANEL.position.x + 14.0
	for hint: Array in [["pad_dpad_h", "key_left", "CHOOSE"], ["pad_a", "key_enter", "GO"], ["pad_b", "key_esc", "BACK"]]:
		var glyph := UiKit.piece("ui_glyphs", hint[0] if _using_pad() else hint[1])
		if glyph:
			draw_texture(glyph, Vector2(x, foot - 12))
			x += glyph.get_width() + 4.0
		text(Vector2(x, foot), hint[2], DIM)
		x += text_width(hint[2]) + 16.0


func _using_pad() -> bool:
	return Input.get_connected_joypads().size() > 0


func _draw_card(i: int) -> void:
	var hero := Party.get_hero(heroes[i])
	var rect := card(i)
	var on := i == slot
	# The card is a kit row: lit orange when chosen, plain steel when not.
	if UiKit.nine(self, "ui_menu", "detail_panel", rect, 6, Color(0.85, 0.85, 0.92) if on else Color(0.6, 0.6, 0.68)):
		draw_rect(rect.grow(-4), Color(hero.accent, 0.12 if on else 0.04))
		if on:
			UiKit.nine(self, "ui_menu", "item_cell_selected", rect.grow(2), 10)
	else:
		draw_rect(rect, Color(hero.accent, 0.1 if on else 0.04))
		draw_rect(rect, Color(hero.accent, 0.95) if on else LINE, false, 1.0)
	# The role on a tab plate.
	var tab := Rect2(rect.position + Vector2(10, 10), Vector2(84, 13))
	UiKit.fill(self, "ui_menu", "tab_on" if on else "tab_off", tab)
	text(tab.position + Vector2(0, 10), ROLES[i], MenuPage.ON_TAB_TEXT if on else DIM, tab.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if locked(i):
		text(rect.position + Vector2(0, 18), "LOCKED", FAINT, CARD.x - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(rect.position + Vector2(24, FEET.y), Vector2(CARD.x - 48, 1)), Color(hero.accent, 0.5))
	if on:
		var x := rect.position.x + CARD.x - 16.0
		for way: float in [-1.0, 1.0]:  # up and down arrows: there's more to see
			var y := rect.position.y + 74.0 + way * 9.0
			var arrow := UiKit.piece("ui_menu", "scroll_up" if way < 0.0 else "scroll_down")
			if arrow:
				draw_texture(arrow, Vector2(x - arrow.get_width() / 2.0, y - arrow.get_height() / 2.0 + way * 3.0), hero.accent.lightened(0.3))
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y), Vector2(x + 5, y), Vector2(x, y + way * 6.0)]), hero.accent)
	# Name on the name plate, stats and note in the kit's detail panel.
	var info := Rect2(rect.position + Vector2(6, 134), Vector2(CARD.x - 12, 52))
	UiKit.nine(self, "ui_menu", "detail_panel", info, 6)
	heading(info.position + Vector2(8, 17), hero.display_name, hero.accent)
	text(info.position + Vector2(0, 16), "LV %d    HP %d" % [Party.get_level(hero.id), Party.max_hp_of(hero.id)], BODY, info.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
	paragraph(hero.field_note, info.position + Vector2(8, 31), info.size.x - 16, DIM)
