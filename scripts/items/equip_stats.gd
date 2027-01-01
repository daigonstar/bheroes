class_name EquipStats
extends RefCounted
## The combined effect of everything one hero has equipped.

var attack := 0
var defense := 0
var max_hp := 0
var speed_mult := 1.0
var lifesteal := 0.0
var crit_bonus := 0.0
var parry_window_bonus := 0.0
var parry_edge_bonus := 0.0
var guard_chip_mult := 1.0
var ember_gain_mult := 1.0
var blade_tint := Color(0, 0, 0, 0)
var element_color := Color(0, 0, 0, 0)


func add(item: EquipmentData) -> void:
	if item == null:
		return
	attack += item.attack
	defense += item.defense
	max_hp += item.max_hp
	speed_mult *= item.speed_mult
	lifesteal += item.lifesteal
	if item.blade_tint.a > 0.0:
		blade_tint = item.blade_tint
	if item.element_color.a > 0.0:
		element_color = item.element_color


func add_weapon_part(part: WeaponPartData) -> void:
	if part == null:
		return
	attack += part.attack
	defense += part.defense
	speed_mult *= part.speed_mult
	lifesteal += part.lifesteal
	crit_bonus += part.crit_bonus
	parry_window_bonus += part.parry_window_bonus
	parry_edge_bonus += part.parry_edge_bonus
	guard_chip_mult *= part.guard_chip_mult
	ember_gain_mult *= part.ember_gain_mult
