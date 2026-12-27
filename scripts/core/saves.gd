extends Node
## Saving and loading, autoloaded as Saves. There are three slots, one file
## each, in user://saves/ (docs/dev/saving.md says where that is).
##
## A save is plain text (JSON) and holds only names and numbers: what the party
## has (Party.save_state) and where they were (save_place on the stage or the
## hub). Things that exist in data/ are never copied in, so an update can change
## an item or a quest and old saves pick up the change.
##
## The game saves by itself at checkpoints, when something is found, when a
## quest moves on and on the way out. Any script can ask for one: Saves.request().
## With no slot picked (a stage run on its own with F6, or a test), nothing is
## ever written.

signal saved
signal failed

## The shape of the file. Only raise it when old files need rewriting to be
## understood, and add the step to _upgrade(). New things in data/ don't need it.
const VERSION := 3
const SLOTS := 3
## Ids that changed after players had them: {&"old_name": &"new_name"}.
## Loading an old save swaps them. Never take a line out.
const RENAMED: Dictionary[StringName, StringName] = {}

const HUB := &"hub"
const HUB_SCENE := "res://scenes/hub/safehouse.tscn"
## The stage and the hub join this group; whoever is in it says where we are.
const PLACE_GROUP := &"save_place"
## A request waits this long, so five things in one second make one save.
const DELAY := 0.8

enum Slot { EMPTY, OK, BROKEN, NEWER }

## Tests point this somewhere else.
var dir := "user://saves"
## The slot being played, 1 to SLOTS. 0: none, so nothing is written.
var slot := 0
## Seconds played in this slot.
var play_time := 0.0

## The last known place, e.g. {"place": "ward7", "checkpoint": "Stage/Checkpoints/Checkpoint3"}.
var _place := {}
## Where a WardDoor is leading, until the ward it leads to has opened.
var _arrival := {}
## True from loading a save until the stage it leads to has picked it up.
var _resuming := false
var _wait := -1.0
var _light: SaveLight


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_light = SaveLight.new()
	layer.add_child(_light)
	Party.marked.connect(request.unbind(1))
	Party.item_received.connect(request.unbind(1))
	Party.lore_discovered.connect(request.unbind(1))
	Party.quest_started.connect(request.unbind(1))
	Party.quest_finished.connect(request.unbind(1))
	Party.mission_finished.connect(request.unbind(1))


func _process(delta: float) -> void:
	if slot == 0:
		return
	play_time += delta
	if _wait >= 0.0:
		_wait -= delta
		if _wait < 0.0:
			save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()


# --- Playing --------------------------------------------------------------

## Start a fresh game in a slot. An old save there is kept until the new game's
## first save replaces it.
func new_game(in_slot: int) -> void:
	Party.start_over()
	slot = in_slot
	play_time = 0.0
	_place = {}
	_arrival = {}
	_resuming = false
	_wait = -1.0


## Load a slot. Returns the scene to go to, or "" if it can't be loaded.
func load_game(from_slot: int) -> String:
	var data := _read(from_slot)
	if state_of(data) != Slot.OK:
		return ""
	Party.load_state(_dict(data.get("party")))
	slot = from_slot
	play_time = _number(data.get("play_time"))
	_place = _dict(data.get("place"))
	if not _dict(data.get("party")).has("opened_missions"):  # from before wards opened in order
		Party.reach(StringName(str(_place.get("place", ""))))
	_arrival = {}
	_wait = -1.0
	var scene := scene_of(StringName(str(_place.get("place", HUB))))
	_resuming = true
	return scene


## Back at the title screen: stop saving to the slot.
func leave() -> void:
	save_now()
	slot = 0
	_place = {}
	_resuming = false


## Save soon. Call it after anything the player would hate to lose.
func request() -> void:
	if slot > 0 and _wait < 0.0:
		_wait = DELAY


## Save right now. False if it couldn't be written.
func save_now() -> bool:
	_wait = -1.0
	if slot == 0:
		return false
	for node in get_tree().get_nodes_in_group(PLACE_GROUP):
		if not node.is_queued_for_deletion():
			_place = node.save_place()
	var ok := _write(slot, {
		"version": VERSION,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "")),
		"saved_at": int(Time.get_unix_time_from_system()),
		"play_time": int(play_time),
		"place": _place,
		"party": Party.save_state(),
	})
	_light.show_result(ok)
	if ok:
		saved.emit()
	else:
		failed.emit()
	return ok


## The next stage to open is this ward, and the hero comes in at one of its
## doors (see WardDoor). The boss of a ward that's been cleared stays beaten.
func arrive(ward: StringName, door: String) -> void:
	_arrival = {"place": str(ward), "arrive": door, "boss_beaten": Party.cleared_missions.has(ward)}


## Going to a stage from the bunker or from the stage before it. A ward that's
## been cleared opens to walk around in, with its boss still beaten; one that
## hasn't starts from the beginning.
func visit(scene: String) -> void:
	_arrival = {}
	for m in MissionData.all():
		if m.scene == scene and Party.cleared_missions.has(m.id):
			arrive(m.id, "")


