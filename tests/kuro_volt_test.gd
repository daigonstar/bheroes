extends Node
## Kuro's and Volt's own moves, and who goes on a mission.
##   godot --headless --path . --fixed-fps 60 res://tests/kuro_volt_test.tscn

const SWORDS := [&"renji", &"sakura", &"kuro", &"volt"]

var failures: Array[String] = []
var room: Node
var hero: HeroController
var input := ScriptedInput.new()
var foe: Node2D
var start := Vector2.ZERO
## How far above the top of a jump _air_time() saw the hero go.
var _highest := 0.0


## Stands still and notes what hits it.
class Dummy extends Node2D:
	var facing := -1
	var hits: Array[HitInfo] = []

	func _init() -> void:
		var box := Hurtbox.new()
		box.collision_layer = Combat.LAYER_ENEMY_HURTBOX
		box.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(20, 50)
		shape.shape = rect
		shape.position = Vector2(0, -25)
		box.add_child(shape)
		add_child(box)

	func take_hit(hit: HitInfo) -> bool:
		hits.append(hit)
		return true


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


## One step of the game. The freeze when a hit lands runs on the real clock, so a
## fast computer can fit dozens of frames into it: those don't count.
func step() -> void:
	await get_tree().physics_frame
	while GameFeel.is_frozen():
		await get_tree().physics_frame


func frames(n: int) -> void:
	for i in n:
		await step()


func until(what: Callable, limit := 240) -> bool:
	for i in limit:
		if what.call():
			return true
		await step()
	return what.call()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func tap(action: StringName) -> void:
	input.press(action)
	await frames(2)
	input.release(action)


## Hero back at the start, the dummy this far to the right, looking left.
func place(ahead: float) -> void:
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	foe.global_position = start + Vector2(ahead, 0)
	foe.facing = -1
	foe.hits.clear()
	hero._dash_cooldown = 0.0
	hero._dodge_cooldown = 0.0
	await frames(3)
	await until(func() -> bool: return hero.state == HeroController.State.MOVE and hero.is_on_floor())


func done() -> bool:
	return await until(func() -> bool: return hero.state == HeroController.State.MOVE)


func _run() -> void:
	_test_crew()
	_test_sheets()
	room = load("res://scenes/rooms/test_room.tscn").instantiate()
	add_child(room)
	hero = room.get_node("Hero")
	hero.input = input
	for t in get_tree().get_nodes_in_group(&"enemy"):
		t.queue_free()
	foe = Dummy.new()
	room.add_child(foe)
	await frames(30)
	start = hero.global_position
	await _test_kuro()
	await _test_volt()
	hero.input = HeroInput.new()
	Sfx.stop_all()
	await frames(5)
	print("KURO AND VOLT TEST %s" % ("PASSED" if failures.is_empty() else "FAILED: %d" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)


func _test_crew() -> void:
	print("Who goes on a mission (Party)")
	Party.start_over()
	check(Party.pair == [&"renji"] and Party.available().size() == 1, "a new game is Renji alone")
	Party.join(&"sakura")
	check(Party.pair == [&"renji", &"sakura"], "Sakura takes the free place at once")
	Party.cleared_missions = [&"cinder_ward"]
	check(Party.can_bring(&"cinder_ward") == [&"renji", &"sakura"], "both can go back to Cinder Ward")
	Party.levels[&"renji"] = 7
	Party.join(&"kuro")
	check(Party.unlocked.has(&"kuro") and not Party.in_pair(&"kuro") and Party.get_level(&"kuro") == 7, "Kuro joins the crew, not the pair, at the crew's level")
	check(Party.available().size() == 2, "there are still two to switch between")
	check(not Party.can_bring(&"ward7").has(&"kuro"), "he turns up in Ward-7's story, so he can't be brought to it")
	Party.join(&"volt")
	Party.cleared_missions.append(&"ward7")
	check(Party.can_bring(&"ward7").size() == 4 and Party.can_bring(&"flooded_metro").size() == 4, "once it's done, all four can go anywhere")
	check(Party.can_go(&"flooded_metro", [&"renji", &"volt"]), "a new mission: Renji and somebody")
	check(not Party.can_go(&"flooded_metro", [&"kuro", &"renji"]), "...with Renji as the main one")
	check(not Party.can_go(&"flooded_metro", [&"kuro", &"volt"]), "...and never without him")
	check(Party.can_go(&"ward7", [&"kuro", &"volt"]), "a finished one: any two")
	check(not Party.can_go(&"ward7", [&"kuro", &"kuro"]) and not Party.can_go(&"ward7", [&"kuro", &"volt", &"renji"]), "two different heroes, no more")
	Party.set_hp(&"kuro", 1)
	Party.set_pair([&"kuro", &"volt"])
	check(Party.lead.id == &"kuro" and Party.main_hero == &"kuro" and Party.get_hp(&"kuro") == Party.max_hp_of(&"kuro"), "Kuro leads, rested")
	check(StoryCaption.as_heard("SAKURA: Look!") == "SAKURA (COMM): Look!", "whoever stayed home talks on the comm")
	check(StoryCaption.as_heard("KURO (COMM): No.") == "KURO: No.", "and whoever is here doesn't")
	check(StoryCaption.as_heard("LANTERN (COMM): Hm.") == "LANTERN (COMM): Hm.", "Lantern is always on the comm")
	Party.cycle_lead()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(Party.save_state()))
	Party.load_state(kept)
	check(Party.pair == [&"kuro", &"volt"] and Party.lead.id == &"volt", "a save keeps the pair and who led")
	check(Party.enter_mission(&"flooded_metro") and Party.pair == [&"renji", &"kuro"] and Party.lead.id == &"renji", "walking into a new ward puts Renji in front")
	check(not Party.enter_mission(&"flooded_metro") and not Party.enter_mission(&"ward7"), "and nothing changes where the pair is fine")
	Party.load_state({"unlocked": ["renji", "sakura"], "cleared_missions": ["cinder_ward", "ward7"], "levels": {"renji": 9}, "main_hero": "sakura"})
	check(Party.unlocked.has(&"kuro") and Party.unlocked.has(&"volt") and Party.get_level(&"volt") == 9, "an older save gets Kuro and Volt")
	check(Party.pair == [&"sakura", &"renji"], "and keeps its main hero")

	print("A hero's own side mission")
	var quest := QuestData.new()
	quest.id = &"test_kuro_quest"
	quest.ward = &"ward7"
	quest.hero = &"kuro"
	Party.quests[quest.id] = quest
	check(not Party.quest_offered(quest.id), "not offered while Kuro is at home")
	check(Party.hero_quest(&"kuro", &"ward7") == quest and Party.hero_quest(&"volt", &"ward7") == null, "the map knows it's waiting for him")
	Party.set_pair([&"volt", &"kuro"])
	check(Party.quest_offered(quest.id), "offered when he comes back")
	Party.cleared_missions.erase(&"ward7")
	check(not Party.quest_offered(quest.id) and Party.hero_quest(&"kuro", &"ward7") == null, "but not before the ward's story is done")
	Party.quests.erase(quest.id)


