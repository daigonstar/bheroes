class_name WeaponPartData
extends Resource
## A findable, non-craftable weapon component: either a Charm or a Guard
## (Vambrace on Volt's arms). Basic parts are found in story wards; rare,
## build-defining parts are found in Time Fractures.

enum Kind { CHARM, GUARD }
enum Rarity { BASIC, RARE }

@export var id: StringName = &""
@export var display_name := ""
## Optional arm-themed name shown when viewed or fitted on Volt.
@export var volt_name := ""
@export_multiline var description := ""
@export var kind := Kind.CHARM
@export var rarity := Rarity.BASIC
## Hint for where the part is found (e.g. "Cinder-Ward" or "Time Fracture").
@export var source := ""
@export var icon_color := Color(0.95, 0.78, 0.45)

@export_group("Build Modifiers")
@export var attack := 0
@export var defense := 0
@export var speed_mult := 1.0
@export_range(0.0, 1.0) var lifesteal := 0.0
@export_range(-0.5, 1.0) var crit_bonus := 0.0
## Extra seconds added to the parry timing window.
@export_range(0.0, 0.3) var parry_window_bonus := 0.0
## Extra damage multiplier added to Parry Edge after a parry.
@export_range(0.0, 1.0) var parry_edge_bonus := 0.0
## Multiplier on chip damage taken while guarding (0.0 = no chip damage).
@export_range(0.0, 2.0) var guard_chip_mult := 1.0
## Multiplier on Ember meter gained from hits and parries.
@export_range(0.5, 2.5) var ember_gain_mult := 1.0


func name_for(hero_id: StringName) -> String:
	if hero_id == &"volt" and volt_name != "":
		return volt_name
	return display_name


func slot_key() -> StringName:
	return &"charm" if kind == Kind.CHARM else &"guard"


func rarity_label() -> String:
	return "FRACTURE" if rarity == Rarity.RARE else "STORY"


func stat_line() -> String:
	var parts: PackedStringArray = []
	if attack != 0:
		parts.append("ATK %+d" % attack)
	if defense != 0:
		parts.append("DEF %+d" % defense)
	if not is_equal_approx(speed_mult, 1.0):
		parts.append("SPD %+d%%" % roundi((speed_mult - 1.0) * 100.0))
	if not is_equal_approx(crit_bonus, 0.0):
		parts.append("CRIT %+d%%" % roundi(crit_bonus * 100.0))
	if lifesteal > 0.0:
		parts.append("Drain %d%%" % roundi(lifesteal * 100.0))
	if parry_window_bonus > 0.0:
		parts.append("Parry +%dms" % roundi(parry_window_bonus * 1000.0))
	if parry_edge_bonus > 0.0:
		parts.append("Edge +%d%%" % roundi(parry_edge_bonus * 100.0))
	if is_equal_approx(guard_chip_mult, 0.0):
		parts.append("0 Chip")
	elif not is_equal_approx(guard_chip_mult, 1.0):
		parts.append("Chip %+d%%" % roundi((guard_chip_mult - 1.0) * 100.0))
	if not is_equal_approx(ember_gain_mult, 1.0):
		parts.append("Ember %+d%%" % roundi((ember_gain_mult - 1.0) * 100.0))
	return "  ".join(parts)
