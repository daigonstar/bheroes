class_name Shepherd
extends BossBody
## The Shepherd: the collection machine Archon sends up the Gate Steps for the
## Hollows standing there (Sakura's side mission, "The Lamp at the Gate").
## Poise and parries: BossBody. The people: ShepherdHook and ShepherdFight.
##
## Moveset
##   crook       a sweep, then a second one back. Parry both
##   herd        head down along the terrace when you keep away. Jump or roll it
##   toll        shockwaves both ways. Jump them
##   gather      lets down a hook and lifts the nearest person on to its rail.
##               It can be stopped: stagger it while it reaches
##
## Everyone on the rail shields it: hits do less for each of them, and nothing
## lifts the shield but cutting them down.

## The hook is coming down: the fight decides who it is for.
signal gathering
## Down to half health for the first time. It can't be hurt further until the
## fight has played its scene and let it go again (frozen off).
signal reached_half

const LAMP := Color(0.62, 0.86, 1.0)

@export var close_range := 74.0
## Seconds between one gather and the next.
@export var gather_every := 9.0
## Share of a hit that still gets through with one, two or three people on the rail.
@export var shielded := PackedFloat32Array([1.0, 0.5, 0.35, 0.25])

## How many people hang on the rail (ShepherdFight keeps it up to date).
var carrying := 0
## Whether there's anybody left to take, and a free hook.
var can_gather := true

var _past_half := false
var _last: StringName = &""
var _gather_clock := 3.0
var _crook := EnemyMove.make(&"swing", {
	"windup": 0.58, "active": 0.18, "recovery": 0.16, "cooldown": 0.0, "armour": true,
	"hitbox": Rect2(4, -96, 88, 58), "damage": 12, "knockback": Vector2(170, -70), "shake": 3.0,
})
var _crook_back := EnemyMove.make(&"swing", {
	"windup": 0.42, "active": 0.18, "recovery": 0.8, "cooldown": 1.0, "armour": true, "lunge": 110.0,
	"hitbox": Rect2(4, -96, 88, 80), "damage": 15, "knockback": Vector2(270, -170),
	"launches": true, "hitstop": 0.1, "shake": 3.5,
})
var _herd := EnemyMove.make(&"haul", {
	"windup": 0.8, "active": 1.0, "recovery": 0.9, "cooldown": 1.1, "armour": true, "lunge": 360.0,
	"hitbox": Rect2(-6, -96, 60, 94), "damage": 16, "knockback": Vector2(300, -210),
	"launches": true, "hitstop": 0.12, "shake": 4.5,
})
var _toll := EnemyMove.make(&"stomp", {
	"windup": 0.75, "active": 0.15, "recovery": 0.9, "cooldown": 1.1, "armour": true,
	"hitbox": Rect2(-40, -36, 84, 36), "damage": 13, "knockback": Vector2(160, -220),
	"launches": true, "shake": 5.0,
})
var _gather := EnemyMove.make(&"gather", {
	"anim": &"haul", "windup": 1.25, "active": 0.2, "recovery": 0.8, "cooldown": 0.9, "armour": true,
})


func _ready() -> void:
	super()
	sprite.scale *= 1.3  # the cargo loader's sheet, until the Shepherd has its own


func move_color(_move: EnemyMove) -> Color:
	return LAMP


func _physics_process(delta: float) -> void:
	if not frozen:
		_gather_clock -= delta
	super(delta)


func _think(delta: float) -> void:
	var target := find_target()
	if target == null or absf(target.global_position.y - global_position.y) > 200.0:
		state = State.IDLE
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		_play(&"idle")
		return
	if _carry_on():
		return
	face(target)
	var dx := absf(target.global_position.x - global_position.x)
	if _cooldown > 0.0:
		state = State.CHASE
		velocity.x = move_toward(velocity.x, walk_speed * facing if dx > close_range else 0.0, 600.0 * delta)
		_play(&"walk" if dx > close_range else &"idle")
		return
	var pick := _herd
	if can_gather and _gather_clock <= 0.0:
		pick = _gather
		_gather_clock = gather_every * (0.7 if desperate else 1.0)
	elif dx <= close_range:
		pick = _crook if _last != &"swing" else _toll
	elif dx <= 200.0:
		pick = _toll if _last != &"stomp" else _herd
	elif _last == &"haul":
		pick = _toll
	_last = pick.id
	if pick == _crook:
		_queue = [_crook_back]
		if desperate:
			_queue.append(_toll)
	start_move(pick)


func _punish_heal() -> EnemyMove:
	return _herd


func _answer_to(habit: StringName) -> EnemyMove:
	match habit:
		BossRead.MASHING: return _crook_back
		BossRead.JUMPING: return _crook_back
	return null


func _move_started(move: EnemyMove) -> void:
	match move.id:
		&"gather":
			gathering.emit()
		&"haul":
			Sfx.play_at(&"van_rev", global_position)
		&"stomp":
			for dir in [-1, 1]:
				Bolt.fire(get_parent(), position + Vector2(dir * 34, 0), Vector2(dir * 220, 0), {
					"ground": true, "size": Vector2(22, 26), "damage": 10, "life": 1.9, "color": LAMP,
					"knockback": Vector2(140, -200), "launches": true, "source": self, "sfx": &"shock_slam" if dir == 1 else &"",
				})


func _active_tick(move: EnemyMove, _delta: float) -> void:
	if move.id == &"haul":
		if is_on_wall() and _state_time > 0.08:
			_state_time = move.active  # into the wall: a long recovery
		else:
			velocity.x = move.lunge * facing


## People on the rail take the blows for it, whatever it is doing.
func take_hit(hit: HitInfo) -> bool:
	if carrying <= 0 or shielded.is_empty():
		return super(hit)
	var soft := hit.copy()
	soft.damage = maxi(roundi(hit.damage * shielded[mini(carrying, shielded.size() - 1)]), 1)
	return super(soft)


func lowest_hp() -> int:
	return 0 if _past_half else max_hp / 2


func _on_damaged(_hit: HitInfo) -> void:
	if not _past_half and hp <= max_hp / 2:
		_past_half = true
		frozen = true
		reached_half.emit()
