class_name BossBody
extends Enemy
## What every big boss shares, on top of Enemy:
##
##   poise       ordinary hits never interrupt a boss. Every hit wears down the
##               stagger bar under the health bar (it shows how much is gone;
##               heavies, launchers and parries do most). Fill the bar and the
##               boss reels: that is the big opening, and the other hero of the
##               pair jumps in (BossCues). Leave the boss alone and it recovers.
##   openings    hits do more while the boss recovers from a move (opening) and most
##               while it reels (stagger_damage_scale). At any other time it's
##               braced and they do about a third (braced), unless they land on its
##               back or come from a super.
##   weak point  every boss has one thing that leaves it wide open (expose). While
##               the gold ring shows, hits do weak_bonus times their damage, wear
##               the gauge twice as fast and charge the hero's super.
##   finisher    a super on a boss that reels or is wide open hits harder still.
##   parry       turns one swing aside. In the middle of a string the boss
##               carries on with the next swing, so parry that one too; at the
##               end of a string it leaves a short opening.
##   bite        good armour softens the hits but never shrugs them off.
##   late swing  now and then a wind-up is held a beat longer, so swinging the
##               guard on the first twitch doesn't always work.
##   reading     it watches how the player fights and has an answer to mashing,
##               guarding, jumping or rolling all the time (BossRead, _answer_to).
##   healing     one drink is free. Another within HEAL_GRACE seconds invites a rush.
##   last stand  below last_stand_at health everything comes faster.
##
## A boss extends this, fills in _think() and calls start_move(). Put the rest
## of a string in _queue. All the numbers are in the Inspector.

signal poise_broken
signal last_stand
## Wide open: the hero found the weak point.
signal exposed
## A super landed on it while it reeled.
signal finished
## The fight is about to change: the new move lands in this many seconds. The
## song jumps so that its chorus comes in right then (StageBoss.to_chorus).
signal turning(lead: float)
## It has an answer to something the player keeps doing (see BossRead).
signal read_habit(habit: StringName)

const POISE_HIT := 8.0
const POISE_LAUNCHER := 16.0
const POISE_BREAKER := 22.0
const POISE_PARRY := 32.0
const POISE_SUPER := 60.0
## A super on a boss that reels or is wide open does this many times more.
const FINISHER := 1.5
## Super meter for a hit on the weak point, on top of the usual.
const EMBER_WEAK := 3.0
## The weak bonus while the boss reels too (it adds to stagger_damage_scale).
const WEAK_REELING := 1.2
const WEAK_COLOR := Color(1.0, 0.8, 0.3)
## A parry from further away than this (px) was a shot, not the blade.
const PARRY_REACH := 170.0
const LATE_SWING := 1.45
## The id of the blow after a hit is turned aside, whatever move it is.
## Seconds after a drink in which the boss comes for the next one.
const HEAL_GRACE := 12.0
const COUNTER := &"counter"
const COUNTER_WINDUP := 0.46
## How long the hero is thrown off by a hit that was turned aside.
const THROWN_OFF := 0.24
## The answer steps in at least this fast (px/s), so being thrown off isn't an escape.
const COUNTER_LUNGE := 260.0
## The answer hits this much harder for every repeat in a row the player fell for it.
const LESSON := 0.35
## What the stagger bar gives back when a hit is turned aside.
const POISE_BACK := 25.0
const STEEL := Color(0.95, 0.97, 1.0)

@export_group("Boss")
## Every hit this boss lands (shots and strike lines too) does this many times its
## written damage: the one number to turn for a harder or kinder boss.
@export var power := 2.0
## Share of a hit's damage armour can't take away.
@export_range(0.0, 1.0, 0.05) var bite := 0.45
@export var poise_max := 280.0
## Share of the damage a hit does while the boss is braced: not recovering, not
## reeling.
@export_range(0.0, 1.0, 0.05) var braced := 0.3
## Times the damage of a hit while the boss recovers from a move.
@export var opening := 1.25
## How long the boss reels once its poise is gone.
@export var poise_stagger := 2.8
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
## Share of health where the fight's second half begins. Nothing takes the boss
## below it until it has: a hit that gets there ends the reeling. 0: no such move.
@export_range(0.0, 1.0, 0.05) var turns_at := 0.0

