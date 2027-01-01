extends Node
## Every name, note and number the game can show fits the box it's drawn in.
## New items, quests and places are checked by themselves: if one fails, shorten
## the words or give the box more room. (Talk is checked by story_test.)

const TITLE_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const SCENES := ["res://scenes/levels", "res://scenes/areas", "res://scenes/hub", "res://scenes/story", "res://scenes/enemies"]

var failures := 0
var checked := 0
var font: Font


func _ready() -> void:
	font = ThemeDB.get_project_theme().default_font
	_hud()
	_menu()
	_quests()
	_sets()
	_bunker()
	_scenes()
	check(checked > 1000, "there are words to measure (%d)" % checked)
	print("text_fit_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failures += 1
		print("  FAIL  ", what)


func line(where: String, words: String, width: float, size := 8, with: Font = null) -> void:
	var w := (with if with else font).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	check(w <= width, "%s is %d wide, room for %d: %s" % [where, w, width, words])


func tall(words: String, width: float) -> float:
	return font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, 8).y


func block(where: String, words: String, height: float, room: float) -> void:
	check(height <= room, "%s is %d high, room for %d: %s" % [where, height, room, words])


func _hud() -> void:
	# The combo counter, as the HUD really places it.
	var hud: Control = load("res://scenes/ui/hud.tscn").instantiate()
	add_child(hud)
	var label: Label = hud.combo_label
	for hits in [2, 10, 88, 128, 999, 2000]:
		hud._combo = hits - 1
		hud._on_hit_landed(null, HitInfo.new())
		var size := label.get_theme_font(&"font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size"))
		var window := Rect2(hud._combo_plate_at() + hud.COMBO_WINDOW.position, hud.COMBO_WINDOW.size)
		check(label.position.x >= window.position.x - 1.0 and label.position.x + size.x <= window.end.x + 1.0, "the combo counter stays in its plate: %s" % label.text)
		check(absf(label.position.y + size.y * 0.5 - window.get_center().y) <= 1.0, "the combo counter is level in its plate: %s" % label.text)
	hud.queue_free()
	for hero: HeroData in Party.roster:
		line("hero plate", hero.display_name, 52)
		block("crew card", hero.field_note, tall(hero.field_note, CrewPicker.CARD.x - 28), 22)
	for item: EquipmentData in Party.items.values():
		line("found ribbon", "Found %s.  Press Right stick right to put it on" % item.display_name, 560)
	for c: ConsumableData in Party.consumables.values():
		line("found ribbon", "%s.  %s" % [c.display_name, c.effect_line()], 560)
	# Two lines of talk end above the box's lower edge.
	var talk := StoryCaption.FONT
	var end := 34.0 + talk.get_height(StoryCaption.TEXT_SIZE) + talk.get_descent(StoryCaption.TEXT_SIZE)
	check(end <= StoryCaption.BOX.size.y - 7.0, "two lines of talk fit the caption box (%d)" % end)


func _menu() -> void:
	var menu := PauseMenu.new()
	for page in menu.pages:
		var size := UiKit.fit_size(MenuPage.DISPLAY_FONT, page.title, PauseMenu.TAB_W - 18.0, 12)
		line("menu tab", page.title, PauseMenu.TAB_W - 18.0, size, MenuPage.DISPLAY_FONT)
	menu.free()
	for item: EquipmentData in Party.items.values():
		line("gear slot", item.display_name, GearPage.SLOT_W - 46)
		line("gear list", item.display_name, GearPage.LIST_W - 90)
		var w := GearPage.LIST_W - 20
		block("gear details", item.display_name, 34 + tall(item.stat_line(), w) + tall(item.description, w), MenuPage.AREA.end.y - GearPage.TOP - GearPage.ROWS * GearPage.ROW_H - 12)
		w = InventoryPage.DETAILS.size.x - 24
		block("inventory details", item.display_name, 110 + tall(item.stat_line(), w) + tall(item.description, w), InventoryPage.DETAILS.size.y)
	for entry: LoreData in Party.lore_items.values():
		line("lore list", entry.title, LorePage.LIST_W - 12)
		line("lore place", "%s  -  %s" % [entry.category.to_upper(), entry.location], QuestLog.DETAILS_W)
		block("lore page", entry.title, 58 + tall(entry.body, QuestLog.DETAILS_W), MenuPage.AREA.size.y)
		line("area banner", entry.title, 376, 20, TITLE_FONT)


