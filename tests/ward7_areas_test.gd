extends Node
## Headless test for the areas around Ward-7's rooftops (scenes/areas/ward7_*):
## every jump on their routes is made with real inputs, and everything placed in
## them (lore, art, doors) exists.
## Run:  godot --headless --path . res://tests/ward7_areas_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")

## For each area: where to stand, which way to jump, and the height to land at.
const ROUTES := {
	"ward7_tenement_row": [
		["street to fire escape 1", Vector2(730, 0), 1, -54],
		["fire escape 1 to 2", Vector2(895, -54), 1, -108],
		["fire escape 2 to 3", Vector2(965, -108), -1, -162],
		["fire escape 3 to 4", Vector2(895, -162), 1, -216],
		["fire escape 4 to the roof porch", Vector2(965, -216), -1, -270],
		["street to market crate", Vector2(1510, 0), 1, -40],
		["crate to stall 1", Vector2(1590, -40), 1, -84],
		["stall 1 to stall 2", Vector2(1770, -84), 1, -84],
		["stall 2 to stall 3", Vector2(2000, -84), 1, -100],
		["stall 3 to plank 1", Vector2(2250, -100), 1, -150],
		["plank 1 to plank 2", Vector2(2320, -150), -1, -204],
		["plank 2 to plank 3", Vector2(2130, -204), -1, -250],
		["plank 3 to plank 4", Vector2(1930, -250), -1, -296],
		["street to backroom crate", Vector2(2890, 0), 1, -54],
		["crate to backroom roof", Vector2(2990, -54), 1, -110],
		["street to landing 1", Vector2(3530, 0), 1, -54],
		["landing 1 to 2", Vector2(3770, -54), 1, -108],
		["landing 2 to 3", Vector2(4090, -108), 1, -162],
		["landing 3 to 4", Vector2(4170, -162), -1, -216],
		["landing 4 to 5", Vector2(3870, -216), -1, -270],
		["landing 5 to 6", Vector2(3790, -270), 1, -324],
		["landing 6 to the roof landing", Vector2(4070, -324), 1, -378],
	],
}

var failures: Array[String] = []
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	_run.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func jump(start: Vector2, dir: float, land_y: float, what: String) -> void:
	input.axis = 0.0
	hero.global_position = start
	hero.velocity = Vector2.ZERO
	await frames(8)
	input.axis = dir
	input.press(&"jump")
	var landed := false
	for i in 150:
		await get_tree().physics_frame
		if i > 6 and hero.is_on_floor():
			landed = true
			break
	input.axis = 0.0
	input.release(&"jump")
	await frames(2)
	check(landed and absf(hero.global_position.y - land_y) < 3.0,
		"%s (landed at %.0f, %.0f)" % [what, hero.global_position.x, hero.global_position.y])


func _run() -> void:
	Party.reset()
	print("Ward-7 areas test")
	for id: String in ROUTES:
		print(id)
		var area: Node2D = load("res://scenes/areas/%s.tscn" % id).instantiate()
		area.get_node("Enemies").free()
		add_child(area)
		hero = HERO.instantiate()
		add_child(hero)
		hero.input = input
		await frames(5)
		check(area.find_children("*", "MeshInstance3D", true, false).size() >= 100, "loads its 3D set")
		check(area.find_children("*", "OmniLight3D", true, false).size() >= 30, "turns set markers into lights")
		for node in area.get_node("Stage/Lore").get_children():
			check(Party.lore_items.has(node.lore_id), "lore entry '%s' exists" % node.lore_id)
		for r: Array in ROUTES[id]:
			await jump(r[1], r[2], r[3], r[0])
		hero.free()
		area.free()
	await _connected()
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)


## The areas as part of the real stage: in by one door and out by the other,
## a fall inside stays inside, and the side quests can be finished.
func _connected() -> void:
	print("inside ward7.tscn")
	Party.reset()
	var stage: Ward7Level = load("res://scenes/levels/ward7.tscn").instantiate()
	add_child(stage)
	hero = stage.hero
	hero.input = input
	input.axis = 0.0
	await frames(10)
	var row: SideDistrict = stage.get_node("Areas/TenementRow")
	var down: BuildingDoor = stage.get_node("Stage/Doors/StreetDoor1")
	check(down.travel(hero), "the first stairhead leads down")
	await frames(5)
	check(stage.side_area != null and stage.side_area.title == "TENEMENT ROW", "arrives in Tenement Row")
	check(row.get_node("Set3D").visible and not stage.get_node("Set3D/Ward").visible, "only the street's 3D is drawn")
	check(is_equal_approx(row.get_node("Set3D").global_position.y, -row.global_position.y / stage.px_per_metre), "the 3D sits at the street's depth")
	check(row.get_node("Set3D").find_children("*", "AnimatedSprite3D", true, false).size() == 4, "the market people are there")
	hero.global_position = row.to_global(Vector2(1560, 0))
	hero.velocity = Vector2.ZERO
	await frames(20)
	check(stage._side_spawn.is_equal_approx(row.to_global(Vector2(1560, 0))), "the market checkpoint counts")

	for pair in [["InesQuest", ""], ["MotherQuest", "Kite"]]:
		var giver: QuestGiver = row.get_node("Stage/Quests/" + pair[0])
		giver.use()
		check(Party.quests_active.has(giver.quest_id), "%s starts" % giver.quest_id)
	for e in row.get_node("Enemies").get_children():
		e.defeated.emit(e)
	hero.global_position = row.to_global(Vector2(1745, -296))
	hero.velocity = Vector2.ZERO
	await frames(10)
	for id in ["InesQuest", "MotherQuest"]:
		var giver: QuestGiver = row.get_node("Stage/Quests/" + id)
		giver.use()
		check(Party.quests_done.has(giver.quest_id), "%s can be finished" % giver.quest_id)
	check(row.get_node("People/Mother").awake, "the woman wakes")

	var up: BuildingDoor = row.get_node("Stage/Doors/Block9RoofDoor")
	check(up.travel(hero), "the top of Block 9 leads back to the roofs")
	await frames(10)
	check(stage.side_area == null and absf(hero.global_position.x - 2110.0) < 30.0 and hero.is_on_floor(), "comes out on the third roof")
	check(stage.get_node("Set3D/Ward").visible, "the rooftops are drawn again")
	stage.free()
