class_name GearPage
extends MenuPage
## What each hero is wearing. LB / RB picks the hero, up and down a slot, and A
## goes over to the list of things from the shared inventory that fit it.

const SLOTS: Array[StringName] = [&"weapon", &"body", &"head", &"acc1", &"acc2"]
const SLOT_NAMES: Array[String] = ["Weapon", "Armour", "Head", "Accessory", "Accessory"]
const SLOT_X := 172.0
const SLOT_W := 178.0
const SLOT_H := 40.0
const LIST_X := 366.0
const LIST_W := 248.0
const ROW_H := 18.0
const ROWS := 7
const TOP := 62.0

## Whose gear is shown.
var hero: HeroData
var slot_index := 0
## True while the cursor is in the list on the right.
var choosing := false
var option_index := 0
## The new item the menu opened on. It stops being new when the menu closes.
var opened_on: EquipmentData
## What fits the slot; null stands for "take it off".
var options: Array[EquipmentData] = []
var _notice := ""
var _notice_time := 0.0
var _sprite: AnimatedSprite2D


func _init() -> void:
	super()
	title = "GEAR"
	_sprite = AnimatedSprite2D.new()
	_sprite.position = Vector2(91, 196)
	_sprite.scale = Vector2(1.4, 1.4)
	add_child(_sprite)


func enter() -> void:
	choosing = false
	if hero == null or not Party.unlocked.has(hero.id):
		hero = Party.lead
	show_hero(hero)


func _process(delta: float) -> void:
	if _notice_time > 0.0:
		_notice_time -= delta
		if _notice_time <= 0.0:
			queue_redraw()


## The heroes to pick from: everyone who has joined, standing or not.
func heroes() -> Array[HeroData]:
	return Party.roster.filter(func(h: HeroData) -> bool: return Party.unlocked.has(h.id))


func show_hero(who: HeroData) -> void:
	if who == null:
		return
	hero = who
	accent = who.accent
	choosing = false
	var sheet := SpriteSheet.load_sheet(who.sprite_sheet)
	if sheet:
		sheet.apply_to(_sprite)
		_sprite.play(&"idle")
	refresh()


## Come here with the cursor on an item, from the inventory.
func show_item(item: EquipmentData) -> void:
	var owner_hero := Party.get_hero(item.hero_id) if item.slot == EquipmentData.Slot.WEAPON else hero
	show_hero(owner_hero)
	slot_index = item.slot
	# With the first accessory slot taken, offer the free one.
	if item.slot == EquipmentData.Slot.ACCESSORY and Party.equipped(hero.id, &"acc1") not in [null, item]:
		if Party.equipped(hero.id, &"acc2") in [null, item]:
			slot_index = SLOTS.find(&"acc2")
	refresh()
	choosing = true
	option_index = maxi(options.find(item), 0)


func refresh() -> void:
	if hero:
		options = Party.options_for(hero.id, SLOTS[slot_index])
		if Party.equipped(hero.id, SLOTS[slot_index]) and slot_index > 0:
			options.append(null)
		option_index = clampi(option_index, 0, maxi(options.size() - 1, 0))
	queue_redraw()


func handle_input() -> bool:
	var y := step_y()
	var turn := step_group()
	if turn != 0:
		var all := heroes()
		if all.size() > 1:
			show_hero(all[wrapi(all.find(hero) + turn, 0, all.size())])
			Sfx.play(&"hero_switch")
	elif choosing:
		if pressed(&"ui_cancel") or step_x() < 0:
			choosing = false
			Sfx.play(&"ui_back")
			queue_redraw()
			return true
		if y != 0 and not options.is_empty():
			option_index = wrapi(option_index + y, 0, options.size())
			Sfx.play(&"ui_move")
			queue_redraw()
		elif pressed(&"ui_accept"):
			choose()
	elif y != 0:
		slot_index = wrapi(slot_index + y, 0, SLOTS.size())
		option_index = 0
		Sfx.play(&"ui_move")
		refresh()
	elif pressed(&"ui_accept") or step_x() > 0:
		choose()
	return false


