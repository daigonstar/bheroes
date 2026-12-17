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
	Party.equipment_changed.connect(queue_redraw)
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


func _on_item_received(item: EquipmentData) -> void:
	toast_label.text = "Found %s.  Equip it from the pause menu (Esc / Start)" % item.display_name
	toast_label.add_theme_color_override(&"font_color", item.icon_color.lightened(0.3))
	toast_label.visible = true
	_toast_timer = 3.5


func _refresh() -> void:
	var lead := Party.lead
	if lead == null:
		return
	name_label.text = lead.display_name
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