@export_group("Reading the player")
## Hits in a row from the front it takes before it turns one aside and strikes
## back. 0: it never does.
@export_range(0.0, 12.0, 0.5) var patience := 5.5
## The same in the second half.
@export_range(0.0, 12.0, 0.5) var patience_late := 4.5
## How long parrying that blow leaves it wide open.
@export var counter_opening := 1.5

@export_group("Weak point")
## Times the damage of a hit on the weak point.
@export var weak_bonus := 1.5
## The most of its full health one super takes from this boss, and a finisher.
@export_range(0.0, 1.0, 0.01) var super_most := 0.16
@export_range(0.0, 1.0, 0.01) var finisher_most := 0.28
## Shown over the health bar when the weak point is found. Empty: nothing.
@export var weak_words := "WIDE OPEN"

var poise := 280.0
## Seconds left of being wide open.
var weak_left := 0.0
var desperate := false
## Share of health the boss is held at until the fight sets this back to 0 (a
## scene still has to come).
var waits_at := 0.0
## The second half has begun.
var turned := false
## Added to every hit (a boss that powers up raises it).
var extra_damage := 0
## Moves still to come in this string.
var _queue: Array[EnemyMove] = []
var _cracks := 0
var _heal_seen := false
var _since_drink := HEAL_GRACE
## Reeling because the stagger bar is full, not from a parry or the fight.
var _broken_poise := false
var _checked_miss := false
var reads: BossRead


func _ready() -> void:
	super()
	heavy = true
	poise = poise_max
	reads = BossRead.new(self)
	add_to_group(&"boss_body")
	Party.consumable_used.connect(_on_heal)


func _physics_process(delta: float) -> void:
	super(delta)
	_since_drink += delta
	if not frozen:
		reads.watch(delta)
	if weak_left > 0.0:
		weak_left = maxf(weak_left - delta, 0.0)
		queue_redraw()
	if state != State.RECOVER:
		_checked_miss = false
	elif not _checked_miss:
		_checked_miss = true
		if current_move and current_move.stuck > 0.0 and not _landed:
			_get_stuck(current_move)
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
	if patience > 0.0 and find_target():
		var habit := reads.habit()
		var reply := _answer_to(habit) if habit != &"" else null
		if reply:
			face(find_target())
			start_move(reply)
			read_habit.emit(habit)
			return true
	return false


## The move for something the player keeps doing (BossRead's habits). For MASHING
## it has to be one that can be parried. Null: no answer to that.
func _answer_to(_habit: StringName) -> EnemyMove:
	return null


## Whether this hit is one too many, or lands on a guard that is already up.
func _turns_aside(hit: HitInfo) -> bool:
	if patience <= 0.0 or frozen or hit.is_super or not hit.source is HeroController:
		return false
	if state == State.STAGGER or _on_weak_spot(hit) or not hit_from_front(hit):
		return false
	if absf(hit.source.global_position.x - global_position.x) > BossRead.NEAR:
		return false
	if current_move and current_move.id == COUNTER and state == State.WINDUP:
		return true
	reads.patience = patience_late if turned or desperate else patience
	return reads.too_much(state == State.RECOVER)


## Knocks the hero's blade away. If the boss isn't in the middle of a move of its
## own, the answer comes right behind it.
func _turn_aside(hit: HitInfo) -> void:
	_since_hit = 0.0
	poise = minf(poise + POISE_BACK, poise_max)
	Sfx.play_at(&"parry", global_position)
	AttackFx.guard_impact(get_parent(), global_position + Vector2(facing * 14, -_top_y() * 0.6), STEEL, float(hit.damage))
	GameFeel.hitstop(0.08)
	GameFeel.shake(2.0)
	(hit.source as HeroController).thrown_off(THROWN_OFF, signf(hit.source.global_position.x - global_position.x))
	if state in [State.WINDUP, State.ATTACK]:
		return
	var reply := _answer_to(BossRead.MASHING)
	if reply == null:
		return
	_queue.clear()
	face(hit.source)
	reply = reply.copy()
	reply.id = COUNTER
	reply.damage = roundi(reply.damage * (1.0 + LESSON * mini(maxi(reads.fooled - 1, 0), 5)))
	reply.windup = COUNTER_WINDUP / maxf(pace, 0.1)  # start_move() takes pace off again
	reply.armour = true
	reply.lunge = maxf(reply.lunge, COUNTER_LUNGE)
	start_move(reply)
	read_habit.emit(BossRead.MASHING)


