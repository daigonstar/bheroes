class_name WeaponBench
extends Control
## The bunker's Weapon Upgrade Bench menu: displays the selected hero's weapon
## (Katana, Iaido Blade, Ninjato, or Volt's Valkyrie Arms) with interactive
## callouts for all five parts:
##   - Craftable: Hilt/Cuff, Blade/Emitter, Core/Power Core (credits + salvage)
##   - Findable only (non-craftable): Charm, Guard/Vambrace (Story & Fractures)

signal closed

const FRAME := Rect2(26, 20, 588, 320)
const STAGE := Rect2(40, 62, 326, 232)
const INSPECTOR := Rect2(376, 62, 224, 232)

const AMBER := Color(1.0, 0.78, 0.45)
const CYAN := Color(0.38, 0.92, 1.0)
const PAPER := Color(0.93, 0.9, 0.98)
const DIM := Color(0.6, 0.56, 0.7)
const GOOD := Color(0.48, 0.95, 0.65)
const WARN := Color(1.0, 0.45, 0.42)
const FRACTURE := Color(0.78, 0.56, 1.0)
const BG_DARK := Color(0.045, 0.038, 0.08, 0.96)
const STAGE_BG := Color(0.035, 0.032, 0.068, 1.0)

var is_open := false
var hero_index := 0
var part_index := 0
var picker_index := 0

var _picking := false
var _notice := ""
var _wait := 0.0
var _pulse := 0.0
var _flash := 0.0
var _tex_cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(initial_hero: StringName = &"") -> void:
	is_open = true
	visible = true
	_picking = false
	_notice = ""
	_wait = 0.15
	_flash = 0.0
	part_index = 0
	picker_index = 0
	var heroes := _heroes()
	hero_index = 0
	if initial_hero != &"":
		var idx := heroes.find(initial_hero)
		if idx >= 0:
			hero_index = idx
	get_tree().paused = true
	Sfx.play(&"menu_open")
	queue_redraw()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_picking = false
	Sfx.play(&"menu_close")
	await get_tree().create_timer(0.1).timeout
	if not is_open:
		get_tree().paused = false
		closed.emit()


func current_hero_id() -> StringName:
	var heroes := _heroes()
	if heroes.is_empty():
		return &"renji"
	hero_index = clampi(hero_index, 0, heroes.size() - 1)
	return heroes[hero_index]


func current_slot() -> StringName:
	part_index = clampi(part_index, 0, WeaponUpgrades.SLOTS.size() - 1)
	return WeaponUpgrades.SLOTS[part_index]


func switch_hero(step: int) -> void:
	var heroes := _heroes()
	if heroes.size() <= 1:
		return
	hero_index = posmod(hero_index + step, heroes.size())
	_picking = false
	picker_index = 0
	_notice = ""
	Sfx.play(&"ui_move")
	queue_redraw()


func _heroes() -> Array[StringName]:
	var out: Array[StringName] = []
	for h: HeroData in Party.roster:
		if Party.unlocked.has(h.id):
			out.append(h.id)
	return out


func _process(delta: float) -> void:
	if not is_open:
		return
	_pulse += delta
	_flash = maxf(_flash - delta * 2.8, 0.0)
	queue_redraw()
	_wait -= delta
	if _wait > 0.0:
		return
	if Input.is_action_just_pressed(&"ui_cancel"):
		if _picking:
			_picking = false
			_notice = ""
			Sfx.play(&"ui_back")
		else:
			close()
	elif Input.is_action_just_pressed(&"ui_accept"):
		accept()
	elif not _picking and (Input.is_action_just_pressed(&"ui_right") or Input.is_action_just_pressed(&"menu_tab_next")):
		switch_hero(1)
	elif not _picking and (Input.is_action_just_pressed(&"ui_left") or Input.is_action_just_pressed(&"menu_tab_prev")):
		switch_hero(-1)
	elif Input.is_action_just_pressed(&"ui_down"):
		_move(1)
	elif Input.is_action_just_pressed(&"ui_up"):
		_move(-1)


func _move(step: int) -> void:
	_notice = ""
	if _picking:
		var opts := _picker_rows()
		if not opts.is_empty():
			picker_index = posmod(picker_index + step, opts.size())
			Sfx.play(&"ui_move")
	else:
		part_index = posmod(part_index + step, WeaponUpgrades.SLOTS.size())
		Sfx.play(&"ui_move")


