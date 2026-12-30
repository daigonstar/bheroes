extends Node
## Everything anybody says: it fits the caption box, the stage directions make
## sense, and nobody talks before they have joined. Then a few scenes are played
## for real. (Voices: docs/story/voices.md. Scenes: docs/dev/cutscenes.md.)

const DIRS := ["res://scenes/levels", "res://scenes/areas", "res://scenes/hub", "res://scenes/story"]
const VERBS := {"cast": 3, "walk": 3, "act": 3, "face": 3, "drop": 3, "leap": 5, "fly": 5, "gone": 2, "clear": 1,
	"camera": 2, "follow": 2, "fade": 2, "hero": 2, "hide": 2, "wait": 2, "cue": 2, "sound": 2, "music": 2, "shake": 2, "mark": 2, "join": 2, "film": 2, "name_nine": 1}
## Everyone here is Renji alone: Cinder Ward can be walked before Sakura joins.
const ALONE := ["res://scenes/levels/cinder_ward.tscn", "res://scenes/levels/cinder_side.tscn", "res://scenes/areas/cinder_heights.tscn"]

## Wards that open after the pier (Dock 19), where Ignis first turns up.
const AFTER_THE_PIER := ["dock19", "city_centre", "centre_"]

## What lines wait for ("?mark KURO: ..."), and every mark a scene leaves.
var waited_for := {}
var marks := {}

var failures := 0
var lines_read := 0
var hollows_waked := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("  FAIL  ", what)


## People already on stage without a @cast.
var in_the_room: Array[String] = []


func _ready() -> void:
	for dir: String in DIRS:
		for file in ResourceLoader.list_directory(dir):
			if file.ends_with(".tscn"):
				_read(dir.path_join(file))
	for id: StringName in waited_for:
		check(marks.has(id) or Party.get_collectable(id) != null or Party.get_quest(id) != null or MissionData.all().any(func(m: MissionData) -> bool: return m.id == id),
			"%s waits for something that can happen: %s" % [waited_for[id], id])
	check(lines_read > 1000, "there is talk to read (%d lines)" % lines_read)
	check(hollows_waked >= 10, "the Hollows that quests wake are found (%d)" % hollows_waked)
	check(not StoryCaption.fits("RENJI: " + "wide words ".repeat(18)), "a line that is too long is noticed")
	_crew()
	await _stage()
	print("story_test: %s" % ("all good" if failures == 0 else "%d failed" % failures))
	get_tree().quit(1 if failures else 0)


## Reads every list of lines in a scene without starting the scene.
func _read(path: String) -> void:
	var state := (load(path) as PackedScene).get_state()
	# In the bunker the people standing about are the actors (HubScene).
	in_the_room.clear()
	for i in state.get_node_count():
		if String(state.get_node_path(i, true)).ends_with("People"):
			var who := String(state.get_node_name(i))
			var played: Variant = HubScene.NODES.find_key(NodePath(who))
			in_the_room.append(played if played else who.to_upper())
	for i in state.get_node_count():
		_ignis_waits(path, state, i)
		_hollow_waits(path, state, i)
		for p in state.get_node_property_count(i):
			var value: Variant = state.get_node_property_value(i, p)
			if state.get_node_property_name(i, p) == &"mark_id":
				marks[value] = true
			if value is PackedStringArray:
				var where := "%s %s.%s" % [path.get_file(), state.get_node_name(i), state.get_node_property_name(i, p)]
				_check_lines(where, value, path in ALONE and state.get_node_property_name(i, p) == &"offer" and not _needs_a_hero(state, i))


## In the wards that open before the pier, a scene with Ignis in it has to wait
## until the duel there is over.
func _ignis_waits(path: String, state: SceneState, node: int) -> void:
	if AFTER_THE_PIER.any(func(ward: String) -> bool: return path.get_file().begins_with(ward)):
		return
	var there := false
	var waits := false
	for p in state.get_node_property_count(node):
		var value: Variant = state.get_node_property_value(node, p)
		if value is PackedStringArray:
			there = there or Array(value).any(func(line: String) -> bool: return line.begins_with("@cast IGNIS "))
		elif state.get_node_property_name(node, p) == &"needs_marks":
			waits = (value as Array).has(&"dock19_manifest")
	check(waits or not there, "%s %s: Ignis isn't seen before the pier" % [path.get_file(), state.get_node_name(node)])


## A Hollow who wakes at the end of a quest does it once their ward's relay is
## down, and there is something to say until then.
func _hollow_waits(path: String, state: SceneState, node: int) -> void:
	var v := {}
	for p in state.get_node_property_count(node):
		v[state.get_node_property_name(node, p)] = state.get_node_property_value(node, p)
	if not v.has(&"quest_id") or not v.has(&"hollow") or v.hollow == NodePath():
		return
	hollows_waked += 1
	var where := "%s %s" % [path.get_file(), state.get_node_name(node)]
	var quest := Party.get_quest(v.quest_id)
	check(quest.steps[-1].needs == [quest.ward], "%s: the last step waits for the ward's relay" % where)
	check(not (v.get(&"held", PackedStringArray()) as PackedStringArray).is_empty(), "%s has lines for while the relay is still up" % where)


