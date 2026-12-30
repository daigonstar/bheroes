class_name RelayCaptainFight
extends StageBoss
## The fight for the Ward-7 relay (Chapter 2, "Blossoms in the Ash").
## Phase 1: the captain alone. Phase 2, at half health: he overclocks, two
## samurai come over the edge and the rail-lance on the mast starts taking
## shots. Kuro drops one samurai; Volt burns out the lance, which staggers the
## captain and opens him up. Both leave again until it's over. If the party falls
## before Volt has come it starts over; after that, from there.

const CAPTAIN_SCENE := preload("res://scenes/enemies/relay_captain.tscn")
const SAMURAI_SCENE := preload("res://scenes/enemies/red_samurai.tscn")
const LANCE_MODEL := "res://assets/3d/ward7/kit/rail_lance.glb"
const KURO := "res://assets/heroes/kuro/anims.json"
const JOINS := "res://scenes/story/volt_joins.tscn"
const VOLT := "res://assets/heroes/volt/anims.json"
## Where Volt's beam starts in their arrival scene, from the arena's left end.
const VOLT_BEAM := Vector2(406, -160)
const CYAN := Color(0.35, 0.95, 1.0)
const RED := Color(1.0, 0.35, 0.3)
const KURO_RIM := Color(0.78, 0.66, 1.0)
const PX_PER_M := 40.0
const AIM_TIME := 1.3
const LOCK_TIME := 0.35
## The captain can't be beaten past this share of health before Volt has come. If
## he gets there first, Volt comes at once.
const VOLT_BY := 0.25
## How long Kuro and Volt stay once they've done their part.
const LINGER := 1.4

## Shots the rail-lance gets before Volt ends it.
@export var lance_shots := 3
@export var lance_interval := 2.6
## Said over the captain's entrance, with stage directions (see StoryScene).
@export var meeting := PackedStringArray([
	"@camera 780 -30 1.5", "@wait 1.6",
	"CAPTAIN: Scavengers. Off my roof.",
	"@camera 420 0 0.8", "RENJI: That's a Broken Skulls stance.",
	"@camera 700 0 0.8", "CAPTAIN: Bought and paid for. The clan wasn't using it."])
@export_dir var texture_dir := "res://assets/textures/ward7"

var captain: RelayCaptain
var kuro: CrewCameo
var volt: CrewCameo
var lance_alive := false
var shots_fired := 0

var _blades: Array[RedSamurai] = []
var _lance_clock := 0.0
var _aim := Vector2.LEFT
var _lance_model: Node3D
var _kuro_came := false


func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, p_wreck: CollisionObject2D = null) -> void:
	super.setup(p_hero, p_camera, p_set_root, p_wreck)
	if set_root and ResourceLoader.exists(LANCE_MODEL):
		var dressed := Ps1Set.new()
		dressed.own_textures = texture_dir
		dressed.add_child((load(LANCE_MODEL) as PackedScene).instantiate())
		set_root.add_child(dressed)
		var at := lance_point()
		dressed.position = Vector3(at.x / PX_PER_M, -at.y / PX_PER_M, 0.0)
		_lance_model = dressed


## The rail-lance's muzzle, high on the right.
func lance_point() -> Vector2:
	return Vector2(arena_right - 30.0, floor_y - 150.0)


func _begin_fight() -> void:
	captain = CAPTAIN_SCENE.instantiate() as RelayCaptain
	captain.position = Vector2(arena_right - 200.0, floor_y)
	captain.facing = -1
	captain.frozen = true
	captain.arena = Vector2(arena_left, arena_right)
	captain.waits_at = VOLT_BY
	get_parent().add_child(captain)
	captain.overclocked.connect(_on_overclocked)
	captain.defeated.connect(_on_captain_defeated)


## Volt has been: no lance, no samurai, and the captain burning.
func _pick_up() -> void:
	phase = 2
	captain.hp = ceili(captain.max_hp * part_health)
	captain.waits_at = 0.0
	captain.turned = true
	captain.burn_reflexes()
	shots_fired = lance_shots
	if _lance_model:
		_lance_model.visible = false


func _entrance() -> void:
	await scene.perform(meeting)


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	captain.frozen = false
	bar.show_boss(boss_title, boss_subtitle, captain.max_hp, captain.max_hp)
	bar.notch(PackedFloat32Array([0.55, 0.25]))
	watch(captain)