func accept() -> void:
	var hid := current_hero_id()
	var slot := current_slot()
	if _picking:
		var opts := _picker_rows()
		if opts.is_empty():
			_picking = false
			return
		var row: Dictionary = opts[clampi(picker_index, 0, opts.size() - 1)]
		var part_id: StringName = row.get("id", &"")
		if Party.equip_weapon_part(hid, slot, part_id):
			Sfx.play(&"pickup")
			_flash = 1.0
			if part_id == &"":
				_notice = "Cleared %s." % WeaponUpgrades.part_label(hid, slot)
			else:
				var p := Party.get_weapon_part(part_id)
				_notice = "Fitted %s." % p.name_for(hid)
		_picking = false
		return

	if WeaponUpgrades.is_craftable(slot):
		var tier := Party.weapon_part_tier(hid, slot)
		if tier >= WeaponUpgrades.MAX_TIER:
			Sfx.play(&"ui_back")
			_notice = "%s is already at max tier." % WeaponUpgrades.part_label(hid, slot)
			return
		if Party.upgrade_weapon_part(hid, slot):
			Sfx.play(&"pickup")
			_flash = 1.0
			_notice = "%s upgraded to Lv %d!" % [WeaponUpgrades.part_label(hid, slot), tier + 1]
		else:
			Sfx.play(&"ui_back")
			_notice = _shortage_reason(slot, tier + 1)
	else:
		var options := Party.weapon_part_options(slot)
		var fitted := Party.equipped_weapon_part(hid, slot)
		if options.is_empty() and fitted == null:
			Sfx.play(&"ui_back")
			_notice = "None found yet — search wards & Time Fractures."
			return
		_picking = true
		picker_index = 0
		Sfx.play(&"ui_accept")


func _shortage_reason(slot: StringName, next_tier: int) -> String:
	var cost := WeaponUpgrades.cost_for(slot, next_tier)
	var cr := int(cost.get("credits", 0))
	if Party.credits < cr:
		return "Need %d cr (have %d)." % [cr, Party.credits]
	var mats: Dictionary = cost.get("materials", {})
	for mat_id: StringName in mats:
		var need := int(mats[mat_id])
		var have := Party.material_count(mat_id)
		if have < need:
			var m := Party.get_material(mat_id)
			var mname := m.display_name if m else String(mat_id)
			return "Need %d %s (have %d)." % [need, mname, have]
	return "Cannot upgrade right now."


func _picker_rows() -> Array[Dictionary]:
	var hid := current_hero_id()
	var slot := current_slot()
	var out: Array[Dictionary] = []
	var fitted := Party.equipped_weapon_part(hid, slot)
	for p: WeaponPartData in Party.weapon_part_options(slot):
		var wearer := Party.weapon_part_wearer(p.id)
		var tag := "FITTED" if (fitted and fitted.id == p.id) else (wearer.display_name.to_upper() if wearer else p.rarity_label())
		out.append({"id": p.id, "part": p, "label": p.name_for(hid), "tag": tag})
	if fitted != null:
		out.append({"id": &"", "part": null, "label": "Remove %s" % WeaponUpgrades.part_label(hid, slot), "tag": "CLEAR"})
	return out


# ------------------------------------------------------------------ drawing

func _say(at: Vector2, text: String, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, font_size := 8) -> void:
	draw_string(get_theme_default_font(), at, text, align, width, font_size, c)


func _draw() -> void:
	if not is_open:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.012, 0.035, 0.65))
	if not UiKit.nine(self, "ui_menu", "menu_frame", FRAME.grow(8), 16):
		draw_rect(FRAME, BG_DARK)
		draw_rect(FRAME, Color(0.4, 0.32, 0.38), false, 1.0)
		draw_rect(Rect2(FRAME.position, Vector2(FRAME.size.x, 2)), AMBER)

	var hid := current_hero_id()
	var hero := Party.get_hero(hid)
	var accent := hero.accent if hero else AMBER

	# Header: title, hero tabs, wallet.
	_say(FRAME.position + Vector2(14, 22), "WEAPON BENCH", AMBER, HORIZONTAL_ALIGNMENT_LEFT, 160, 12)
	var heroes := _heroes()
	var tab_x := FRAME.position.x + 154.0
	for i in heroes.size():
		var h := Party.get_hero(heroes[i])
		var hname := h.display_name.to_upper() if h else String(heroes[i]).to_upper()
		var tr := Rect2(tab_x + i * 74.0, FRAME.position.y + 8.0, 68.0, 18.0)
		var on := i == hero_index
		draw_rect(tr, Color(h.accent if h else AMBER, 0.28 if on else 0.06))
		draw_rect(tr, (h.accent if h else AMBER) if on else DIM, false, 1.0)
		_say(tr.position + Vector2(0, 12), hname, Color.WHITE if on else DIM, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x)

	var wallet := Rect2(FRAME.end.x - 116.0, FRAME.position.y + 6.0, 104.0, 22.0)
	if UiKit.fill(self, "ui_shop_save", "wallet_plate", wallet):
		UiKit.at(self, "ui_hud", "credit_icon", wallet.position + Vector2(8, 5))
		_say(wallet.position + Vector2(0, 15), "%d cr" % Party.credits, AMBER, HORIZONTAL_ALIGNMENT_RIGHT, wallet.size.x - 10)
	else:
		draw_rect(wallet, Color(0.08, 0.06, 0.12))
		draw_rect(wallet, AMBER, false, 1.0)
		_say(wallet.position + Vector2(0, 14), "%d cr" % Party.credits, AMBER, HORIZONTAL_ALIGNMENT_RIGHT, wallet.size.x - 8)

	_draw_weapon_stage(hid, accent)
	if _picking:
		_draw_part_picker(hid, accent)
	else:
		_draw_inspector(hid, accent)

	# Footer: notice and controls.
	var foot := FRAME.position + Vector2(14, FRAME.size.y - 10)
	var yes := "A" if GameFeel.using_pad else "ENTER"
	var no := "B" if GameFeel.using_pad else "ESC"
	var hint := "UP/DOWN select  %s fit  %s back" % [yes, no] if _picking else "UP/DOWN part  LEFT/RIGHT hero  %s upgrade/fit  %s leave" % [yes, no]
	var hint_w := get_theme_default_font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	_say(foot, _notice, AMBER, HORIZONTAL_ALIGNMENT_LEFT, maxf(FRAME.size.x - 28.0 - hint_w - 8.0, 40.0))
	_say(foot, hint, DIM, HORIZONTAL_ALIGNMENT_RIGHT, FRAME.size.x - 28.0)