## Go to the list, or put on what the cursor is on.
func choose() -> void:
	if not choosing:
		if options.is_empty():
			Sfx.play(&"ui_back")
			return
		choosing = true
		option_index = maxi(options.find(Party.equipped(hero.id, SLOTS[slot_index])), 0)
		Sfx.play(&"ui_accept")
		queue_redraw()
		return
	var item := options[option_index]
	var before := Party.wearer_of(item.id) if item else null
	if not Party.equip(hero.id, SLOTS[slot_index], item.id if item else &""):
		return
	Sfx.play(&"equip")
	if item == null:
		_notice = "Taken off"
	elif before and before != hero:
		_notice = "%s hands it to %s" % [before.display_name, hero.display_name]
	else:
		_notice = "Equipped"
	_notice_time = 2.0
	choosing = false
	refresh()


func hints() -> Array:
	var out := [["pad_a", "key_enter", "EQUIP" if choosing else "CHOOSE"]]
	if heroes().size() > 1:
		out.append(["pad_rb", "key_tab", "NEXT HERO"])
	return out


func _draw() -> void:
	if hero == null:
		return
	var item: EquipmentData = null
	if choosing:
		item = options[option_index]
	else:
		item = Party.equipped(hero.id, SLOTS[slot_index])
	_draw_hero(item)
	_draw_slots()
	_draw_options()
	_draw_details(item)
	_draw_help()


func _draw_hero(item: EquipmentData) -> void:
	var x := AREA.position.x
	for h in heroes():
		var spot := Rect2(x, 46, 22, 22)
		face(h, spot, h != hero)
		if h == hero:
			draw_rect(spot.grow(1), accent, false, 1.0)
		x += 26.0
	box(Rect2(26, 74, 132, 128))
	draw_rect(Rect2(27, 194, 130, 7), Color(accent, 0.18))
	heading(Vector2(26, 220), hero.display_name.to_upper(), accent)
	text(Vector2(26, 218), "LV %d" % Party.get_level(hero.id), Color.WHITE, 132, HORIZONTAL_ALIGNMENT_RIGHT)
	var now := Party.stats_for(hero.id)
	var then := Party.stats_with(hero.id, SLOTS[slot_index], item) if choosing else now
	var rows := [
		["ATTACK", now.attack, then.attack, ""],
		["DEFENCE", now.defense, then.defense, ""],
		["MAX HP", hero.max_hp + now.max_hp, hero.max_hp + then.max_hp, ""],
		["SPEED", roundi(now.speed_mult * 100), roundi(then.speed_mult * 100), "%"],
		["DRAIN", roundi(now.lifesteal * 100), roundi(then.lifesteal * 100), "%"],
	]
	var y := 240.0
	for row: Array in rows:
		text(Vector2(26, y), row[0], DIM)
		var line := "%d%s" % [row[1], row[3]]
		var color := Color.WHITE
		if row[2] != row[1]:
			line = "%d > %d%s" % [row[1], row[2], row[3]]
			color = GOOD if row[2] > row[1] else BAD
			var arrow := menu_piece("stat_up" if row[2] > row[1] else "stat_down")
			var arrow_x := AREA.position.x + 132 - text_width(line) - 12
			if arrow and arrow_x >= AREA.position.x + text_width(row[0]) + 4:
				draw_texture(arrow, Vector2(arrow_x, y - 8))
		text(Vector2(26, y), line, color, 132, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(26, y + 4, 132, 1), Color(1, 1, 1, 0.06))
		y += 16.0


