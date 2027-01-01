class_name BossRead
extends RefCounted
## A boss watching how the player fights. Do the same thing over and over near
## it and it has an answer ready:
##
##   mashing     too many hits in a row from the front without a breath: it turns
##               the next one aside and strikes back. Parry that and it's wide open
##   guarding    a guard held up for long gets a move that goes through guards
##   jumping     jump after jump gets a swing that reaches up
##   rolling     roll after roll and its next swing waits for the roll to end
##
## Hits on a boss that reels, on its weak point or on its back never count, and a
## short pause wipes the slate clean. BossBody owns one; the answers themselves
## are each boss's own (_answer_to).

const MASHING := &"mashing"
const GUARDING := &"guarding"
const JUMPING := &"jumping"
const ROLLING := &"rolling"

## A pause this long (seconds) between hits ends a flurry.
const BREATH := 0.55
## Closer than this (px) counts as fighting the boss.
const NEAR := 120.0
## A hit while the boss recovers from its own move counts this much: that's when
## the player is meant to hit.
const FAIR := 0.35
const GUARD_TIME := 1.3
const TIMES := 3.0
## How much of a jump or a roll is forgotten each second.
const FORGETS := 0.3

## Every time the player falls for it again it takes this many fewer hits, down to
## LEAST, until they parry the answer or get behind it.
const SHORTER := 0.5
const LEAST := 3.0

## Hits in a row it puts up with.
var patience := 5.5
## How often in a row the player has fallen for it.
var fooled := 0

var _boss: Enemy
var _flurry := 0.0
var _rest := 9.0
var _guard := 0.0
var _jumps := 0.0
var _rolls := 0.0
var _was: HeroController.State = HeroController.State.MOVE
var _on_floor := true


func _init(boss: Enemy) -> void:
	_boss = boss


func watch(delta: float) -> void:
	_rest += delta
	if _rest > BREATH:
		_flurry = 0.0
	_jumps = maxf(_jumps - FORGETS * delta, 0.0)
	_rolls = maxf(_rolls - FORGETS * delta, 0.0)
	var hero := _boss.find_target() as HeroController
	if hero == null:
		return
	var close := absf(hero.global_position.x - _boss.global_position.x) < NEAR
	var on_floor := hero.is_on_floor()
	if close and hero.state == HeroController.State.GUARD:
		_guard += delta
	else:
		_guard = maxf(_guard - delta, 0.0)
	if close and _on_floor and not on_floor and hero.velocity.y < 0.0:
		_jumps += 1.0
	if close and hero.state == HeroController.State.DODGE and _was != HeroController.State.DODGE:
		_rolls += 1.0
	_was = hero.state
	_on_floor = on_floor


## An ordinary hit from the front. True: that was one too many.
func too_much(fair: bool) -> bool:
	_rest = 0.0
	_flurry += FAIR if fair else 1.0
	if _flurry <= maxf(patience - SHORTER * fooled, minf(LEAST, patience)):
		return false
	_flurry = 0.0
	fooled += 1
	return true


## How close it is to losing patience, from 0 to 1.
func strain() -> float:
	return clampf(_flurry / maxf(patience - SHORTER * fooled, LEAST), 0.0, 1.0)


## The habit to answer with the next move, if there is one.
func habit() -> StringName:
	if _guard >= GUARD_TIME:
		_guard = 0.0
		return GUARDING
	if _jumps >= TIMES:
		_jumps = 0.0
		return JUMPING
	return &""


## Whether the next swing should wait for a roll to end.
func waits_for_roll() -> bool:
	if _rolls < TIMES:
		return false
	_rolls = 0.0
	return true


## The player got the better of it: it has to start working them out again.
func outplayed() -> void:
	fooled = 0


func forget() -> void:
	_flurry = 0.0
	_guard = 0.0
	_jumps = 0.0
	_rolls = 0.0
