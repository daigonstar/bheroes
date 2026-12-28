extends Node
## Plays the boss fights with two bots and prints how each fight went, to help
## tune how hard a boss is. It is not a test: nothing passes or fails.
##
##   masher   walks up and mashes attack, never defends. Should lose.
##   player   reads most wind-ups and parries, jumps or dodges them, hits back
##            in the openings, and misses some. Should win, but not every time.
##
## Run (bosses: escort captain cantor ignis shirane shepherd tailor tam ten chrono):
##   godot --headless --path . --fixed-fps 60 res://tools/godot/boss_bench.tscn -- captain player 5
## The last number is how many fights. Add a second number to set the bot's
## skill from 0 to 1 (0.75 if left out).

const STAGES := {
	"escort": "cinder_ward", "captain": "ward7", "cantor": "flooded_metro",
	"ignis": "dock19", "shirane": "city_centre", "chrono": "ward3",
	"shepherd": "cinder_ward", "tailor": "ward7", "tam": "ward7", "ten": "city_centre",
}
## Fights that aren't their stage's own boss: the node, once the stage is up.
const ELSEWHERE := {"shepherd": ^"Shepherd", "tailor": ^"TailorFight", "tam": ^"TamFight", "ten": ^"TenFight"}
## The level and gear someone who looks around a bit has by then.
const KIT := {
	"escort": [4, &"gale_katana", &"ward_coat", &"runner_visor", &"surge_coil", &""],
	"captain": [6, &"redline_katana", &"ward_coat", &"watcher_lens", &"aegis_shard", &"cedar_tag"],
	"cantor": [8, &"redline_katana", &"conductors_coat", &"oath_mask", &"circuit_breaker", &"cedar_tag"],
	"ignis": [10, &"stillwater_katana", &"stevedore_coat", &"mirror_mask", &"circuit_breaker", &"cedar_tag"],
	"shepherd": [11, &"redline_katana", &"conductors_coat", &"oath_mask", &"circuit_breaker", &"cedar_tag"],
	"tailor": [11, &"redline_katana", &"conductors_coat", &"oath_mask", &"circuit_breaker", &"cedar_tag"],
	"tam": [11, &"redline_katana", &"conductors_coat", &"oath_mask", &"circuit_breaker", &"cedar_tag"],
	"ten": [12, &"tide_cutter", &"stevedore_coat", &"oath_mask", &"knocking_stone", &"cedar_tag"],
	"shirane": [12, &"tide_cutter", &"stevedore_coat", &"oath_mask", &"knocking_stone", &"cedar_tag"],
	"chrono": [14, &"tide_cutter", &"directors_coat", &"oath_mask", &"knocking_stone", &"cedar_tag"],
}
const REACTION := 0.24
const TIME_LIMIT := 420.0

var hero: HeroController
var input := ScriptedInput.new()
var skill := 0.75
var masher := false

var _fight: StageBoss
var _clock := 0.0
var _lost := false
var _seen: EnemyMove
var _will_defend := false
var _guard_left := 0.0
var _tap_clock := 0.0
var _bolts := {}
var _dealt := {}
var _blows := {}
var _spent := {}
var _boss_hp := -1
var _holds_back := -1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var who: String = args[0] if args.size() > 0 else "captain"
	masher = args.size() > 1 and args[1] == "masher"
	var rounds := int(args[2]) if args.size() > 2 else 3
	skill = float(args[3]) if args.size() > 3 else 0.75
	for i in rounds:
		seed(1000 + i)
		await _one(who, i)
	Engine.time_scale = 1.0
	Sfx.stop_all()
	get_tree().quit()


