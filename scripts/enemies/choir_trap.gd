class_name ChoirTrap
extends StageBoss
## The trap at the Loom shrine (Chapter 3, "The Glass Choir"): the crew against
## the Arch-Cantor.
## Phase 1: the Cantor alone. Every so often the Cantor goes to the altar and
##   sings the Refrain. One glass bell glows: strike it before the chant ends
##   and the Cantor falls out of it stunned. Miss it and a pulse goes through
##   the whole hall and empties the super meter.
## Phase 2, at 60%: the Choir rises from the water, a Red Circuit blade drops
##   in, and the Refrain takes both bells to break.
## At 30% the shrine takes hold of the hero, and everything goes quiet. Astrella
## breaks the bells and the shrine. The Cantor has to be finished without them.
## If the party falls it starts again from the last of these it got to.

const CANTOR_SCENE := preload("res://scenes/enemies/arch_cantor.tscn")
const ZEALOT_SCENE := preload("res://scenes/enemies/choir_zealot.tscn")
const SAMURAI_SCENE := preload("res://scenes/enemies/red_samurai.tscn")
const RENJI := "res://assets/heroes/renji/anims.json"
const SAKURA := "res://assets/heroes/sakura/anims.json"
const KURO := "res://assets/heroes/kuro/anims.json"
const VOLT := "res://assets/heroes/volt/anims.json"
const SIPHON := Color(0.74, 0.5, 1.0)
const CYAN := Color(0.35, 0.95, 1.0)
const PALE := Color(0.78, 0.66, 1.0)

## Seconds between one Refrain and the next.
@export var refrain_every := 15.0
## Seconds to reach the bells, in each half of the fight.
@export var refrain_time := 4.6
@export var refrain_time_2 := 7.0
@export var pulse_damage := 24
## How far each bell stands from the middle of the arena.
@export var bell_reach := 300.0
@export_group("What they say")
@export var meeting := PackedStringArray()
## Said instead when the fight starts over.
@export var again := PackedStringArray()
@export var first_refrain := PackedStringArray()
@export var rising := PackedStringArray()
@export var held := PackedStringArray()
@export var silence := PackedStringArray()
@export var starburst := PackedStringArray()
@export var cracked := PackedStringArray()
@export var warning := PackedStringArray()
@export var after := PackedStringArray()
@export_group("What it leaves")
@export var mark_id: StringName = &"metro_choir_broken"
@export var lore_id: StringName = &""
@export_group("")

var cantor: ArchCantor
var bells: Array[ChoirBell] = []
var astrella: Astrella
## Seconds left of the Refrain being sung, or 0.
var refrain_left := 0.0

var _allies: Array[Enemy] = []
var _crew: Array[CrewCameo] = []
var _next_refrain := 9.0
var _met := false
var _waves := 0
var _wave_clock := 0.0
var _told := false
var _pulse := -1.0  # the ring going out, seconds since it started


func _ready() -> void:
	super()
	z_index = 8


func middle() -> float:
	return (arena_left + arena_right) / 2.0


func _begin_fight() -> void:
	_waves = 0
	_next_refrain = 9.0
	refrain_left = 0.0
	cantor = CANTOR_SCENE.instantiate() as ArchCantor
	cantor.position = Vector2(middle() + 60.0, floor_y)
	cantor.facing = -1
	cantor.frozen = true
	get_parent().add_child(cantor)
	cantor.had_enough.connect(_on_had_enough)
	cantor.defeated.connect(_on_cantor_down)
	for side: float in [-1.0, 1.0]:
		var bell := ChoirBell.new()
		bell.position = Vector2(middle() + side * bell_reach, floor_y)
		bell.struck.connect(_on_struck)
		get_parent().add_child(bell)
		bells.append(bell)


## Part 1 starts by itself, with the health it starts at. In part 2 the bells and
## the shrine are broken already.
func _pick_up() -> void:
	cantor.hp = floori(cantor.max_hp * part_health)
	if part < 2:
		return
	phase = 2
	cantor.turned = true
	cantor.alone = true
	for bell in bells:
		bell.queue_free()
	bells.clear()


