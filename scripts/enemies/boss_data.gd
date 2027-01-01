@tool
class_name BossData
extends Resource
## Complete, editable definition of a custom boss and its encounter settings.
## Stored as .tres files under res://data/bosses/ and consumed at runtime by
## CustomBoss and CustomBossFight.

@export_group("Identity & Sprite Sheet")
@export var id: StringName = &"custom_boss"
@export var display_name := "Custom Boss"
@export var subtitle := ""
@export_file("*.json") var sprite_sheet := "res://assets/enemies/relay_captain/anims.json"
@export var tint := Color.WHITE
@export var body_size := Vector2(22, 62)
@export var hurtbox_size := Vector2(28, 68)

@export_group("Core Stats")
@export_range(50, 50000, 25) var max_hp := 1500
@export_range(10.0, 400.0, 2.0) var walk_speed := 72.0
@export_range(100.0, 2400.0, 20.0) var sight_range := 1200.0
@export_range(20.0, 300.0, 4.0) var close_range := 64.0
@export_range(0, 10000, 10) var xp_reward := 300
@export_range(0, 10000, 5) var credit_reward := 60
@export var drop_item: StringName = &""
@export var salvage: StringName = &""
@export_range(0.0, 1.0, 0.05) var salvage_chance := 0.35
@export_range(0.0, 5.0, 0.1) var supply_drop_mult := 1.0

@export_group("Combat & Poise")
@export_range(0.1, 10.0, 0.05) var power := 1.6
@export_range(0.0, 1.0, 0.05) var bite := 0.6
@export_range(20.0, 2000.0, 10.0) var poise_max := 260.0
@export_range(0.5, 8.0, 0.1) var poise_stagger := 2.8
@export_range(0.5, 10.0, 0.1) var poise_wait := 2.5
@export_range(5.0, 200.0, 5.0) var poise_refill := 45.0
@export_range(0.0, 1.0, 0.05) var braced := 0.3
@export_range(1.0, 3.0, 0.05) var opening := 1.25
@export_range(1.0, 3.0, 0.05) var stagger_damage_scale := 1.3
@export_range(0.1, 3.0, 0.05) var parry_opening := 0.5
@export_range(0.3, 2.5, 0.05) var pace := 1.0
@export_range(0.0, 1.0, 0.05) var turns_at := 0.5
@export_range(0.0, 1.0, 0.05) var last_stand_at := 0.25
@export_range(1.0, 4.0, 0.05) var weak_bonus := 1.5
@export var weak_words := "WIDE OPEN"
@export_range(0.01, 1.0, 0.01) var super_most := 0.15
@export_range(0.01, 1.0, 0.01) var finisher_most := 0.26

@export_group("Aegis")
@export_range(0, 2000, 10) var aegis_max := 0
@export var aegis_front_only := true
@export_range(0.5, 20.0, 0.5) var aegis_regen := 4.0
@export_range(1, 5, 1) var aegis_breakers := 1

@export_group("Predictability & Player Reading")
## Scales unpredictability and adaptation:
##   0.0 = strictly deterministic move rotation, no late swings, forgiving patience.
##   1.0 = standard boss behaviour.
##   >1.0 = more frequent late swings, tighter anti-mash/habit reading, higher variance.
@export_range(0.0, 3.0, 0.05) var predictability_multiplier := 1.0
@export_range(0.0, 1.0, 0.05) var late_swings := 0.18
@export_range(0.0, 12.0, 0.5) var patience := 5.5
@export_range(0.0, 12.0, 0.5) var patience_late := 4.5
@export_range(0.2, 4.0, 0.1) var counter_opening := 1.5
@export var answer_mashing: StringName = &""
@export var answer_guarding: StringName = &""
@export var answer_jumping: StringName = &""
@export var punish_heal_move: StringName = &""
@export var phase_two_move: StringName = &""

@export_group("Moves & Specials")
@export var moves: Array[BossMoveData] = []

