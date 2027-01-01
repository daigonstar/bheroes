@tool
class_name DialogueCatalog
extends RefCounted
## Discovers, filters, validates and saves every dialogue line in Beacon Heroes:
##   - Scene dialogue (.tscn): StoryBeat, StoryScene, FilmShot, TalkSpot,
##     QuestGiver, HubStation, MemoryScene, boss fights, doors and stalls.
##   - Hub talks (data/hub/*.tres): HubTalks -> HubTalk (first, lines, more).
##   - Quest arrivals (data/quests/*.tres): QuestData (arrive_start, arrive_halfway).
##   - Hardcoded script calls (scripts/**/*.gd): read-only with line numbers.

const SCENE_DIRS := [
	"res://scenes/levels",
	"res://scenes/areas",
	"res://scenes/hub",
	"res://scenes/story",
	"res://scenes/bosses",
]
const HUB_DIR := "res://data/hub"
const QUEST_DIR := "res://data/quests"
const BOSS_DIR := "res://data/bosses"
const SCRIPT_DIR := "res://scripts"

## PackedStringArray properties that never hold dialogue.
const NON_DIALOGUE_PROPS: Array[StringName] = [
	&"more_textures",
	&"people",
	&"routine",
	&"crouch_frames",
	&"unlock_after",
]

## PackedStringArray properties that always hold dialogue or narration when non-empty
## (including Title-Case HubStation lines and narration-only prompts).
const DIALOGUE_PROPS: Array[StringName] = [
	&"lines",
	&"extra_lines",
	&"offer",
	&"offer_without",
	&"remind",
	&"finish",
	&"finish_extra",
	&"after",
	&"shut_lines",
	&"too_soon_lines",
	&"weakness_hint",
	&"look",
	&"gift_lines",
	&"done_lines",
	&"not_yet",
	&"pitch",
	&"training",
	&"names",
	&"night",
	&"taken",
	&"hints",
	&"volt_says",
	&"first_refrain",
]

## Scripts whose nodes represent cutscenes (even when placed inside a ward or hub).
const CUTSCENE_SCRIPTS: Array[String] = [
	"story_scene.gd",
	"hub_scene.gd",
	"memory_scene.gd",
	"dojo_memory.gd",
	"film_shot.gd",
]


const CATEGORY_LABELS := {
	"levels": "Main Wards",
	"areas": "Side Areas",
	"hub": "Bunker (Hub)",
	"story": "Cutscenes & Films",
	"bosses": "Boss Omens",
	"hub_talks": "Bunker Conversations",
	"quests": "Quest Arrivals",
	"scripts": "Scripted Lines (Read-Only)",
}

const PROPERTY_LABELS := {
	&"line": "",
	&"lines": "",
	&"extra_lines": "Extra Lines",
	&"offer": "Quest Offer",
	&"offer_without": "Alternate Offer",
	&"remind": "Quest Reminder",
	&"finish": "Quest Turn-In",
	&"finish_extra": "Bonus Turn-In",
	&"after": "After Quest",
	&"shut_lines": "Locked Door",
	&"too_soon_lines": "Too Soon",
	&"weakness_hint": "Weakness Hint",
	&"look": "Inspect",
	&"gift_lines": "Gift",
	&"done_lines": "Afterwards",
	&"not_yet": "Not Ready Yet",
	&"pitch": "Stall Pitch",
	&"arrive_start": "Arriving at Start",
	&"arrive_halfway": "Arriving Halfway",
	&"first": "News",
}


class Entry extends RefCounted:
	var kind := ""  # "scene", "hub_talk", "quest", "script"
	var category := ""
	var path := ""
	var file_label := ""
	var friendly_file := ""
	var location := ""
	var friendly_name := ""
	var node_path := ""
	var node_name := ""
	var property: StringName = &""
	var talk_index := -1
	var more_index := -1
	var script_line := 0
	var lines := PackedStringArray()
	var editable := true
	var is_single_line := false
	var is_cutscene := false