func _one(who: String, round_no: int) -> void:
	Party.start_over()
	if who != "escort":
		Party.join(&"sakura")
	if who in ["tailor", "tam"]:  # Kuro's side mission
		Party.join(&"kuro")
		Party.set_pair([&"renji", &"kuro"] as Array[StringName])
	if who == "ten":  # Volt's
		Party.join(&"volt")
		Party.cleared_missions.append(&"city_centre")
		Party.set_pair([&"renji", &"volt"] as Array[StringName])
	var kit: Array = KIT[who]
	for h in Party.roster:
		Party.levels[h.id] = kit[0]
	for id: StringName in kit.slice(1):
		if id != &"":
			Party.give(id, false)
	Party.equip(&"renji", &"weapon", kit[1])
	for k in 4:
		if kit[2 + k] != &"":
			Party.equip(&"renji", [&"body", &"head", &"acc1", &"acc2"][k], kit[2 + k])
	Party.restore_hp()
	var level: CinderWardLevel = load("res://scenes/levels/%s.tscn" % STAGES[who]).instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	_fight = level.boss
	for e in get_tree().get_nodes_in_group(&"cinder_enemy"):
		e.queue_free()
	await get_tree().physics_frame
	if ELSEWHERE.has(who):
		_fight = level.get_node(ELSEWHERE[who])
	_fight.introduced = true
	if _fight is TailorFight:  # only the fighting
		_fight._heard = {0: true, 1: true, 2: true, 3: true}
	hero.global_position = Vector2(_fight.trigger_x + 10.0, _fight.floor_y)
	if ELSEWHERE.has(who):
		level._inside_building = true
		level._enter_area(level.area_at(hero.global_position), hero.global_position)
	level.camera.snap_to_target()
	_clock = 0.0
	_lost = false
	var hurt := [0]
	var taken := [0]
	var last_hp := {}
	for h in Party.roster:
		last_hp[h.id] = Party.get_hp(h.id)
	var count := func(id: StringName, hp: int, _m: int) -> void:
		if hp < last_hp.get(id, 0):
			hurt[0] += 1
			taken[0] += last_hp[id] - hp
		last_hp[id] = hp
	Party.hp_changed.connect(count)
	hero.died.connect(func() -> void: _lost = true)
	for i in 3:  # the fight tops the tonics up as it starts
		await get_tree().physics_frame
	var start := Party.supplies.duplicate()
	while not _lost and _fight.phase != 3 and _clock < TIME_LIMIT:
		await get_tree().physics_frame
		# Hit-stop runs on the wall clock, which means nothing at this speed.
		GameFeel._hitstop_until_ms = 0
		Engine.time_scale = 1.0
		_clock += 1.0 / 60.0
		_drive(1.0 / 60.0)
		_tally()
	var used := 0
	for id: StringName in start:
		used += int(start[id]) - int(Party.supplies.get(id, 0))
	var standing := Party.roster.filter(func(h: HeroData) -> bool: return Party.get_hp(h.id) > 0).size()
	var left := ""
	if _fight.phase != 3:
		left = "  boss at %d%% in phase %d" % [100 * _fight.bar.value / maxi(_fight.bar.max_value, 1), _fight.phase]
	print("%s %s #%d: %s after %ds, hit %d times for %d, %d heroes standing (%d HP each), %d items used%s" % [
		who, "masher" if masher else "player %.2f" % skill, round_no + 1,
		"WON" if _fight.phase == 3 else ("LOST" if _lost else "TIMED OUT"), int(_clock), hurt[0], taken[0], standing, Party.max_hp_of(&"renji"), used, left])
	print("    seconds / hits / damage by boss state: ", ", ".join(_spent.keys().map(func(k: String) -> String:
		return "%s %.0f/%d/%d" % [k, _spent[k] / 60.0, _blows.get(k, 0), _dealt.get(k, 0)])))
	_dealt.clear()
	_blows.clear()
	_spent.clear()
	_boss_hp = -1
	Party.hp_changed.disconnect(count)
	input.axis = 0.0
	input.held.clear()
	level.queue_free()
	for i in 5:
		await get_tree().physics_frame


## What the boss was doing when it lost health.
func _tally() -> void:
	var boss := _fight.bar._tracked
	if not is_instance_valid(boss):
		return
	var doing: String = Enemy.State.keys()[boss.state]
	_spent[doing] = _spent.get(doing, 0) + 1
	if _boss_hp > boss.hp:
		_dealt[doing] = _dealt.get(doing, 0) + _boss_hp - boss.hp
		_blows[doing] = _blows.get(doing, 0) + 1
	_boss_hp = boss.hp


# ------------------------------------------------------------------ the bots

