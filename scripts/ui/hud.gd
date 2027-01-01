extends Control
## Prototype HUD: lead hero, HP, who's on the bench, combo counter and controls.

@export var hero_path: NodePath

const UI_DIR := "res://assets/ui/ui_hud/"
const FACE_DIR := "res://assets/ui/portraits_hud/"
const BANNER_DIR := "res://assets/ui/ui_banners/"
const GLYPH_DIR := "res://assets/ui/ui_glyphs/"
const PLATE_POS := Vector2(4, 4)
const PORTRAIT := Rect2(11, 11, 33, 33)
const HP_TROUGH := Rect2(53.5, 20, 111.5, 9.7)
const XP_TROUGH := Rect2(52.0, 34.0, 115.0, 8.0)
const EMBER_TROUGH := Rect2(66, 47.5, 62, 7.5)
## The dark window in the combo plate, clear of its slanted ends.
const COMBO_WINDOW := Rect2(28, 4, 44, 13)
const COMBO_SIZE := 12
const SLOT_POS := Vector2(6, 70)
## The row at the bottom of the screen: which button does what.
const LEGEND := [[&"move_left", "MOVE"], [&"jump", "JUMP"], [&"attack_light", "LIGHT"], [&"attack_heavy", "HEAVY"],
	[&"dash", "DASH"], [&"dodge", "DODGE"], [&"guard", "GUARD"], [&"super", "SUPER"], [&"use_item", "ITEM"],
	[&"cycle_item", "NEXT"], [&"map", "MAP"], [&"pause", "MENU"]]

var _hero: HeroController
var _combo := 0
var _combo_timer := 0.0
var _combo_move := ""
var _toast_timer := 0.0
var _banner_name := ""
var _banner_timer := 0.0
var _using_pad := false
var _super_was_ready := false
var _low_hp_warned := false
## The small map in the top right corner. The combo counter sits under it.
var _minimap := Minimap.new()
## On-screen objective card for active or waiting character quests in this ward.
var _quest_tracker := HeroQuestTracker.new()

@onready var name_label: Label = $NameLabel
@onready var bench_label: Label = $BenchLabel
@onready var combo_label: Label = $ComboLabel
@onready var help_label: Label = $HelpLabel
@onready var toast_label: Label = $ToastLabel
var _bench_shown := true


func _ready() -> void:
	_hero = get_node_or_null(hero_path) as HeroController
	if _hero:
		_hero.hit_landed.connect(_on_hit_landed)
		_hero.parried.connect(func() -> void: show_banner("parry"))
		_hero.aegis_broken.connect(func() -> void: show_banner("guard_break"))
		_hero.ember_changed.connect(_on_ember_changed)
		_hero.died.connect(func() -> void: show_banner("mission_failed", 2.2))
		_hero.hero_applied.connect(func(_h: HeroData) -> void: _refresh())
		_super_was_ready = _hero.ember >= HeroController.EMBER_MAX
	Party.lead_changed.connect(func(_h: HeroData) -> void: _refresh())
	Party.pair_changed.connect(_refresh)
	Party.hp_changed.connect(_on_hp_changed)
	Party.item_received.connect(_on_item_received)
	Party.leveled_up.connect(_on_leveled_up)
	Party.consumables_changed.connect(queue_redraw)
	Party.supply_found.connect(func(c: ConsumableData) -> void: _toast("%s.  %s" % [c.display_name, c.effect_line()], c.icon_color.lightened(0.3), 2.5))
	Party.supply_full.connect(func(c: ConsumableData) -> void: _toast("You can't carry any more %ss" % c.display_name, Color(1, 0.75, 0.5), 2.0))
	Party.material_found.connect(func(m: MaterialData, n: int) -> void: _toast("%s.  Crafting material" % (m.display_name + (" x%d" % n if n > 1 else "")), m.icon_color.lightened(0.3), 2.0))
	Party.hero_fell.connect(_on_hero_fell)
	Party.hero_joined.connect(func(_h: HeroData) -> void: _refresh())
	Party.equipment_changed.connect(queue_redraw)
	Party.leveled_up.connect(func(_id: StringName, _l: int) -> void: _refresh())
	add_child(_minimap)
	add_child(_quest_tracker)
	combo_label.visible = false
	toast_label.visible = false
	help_label.visible = false
	_refresh()


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.45)
	var keyboard := event is InputEventKey or event is InputEventMouseButton
	if (pad and not _using_pad) or (keyboard and _using_pad):
		_using_pad = pad
		queue_redraw()


