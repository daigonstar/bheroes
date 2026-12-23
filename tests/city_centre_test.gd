extends Node
## Headless test of the City Centre's routes: every jump and lift in the main
## street, the roofs and the ten side areas is made with real inputs.
## Run:  godot --headless --path . --fixed-fps 60 res://tests/city_centre_test.tscn

const HERO := preload("res://scenes/heroes/hero.tscn")
## For each part of the ward: where to stand, which way to jump (0 = straight
## up), and the height to land at. A jump on or off a moving platform adds its
## name and which end it waits at (0 = where it starts).
const ROUTES := {
	"city_centre": [
		["bay to the crate", Vector2(530, 0), 1, -40],
		["crate to gantry 1", Vector2(650, -40), 1, -94],
		["gantry 1 to 2", Vector2(825, -94), 1, -148],
		["street to the parcel lockers", Vector2(2215, 0), 1, -54],
		["lockers to awning 2", Vector2(2360, -54), 1, -106],
		["awning 2 to 3", Vector2(2540, -106), 1, -158],
		["awning 3 to 4", Vector2(2710, -158), 1, -210],
		["awning 4 to the footbridge", Vector2(2890, -210), 1, -262],
		["footbridge to sign ledge 1", Vector2(3030, -262), 1, -316],
		["sign ledge 1 to 2", Vector2(3170, -316), 1, -370],
		["sign ledge 2 to 3", Vector2(3340, -370), 1, -424],
		["sign ledge 3 to the top of the big screen", Vector2(3530, -424), 1, -478],
		["street to the far lockers", Vector2(3990, 0), -1, -54],
		["far lockers to awning 7", Vector2(3840, -54), -1, -106],
		["awning 7 to 6", Vector2(3790, -106), 1, -158],
		["awning 6 to 5", Vector2(3840, -158), -1, -210],
		["awning 5 to the footbridge", Vector2(3690, -210), -1, -262],
		["lobby to staff stair 1", Vector2(6530, 0), 1, -54],
		["staff stair 1 to 2", Vector2(6680, -54), 1, -108],
		["staff stair 2 to 3", Vector2(6740, -108), -1, -162],
		["staff stair 3 to the lift", Vector2(6700, -162), 1, -200, "StaffLift", 0],
		["lift to the roofs", Vector2(6880, -550), 1, -560, "StaffLift", 1],
		["lift to the clinic roof", Vector2(6780, -550), -1, -560, "StaffLift", 1],
		["over the gap in the clinic roof", Vector2(6570, -560), -1, -560],
		["clinic roof to unit 1", Vector2(5890, -560), -1, -614],
		["unit 1 to unit 2", Vector2(5770, -614), -1, -666],
		["roof 1 to roof 2", Vector2(7310, -560), 1, -600],
		["roof 2 to board 1", Vector2(7400, -600), 1, -654],
		["board 1 to 2", Vector2(7540, -654), 1, -706],
		["board 2 to 3", Vector2(7710, -706), 1, -760],
		["roof 2 to the gondola", Vector2(7725, -600), 1, -600, "Gondola", 0],
		["gondola to roof 3", Vector2(8095, -600), 1, -600, "Gondola", 1],
		["roof 3 to the skylight lift", Vector2(8750, -600), 1, -596, "SkylightLift", 1],
		["skylight lift to Ward Zero", Vector2(8880, -20), 1, 0, "SkylightLift", 0],
		["Ward Zero to rack 1", Vector2(9390, 0), 1, -54],
		["rack 1 to 2", Vector2(9540, -54), 1, -106],
		["rack 2 to 3", Vector2(9720, -106), 1, -54],
	],
	"centre_backstreets": [
		["lane to the bins", Vector2(530, 0), 1, -40],
		["bins to fire escape 1", Vector2(650, -40), 1, -94],
		["fire escape 1 to 2", Vector2(810, -94), 1, -148],
		["fire escape 2 to 3", Vector2(880, -148), -1, -202],
		["fire escape 3 to 4", Vector2(820, -202), 1, -256],
		["fire escape 4 to the pawnshop roof", Vector2(1010, -256), 1, -300],
		["pawnshop roof to pipe 1", Vector2(1470, -300), 1, -300],
		["pipe 1 to 2", Vector2(1630, -300), 1, -352],
		["pipe 2 to 3", Vector2(1810, -352), 1, -404],
		["pawnshop floor to shelf 1", Vector2(1100, 0), 1, -54],
		["shelf 1 to 2", Vector2(1230, -54), 1, -108],
		["shelf 2 to the top shelf", Vector2(1290, -108), -1, -162],
	],
	"centre_silver_arcade": [
		["floor 1 to the stairs", Vector2(1170, 0), 1, -54],
		["up the stairs", Vector2(1270, -54), 0, -108],
		["stairs to floor 2", Vector2(1210, -108), -1, -162],
		["stairs to the far side of floor 2", Vector2(1330, -108), 1, -162],
		["floor 2 to the stairs", Vector2(430, -162), -1, -216],
		["up the stairs", Vector2(330, -216), 0, -270],
		["stairs to floor 3", Vector2(390, -270), 1, -324],
		["floor 3 to the stairs", Vector2(1170, -324), 1, -378],
		["up the stairs", Vector2(1270, -378), 0, -432],
		["stairs to floor 4", Vector2(1210, -432), -1, -486],
		["stairs to the far side of floor 4", Vector2(1330, -432), 1, -486],
	],
	"centre_skyline_gardens": [
		["lobby to the guest lift", Vector2(1160, 0), 1, -20, "GuestLift", 0],
		["guest lift to the gallery", Vector2(1200, -400), -1, -400, "GuestLift", 1],
		["gallery to hedge 1", Vector2(1050, -400), -1, -454],
		["hedge 1 to 2", Vector2(910, -454), -1, -508],
		["hedge 2 to 3", Vector2(750, -508), -1, -562],
		["hedge 3, catching the edge of the gala", Vector2(590, -562), -1, -670],
		["hedge 4 to the gala", Vector2(520, -616), 1, -670],
		["gala to terrace 1", Vector2(1230, -670), 1, -724],
		["terrace 1 to 2", Vector2(1270, -724), -1, -778],
		["terrace 2 to 3", Vector2(1210, -778), 1, -832],
		["terrace 3 to 4", Vector2(1270, -832), -1, -886],
		["terrace 4 to the roof garden", Vector2(1120, -886), -1, -940],
		["roof garden to pergola 1", Vector2(400, -940), -1, -994],
		["pergola 1 to 2", Vector2(250, -994), -1, -1048],
	],
	"centre_last_platform": [
		["platform back to stair 4", Vector2(1190, 216), -1, 206],
		["stair 4 to 3", Vector2(1120, 206), -1, 152],
		["stair 3 to 2", Vector2(1050, 152), -1, 98],
		["stair 2 to 1", Vector2(980, 98), -1, 44],
		["stair 1 to the concourse", Vector2(910, 44), -1, 0],
		["platform to the kiosk", Vector2(1260, 216), 1, 166],
		["kiosk to the train roof", Vector2(1370, 166), 1, 112],
		["train roof to sign 1", Vector2(1930, 112), 1, 58],
		["sign 1 to 2", Vector2(2100, 58), 1, 4],
		["sign 2 to the gantry at the wall", Vector2(2280, 4), 1, -50],
	],
	"centre_recovery": [
		["floor to the first gallery", Vector2(830, 0), 1, -54],
		["gallery 1 to 2", Vector2(970, -54), 1, -108],
		["gallery 2 to the records", Vector2(1150, -108), 1, -162],
	],
	"centre_interchange": [
		["hall to step 1", Vector2(600, 0), 1, -54],
		["step 1 to 2", Vector2(750, -54), 1, -108],
		["step 2 to the gallery", Vector2(910, -108), 1, -162],
		["gallery to gantry 1", Vector2(1710, -162), 1, -216],
		["gantry 1 to 2", Vector2(1750, -216), -1, -270],
		["gantry 2 to the high walk", Vector2(1580, -270), -1, -324],
		["low platform back to stair 2", Vector2(2280, 162), -1, 108],
		["stair 2 to 1", Vector2(2180, 108), -1, 54],
		["stair 1 to the hall", Vector2(2110, 54), -1, 0],
	],
	"centre_high_platform": [
		["deck to rib 1", Vector2(430, 0), 1, -54],
		["rib 1 to 2", Vector2(590, -54), 1, -108],
		["rib 2 to 3", Vector2(760, -108), 1, -162],
		["rib 3 to the canopy", Vector2(930, -162), 1, -216],
		["canopy to the mast", Vector2(1530, -216), 1, -270],
		["mast 1 to 2", Vector2(1590, -270), -1, -324],
		["mast 2 to the aerial", Vector2(1450, -324), -1, -378],
	],
	"centre_night_market": [
		["market to shutter 1", Vector2(520, 0), 1, -54],
		["shutter 1 to 2", Vector2(670, -54), 1, -108],
		["shutter 2 to the upper floor", Vector2(830, -108), 1, -162],
		["far side, market to shutter 4", Vector2(2070, 0), -1, -54],
		["shutter 4 to 3", Vector2(1930, -54), -1, -108],
		["shutter 3 to the upper floor", Vector2(1790, -108), -1, -162],
	],
	"centre_hidden_rooms": [
		["studio floor to the amp", Vector2(380, 0), 1, -54],
		["amp to the rack", Vector2(530, -54), 1, -108],
		["flat floor to the shelf", Vector2(1680, 0), 1, -54],
		["shelf to the top shelf", Vector2(1815, -54), 1, -108],
		["watching room to the desk", Vector2(2680, 0), 1, -54],
		["desk to the bank", Vector2(2840, -54), 1, -108],
	],
	"centre_buried_river": [
		["river bed to the block", Vector2(445, 0), 1, -44],
		["river bed to pipe 1", Vector2(820, 0), 1, -54],
		["pipe 1 to 2", Vector2(980, -54), 1, -108],
		["pipe 2 to 3", Vector2(1030, -108), -1, -162],
		["pipe 3 to 4", Vector2(980, -162), 1, -216],
		["pipe 4 to 5", Vector2(1030, -216), -1, -270],
		["pipe 5 to 6", Vector2(980, -270), 1, -324],
		["pipe 6 to 7", Vector2(1030, -324), -1, -378],
		["pipe 7 to 8", Vector2(980, -378), 1, -432],
		["pipe 8 to the culvert", Vector2(1140, -432), 1, -486],
		["river bed to the low pipe", Vector2(1460, 0), 1, -54],
		["low pipe to the ticket", Vector2(1610, -54), 1, -108],
	],
}

