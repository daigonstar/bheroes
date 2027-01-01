extends Node
## Kuro stays cold unless "Thirty-Two" is finished, and so does everything that
## goes with it: what Kuro says, where the mat is, how Kuro is with Astrella, and
## the scene where she is glad. (docs/dev/hero-missions.md)

const WARD7 := "res://scenes/levels/ward7.tscn"
const HUB := "res://scenes/hub/safehouse.tscn"
const GLAD := &"astrella_kuro_glad"
const QUEST := &"thirty_two"
## Every scene Astrella has with Kuro on the main route: the stage, the node, its lines.
const MEETINGS := [
	["res://scenes/levels/flooded_metro.tscn", "ChoirTrap", "warning"],
	["res://scenes/levels/dock19.tscn", "Stage/Story/PierAstrella", "lines"],
	["res://scenes/levels/city_centre.tscn", "Stage/Story/RoofAstrella", "lines"],
]

var failures := 0


func check(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	if not ok:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## The story up to some chapter, with Kuro's mission done or not.
func story(chapters: int, done: bool) -> void:
	Party.start_over()
	Party.join(&"sakura")
	Party.join(&"kuro")
	Party.join(&"volt")
	for id: StringName in [&"cinder_ward", &"ward7", &"flooded_metro", &"dock19", &"city_centre"].slice(0, chapters):
		Party.cleared_missions.append(id)
	if chapters > 2:
		Party.mark(AstralSight.MARK)
	if done:
		Party.mark(&"tw_done")
		Party.quests_done.append(QUEST)


func _ready() -> void:
	StoryScene.openings = false
	await _meetings()
	await _reunion()
	await _bunker()
	Party.start_over()
	Music.stop()
	Sfx.stop_all()
	await frames(4)
	print("kuro_opens_up_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


func _meetings() -> void:
	print("Astrella and Kuro on the way")
	for m: Array in MEETINGS:
		var stage: Node = load(m[0]).instantiate()  # only read, never started
		var lines: PackedStringArray = stage.get_node(m[1]).get(m[2])
		stage.free()
		story(1, false)
		var cold := "\n".join(StoryCaption.so_far(lines))
		story(1, true)
		var warm := "\n".join(StoryCaption.so_far(lines))
		Party.mark(GLAD)
		var again := "\n".join(StoryCaption.so_far(lines))
		check(cold != warm and not cold.contains(String(GLAD)), "%s: Kuro avoids her until the mission is done" % m[1])
		check(not cold.containsn("suzu") and not cold.containsn("sister"), "...and she gives nothing away")
		check(warm.contains("@mark " + GLAD) and warm.contains("Suzu"), "...then Kuro stays, says the name, and she is glad")
		check(again.contains("ASTRELLA:") and again.contains("KURO:"), "...and they still talk if she was glad before")


func _reunion() -> void:
	print("She is glad")
	for path: String in [WARD7, "res://scenes/levels/flooded_metro.tscn", "res://scenes/levels/dock19.tscn", "res://scenes/levels/city_centre.tscn"]:
		story(5, true)
		Party.set_pair([&"renji", &"kuro"] as Array[StringName])
		var stage: CinderWardLevel = load(path).instantiate()
		add_child(stage)
		await frames(5)
		for enemy in get_tree().get_nodes_in_group(&"cinder_enemy"):
			enemy.process_mode = Node.PROCESS_MODE_DISABLED
		var scene: StoryScene = stage.get_node("Stage/Story/AstrellaGlad")
		if path == WARD7:
			Party.set_pair([&"renji", &"sakura"] as Array[StringName])
			check(not scene._wanted(), "not without Kuro")
			Party.set_pair([&"renji", &"kuro"] as Array[StringName])
			Party.keepsakes.erase(&"tw_done")
			check(not scene._wanted(), "not before the mission is done")
			Party.mark(&"tw_done")
			Party.keepsakes.erase(AstralSight.MARK)
			check(not scene._wanted(), "not before they have met her")
			Party.mark(AstralSight.MARK)
		stage.hero.global_position = scene.global_position + Vector2(8, 0)
		for i in 90:
			await get_tree().physics_frame
			if scene.playing:
				break
		check(scene.playing, "%s: she comes to find Kuro" % path.get_file())
		scene.skipped = true
		for i in 300:
			await get_tree().physics_frame
			if not scene.playing:
				break
		check(not scene.playing and stage.hero.visible and Party.has_mark(GLAD) and not scene._wanted(), "...once")
		stage.queue_free()
		await frames(4)


func _bunker() -> void:
	print("At home")
	for done: bool in [false, true]:
		story(5, done)
		var hub: SafehouseHub = load(HUB).instantiate()
		add_child(hub)
		await frames(5)
		var mat: Node3D = hub.get_node("Props/KuroMat").sprite
		var by_sofa: Node3D = hub.get_node("Props/KuroMatByTheSofa").sprite
		check((mat != null and mat.visible) != done and (by_sofa != null and by_sofa.visible) == done, "the mat is %s" % ("by the sofa" if done else "still by the wall"))
		var kuro: Node2D = hub.get_node("People/Kuro")
		check((kuro.position.x < 1500.0) == done and is_equal_approx(kuro.position.y, -192.0), "...and so is Kuro (%.0f, %.0f)" % [kuro.position.x, kuro.position.y])
		check((hub.get_node("Scenes/KuroSitsDown") as HubScene).due() == done, "Kuro comes to sit with them: %s" % done)
		var said := "\n".join((hub.get_node("Stations/Kuro") as HubStation).words())
		check(said.contains("Your sister") == done and not said.contains("thirty_two"), "...and tells Renji about it: %s" % done)
		hub.queue_free()
		await frames(4)
