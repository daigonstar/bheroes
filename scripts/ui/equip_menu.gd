class_name PauseMenu
extends Control
## The pause menu: a frame with six pages, each its own script in
## scripts/ui/menu/. Built for a controller first: LT / RT turns the page, LB /
## RB changes hero or tab, d-pad or stick moves, A chooses, B goes back and
## Start closes. Keyboard: Q / E, Z / X, arrows or WASD,
## Enter, Esc.

signal opened
signal closed

const PANEL := Rect2(14, 10, 612, 340)
## Whatever is in this group (talk, notices, prompts) is hidden while the menu is up.
const COVERED := &"under_menu"
const TAB_W := 72.0
const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const GLYPH_DIR := "res://assets/ui/ui_glyphs/"

var is_open := false
var gear := GearPage.new()
var inventory := InventoryPage.new()
var quest_log := QuestLog.new()
var lore := LorePage.new()
var comms := CommsPage.new()
var system := SystemPage.new()
## Opened from the System page, in its place. It has no tab of its own.
var controls := ControlsPage.new()
var pages: Array[MenuPage] = [gear, inventory, quest_log, lore, comms, system]
var page_index := 0
var _using_pad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for page: MenuPage in pages + [controls]:
		add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory.gear_chosen.connect(func(item: EquipmentData) -> void:
		show_page(gear)
		gear.show_item(item))
	system.chosen.connect(_on_system_chosen)
	controls.done.connect(show_page.bind(system, false))
	closed.connect(func() -> void: get_tree().set_group(COVERED, &"visible", true))


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_using_pad = true
	elif event is InputEventKey:
		_using_pad = false


func _process(_delta: float) -> void:
	if not is_open:
		# Paused already: some other screen is up, such as the ward map.
		if Input.is_action_just_pressed(&"pause") and not get_tree().paused:
			open()
		return
	queue_redraw()
	if controls.visible:
		controls.handle_input()
		return
	if Input.is_action_just_pressed(&"menu_page_next") or Input.is_action_just_pressed(&"menu_page_prev"):
		var step := 1 if Input.is_action_just_pressed(&"menu_page_next") else -1
		Sfx.play(&"ui_move")
		show_page(pages[wrapi(page_index + step, 0, pages.size())])
		return
	# Esc is both pause and back. Inside a page it steps back first.
	if pages[page_index].handle_input() or not is_open:
		return
	if Input.is_action_just_pressed(&"pause") or Input.is_action_just_pressed(&"ui_cancel"):
		close()


## Opens on the page it was last on, with whoever is leading. If they have found
## gear nobody has looked at, it opens on that instead, one press from wearing it.
func open() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	get_tree().set_group(COVERED, &"visible", false)
	gear.hero = Party.lead
	var found := Party.fresh_for(Party.lead.id) if Party.lead else null
	if found:
		show_page(gear)
		gear.show_item(found)
		gear.opened_on = found
	else:
		show_page(pages[page_index])
	Sfx.play(&"menu_open")
	opened.emit()


func close() -> void:
	is_open = false
	visible = false
	if gear.opened_on:
		Party.fresh.erase(gear.opened_on.id)
		gear.opened_on = null
	Sfx.play(&"menu_close")
	closed.emit()
	# B closes the menu and is also the dodge button. Stay paused until the
	# next physics tick is over, so the hero never sees the press that closed it.
	await get_tree().physics_frame
	await get_tree().process_frame
	if not is_open:
		get_tree().paused = false


func show_page(page: MenuPage, from_top := true) -> void:
	controls.visible = false
	page_index = pages.find(page)
	for p in pages:
		p.visible = p == page
	if from_top:
		page.enter()
	queue_redraw()


func _on_system_chosen(id: StringName) -> void:
	match id:
		&"resume":
			close()
		&"map":
			is_open = false
			visible = false
			get_tree().paused = false  # the map pauses for itself
			closed.emit()
			get_tree().get_first_node_in_group(&"ward_map").open()
		&"controls":
			system.visible = false
			controls.visible = true
			controls.enter()
		&"bunker":
			go_to_bunker()
		&"quit":
			quit_to_title()


