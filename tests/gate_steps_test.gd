extends Node
## Headless test for Sakura's side mission, "The Lamp at the Gate"
## (docs/dev/hero-missions.md): only she opens it, the stair can be walked, the
## people on the Shepherd's rail shield it and always come back, waking Nao
## finishes the quest and puts the lamp out, and the soup, the bowl and the clip
## each come a visit later.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/gate_steps_test.tscn

const QUEST := &"lamp_at_gate"
const PLACE := ^"Areas/GateSteps"

var failures: Array[String] = []
var level: CinderWardLevel
var place: SideDistrict
var hero: HeroController
var gate: GateSteps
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


func open_ward() -> void:
	if level:
		level.queue_free()
		await frames(4)
	level = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	await frames(4)
	hero = level.hero
	hero.input = input
	place = level.get_node(PLACE)
	gate = place.get_node("Stage/Quests/Gate")
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.queue_free()


func street_door() -> BuildingDoor:
	return level.get_node("Stage/Doors/GateStair")


func spot(name: String) -> StorySpot:
	return place.get_node("Stage/Quests/" + name)


## A cutscene that starts by itself or has been started: skip it and wait.
func skip_scenes() -> void:
	for i in 900:
		if StoryScene.showing:
			for s in level.find_children("*", "Node2D", true, false):
				if s is StoryScene and s.playing:
					s.skipped = true
		elif i > 20:
			return
		await get_tree().process_frame


func hit(damage: int) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = 1
	return h