func _draw_weapon_stage(hid: StringName, accent: Color) -> void:
	draw_rect(STAGE, STAGE_BG)
	# Subtle blueprint grid.
	var grid_col := Color(accent.r, accent.g, accent.b, 0.07)
	var gx := STAGE.position.x + 16.0
	while gx < STAGE.end.x:
		draw_line(Vector2(gx, STAGE.position.y), Vector2(gx, STAGE.end.y), grid_col, 1.0)
		gx += 16.0
	var gy := STAGE.position.y + 16.0
	while gy < STAGE.end.y:
		draw_line(Vector2(STAGE.position.x, gy), Vector2(STAGE.end.x, gy), grid_col, 1.0)
		gy += 16.0
	draw_rect(STAGE, Color(accent, 0.45), false, 1.0)

	var weapon := Party.equipped(hid, &"weapon")
	var wname := weapon.display_name if weapon else WeaponUpgrades.weapon_type_label(hid)
	_say(STAGE.position + Vector2(10, 16), "%s  ·  %s" % [wname, WeaponUpgrades.weapon_type_label(hid)], PAPER, HORIZONTAL_ALIGNMENT_LEFT, STAGE.size.x - 20)

	var blade_col := accent
	if weapon and weapon.blade_tint.a > 0.0:
		blade_col = weapon.blade_tint
	elif weapon and weapon.element_color.a > 0.0:
		blade_col = weapon.element_color

	var sel := current_slot()
	var anchors: Dictionary
	var weapon_tex := _load_ui_tex("res://assets/ui/ui_weapon_bench/weapon_%s.png" % String(hid))
	if weapon_tex:
		anchors = _draw_painted_weapon(hid, weapon_tex, sel)
	elif WeaponUpgrades.is_arm_weapon(hid):
		anchors = _draw_volt_arm(hid, blade_col, sel)
	else:
		anchors = _draw_blade_weapon(hid, blade_col, sel)

	# Draw callout markers & labels for all 5 parts.
	var pulse_r := 3.5 + sin(_pulse * 5.0) * 1.0
	for i in WeaponUpgrades.SLOTS.size():
		var slot: StringName = WeaponUpgrades.SLOTS[i]
		var info: Dictionary = anchors[slot]
		var pt: Vector2 = info["pt"]
		var lbl_at: Vector2 = info["label"]
		var on := slot == sel
		var col := (CYAN if WeaponUpgrades.is_arm_weapon(hid) else AMBER) if on else Color(0.65, 0.65, 0.78, 0.65)
		draw_line(pt, lbl_at, col, 1.5 if on else 1.0)
		var r := pulse_r if on else 2.5
		draw_colored_polygon(PackedVector2Array([
			pt + Vector2(0, -r), pt + Vector2(r, 0), pt + Vector2(0, r), pt + Vector2(-r, 0)
		]), col)
		var label := WeaponUpgrades.part_label(hid, slot).to_upper()
		var tw := get_theme_default_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 8.0
		var box := Rect2(lbl_at.x - tw * 0.5, lbl_at.y - 7.0, tw, 13.0)
		draw_rect(box, Color(0.05, 0.04, 0.09, 0.94))
		draw_rect(box, col, false, 1.0)
		_say(box.position + Vector2(0, 10), label, Color.WHITE if on else DIM, HORIZONTAL_ALIGNMENT_CENTER, box.size.x)

	if _flash > 0.0:
		draw_rect(STAGE, Color(1.0, 0.92, 0.72, _flash * 0.22))

	# Salvage strip along the bottom of the stage.
	var strip := Rect2(STAGE.position.x + 6, STAGE.end.y - 22, STAGE.size.x - 12, 18)
	draw_rect(strip, Color(0.02, 0.02, 0.05, 0.85))
	var mat_ids: Array[StringName] = [&"aegis_glass", &"loom_filament", &"ash_veil_steel", &"boss_core"]
	var short_names := {&"aegis_glass": "Glass", &"loom_filament": "Loom", &"ash_veil_steel": "Steel", &"boss_core": "Core"}
	var col_w := strip.size.x / float(mat_ids.size())
	for i in mat_ids.size():
		var mid := mat_ids[i]
		var m := Party.get_material(mid)
		var mc := m.icon_color if m else PAPER
		var mx := strip.position.x + i * col_w + 4.0
		draw_rect(Rect2(mx, strip.position.y + 6, 5, 5), mc)
		_say(Vector2(mx + 8, strip.position.y + 12), "%s:%d" % [short_names[mid], Party.material_count(mid)], PAPER)