## Save and go back to the title screen. Continue starts from the last checkpoint.
func quit_to_title() -> void:
	if Saves.slot > 0 and not Saves.save_now():
		system.notice = "Couldn't save"
		system.queue_redraw()
		return
	Saves.slot = 0  # saved already
	is_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


## Leave a ward that's open to walk around in. The hub saves on arrival.
func go_to_bunker() -> void:
	is_open = false
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(Saves.HUB_SCENE)


# --- Drawing ------------------------------------------------------------

func _plate(piece_name: String, rect: Rect2) -> bool:
	var tex := MenuPage.menu_piece(piece_name)
	if tex == null:
		return false
	draw_texture_rect(tex, rect, false)
	return true


func _draw() -> void:
	var page := pages[page_index]
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.01, 0.05, 0.7))
	var framed := MenuPage.nine_on(self, "menu_frame", PANEL, 16)
	if not framed:
		draw_rect(PANEL, Color(0.07, 0.06, 0.12, 0.97))
		draw_rect(PANEL, page.accent.darkened(0.3), false, 1.0)
		draw_rect(Rect2(PANEL.position, Vector2(PANEL.size.x, 2)), page.accent)
	var x := PANEL.position.x + 12
	if controls.visible:  # no turning the page from there
		x += 23
	else:
		x = _draw_glyph("pad_lt", "Q", Vector2(x, 16)) + 6
	for i in pages.size():
		var on := i == page_index
		var tab := Rect2(x, 15, TAB_W - 4, 20)
		var plated := _plate("tab_on" if on else "tab_off", tab)
		if on and not plated:
			draw_rect(Rect2(x, 13, TAB_W - 4, 22), Color(page.accent, 0.2))
			draw_rect(Rect2(x, 34, TAB_W - 4, 2), page.accent)
		var ink := MenuPage.DIM
		if on:
			ink = MenuPage.ON_TAB_TEXT if plated else Color.WHITE
		# Shrink the label until it fits inside its tab (long names like INVENTORY used to spill out).
		var size := 16
		while size > 8 and MenuPage.DISPLAY_FONT.get_string_size(pages[i].title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > TAB_W - 12:
			size -= 1
		draw_string(MenuPage.DISPLAY_FONT, Vector2(x, 28 + (16 - size) / 4), pages[i].title, HORIZONTAL_ALIGNMENT_CENTER, TAB_W - 4, size, ink)
		x += TAB_W
	if not controls.visible:
		_draw_glyph("pad_rt", "E", Vector2(x + 2, 16))
	draw_rect(Rect2(PANEL.position.x + 1, 36, PANEL.size.x - 2, 1), MenuPage.LINE)
	var font := get_theme_default_font()
	var coin := MenuPage.picture("res://assets/ui/ui_hud/credit_icon.png")
	var credits := str(Party.credits)
	var w := font.get_string_size(credits, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(font, Vector2(614 - w, 27), credits, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MenuPage.GOLD)
	if coin:
		draw_texture(coin, Vector2(598 - w, 17))
	x = PANEL.position.x + 12
	for hint: Array in (controls.hints() if controls.visible else page.hints()) + [["pad_b", "key_esc", "BACK"]]:
		x = _draw_glyph(hint[0], hint[1], Vector2(x, 330)) + 4
		draw_string(font, Vector2(x, 341), hint[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, MenuPage.DIM)
		x += font.get_string_size(hint[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 14


## A button prompt for the device in use. Returns the x where it ends.
func _draw_glyph(pad: String, key: String, at: Vector2) -> float:
	var named := key.begins_with("key_")
	var art := MenuPage.picture(GLYPH_DIR + (pad if _using_pad else (key if named else "key_blank")) + ".png")
	if art == null:
		return at.x
	draw_texture(art, at)
	if not _using_pad and not named:
		draw_string(get_theme_default_font(), at + Vector2(0, 11), key, HORIZONTAL_ALIGNMENT_CENTER, art.get_width(), 8, Color(0.85, 0.9, 0.95))
	return at.x + art.get_width()