func _process(delta: float) -> void:
	if _bench_shown != _can_switch():  # a duel starts or ends
		_refresh()
	_banner_timer = maxf(_banner_timer - delta, 0.0)
	if _banner_timer <= 0.0:
		_banner_name = ""
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
			_combo_move = ""
			combo_label.visible = false
	if _toast_timer > 0.0:
		_toast_timer -= delta
		toast_label.visible = _toast_timer > 0.0
	queue_redraw()


func show_banner(key: String, seconds := 1.6) -> void:
	var path := BANNER_DIR + key + ".png"
	if _piece(path):
		_banner_name = key
		_banner_timer = seconds
		queue_redraw()


## How far down the combo counter starts.
func _combo_top() -> float:
	return Minimap.SIZE.y + 10.0 if _minimap.visible else 0.0


func _combo_plate_at() -> Vector2:
	return Vector2(size.x - 104.0, 6.0 + _combo_top())


func _on_ember_changed(value: float) -> void:
	var ready := value >= HeroController.EMBER_MAX
	if ready and not _super_was_ready:
		show_banner("super_ready", 2.0)
	elif not ready and _banner_name == "super_ready":
		_banner_timer = 0.0  # spent: out of the way of the blow
	_super_was_ready = ready
	queue_redraw()


func _on_hero_fell(fallen: HeroData, next: HeroData) -> void:
	_toast("%s is down.  %s steps in!" % [fallen.display_name, next.display_name], Color(1, 0.55, 0.5), 3.0)
	show_banner("hero_down", 2.0)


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
		show_banner("level_up")
		toast_label.text = "%s reached level %d" % [hero.display_name, level]
		toast_label.add_theme_color_override(&"font_color", Color(1, 0.9, 0.5))
		toast_label.visible = true
		_toast_timer = 2.5


func _on_hp_changed(hero_id: StringName, hp: int, maximum: int) -> void:
	if Party.lead == null or hero_id != Party.lead.id:
		queue_redraw()
		return
	var ratio := hp / float(maxi(maximum, 1))
	if ratio <= 0.22 and not _low_hp_warned:
		show_banner("warning", 1.8)
		_low_hp_warned = true
	elif ratio >= 0.32:
		_low_hp_warned = false
	queue_redraw()


func _on_item_received(item: EquipmentData) -> void:
	toast_label.text = "Found %s.  Press %s to put it on" % [item.display_name, "Start" if _using_pad else "Esc"]
	toast_label.add_theme_color_override(&"font_color", item.icon_color.lightened(0.3))
	toast_label.visible = true
	_toast_timer = 3.5


func _refresh() -> void:
	_bench_shown = _can_switch()
	var lead := Party.lead
	if lead == null:
		return
	var art := _piece(UI_DIR + "hud_plate.png") != null
	name_label.position = Vector2(58, 7) if art else Vector2(8, 6)
	name_label.add_theme_font_size_override(&"font_size", 8 if art else 16)
	name_label.add_theme_constant_override(&"outline_size", 1 if art else 2)
	bench_label.position = Vector2(29, 117) if art else Vector2(8, 33)
	name_label.text = lead.display_name
	name_label.add_theme_color_override(&"font_color", lead.accent)
	var bench: PackedStringArray = []
	for h in Party.available():
		if h != lead and _can_switch():
			bench.append(h.display_name)
	bench_label.text = ("TAB  switch to " + ", ".join(bench)) if not bench.is_empty() else ""


## False where the hero can't swap out (the hub), so the bench isn't shown.
func _can_switch() -> bool:
	return _hero == null or _hero.can_switch


