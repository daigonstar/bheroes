class_name BossBody
extends Enemy
## What every big boss shares, on top of Enemy:
##
##   poise       ordinary hits never interrupt a boss. Every hit wears down the
##               yellow gauge under the health bar (heavies, launchers and
##               parries wear it most). Empty it and the boss reels: that is the
##               big opening. Leave the boss alone and the gauge fills again.
##   openings    hits do full damage while the boss recovers from a move or reels.
##               At any other time it's braced and they do about half (braced).
##   parry       turns one swing aside. In the middle of a string the boss
##               carries on with the next swing, so parry that one too; at the
##               end of a string it leaves a short opening.
##   bite        good armour softens the hits but never shrugs them off.
##   late swing  now and then a wind-up is held a beat longer, so swinging the
##               guard on the first twitch doesn't always work.
##   healing     drinking something in front of a boss invites a rush.
##   last stand  below last_stand_at health everything comes faster.
##
## A boss extends this, fills in _think() and calls start_move(). Put the rest
## of a string in _queue. All the numbers are in the Inspector.

signal poise_broken
signal last_stand

const POISE_HIT := 8.0
const POISE_LAUNCHER := 16.0
const POISE_BREAKER := 22.0
const POISE_PARRY := 32.0
## A parry from further away than this (px) was a shot, not the blade.
const PARRY_REACH := 170.0
const LATE_SWING := 1.45

@export_group("Boss")
## Every hit this boss lands (shots and strike lines too) does this many times its
## written damage: the one number to turn for a harder or kinder boss.
@export var power := 2.0
## Share of a hit's damage armour can't take away.
@export_range(0.0, 1.0, 0.05) var bite := 0.6
@export var poise_max := 220.0
## Share of the damage a hit does while the boss is braced: not recovering, not
## reeling.
@export_range(0.0, 1.0, 0.05) var braced := 0.5
## How long the boss reels once its poise is gone.
@export var poise_stagger := 2.4
## Seconds without being hit before the gauge fills again, and how fast.
@export var poise_wait := 2.5
@export var poise_refill := 45.0
## The opening after the last swing of a string is parried.
@export var parry_opening := 0.5
## Wind-ups last this much of their written time. Lower is faster.
@export var pace := 1.0
## How often a wind-up is held longer.
@export_range(0.0, 1.0, 0.05) var late_swings := 0.18
## How many heavies (or other Aegis breakers) it takes to break the Aegis.
@export var aegis_breakers := 1
## Share of health where the last stand starts. 0: never.
@export_range(0.0, 1.0, 0.05) var last_stand_at := 0.25

var poise := 220.0
var desperate := false
## Added to every hit (a boss that powers up raises it).
var extra_damage := 0
## Moves still to come in this string.
var _queue: Array[EnemyMove] = []
var _cracks := 0
var _heal_seen := false


func _ready() -> void:
	super()
	heavy = true
	poise = poise_max
	add_to_group(&"boss_body")
	Party.consumable_used.connect(_on_heal)


func _physics_process(delta: float) -> void:
	super(delta)
	if _since_hit > poise_wait and state != State.STAGGER:
		poise = minf(poise + poise_refill * delta, poise_max)


## The next swing of the string, or the answer to a drink. Call it first in
## _think(); true means a move has started.
func _carry_on() -> bool:
	if not _queue.is_empty():
		var target := find_target()
		if target:
			face(target)
		start_move(_queue.pop_front())
		return true
	if _heal_seen:
		_heal_seen = false
		var rush := _punish_heal()
		if rush and find_target():
			face(find_target())
			start_move(rush)
			return true
	return false


## The move that crosses the arena when the hero stops for a drink.
func _punish_heal() -> EnemyMove:
	return null


## A boss's own Power already sets how hard it hits.
func ward_power() -> float:
	return 1.0


func _on_heal(_item: ConsumableData, _hero_id: StringName) -> void:
	if not frozen and state != State.DEAD:
		_heal_seen = true


func start_move(move: EnemyMove) -> void:
	var m := move.copy()
	var speed := pace * (0.85 if desperate else 1.0)
	m.windup *= speed
	m.cooldown *= speed
	if m.hitbox.has_area():
		m.damage = roundi((m.damage + extra_damage) * power)
		if not m.unblockable and randf() < late_swings:
			m.windup *= LATE_SWING
	m.bite = bite
	super(m)


# --- Taking hits ----------------------------------------------------------

func take_hit(hit: HitInfo) -> bool:
	if state == State.DEAD:
		return false
	var soft := hit.copy()
	if aegis_up() and (not aegis_front_only or hit_from_front(hit)):
		if hit.breaks_aegis:
			_cracks += 1
			if _cracks < aegis_breakers:
				soft.breaks_aegis = false
				soft.damage = mini(hit.damage, aegis_hp - 1)
				GameFeel.shake(2.0)
				AttackFx.impact(get_parent(), global_position + Vector2(facing * 12, -_top_y() * 0.6), AEGIS_COLOR, 24.0)
			else:
				_cracks = 0
		return super(soft)
	var reeling := state == State.STAGGER
	var before := hp
	# The hit keeps its damage; poise decides what else it does.
	soft.breaks_aegis = false
	soft.launches = false
	if state not in [State.RECOVER, State.STAGGER]:
		soft.damage = maxi(ceili(hit.damage * braced), 1)
	if lowest_hp() > 0:
		soft.damage = mini(soft.damage, maxi(hp - lowest_hp(), 0))
	var landed := super(soft)
	if state == State.DEAD or frozen or hp == before:
		return landed
	if not reeling and state != State.STAGGER:
		wear_poise(POISE_BREAKER if hit.breaks_aegis else (POISE_LAUNCHER if hit.launches else POISE_HIT))
	if not desperate and last_stand_at > 0.0 and hp <= max_hp * last_stand_at:
		desperate = true
		last_stand.emit()
		_on_last_stand()
	return landed


## Health this boss can't be taken below for now (a scene has to come first).
func lowest_hp() -> int:
	return 0


## Below last_stand_at for the first time.
func _on_last_stand() -> void:
	pass


func wear_poise(amount: float) -> void:
	poise -= amount
	if poise > 0.0:
		return
	poise = poise_max
	Sfx.play_at(&"poise_break", global_position)
	GameFeel.hitstop(0.12)
	GameFeel.shake(3.5, 0.25)
	AttackFx.impact(get_parent(), global_position + Vector2(0, -_top_y() * 0.6), Color(1.0, 0.85, 0.35), 44.0)
	stagger(poise_stagger)
	poise_broken.emit()


## The hero parried something of this boss's (see HeroController).
func was_parried(by: Node2D) -> void:
	if state == State.DEAD or frozen or absf(by.global_position.x - global_position.x) > PARRY_REACH:
		return
	wear_poise(POISE_PARRY)
	if state == State.STAGGER:
		return
	velocity.x = -facing * 90.0
	if _queue.is_empty():
		stagger(parry_opening)
	else:
		current_move = null
		_enter(State.IDLE)


func stagger(time: float) -> void:
	_queue.clear()
	super(time)


func _die(hit: HitInfo) -> void:
	super(hit)
	_queue.clear()


## Beaten, not killed: a boss goes down and stays down.
func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = 1.0