## Scans all project dialogue sources and returns them in a stable order.
static func collect_all(roots := {}) -> Array[Entry]:
	var out: Array[Entry] = []

	var scene_dirs: Array = roots.get("scene_dirs", SCENE_DIRS)
	for dir_path: String in scene_dirs:
		for file in _list_files(dir_path, ".tscn"):
			out.append_array(collect_scene(file))

	var hub_dir: String = roots.get("hub_dir", HUB_DIR)
	for file in _list_files(hub_dir, ".tres"):
		out.append_array(collect_hub_talks(file))

	var quest_dir: String = roots.get("quest_dir", QUEST_DIR)
	for file in _list_files(quest_dir, ".tres"):
		out.append_array(collect_quest(file))

	var boss_dir: String = roots.get("boss_dir", BOSS_DIR)
	for file in _list_files(boss_dir, ".tres"):
		out.append_array(collect_boss(file))

	var script_dir: String = roots.get("script_dir", SCRIPT_DIR)
	for file in _list_files_recursive(script_dir, ".gd"):
		if file.ends_with("story_caption.gd"):
			continue
		out.append_array(collect_script(file))

	return out


## Reads every dialogue PackedStringArray and single-line String from a .tscn file without instantiating it.
static func collect_scene(path: String) -> Array[Entry]:
	var out: Array[Entry] = []
	if not FileAccess.file_exists(path):
		return out
	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		return out
	var state := packed.get_state()
	var cat := _scene_category(path)
	var file_label := path.get_file()
	for i in state.get_node_count():
		var rel_path := _normalise_node_path(String(state.get_node_path(i)))
		var n_name := String(state.get_node_name(i))
		var node_is_cutscene := cat == "story" or _node_has_cutscene_script(state, i)
		for p in state.get_node_property_count(i):
			var prop := state.get_node_property_name(i, p)
			if prop in NON_DIALOGUE_PROPS:
				continue
			var value: Variant = state.get_node_property_value(i, p)
			if value is PackedStringArray:
				var arr := value as PackedStringArray
				if arr.is_empty():
					continue
				if prop in DIALOGUE_PROPS or is_dialogue_array(arr):
					var e := _make_scene_entry(path, cat, file_label, rel_path, n_name, prop, arr)
					e.is_cutscene = node_is_cutscene or _has_stage_direction(arr)
					out.append(e)
			elif prop == &"line" and value is String:
				var s := (value as String).strip_edges()
				if s != "":
					var e := _make_scene_entry(path, cat, file_label, rel_path, n_name, prop, PackedStringArray([value as String]))
					e.is_single_line = true
					e.is_cutscene = node_is_cutscene
					out.append(e)
	return out


static func _make_scene_entry(path: String, cat: String, file_label: String, rel_path: String, n_name: String, prop: StringName, arr: PackedStringArray) -> Entry:
	var e := Entry.new()
	e.kind = "scene"
	e.category = cat
	e.path = path
	e.file_label = file_label
	e.friendly_file = humanise_identifier(file_label.get_basename())
	e.node_path = rel_path
	e.node_name = n_name
	e.property = prop
	e.location = "%s.%s" % [n_name if rel_path == "." else rel_path, prop]
	e.friendly_name = _friendly_scene_entry_name(n_name, prop)
	e.lines = arr.duplicate()
	e.editable = true
	return e


## Reads all first / lines / more lists from a HubTalks resource.
static func collect_hub_talks(path: String) -> Array[Entry]:
	var out: Array[Entry] = []
	if not FileAccess.file_exists(path):
		return out
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as HubTalks
	if res == null:
		return out
	var file_label := path.get_file()
	for ti in res.talks.size():
		var talk := res.talks[ti]
		if talk == null:
			continue
		var label := String(talk.id if talk.id != &"" else (talk.after if talk.after != &"" else StringName("talk_%d" % ti)))
		if not talk.first.is_empty():
			out.append(_make_hub_entry(path, file_label, ti, -1, &"first", "%s.first" % label, talk.first))
		if not talk.lines.is_empty():
			out.append(_make_hub_entry(path, file_label, ti, -1, &"lines", "%s.lines" % label, talk.lines))
		for mi in talk.more.size():
			if not talk.more[mi].is_empty():
				out.append(_make_hub_entry(path, file_label, ti, mi, &"more", "%s.more[%d]" % [label, mi], talk.more[mi]))
	return out


