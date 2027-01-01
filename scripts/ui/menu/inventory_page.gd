class_name InventoryPage
extends MenuPage
## Everything the crew carries, in one shared inventory. LB / RB changes the tab.
## A on a piece of gear goes to the gear page to try it on; A on a healing item
## uses it, and X puts it on the quick-use button.

signal gear_chosen(item: EquipmentData)

enum Tab { WEAPONS, ARMOUR, ACCESSORIES, CONSUMABLES, MATERIALS, KEY_ITEMS }

const TAB_NAMES: Array[String] = ["WEAPONS", "ARMOUR", "ACCESSORIES", "CONSUMABLES", "MATERIALS", "KEY ITEMS"]
const COLUMNS := 9
const ROWS := 6
const CELL := 36.0
const GRID := Vector2(26, 78)
const DETAILS := Rect2(366, 78, 248, 246)

var tab := Tab.WEAPONS
var index := 0
## What's in the tab: {id, name, body, color, count, note, item, supply}.
var entries: Array[Dictionary] = []
var _notice := ""


func _init() -> void:
	super()
	title = "INVENTORY"


func enter() -> void:
	refresh()


func show_tab(which: Tab) -> void:
	tab = which
	index = 0
	refresh()


func refresh() -> void:
	entries = _entries(tab)
	index = clampi(index, 0, maxi(entries.size() - 1, 0))
	_notice = ""
	queue_redraw()


func _entries(of_tab: Tab) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match of_tab:
		Tab.CONSUMABLES:
			for id in Party.carried():
				var c := Party.get_consumable(id)
				out.append({"id": id, "name": c.display_name, "body": c.description, "color": c.icon_color,
					"count": Party.count_of(id), "note": c.effect_line(), "supply": c})
		Tab.MATERIALS:
			var stuff := Party.materials.values()
			stuff.sort_custom(func(a: MaterialData, b: MaterialData) -> bool: return a.order < b.order)
			for m: MaterialData in stuff:
				if Party.material_count(m.id) > 0:
					out.append({"id": m.id, "name": m.display_name, "body": m.description, "color": m.icon_color,
						"count": Party.material_count(m.id), "note": "From: " + m.source})
		Tab.KEY_ITEMS:
			if Party.ember_cores() > 0:
				out.append({"id": &"ember_core", "name": "Ember Core", "body": "Warmth from the old Beacon, shared by the whole crew.",
					"color": Color(1.0, 0.6, 0.25), "count": Party.ember_cores(), "note": "Max HP %+d for everyone" % (Party.ember_cores() * Party.CORE_HP)})
			for id in Party.keepsakes:
				var c := Party.get_collectable(id)
				if c and c.kind == CollectableData.Kind.MEMORY:
					out.append({"id": id, "name": c.title, "body": c.body, "color": c.color, "count": 1, "note": "", "fallback": MenuPage.collectable_icon_id(c)})
		_:
			var gear := Party.owned.map(Party.get_item)
			gear.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
				return a.slot < b.slot if a.slot != b.slot else a.display_name < b.display_name)
			for item: EquipmentData in gear:
				if _tab_of(item) == of_tab and not _is_secret(item):
					out.append({"id": item.id, "name": item.display_name, "body": item.description, "color": item.icon_color,
						"count": 1, "note": item.stat_line(), "item": item})
	return out


func _tab_of(item: EquipmentData) -> Tab:
	match item.slot:
		EquipmentData.Slot.WEAPON:
			return Tab.WEAPONS
		EquipmentData.Slot.ACCESSORY:
			return Tab.ACCESSORIES
	return Tab.ARMOUR


## The starting weapon of a hero who hasn't joined yet would give them away.
func _is_secret(item: EquipmentData) -> bool:
	return Party.JOINING_ITEMS.values().has(item.id) and not Party.unlocked.has(item.hero_id)


func handle_input() -> bool:
	var turn := step_group()
	if turn != 0:
		show_tab(wrapi(tab + turn, 0, TAB_NAMES.size()) as Tab)
		Sfx.play(&"ui_move")
		return false
	if entries.is_empty():
		return false
	var move := step_x() + step_y() * COLUMNS
	if move != 0:
		# Down from a full row to a shorter last one goes to its end.
		var to := index + move
		if step_y() > 0 and to >= entries.size() and to / COLUMNS == (entries.size() - 1) / COLUMNS:
			to = entries.size() - 1
		if to >= 0 and to < entries.size() and to != index:
			index = to
			_notice = ""
			Sfx.play(&"ui_move")
			queue_redraw()
	elif pressed(&"ui_accept"):
		choose()
	elif pressed(&"attack_light") and entries[index].has("supply"):
		Party.quick_item = entries[index].id
		Party.consumables_changed.emit()
		Sfx.play(&"equip")
		queue_redraw()
	return false


func choose() -> void:
	if entries.is_empty():
		return
	var entry := entries[index]
	if entry.has("item"):
		if Party.unlocked.has(entry.item.hero_id) or entry.item.hero_id == &"":
			Sfx.play(&"ui_accept")
			gear_chosen.emit(entry.item)
	elif entry.has("supply"):
		var used := Party.use_consumable(entry.id)
		refresh()
		if used:
			_notice = "Used"
		else:
			_notice = "Nobody needs reviving" if entry.supply.revives else "%s is at full health" % Party.lead.display_name
			Sfx.play(&"ui_back")


