class_name MenuPage
extends Control
## One page of the pause menu (scripts/ui/equip_menu.gd). A page reads its own
## buttons in handle_input() and draws itself in _draw(), inside AREA. To add
## one, extend this and list it in the menu's `pages`.

## Where a page may draw, inside the menu's frame.
const AREA := Rect2(26, 46, 588, 278)
const DIM := Color(0.6, 0.58, 0.72)
const FAINT := Color(0.45, 0.43, 0.55)
const BODY := Color(0.86, 0.84, 0.94)
const GOLD := Color(1.0, 0.78, 0.4)
const GOOD := Color(0.5, 1.0, 0.6)
const BAD := Color(1.0, 0.45, 0.45)
const LINE := Color(1, 1, 1, 0.12)
const DISPLAY_FONT := preload("res://assets/fonts/PixelifySans-Regular.woff2")
const ICON_DIRS: Array[String] = ["res://assets/ui/ui_icons/", "res://assets/ui/ui_icons_2/", "res://assets/ui/ui_icons_3/",
		"res://assets/ui/ui_icons_4/"]
const FACE_DIR := "res://assets/ui/portraits_hud/"
const SLOT_ICONS: Array[String] = ["slot_weapon", "slot_body", "slot_head", "slot_accessory"]
const COLLECTABLE_SET_ICONS: Dictionary = {
	"Ember Cores": "ember_core",
	"Lost memories": "collect_memory",
	"Echo Shards": "collect_echo_shard",
	"Capsule toys": "collect_capsule_toy",
	"Station stamps": "collect_station_stamp",
	"Meridian tickets": "collect_meridian_ticket",
	"Dojo name tags": "collect_dojo_tag",
	"Paper charms": "collect_paper_charm",
	"Old postcards": "collect_postcard",
	"Dockers' tallies": "collect_docker_tally",
	"Return tickets": "collect_return_ticket",
	"Glass reeds": "collect_glass_reed",
}
## Panels, tabs and rows drawn from assets/ui/ui_menu/ (tools/slice_ui.py). Each
## drawing function falls back to plain rectangles when a piece is missing.
const MENU_DIR := "res://assets/ui/ui_menu/"
## The active tab plates are pale steel, so their words are dark.
const ON_TAB_TEXT := Color(0.07, 0.06, 0.13)

## The name on its tab.
var title := ""
var accent := Color(0.35, 0.92, 1.0)

static var _pictures := {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Called each time the page comes up.
func enter() -> void:
	queue_redraw()


## Called each frame while the page is up. Return true if B / Esc was used to
## step back inside the page, so that the menu doesn't close as well.
func handle_input() -> bool:
	return false


## Button prompts for the bottom of the menu: [pad glyph, key, what it does].
## A key is a glyph name (key_enter) or the letter to print on a blank keycap.
func hints() -> Array:
	return []


# --- For handle_input ---------------------------------------------------

func pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action)


## Up or down this frame: -1, 0 or 1.
func step_y() -> int:
	return int(pressed(&"ui_down") or pressed(&"move_down")) - int(pressed(&"ui_up") or pressed(&"move_up"))


func step_x() -> int:
	return int(pressed(&"ui_right") or pressed(&"move_right")) - int(pressed(&"ui_left") or pressed(&"move_left"))


## LB / RB: the heroes of the gear page, the tabs of the inventory.
func step_group() -> int:
	return int(pressed(&"switch_hero")) - int(pressed(&"guard"))


## The first row to show so that the chosen one is on screen.
static func first_row(chosen: int, rows: int, total: int) -> int:
	return clampi(chosen - rows + 1, 0, maxi(total - rows, 0))


# --- For _draw ----------------------------------------------------------

