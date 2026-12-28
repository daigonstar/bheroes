extends Node
## Headless test of what rewards a player for reading a fight: the bonus after a
## parry, critical hits, backstabs, supers, each boss's weak point, the finisher
## on a reeling boss, the partner jumping in, Lantern's hint, and the second half
## that comes with the chorus. Run:
##   godot --headless --path . --fixed-fps 60 res://tests/weakness_test.tscn

## Every stage boss, and the seconds its fight says the choruses start.
const STAGES := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]

var failures: Array[String] = []
var level: CinderWardLevel
var hero: HeroController
var fight: StageBoss
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	HeroController.crits = false
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func until(cond: Callable, limit: int) -> bool:
	for i in limit:
		await get_tree().physics_frame
		if cond.call():
			return true
	return false


func hit(damage: int, props := {}) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.source = hero
	h.facing = 1
	for key: String in props:
		h.set(key, props[key])
	return h


func _run() -> void:
	print("Weakness test")
	_song_rules()
	for stage: String in STAGES:
		await _open(stage)
		check(fight.choruses.size() >= 2 and fight.choruses[0] > fight.song_kicks_in, "%s: the song's choruses are marked" % stage)
		check(not fight.weakness_hint.is_empty() and fight.weakness_hint[0].begins_with("LANTERN"), "%s: Lantern has a hint" % stage)
		match stage:
			"cinder_ward":
				await _sergeant()
			"ward7":
				await _captain()
				await _hero_bonuses()
			"flooded_metro":
				await _cantor()
			"dock19":
				await _ignis()
			"city_centre":
				await _shirane()
			"ward3":
				await _chrono()
		level.queue_free()
		await frames(5)
	HeroController.crits = true
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func _song_rules() -> void:
	var at := PackedFloat32Array([50.0, 100.0])
	check(is_equal_approx(BossCues.next_chorus(at, 20.0, 2.0), 48.0), "the song jumps to just before the next chorus")
	check(is_equal_approx(BossCues.next_chorus(at, 60.0, 2.0), 98.0), "and to the second one if the first is over")
	check(is_equal_approx(BossCues.next_chorus(at, 180.0, 2.0), 98.0), "late in the song it has the last chorus again")
	check(BossCues.next_chorus(PackedFloat32Array(), 20.0, 2.0) < 0.0, "a song without marks is left alone")


func _open(stage: String) -> void:
	Party.start_over()
	Party.join(&"sakura")
	level = load("res://scenes/levels/%s.tscn" % stage).instantiate()
	add_child(level)
	hero = level.hero
	hero.input = input
	fight = level.boss
	for e in get_tree().get_nodes_in_group(&"cinder_enemy"):
		e.queue_free()
	await frames(2)
	fight.introduced = true
	hero.global_position = Vector2(fight.trigger_x + 20.0, fight.floor_y)
	await frames(8)
	hero._invulnerable = 9999.0


## Standing there, not about to do anything.
func calm(boss: BossBody) -> void:
	boss._queue.clear()
	boss.current_move = null
	boss.weak_left = 0.0
	boss.state = Enemy.State.IDLE
	boss.poise = boss.poise_max
	boss._cooldown = 99.0
	boss.velocity = Vector2.ZERO


func lost(boss: BossBody, h: HitInfo) -> int:
	var before := boss.hp
	boss.take_hit(h)
	return before - boss.hp


## Let a move play out with nobody near enough to be hit.
func whiff(boss: BossBody, move: EnemyMove) -> bool:
	calm(boss)
	hero.global_position.x = boss.global_position.x + (-1.0 if boss.global_position.x > (fight.arena_left + fight.arena_right) / 2.0 else 1.0) * 330.0
	boss.start_move(move)
	return await until(func() -> bool: return boss.weak_left > 0.0, 200)