## A big swing hit nobody: the boss can't get back out of it for a while.
func _get_stuck(move: EnemyMove) -> void:
	_queue.clear()
	move.recovery = maxf(move.recovery, move.stuck)
	expose(move.stuck)


## Wide open for this long. Call it whenever the hero finds the weak point.
func expose(seconds: float) -> void:
	if state == State.DEAD or frozen:
		return
	var fresh := weak_left <= 0.0
	weak_left = maxf(weak_left, seconds)
	queue_redraw()
	if fresh:
		Sfx.play_at(&"poise_break", global_position)
		GameFeel.spark(get_parent(), position + Vector2(0, -_top_y() * 0.6), WEAK_COLOR, 18)
		exposed.emit()


## Down to where the second half begins: back on its feet, and _think() takes it
## from there.
func _shake_it_off() -> void:
	weak_left = 0.0
	_queue.clear()
	if state != State.IDLE:
		visual.position.x = 0.0
		current_move = null
		_enter(State.IDLE)


## Whether this hit lands on the weak point. A boss with a weak spot that isn't
## a matter of time (its back, say) adds it here.
func _on_weak_spot(_hit: HitInfo) -> bool:
	return weak_left > 0.0


## Start the move that begins the fight's second half.
func _second_half(move: EnemyMove) -> void:
	turned = true
	start_move(move)
	turning.emit(current_move.windup)


## The move that crosses the arena when the hero stops for a drink.
func _punish_heal() -> EnemyMove:
	return null


## A boss's own Power already sets how hard it hits.
func ward_power() -> float:
	return 1.0


func _on_heal(_item: ConsumableData, _hero_id: StringName) -> void:
	if not frozen and state != State.DEAD:
		_heal_seen = _since_drink < HEAL_GRACE
		_since_drink = 0.0


func start_move(move: EnemyMove) -> void:
	var m := move.copy()
	weak_left = 0.0
	var speed := pace * (0.85 if desperate else 1.0)
	m.windup *= speed
	m.cooldown *= speed
	if m.hitbox.has_area():
		m.damage = roundi((m.damage + extra_damage) * power)
		if not m.unblockable and m.id != COUNTER and (reads.waits_for_roll() or randf() < late_swings):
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
			_cracks += aegis_breakers if hit.is_super else 1
			if _cracks < aegis_breakers:
				soft.breaks_aegis = false
				soft.damage = mini(hit.damage, aegis_hp - 1)
				GameFeel.shake(2.0)
				AttackFx.impact(get_parent(), global_position + Vector2(facing * 12, -_top_y() * 0.6), AEGIS_COLOR, 24.0)
			else:
				_cracks = 0
		return super(soft)
	if _turns_aside(hit):
		_turn_aside(hit)
		return false
	var reeling := state == State.STAGGER
	var weak := _on_weak_spot(hit)
	var finisher := hit.is_super and (weak or (reeling and _broken_poise))
	var before := hp
	# The hit keeps its damage; poise decides what else it does.
	soft.breaks_aegis = false
	soft.launches = false
	if hit.is_super:
		# The share it may take counts what reeling adds.
		var most := max_hp * (finisher_most if finisher else super_most) / (stagger_damage_scale if reeling else 1.0)
		soft.damage = mini(roundi(hit.damage * (FINISHER if finisher else 1.0)), roundi(most))
		if finisher:
			soft.note = "FINISHER"
	elif weak:
		# Reeling adds its own share to this.
		soft.damage = roundi(hit.damage * (WEAK_REELING if reeling else weak_bonus))
		soft.note = "WEAK POINT"
	elif state == State.RECOVER:
		soft.damage = roundi(hit.damage * opening)
	elif not reeling and not hit.backstab:
		soft.damage = maxi(ceili(hit.damage * braced), 1)
	var low := lowest_hp()
	if low > 0:
		var room := maxi(hp - low, 0)
		soft.damage = mini(soft.damage, ceili(room / stagger_damage_scale) if reeling else room)
	var landed := super(soft)
	if low > 0 and state != State.DEAD:
		hp = maxi(hp, low)
	if finisher and hp < before:
		_finish_off()
	if state == State.DEAD or frozen or hp == before:
		return landed
	if turns_at > 0.0 and not turned and hp <= lowest_hp():
		_shake_it_off()
		return landed
	if weak or hit.backstab:
		reads.outplayed()
	if weak and hit.source is HeroController:
		(hit.source as HeroController).charge(EMBER_WEAK)
	if not reeling and state != State.STAGGER:
		var wear := POISE_SUPER if hit.is_super else POISE_BREAKER if hit.breaks_aegis else (POISE_LAUNCHER if hit.launches else POISE_HIT)
		wear_poise(wear * (2.0 if weak and not hit.is_super else 1.0))
	if not desperate and last_stand_at > 0.0 and hp <= max_hp * last_stand_at:
		desperate = true
		last_stand.emit()
		_on_last_stand()
	return landed


