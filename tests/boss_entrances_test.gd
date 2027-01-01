extends Node
## Headless test of what every stage boss shares: the first time the entrance
## plays (the hero held, the boss waiting, the song on cue), the name card lands
## and the fight opens; after a defeat it starts at once. Then the rules of a
## BossBody (poise, parries, braced hits, bite), the dodge, and the signs of a
## boss along the way.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/boss_entrances_test.tscn

const STAGES := ["cinder_ward", "ward7", "flooded_metro", "dock19", "city_centre", "ward3"]

var failures: Array[String] = []
var level: CinderWardLevel
var hero: HeroController
var fight: StageBoss
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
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


func hit(damage: int, breaks := false) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.breaks_aegis = breaks
	h.source = hero
	return h


## Whoever the fight starts with is standing still.
func boss_waits() -> bool:
	if fight is ArchonEscort:
		return fight.van.held
	for e in get_tree().get_nodes_in_group(&"boss_body"):
		if not e.frozen:
			return false
	return true


func enter() -> void:
	hero.global_position = Vector2(fight.trigger_x + 20.0, fight.floor_y)
	hero.velocity = Vector2.ZERO
	await frames(4)


func _run() -> void:
	print("Boss entrances test")
	for stage: String in STAGES:
		await _stage(stage)
	await _sakura_arrives()
	await _volt_arrives()
	await _volt_comes_early()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func _stage(stage: String) -> void:
	Party.reset()
	Party.join(&"sakura")
	level = load("res://scenes/levels/%s.tscn" % stage).instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = input
	fight = level.boss
	await frames(10)
	var omens := level.get_node("Omens").get_children()
	check(omens.size() >= 4 and omens.all(func(o: BossOmen) -> bool: return o.global_position.x < fight.trigger_x), "%s: %d signs of the boss before the arena" % [stage, omens.size()])
	if stage == "cinder_ward":
		await _an_omen(omens[1])
	var cues: Array[float] = []
	fight.music_cue.connect(func(from: float) -> void: cues.append(from))
	await enter()
	check(fight.phase == 1 and fight.scene.playing and hero.input != input and boss_waits(), "%s: the entrance plays, hero and boss both wait" % stage)
	check(not fight.bar.visible and cues.size() == 1, "%s: no bar yet, the song is on cue" % stage)
	if stage in ["cinder_ward", "ward7"]:  # let two of them run
		check(await until(func() -> bool: return fight.card.is_showing(), 1800), "%s: the name card lands" % stage)
		var from_zero := cues.has(0.0)
		check(from_zero and absf(fight._song_time - (fight.song_kicks_in - fight.CARD_LEAD)) < 1.0, "%s: just before the song kicks in (%.1f of %.1f s)" % [stage, fight._song_time, fight.song_kicks_in])
	else:
		await frames(30)
		fight.scene.skipped = true
	check(await until(func() -> bool: return not fight.scene.playing and fight.bar.visible, 200), "%s: then the fight opens" % stage)
	check(hero.input == input and not boss_waits(), "%s: and everybody can move" % stage)
	if stage == "ward7":
		await _boss_rules()
	fight.reset_fight()
	hero.global_position.x = fight.arena_left - 60.0
	await frames(10)
	cues.clear()
	await enter()
	check(fight.phase == 1 and not fight.scene.playing and fight.bar.visible and hero.input == input, "%s: a second try starts at once" % stage)
	check(cues.size() == 1 and cues[0] > 5.0, "%s: with the song past its intro" % stage)
	fight.reset_fight()
	level.queue_free()
	await frames(5)


## A stage with only its boss fight left in it, past the entrance.
func _open_fight(stage: String) -> void:
	level = load("res://scenes/levels/%s.tscn" % stage).instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = input
	fight = level.boss
	fight.introduced = true
	await frames(10)
	await enter()


func _arrival() -> StoryScene:
	for node in level.find_children("*", "Node2D", true, false):
		if node is StoryScene and node.by_hand and node.playing and node != fight.scene:
			return node
	return null