## Every move's hit frames have to fit inside its painted animation.
func _test_sheets() -> void:
	print("Moves and their animations")
	for id: StringName in SWORDS:
		var data := Party.get_hero(id)
		var sheet := SpriteSheet.load_sheet(data.sprite_sheet)
		var wrong: Array[StringName] = []
		for move in data.moves:
			if not sheet.frames.has_animation(move.animation) or move.active_end >= sheet.frames.get_frame_count(move.animation):
				wrong.append(move.id)
		for id2: StringName in [data.ground_light, data.ground_heavy, data.air_light, data.air_heavy, data.up_heavy, data.counter_move, data.super_move, data.dash_move]:
			if data.get_move(id2) == null:
				wrong.append(id2)
		check(wrong.is_empty(), "%s: every move has its animation %s" % [data.display_name, wrong])


func _test_kuro() -> void:
	print("Kuro")
	Party.start_over()
	for id: StringName in [&"sakura", &"kuro", &"volt"]:
		Party.join(id)
	Party.set_pair([&"kuro", &"volt"])
	await place(60)
	await tap(&"dash")
	await frames(4)
	check(hero.state == HeroController.State.DASH and hero._invulnerable > 0.0, "dash: Kuro is smoke and can't be hit")
	await done()
	check(hero.global_position.x > foe.global_position.x and foe.hits.is_empty(), "he went straight through somebody and hurt nobody")
	await tap(&"attack_light")
	check(hero.current_attack != null and hero.current_attack.id == &"ambush" and hero.facing == -1, "light straight after: an ambush, facing them")
	await done()
	var plain: int = Party.get_hero(&"kuro").get_move(&"ambush").damage + hero.stats.attack
	check(foe.hits.size() == 1 and foe.hits[0].damage == roundi(plain * 1.8), "from behind it does 80%% more (%s hits, %s)" % [foe.hits.size(), foe.hits.map(func(h: HitInfo) -> int: return h.damage)])
	await place(60)
	await tap(&"dash")
	await tap(&"attack_light")
	check(await until(func() -> bool: return hero.current_attack != null and hero.current_attack.id == &"ambush", 60), "light during the dash works too")
	await done()
	await place(200)
	input.press(&"move_up")
	await tap(&"attack_heavy")
	input.release(&"move_up")
	await done()
	await frames(40)
	check(foe.hits.size() == 1, "up + heavy: throwing stars reach across the room")


func _test_volt() -> void:
	print("Volt")
	Party.cycle_lead()
	await done()
	check(hero.hero.id == &"volt", "Tab brings in Volt")
	await place(330)
	await tap(&"dash")
	await done()
	check(foe.hits.size() == 1 and foe.hits[0].field_move == &"plasma_beam" and foe.hits[0].breaks_aegis, "Plasma Beam lands far away and can burn a weld")
	await place(40)
	await tap(&"dash")
	await done()
	check(foe.hits.size() == 1, "...and right in front of her (%d hits)" % foe.hits.size())
	await place(-50)
	input.press(&"move_up")
	await tap(&"attack_heavy")
	input.release(&"move_up")
	await done()
	check(foe.hits.size() == 1, "up + heavy: EMP Pulse hits behind her as well")
	var plain := await _air_time(false)
	var hover := await _air_time(true)
	check(plain < 45 and hover > plain + 60, "jump again in the air and hold: she hovers (%d frames up, %d without)" % [hover, plain])
	check(_highest < 6.0, "...without gaining any height: it isn't a double jump (%.1f px)" % _highest)
	await place(400)
	hero._set_ember(HeroController.EMBER_MAX)
	await tap(&"super")
	await done()
	check(foe.hits.size() == 1 and foe.hits[0].damage >= 38, "Overclock Railbeam crosses the screen")


## Frames from the top of a jump to the ground, with the first press held all the
## way, or with a second press held from the top.
func _air_time(again: bool) -> int:
	await place(-300)
	input.press(&"jump")
	await until(func() -> bool: return hero.velocity.y < 0.0, 20)
	await until(func() -> bool: return hero.velocity.y >= 0.0, 90)
	var top := hero.global_position.y
	if again:
		input.release(&"jump")
		await frames(2)
		input.press(&"jump")
	var n := 0
	_highest = 0.0
	while not hero.is_on_floor() and n < 400:
		n += 1
		_highest = maxf(_highest, top - hero.global_position.y)
		await step()
	input.release(&"jump")
	return n