func _entrance() -> void:
	Sfx.play(&"van_impact")
	GameFeel.shake(4.0, 0.4)
	_met = true
	await scene.perform(_lines())


func _entrance_seconds() -> float:
	return seconds_to_play(_lines())


## What they say, with the camera going up to the altar for the Cantor.
func _lines() -> PackedStringArray:
	var out := PackedStringArray(["@wait 0.5"])
	for line in meeting:
		if line.begins_with("CANTOR") and not out.has("@camera %d -40 1.6" % int(middle() + 20.0 - arena_left)):
			out.append("@camera %d -40 1.6" % int(middle() + 20.0 - arena_left))
		out.append(line)
	return out


func _quick_entrance() -> void:
	StoryCaption.say(get_tree(), again)


func _open_fight() -> void:
	bar.show_boss(boss_title, boss_subtitle, cantor.hp, cantor.max_hp)
	bar.notch(PackedFloat32Array([0.6, 0.3]))
	watch(cantor)
	cantor.frozen = false


func _physics_process(delta: float) -> void:
	super(delta)
	if _pulse >= 0.0:
		_pulse += delta
		if _pulse > 0.8:
			_pulse = -1.0
	queue_redraw()
	if phase not in [1, 2] or scene.playing or not is_instance_valid(cantor) or cantor.alone:
		return
	if phase == 1 and cantor.hp <= cantor.max_hp * cantor.turns_at and not cantor.singing:
		_the_choir_rises()
	if phase == 2:
		_call_more(delta)
	if refrain_left > 0.0:
		refrain_left -= delta
		if refrain_left <= 0.0:
			_refrain_lands()
		return
	_next_refrain -= delta
	if _next_refrain <= 0.0 and not cantor.is_busy() and cantor.state in [Enemy.State.IDLE, Enemy.State.CHASE]:
		start_refrain()


# ------------------------------------------------------------------ the Refrain

func start_refrain() -> void:
	cantor.sing_at(middle())
	cantor.facing = 1 if hero and hero.global_position.x > middle() else -1
	refrain_left = refrain_time if phase == 1 else refrain_time_2
	if phase == 1:  # the nearer bell; later it takes both
		var near := bells[0]
		for bell in bells:
			if hero and absf(bell.position.x - hero.global_position.x) < absf(near.position.x - hero.global_position.x):
				near = bell
		near.ringing = true
	else:
		for bell in bells:
			bell.ringing = true
	Sfx.play(&"overcharge")
	bar.say("STRIKE THE BELL" if phase == 1 else "STRIKE BOTH BELLS")
	if not _told:
		_told = true
		StoryCaption.say(get_tree(), first_refrain)


func ringing() -> int:
	return bells.filter(func(b: ChoirBell) -> bool: return b.ringing).size()


func _on_struck(_bell: ChoirBell) -> void:
	if refrain_left <= 0.0 or ringing() > 0:
		return
	refrain_left = 0.0
	_next_refrain = refrain_every
	cantor.stop_singing(3.2)
	cantor.expose(3.2)


func _refrain_lands() -> void:
	refrain_left = 0.0
	_next_refrain = refrain_every
	for bell in bells:
		bell.ringing = false
	cantor.stop_singing(0.0)
	_pulse = 0.0
	Sfx.play(&"shock_slam")
	GameFeel.shake(5.0, 0.4)
	if hero:
		var hit := HitInfo.new()
		hit.damage = pulse_damage + hero.stats.defense / 2
		hit.bite = 1.0
		hit.unblockable = true
		hit.ember_drain = 999.0
		hit.hitstun = 0.5
		hit.knockback = Vector2(0, -80)
		hit.facing = 0
		hit.source = cantor
		hero.take_hit(hit)


# ------------------------------------------------------------------ phase 2

func _the_choir_rises() -> void:
	phase = 2
	reach(1, cantor.turns_at)
	cantor.turned = true
	phase_changed.emit(2)
	to_chorus(0.6)
	cantor.enraged = true
	StoryCaption.say(get_tree(), rising)
	for x: float in [arena_left + 110.0, arena_right - 110.0]:
		var z := ZEALOT_SCENE.instantiate() as ChoirZealot
		z.submerged = true
		z.position = Vector2(x, floor_y)
		_join(z)
		z.surface()
	var blade := SAMURAI_SCENE.instantiate() as Enemy
	var away := -1.0 if hero and hero.global_position.x > middle() else 1.0
	blade.position = Vector2(middle() + away * 180.0, floor_y - 170.0)
	_join(blade)