## A new game: the fight stops for Sakura, once.
func _sakura_arrives() -> void:
	Party.reset()
	Party.unlocked = [&"renji"]
	await _open_fight("cinder_ward")
	var van: MagVan = fight.van
	check(await until(func() -> bool: return van.mode == MagVan.Mode.CRUISE, 600) and not Party.unlocked.has(&"sakura"), "new game: Renji faces the van alone")
	van.global_position.x = van.min_x
	van.projector_hp = van.projector_max / 2
	await frames(3)
	var scene := _arrival()
	check(scene != null and hero.input != input, "at half its health the fight stops for a scene")
	if scene == null:
		return
	check(fight.bar.modulate.a == 0.0, "with the boss bar out of the way of the words")
	check(await until(func() -> bool: return not van.turret_alive, 3600) and scene.playing, "Sakura cuts the turret in it")
	check(van.global_position.x > fight.arena_left + 450.0, "with the van out from between them (at +%d)" % (van.global_position.x - fight.arena_left))
	check(await until(func() -> bool: return hero.input == input, 7200) and Party.unlocked.has(&"sakura"), "then the fight goes on with Sakura in the crew")
	await frames(30)
	check(van.can_process() and fight.phase == 1 and hero.visible, "and the van too")
	fight.reset_fight()
	level.queue_free()
	await frames(5)


## The same for Volt in Ward-7, skipped halfway: everything still happens.
func _volt_arrives() -> void:
	Party.reset()
	Party.join(&"sakura")
	await _open_fight("ward7")
	var ward7: RelayCaptainFight = fight
	fight.phase = 2
	ward7.lance_alive = true
	ward7.shots_fired = ward7.lance_shots - 1
	hero._invulnerable = 999.0
	check(await until(func() -> bool: return _arrival() != null, 600), "the captain's fight stops for Volt")
	var scene := _arrival()
	if scene == null:
		return
	await frames(60)
	scene.skipped = true
	check(await until(func() -> bool: return hero.input == input and is_instance_valid(ward7.volt), 600), "skipped, the fight goes on with Volt there")
	check(Party.has_mark(&"volt_joined") and not ward7.lance_alive and not ward7._lance_model.visible, "and the rail-lance gone")
	check(ward7.captain.visible and ward7.captain.can_process() and ward7.captain.state == Enemy.State.STAGGER, "and the captain on his knees for a moment")
	fight.reset_fight()
	level.queue_free()
	await frames(5)


## Helpers from the fight who are in the picture. While a scene has put the crew
## on stage there must be none, or somebody is there twice.
func helpers_in_sight() -> int:
	var count := 0
	for node in level.get_children():
		if node is CrewCameo and node.visible and not node.is_queued_for_deletion():
			count += 1
	return count


## A captain who falls too fast doesn't take Volt's scene down with him.
func _volt_comes_early() -> void:
	Party.reset()
	Party.keepsakes.erase(&"volt_joined")
	Party.join(&"sakura")
	await _open_fight("ward7")
	var ward7: RelayCaptainFight = fight
	hero._invulnerable = 999.0
	ward7.captain.hp = int(ward7.captain.max_hp * 0.5)
	check(await until(func() -> bool: return fight.phase == 2, 600), "halfway through the captain's fight")
	ward7.captain.take_hit(hit(99999))
	check(fight.phase == 2 and ward7.captain.hp > 0, "nobody beats him before Volt has come")
	check(await until(func() -> bool: return _arrival() != null, 1500) and ward7.shots_fired == ward7.lance_shots, "so Volt comes early")
	var scene := _arrival()
	if scene:
		await frames(60)
		check(scene._cast.has("KURO") and helpers_in_sight() == 0, "there is one Kuro when Volt arrives")
		scene.skipped = true
		await until(func() -> bool: return hero.input == input and is_instance_valid(ward7.volt), 600)
	await frames(2)
	ward7.captain.take_hit(hit(99999))
	check(is_instance_valid(ward7.volt) and ward7.captain.hp < ward7.captain.max_hp * RelayCaptainFight.VOLT_BY, "and then he can be beaten")
	await _talk_at_the_relay()
	fight.reset_fight()
	level.queue_free()
	await frames(5)


