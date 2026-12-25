extends Node
## Headless test for Kuro's side mission, "Thirty-Two"
## (docs/dev/hero-missions.md): only he opens it, the workshop can be crossed
## under the lamps, the Tailor breaks three times and then wears Suzu, Kuro fights that one alone, Tam can't be beaten by hitting
## him but tires when he's blocked, and the ward is different afterwards.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/thirty_two_test.tscn

const QUEST := &"thirty_two"
const PLACE := ^"Areas/Tailor"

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
	level = load("res://scenes/levels/ward7.tscn").instantiate()
	add_child(level)
	await frames(4)
	hero = level.hero
	hero.input = input
	place = level.get_node(PLACE)
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.queue_free()


func pair(a: StringName, b: StringName) -> void:
	Party.set_pair([a, b] as Array[StringName])


func hatch() -> BuildingDoor:
	return level.get_node("Stage/Doors/TailorHatch")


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


## The grandmother's quiet step.
func haru(boss: Tailor) -> void:
	for i in 400:
		await get_tree().physics_frame
		if boss.out_of_sight:
			break
	check(boss.out_of_sight, "Haru goes out of sight")
	for i in 200:
		await get_tree().physics_frame
		if not boss.out_of_sight:
			break
	check(boss.global_position.x < hero.global_position.x and boss.facing == 1, "...and comes back on the left")