@export_group("Encounter, Music & Entrance")
@export var music_track: StringName = &""
@export_range(0.0, 60.0, 0.1) var song_kicks_in := 14.0
@export var choruses := PackedFloat32Array()
@export var meeting := PackedStringArray()
@export var weakness_hint := PackedStringArray()
## Spawn offset inward from the arena's right wall.
@export_range(40.0, 800.0, 10.0) var spawn_offset_x := 200.0


func find_move(move_id: StringName) -> BossMoveData:
	if move_id == &"":
		return null
	for m in moves:
		if m != null and m.id == move_id:
			return m
	return null


func move_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for m in moves:
		if m != null and m.id != &"":
			out.append(String(m.id))
	return out


func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	if String(id).strip_edges() == "":
		issues.append("Boss id cannot be empty.")
	if display_name.strip_edges() == "":
		issues.append("Boss display_name cannot be empty.")
	if max_hp <= 0:
		issues.append("Boss max_hp must be greater than 0.")
	if power <= 0.0:
		issues.append("Boss power must be greater than 0.")
	if predictability_multiplier < 0.0:
		issues.append("Boss predictability_multiplier cannot be negative.")
	if sprite_sheet.strip_edges() == "":
		issues.append("Boss sprite_sheet path is empty.")
	if moves.is_empty():
		issues.append("Boss has no moves defined.")

	var seen := {}
	for m in moves:
		if m == null:
			issues.append("Boss moves array contains a null entry.")
			continue
		for err in m.validate():
			issues.append(err)
		if seen.has(m.id):
			issues.append("Duplicate move id '%s'." % m.id)
		seen[m.id] = true

	for ref_pair in [
		["answer_mashing", answer_mashing],
		["answer_guarding", answer_guarding],
		["answer_jumping", answer_jumping],
		["punish_heal_move", punish_heal_move],
		["phase_two_move", phase_two_move],
	]:
		var ref_name: String = ref_pair[0]
		var ref_id: StringName = ref_pair[1]
		if ref_id != &"" and find_move(ref_id) == null:
			issues.append("%s references unknown move '%s'." % [ref_name, ref_id])

	for m in moves:
		if m != null and m.follow_up_id != &"" and find_move(m.follow_up_id) == null:
			issues.append("Move '%s' follow_up_id references unknown move '%s'." % [m.id, m.follow_up_id])

	return issues


static func create_default(boss_id: StringName, name_text: String) -> BossData:
	var data := BossData.new()
	data.id = boss_id
	data.display_name = name_text
	data.subtitle = "Custom Encounter"
	data.weak_words = "WIDE OPEN"
	data.answer_mashing = &"quick_slash"
	data.answer_guarding = &"guard_breaker"

	var slash := BossMoveData.new()
	slash.id = &"quick_slash"
	slash.anim = &"sweep_1"
	slash.windup = 0.45
	slash.active = 0.16
	slash.recovery = 0.45
	slash.cooldown = 0.65
	slash.damage = 12
	slash.hitbox = Rect2(0, -56, 64, 24)
	slash.min_range = 0.0
	slash.max_range = 90.0
	slash.weight = 1.5

	var breaker := BossMoveData.new()
	breaker.id = &"guard_breaker"
	breaker.anim = &"pommel"
	breaker.windup = 0.6
	breaker.active = 0.2
	breaker.recovery = 0.8
	breaker.cooldown = 1.0
	breaker.damage = 18
	breaker.hitbox = Rect2(0, -54, 48, 42)
	breaker.unblockable = true
	breaker.armour = true
	breaker.stuck = 1.4
	breaker.min_range = 0.0
	breaker.max_range = 100.0
	breaker.weight = 0.9

	var burst := BossMoveData.new()
	burst.id = &"pulse_burst"
	burst.anim = &"draw_cut"
	burst.is_special = true
	burst.special_kind = BossMoveData.SpecialKind.PROJECTILE
	burst.windup = 0.55
	burst.active = 0.2
	burst.recovery = 0.65
	burst.cooldown = 1.2
	burst.damage = 12
	burst.special_count = 2
	burst.special_speed = 290.0
	burst.special_spread = 16.0
	burst.min_range = 95.0
	burst.max_range = 420.0
	burst.weight = 1.0

	data.moves = [slash, breaker, burst]
	return data