## One line of text with its baseline at `at`. A width cuts it off there.
func text(at: Vector2, line: String, color := BODY, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(get_theme_default_font(), at, Party.with_names(line), align, width, 8, color)


func heading(at: Vector2, line: String, color: Color, font_size := 16) -> void:
	draw_string(DISPLAY_FONT, at, Party.with_names(line), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func text_width(line: String) -> float:
	return get_theme_default_font().get_string_size(Party.with_names(line), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x


## Wrapped text. Returns the baseline for whatever comes after it.
func paragraph(body: String, at: Vector2, width: float, color := BODY) -> float:
	var font := get_theme_default_font()
	body = Party.with_names(body)
	draw_multiline_string(font, at, body, HORIZONTAL_ALIGNMENT_LEFT, width, 8, -1, color)
	return at.y + font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, width, 8).y


func box(rect: Rect2) -> void:
	if rect.size.x >= 30.0 and rect.size.y >= 30.0 and nine("detail_panel", rect, 6):
		return
	draw_rect(rect, Color(0.035, 0.03, 0.075, 0.9))
	draw_rect(rect, LINE, false, 1.0)


## The bar behind the chosen row, brighter while it has the cursor.
func cursor(rect: Rect2, color: Color, active := true) -> void:
	if nine("row_highlight" if active else "row_idle", rect, 3):
		return
	draw_rect(rect, Color(color, 0.22 if active else 0.08))
	draw_rect(Rect2(rect.position, Vector2(2, rect.size.y)), Color(color, 1.0 if active else 0.4))


## A piece from the menu sheet, or null if it isn't drawn yet.
static func menu_piece(piece_name: String) -> Texture2D:
	return picture(MENU_DIR + piece_name + ".png")


## A stretchable panel from the menu sheet: the corners keep their size and the
## sides and middle stretch. Returns false (drawing nothing) if the piece is missing.
static func nine_on(item: CanvasItem, piece_name: String, rect: Rect2, margin: int, tint := Color.WHITE) -> bool:
	var tex := menu_piece(piece_name)
	if tex == null:
		return false
	RenderingServer.canvas_item_add_nine_patch(item.get_canvas_item(), rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2(margin, margin), Vector2(margin, margin), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	return true


func nine(piece_name: String, rect: Rect2, margin: int, tint := Color.WHITE) -> bool:
	return nine_on(self, piece_name, rect, margin, tint)


## A flat piece stretched to fill `rect` (tabs, cells). False if it's missing.
func plate(piece_name: String, rect: Rect2, tint := Color.WHITE) -> bool:
	var tex := menu_piece(piece_name)
	if tex == null:
		return false
	draw_texture_rect(tex, rect, false, tint)
	return true


## A scroll bar, when there are more rows than fit.
func scroll_bar(at: Vector2, height: float, first: int, rows: int, total: int) -> void:
	if total > rows:
		draw_rect(Rect2(at, Vector2(2, height)), LINE)
		draw_rect(Rect2(at + Vector2(0, height * first / total), Vector2(2, height * rows / total)), accent)


static func picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if tex == null:
			# Fallback when PNGs have not yet been imported by the Godot editor.
			var abs_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_path):
				var img := Image.load_from_file(abs_path)
				if img and not img.is_empty():
					tex = ImageTexture.create_from_image(img)
		_pictures[path] = tex
	return _pictures[path]


## An icon by id from the ui_icons sheets, or null if it isn't drawn yet.
static func icon_art(id: String) -> Texture2D:
	for dir in ICON_DIRS:
		var art := picture(dir + id + ".png")
		if art:
			return art
	return null


## Icon id for a collectable pickup or key-item entry, matched by kind or set.
static func collectable_icon_id(data: CollectableData) -> String:
	if data == null:
		return "keepsake"
	if data.kind == CollectableData.Kind.EMBER_CORE:
		return "ember_core"
	if data.kind == CollectableData.Kind.MEMORY:
		return "collect_memory"
	return COLLECTABLE_SET_ICONS.get(data.set_name, "keepsake")


## Draws an icon by id, or `fallback` in `color` if it has no art yet.
func icon(id: StringName, rect: Rect2, color: Color, fallback := "") -> void:
	var art := icon_art(id)
	if art:
		draw_texture_rect(art, rect, false)
		return
	art = icon_art(fallback) if fallback != "" else null
	if art:
		draw_texture_rect(art, rect, false, color.lightened(0.25))
		return
	var c := rect.get_center()
	var r := rect.size.x * 0.3
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), color)


func item_icon(item: EquipmentData, rect: Rect2) -> void:
	icon(item.id, rect, item.icon_color, SLOT_ICONS[item.slot])


func face(hero: HeroData, rect: Rect2, faded := false) -> void:
	var down := Party.get_hp(hero.id) <= 0
	var art := picture(FACE_DIR + "%s_%s_menu.png" % [hero.id, "down" if down else "normal"])
	if art:
		draw_texture_rect(art, rect, false, Color(1, 1, 1, 0.45 if faded else 1.0))
	else:
		draw_rect(rect, Color(hero.accent, 0.45 if faded else 1.0))
