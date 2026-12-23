extends Control
## Prototype HUD: lead hero, HP, who's on the bench, combo counter and controls.

@export var hero_path: NodePath

var _hero: HeroController
var _combo := 0
var _combo_timer := 0.0
var _toast_timer := 0.0

@onready var name_label: Label = $NameLabel
@onready var bench_label: Label = $BenchLabel
@onready var combo_label: Label = $ComboLabel
@onready var help_label: Label = $HelpLabel
@onready var toast_label: Label = $ToastLabel


func _ready() -> void:
	_hero = get_node_or_null(hero_path) as HeroController
	if _hero:
		_hero.hit_landed.connect(_on_hit_landed)
		_hero.hero_applied.connect(func(_h: HeroData) -> void: _refresh())
	Party.lead_changed.connect(func(_h: HeroData) -> void: _refresh())
	Party.hp_changed.connect(func(_id: StringName, _hp: int, _max: int) -> void: queue_redraw())
	Party.item_received.connect(_on_item_received)
	Party.leveled_up.connect(_on_leveled_up)
	Party.consumables_changed.connect(queue_redraw)
	Party.supply_found.connect(func(c: ConsumableData) -> void: _toast("Picked up %s" % c.display_name, c.icon_color.lightened(0.3), 2.0))
	Party.hero_fell.connect(func(fallen: HeroData, next: HeroData) -> void: _toast("%s is down.  %s steps in!" % [fallen.display_name, next.display_name], Color(1, 0.55, 0.5), 3.0))
	Party.equipment_changed.connect(queue_redraw)
	Party.leveled_up.connect(func(_id: StringName, _l: int) -> void: _refresh())
	combo_label.visible = false
	toast_label.visible = false
	_refresh()


func _process(delta: float) -> void:
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
			combo_label.visible = false
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.visible = _toast_timer > 0.0
	queue_redraw()


func _toast(text: String, color: Color, seconds: float) -> void:
	toast_label.text = text
	toast_label.add_theme_color_override(&"font_color", color)
	toast_label.visible = true
	_toast_timer = seconds


func _on_leveled_up(hero_id: StringName, level: int) -> void:
	var hero := Party.get_hero(hero_id)
	if hero == null:
		return
	if hero == Party.lead:
		toast_label.text = "%s reached level %d" % [hero.display_name, level]
		toast_label.add_theme_color_override(&"font_color", Color(1, 0.9, 0.5))
		toast_label.visible = true
		_toast_timer = 2.5


func _on_item_received(item: EquipmentData) -> void:
	toast_label.text = "Found %s.  Equip it from the pause menu (Esc / Start)" % item.display_name
	toast_label.add_theme_color_override(&"font_color", item.icon_color.lightened(0.3))
	toast_label.visible = true
	_toast_timer = 3.5


func _refresh() -> void:
	var lead := Party.lead
	if lead == null:
		return
	var art := _piece(UI_DIR + "hud_plate.png") != null
	name_label.position = Vector2(58, 5) if art else Vector2(8, 6)
	name_label.add_theme_font_size_override(&"font_size", 8 if art else 16)
	name_label.add_theme_constant_override(&"outline_size", 1 if art else 2)
	bench_label.position = Vector2(8, 116) if art else Vector2(8, 33)
	# The plate's name slot only fits a name; the level has its own spot (LEVEL_POS).
	name_label.text = lead.display_name if art else "%s  Lv %d" % [lead.display_name, Party.get_level(lead.id)]
	name_label.add_theme_color_override(&"font_color", lead.accent)
	var bench: PackedStringArray = []
	for h in Party.available():
		if h != lead:
			bench.append(h.display_name)
	bench_label.text = ("TAB  switch to " + ", ".join(bench)) if not bench.is_empty() else ""


func _on_hit_landed(_target: Node, _hit: HitInfo) -> void:
	_combo += 1
	_combo_timer = 1.2
	combo_label.visible = _combo >= 2
	combo_label.text = "%d HITS" % _combo


