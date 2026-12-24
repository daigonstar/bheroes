extends Node
## Headless test for Volt's side mission, "Good Morning, Nine"
## (docs/dev/hero-missions.md): only she opens it, the works can be walked
## through, Ten stops halfway to ask questions and is never destroyed, drawer
## nine opens after her, and Edda is awake afterwards, here and in the bunker.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/good_morning_test.tscn

const QUEST := &"good_morning_nine"
const PLACE := ^"Areas/Works"

var failures: Array[String] = []
var level: CinderWardLevel
var place: SideDistrict
var hero: HeroController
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
	level = load("res://scenes/levels/city_centre.tscn").instantiate()
	add_child(level)
	await frames(4)
	hero = level.hero
	hero.input = input
	place = level.get_node(PLACE)
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.queue_free()


func pair(a: StringName, b: StringName) -> void:
	Party.set_pair([a, b] as Array[StringName])


func shop() -> BuildingDoor:
	return level.get_node("Areas/SilverArcade/Stage/Doors/ShopDoor")


## A cutscene that starts by itself or has been started: skip it and wait.
func skip_scenes() -> void:
	var quiet := 0
	for i in 1200:
		if StoryScene.showing:
			quiet = 0
			for s in level.find_children("*", "Node2D", true, false):
				if s is StoryScene and s.playing:
					s.skipped = true
		else:
			quiet += 1
			if quiet > 20:
				return
		await get_tree().process_frame


func stand(at: Vector2) -> void:
	hero.global_position = at
	hero.velocity = Vector2.ZERO
	await frames(8)
	await skip_scenes()


func hit(damage: int, facing := 1) -> HitInfo:
	var h := HitInfo.new()
	h.damage = damage
	h.facing = facing
	return h