func _on_overclocked() -> void:
	phase = 2
	var take := _take
	for side in [-1, 1]:
		var s := SAMURAI_SCENE.instantiate() as RedSamurai
		s.position = Vector2(clampf(captain.global_position.x + side * 190.0, arena_left + 60.0, arena_right - 60.0), floor_y - 170.0)
		s.sight_range = 900.0
		s.xp_reward = 15
		s.credit_reward = 0
		s.supply_drop_mult = 3.0
		get_parent().add_child(s)
		_blades.append(s)
	phase_changed.emit(2)
	lance_alive = true
	shots_fired = 0
	_lance_clock = 0.0
	await get_tree().create_timer(2.2, false).timeout
	if take == _take and phase == 2:
		_kuro_arrives()


## Kuro takes one of the samurai from behind.
func _kuro_arrives() -> void:
	if Party.in_pair(&"kuro"):
		return  # back here with Kuro along: he's busy already
	var take := _take
	var mark: RedSamurai = null
	for s in _blades:
		if is_instance_valid(s) and s.state != Enemy.State.DEAD:
			mark = s
	var x := mark.global_position.x if mark else (arena_left + arena_right) / 2.0
	x = clampf(x - 34.0, arena_left + 40.0, arena_right - 40.0)
	kuro = CrewCameo.drop_in(get_parent(), KURO, Vector2(x, floor_y), 1, KURO_RIM)
	StoryCaption.say(get_tree(), ["KURO: Still loud. This one is mine."])
	while is_instance_valid(kuro) and not kuro.has_landed():
		await get_tree().physics_frame
	if take != _take or not is_instance_valid(kuro):
		return
	kuro.play(&"heavy")
	Sfx.play_at(&"swing_heavy", kuro.global_position)
	AttackFx.impact(get_parent(), kuro.global_position + Vector2(30, -34), Color(0.7, 0.55, 1.0), 26, 1)
	if is_instance_valid(mark) and mark.state != Enemy.State.DEAD:
		var hit := HitInfo.new()
		hit.damage = 999
		hit.facing = 1
		hit.knockback = Vector2(220, -200)
		hit.breaks_aegis = true
		hit.source = kuro
		mark.take_hit(hit)
	await get_tree().create_timer(0.7, false).timeout
	if take == _take and is_instance_valid(kuro):
		_kuro_came = true
		kuro.play(&"idle")
		_send_off(kuro)


## Back over the edge, unless the fight ends first: then they stay to talk.
func _send_off(who: CrewCameo) -> void:
	await get_tree().create_timer(LINGER, false).timeout
	if phase != 2 or not is_instance_valid(who) or who.is_queued_for_deletion():
		return
	if who == kuro:
		kuro = null
	elif who == volt:
		volt = null
	who.leave()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	# A scene puts everybody on stage itself, and the last one sends them home.
	for who: Variant in [kuro, volt]:
		if is_instance_valid(who):
			who.visible = not StoryScene.showing
			if phase == 3 and Party.has_mark(&"ward7_relay_talk"):
				who.queue_free()
	if phase == 2 and lance_alive:
		if captain.hp <= captain.lowest_hp() and _kuro_is_here():
			_volt_arrives()
		else:
			_run_lance(delta)
	queue_redraw()


func _kuro_is_here() -> bool:
	return Party.in_pair(&"kuro") or _kuro_came


func _run_lance(delta: float) -> void:
	_lance_clock += delta
	var t := _lance_clock - lance_interval
	if t < 0.0:
		return
	if t < AIM_TIME - LOCK_TIME and hero:
		_aim = (hero.global_position + Vector2(0, -28) - lance_point()).normalized()
	if t >= AIM_TIME - LOCK_TIME and shots_fired >= lance_shots - 1:
		_volt_arrives()
	elif t >= AIM_TIME:
		_lance_clock = 0.0
		shots_fired += 1
		RailBeam.fire(get_parent(), lance_point(), _aim, 1200.0, null, 18, RED, 0.6)


