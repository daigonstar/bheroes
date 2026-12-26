class_name EnemyMove
extends RefCounted
## One enemy attack, timed in seconds so it works whatever the frame count of
## the final sheet. Windup (telegraph) -> active (hitbox live) -> recovery
## (the punish window). The sprite plays `<anim>_windup` during the windup if
## the sheet has it, otherwise it holds the first frame of `<anim>`.

var id: StringName
var anim: StringName
var windup := 0.4
var active := 0.15
var recovery := 0.4
## Hitbox relative to the feet, facing right. Empty: no melee hitbox
## (projectile moves spawn their own).
var hitbox := Rect2()
var damage := 10
var knockback := Vector2(160, -80)
var hitstun := 0.35
var launches := false
## Goes through guard and parry (grabs). Telegraphed with a red flash.
var unblockable := false
## Super meter a hit takes from the hero (see HitInfo).
var ember_drain := 0.0
## Forward speed set when the active part starts.
var lunge := 0.0
## Can't be interrupted by ordinary hits while winding up or swinging.
var armour := false
var hitstop := 0.07
var shake := 2.0
var cooldown := 1.0
## Bosses: if the swing hits nobody, the boss is stuck in it this long, wide open
## (see BossBody.expose). 0: a miss costs nothing extra.
var stuck := 0.0
## Share of the damage armour can't take away (see HitInfo). BossBody sets it.
var bite := 0.0

const FIELDS := ["id", "anim", "windup", "active", "recovery", "hitbox", "damage", "knockback", "hitstun",
	"launches", "unblockable", "ember_drain", "lunge", "armour", "hitstop", "shake", "cooldown", "stuck", "bite"]


static func make(move_id: StringName, props: Dictionary = {}) -> EnemyMove:
	var m := EnemyMove.new()
	m.id = move_id
	m.anim = move_id
	for key: String in props:
		m.set(key, props[key])
	return m


## The same move again, so one swing can be changed without changing the rest.
func copy() -> EnemyMove:
	var m := EnemyMove.new()
	for p: String in FIELDS:
		m.set(p, get(p))
	return m


func make_hit(facing: int, source: Node2D) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.knockback = Vector2(knockback.x * facing, knockback.y)
	hit.hitstun = hitstun
	hit.launches = launches
	hit.unblockable = unblockable
	hit.ember_drain = ember_drain
	hit.bite = bite
	hit.hitstop = hitstop
	hit.shake = shake
	hit.source = source
	hit.facing = facing
	return hit