func _captain() -> void:
	var boss := (fight as RelayCaptainFight).captain
	await until(func() -> bool: return not boss.frozen, 200)
	check(await whiff(boss, boss._cleave), "captain: a cleave that hits nobody is stuck in the roof")
	check(boss.state == Enemy.State.RECOVER and boss.current_move.recovery >= 1.5, "and he stays there")
	hero._set_ember(0.0)
	check(lost(boss, hit(40)) == 60 and hero.ember > 0.0, "a hit on the weak point does half as much again and charges the super")
	# A cleave that lands leaves nothing open.
	calm(boss)
	boss.start_move(boss._cleave)
	await until(func() -> bool: return boss.state == Enemy.State.ATTACK, 200)
	boss._landed = true
	await until(func() -> bool: return boss.state == Enemy.State.RECOVER, 60)
	await frames(3)
	check(boss.weak_left <= 0.0, "one that lands is not")
	# Reeling, the partner and the finisher.
	calm(boss)
	hero.global_position.x = boss.global_position.x - 90.0
	var hp := boss.hp
	boss.wear_poise(999.0)
	check(boss.is_broken(), "a full stagger bar: he reels")
	check(await until(func() -> bool: return is_instance_valid(fight.cues.partner), 10), "and the partner is on the way")
	check(await until(func() -> bool: return boss.hp < hp, 90), "who lands a hit (%d)" % (hp - boss.hp))
	calm(boss)
	var plain := lost(boss, hit(200, {"is_super": true}))
	calm(boss)
	boss.wear_poise(999.0)
	var big := lost(boss, hit(200, {"is_super": true}))
	check(plain == 200 and big >= roundi(plain * 1.7), "a super on a reeling boss is a finisher (%d, not %d)" % [big, plain])
	check(not boss.is_broken(), "one for each time he reels")
	calm(boss)
	check(lost(boss, hit(9000, {"is_super": true})) <= boss.max_hp * boss.super_most + 1, "no super takes more than its share")
	# The hint.
	fight.cues._hinted = false
	fight.cues._clock = BossCues.HINT_AFTER
	StoryCaption.heard.clear()
	await until(func() -> bool: return not StoryCaption.heard.is_empty(), 60)
	check(not StoryCaption.heard.is_empty() and String(StoryCaption.heard[0].who).begins_with("LANTERN"), "Lantern says what to look for")
	# Halfway.
	calm(boss)
	boss._cooldown = 0.0
	var cue := [-1.0]
	fight.music_cue.connect(func(from: float) -> void: cue[0] = from)
	boss.take_hit(hit(99999, {"backstab": true}))
	check(boss.hp == boss.lowest_hp() and boss.state != Enemy.State.DEAD, "nothing takes him past halfway before he has changed")
	check(await until(func() -> bool: return boss.turned, 60), "so he changes")
	check(fight.choruses.has(snappedf(cue[0] + boss.current_move.windup, 0.1)), "with the song on its way to the chorus (%.1f s)" % cue[0])
	check(await until(func() -> bool: return boss.current_move != null and boss.current_move.id == &"blossom", 300), "and straight away the roof gets his new move")
	var most := 0
	hero.global_position = Vector2((fight.arena_left + fight.arena_right) / 2.0, boss._floor())
	hero._invulnerable = 0.0
	for blade in (fight as RelayCaptainFight)._blades:  # the crossing on its own
		blade.frozen = true
		blade.global_position.y -= 4000.0
	(fight as RelayCaptainFight)._lance_clock = -99.0
	var health := hero.hp
	for i in 190:
		await frames(1)
		most = maxi(most, _read_the_lines(boss._floor()))
	input.held.clear()
	check(hero.hp == health and hero._invulnerable <= 0.0, "jump, duck, jump gets through his crossing unhurt")
	check(most >= 2 and boss._crossing == RelayCaptain.CROSSINGS - 1, "he crosses it three times and leaves lines behind")
	check(boss.global_position.x > fight.arena_left and boss.global_position.x < fight.arena_right, "without leaving the arena")
	boss.frozen = true
	StrikeLine.clear(get_tree())


## Plays the crossing as the guide says: over the low lines, under the high one,
## a quarter of a second ahead. Returns how many lines are waiting to land.
func _read_the_lines(ground: float) -> int:
	var lines := get_tree().get_nodes_in_group(&"strike_line")
	input.release(&"move_down")
	for line: StrikeLine in lines:
		var left := line.wait - line._age
		var high := ground - line.position.y > 30.0
		if high and left < 0.25:
			input.held[&"move_down"] = true
		elif not high and left < 0.25 and hero.is_on_floor():
			input.press(&"jump")
	if hero.velocity.y > 0.0:  # held to the top of the jump: a tap is only a hop
		input.release(&"jump")
	return lines.size()


