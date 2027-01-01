extends Node
## Headless test that levels keep pace with the story. It adds up every enemy,
## boss and side quest in each ward, plays the wards in order on paper, and
## checks the level at the end of each: once for somebody who sticks to the main
## path and once for somebody who does everything. Run:
##   godot --headless --path . res://tests/leveling_test.tscn
## Add or move enemies, change XP, and the printed levels show what it did.

## What each ward's own boss fight pays: scenes the fight brings in, and the
## extra enemies it calls (written XP).
const BOSS_SCENES := {
	&"cinder_ward": ["escort_sergeant"], &"ward7": ["relay_captain"],
	&"flooded_metro": ["arch_cantor"], &"dock19": [], &"city_centre": ["clinic_director"],
	&"ward3": ["chrono"],
}
const BOSS_HELPERS := {&"cinder_ward": 20, &"ward7": 30, &"flooded_metro": 60, &"dock19": 0, &"city_centre": 20, &"ward3": 0}
## How far from a ward's hero_level the main path may end, and doing everything.
const MAIN_SLACK := 1
const ALL_SLACK := 1

var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func _run() -> void:
	print("Leveling test")
	_rules()
	var wards := []
	for mission in MissionData.all():
		wards.append(_count(mission))
	_play(wards, false)
	_play(wards, true)
	print("Result: %s" % ("PASS" if failures.is_empty() else "%d FAILED" % failures.size()))
	get_tree().quit(0 if failures.is_empty() else 1)


func _rules() -> void:
	Party.reset()
	Party.gain_kill_xp(100, 4)
	check(Party.get_xp(&"renji") == 100, "a first-ward kill pays what's written")
	Party.gain_kill_xp(10, 8)
	check(Party.get_xp(&"renji") == 120, "a ward made for level 8 pays double")
	Party.reset()
	Party.levels[&"renji"] = 5
	Party.gain_kill_xp(100, 4)
	check(Party.get_xp(&"renji") == 25, "one level ahead of the ward, a kill pays a quarter")
	Party.levels[&"renji"] = 6
	Party.gain_kill_xp(100, 4)
	check(Party.get_xp(&"renji") == 35, "two levels ahead of it, a tenth")
	Party.gain_xp(100)
	check(Party.get_xp(&"renji") == 135, "hero and board quest XP is paid in full")
	Party.gain_xp(100, 4)
	check(Party.get_xp(&"renji") == 145, "ward side quest XP tapers when ahead of the ward")


func _count(mission: MissionData) -> Dictionary:
	var out := {"mission": mission, "main": [], "side": [], "boss": [], "quests": []}
	var stage: Node = (load(mission.scene) as PackedScene).instantiate()
	for node in stage.find_children("*", "", true, false):
		if node is Enemy and not node.passive:
			var in_side := false
			var above: Node = node
			while above and above != stage:
				in_side = in_side or above.scene_file_path.begins_with("res://scenes/areas/")
				above = above.get_parent()
			out["side" if in_side else "main"].append(node.xp_reward)
		elif node is IgnisDuel:
			out.boss.append(node.xp_reward)
	stage.free()
	for boss: String in BOSS_SCENES.get(mission.id, []):
		var enemy := (load("res://scenes/enemies/%s.tscn" % boss) as PackedScene).instantiate() as Enemy
		out.boss.append(enemy.xp_reward)
		enemy.free()
	out.boss.append(BOSS_HELPERS.get(mission.id, 0))
	check(BOSS_SCENES.has(mission.id), "%s: its boss is listed in this test" % mission.id)
	for quest: QuestData in Party.quests.values():
		if quest.ward == mission.id and quest.hero == &"":
			out.quests.append(quest.reward_xp)
	return out


func _play(wards: Array, everything: bool) -> void:
	print("Doing everything" if everything else "Sticking to the main path")
	Party.reset()
	for ward: Dictionary in wards:
		var mission: MissionData = ward.mission
		var kills: Array = ward.main + (ward.side if everything else [])
		for amount: int in kills:
			Party.gain_kill_xp(amount, mission.hero_level)
		if everything:
			for amount: int in ward.quests:
				Party.gain_xp(amount, mission.hero_level)
		for amount: int in ward.boss:
			Party.gain_kill_xp(amount, mission.hero_level)
		var level := Party.get_level(&"renji")
		var slack := ALL_SLACK if everything else MAIN_SLACK
		check(absi(level - mission.hero_level) <= slack, "%s ends at level %d (made for %d)" % [mission.id, level, mission.hero_level])