func _run() -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.mark(&"ward7_relay_talk")
	await open_ward()
	var giver: QuestGiver = level.get_node("Quests/KuroListens")
	check(not giver.usable() and hatch().locked(), "nothing happens before the ward is finished")
	Party.cleared_missions.append(&"ward7")
	pair(&"renji", &"sakura")
	check(not giver.usable(), "...or without Kuro")
	pair(&"sakura", &"kuro")
	check(giver.usable(), "Kuro hears it when he's brought back, whoever he's with")
	giver.use()
	check(Party.quests_active.has(QUEST) and Party.has_mark(&"tw_asked"), "asking him starts the quest")
	check(hatch().locked(), "the hatch is still only a hatch")
	await stand(level.get_node("Stage/Story/LioAtTheTank").global_position)
	check(Party.has_mark(&"tw_lio") and not hatch().locked(), "Lio says where the Tailor is")
	await stand(level.get_node("Stage/Story/TamRunsPast").global_position)
	check(Party.has_mark(&"tw_seen"), "somebody runs past over the roofs")
	pair(&"renji", &"sakura")
	check(hatch().locked(), "nobody goes down without him")
	pair(&"renji", &"kuro")

	# The layout the 3D set was built from.
	var made = JSON.parse_string(JSON.stringify(StageLayout.collect(place, place.px_per_metre)))
	var saved = JSON.parse_string(FileAccess.get_file_as_string(place.layout_path))
	made.erase("comment")
	saved.erase("comment")
	for key: String in ["solids", "side_areas", "doors", "checkpoints", "lore", "search_lights"]:  # it was written with the place at 0, 0
		for thing: Dictionary in made[key]:
			if thing.has("y"):
				thing["y"] -= place.global_position.y
			if thing.has("spawn"):
				thing["spawn"][1] -= place.global_position.y
	check(JSON.stringify(made, "", true) == JSON.stringify(saved, "", true), "layout.json matches the scene (if not: open and save ward7_tailor.tscn)")

	# Down the hatch and through the shop.
	var from := place.global_position
	hatch().travel(hero)
	await frames(5)
	check(level.side_area != null and level.side_area.title == "THE TAILOR'S", "the hatch leads to the workshop")
	await skip_scenes()
	for i in 1500:
		if StoryScene.showing:
			await skip_scenes()
		input.axis = 1.0
		await get_tree().physics_frame
		if hero.global_position.x > from.x + 2200.0:
			break
	input.axis = 0.0
	check(hero.global_position.x > from.x + 2190.0 and hero.is_on_floor(), "the cutting room can be walked under the shelves (%s)" % hero.global_position)
	for m: StringName in [&"tw_shop", &"tw_racks"]:
		check(Party.has_mark(m), "%s was seen on the way" % m)
	for lamp: SearchLight in place.get_node("Stage/SearchLights").get_children():
		lamp.set_process(false)
		lamp.set_physics_process(false)
	for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
		enemy.queue_free()

	# The Tailor.
	var fight: TailorFight = level.get_node("TailorFight")
	hero.global_position = Vector2(fight.trigger_x + 5.0, fight.floor_y)
	await frames(3)
	check(fight.phase == 1, "the Tailor meets them on the fitting floor")
	await skip_scenes()
	for i in 400:
		if is_instance_valid(fight.tailor) and not fight.tailor.frozen:
			break
		await get_tree().physics_frame
	var boss := fight.tailor
	hero._invulnerable = 9999.0
	boss._enter(Enemy.State.CHASE)
	boss.facing = -1
	var before := boss.hp
	boss.take_hit(hit(100, 1))
	var front := before - boss.hp
	before = boss.hp
	boss.take_hit(hit(100, -1))
	check(before - boss.hp > front * 2, "Genzo feels it from behind (%d, %d from the front)" % [before - boss.hp, front])
	for style in 3:
		boss._enter(Enemy.State.RECOVER)
		boss.take_hit(hit(5000, -1))
		check(boss.hp >= boss.lowest_hp() and boss._broken, "one hit can't take more than one of them")
		await skip_scenes()
		await frames(4)
		check(boss.style == style + 1 and not boss.frozen, "...and the Tailor puts on the next (%d)" % boss.style)
		hero._invulnerable = 9999.0
		if style != 1:
			continue
		await haru(boss)
	check(Party.lead.id == &"kuro" and hero.fights_alone and not hero.can_switch and hero.fury > 1.0, "Suzu's is Kuro's to fight, alone and past caring")
	check(level.side_area.title == "THE TAILOR'S" and level.camera.limit_left == int(fight.arena_left - 16.0), "...back from the long hall, with the arena closed")
	var hopped := false
	for i in 900:
		await get_tree().physics_frame
		hero.global_position.x = clampf(hero.global_position.x, boss.global_position.x - 60.0, boss.global_position.x + 60.0)
		if boss.state == Enemy.State.ATTACK and boss.current_move.id == &"catch_up":
			hopped = true
			break
	check(hopped, "her form has the small hop in it")
	before = boss.hp
	boss.take_hit(hit(20))
	check(boss.hp < before and boss.state == Enemy.State.STAGGER, "hit in the hop, the Tailor reels")
	hero._invulnerable = 0.0
	hero.take_hit(hit(5, -hero.facing))
	check(hero.state != HeroController.State.HURT, "a blow doesn't stop Kuro now")
	hero._invulnerable = 9999.0
	boss._enter(Enemy.State.RECOVER)
	boss.hp = 1
	boss.take_hit(hit(50))
	for i in 600:  # hit-stop runs on the wall clock, so not a fixed number
		await get_tree().physics_frame
		if StoryScene.showing:
			break
	await skip_scenes()
	await frames(4)
	check(fight.phase == 3 and Party.has_mark(&"tw_tailor"), "the Tailor has nobody left to wear")
	check(hero.fury == 1.0 and hero.can_switch and not hero.fights_alone, "Kuro stops, and the others are back")

	# The box, and up.
	var lift: BuildingDoor = place.get_node("Stage/Doors/Lift")
	var box: StorySpot = place.get_node("Stage/Quests/Box")
	check(lift.locked(), "the lift waits for the box")
	hero.global_position = box.global_position
	await frames(5)
	check(box.usable(), "the box can be opened")
	box.use()
	await frames(2)
	await skip_scenes()
	await frames(4)
	check(Party.has_mark(&"tw_bell") and not lift.locked() and not box.usable(), "the bell was in it, and the lift runs")
	check(level.side_area.title == "THE TAILOR'S" and hero.visible, "they're back from the long hall")
	lift.travel(hero)
	await frames(5)
	check(level.side_area.title == "THE HIGH ROOF", "the lift goes to the high roof")

	# Tam.
	var roof: TamFight = level.get_node("TamFight")
	hero.global_position = Vector2(roof.trigger_x + 5.0, roof.floor_y)
	await frames(3)
	await skip_scenes()
	for i in 400:
		if is_instance_valid(roof.tam) and not roof.tam.frozen:
			break
		await get_tree().physics_frame
	check(roof.phase == 1 and Party.lead.id == &"kuro" and not hero.can_switch, "Kuro goes to him by himself")
	var tam := roof.tam
	hero._invulnerable = 0.0
	tam.take_hit(hit(9000))
	check(tam.hp == tam.max_hp, "hitting him does nothing")
	hero.global_position.x = tam.global_position.x - 50.0
	hero.facing = 1
	input.press(&"guard")
	for i in 900:
		await get_tree().physics_frame
		hero.facing = 1 if tam.global_position.x > hero.global_position.x else -1
		if tam.breath() < 0.7:
			break
	input.release(&"guard")
	check(tam.breath() < 0.9, "blocking him wears him out (%.2f)" % tam.breath())
	hero._invulnerable = 9999.0
	tam._breathe(tam.hp)
	await frames(3)
	await skip_scenes()
	await frames(5)
	check(roof.phase == 3 and Party.has_mark(&"tw_done") and Party.quests_done.has(QUEST), "when he's out of breath, the form is danced and the quest is over")
	check(Party.owned.has(&"suzus_bell"), "Kuro keeps the bell")
	check(hero.visible and hero.can_switch and not hero.fights_alone and roof.tam == null, "everybody is back")

	await open_ward()
	check(level.get_node_or_null("TailorFight") == null and level.get_node_or_null("TamFight") == null, "next visit: nobody to fight")
	check(level.get_node("Quests/TamAgain").visible and level.get_node("Quests/LioAgain").visible and not level.get_node("Quests/Lio").visible, "Tam and Lio are at the water tank")
	pair(&"renji", &"sakura")
	check(not hatch().locked(), "anybody can go down now")

	print("%d failure(s)" % failures.size())
	Music.stop()
	Sfx.stop_all()
	level.queue_free()
	await frames(4)
	get_tree().quit(1 if failures else 0)