## Two more times, once the hall is empty again, the water gives up another pair.
func _call_more(delta: float) -> void:
	if _waves >= 2 or not _living().is_empty() or cantor.singing:
		_wave_clock = 0.0
		return
	_wave_clock += delta
	if _wave_clock < 14.0:
		return
	_waves += 1
	for side: float in [-1.0, 1.0]:
		var z := ZEALOT_SCENE.instantiate() as ChoirZealot
		z.submerged = true
		z.position = Vector2(clampf(hero.global_position.x + side * 200.0, arena_left + 60.0, arena_right - 60.0), floor_y)
		_join(z)
		z.surface()


func _join(e: Enemy) -> void:
	e.sight_range = 900.0
	e.xp_reward = 15
	e.credit_reward = 0
	e.supply_drop_mult = 2.0
	get_parent().add_child(e)
	_allies.append(e)


# ------------------------------------------------------------------ Astrella

func _clear_shots() -> void:
	for node in get_parent().get_children():
		if node is Bolt:
			node.queue_free()
	StrikeLine.clear(get_tree())


func _on_had_enough() -> void:
	_descent()


## The shrine has the hero. Then the drips stop in the air.
func _descent() -> void:
	var take := _take
	refrain_left = 0.0
	for bell in bells:
		bell.ringing = false
	_clear_shots()
	hero.velocity = Vector2.ZERO
	hero._invulnerable = 60.0
	scene.hold(hero)
	for e in _living():
		e.frozen = true
	cantor.sing_at(middle())
	cantor.frozen = true
	_pulse = 0.0
	Sfx.play(&"overcharge")
	GameFeel.shake(4.0, 0.5)
	await scene.say(held)
	if take != _take:
		return
	var side := 1.0 if hero.global_position.x < middle() else -1.0
	var at := clampf(hero.global_position.x + side * 90.0, arena_left + 60.0, arena_right - 60.0)
	astrella = Astrella.descend(get_parent(), Vector2(at, floor_y), int(side))
	await scene.say(silence)
	while take == _take and not scene.skipped and is_instance_valid(astrella) and not astrella.has_landed():
		await get_tree().physics_frame
	if take != _take:
		return
	# Starburst.
	if is_instance_valid(astrella):
		astrella.position.y = floor_y - 4.0
		astrella.play(&"super")
	await scene.wait(0.35)
	if take != _take:
		return
	Sfx.play(&"van_destroyed")
	GameFeel.shake(9.0, 0.7)
	for bell in bells:
		bell.shatter()
	AttackFx.impact(get_parent(), Vector2(middle(), floor_y - 90.0), AstralSight.GOLD, 90.0)
	for e in _living():
		var hit := HitInfo.new()
		hit.damage = 9999
		hit.breaks_aegis = true
		hit.facing = 1 if e.global_position.x > middle() else -1
		hit.knockback = Vector2(260.0 * hit.facing, -220.0)
		hit.source = astrella
		e.frozen = false  # so it can fall down
		if e is ChoirZealot:
			(e as ChoirZealot).surface()
		e.take_hit(hit)
	cantor.alone = true
	cantor.enraged = false
	cantor.frozen = false
	cantor.stop_singing(3.5)
	# Her light puts the hero back on their feet.
	Party.set_hp(hero.hero.id, maxi(hero.hp, hero.hp + Party.max_hp_of(hero.hero.id) / 3))
	await scene.wait(0.6)
	if is_instance_valid(astrella):
		astrella.play(&"idle")
	await scene.say(starburst)
	if take != _take:
		return
	scene.release()
	hero._invulnerable = 0.8
	reach(2, ArchCantor.NEVER_BELOW)
	cantor.stagger(2.4)
	bar.say("THE SHRINE IS SILENT")


func _living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e: Variant in _allies:
		if is_instance_valid(e) and (e as Enemy).state != Enemy.State.DEAD:
			out.append(e)
	return out