func _load_ui_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_tex_cache[path] = tex
	return tex


func _draw_painted_weapon(hid: StringName, tex: Texture2D, _sel: StringName) -> Dictionary:
	var c := STAGE.get_center() + Vector2(0, 4)
	var max_w := STAGE.size.x - 36.0
	var max_h := 112.0
	var scale := minf(1.0, minf(max_w / maxf(float(tex.get_width()), 1.0), max_h / maxf(float(tex.get_height()), 1.0)))
	var draw_size := Vector2(tex.get_width(), tex.get_height()) * scale
	var rect := Rect2(c - draw_size * 0.5, draw_size)
	draw_texture_rect(tex, rect, false)
	if WeaponUpgrades.is_arm_weapon(hid):
		return {
			&"charm": {"pt": rect.position + draw_size * Vector2(0.16, 0.88), "label": Vector2(STAGE.position.x + 56, STAGE.end.y - 44)},
			&"hilt": {"pt": rect.position + draw_size * Vector2(0.15, 0.32), "label": Vector2(STAGE.position.x + 70, STAGE.position.y + 42)},
			&"guard": {"pt": rect.position + draw_size * Vector2(0.45, 0.16), "label": Vector2(STAGE.position.x + 178, STAGE.position.y + 42)},
			&"core": {"pt": rect.position + draw_size * Vector2(0.36, 0.52), "label": Vector2(STAGE.position.x + 168, STAGE.end.y - 44)},
			&"blade": {"pt": rect.position + draw_size * Vector2(0.95, 0.54), "label": Vector2(STAGE.end.x - 56, STAGE.end.y - 44)},
		}
	var core_x := 0.42 if hid == &"kuro" else 0.38
	var charm_y := 0.55 if hid == &"kuro" else 0.78
	return {
		&"charm": {"pt": rect.position + draw_size * Vector2(0.03, charm_y), "label": Vector2(STAGE.position.x + 56, STAGE.end.y - 44)},
		&"hilt": {"pt": rect.position + draw_size * Vector2(0.18, 0.34), "label": Vector2(STAGE.position.x + 76, STAGE.position.y + 42)},
		&"guard": {"pt": rect.position + draw_size * Vector2(0.31, 0.72), "label": Vector2(STAGE.position.x + 148, STAGE.end.y - 44)},
		&"core": {"pt": rect.position + draw_size * Vector2(core_x, 0.46), "label": Vector2(STAGE.position.x + 188, STAGE.position.y + 42)},
		&"blade": {"pt": rect.position + draw_size * Vector2(0.74, 0.54), "label": Vector2(STAGE.end.x - 62, STAGE.end.y - 44)},
	}