var failures: Array[String] = []
var hero: HeroController
var input := ScriptedInput.new()


func _ready() -> void:
	StoryScene.openings = false
	Party.join(&"sakura")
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
	var stood := absf(hero.global_position.y - start.y) < 4.0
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
	check(stood and landed and absf(hero.global_position.y - land_y) < 4.0,
		"%s (%slanded at %.0f, %.0f)" % [what, "" if stood else "nothing to stand on, ", hero.global_position.x, hero.global_position.y])


## A caption holds two lines. Anything longer would lose its end.
func _captions(area: Node) -> void:
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	var line_h := font.get_multiline_string_size("A", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).y
	var width := StoryCaption.BOX.size.x - 18
	var long: Array[String] = []
	for node in [area] + area.find_children("*", "", true, false):
		for p in node.get_property_list():
			if p["type"] == TYPE_PACKED_STRING_ARRAY and p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				for line: String in node.get(p["name"]):
					if font.get_multiline_string_size(line.substr(line.find(":") + 1).strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, width, 8).y > line_h * 2.5:
						long.append(line)
	check(long.is_empty(), "every line of talk fits its caption %s" % [long if long else ""])


func _run() -> void:
	print("City Centre test")
	for id: String in ROUTES:
		print(id)
		Party.reset()
		var main := id == "city_centre"
		var area: Node2D = load("res://scenes/%s/%s.tscn" % ["levels" if main else "areas", id]).instantiate()
		_captions(area)
		if main:
			# Only the ground of it: people, fights, falls and quests have their own test.
			for part in ["Stage/Story", "Stage/Pits", "Stage/Hazards", "Stage/Ambushes", "Stage/SearchLights", "Stage/Quests", "Stage/Keepsakes", "Areas"]:
				area.get_node(part).free()
		for enemy in area.get_node("Enemies").get_children() if area.has_node("Enemies") else []:
			enemy.free()
		for part in ["Stage/Keepsakes", "Stage/Ambushes"]:
			if area.has_node(part):
				for thing in area.get_node(part).get_children():
					if thing is KeepsakePickup:
						check(Party.get_collectable(thing.collectable_id) != null, "collectable '%s' exists" % thing.collectable_id)
					thing.free()  # picking one up stops the hero for a moment
		add_child(area)
		if main:
			hero = (area as CityCentreLevel).hero
			(area as CityCentreLevel).boss.queue_free()
			(area as CityCentreLevel).boss = null
		else:
			hero = HERO.instantiate()
			add_child(hero)
		hero.input = input
		await frames(5)
		check(area.find_children("*", "MeshInstance3D", true, false).size() >= 20, "loads its 3D set")
		for r: Array in ROUTES[id]:
			if r.size() > 4:
				var p: MovingPlatform = area.get_node("Stage/Platforms/" + r[4])
				p.set_cycle_time(0.0 if r[5] == 0 else p.wait_time + p.travel_time)
			await jump(r[1], r[2], r[3], r[0])
		if not main:
			hero.free()
		area.free()
		await frames(2)
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(5)
	get_tree().quit(1 if failures.size() else 0)