## Reads arrive_start / arrive_halfway dialogue from a QuestData resource.
static func collect_quest(path: String) -> Array[Entry]:
	var out: Array[Entry] = []
	if not FileAccess.file_exists(path):
		return out
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as QuestData
	if res == null:
		return out
	var file_label := path.get_file()
	var friendly_file := res.title.strip_edges() if res.title.strip_edges() != "" else humanise_identifier(file_label.get_basename())
	for prop: StringName in [&"arrive_start", &"arrive_halfway"]:
		var arr := res.get(prop) as PackedStringArray
		if arr != null and not arr.is_empty():
			var e := Entry.new()
			e.kind = "quest"
			e.category = "quests"
			e.path = path
			e.file_label = file_label
			e.friendly_file = friendly_file
			e.property = prop
			e.location = String(prop)
			e.friendly_name = String(PROPERTY_LABELS.get(prop, humanise_identifier(String(prop))))
			e.lines = arr.duplicate()
			e.editable = true
			out.append(e)
	return out


## Reads weakness_hint dialogue from a BossData resource.
static func collect_boss(path: String) -> Array[Entry]:
	var out: Array[Entry] = []
	if not FileAccess.file_exists(path):
		return out
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BossData
	if res == null or res.weakness_hint.is_empty():
		return out
	var file_label := path.get_file()
	var e := Entry.new()
	e.kind = "boss"
	e.category = "bosses"
	e.path = path
	e.file_label = file_label
	e.friendly_file = res.display_name.strip_edges() if res.display_name.strip_edges() != "" else humanise_identifier(file_label.get_basename())
	e.property = &"weakness_hint"
	e.location = "weakness_hint"
	e.friendly_name = String(PROPERTY_LABELS.get(&"weakness_hint", "Weakness Hint"))
	e.lines = res.weakness_hint.duplicate()
	e.editable = true
	out.append(e)
	return out


## Finds hardcoded StoryCaption.say / StoryCaption.chat dialogue literals in a .gd script.
static func collect_script(path: String) -> Array[Entry]:
	var out: Array[Entry] = []
	if not FileAccess.file_exists(path):
		return out
	var text := FileAccess.get_file_as_string(path)
	if not ("StoryCaption.say(" in text or "StoryCaption.chat(" in text):
		return out
	var str_re := RegEx.new()
	str_re.compile('"((?:[^"\\\\]|\\\\.)*)"')
	var src_lines := text.split("\n")
	var file_label := path.get_file()
	var i := 0
	while i < src_lines.size():
		var raw := src_lines[i]
		var trimmed := raw.strip_edges()
		if trimmed.begins_with("#") or not ("StoryCaption.say(" in trimmed or "StoryCaption.chat(" in trimmed):
			i += 1
			continue
		var block := raw
		var j := i
		var depth := raw.count("[") - raw.count("]")
		while depth > 0 and j + 1 < src_lines.size() and j - i < 20:
			j += 1
			block += "\n" + src_lines[j]
			depth += src_lines[j].count("[") - src_lines[j].count("]")
		var found := PackedStringArray()
		for m in str_re.search_all(block):
			var lit := m.get_string(1).c_unescape()
			if _looks_like_spoken_line(lit):
				found.append(lit)
		if not found.is_empty():
			var e := Entry.new()
			e.kind = "script"
			e.category = "scripts"
			e.path = path
			e.file_label = file_label
			e.friendly_file = humanise_identifier(file_label.get_basename())
			e.location = "line %d" % (i + 1)
			e.friendly_name = "Line %d" % (i + 1)
			e.script_line = i + 1
			e.lines = found
			e.editable = false
			out.append(e)
		i = j + 1
	return out


## True if a PackedStringArray contains at least one spoken dialogue line.
static func is_dialogue_array(lines: PackedStringArray) -> bool:
	for line in lines:
		if _looks_like_spoken_line(line):
			return true
	return false


