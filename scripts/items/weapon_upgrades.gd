class_name WeaponUpgrades
extends RefCounted
## Rules, labels, costs and stat curves for the bunker's Weapon Upgrade Bench.
## Every hero's weapon has five parts:
##   - Craftable (upgraded with credits + salvage): Hilt, Blade, Core
##   - Findable only (non-craftable build pieces): Charm, Guard
## Volt fights with cybernetic arms (Valkyrie Gauntlet), so her parts use arm
## equivalents (Charm, Cuff, Vambrace, Emitter, Power Core). Weapons never
## grant Max HP.

const SLOTS: Array[StringName] = [&"charm", &"hilt", &"guard", &"blade", &"core"]
const CRAFTABLE_SLOTS: Array[StringName] = [&"hilt", &"blade", &"core"]
const FINDABLE_SLOTS: Array[StringName] = [&"charm", &"guard"]
const MAX_TIER := 4

const BLADE_LABELS := {
	&"charm": "Charm",
	&"hilt": "Hilt",
	&"guard": "Guard",
	&"blade": "Blade",
	&"core": "Core",
}

const ARM_LABELS := {
	&"charm": "Charm",
	&"hilt": "Cuff",
	&"guard": "Vambrace",
	&"blade": "Emitter",
	&"core": "Power Core",
}

const BLADE_ROLES := {
	&"charm": "Findable relic — shapes your build (Story / Fracture)",
	&"hilt": "Craftable grip — boosts movement and swing pace",
	&"guard": "Findable guard — shapes blocking and parries (Story / Fracture)",
	&"blade": "Craftable edge — boosts raw attack power",
	&"core": "Craftable core — boosts critical chance and strike bite",
}

const ARM_ROLES := {
	&"charm": "Findable relic — clipped to the gauntlet (Story / Fracture)",
	&"hilt": "Craftable forearm cuff — boosts movement and strike pace",
	&"guard": "Findable vambrace — shapes blocking and parries (Story / Fracture)",
	&"blade": "Craftable arc emitter — boosts raw attack power",
	&"core": "Craftable capacitor core — boosts critical chance and bite",
}

## Cumulative bonuses per tier (index = tier, 0..MAX_TIER).
const BLADE_ATK := [0, 2, 4, 7, 10]
const HILT_SPD := [1.0, 1.03, 1.06, 1.09, 1.12]
const CORE_CRIT := [0.0, 0.03, 0.06, 0.10, 0.15]
const CORE_ATK := [0, 1, 2, 4, 6]

## Upgrade cost to reach each tier (1..MAX_TIER), per craftable slot.
const COSTS := {
	&"blade": [
		{},
		{"credits": 80, "materials": {&"aegis_glass": 2}},
		{"credits": 160, "materials": {&"ash_veil_steel": 2, &"aegis_glass": 2}},
		{"credits": 280, "materials": {&"ash_veil_steel": 4, &"loom_filament": 2}},
		{"credits": 450, "materials": {&"ash_veil_steel": 5, &"boss_core": 1}},
	],
	&"hilt": [
		{},
		{"credits": 70, "materials": {&"aegis_glass": 1, &"loom_filament": 1}},
		{"credits": 140, "materials": {&"loom_filament": 3}},
		{"credits": 240, "materials": {&"loom_filament": 4, &"ash_veil_steel": 2}},
		{"credits": 400, "materials": {&"loom_filament": 5, &"boss_core": 1}},
	],
	&"core": [
		{},
		{"credits": 90, "materials": {&"aegis_glass": 2, &"loom_filament": 1}},
		{"credits": 180, "materials": {&"aegis_glass": 3, &"ash_veil_steel": 2}},
		{"credits": 320, "materials": {&"aegis_glass": 4, &"loom_filament": 3}},
		{"credits": 500, "materials": {&"aegis_glass": 4, &"ash_veil_steel": 4, &"boss_core": 1}},
	],
}


static func is_craftable(slot: StringName) -> bool:
	return CRAFTABLE_SLOTS.has(slot)


static func is_findable(slot: StringName) -> bool:
	return FINDABLE_SLOTS.has(slot)


static func is_arm_weapon(hero_id: StringName) -> bool:
	return hero_id == &"volt"


static func part_label(hero_id: StringName, slot: StringName) -> String:
	var table := ARM_LABELS if is_arm_weapon(hero_id) else BLADE_LABELS
	return str(table.get(slot, String(slot).capitalize()))


static func part_role(hero_id: StringName, slot: StringName) -> String:
	var table := ARM_ROLES if is_arm_weapon(hero_id) else BLADE_ROLES
	return str(table.get(slot, ""))


static func weapon_type_label(hero_id: StringName) -> String:
	match hero_id:
		&"renji":
			return "Katana"
		&"sakura":
			return "Iaido Blade"
		&"kuro":
			return "Ninjato"
		&"volt":
			return "Valkyrie Arms"
		_:
			return "Weapon"


static func cost_for(slot: StringName, next_tier: int) -> Dictionary:
	if not is_craftable(slot) or next_tier < 1 or next_tier > MAX_TIER:
		return {}
	return (COSTS[slot][next_tier] as Dictionary).duplicate(true)


static func apply_craft_tier(stats: EquipStats, slot: StringName, tier: int) -> void:
	var t := clampi(tier, 0, MAX_TIER)
	if t <= 0:
		return
	match slot:
		&"blade":
			stats.attack += BLADE_ATK[t]
		&"hilt":
			stats.speed_mult *= HILT_SPD[t]
		&"core":
			stats.crit_bonus += CORE_CRIT[t]
			stats.attack += CORE_ATK[t]


static func tier_summary(slot: StringName, tier: int) -> String:
	var t := clampi(tier, 0, MAX_TIER)
	if t <= 0:
		return "Base (Lv 0)"
	match slot:
		&"blade":
			return "ATK +%d" % BLADE_ATK[t]
		&"hilt":
			return "SPD +%d%%" % roundi((HILT_SPD[t] - 1.0) * 100.0)
		&"core":
			return "CRIT +%d%%  ATK +%d" % [roundi(CORE_CRIT[t] * 100.0), CORE_ATK[t]]
	return ""