func _draw_blade_weapon(hid: StringName, blade_col: Color, sel: StringName) -> Dictionary:
	var c := STAGE.get_center() + Vector2(0, 4)
	var hilt_tier := Party.weapon_part_tier(hid, &"hilt")
	var blade_tier := Party.weapon_part_tier(hid, &"blade")
	var core_tier := Party.weapon_part_tier(hid, &"core")
	var charm := Party.equipped_weapon_part(hid, &"charm")
	var guard := Party.equipped_weapon_part(hid, &"guard")

	var steel := Color(0.76, 0.8, 0.88)
	var edge := blade_col.lightened(0.08 * blade_tier)
	var wrap := Color(0.28, 0.24, 0.34).lerp(blade_col, 0.12 * hilt_tier)
	var guard_col := guard.icon_color if guard else Color(0.45, 0.45, 0.54)
	var charm_col := charm.icon_color if charm else Color(0.42, 0.4, 0.52)
	var core_col := blade_col.lerp(Color.WHITE, 0.15 + 0.14 * core_tier)

	# Weapon silhouette (left = pommel/charm, middle-left = hilt & guard, right = blade).
	var hilt_x0 := c.x - 118.0
	var hilt_x1 := c.x - 56.0
	var guard_x := hilt_x1 + 3.0
	var blade_x0 := guard_x + 7.0
	var blade_len := 148.0 if hid != &"kuro" else 124.0
	var blade_h := 11.0 if hid != &"sakura" else 8.0
	var curve := -6.0 if hid != &"kuro" else 0.0

	# Charm cord & relic hanging from the pommel.
	var pommel := Vector2(hilt_x0, c.y + 2.0)
	var charm_pt := pommel + Vector2(-14.0, 26.0)
	draw_line(pommel, charm_pt, Color(0.75, 0.68, 0.55), 1.5)
	if charm:
		draw_colored_polygon(PackedVector2Array([
			charm_pt + Vector2(0, -8), charm_pt + Vector2(6, 0),
			charm_pt + Vector2(0, 10), charm_pt + Vector2(-6, 0),
		]), charm_col)
		draw_circle(charm_pt, 2.5, Color.WHITE)
	else:
		draw_arc(charm_pt, 5.0, 0.0, TAU, 10, charm_col, 1.0)

	# Hilt (tsuka) with diamond wrap.
	var hilt_rect := Rect2(hilt_x0, c.y - 5.0, hilt_x1 - hilt_x0, 10.0)
	draw_rect(hilt_rect, wrap)
	draw_rect(hilt_rect, Color.WHITE if sel == &"hilt" else Color(0.12, 0.1, 0.18), false, 1.5 if sel == &"hilt" else 1.0)
	for i in range(5):
		var wx := hilt_x0 + 8.0 + i * 10.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(wx, c.y - 4), Vector2(wx + 4, c.y), Vector2(wx, c.y + 4), Vector2(wx - 4, c.y)
		]), Color(0.14, 0.12, 0.2))
	# Pommel cap.
	draw_rect(Rect2(hilt_x0 - 4, c.y - 6, 5, 12), Color(0.72, 0.64, 0.45))

	# Guard (tsuba).
	var guard_rect := Rect2(guard_x - 3.0, c.y - 18.0, 8.0, 36.0)
	draw_rect(guard_rect, guard_col)
	draw_rect(guard_rect, Color.WHITE if sel == &"guard" else Color(0.12, 0.1, 0.18), false, 1.5 if sel == &"guard" else 1.0)

	# Blade body + glowing cutting edge.
	var tip := Vector2(blade_x0 + blade_len, c.y + curve - 2.0)
	var spine := PackedVector2Array([
		Vector2(blade_x0, c.y - blade_h * 0.5),
		Vector2(blade_x0 + blade_len * 0.72, c.y - blade_h * 0.5 + curve * 0.5),
		tip,
		Vector2(blade_x0 + blade_len * 0.82, c.y + blade_h * 0.5 + curve * 0.65),
		Vector2(blade_x0, c.y + blade_h * 0.5),
	])
	draw_colored_polygon(spine, steel)
	var edge_strip := PackedVector2Array([
		Vector2(blade_x0, c.y + 1.0),
		Vector2(blade_x0 + blade_len * 0.78, c.y + 1.0 + curve * 0.6),
		tip,
		Vector2(blade_x0 + blade_len * 0.82, c.y + blade_h * 0.5 + curve * 0.65),
		Vector2(blade_x0, c.y + blade_h * 0.5),
	])
	draw_colored_polygon(edge_strip, edge)
	if sel == &"blade" or blade_tier > 0:
		draw_line(Vector2(blade_x0, c.y + blade_h * 0.5), tip, edge.lightened(0.35), 2.0 if sel == &"blade" else 1.0)

	# Core conduit inlaid at the habaki / forte.
	var core_pt := Vector2(blade_x0 + 18.0, c.y)
	draw_rect(Rect2(blade_x0, c.y - 6.0, 28.0, 12.0), Color(0.2, 0.22, 0.3))
	draw_colored_polygon(PackedVector2Array([
		core_pt + Vector2(-8, 0), core_pt + Vector2(0, -4.5),
		core_pt + Vector2(10, 0), core_pt + Vector2(0, 4.5),
	]), core_col)
	if sel == &"core":
		draw_circle(core_pt, 6.5, Color(core_col, 0.35))

	return {
		&"charm": {"pt": charm_pt, "label": Vector2(STAGE.position.x + 56, STAGE.end.y - 44)},
		&"hilt": {"pt": Vector2((hilt_x0 + hilt_x1) * 0.5, c.y - 6), "label": Vector2(STAGE.position.x + 76, STAGE.position.y + 42)},
		&"guard": {"pt": Vector2(guard_x + 1, c.y + 18), "label": Vector2(STAGE.position.x + 148, STAGE.end.y - 44)},
		&"core": {"pt": core_pt + Vector2(0, -5), "label": Vector2(STAGE.position.x + 188, STAGE.position.y + 42)},
		&"blade": {"pt": Vector2(blade_x0 + blade_len * 0.6, c.y + curve * 0.4 + 4), "label": Vector2(STAGE.end.x - 62, STAGE.end.y - 44)},
	}


