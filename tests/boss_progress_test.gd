extends Node
## Headless test of what a boss fight remembers: once it has got past its middle,
## a defeat (or a saved game) comes back to that point, with the boss's health as
## it was. Also the tonics everybody starts with, the free drink,
## and Kuro and Volt leaving the captain's roof when their part is done.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/boss_progress_test.tscn

## Who, the stage, the fight's node ("" for the stage's own boss), the part, and
## the boss's health there.
const FIGHTS := [
	["captain", "ward7", "", 1, 0.4],
	["cantor", "flooded_metro", "", 1, 0.6],
	["cantor", "flooded_metro", "", 2, 0.3],
	["ignis", "dock19", "", 1, 0.65],
	["shirane", "city_centre", "", 1, 0.5],
	["chrono", "ward3", "", 1, 0.65],
	["shepherd", "cinder_ward", "Shepherd", 1, 0.5],
	["tailor", "ward7", "TailorFight", 2, 0.56],
	["tailor", "ward7", "TailorFight", 3, 0.35],
	["ten", "city_centre", "TenFight", 1, 0.5],
]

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


func _run() -> void:
	print("Boss progress test")
	for f: Array in FIGHTS:
		await _comes_back(f)
	await _captain()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() > 0 else 0)


func _open(who: String, stage: String, node: String) -> void:
	if who == "ten":
		Party.cleared_missions.append(&"city_centre")
	level = load("res://scenes/levels/%s.tscn" % stage).instantiate()
	for path in ["Enemies", "Stage/Ambushes", "Stage/Story", "Stage/Hazards"]:
		if level.has_node(path):
			level.get_node(path).free()
	add_child(level)
	hero = level.hero
	hero.input = input
	await frames(10)
	fight = level.boss if node == "" else level.get_node(node)


func _enter() -> void:
	hero.global_position = Vector2(fight.trigger_x + 10.0, fight.floor_y)
	hero.velocity = Vector2.ZERO
	await frames(4)


func _close() -> void:
	fight.reset_fight()
	level.queue_free()
	await frames(5)


func _boss() -> BossBody:
	for e in get_tree().get_nodes_in_group(&"boss_body"):
		if not e.is_queued_for_deletion() and absf(e.global_position.y - fight.floor_y) < 300.0 \
				and e.global_position.x > fight.arena_left and e.global_position.x < fight.arena_right:
			return e
	return null


func _healing() -> Array:
	return [Party.count_of(&"ember_tonic"), Party.count_of(&"phase_draught")]


func _comes_back(f: Array) -> void:
	var what := "%s, part %d" % [f[0], f[3]]
	Party.start_over()
	for id: StringName in [&"sakura", &"kuro", &"volt"]:
		Party.join(id)
	await _open(f[0], f[1], f[2])
	Party.supplies.clear()
	Party.boss_progress[fight._key()] = [f[3], f[4]]
	Party.boss_bags[fight._key()] = {&"ember_tonic": 4, &"phase_draught": 1}
	# The way a save would bring it back.
	Party.load_state(JSON.parse_string(JSON.stringify(Party.save_state())))
	Party.supplies.clear()
	await _enter()
	check(fight.part == f[3] and _healing() == [4, 1], "%s: it's remembered, with the healing they first walked in with" % what)
	check(await until(func() -> bool: return _boss() != null and not _boss().frozen and fight.bar.visible, 900), "%s: the fight opens without the long entrance" % what)
	hero._invulnerable = 999.0
	var share := float(_boss().hp) / _boss().max_hp
	check(absf(share - f[4]) < 0.02, "%s: at %d%% health" % [what, roundi(share * 100)])
	check(await until(func() -> bool: return fight.phase == 2 or fight is TailorFight or (fight is TenFight and fight.ten.questioning), 600), "%s: in the second half" % what)
	if f[0] == "tailor":
		check((fight as TailorFight).tailor.style == f[3], "%s: the right one of the four" % what)
	await frames(120)
	hero._invulnerable = 0.0
	Party.supplies.clear()
	hero.died.emit()
	check(await until(func() -> bool: return fight.phase == 0, 300) and _healing() == [4, 1], "%s: falling again resets it, and what was used is back" % what)
	hero.global_position.x = fight.arena_left - 60.0
	await frames(5)
	await _enter()
	check(fight.part == f[3], "%s: still remembered" % what)
	fight.phase = 3
	await frames(2)
	check(fight.part == 0 and not Party.boss_progress.has(fight._key()) and not Party.boss_bags.has(fight._key()), "%s: until the boss is beaten" % what)
	await _close()


## The whole middle of the captain's fight, with Volt known already.
func _captain() -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.mark(&"volt_joined")
	Party.supplies.clear()
	await _open("captain", "ward7", "")
	fight.introduced = true
	await _enter()
	var ward7: RelayCaptainFight = fight
	var captain := ward7.captain
	check(Party.count_of(&"ember_tonic") == StageBoss.TONICS, "nobody walks in without a tonic")
	hero._invulnerable = 999.0
	for i in 2:
		Party.set_hp(Party.lead.id, 10)
		Party.use_consumable(&"ember_tonic")
		check(captain._heal_seen == (i == 1), "the first drink is free" if i == 0 else "the second one, straight after, isn't")
	captain._heal_seen = false
	captain.hp = captain.max_hp / 2
	check(await until(func() -> bool: return is_instance_valid(ward7.kuro) and ward7.kuro.has_landed(), 900), "Kuro drops in")
	check(await until(func() -> bool: return ward7.kuro == null, 400), "and leaves when that's done")
	check(await until(func() -> bool: return fight.part == 1, 2400), "Volt burns out the lance, and the fight remembers")
	check(await until(func() -> bool: return ward7.volt == null, 400), "Volt leaves as well")
	await frames(60)
	check(level.find_children("*", "CrewCameo", true, false).is_empty(), "and nobody is left standing about")
	var h := HitInfo.new()
	h.damage = 99999
	h.source = hero
	captain.take_hit(h)
	check(await until(func() -> bool: return fight.phase == 3 and is_instance_valid(ward7.kuro) and is_instance_valid(ward7.volt), 200), "both are back once the captain is beaten")
	await _close()