## Volt takes the rail-lance off the mast. The first time that's a scene of its
## own (scenes/story/volt_joins.tscn), started as the last shot locks on.
func _volt_arrives() -> void:
	lance_alive = false
	shots_fired = lance_shots
	captain.waits_at = 0.0
	var take := _take
	if Party.in_pair(&"volt"):  # back here with Volt along
		StoryCaption.say(get_tree(), ["VOLT: I remember this lance."])
		_burn_lance(hero.global_position + Vector2(0, -40))
		_volt_has_come()
		return
	if Party.has_mark(&"volt_joined") or not ResourceLoader.exists(JOINS):
		var again := Party.has_mark(&"volt_joined")
		Party.join(&"volt")
		volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(arena_left + 70.0, floor_y), 1, CYAN)
		StoryCaption.say(get_tree(), ["VOLT: Repeating shot. Hold still." if again else "VOLT: Remain still. You are in my line of fire."])
		while is_instance_valid(volt) and not volt.has_landed():
			await get_tree().physics_frame
		if take != _take or not is_instance_valid(volt):
			return
		volt.play(&"plasma_beam")
		await get_tree().create_timer(0.35, false).timeout
		if take != _take or not is_instance_valid(volt):
			return
		_burn_lance(volt.global_position + Vector2(26, -40))
		await get_tree().create_timer(0.8, false).timeout
	else:
		clear_shots()
		var joins := (load(JOINS) as PackedScene).instantiate() as StoryScene
		joins.position = Vector2(arena_left, floor_y)
		get_parent().add_child(joins)
		# He has to be where the scene leaves him when the two swap back.
		captain.global_position = Vector2(arena_left + 850.0, floor_y)
		captain.velocity = Vector2.ZERO
		captain.facing = -1
		joins.cue.connect(func(what: StringName) -> void:
			if what == &"beam":
				_burn_lance(Vector2(arena_left, floor_y) + VOLT_BEAM))
		await joins.play(hero)
		joins.queue_free()
		Party.join(&"volt")
		if take != _take:
			return
		if _lance_model and _lance_model.visible:
			_burn_lance(Vector2(arena_left, floor_y) + VOLT_BEAM)
		volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(arena_left + 660.0, floor_y), 1, CYAN)
		volt.position.y = floor_y
		if is_instance_valid(kuro):
			kuro.position = Vector2(arena_left + 590.0, floor_y)
	if take == _take:
		_volt_has_come()
		if is_instance_valid(volt):
			volt.play(&"idle")
			_send_off(volt)


func _volt_has_come() -> void:
	if phase == 2 and is_instance_valid(captain):
		reach(1, float(captain.hp) / captain.max_hp)


## The Plasma Beam: the lance is gone, and the captain has to look.
func _burn_lance(from: Vector2) -> void:
	RailBeam.fire(get_parent(), from, (lance_point() - from).normalized(), from.distance_to(lance_point()), null, 0, CYAN)
	AttackFx.impact(get_parent(), lance_point(), CYAN, 60)
	Sfx.play(&"van_destroyed")
	GameFeel.shake(5.0, 0.4)
	if _lance_model:
		_lance_model.visible = false
	if is_instance_valid(captain) and captain.state != Enemy.State.DEAD:
		captain.stagger(3.0)


func _on_captain_defeated(_e: Node) -> void:
	phase = 3
	lance_alive = false
	bar.say("RELAY UNGUARDED")
	for s in _blades:
		if is_instance_valid(s) and s.state != Enemy.State.DEAD:
			s.passive = true
			s.stagger(2.0)
	StoryCaption.hush(get_tree())
	# Whoever hadn't turned up yet does now: the scene needs all four.
	if not is_instance_valid(kuro) and not Party.in_pair(&"kuro"):
		kuro = CrewCameo.drop_in(get_parent(), KURO, Vector2(arena_right - 140.0, floor_y), -1, KURO_RIM)
	if not is_instance_valid(volt) and not Party.in_pair(&"volt"):
		volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(arena_left + 70.0, floor_y), 1, CYAN)
		if _lance_model:
			_lance_model.visible = false
	StoryCaption.say(get_tree(), [
		"KURO: Six of them were running stolen Broken Skull implants. Now none are.",
		"SAKURA: You could have waited for us, you know.",
		"KURO: I did. You're slow.",
		"VOLT: Subject Kuro: 98.4 percent combat efficiency, 0.0 percent social cooperation. Acceptable.",
		"KURO: Stay out of my line of fire.",
		"VOLT: Already calculated.",
	])
	await get_tree().create_timer(2.5, false).timeout
	bar.visible = false
	_open_arena()
	beaten.emit()


func _clear_fight() -> void:
	lance_alive = false
	_kuro_came = false
	for node in [captain, kuro, volt] + _blades:
		if is_instance_valid(node):
			node.queue_free()
	_blades.clear()
	captain = null
	kuro = null
	volt = null
	if _lance_model:
		_lance_model.visible = true
	StoryCaption.hush(get_tree(), true)


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3
	if _lance_model:
		_lance_model.visible = false


func _draw() -> void:
	var t := _lance_clock - lance_interval
	if phase != 2 or not lance_alive or t < 0.0:
		return
	var locked := t >= AIM_TIME - LOCK_TIME
	var from := lance_point()
	var end := RailBeam.end_point(self, from, _aim, 1200.0)
	draw_line(from - global_position, end - global_position, Color(RED, 0.95 if locked else 0.4), 2.0 if locked else 1.0)
	draw_circle(from - global_position, 2.0 + 4.0 * t / AIM_TIME, Color(RED, 0.85))