func hints() -> Array:
	var out := []
	if not entries.is_empty() and entries[index].has("item"):
		out.append(["pad_a", "key_enter", "TRY ON"])
	elif not entries.is_empty() and entries[index].has("supply"):
		out.append(["pad_a", "key_enter", "USE"])
		out.append(["pad_x", "J", "QUICK SLOT"])
	out.append(["pad_rb", "key_tab", "NEXT TAB"])
	return out


func _draw() -> void:
	var w := AREA.size.x / TAB_NAMES.size()
	for i in TAB_NAMES.size():
		var at := Vector2(AREA.position.x + i * w, AREA.position.y)
		var plated := plate("subtab_on" if i == tab else "subtab_off", Rect2(at, Vector2(w - 4, 18)))
		if not plated:
			if i == tab:
				draw_rect(Rect2(at, Vector2(w - 4, 18)), Color(accent, 0.2))
			draw_rect(Rect2(at + Vector2(0, 18), Vector2(w - 4, 1)), accent if i == tab else LINE)
		var ink := DIM
		if i == tab:
			ink = ON_TAB_TEXT if plated else Color.WHITE
		text(at + Vector2(0, 12), TAB_NAMES[i], ink, w - 4, HORIZONTAL_ALIGNMENT_CENTER)
	var first := first_row(index / COLUMNS, ROWS, ceili(entries.size() / float(COLUMNS)))
	for i in COLUMNS * ROWS:
		_draw_cell(i + first * COLUMNS, GRID + Vector2(i % COLUMNS, i / COLUMNS) * CELL)
	scroll_bar(Vector2(GRID.x + COLUMNS * CELL, GRID.y), ROWS * CELL, first, ROWS, ceili(entries.size() / float(COLUMNS)))
	box(DETAILS)
	if entries.is_empty():
		text(DETAILS.position + Vector2(12, 18), "Nothing here yet.", FAINT)
	else:
		_draw_details(entries[index])


func _draw_entry_icon(entry: Dictionary, rect: Rect2) -> void:
	if entry.has("item"):
		item_icon(entry.item, rect)
	else:
		var fallback: String = entry.get("fallback", "keepsake" if tab == Tab.KEY_ITEMS else "")
		icon(entry.id, rect, entry.color, fallback)


func _draw_cell(i: int, at: Vector2) -> void:
	var rect := Rect2(at, Vector2(CELL - 3, CELL - 3))
	var drawn := false
	if i >= entries.size():
		if not plate("item_cell_empty", rect):
			box(rect)
		return
	var entry := entries[i]
	drawn = plate("item_cell_selected" if i == index else "item_cell", rect)
	if not drawn:
		box(rect)
		if i == index:
			draw_rect(rect, Color(accent, 0.22))
			draw_rect(rect, accent, false, 1.0)
	_draw_entry_icon(entry, Rect2(at + Vector2(4, 4), Vector2(24, 24)))
	if entry.count > 1:
		draw_string_outline(get_theme_default_font(), at + Vector2(0, 30), str(entry.count), HORIZONTAL_ALIGNMENT_RIGHT, 31, 8, 3, Color(0.03, 0.02, 0.06))
		text(at + Vector2(0, 30), str(entry.count), Color.WHITE, 31, HORIZONTAL_ALIGNMENT_RIGHT)
	if Party.fresh.has(entry.id):
		text(at + Vector2(3, 10), "NEW", GOLD)
	var wearer := Party.wearer_of(entry.id) if entry.has("item") else null
	if wearer:
		var corner := Rect2(at + Vector2(20, 20), Vector2(12, 12))
		draw_rect(corner, wearer.accent)
		text(corner.position + Vector2(0, 9), wearer.display_name[0], Color(0.05, 0.03, 0.08), 13, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_details(entry: Dictionary) -> void:
	var at := DETAILS.position + Vector2(12, 12)
	var width := DETAILS.size.x - 24
	_draw_entry_icon(entry, Rect2(at, Vector2(48, 48)))
	var x := at.x + 58
	var meta_w := width - 58
	var name_end := paragraph(entry.name, Vector2(x, at.y + 10), meta_w, entry.color.lightened(0.3))
	var kind_y := maxf(at.y + 34, name_end + 4)
	var sub_y := kind_y + 13
	if entry.has("item"):
		var item: EquipmentData = entry.item
		var kind: String = GearPage.SLOT_NAMES[item.slot]
		if item.hero_id != &"":
			var who := Party.get_hero(item.hero_id)
			kind = "%s's weapon" % who.display_name if who and Party.unlocked.has(who.id) else "Someone else's weapon"
		text(Vector2(x, kind_y), kind, DIM, meta_w)
		var wearer := Party.wearer_of(item.id)
		text(Vector2(x, sub_y), "Worn by " + wearer.display_name if wearer else "In the bag", wearer.accent.lightened(0.2) if wearer else FAINT, meta_w)
	elif entry.has("supply"):
		text(Vector2(x, kind_y), "Carrying %d of %d" % [entry.count, entry.supply.max_stack], DIM, meta_w)
		if Party.quick_item == entry.id:
			text(Vector2(x, sub_y), "On the quick slot", GOLD, meta_w)
	elif tab == Tab.MATERIALS:
		text(Vector2(x, kind_y), "You have %d" % entry.count, DIM, meta_w)
	var line_y := maxf(at.y + 58, sub_y + 8)
	draw_rect(Rect2(at.x, line_y, width, 1), LINE)
	var y := line_y + 16
	if entry.note != "":
		y = paragraph(entry.note, Vector2(at.x, y), width, GOLD) + 6
	y = paragraph(entry.body, Vector2(at.x, y), width) + 8
	if _notice != "":
		text(Vector2(at.x, y), _notice, GOOD if _notice == "Used" else BAD)