func _draw_volt_arm(hid: StringName, emitter_col: Color, sel: StringName) -> Dictionary:
	var c := STAGE.get_center() + Vector2(4, 4)
	var cuff_tier := Party.weapon_part_tier(hid, &"hilt")
	var emit_tier := Party.weapon_part_tier(hid, &"blade")
	var core_tier := Party.weapon_part_tier(hid, &"core")
	var charm := Party.equipped_weapon_part(hid, &"charm")
	var guard := Party.equipped_weapon_part(hid, &"guard")

	var chassis := Color(0.24, 0.28, 0.38)
	var cuff_col := Color(0.32, 0.38, 0.52).lerp(emitter_col, 0.14 * cuff_tier)
	var vamb_col := guard.icon_color if guard else Color(0.46, 0.56, 0.72)
	var glow := emitter_col.lightened(0.1 * emit_tier)
	var core_col := emitter_col.lerp(Color.WHITE, 0.18 + 0.14 * core_tier)
	var charm_col := charm.icon_color if charm else Color(0.42, 0.48, 0.58)

	# Cuff (rear forearm mount).
	var cuff_rect := Rect2(c.x - 114, c.y - 20, 42, 40)
	draw_rect(cuff_rect, cuff_col)
	draw_rect(cuff_rect, Color.WHITE if sel == &"hilt" else Color(0.1, 0.12, 0.2), false, 1.5 if sel == &"hilt" else 1.0)
	for sy in [-10.0, 0.0, 10.0]:
		draw_line(Vector2(c.x - 108, c.y + sy), Vector2(c.x - 78, c.y + sy), Color(0.12, 0.14, 0.22), 2.0)

	# Charm clipped to cuff lug.
	var lug := Vector2(c.x - 96, c.y + 20)
	var charm_pt := lug + Vector2(-10, 22)
	draw_line(lug, charm_pt, Color(0.6, 0.78, 0.88), 1.5)
	if charm:
		draw_colored_polygon(PackedVector2Array([
			charm_pt + Vector2(0, -7), charm_pt + Vector2(6, 0),
			charm_pt + Vector2(0, 9), charm_pt + Vector2(-6, 0),
		]), charm_col)
	else:
		draw_arc(charm_pt, 5.0, 0.0, TAU, 10, charm_col, 1.0)

	# Main gauntlet forearm housing.
	var body_poly := PackedVector2Array([
		Vector2(c.x - 72, c.y - 24), Vector2(c.x + 42, c.y - 20),
		Vector2(c.x + 56, c.y - 12), Vector2(c.x + 56, c.y + 16),
		Vector2(c.x + 36, c.y + 22), Vector2(c.x - 72, c.y + 22),
	])
	draw_colored_polygon(body_poly, chassis)

	# Vambrace (upper armour shield plating).
	var vamb_poly := PackedVector2Array([
		Vector2(c.x - 66, c.y - 28), Vector2(c.x + 34, c.y - 26),
		Vector2(c.x + 48, c.y - 14), Vector2(c.x - 66, c.y - 12),
	])
	draw_colored_polygon(vamb_poly, vamb_col)
	if sel == &"guard":
		draw_polyline(vamb_poly + PackedVector2Array([vamb_poly[0]]), Color.WHITE, 1.5)

	# Power Core (circular forearm capacitor).
	var core_pt := Vector2(c.x - 16, c.y + 2)
	draw_circle(core_pt, 14.0, Color(0.12, 0.16, 0.24))
	draw_circle(core_pt, 9.5, core_col)
	draw_circle(core_pt, 4.5, Color.WHITE)
	if sel == &"core":
		draw_arc(core_pt, 16.0, 0.0, TAU, 18, Color.WHITE, 1.5)

	# Emitter (knuckle arc rails & plasma prongs).
	var fist := Rect2(c.x + 52, c.y - 18, 40, 36)
	draw_rect(fist, Color(0.32, 0.36, 0.48))
	draw_rect(fist, Color.WHITE if sel == &"blade" else Color(0.12, 0.14, 0.22), false, 1.5 if sel == &"blade" else 1.0)
	for ky in [-12.0, 0.0, 12.0]:
		draw_rect(Rect2(c.x + 92, c.y + ky - 3, 18, 6), glow)
	if emit_tier > 0 or sel == &"blade":
		draw_line(Vector2(c.x + 112, c.y - 12), Vector2(c.x + 116, c.y), glow.lightened(0.3), 1.5)
		draw_line(Vector2(c.x + 116, c.y), Vector2(c.x + 112, c.y + 12), glow.lightened(0.3), 1.5)

	return {
		&"charm": {"pt": charm_pt, "label": Vector2(STAGE.position.x + 56, STAGE.end.y - 44)},
		&"hilt": {"pt": Vector2(c.x - 93, c.y - 20), "label": Vector2(STAGE.position.x + 70, STAGE.position.y + 42)},
		&"guard": {"pt": Vector2(c.x - 10, c.y - 27), "label": Vector2(STAGE.position.x + 178, STAGE.position.y + 42)},
		&"core": {"pt": core_pt + Vector2(0, 13), "label": Vector2(STAGE.position.x + 168, STAGE.end.y - 44)},
		&"blade": {"pt": Vector2(c.x + 100, c.y), "label": Vector2(STAGE.end.x - 56, STAGE.end.y - 44)},
	}