func _drive(delta: float) -> void:
	_tap_clock -= delta
	_guard_left -= delta
	input.axis = 0.0
	if _guard_left <= 0.0:
		input.release(&"guard")
	input.release(&"move_up")
	if hero.state in [HeroController.State.DEAD, HeroController.State.HURT, HeroController.State.KNOCKDOWN]:
		return
	if hero.hp < Party.max_hp_of(hero.hero.id) * 0.35 and hero.state == HeroController.State.MOVE and _tap_clock <= 0.0:
		for id: StringName in Party.supplies:
			if Party.supplies[id] > 0 and id != &"phoenix_ampoule":
				Party.quick_item = id
				input.tap(&"use_item")
				_tap_clock = 0.8
				return
	if not masher and _defend():
		return
	var target := _pick_target()
	if target == Vector2.INF or _guard_left > 0.0:
		return
	if _fight is TamFight and not masher:  # hitting him is no use
		if absf(target.x - hero.global_position.x) > 90.0:
			input.axis = signf(target.x - hero.global_position.x)
		return
	_attack(target)


func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and e.state != Enemy.State.DEAD and absf(e.global_position.y - hero.global_position.y) < 260.0 \
				and e.global_position.x > _fight.arena_left - 40.0 and e.global_position.x < _fight.arena_right + 40.0:
			if best == null or _far(e) < _far(best):
				best = e
	return best


func _far(n: Node2D) -> float:
	return n.global_position.distance_to(hero.global_position)


## Where to swing: whatever the fight wants hit first, then the nearest enemy.
func _pick_target() -> Vector2:
	if not masher and _fight is ShepherdFight:
		for h: ShepherdHook in _fight.hooks:
			if is_instance_valid(h):
				return h.global_position + Vector2(0, -8)
	if not masher:
		for n in _fight.get_parent().get_children():
			if n is ChoirBell and n.ringing:
				return n.global_position + Vector2(0, -40)
		if _fight is ClinicDirectorFight and is_instance_valid(_fight.director) and _fight.director.fed:
			var best := Vector2.INF
			for c in _fight.couplings:
				if c.whole and (best == Vector2.INF or absf(c.global_position.x - hero.global_position.x) < absf(best.x - hero.global_position.x)):
					best = c.global_position
			if best != Vector2.INF:
				return best
	elif randf() < 0.0:
		return Vector2.INF
	if _fight is ArchonEscort and is_instance_valid(_fight.van) and _fight.phase == 1:
		var near := _nearest_enemy()
		if near and _far(near) < 70.0:
			return near.global_position + Vector2(0, -30)
		var van: MagVan = _fight.van
		return van.global_position + van._projector_local() + Vector2(0, -20)
	var e := _nearest_enemy()
	if masher and _fight is ClinicDirectorFight and _fight.director and _fight.director.fed and fmod(_clock, 8.0) < 4.0:
		for c in _fight.couplings:
			if c.whole:
				return c.global_position
	return e.global_position + Vector2(0, -36) if e else Vector2.INF


func _attack(at: Vector2) -> void:
	var dx := at.x - hero.global_position.x
	var up := hero.global_position.y - at.y
	var dir := 1.0 if dx > 0.0 else -1.0
	if hero.state != HeroController.State.MOVE and hero.state != HeroController.State.ATTACK:
		if hero.state == HeroController.State.ACTION and hero._counter_time > 0.0:
			input.tap(&"attack_light")
		return
	if up > (78.0 if hero.is_on_floor() else 52.0) and absf(dx) < 60.0:
		if hero.is_on_floor():
			input.press(&"jump")
		elif hero.velocity.y > -160.0 and _tap_clock <= 0.0:
			input.tap(&"attack_light")
			_tap_clock = 0.2
		input.axis = dir if absf(dx) > 20.0 else 0.0
		return
	input.release(&"jump")
	if absf(dx) > 48.0:
		input.axis = dir
		return
	if hero.facing != int(dir) and absf(dx) > 4.0:
		input.axis = dir
		return
	var foe := _nearest_enemy()
	var open := masher or foe == null or foe.state in [Enemy.State.RECOVER, Enemy.State.STAGGER, Enemy.State.HURT, Enemy.State.LAUNCHED, Enemy.State.DOWN] \
		or foe.current_move == null
	if not open or _tap_clock > 0.0:
		return
	# Somebody who has learned the boss stops before it has had enough.
	if not masher and foe is BossBody and foe.reads.strain() >= 0.6 and foe.state != Enemy.State.STAGGER and foe.weak_left <= 0.0:
		if _holds_back < 0:
			_holds_back = 1 if randf() < skill else 0
		if _holds_back == 1:
			return
	else:
		_holds_back = -1
	_tap_clock = 0.14
	# The player keeps a full meter for when the boss reels or is wide open.
	if hero.ember >= HeroController.EMBER_MAX and (masher or not foe is BossBody or foe.is_broken() or foe.weak_left > 0.0 or foe.desperate):
		input.tap(&"super")
	elif foe and absf(at.x - foe.global_position.x) > 1.0:  # a bell, a cable or a hook
		input.tap(&"attack_light")
	elif (foe and foe.aegis_up() and not masher) or randf() < 0.2:
		input.tap(&"attack_heavy")
	else:
		input.tap(&"attack_light")