const UI_DIR := "res://assets/ui/ui_hud/"
const FACE_DIR := "res://assets/ui/portraits_hud/"
const PLATE_POS := Vector2(4, 4)
# Where things sit on the plate, in plate pixels (measured from the art).
const PORTRAIT := Rect2(11, 11, 33, 33)
const HP_TROUGH := Rect2(53.5, 20, 111.5, 9.7)
const XP_TROUGH := Rect2(53.5, 36, 111.5, 4.5)
const EMBER_TROUGH := Rect2(66, 47.5, 62, 7.5)
const LEVEL_POS := Vector2(132, 54)
const SLOT_POS := Vector2(6, 70)

var _tex_cache := {}


## A HUD piece from the UI sheets, or null if that art is not in the project yet.
func _piece(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func _draw() -> void:
	var lead := Party.lead
	if lead == null:
		return
	if _piece(UI_DIR + "hud_plate.png") == null:
		_draw_plain(lead)
		return
	var hp := Party.get_hp(lead.id)
	var max_hp := maxi(Party.max_hp_of(lead.id), 1)
	var hp_frac := clampf(hp / float(max_hp), 0.0, 1.0)
	var ember_frac := 0.0
	var has_ember: bool = _hero != null and _hero.hero != null and _hero.hero.super_move != &""
	if has_ember:
		ember_frac = _hero.ember / HeroController.EMBER_MAX
	draw_texture(_piece(UI_DIR + "hud_plate.png"), PLATE_POS)
	# Face: down, hurt, super ready or normal.
	var mood := "normal"
	if hp <= 0:
		mood = "down"
	elif hp_frac < 0.3:
		mood = "hurt"
	elif has_ember and ember_frac >= 1.0:
		mood = "super"
	var face := _piece(FACE_DIR + "%s_%s.png" % [lead.id, mood])
	if face == null:
		face = _piece(FACE_DIR + "%s_normal.png" % lead.id)
	if face:
		draw_texture(face, PLATE_POS + PORTRAIT.position + (PORTRAIT.size - face.get_size()) / 2.0)
	# Health: the grey fill strip, tinted in the hero's colour and cropped to the amount left.
	_draw_fill(_piece(UI_DIR + "hp_fill.png"), HP_TROUGH, hp_frac, lead.accent)
	# XP toward the next level (a thin gold line).
	var level := Party.get_level(lead.id)
	var xp_frac := 1.0 if level >= Party.LEVEL_CAP else Party.get_xp(lead.id) / float(Party.xp_to_next(level))
	var xp := XP_TROUGH.grow_individual(-1, -1, -1, -1)
	xp.position += PLATE_POS
	draw_rect(Rect2(xp.position, Vector2(xp.size.x * xp_frac, xp.size.y)), Color(1, 0.85, 0.4))
	# Ember meter: the full strip pulses when the super is ready.
	if has_ember:
		var full := ember_frac >= 1.0
		var strip := _piece(UI_DIR + ("ember_full.png" if full else "ember_fill.png"))
		var tint := Color.WHITE
		if full:
			tint = Color.WHITE.lerp(Color(1, 0.95, 0.7), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
		_draw_fill(strip, EMBER_TROUGH, ember_frac, tint)
	_draw_text(PLATE_POS + LEVEL_POS, "LV %d" % level, lead.accent)
	_draw_quick_item()


## Draw `strip` inside a trough, cropped (not squashed) to `frac` of its length.
func _draw_fill(strip: Texture2D, trough: Rect2, frac: float, tint: Color) -> void:
	if strip == null or frac <= 0.0:
		return
	var dest := Rect2(PLATE_POS + trough.position, trough.size)
	var width := dest.size.x * frac
	var src_w := strip.get_width() * frac
	draw_texture_rect_region(strip, Rect2(dest.position, Vector2(width, dest.size.y)), Rect2(0, 0, src_w, strip.get_height()), tint)


## Small HUD text in the game's pixel font, outlined so it reads over the level.
func _draw_text(at: Vector2, text: String, color: Color) -> void:
	var font := get_theme_default_font()
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 2, Color(0.03, 0.02, 0.06))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, color)