func _draw_inspector(hid: StringName, accent: Color) -> void:
	draw_rect(INSPECTOR, Color(0.04, 0.035, 0.075, 0.92))
	draw_rect(INSPECTOR, Color(0.35, 0.3, 0.42), false, 1.0)

	# 5-row part selector.
	var row_h := 22.0
	for i in WeaponUpgrades.SLOTS.size():
		var slot: StringName = WeaponUpgrades.SLOTS[i]
		var r := Rect2(INSPECTOR.position.x + 6, INSPECTOR.position.y + 6 + i * row_h, INSPECTOR.size.x - 12, row_h - 2)
		var on := i == part_index
		if on:
			draw_rect(r, Color(accent, 0.22))
			draw_rect(r, accent, false, 1.0)
		var label := WeaponUpgrades.part_label(hid, slot)
		var right := ""
		var right_col := AMBER
		if WeaponUpgrades.is_craftable(slot):
			var t := Party.weapon_part_tier(hid, slot)
			right = "MAX" if t >= WeaponUpgrades.MAX_TIER else "Lv %d/%d" % [t, WeaponUpgrades.MAX_TIER]
			right_col = GOOD if t >= WeaponUpgrades.MAX_TIER else AMBER
		else:
			var fitted := Party.equipped_weapon_part(hid, slot)
			if fitted:
				right = fitted.name_for(hid)
				right_col = FRACTURE if fitted.rarity == WeaponPartData.Rarity.RARE else CYAN
			else:
				right = "EMPTY"
				right_col = DIM
		var slot_icon := _load_ui_tex("res://assets/ui/ui_weapon_parts/slot_%s.png" % String(slot))
		var lx := 6.0
		if slot_icon:
			draw_texture_rect(slot_icon, Rect2(r.position + Vector2(4, 2), Vector2(16, 16)), false)
			lx = 24.0
		_say(r.position + Vector2(lx, 13), label, Color.WHITE if on else PAPER)
		_say(r.position + Vector2(0, 13), right, right_col, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6)

	# Detail card for selected slot.
	var slot := current_slot()
	var card := Rect2(INSPECTOR.position.x + 6, INSPECTOR.position.y + 122, INSPECTOR.size.x - 12, INSPECTOR.size.y - 128)
	draw_rect(card, Color(0.025, 0.022, 0.055, 0.95))
	draw_rect(card, Color(0.3, 0.28, 0.4), false, 1.0)
	var font := get_theme_default_font()
	var x := card.position.x + 6.0
	var y := card.position.y + 14.0
	var w := card.size.x - 12.0

	if WeaponUpgrades.is_craftable(slot):
		var t := Party.weapon_part_tier(hid, slot)
		_say(Vector2(x, y), "%s  (CRAFTABLE)" % WeaponUpgrades.part_label(hid, slot).to_upper(), AMBER)
		y += 13.0
		_say(Vector2(x, y), "Now:  %s" % WeaponUpgrades.tier_summary(slot, t), PAPER)
		y += 12.0
		if t < WeaponUpgrades.MAX_TIER:
			_say(Vector2(x, y), "Next: %s" % WeaponUpgrades.tier_summary(slot, t + 1), GOOD)
			y += 14.0
			var cost := WeaponUpgrades.cost_for(slot, t + 1)
			var cr := int(cost.get("credits", 0))
			_say(Vector2(x, y), "Cost: %d cr" % cr, GOOD if Party.credits >= cr else WARN)
			y += 12.0
			var mats: Dictionary = cost.get("materials", {})
			for mat_id: StringName in mats:
				var need := int(mats[mat_id])
				var have := Party.material_count(mat_id)
				var m := Party.get_material(mat_id)
				var mname := m.display_name if m else String(mat_id)
				_say(Vector2(x, y), "  %s %d/%d" % [mname, have, need], GOOD if have >= need else WARN)
				y += 11.0
		else:
			_say(Vector2(x, y), "Fully forged.", GOOD)
	else:
		_say(Vector2(x, y), "%s  (FINDABLE ONLY)" % WeaponUpgrades.part_label(hid, slot).to_upper(), FRACTURE)
		y += 13.0
		var fitted := Party.equipped_weapon_part(hid, slot)
		if fitted:
			var rcol := FRACTURE if fitted.rarity == WeaponPartData.Rarity.RARE else CYAN
			_say(Vector2(x, y), "%s [%s]" % [fitted.name_for(hid), fitted.rarity_label()], rcol)
			y += 12.0
			_say(Vector2(x, y), fitted.stat_line(), GOOD, HORIZONTAL_ALIGNMENT_LEFT, w)
			y += 13.0
			draw_multiline_string(font, Vector2(x, y), fitted.description, HORIZONTAL_ALIGNMENT_LEFT, w, 8, 4, DIM)
		else:
			draw_multiline_string(font, Vector2(x, y), "Cannot be crafted. Find basic ones in story wards and rare ones in Time Fractures.", HORIZONTAL_ALIGNMENT_LEFT, w, 8, 4, DIM)
			y += 44.0
			var count := Party.weapon_part_options(slot).size()
			_say(Vector2(x, y), "Found: %d  (A to fit)" % count if count > 0 else "Found: 0", AMBER if count > 0 else DIM)