func _run() -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	await open_ward()
	var giver: QuestGiver = level.get_node("Quests/GateStairSakura")
	check(not giver.usable() and street_door().locked(), "nothing happens on a first visit")
	Party.cleared_missions.append(&"cinder_ward")
	Party.set_pair([&"renji", &"kuro"] as Array[StringName])
	check(not giver.usable(), "...or without Sakura")
	Party.set_pair([&"renji", &"sakura"] as Array[StringName])
	check(giver.usable(), "Sakura stops at the stair when she's brought back")
	giver.use()
	check(Party.quests_active.has(QUEST) and not street_door().locked(), "asking her starts the quest and opens the way up")
	Party.set_pair([&"renji", &"kuro"] as Array[StringName])
	check(street_door().locked(), "nobody goes up without her")
	Party.set_pair([&"renji", &"sakura"] as Array[StringName])

	# The layout the 3D set was built from.
	var made = JSON.parse_string(JSON.stringify(StageLayout.collect(place, place.px_per_metre)))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(place.layout_path))
	made.erase("comment")
	saved.erase("comment")
	for key: String in ["solids", "side_areas", "doors", "checkpoints"]:  # it was written with the place at 0, 0
		for thing: Dictionary in made[key]:
			if thing.has("y"):
				thing["y"] -= place.global_position.y
			if thing.has("spawn"):
				thing["spawn"][1] -= place.global_position.y
	check(JSON.stringify(made, "", true) == JSON.stringify(saved, "", true), "layout.json matches the scene (if not: open and save cinder_gate_steps.tscn)")

	# Twenty-six people, all with something small to say, standing on the stair.
	var people := place.get_node("People").get_children()
	check(people.size() == 26, "there are twenty-six people (%d)" % people.size())
	var space := level.get_world_2d().direct_space_state
	var floating := people.filter(func(p: Hollow) -> bool:
		var ray := PhysicsRayQueryParameters2D.create(p.global_position + Vector2(0, -20), p.global_position + Vector2(0, 20), 1)
		var found := space.intersect_ray(ray)
		return found.is_empty() or absf(found["position"].y - p.global_position.y) > 2.0)
	check(floating.is_empty(), "everybody's feet are on the stone %s" % [floating])

	# Up the whole stair on foot, without a jump, and down again.
	street_door().travel(hero)
	await frames(5)
	check(level.side_area != null and level.side_area.title == "THE GATE STEPS", "the door leads to the Gate Steps")
	await skip_scenes()
	var in_air := 0
	for i in 1500:
		if StoryScene.showing:
			await skip_scenes()
		input.axis = 1.0
		await get_tree().physics_frame
		if not hero.is_on_floor():
			in_air += 1
		if hero.global_position.x > 2800.0:
			break
	input.axis = 0.0
	check(hero.global_position.x > 2790.0 and absf(hero.global_position.y - gate.global_position.y) < 2.0, "the stair can be walked to the top (%s)" % hero.global_position)
	for m: StringName in [&"gate_foot", &"gate_order", &"gate_nao_found"]:
		check(Party.has_mark(m), "%s was seen on the way" % m)
	in_air = 0
	for i in 200:
		input.axis = -1.0
		await get_tree().physics_frame
		if not hero.is_on_floor():
			in_air += 1
	input.axis = 0.0
	check(in_air < 5 and hero.global_position.x < 2500.0, "feet stay on the steps going down (%d frames off them, at %.0f)" % [in_air, hero.global_position.x])

	# The fight.
	var fight: ShepherdFight = level.get_node("Shepherd")
	check(fight.people.size() == 6, "six people on the terrace can be taken (%d)" % fight.people.size())
	var homes := {}
	for p in people:
		homes[p] = p.global_position
	hero.global_position = Vector2(fight.trigger_x + 5.0, fight.floor_y)
	await frames(3)
	check(fight.phase == 1, "crossing the terrace starts the fight")
	await skip_scenes()
	for i in 400:
		if is_instance_valid(fight.shepherd) and not fight.shepherd.frozen:
			break
		await get_tree().physics_frame
	var boss := fight.shepherd
	hero._invulnerable = 9999.0
	fight._on_gathering()
	fight._on_gathering()
	check(fight.held() == 2 and boss.carrying == 2, "two people on the rail")
	fight._on_gathering()
	check(fight.held() == 2, "...and no more than two before half health")
	boss._enter(Enemy.State.STAGGER)
	boss._stagger_time = 99.0
	var before := boss.hp
	boss.take_hit(hit(100))
	var shielded := before - boss.hp
	await frames(60)
	check(fight.hooks.all(func(h: ShepherdHook) -> bool: return h.person.global_position.y < fight.floor_y - 20.0), "they're lifted off the ground")
	for h in fight.hooks.duplicate():
		check(h.take_hit(hit(5)), "a hit cuts the hook")
	check(fight.held() == 0 and boss.carrying == 0, "the rail is empty")
	before = boss.hp
	boss.take_hit(hit(100))
	check(before - boss.hp > shielded * 2, "hits hurt it again (%d, %d with people on it)" % [before - boss.hp, shielded])
	await frames(50)
	check(people.all(func(p: Hollow) -> bool: return p.global_position.distance_to(homes[p]) < 1.0), "everybody is back where they stood")

	# The party falls with somebody on the rail.
	fight._on_gathering()
	await frames(40)
	hero.global_position.x = fight.arena_left - 300.0
	fight.reset_fight()
	await frames(3)
	check(fight.phase == 0 and people.all(func(p: Hollow) -> bool: return p.global_position.distance_to(homes[p]) < 1.0), "starting over puts everybody back")

	hero.global_position = Vector2(fight.trigger_x + 5.0, fight.floor_y)
	for i in 200:
		await get_tree().physics_frame
		if fight.phase == 1 and is_instance_valid(fight.shepherd) and not fight.shepherd.frozen:
			break
	boss = fight.shepherd
	hero._invulnerable = 9999.0
	boss.hp = boss.max_hp / 2 + 10
	boss.take_hit(hit(5000))
	check(boss.hp > 0 and fight.phase == 2 and StoryScene.showing, "at half health it stops for the gate")
	await skip_scenes()
	await frames(5)
	check(hero.visible and not boss.frozen and fight.held() == 1 and fight.hooks[0].person == fight.teo, "afterwards Teo is on the rail and the fight goes on")
	await frames(60)
	fight.hooks[0].take_hit(hit(5))
	boss.hp = 1
	boss.take_hit(hit(50))
	for i in 260:
		await get_tree().physics_frame
	check(fight.phase == 3 and Party.has_mark(&"gate_shepherd"), "the Shepherd is wrecked")
	check(people.all(func(p: Hollow) -> bool: return p.global_position.distance_to(homes[p]) < 1.0), "nobody was taken")

	# Nao.
	check(spot("ClipSpot").usable() and not spot("SoupSpot").usable(), "the clip can be given back")
	spot("ClipSpot").use()
	await frames(2)
	await skip_scenes()
	for i in 200:
		await get_tree().physics_frame
	check(Party.quests_done.has(QUEST), "waking Nao finishes the quest")
	check(hero.visible and not gate._lit and gate._nao.awake and not gate._teo.awake, "the lamp is out, Nao is awake and Teo isn't")
	check(place.get_node("Items/NaosClip").visible == false, "no clip yet")
	check(spot("SoupSpot").usable(), "soup can be left")
	spot("SoupSpot").use()
	await frames(3)
	check(not spot("SoupSpot").usable() and not spot("BowlSpot").usable(), "the bowl isn't empty yet")

	await open_ward()
	check(not gate._lit and gate._nao.awake and level.get_node_or_null("Shepherd") == null, "next visit: still dark, and no fight")
	check(spot("BowlSpot").usable() and not place.get_node("Items/NaosClip").visible, "the bowl is empty, and there's no clip yet")
	spot("BowlSpot").use()
	await open_ward()
	var clip: Node2D = place.get_node("Items/NaosClip")
	check(clip.visible and not spot("BowlSpot").usable(), "the visit after that, the clip is on the bottom step")
	Party.set_pair([&"renji", &"kuro"] as Array[StringName])
	check(not street_door().locked(), "anybody can go up now")
	street_door().travel(hero)
	await frames(3)
	hero.global_position = clip.global_position + Vector2(0, -4)
	await frames(8)
	check(Party.owned.has(&"naos_clip"), "the clip can be picked up")

	print("%d failure(s)" % failures.size())
	Music.stop()
	Sfx.stop_all()
	level.queue_free()
	await frames(4)
	get_tree().quit(1 if failures else 0)