## True if a line (including all | / || crew variants) fits inside StoryCaption.
## Stage directions (@...) always return true.
static func line_fits(line: String) -> bool:
	var stripped := StoryCaption.bare(line)
	if stripped.begins_with("@"):
		return true
	for version in stripped.replace(" || ", " | ").split(" | "):
		if not StoryCaption.fits(version):
			return false
	return true


## Returns a sorted list of unique normalised (uppercase) speakers across entries.
static func speakers_in(entries: Array[Entry]) -> PackedStringArray:
	var seen := {}
	for e in entries:
		for line in e.lines:
			for who in _speakers_of_line(line):
				seen[who] = true
	var names: Array = seen.keys()
	names.sort()
	return PackedStringArray(names)


## Filters entries by text query, speaker, category, and/or caption-box overflow.
static func filter_entries(entries: Array[Entry], query := "", speaker := "", category := "", only_overflow := false) -> Array[Entry]:
	var q := query.strip_edges().to_lower()
	var sp := speaker.strip_edges().to_upper()
	var cat := category.strip_edges()
	var out: Array[Entry] = []
	for e in entries:
		if cat != "":
			if cat == "story":
				if e.category != "story" and not e.is_cutscene:
					continue
			elif e.category != cat:
				continue
		if only_overflow:
			var has_overflow := false
			for line in e.lines:
				if not line_fits(line):
					has_overflow = true
					break
			if not has_overflow:
				continue
		if sp != "":
			var has_speaker := false
			for line in e.lines:
				if sp in _speakers_of_line(line):
					has_speaker = true
					break
			if not has_speaker:
				continue
		if q != "":
			var matched := e.path.to_lower().contains(q) \
				or e.location.to_lower().contains(q) \
				or e.friendly_file.to_lower().contains(q) \
				or e.friendly_name.to_lower().contains(q) \
				or friendly_category(e.category).to_lower().contains(q)
			if not matched:
				for line in e.lines:
					if line.to_lower().contains(q):
						matched = true
						break
			if not matched:
				continue
		out.append(e)
	return out


## Saves edited lines back to the underlying .tscn or .tres file.
static func save_entry(entry: Entry, new_lines: PackedStringArray) -> Error:
	if entry == null or not entry.editable:
		return ERR_UNAVAILABLE
	if not FileAccess.file_exists(entry.path):
		return ERR_FILE_NOT_FOUND
	match entry.kind:
		"scene":
			return _save_scene_property(entry, new_lines)
		"hub_talk":
			return _save_hub_talk(entry, new_lines)
		"quest":
			return _save_quest(entry, new_lines)
		"boss":
			return _save_boss(entry, new_lines)
	return ERR_UNAVAILABLE


# ------------------------------------------------------------------ saving helpers