## A side mission that is only offered to one hero: they're always there for it.
func _needs_a_hero(state: SceneState, node: int) -> bool:
	for p in state.get_node_property_count(node):
		if state.get_node_property_name(node, p) == &"quest_id":
			var quest := load("res://data/quests/%s.tres" % state.get_node_property_value(node, p)) as QuestData
			return quest != null and quest.hero != &""
	return false


func _check_lines(where: String, lines: PackedStringArray, alone: bool) -> void:
	var talk := false
	for line in lines:
		for c in StoryCaption.conditions(line):
			waited_for[StringName(c.substr(1))] = where
	lines = PackedStringArray(Array(lines).map(StoryCaption.bare))
	for line in lines:
		if line.begins_with("@"):
			_check_direction(where, line, lines)
			continue
		var who := StoryCaption.speaker_of(line)
		if who == "" or who != who.to_upper():
			continue  # not talk: texture folders and the like
		talk = true
		lines_read += 1
		for version in line.replace(" || ", " | ").split(" | "):
			check(StoryCaption.speaker_of(version) != "", "%s: every version of a line has a name: %s" % [where, line])
			check(StoryCaption.fits(version), "%s fits the box: %s" % [where, version])
	if talk and alone:
		Party.start_over()
		check(StoryCaption.for_crew(lines).size() > 1, "%s still makes sense with Renji alone" % where)


func _check_direction(where: String, line: String, lines: PackedStringArray) -> void:
	var w := line.substr(1).split(" ", false)
	var verb := w[0].trim_suffix("+")
	check(VERBS.has(verb), "%s: there is a direction called @%s" % [where, verb])
	check(w.size() >= VERBS.get(verb, 1), "%s: %s says enough" % [where, line])
	if verb == "mark":
		marks[StringName(w[1])] = true
	if verb == "cast":
		check(w.size() < 3 or StoryScene.sheet_path(w[2]) != "", "%s: there is a sheet for %s" % [where, line])
	elif verb in ["walk", "act", "face", "drop", "leap", "fly", "gone"]:
		var there := w[1] in in_the_room
		for other in lines:
			if other == line:
				break
			there = there or other.begins_with("@cast %s " % w[1])
		check(there, "%s: %s is on stage before %s" % [where, w[1], line])
	elif verb == "film":
		check(ResourceLoader.exists("res://scenes/story/%s.tscn" % w[1]), "%s: there is a film called %s" % [where, w[1]])
	elif verb == "sound":
		check(Sfx.EVENTS.has(StringName(w[1])), "%s: there is a sound called %s" % [where, w[1]])


func _crew() -> void:
	Party.start_over()
	var lines := PackedStringArray(["SAKURA: Who's that? | RENJI: Somebody's there.", "SAKURA: Hello!", "KURO (COMM): No.", "RENJI: Right."])
	check(StoryCaption.for_crew(lines) == PackedStringArray(["RENJI: Somebody's there.", "RENJI: Right."]), "only Renji talks at the start")
	Party.join(&"sakura")
	Party.mark(&"kuro_joined")
	check(StoryCaption.for_crew(lines).size() == 4, "everyone who joined talks")
	lines = PackedStringArray(["!thirty_two KURO: No.", "?thirty_two !later KURO: Yes.", "RENJI: What? No!"])
	check(StoryCaption.so_far(lines) == PackedStringArray(["KURO: No.", "RENJI: What? No!"]), "a line can wait for something")
	Party.mark(&"thirty_two")
	check(StoryCaption.so_far(lines) == PackedStringArray(["KURO: Yes.", "RENJI: What? No!"]), "...and another stops being said")
	check(StoryCaption.speaker_of(lines[1]) == "KURO", "...and its speaker is still found")
	Party.start_over()


## Both arrivals, watched and skipped.
func _stage() -> void:
	StoryScene.openings = false
	var level: Node = load("res://scenes/levels/cinder_ward.tscn").instantiate()
	add_child(level)
	for i in 10:
		await get_tree().process_frame
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	for skip: bool in [false, true]:
		for id: String in ["sakura_joins", "volt_joins"]:
			var scene: StoryScene = load("res://scenes/story/%s.tscn" % id).instantiate()
			scene.position = hero.global_position
			level.add_child(scene)
			var cues: Array[StringName] = []
			scene.cue.connect(func(what: StringName) -> void: cues.append(what))
			Engine.time_scale = 12.0
			if skip:
				scene.set_deferred(&"skipped", true)
			await scene.play(hero)
			Engine.time_scale = 1.0
			check(cues.size() == 1, "%s gives its cue (skipped: %s)" % [id, skip])
			check(hero.visible and hero.input != null and not scene.playing, "%s hands the hero back (skipped: %s)" % [id, skip])
			scene.queue_free()
			await get_tree().process_frame
	check(Party.unlocked.has(&"sakura") and Party.has_mark(&"volt_joined"), "both are in the crew")
	level.queue_free()
	Sfx.stop_all()
	Music.stop()
	for i in 20:
		await get_tree().process_frame