## The blow everything was for. It ends the reeling: one finisher each time.
func _finish_off() -> void:
	weak_left = 0.0
	_broken_poise = false
	GameFeel.hitstop(0.22)
	GameFeel.shake(8.0, 0.5)
	Sfx.play(&"van_impact")
	AttackFx.impact(get_parent(), global_position + Vector2(0, -_top_y() * 0.5), WEAK_COLOR, 90.0)
	if state == State.STAGGER:
		_stagger_time = minf(_stagger_time, _state_time + 0.9)
	finished.emit()


## Health this boss can't be taken below for now (a scene has to come first).
func lowest_hp() -> int:
	return floori(max_hp * maxf(waits_at, turns_at if not turned else 0.0))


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
	_broken_poise = state == State.STAGGER
	poise_broken.emit()


## The hero parried something of this boss's (see HeroController).
func was_parried(by: Node2D) -> void:
	if state == State.DEAD or frozen or absf(by.global_position.x - global_position.x) > PARRY_REACH:
		return
	var answered := current_move != null and current_move.id == COUNTER
	wear_poise(POISE_PARRY)
	if state == State.STAGGER:
		return
	reads.outplayed()
	if answered:  # it thought it had the player worked out
		stagger(counter_opening)
		expose(counter_opening)
		return
	velocity.x = -facing * 90.0
	if _queue.is_empty():
		stagger(parry_opening)
	else:
		current_move = null
		_enter(State.IDLE)


func stagger(time: float) -> void:
	_queue.clear()
	_broken_poise = false
	reads.forget()
	super(time)


## Reeling for real, for the stagger bar and for the pose.
func is_broken() -> bool:
	return state == State.STAGGER and _broken_poise


## How much of the reeling is left, from 1 to 0.
func reel_left() -> float:
	return clampf(1.0 - _state_time / maxf(_stagger_time, 0.01), 0.0, 1.0)


func _resolve(anim: StringName) -> StringName:
	if anim == &"stagger" and is_broken() and _has_anim(&"stagger_long"):
		return &"stagger_long"
	return super(anim)


## A gold ring that closes on the boss for as long as it is wide open.
func _draw() -> void:
	super()
	if weak_left <= 0.0 or state == State.DEAD:
		return
	var at := Vector2(0, -_top_y() * 0.55)
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	var r := 20.0 + 16.0 * clampf(weak_left / 1.5, 0.0, 1.0)
	draw_arc(at, r, 0.0, TAU, 28, Color(WEAK_COLOR, 0.55 + 0.4 * beat), 2.0)
	for i in 4:
		var way := Vector2.RIGHT.rotated(TAU * i / 4.0 + PI / 4.0)
		draw_line(at + way * (r - 5.0), at + way * (r + 5.0), Color(1, 1, 0.9, 0.9), 2.0)


func _die(hit: HitInfo) -> void:
	super(hit)
	weak_left = 0.0
	_queue.clear()


## Beaten, not killed: a boss goes down and stays down.
func _dead_tick(_delta: float) -> void:
	sprite.modulate.a = 1.0
