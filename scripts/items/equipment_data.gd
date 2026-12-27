class_name EquipmentData
extends Resource
## One piece of equipment. Weapons belong to one hero and stay within that
## hero's weapon type, so they reuse the hero's animations. Everything else fits
## anyone, but only one hero can have it on at a time.

enum Slot { WEAPON, BODY, HEAD, ACCESSORY }

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
@export var slot := Slot.WEAPON
## Weapons only: the hero who can wield it.
@export var hero_id: StringName = &""
@export var icon_color := Color(0.8, 0.8, 0.9)

@export_group("Stats")
@export var attack := 0
@export var defense := 0
@export var max_hp := 0
@export var speed_mult := 1.0
@export_group("Weapon")
## Recolours the bright blade and slash glow on the hero's sprite.
@export var blade_tint := Color(0, 0, 0, 0)
## Colour of hit sparks and the element shown in menus.
@export var element: StringName = &""
@export var element_color := Color(0, 0, 0, 0)
@export_group("Effects")
## Fraction of damage dealt returned as HP.
@export_range(0.0, 1.0) var lifesteal := 0.0
@export_group("Shop")
## Credits to buy at Subaru's shop. 0: not sold.
@export var shop_price := 0
## Point in the story when Subaru starts stocking it. Empty: from the start.
@export var shop_after: StringName = &""


func stat_line() -> String:
	var parts: PackedStringArray = []
	if attack != 0:
		parts.append("ATK %+d" % attack)
	if defense != 0:
		parts.append("DEF %+d" % defense)
	if max_hp != 0:
		parts.append("HP %+d" % max_hp)
	if not is_equal_approx(speed_mult, 1.0):
		parts.append("SPD %+d%%" % roundi((speed_mult - 1.0) * 100.0))
	if lifesteal > 0.0:
		parts.append("Drain %d%%" % roundi(lifesteal * 100.0))
	if element != &"":
		parts.append(String(element).capitalize())
	return "  ".join(parts)