func _quests() -> void:
	for q: QuestData in Party.quests.values():
		line("quest list", q.title, QuestLog.LIST_W - 50)
		line("quest giver", "%s  -  %s" % [q.giver, q.place], QuestLog.DETAILS_W)
		var h := 60.0
		for step in q.steps:
			h += tall(step.text + "  0 / 3", QuestLog.DETAILS_W - 13) + 4.0
			line("quest card", "%s  0 / 3" % step.text, 600)
			if q.hero != &"":
				line("quest tracker", step.text + "  0/3", 318, 7)
		block("quest page", q.title, h + maxf(tall(q.summary, QuestLog.DETAILS_W), tall(q.ending, QuestLog.DETAILS_W)), MenuPage.AREA.size.y)
		line("courier title", "Turn in: " + q.title, HubPanel.LIST.size.x - 28, 16)
		line("courier row", "%s  ·  Reward: %s" % [q.place, q.reward_text()], 300)
		line("courier notice", "Pinned '%s'. Report to the Courier when done." % q.title, HubPanel.LIST.size.x - 28)


## Long sets of collectables are cut into pages, and every one is on a page.
func _sets() -> void:
	var page := QuestLog.new()
	add_child(page)
	for c: CollectableData in Party.collectables.values():
		Party.mark(c.id)
	var long := 0
	for row in page.rows():
		if not row.has("set"):
			continue
		var items := page.set_items(row)
		var starts := page.leaves(items)
		long += int(starts.size() > 1)
		for i in starts.size():
			var h := 0.0
			for c in items.slice(starts[i], starts[i + 1] if i + 1 < starts.size() else items.size()):
				h += page.item_height(c)
			block("collectables page", row.set, h, QuestLog.DETAILS_H)
	check(long > 0, "some sets need a second page")
	page.queue_free()


func _bunker() -> void:
	for entry: LoreData in Party.lore_items.values():
		for words in HubPanel.split_pages(entry.body):
			block("reading box", words, tall(words, HubPanel.BOX.size.x - HubPanel.TALK_X - 12), font.get_height(8) * 3.1)
	for m in MissionData.all():
		block("city map briefing", m.briefing, tall(m.briefing, WorldMap.INFO.size.x - WorldMap.PICTURE.x - 32), font.get_height(8) * 2.1)


## Names written in the scenes: areas, doors, bosses and what the Hollow say.
func _scenes() -> void:
	for dir: String in SCENES:
		for file in ResourceLoader.list_directory(dir):
			if not file.ends_with(".tscn"):
				continue
			var state := (load(dir.path_join(file)) as PackedScene).get_state()
			for i in state.get_node_count():
				for p in state.get_node_property_count(i):
					var words: Variant = state.get_node_property_value(i, p)
					if words is String:
						_scene_text("%s %s" % [file, state.get_node_name(i)], state.get_node_property_name(i, p), words)


func _scene_text(where: String, property: StringName, words: String) -> void:
	match property:
		&"title":
			line(where + " banner", words, 376, 20, TITLE_FONT)
			line(where + " boss card", words, BossCard.OPEN_W, UiKit.fit_size(font, words, BossCard.OPEN_W, 26))
		&"subtitle":
			line(where + " banner", words, 376)
		&"boss_title":
			line(where + " boss bar", words, 160, 10)
			line(where + " boss card", words, BossCard.OPEN_W, UiKit.fit_size(font, words, BossCard.OPEN_W, 26))
		&"boss_subtitle":
			line(where + " boss bar", words, 130)
		&"line":
			block(where, words, tall(words, 180), font.get_height(8) * 2.1)