func _hero_bonuses() -> void:
	var foe := (fight as RelayCaptainFight).captain
	var base := func() -> int:
		foe.frozen = true
		foe.state = Enemy.State.STAGGER
		foe._broken_poise = false
		foe.weak_left = 0.0
		foe.max_hp = 100000
		foe.hp = 100000
		var move := hero.hero.get_move(hero.hero.ground_light)
		hero.projectile_hits(move, Rect2(foe.global_position + Vector2(-20, -60), Vector2(40, 60)), [], 1)
		return 100000 - foe.hp
	hero.global_position = foe.global_position + Vector2(-40, 0)
	foe.facing = -1
	hero.edge = 0
	var plain: int = base.call()
	hero.edge = 1
	var once: int = base.call()
	hero.edge = 3
	var thrice: int = base.call()
	check(plain > 0 and once > plain and thrice > once, "every parry in a row makes hits stronger (%d, %d, %d)" % [plain, once, thrice])
	hero.edge = 0
	foe.facing = 1
	var behind: int = base.call()
	check(behind >= roundi(plain * 1.4), "a backstab does half as much again (%d, not %d)" % [behind, plain])
	foe.facing = -1
	HeroController.crits = true
	var chance := hero.hero.crit_chance
	hero.hero.crit_chance = 1.0
	var lucky: int = base.call()
	hero.hero.crit_chance = chance
	HeroController.crits = false
	check(lucky >= roundi(plain * 1.6), "a critical hit does 75%% more (%d)" % lucky)
	# The streak: a parry starts it, being hurt ends it.
	hero._invulnerable = 0.0
	hero._enter(HeroController.State.MOVE)
	await frames(5)
	hero._set_ember(0.0)
	input.press(&"guard")
	await frames(3)
	hero.take_hit(hit(10, {"facing": -hero.facing, "source": null}))
	check(hero.edge == 1 and hero.ember >= HeroController.EMBER_PER_PARRY, "a parry starts the bonus and fills the super")
	input.release(&"guard")
	await until(func() -> bool: return hero.state == HeroController.State.MOVE and hero._invulnerable <= 0.0, 200)
	hero.take_hit(hit(5, {"facing": -hero.facing, "source": null}))
	check(hero.edge == 0, "being hurt ends it")
	# Every hero's super, cut into the middle of a swing.
	for who: StringName in [&"renji", &"sakura", &"kuro", &"volt"]:
		Party.join(who)
		var pair: Array[StringName] = [who, &"renji" if who != &"renji" else &"sakura"]
		Party.set_pair(pair)
		Party.lead_with(who)
		hero._invulnerable = 0.0
		await until(func() -> bool: return hero.state == HeroController.State.MOVE and hero.is_on_floor(), 300)
		hero._set_ember(HeroController.EMBER_MAX)
		input.tap(&"attack_light")
		await frames(3)
		var swinging := hero.state == HeroController.State.ATTACK
		input.tap(&"super")
		await frames(3)
		var move := hero.current_attack
		check(swinging and move != null and move.id == hero.hero.super_move and move.power >= 4.0 and hero.ember == 0.0,
			"%s: the super cuts into a combo and hits hard" % who)
		await until(func() -> bool: return hero.state == HeroController.State.MOVE, 400)
	hero._invulnerable = 9999.0


func _sergeant() -> void:
	var escort := fight as ArchonEscort
	await until(func() -> bool: return escort.van != null and not escort.van.held, 300)
	var van := escort.van
	van.projector_hp = 0
	fight.phase = 2
	escort._sergeant_steps_out()
	await frames(2)
	var boss := escort.sergeant
	await until(func() -> bool: return not boss.frozen and boss.is_on_floor(), 200)
	check(await whiff(boss, boss._bash), "sergeant: a shield rush that hits nobody leaves the shield out of the way")
	await frames(1)
	check(not boss.aegis_up() and lost(boss, hit(20, {"facing": -boss.facing})) > 20, "hits from the front get past it")
	boss.frozen = true


func _cantor() -> void:
	var trap := fight as ChoirTrap
	await until(func() -> bool: return not trap.cantor.frozen, 200)
	calm(trap.cantor)
	trap.start_refrain()
	for bell in trap.bells:
		bell.ringing = false
	trap._on_struck(trap.bells[0])
	check(trap.cantor.weak_left > 2.0 and trap.cantor.state == Enemy.State.STAGGER, "Cantor: a struck bell leaves it wide open")
	trap.cantor.frozen = true


func _ignis() -> void:
	var boss := (fight as IgnisDuel).ignis
	await until(func() -> bool: return not boss.frozen, 200)
	calm(boss)
	boss._seen.clear()
	for id: StringName in [&"a", &"b", &"c", &"b"]:
		boss._seen.append(id)
	check(not boss._cant_read(), "Ignis: the same trick again and he keeps up")
	boss._seen.assign([&"a", &"b", &"c", &"d"])
	hero.current_attack = hero.hero.get_move(hero.hero.ground_heavy)
	boss.take_hit(hit(5))
	check(boss.weak_left > 0.0 and boss.state == Enemy.State.STAGGER, "five different ones and he's lost")
	hero.current_attack = null
	check(fight.cues.partner_data() == null, "nobody jumps in on this one: Renji fights alone")
	boss.frozen = true


func _shirane() -> void:
	var her := fight as ClinicDirectorFight
	await until(func() -> bool: return not her.director.frozen, 200)
	calm(her.director)
	for c in her.couplings:
		c.take_hit(hit(1))
	check(not her.director.fed and her.director.weak_left > 2.0, "Shirane: all three lines cut and she is wide open")
	her.director.frozen = true


func _chrono() -> void:
	var him := (fight as ChronoFight).chrono
	await until(func() -> bool: return not him.frozen, 200)
	check(await whiff(him, him._surge), "Chrono: a dash that hits nobody leaves him open")
	calm(him)
	him._leave_mark()
	check(him.has_mark(), "he leaves a mark")
	him.position.x += 160.0
	var mark := him.echo
	him._echo_left = 0.0
	check(await until(func() -> bool: return him.weak_left > 0.0, 300), "and he's open as he lands back on it")
	check(absf(him.position.x - mark.x) < 40.0, "right where the mark was")
	him.frozen = true
