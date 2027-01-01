@tool
class_name BossMoveData
extends Resource
## Editable definition of one boss move or special attack, saved inside BossData.
## Converts cleanly into an EnemyMove at runtime and carries AI selection and
## special-behaviour parameters for CustomBoss.

enum SpecialKind {
	NONE,
	PROJECTILE,
	SHOCKWAVE,
	STRIKE_LINES,
	DASH_CROSS,
	PHASE_ROAR,
	SUMMON,
}

const SPECIAL_LABELS := [
	"None (Melee)",
	"Projectile Burst",
	"Ground Shockwave",
	"Strike Lines",
	"Arena Dash-Cross",
	"Phase Roar / Buff",
	"Summon Helpers",
]

@export_group("Identity")
@export var id: StringName = &"slash"
@export var anim: StringName = &"attack"
@export var is_special := false
@export var special_kind: SpecialKind = SpecialKind.NONE

@export_group("Timing")
@export_range(0.05, 4.0, 0.01) var windup := 0.45
@export_range(0.05, 4.0, 0.01) var active := 0.16
@export_range(0.0, 4.0, 0.01) var recovery := 0.55
@export_range(0.0, 6.0, 0.05) var cooldown := 0.8

@export_group("Damage & Hitbox")
@export_range(0, 500, 1) var damage := 12
@export var hitbox := Rect2(0, -56, 60, 28)
@export var knockback := Vector2(180, -90)
@export_range(0.0, 2.0, 0.02) var hitstun := 0.35
@export var lunge := 0.0
@export var launches := false
@export var unblockable := false
@export var armour := false
@export_range(0.0, 100.0, 1.0) var ember_drain := 0.0
@export_range(0.0, 0.5, 0.01) var hitstop := 0.07
@export_range(0.0, 12.0, 0.5) var shake := 2.5
## If the swing misses, the boss is stuck wide open for this long (0 = none).
@export_range(0.0, 5.0, 0.1) var stuck := 0.0

@export_group("AI & Combos")
@export_range(0.0, 1200.0, 5.0) var min_range := 0.0
@export_range(10.0, 1400.0, 5.0) var max_range := 120.0
## Relative chance to be picked when in range. 0 means only triggered explicitly
## (combo follow-up, habit answer, heal punish, or phase transition).
@export_range(0.0, 10.0, 0.1) var weight := 1.0
## 1 = any phase, 2 = phase 2+ (after turns_at), 3 = last stand only.
@export_range(1, 3, 1) var phase_min := 1
## Optional move id to chain straight into after this move.
@export var follow_up_id: StringName = &""

@export_group("Special Settings")
@export_range(1, 10, 1) var special_count := 1
@export_range(40.0, 900.0, 10.0) var special_speed := 280.0
@export_range(0.0, 300.0, 5.0) var special_spread := 24.0
@export_range(0.1, 3.0, 0.05) var special_wait := 0.85
@export var special_color := Color(1.0, 0.36, 0.3)
## Extra flat damage added to the boss when a PHASE_ROAR fires.
@export_range(0, 50, 1) var special_power_bonus := 0
## Enemy scene to spawn when special_kind == SUMMON.
@export_file("*.tscn") var summon_scene := "res://scenes/enemies/trooper.tscn"


func to_enemy_move() -> EnemyMove:
	var use_hitbox := hitbox if special_kind in [SpecialKind.NONE, SpecialKind.DASH_CROSS] else Rect2()
	return EnemyMove.make(id, {
		"anim": anim if anim != &"" else id,
		"windup": maxf(windup, 0.05),
		"active": maxf(active, 0.05),
		"recovery": maxf(recovery, 0.0),
		"cooldown": maxf(cooldown, 0.0),
		"hitbox": use_hitbox,
		"damage": maxi(damage, 0),
		"knockback": knockback,
		"hitstun": maxf(hitstun, 0.0),
		"launches": launches,
		"unblockable": unblockable,
		"ember_drain": maxf(ember_drain, 0.0),
		"lunge": lunge,
		"armour": armour,
		"hitstop": maxf(hitstop, 0.0),
		"shake": maxf(shake, 0.0),
		"stuck": maxf(stuck, 0.0),
	})


func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	if String(id).strip_edges() == "":
		issues.append("Move has an empty id.")
	if windup <= 0.0:
		issues.append("Move '%s' must have windup > 0." % id)
	if active <= 0.0:
		issues.append("Move '%s' must have active > 0." % id)
	if recovery < 0.0:
		issues.append("Move '%s' cannot have negative recovery." % id)
	if damage < 0:
		issues.append("Move '%s' cannot have negative damage." % id)
	if min_range > max_range:
		issues.append("Move '%s' has min_range greater than max_range." % id)
	if special_kind == SpecialKind.SUMMON and summon_scene.strip_edges() == "":
		issues.append("Summon move '%s' needs a summon_scene." % id)
	return issues