func _on_cantor_down(_e: Node) -> void:
	phase = 3  # nothing after this can lose the fight
	_ending()


func _ending() -> void:
	var take := _take
	_clear_shots()
	hero._invulnerable = 60.0
	bar.visible = false
	while take == _take and not (hero.is_on_floor() and hero.state == HeroController.State.MOVE):
		await get_tree().physics_frame
	if take != _take:
		return
	scene.hold(hero)
	await scene.wait(0.6)
	await scene.say(cracked)
	if take != _take:
		return
	var side := 1 if hero.global_position.x < middle() else -1
	if not is_instance_valid(astrella):
		astrella = Astrella.descend(get_parent(), Vector2(hero.global_position.x + side * 90.0, floor_y), -side, 30.0)
	astrella.position.x = clampf(hero.global_position.x + side * 90.0, arena_left + 60.0, arena_right - 60.0)
	astrella.facing = -side
	hero.facing = side
	# Whoever isn't being played comes over too.
	var behind := 0.0
	for who: Array in [[&"renji", RENJI, AstralSight.GOLD], [&"sakura", SAKURA, AstralSight.GOLD], [&"kuro", KURO, PALE], [&"volt", VOLT, CYAN]]:
		if who[0] != hero.hero.id:
			behind += 45.0
			_join_talk(who[1], behind, side, who[2])
	await scene.perform(warning)
	if take != _take:
		return
	if is_instance_valid(astrella):
		astrella.play(&"victory")
		GameFeel.spark(get_parent(), hero.global_position + Vector2(0, -50), AstralSight.GOLD, 30)
		Party.mark(AstralSight.MARK)
		astrella.vanish()
	await scene.wait(1.0)
	await scene.say(after)
	if take == _take:
		_finish()


func _join_talk(anims: String, behind: float, side: int, glow: Color) -> void:
	var at := clampf(hero.global_position.x - side * behind, arena_left + 30.0, arena_right - 30.0)
	_crew.append(CrewCameo.drop_in(get_parent(), anims, Vector2(at, floor_y), side, glow))


func _finish() -> void:
	scene.release()
	hero._invulnerable = 1.0
	Party.mark(AstralSight.MARK)
	Party.mark(mark_id)
	if lore_id != &"":
		Party.discover_lore(lore_id)
	for c: Variant in _crew:
		if is_instance_valid(c):
			_walk_off(c)
	_open_arena()
	beaten.emit()


## The others go on ahead.
func _walk_off(who: CrewCameo) -> void:
	who.facing = 1
	who.play(&"run")
	SpriteSheet.keep_step(who.sprite, 260.0)
	var far := arena_right + 40.0
	var t := who.create_tween()
	t.tween_property(who, ^"position:x", far, maxf((far - who.position.x) / 260.0, 0.1))
	t.tween_callback(who.queue_free)


func _clear_fight() -> void:
	refrain_left = 0.0
	_pulse = -1.0
	if is_inside_tree():
		_clear_shots()
	for node: Variant in [cantor, astrella] + _allies + bells + _crew:
		if is_instance_valid(node):
			node.queue_free()
	_allies.clear()
	bells.clear()
	_crew.clear()
	cantor = null
	astrella = null
	StoryCaption.hush(get_tree())


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3


func _draw() -> void:
	var at := Vector2(middle(), floor_y - 90.0) - global_position
	if _pulse >= 0.0:
		var r := _pulse * 1100.0
		for k in 3:
			draw_arc(at, maxf(r - k * 26.0, 1.0), 0.0, TAU, 64, Color(SIPHON, (0.8 - k * 0.22) * (1.0 - _pulse / 0.8)), 6.0 - k)
	if refrain_left > 0.0 and is_instance_valid(cantor):
		# Rings closing in on the altar: how long is left.
		var t := refrain_left / (refrain_time if phase == 1 else refrain_time_2)
		draw_arc(at, 40.0 + 300.0 * t, 0.0, TAU, 64, Color(SIPHON, 0.35 + 0.5 * (1.0 - t)), 2.0)
		draw_arc(at, 40.0, 0.0, TAU, 40, Color(1, 0.95, 1.0, 0.7), 1.0)