## Surgically updates a single PackedStringArray property inside a .tscn file so
## unrelated nodes and formatting stay untouched in git diffs.
static func _save_scene_property(entry: Entry, new_lines: PackedStringArray) -> Error:
	var content := FileAccess.get_file_as_string(entry.path)
	var file_lines := content.split("\n")
	var name_re := RegEx.new()
	name_re.compile('name="([^"]+)"')
	var parent_re := RegEx.new()
	parent_re.compile('parent="([^"]+)"')

	var in_target := false
	var found_target := false
	var prop_idx := -1
	var section_end := file_lines.size()
	var prop_prefix := String(entry.property) + " = "

	for i in file_lines.size():
		var line := file_lines[i]
		if line.begins_with("["):
			if in_target:
				section_end = i
				break
			if line.begins_with("[node "):
				var nm := name_re.search(line)
				if nm:
					var n_name := nm.get_string(1)
					var pm := parent_re.search(line)
					var n_parent := pm.get_string(1) if pm else ""
					var n_path := "." if n_parent == "" else (n_name if n_parent == "." else n_parent + "/" + n_name)
					if n_path == entry.node_path:
						in_target = true
						found_target = true
						section_end = file_lines.size()
		elif in_target and line.begins_with(prop_prefix):
			prop_idx = i

	if not found_target:
		return ERR_DOES_NOT_EXIST

	var formatted := ""
	if entry.is_single_line:
		var single := new_lines[0] if not new_lines.is_empty() else ""
		formatted = "%s = %s" % [entry.property, var_to_str(single)]
	else:
		formatted = "%s = %s" % [entry.property, var_to_str(new_lines)]
	if prop_idx >= 0:
		file_lines[prop_idx] = formatted
	else:
		var insert_at := section_end
		while insert_at > 0 and file_lines[insert_at - 1].strip_edges() == "":
			insert_at -= 1
		file_lines.insert(insert_at, formatted)

	var f := FileAccess.open(entry.path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string("\n".join(file_lines))
	f.close()
	entry.lines = new_lines.duplicate()
	return OK


static func _save_hub_talk(entry: Entry, new_lines: PackedStringArray) -> Error:
	var res := ResourceLoader.load(entry.path, "", ResourceLoader.CACHE_MODE_IGNORE) as HubTalks
	if res == null or entry.talk_index < 0 or entry.talk_index >= res.talks.size():
		return ERR_INVALID_DATA
	var talk := res.talks[entry.talk_index]
	if talk == null:
		return ERR_INVALID_DATA
	match entry.property:
		&"first":
			talk.first = new_lines.duplicate()
		&"lines":
			talk.lines = new_lines.duplicate()
		&"more":
			if entry.more_index < 0 or entry.more_index >= talk.more.size():
				return ERR_INVALID_DATA
			talk.more[entry.more_index] = new_lines.duplicate()
		_:
			return ERR_INVALID_DATA
	var err := ResourceSaver.save(res, entry.path)
	if err == OK:
		entry.lines = new_lines.duplicate()
	return err


static func _save_quest(entry: Entry, new_lines: PackedStringArray) -> Error:
	var res := ResourceLoader.load(entry.path, "", ResourceLoader.CACHE_MODE_IGNORE) as QuestData
	if res == null:
		return ERR_INVALID_DATA
	if entry.property not in [&"arrive_start", &"arrive_halfway"]:
		return ERR_INVALID_DATA
	res.set(entry.property, new_lines.duplicate())
	var err := ResourceSaver.save(res, entry.path)
	if err == OK:
		entry.lines = new_lines.duplicate()
	return err


static func _save_boss(entry: Entry, new_lines: PackedStringArray) -> Error:
	var res := ResourceLoader.load(entry.path, "", ResourceLoader.CACHE_MODE_IGNORE) as BossData
	if res == null or entry.property != &"weakness_hint":
		return ERR_INVALID_DATA
	res.weakness_hint = new_lines.duplicate()
	var err := ResourceSaver.save(res, entry.path)
	if err == OK:
		entry.lines = new_lines.duplicate()
	return err


# ------------------------------------------------------------------ internal helpers

## Plain-English label for a source category.
static func friendly_category(cat: String) -> String:
	return String(CATEGORY_LABELS.get(cat, humanise_identifier(cat)))


## Turns snake_case, PascalCase, or trailing digits (e.g. "ward7", "LedgeTalk")
## into readable title-cased words ("Ward 7", "Ledge Talk").
static func humanise_identifier(raw: String) -> String:
	var s := raw.strip_edges()
	if s == "":
		return ""
	var spaced := ""
	for i in s.length():
		var ch := s[i]
		if ch == "_" or ch == "-":
			spaced += " "
			continue
		if i > 0:
			var prev := s[i - 1]
			var is_upper := ch >= "A" and ch <= "Z"
			var prev_lower := prev >= "a" and prev <= "z"
			var is_digit := ch >= "0" and ch <= "9"
			var prev_letter := (prev >= "a" and prev <= "z") or (prev >= "A" and prev <= "Z")
			if (is_upper and prev_lower) or (is_digit and prev_letter):
				spaced += " "
		spaced += ch
	var words: Array[String] = []
	for w in spaced.split(" ", false):
		words.append(w.substr(0, 1).to_upper() + w.substr(1).to_lower() if w.length() > 1 else w.to_upper())
	return " ".join(words)


## Short snippet of the first spoken line in a conversation (skips @ directions).
static func preview_of(lines: PackedStringArray, max_len := 48) -> String:
	for line in lines:
		var b := StoryCaption.bare(line).strip_edges()
		if b == "" or b.begins_with("@"):
			continue
		var text := b.substr(b.find(":") + 1).strip_edges() if ":" in b else b
		if " | " in text:
			text = text.get_slice(" | ", 0).strip_edges()
		if " || " in text:
			text = text.get_slice(" || ", 0).strip_edges()
		if text.length() > max_len:
			return text.substr(0, max_len - 1).strip_edges() + "…"
		return text
	return ""


static func _friendly_scene_entry_name(node_name: String, prop: StringName) -> String:
	var base := humanise_identifier(node_name)
	var suffix := String(PROPERTY_LABELS.get(prop, humanise_identifier(String(prop))))
	if suffix == "":
		return base
	return "%s (%s)" % [base, suffix]


static func _make_hub_entry(path: String, file_label: String, ti: int, mi: int, prop: StringName, loc: String, arr: PackedStringArray) -> Entry:
	var e := Entry.new()
	e.kind = "hub_talk"
	e.category = "hub_talks"
	e.path = path
	e.file_label = file_label
	e.friendly_file = humanise_identifier(file_label.get_basename())
	e.talk_index = ti
	e.more_index = mi
	e.property = prop
	e.location = loc
	var milestone := loc.get_slice(".", 0)
	var milestone_label := "After " + humanise_identifier(milestone) if milestone != "" else "Conversation %d" % (ti + 1)
	var kind_label := "Chat"
	if prop == &"first":
		kind_label = "News"
	elif prop == &"more":
		kind_label = "Extra Chat #%d" % (mi + 1)
	e.friendly_name = "%s — %s" % [milestone_label, kind_label]
	e.lines = arr.duplicate()
	e.editable = true
	return e


static func _node_has_cutscene_script(state: SceneState, node_idx: int) -> bool:
	for p in state.get_node_property_count(node_idx):
		if state.get_node_property_name(node_idx, p) != &"script":
			continue
		var scr := state.get_node_property_value(node_idx, p) as Script
		if scr == null:
			continue
		var sp := scr.resource_path.get_file()
		if sp in CUTSCENE_SCRIPTS:
			return true
	return false


static func _has_stage_direction(lines: PackedStringArray) -> bool:
	for line in lines:
		if StoryCaption.bare(line).begins_with("@"):
			return true
	return false


static func _looks_like_spoken_line(line: String) -> bool:
	var stripped := StoryCaption.bare(line)
	if stripped.begins_with("@") or not ":" in stripped:
		return false
	var who := StoryCaption.speaker_of(stripped)
	if who == "" or "/" in who or "\\" in who or "res:" in stripped.to_lower():
		return false
	if who == who.to_upper():
		return true
	# Title-Case speakers used in HubStation / HubPanel (e.g. "Lantern:", "Old regular:")
	return who.length() <= 24 and who[0] >= "A" and who[0] <= "Z"


static func _speakers_of_line(line: String) -> Array[String]:
	var out: Array[String] = []
	var stripped := StoryCaption.bare(line)
	if stripped.begins_with("@"):
		return out
	for version in stripped.replace(" || ", " | ").split(" | "):
		var who := StoryCaption.speaker_of(version).to_upper()
		if who != "" and not ("/" in who or "\\" in who):
			out.append(who)
	return out


static func _normalise_node_path(raw: String) -> String:
	if raw == "." or raw == "":
		return "."
	return raw.trim_prefix("./")


static func _scene_category(path: String) -> String:
	var parts := path.trim_prefix("res://").split("/")
	if parts.size() >= 2 and parts[0] == "scenes":
		return parts[1]
	return "scenes"


static func _list_files(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not d.current_is_dir() and fn.ends_with(suffix):
			out.append(dir_path.path_join(fn))
		fn = d.get_next()
	d.list_dir_end()
	out.sort()
	return out


static func _list_files_recursive(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if fn.begins_with("."):
			fn = d.get_next()
			continue
		var full := dir_path.path_join(fn)
		if d.current_is_dir():
			out.append_array(_list_files_recursive(full, suffix))
		elif fn.ends_with(suffix):
			out.append(full)
		fn = d.get_next()
	d.list_dir_end()
	out.sort()
	return out