## Parry, jump or dodge what is coming. True while busy with it.
func _defend() -> bool:
	if hero.state not in [HeroController.State.MOVE, HeroController.State.GUARD]:
		return false
	var me := hero.global_position
	for n in _fight.get_parent().get_children():
		if n is Bolt:
			var dx: float = me.x - n.global_position.x
			if signf(dx) != signf(n.velocity.x) or absf(n.velocity.x) < 10.0:
				continue
			var t := absf(dx) / absf(n.velocity.x)
			if t > 0.22 or absf(n.global_position.y - me.y) > 90.0:
				continue
			if not _bolts.has(n.get_instance_id()):
				_bolts[n.get_instance_id()] = randf() < skill
			if _bolts[n.get_instance_id()]:
				if n.ground:
					if hero.is_on_floor():
						input.press(&"jump")
					return true
				_guard(n.global_position.x, 0.2)
				return true
	if _fight is ArchonEscort and is_instance_valid(_fight.van) and _fight.van.mode == MagVan.Mode.RAM:
		var gap: float = absf(_fight.van.global_position.x - me.x) - 90.0
		if gap > 0.0 and gap < 60.0 and signf(me.x - _fight.van.global_position.x) == _fight.van.dir and me.y > _fight.floor_y - 30.0:
			input.press(&"jump")
			return true
	for s: StrikeLine in get_tree().get_nodes_in_group(&"strike_line"):
		var t := s.wait - s._age
		var near := Geometry2D.get_closest_point_to_segment(me + Vector2(0, -28), s.global_position, s.global_position + s.dir * s.length)
		if t < 0.16 and absf(near.x - me.x) < 24.0:
			if not _bolts.has(s.get_instance_id()):
				_bolts[s.get_instance_id()] = randf() < skill
			if _bolts[s.get_instance_id()]:
				input.axis = hero.facing
				input.tap(&"dodge")
				return true
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if not e is Enemy or e.state not in [Enemy.State.WINDUP, Enemy.State.ATTACK] or e.current_move == null:
			continue
		var m: EnemyMove = e.current_move
		if not m.hitbox.has_area():
			continue
		var gap := maxf(absf(e.global_position.x - me.x) - m.hitbox.end.x, 0.0)
		var travel := gap / m.lunge if m.lunge > 0.0 else (0.0 if gap <= 0.0 else 9.0)
		var left: float = (m.windup - e._state_time if e.state == Enemy.State.WINDUP else 0.0) + travel
		if left > 0.6:
			continue
		if _seen != m:
			_seen = m
			# Quick ones are harder to read.
			_will_defend = randf() < skill * clampf(m.windup / (REACTION + 0.12), 0.25, 1.0)
		if not _will_defend:
			continue
		if m.unblockable:
			if left < 0.14:
				input.axis = signf(e.global_position.x - me.x)
				input.tap(&"dodge")
			return true
		if left < 0.1:
			_guard(e.global_position.x, m.active + 0.12)
			return true
		if left < REACTION:
			return true  # hands off attack, wait for it
	return false


func _guard(from_x: float, time: float) -> void:
	var dir := 1 if from_x > hero.global_position.x else -1
	if hero.facing != dir and hero.state == HeroController.State.MOVE:
		hero.facing = dir
	if _guard_left <= 0.0:
		input.press(&"guard")
	_guard_left = maxf(_guard_left, time)