## The old rectangle HUD, used when the UI sheets are not in the project.
func _draw_plain(lead: HeroData) -> void:
	var hp := Party.get_hp(lead.id)
	var max_hp := maxi(Party.max_hp_of(lead.id), 1)
	var bar := Rect2(8, 20, 120, 6)
	draw_rect(bar.grow(1), Color(0.02, 0.02, 0.05))
	draw_rect(bar, Color(0.2, 0.12, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / float(max_hp), bar.size.y)), lead.accent)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / float(max_hp), 2)), lead.accent.lightened(0.4))
	var level := Party.get_level(lead.id)
	var xp_frac := 1.0 if level >= Party.LEVEL_CAP else Party.get_xp(lead.id) / float(Party.xp_to_next(level))
	var xp_bar := Rect2(8, 28, 120, 2)
	draw_rect(xp_bar, Color(0.12, 0.1, 0.2))
	draw_rect(Rect2(xp_bar.position, Vector2(xp_bar.size.x * xp_frac, 2)), Color(1, 0.88, 0.45))
	if _hero and _hero.hero and _hero.hero.super_move != &"":
		var frac := _hero.ember / HeroController.EMBER_MAX
		var ember_bar := Rect2(8, 32, 80, 3)
		draw_rect(ember_bar.grow(1), Color(0.02, 0.02, 0.05))
		var c := Color(1.0, 0.42, 0.12)
		if frac >= 1.0:
			c = c.lerp(Color(1, 0.95, 0.6), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
		draw_rect(Rect2(ember_bar.position, Vector2(ember_bar.size.x * frac, ember_bar.size.y)), c)
	_draw_quick_item()


## The quick-use slot under the plate: icon, name, how many, and credits.
func _draw_quick_item() -> void:
	var cons := Party.get_consumable(Party.quick_item)
	var art := _piece(UI_DIR + "hud_plate.png") != null
	var origin := SLOT_POS if art else Vector2(8, 46)
	if art:
		var n_have := Party.count_of(cons.id) if cons else 0
		var slot := _piece(UI_DIR + ("quick_slot.png" if n_have > 0 else "quick_slot_empty.png"))
		if slot:
			draw_texture(slot, origin)
		if cons:
			var icon := _piece("res://assets/ui/ui_icons/%s.png" % cons.id)
			if icon:
				draw_texture(icon, origin + (slot.get_size() - icon.get_size()) / 2.0, Color.WHITE if n_have > 0 else Color(0.4, 0.4, 0.45, 0.8))
			var c := cons.icon_color.lightened(0.3) if n_have > 0 else Color(0.5, 0.5, 0.55)
			_draw_text(origin + Vector2(31, 10), "%s x%d" % [cons.display_name, n_have], c)
			_draw_text(origin + Vector2(31, 20), "E use  C next", Color(0.6, 0.58, 0.7))
		var coin := _piece(UI_DIR + "credit_icon.png")
		var cy := origin.y + 30
		if coin:
			draw_texture(coin, Vector2(origin.x + 6, cy))
		_draw_text(Vector2(origin.x + 22, cy + 10), "%d" % Party.credits, Color(0.85, 0.8, 0.6))
		return
	if cons:
		var n := Party.count_of(cons.id)
		var c2 := cons.icon_color if n > 0 else Color(0.35, 0.35, 0.4)
		draw_rect(Rect2(origin, Vector2(8, 8)).grow(1), Color(0.02, 0.02, 0.05))
		draw_rect(Rect2(origin, Vector2(8, 8)), c2)
		_draw_text(origin + Vector2(13, 8), "%s x%d   E use  C next" % [cons.display_name, n], c2.lightened(0.3))
	_draw_text(origin + Vector2(0, 19), "%d cr" % Party.credits, Color(0.8, 0.8, 0.6))