## Kuro and Volt wait where the captain fell, and the talk at the relay puts
## them on stage itself.
func _talk_at_the_relay() -> void:
	check(await until(func() -> bool: return fight.phase == 3 and helpers_in_sight() == 2, 300), "Kuro and Volt wait by the relay")
	# _open_fight took the stage's scenes out, so borrow this one from a fresh copy.
	var spare: Node = load("res://scenes/levels/ward7.tscn").instantiate()
	var talk := spare.get_node(^"Stage/Story/RelayTalk") as StoryScene
	talk.owner = null
	talk.get_parent().remove_child(talk)
	spare.free()
	talk.by_hand = true
	level.get_node(^"Stage").add_child(talk)
	talk.play(hero)
	await frames(3)
	check(talk._cast.has("KURO") and talk._cast.has("VOLT") and helpers_in_sight() == 0, "there is one Kuro and one Volt in the talk at the relay")
	talk.skipped = true
	check(await until(func() -> bool: return not talk.playing, 600) and helpers_in_sight() == 0, "and nobody is left behind after it")


func _an_omen(omen: BossOmen) -> void:
	hero.global_position = omen.global_position + Vector2(10, 0)
	await frames(3)
	check(omen.done and omen._age >= 0.0, "a sign shows as the hero walks past")
	check(await until(func() -> bool: return omen._age < 0.0, 300), "and is over soon after")


func _boss_rules() -> void:
	var boss: RelayCaptain = fight.captain
	boss.frozen = true
	await frames(40)
	boss.state = Enemy.State.IDLE
	boss.current_move = null
	boss.frozen = false
	boss._cooldown = 99.0
	await frames(2)
	hero._invulnerable = 999.0
	var hp := boss.hp
	boss.take_hit(hit(40))
	check(hp - boss.hp == 12 and boss.state != Enemy.State.HURT, "a hit on a braced boss does a third and doesn't interrupt it")
	for i in 40:
		if boss.state == Enemy.State.STAGGER:
			break
		boss.take_hit(hit(1, true))
	check(boss.state == Enemy.State.STAGGER, "enough heavies empty its poise and it reels")
	hp = boss.hp
	boss.take_hit(hit(40))
	check(hp - boss.hp > 40, "a reeling boss takes more than full damage")
	# Parries: mid-string it carries on, at the end it's open.
	boss.stagger(0.0)
	await frames(2)
	boss.poise = boss.poise_max
	hero.global_position = boss.global_position + Vector2(-60, 0)
	boss.start_move(boss._sweep_1)
	boss._queue = [boss._sweep_2]
	boss.was_parried(hero)
	check(boss.state == Enemy.State.IDLE and boss._queue.size() == 1, "a parry in mid-string: the next swing still comes")
	await frames(2)
	check(boss.current_move != null and boss.current_move.id == &"sweep_2", "and there it is")
	boss.was_parried(hero)
	check(boss.state == Enemy.State.STAGGER, "parry the last one and it's open")
	# Armour softens a boss's hit but never swallows it.
	var stats: int = hero.stats.defense
	hero.stats.defense = 500
	hero._invulnerable = 0.0
	hero._enter(HeroController.State.MOVE)
	var h := hit(30)
	h.bite = 0.6
	h.source = null
	var before := hero.hp
	hero.take_hit(h)
	check(before - hero.hp == 18, "60%% of a 0.6-bite hit gets past any armour (%d of 30)" % (before - hero.hp))
	hero._invulnerable = 0.0
	hero._enter(HeroController.State.MOVE)
	var h2 := hit(30)
	h2.bite = boss.bite
	h2.source = null
	before = hero.hp
	hero.take_hit(h2)
	check(before - hero.hp == 14, "45%% of a default boss hit gets past any armour (%d of 30)" % (before - hero.hp))
	hero.stats.defense = stats
	# The roll: far, safe, and rewarded when it's late.
	await until(func() -> bool: return hero.state == HeroController.State.MOVE and hero.is_on_floor(), 200)
	boss.frozen = true
	hero.global_position = Vector2(fight.arena_left + 200.0, fight.floor_y)
	await frames(5)
	hero.facing = 1
	hero._invulnerable = 0.0
	var x := hero.global_position.x
	input.tap(&"dodge")
	await frames(4)
	before = hero.hp
	var ember := hero.ember
	hero.take_hit(hit(30))
	check(hero.hp == before and hero.ember > ember and hero._counter_time > 0.0, "a roll through a hit costs nothing and readies the counter")
	# The slow motion runs on real time, which is a lot of frames in a fast test.
	await until(func() -> bool: return hero.state == HeroController.State.MOVE, 20000)
	check(hero.global_position.x - x > 110.0, "a roll goes %.0f px" % (hero.global_position.x - x))