func _on_hit_landed(_target: Node, hit: HitInfo) -> void:
	_combo += 1
	_combo_timer = 1.2
	if hit.move_name != "":
		_combo_move = hit.move_name
	combo_label.visible = _combo >= 2
	combo_label.text = "%d HITS" % _combo
	var font := combo_label.get_theme_font(&"font")
	var font_size := UiKit.fit_size(font, combo_label.text, COMBO_WINDOW.size.x, COMBO_SIZE)
	combo_label.add_theme_font_size_override(&"font_size", font_size)
	var words := font.get_string_size(combo_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	combo_label.position = (_combo_plate_at() + COMBO_WINDOW.get_center() - words * 0.5).round()


var _tex_cache := {}


## A HUD piece from the UI sheets, or null if that art is not in the project yet.
func _piece(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex_cache[path]


func _draw() -> void:
	# Keep the control legend readable over both bright signs and dark rooftops.
	draw_rect(Rect2(0, size.y - 22.0, size.x, 22.0), Color(0.025, 0.02, 0.055, 0.86))
	draw_rect(Rect2(0, size.y - 22.0, size.x, 1.0), Color(0.95, 0.54, 0.24, 0.72))
	_draw_control_legend()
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
		# Faces are painted three times this size so they stay sharp in a big window.
		draw_texture_rect(face, Rect2(PLATE_POS + PORTRAIT.position, PORTRAIT.size).grow(-1.0), false)
	# Health: the grey fill strip, tinted in the hero's colour and cropped to the amount left.
	_draw_fill(_piece(UI_DIR + "hp_fill.png"), HP_TROUGH, hp_frac, lead.accent)
	# XP toward the next level (a thin gold line).
	var level := Party.get_level(lead.id)
	var xp_frac := 1.0 if level >= Party.LEVEL_CAP else Party.get_xp(lead.id) / float(Party.xp_to_next(level))
	var xp := Rect2(PLATE_POS + XP_TROUGH.position, XP_TROUGH.size)
	var xp_frame := _piece(UI_DIR + "xp_bar.png")
	if xp_frame:
		draw_texture_rect(xp_frame, xp, false)
		# The authored bar has a gold 1px fill. Mask its unused section only.
		var fill_end := xp.position.x + 3.0 + (xp.size.x - 6.0) * xp_frac
		draw_rect(Rect2(fill_end, xp.position.y + 3.0, maxf(xp.end.x - 3.0 - fill_end, 0.0), 2.0), Color(0.035, 0.04, 0.07))
	else:
		draw_rect(Rect2(xp.position, Vector2(xp.size.x * xp_frac, xp.size.y)), Color(1, 0.85, 0.4))
	var level_badge := _piece(UI_DIR + "level_badge.png")
	if level_badge:
		draw_texture(level_badge, PLATE_POS + Vector2(145, 5))
		draw_string(ThemeDB.fallback_font, PLATE_POS + Vector2(145, 12), str(level), HORIZONTAL_ALIGNMENT_CENTER, level_badge.get_width(), 6, Color(0.85, 0.88, 0.94))
	# Ember meter: the full strip pulses when the super is ready.
	if has_ember:
		var full := ember_frac >= 1.0
		var strip := _piece(UI_DIR + ("ember_full.png" if full else "ember_fill.png"))
		var tint := Color.WHITE
		if full:
			tint = Color.WHITE.lerp(Color(1, 0.95, 0.7), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
		_draw_fill(strip, EMBER_TROUGH, ember_frac, tint)
	_draw_quick_item()
	if _can_switch():
		_draw_bench()
	if _combo >= 2:
		var combo_plate := _piece(UI_DIR + "combo_plate.png")
		if combo_plate:
			draw_texture(combo_plate, _combo_plate_at())
	if _combo_move != "":
		var move_font := get_theme_default_font()
		var move_pos := Vector2(size.x - 148.0, _combo_top() + 34.0)
		draw_string_outline(move_font, move_pos, _combo_move, HORIZONTAL_ALIGNMENT_RIGHT, 140.0, 7, 2, Color(0.03, 0.02, 0.06))
		draw_string(move_font, move_pos, _combo_move, HORIZONTAL_ALIGNMENT_RIGHT, 140.0, 7, lead.accent.lightened(0.25))
	if toast_label.visible:
		var ribbon := _piece(UI_DIR + "toast_ribbon.png")
		if ribbon:
			var tw := toast_label.get_theme_default_font().get_string_size(toast_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 36.0
			var rw := clampf(tw, float(ribbon.get_width()), size.x - 40.0)
			var r := Rect2((size.x - rw) * 0.5, 54.0, rw, float(ribbon.get_height()))
			if not UiKit.nine(self, "ui_hud", "toast_ribbon", r, 16):
				draw_texture(ribbon, Vector2((size.x - ribbon.get_width()) * 0.5, 54))
	if _banner_name != "":
		_draw_banner()


func _draw_bench() -> void:
	var x := 5.0
	for h in Party.roster:
		if h == Party.lead or not Party.in_pair(h.id):
			continue
		var down := Party.get_hp(h.id) <= 0
		var frame := _piece(UI_DIR + ("bench_frame_down.png" if down else "bench_frame.png"))
		if frame:
			draw_texture(frame, Vector2(x, 116))
		var portrait := _piece(FACE_DIR + "%s_%s_bench.png" % [h.id, "down" if down else "normal"])
		if portrait:
			draw_texture_rect(portrait, Rect2(x + 3, 118, 13, 14), false, Color(1, 1, 1, 0.5 if down else 1.0))
		x += 21.0


func _draw_banner() -> void:
	var texture := _piece(BANNER_DIR + _banner_name + ".png")
	if texture == null:
		return
	var alpha := clampf(minf(_banner_timer, 0.3) / 0.3, 0.0, 1.0)
	var pos := Vector2((size.x - texture.get_width()) * 0.5, 82)
	draw_texture(texture, pos, Color(1, 1, 1, alpha))


func _draw_control_legend() -> void:
	var items: Array[Dictionary] = []
	for entry: Array in LEGEND:
		var looks: Array = [ButtonMap.glyph(entry[0], _using_pad)]
		if entry[0] == &"move_left":
			looks = _move_glyphs()
		items.append({"glyphs": looks, "text": entry[1]})
	# While the tutorial runs, controls appear here as they come up.
	var guide := get_tree().get_first_node_in_group(LessonGuide.GROUP) as LessonGuide
	if guide:
		items = items.filter(func(item: Dictionary) -> bool: return guide.shows_control(item.text))
	var font := ThemeDB.fallback_font
	var total := 0.0
	for item in items:
		for look: Array in item.glyphs:
			total += _legend_glyph_width(look) + 3.0
		total += font.get_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 7.0
	# Keys with long names can make the row too wide: then all of it shrinks.
	var fit := minf((size.x - 8.0) / maxf(total, 1.0), 1.0)
	draw_set_transform(Vector2(maxf((size.x - total * fit) * 0.5, 4.0), size.y - 4.0 - 13.0 * fit), 0.0, Vector2(fit, fit))
	var x := 0.0
	for item in items:
		for look: Array in item.glyphs:
			var glyph := _piece(GLYPH_DIR + look[0] + ".png")
			var w := _legend_glyph_width(look)
			if glyph:
				draw_texture_rect(glyph, Rect2(x, 0, w, 13), false)
			if look[1] != "":
				draw_string(font, Vector2(x, 9), look[1], HORIZONTAL_ALIGNMENT_CENTER, w, 6, Color(0.85, 0.9, 0.95))
			x += w + 3.0
		draw_string(font, Vector2(x, 10), item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.72, 0.72, 0.82))
		x += font.get_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 7.0
	draw_set_transform(Vector2.ZERO)


func _legend_glyph_width(look: Array) -> float:
	var glyph := _piece(GLYPH_DIR + look[0] + ".png")
	return 13.0 * glyph.get_width() / maxf(float(glyph.get_height()), 1.0) if glyph else 0.0


## Left and right: one stick, one keycap with two letters, or two keycaps.
func _move_glyphs() -> Array:
	if _using_pad:
		return [["pad_lstick_h", ""]]
	var left := ButtonMap.glyph(&"move_left", false)
	var right := ButtonMap.glyph(&"move_right", false)
	if left[1].length() == 1 and right[1].length() == 1:
		return [["key_blank", left[1] + "/" + right[1]]]
	return [left, right]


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
			_draw_text(origin + Vector2(31, 20), "%s use  %s next" % [ButtonMap.word(&"use_item", _using_pad), ButtonMap.word(&"cycle_item", _using_pad)], Color(0.6, 0.58, 0.7))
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
		_draw_text(origin + Vector2(13, 8), "%s x%d   %s use  %s next" % [cons.display_name, n, ButtonMap.word(&"use_item", _using_pad), ButtonMap.word(&"cycle_item", _using_pad)], c2.lightened(0.3))
	_draw_text(origin + Vector2(0, 19), "%d cr" % Party.credits, Color(0.8, 0.8, 0.6))