func _run() -> void:
	Party.start_over()
	for h: StringName in [&"sakura", &"kuro", &"volt"]:
		Party.join(h)
	await open_ward()
	var giver: QuestGiver = level.get_node("Stage/Quests/VoltAtTheScreens")
	check(not giver.usable() and shop().locked(), "nothing happens before the ward is finished")
	Party.cleared_missions.append(&"city_centre")
	pair(&"renji", &"sakura")
	check(not giver.usable(), "...or without Volt")
	pair(&"kuro", &"volt")
	check(giver.usable(), "Volt sees the advert when she's brought back, whoever she's with")
	giver.use()
	check(Party.quests_active.has(QUEST) and Party.has_mark(&"gn_asked") and not shop().locked(), "asking her starts the quest and opens the shop")
	pair(&"renji", &"sakura")
	check(shop().locked(), "nobody goes in without her")
	pair(&"renji", &"volt")

	# The layout the 3D set was built from.
	var made = JSON.parse_string(JSON.stringify(StageLayout.collect(place, place.px_per_metre)))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(place.layout_path))
	made.erase("comment")
	saved.erase("comment")
	for key: String in ["solids", "side_areas", "doors", "checkpoints", "lore"]:  # it was written with the place at 0, 0
		for thing: Dictionary in made[key]:
			if thing.has("y"):
				thing["y"] -= place.global_position.y
			if thing.has("spawn"):
				thing["spawn"][1] -= place.global_position.y
	check(JSON.stringify(made, "", true) == JSON.stringify(saved, "", true), "layout.json matches the scene (if not: open and save centre_works.tscn)")

	# Through the shop and the works.
	var from := place.global_position
	var works_y := from.y + 1400.0
	var lift: BuildingDoor = place.get_node("Stage/Doors/GoodsLift")
	check(lift.locked(), "the goods lift waits")
	shop().travel(hero)
	await frames(5)
	check(level.side_area != null and level.side_area.title == "POLITE COMPANY", "the door leads into the shop")
	await stand(from + Vector2(420, 0))
	check(Party.has_mark(&"gn_shop") and not lift.locked(), "the lift knows her")
	lift.travel(hero)
	await frames(5)
	check(level.side_area.title == "THE WORKS", "and goes down to the works")
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.queue_free()
	hero._invulnerable = 9999.0
	var stuck := 0
	for i in 2400:
		if StoryScene.showing:
			await skip_scenes()
		input.axis = 1.0
		var was := hero.global_position.x
		await get_tree().physics_frame
		stuck = stuck + 1 if absf(hero.global_position.x - was) < 0.2 else 0
		if stuck == 6:
			input.press(&"jump")
		elif stuck == 0:
			input.release(&"jump")
		if hero.global_position.x > from.x + 3560.0:
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(20)
	await skip_scenes()
	check(hero.global_position.x > from.x + 3550.0 and hero.is_on_floor(), "they can be walked from the lift to Records (%s)" % hero.global_position)
	for m: StringName in [&"gn_mould", &"gn_eight", &"gn_school", &"gn_edda", &"gn_list"]:
		check(Party.has_mark(m), "%s was seen on the way" % m)

	var run: GoodMorning = place.get_node("Stage/Quests/Run")
	var drawer: StorySpot = place.get_node("Stage/Quests/Drawer")
	var edda: StorySpot = place.get_node("Stage/Quests/EddaSpot")
	check(not drawer.usable() and not edda.usable(), "drawer nine and Edda wait")

	# Ten.
	var fight: TenFight = level.get_node("TenFight")
	hero.global_position = Vector2(fight.trigger_x + 5.0, fight.floor_y)
	await frames(3)
	check(fight.phase == 1, "Ten is at her desk")
	await skip_scenes()
	for i in 400:
		if is_instance_valid(fight.ten) and not fight.ten.frozen:
			break
		await get_tree().physics_frame
	var ten := fight.ten
	hero._invulnerable = 9999.0
	check(is_equal_approx(fight.floor_y, works_y), "she stands on the floor")
	ten._begin(ten._the_list)
	var top := 0.0
	for i in 200:
		await get_tree().physics_frame
		top = maxf(top, fight.floor_y - ten.position.y)
	check(top > 90.0 and top < 130.0, "she rises to read the list (%d)" % top)
	ten._enter(Enemy.State.RECOVER)
	ten.take_hit(hit(9000))
	check(ten.hp == ten.max_hp / 2 and ten.frozen, "one hit can't take more than half of it")
	await skip_scenes()
	await frames(4)
	check(ten.questioning and not ten.frozen, "...and she has begun to wonder")
	hero._invulnerable = 9999.0
	var asked := [0]
	ten.asked.connect(func(_which: int) -> void: asked[0] += 1)
	for i in 1500:
		await get_tree().physics_frame
		if asked[0] > 0:
			break
	check(asked[0] > 0 and is_equal_approx(ten.braced, 1.0), "she stops to ask something, and drops her guard")
	ten.stagger(2.0)
	ten.take_hit(hit(9000))
	check(ten.hp == 1 and ten.state != Enemy.State.DEAD, "she isn't destroyed")
	await frames(90)
	await skip_scenes()
	check(fight.phase == 3 and Party.has_mark(&"gn_ten"), "Unit Ten is stopping")

	# Drawer nine, and back to Edda.
	hero.global_position = drawer.global_position
	await frames(5)
	check(drawer.usable() and not edda.usable(), "drawer nine can be opened")
	drawer.use()
	await frames(2)
	await skip_scenes()
	await frames(4)
	check(Party.has_mark(&"gn_morning") and not drawer.usable(), "the first year was in it")
	check(level.side_area.title == "THE WORKS" and hero.visible, "they're back from the memory")
	hero.global_position = edda.global_position
	await frames(5)
	check(edda.usable(), "Edda can be woken")
	edda.use()
	await frames(2)
	await skip_scenes()
	await frames(6)
	check(Party.has_mark(&"gn_done") and Party.quests_done.has(QUEST), "Volt gives them back, and the quest is over")
	check(Party.owned.has(&"eddas_brush"), "Volt keeps the brush")
	check(hero.visible and level.side_area.title == "THE WORKS" and run._light_left < 0.5, "the lights in the works are down")
	check(hero.global_position.distance_to(from + Vector2(280, 1400)) < 30.0, "they're by the lift (%s)" % (hero.global_position - from))

	await open_ward()
	check(level.get_node_or_null("TenFight") == null, "next visit: nobody to fight")
	check(place.get_node_or_null("People/EddaMarsh") == null and place.get_node("People/TenResting").visible, "Edda has gone home, and Ten is by the bench")
	pair(&"renji", &"sakura")
	check(not shop().locked(), "anybody can go down now")
	level.queue_free()
	level = null
	await frames(4)

	var hub: Node = load("res://scenes/hub/safehouse.tscn").instantiate()
	add_child(hub)
	await frames(6)
	check(hub.get_node("People/Edda").visible, "Edda lives in the bunker")
	hub.queue_free()

	print("%d failure(s)" % failures.size())
	Music.stop()
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)