func _draw_slots() -> void:
	text(Vector2(SLOT_X, 54), "WEARING", DIM)
	for i in SLOTS.size():
		var at := Vector2(SLOT_X, TOP + i * (SLOT_H + 5))
		var rect := Rect2(at, Vector2(SLOT_W, SLOT_H))
		if not nine("slot_row_selected" if i == slot_index else "slot_row", rect, 8, Color(1, 1, 1, 0.6 if choosing and i == slot_index else 1.0)):
			box(rect)
			if i == slot_index:
				cursor(rect, accent, not choosing)
		var worn := Party.equipped(hero.id, SLOTS[i])
		var spot := Rect2(at + Vector2(9, 8), Vector2(24, 24))
		text(at + Vector2(42, 15), SLOT_NAMES[i].to_upper(), DIM)
		if worn:
			item_icon(worn, spot)
			text(at + Vector2(42, 29), worn.display_name, Color.WHITE, SLOT_W - 46)
		else:
			icon(&"", spot, Color(0.3, 0.29, 0.38), SLOT_ICONS[mini(i, 3)])
			text(at + Vector2(42, 29), "Empty", FAINT)


## What to do next, in plain words. Goes away with Tutorial hints.
func help_line() -> String:
	if not Settings.hints:
		return ""
	if choosing:
		var item := options[option_index]
		if item and Party.equipped(hero.id, SLOTS[slot_index]) == item:
			return "%s is wearing this. Pick another one, or go back." % hero.display_name
		return "Choose EQUIP to put it on. The numbers on the left show what changes." if item else "Choose EQUIP to take it off."
	if options.is_empty():
		return "Nothing for this slot yet. Beaten enemies and hidden corners have gear."
	return "Pick a slot, then CHOOSE to see what fits it."


func _draw_help() -> void:
	var line := help_line()
	if line != "":
		paragraph(line, Vector2(SLOT_X + 2, TOP + SLOTS.size() * (SLOT_H + 5) + 10), SLOT_W - 4, GOLD)


func _draw_options() -> void:
	var found := Party.options_for(hero.id, SLOTS[slot_index]).size()
	text(Vector2(LIST_X, 54), "FITS THIS SLOT", DIM)
	text(Vector2(LIST_X, 54), str(found), DIM, LIST_W, HORIZONTAL_ALIGNMENT_RIGHT)
	box(Rect2(LIST_X, TOP, LIST_W, ROWS * ROW_H + 4))
	if options.is_empty():
		text(Vector2(LIST_X + 10, TOP + 16), "Nothing found for this slot yet.", FAINT)
	var first := first_row(option_index if choosing else 0, ROWS, options.size())
	for i in range(first, mini(first + ROWS, options.size())):
		var at := Vector2(LIST_X + 2, TOP + 2 + (i - first) * ROW_H)
		if choosing and i == option_index:
			cursor(Rect2(at, Vector2(LIST_W - 4, ROW_H)), accent)
		var item := options[i]
		if item == null:
			text(at + Vector2(28, 12), "Take it off", DIM)
			continue
		item_icon(item, Rect2(at + Vector2(7, 1), Vector2(16, 16)))
		var wearer := Party.wearer_of(item.id)
		text(at + Vector2(28, 12), item.display_name, Color.WHITE, LIST_W - 90)
		if Party.fresh.has(item.id):
			text(at + Vector2(0, 12), "NEW", GOLD, LIST_W - 14, HORIZONTAL_ALIGNMENT_RIGHT)
		elif wearer:
			text(at + Vector2(0, 12), wearer.display_name, wearer.accent.lightened(0.2), LIST_W - 14, HORIZONTAL_ALIGNMENT_RIGHT)
	scroll_bar(Vector2(LIST_X + LIST_W - 4, TOP + 2), ROWS * ROW_H, first, ROWS, options.size())


func _draw_details(item: EquipmentData) -> void:
	var at := Vector2(LIST_X, TOP + ROWS * ROW_H + 12)
	box(Rect2(at, Vector2(LIST_W, AREA.end.y - at.y)))
	if _notice_time > 0.0:
		text(at + Vector2(10, 14), _notice, GOOD, LIST_W - 20)
	elif item:
		text(at + Vector2(10, 14), item.display_name, item.icon_color.lightened(0.3), LIST_W - 20)
	if item:
		var y := paragraph(item.stat_line(), at + Vector2(10, 29), LIST_W - 20, GOLD)
		paragraph(item.description, Vector2(at.x + 10, y + 5), LIST_W - 20)