func _draw_part_picker(hid: StringName, accent: Color) -> void:
	draw_rect(INSPECTOR, Color(0.04, 0.035, 0.075, 0.96))
	draw_rect(INSPECTOR, FRACTURE, false, 1.0)
	var slot := current_slot()
	_say(INSPECTOR.position + Vector2(8, 16), "FIT %s" % WeaponUpgrades.part_label(hid, slot).to_upper(), FRACTURE)

	var opts := _picker_rows()
	var row_h := 22.0
	var max_rows := 5
	var first := clampi(picker_index - max_rows / 2, 0, maxi(opts.size() - max_rows, 0))
	for i in mini(opts.size(), max_rows):
		var idx := first + i
		var row: Dictionary = opts[idx]
		var r := Rect2(INSPECTOR.position.x + 6, INSPECTOR.position.y + 24 + i * row_h, INSPECTOR.size.x - 12, row_h - 2)
		var on := idx == picker_index
		if on:
			draw_rect(r, Color(accent, 0.24))
			draw_rect(r, accent, false, 1.0)
		var p: WeaponPartData = row["part"]
		var col := (FRACTURE if p.rarity == WeaponPartData.Rarity.RARE else PAPER) if p else WARN
		var x_off := 6.0
		if p:
			var icon := _load_ui_tex("res://assets/ui/ui_weapon_parts/%s.png" % String(p.id))
			if icon:
				draw_texture_rect(icon, Rect2(r.position + Vector2(4, 2), Vector2(16, 16)), false)
				x_off = 24.0
		_say(r.position + Vector2(x_off, 13), row["label"], Color.WHITE if on else col)
		_say(r.position + Vector2(0, 13), row["tag"], AMBER if on else DIM, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6)

	if not opts.is_empty():
		var sel_row: Dictionary = opts[clampi(picker_index, 0, opts.size() - 1)]
		var p: WeaponPartData = sel_row["part"]
		var card := Rect2(INSPECTOR.position.x + 6, INSPECTOR.position.y + 138, INSPECTOR.size.x - 12, INSPECTOR.size.y - 144)
		draw_rect(card, Color(0.025, 0.022, 0.055, 0.95))
		draw_rect(card, Color(0.3, 0.28, 0.4), false, 1.0)
		var font := get_theme_default_font()
		var x := card.position.x + 6.0
		var y := card.position.y + 14.0
		var w := card.size.x - 12.0
		if p:
			_say(Vector2(x, y), "%s  ·  %s" % [p.rarity_label(), p.source], FRACTURE if p.rarity == WeaponPartData.Rarity.RARE else CYAN)
			y += 12.0
			_say(Vector2(x, y), p.stat_line(), GOOD, HORIZONTAL_ALIGNMENT_LEFT, w)
			y += 13.0
			draw_multiline_string(font, Vector2(x, y), p.description, HORIZONTAL_ALIGNMENT_LEFT, w, 8, 4, DIM)
		else:
			draw_multiline_string(font, Vector2(x, y), "Remove the fitted part from this slot.", HORIZONTAL_ALIGNMENT_LEFT, w, 8, 3, DIM)
