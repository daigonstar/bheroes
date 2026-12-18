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
	name_label.text = "%s  Lv %d" % [lead.display_name, Party.get_level(lead.id)]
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


func _draw() -> void:
	var lead := Party.lead
	if lead == null:
		return
	var hp := Party.get_hp(lead.id)
	var max_hp := maxi(Party.max_hp_of(lead.id), 1)
	var bar := Rect2(8, 20, 120, 6)
	draw_rect(bar.grow(1), Color(0.02, 0.02, 0.05))
	draw_rect(bar, Color(0.2, 0.12, 0.18))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / float(max_hp), bar.size.y)), lead.accent)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp / float(max_hp), 2)), lead.accent.lightened(0.4))
	# XP toward the next level.
	var level := Party.get_level(lead.id)
	var xp_frac := 1.0 if level >= Party.LEVEL_CAP else Party.get_xp(lead.id) / float(Party.xp_to_next(level))
	var xp_bar := Rect2(8, 28, 120, 2)
	draw_rect(xp_bar, Color(0.12, 0.1, 0.2))
	draw_rect(Rect2(xp_bar.position, Vector2(xp_bar.size.x * xp_frac, 2)), Color(1, 0.88, 0.45))
	# Ember meter: full means the super is ready (it pulses).
	if _hero and _hero.hero and _hero.hero.super_move != &"":
		var frac := _hero.ember / HeroController.EMBER_MAX
		var ember_bar := Rect2(8, 32, 80, 3)
		draw_rect(ember_bar.grow(1), Color(0.02, 0.02, 0.05))
		var c := Color(1.0, 0.42, 0.12)
		if frac >= 1.0:
			c = c.lerp(Color(1, 0.95, 0.6), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0))
		draw_rect(Rect2(ember_bar.position, Vector2(ember_bar.size.x * frac, ember_bar.size.y)), c)
	_draw_quick_item()


## The quick-use slot under the bars: item colour, name, how many, and credits.
func _draw_quick_item() -> void:
	var font := ThemeDB.fallback_font
	var cons := Party.get_consumable(Party.quick_item)
	var origin := Vector2(8, 46)
	if cons:
		var n := Party.count_of(cons.id)
		var c := cons.icon_color if n > 0 else Color(0.35, 0.35, 0.4)
		draw_rect(Rect2(origin, Vector2(8, 8)).grow(1), Color(0.02, 0.02, 0.05))
		draw_rect(Rect2(origin, Vector2(8, 8)), c)
		draw_string(font, origin + Vector2(13, 8), "%s x%d   E use  C next" % [cons.display_name, n], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c.lightened(0.3))
	draw_string(font, origin + Vector2(0, 19), "%d cr" % Party.credits, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.8, 0.6))