## A stage asks this once when it starts: where in here to put the hero. Empty
## unless the player has just loaded a save made in this place, or has come
## through a door from another ward.
func take_place(place: StringName) -> Dictionary:
	var arrival := _arrival
	_arrival = {}
	if str(arrival.get("place", "")) == place and place != &"":
		_resuming = false
		return arrival
	if not _resuming:
		return {}
	_resuming = false
	return _place if str(_place.get("place", "")) == place else {}


# --- The slots, for the title screen --------------------------------------

## What to show for a slot: {state, saved_at, play_time, title, hero, level}.
func info(of_slot: int) -> Dictionary:
	var data := _read(of_slot)
	var state := state_of(data)
	if state != Slot.OK:
		return {"state": state, "saved_at": 0}
	var party := _dict(data.get("party"))
	var hero_id := StringName(str(party.get("lead", "")))
	var hero := Party.get_hero(hero_id)
	return {
		"state": state,
		"saved_at": int(_number(data.get("saved_at"))),
		"play_time": int(_number(data.get("play_time"))),
		"title": title_of(StringName(str(_dict(data.get("place")).get("place", HUB)))),
		"hero": hero.display_name if hero else "",
		"level": maxi(int(_number(_dict(party.get("levels")).get(hero_id))), 1),
	}


## The slot saved last, or 0 if there's nothing to continue.
func newest() -> int:
	var best := 0
	var best_time := -1
	for i in range(1, SLOTS + 1):
		var card := info(i)
		if card.state == Slot.OK and card.saved_at > best_time:
			best = i
			best_time = card.saved_at
	return best


func state_of(data: Dictionary) -> Slot:
	if data.is_empty():
		return Slot.EMPTY
	if not data.get("party") is Dictionary:
		return Slot.BROKEN
	return Slot.NEWER if _number(data.get("version")) > VERSION else Slot.OK


## A place is the hub or a mission's id, never a file name, so scenes can be
## moved. A place that's gone from the game leads to the hub.
func scene_of(place: StringName) -> String:
	for m in MissionData.all():
		if m.id == place and ResourceLoader.exists(m.scene):
			return m.scene
	return HUB_SCENE


func title_of(place: StringName) -> String:
	for m in MissionData.all():
		if m.id == place:
			return m.title
	return "The bunker"


# --- Files ----------------------------------------------------------------

func path_of(of_slot: int) -> String:
	return dir.path_join("slot_%d.json" % of_slot)


## Writes beside the old save first and swaps them after, so a crash or a full
## disk halfway never costs the save that was there. The one before stays as .bak.
func _write(to_slot: int, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var path := path_of(to_slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	var error := f.get_error()
	f.close()
	if error != OK:
		return false
	# A damaged save must not push out the good backup it was rescued from.
	if not _parse(path).is_empty():
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## The slot's data, upgraded to today's shape. {} if the slot is empty, and
## something without a "party" if it's damaged.
func _read(from_slot: int) -> Dictionary:
	var path := path_of(from_slot)
	var data := _parse(path)
	if data.is_empty():
		data = _parse(path + ".bak")
	if data.is_empty():
		return {"broken": true} if FileAccess.file_exists(path) else {}
	return _upgrade(data)


func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()  # unlike JSON.parse_string, quiet about a bad file
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return json.data if json.data is Dictionary and json.data.get("party") is Dictionary else {}


## Old files, step by step up to VERSION. When the shape changes, raise VERSION
## and add a step:  if version < 2: ...change data so it looks like version 2...
func _upgrade(data: Dictionary) -> Dictionary:
	if _number(data.get("version")) <= VERSION and not RENAMED.is_empty():
		data["party"] = _rename(data["party"])
		data["place"] = _rename(data.get("place"))
	if _number(data.get("version")) < 2:
		# The crew used to share one set of gear. The player's main hero keeps it on.
		var party: Dictionary = data["party"]
		party["gear"] = {str(party.get("main_hero", "renji")): _dict(party.get("gear"))}
	if _number(data.get("version")) < 3:
		# The Dredger used to be in the sump from the start, so a clear sump meant it was beaten.
		var marks: Variant = data["party"].get("keepsakes")
		if marks is Array and marks.has("sump_clear") and not marks.has("dredger_beaten"):
			marks.append("dredger_beaten")
	return data


## Swaps renamed ids wherever they are: in lists, as keys and as values.
func _rename(value: Variant, names := RENAMED) -> Variant:
	if value is Dictionary:
		var out := {}
		for key in value:
			out[_rename(key, names)] = _rename(value[key], names)
		return out
	if value is Array:
		return value.map(func(v: Variant) -> Variant: return _rename(v, names))
	if value is String and names.has(StringName(value)):
		return String(names[StringName(value)])
	return value


func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


func _number(value: Variant) -> float:
	return value if value is float or value is int else 0.0
