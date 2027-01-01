@tool
class_name CutsceneModel
extends RefCounted
## Lossless parser, serialiser and validator for StoryScene / HubScene /
## MemoryScene / Boss dialogue & stage-direction entries, plus FilmShot people.

const CAPTION_SCRIPT := preload("res://scripts/ui/story_caption.gd")
const SFX_SCRIPT := preload("res://scripts/core/sfx.gd")

const VERBS := {
	"cast": 3, "walk": 3, "act": 3, "face": 3, "drop": 3, "leap": 5, "fly": 5,
	"gone": 2, "clear": 1, "camera": 2, "follow": 2, "fade": 2, "hero": 2,
	"hide": 2, "wait": 2, "cue": 2, "sound": 2, "music": 2, "shake": 2,
	"mark": 2, "join": 2, "film": 2,
}

const MEANWHILE_VERBS := ["walk", "drop", "leap", "fly", "camera", "fade"]
const ACTOR_VERBS := ["walk", "act", "face", "drop", "leap", "fly", "gone", "follow"]
const HERO_IDS := ["renji", "sakura", "kuro", "volt"]


## Editor-safe equivalents of StoryCaption helpers (StoryCaption is not @tool).
static func conditions(line: String) -> Array[String]:
	var out: Array[String] = []
	for word in line.split(" "):
		if word.length() < 2 or not word[0] in "?!" or not word.substr(1).is_valid_ascii_identifier():
			break
		out.append(word)
	return out


static func bare(line: String) -> String:
	for c in conditions(line):
		line = line.substr(c.length() + 1)
	return line


static func speaker_of(line: String) -> String:
	line = bare(line)
	return line.get_slice(":", 0).trim_suffix("(COMM)").strip_edges() if ":" in line else ""


static func fits_caption(line: String) -> bool:
	var text := line.substr(line.find(":") + 1).strip_edges()
	var font: Font = CAPTION_SCRIPT.FONT
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, CAPTION_SCRIPT.TEXT_W, CAPTION_SCRIPT.TEXT_SIZE).y <= font.get_height(CAPTION_SCRIPT.TEXT_SIZE) * 2.2


## Parses one raw entry from a cutscene's PackedStringArray into a structured
## dictionary that the Cutscene Director UI can edit and format back losslessly.
static func parse_entry(raw: String) -> Dictionary:
	var conds := conditions(raw)
	var body := bare(raw)
	if body.begins_with("@"):
		return _parse_direction(body, conds, raw)
	if ":" in body:
		return _parse_dialogue(body, conds, raw)
	return {"kind": "raw", "conditions": conds, "text": body, "raw": raw}


static func _parse_dialogue(body: String, conds: Array[String], raw: String) -> Dictionary:
	var segments := _split_fallbacks(body)
	var first := _parse_speech(segments[0].text)
	var fallbacks: Array[Dictionary] = []
	for i in range(1, segments.size()):
		var parsed := _parse_speech(segments[i].text)
		parsed["sep"] = segments[i].sep
		fallbacks.append(parsed)
	return {
		"kind": "dialogue",
		"conditions": conds,
		"speaker": first.speaker,
		"comm": first.comm,
		"text": first.text,
		"fallbacks": fallbacks,
		"raw": raw,
	}


static func _split_fallbacks(body: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var pos := 0
	var next_sep := ""
	while pos <= body.length():
		var i2 := body.find(" || ", pos)
		var i1 := body.find(" | ", pos)
		var cut := -1
		var sep := ""
		if i2 >= 0 and (i1 < 0 or i2 <= i1):
			cut = i2
			sep = " || "
		elif i1 >= 0:
			cut = i1
			sep = " | "
		if cut < 0:
			out.append({"sep": next_sep, "text": body.substr(pos)})
			break
		out.append({"sep": next_sep, "text": body.substr(pos, cut - pos)})
		next_sep = sep
		pos = cut + sep.length()
	return out


static func _parse_speech(segment: String) -> Dictionary:
	var colon := segment.find(":")
	if colon < 0:
		return {"speaker": "", "comm": false, "text": segment}
	var head := segment.substr(0, colon).strip_edges()
	var comm := head.ends_with("(COMM)")
	var speaker := head.trim_suffix("(COMM)").strip_edges() if comm else head
	var text := segment.substr(colon + 1)
	if text.begins_with(" "):
		text = text.substr(1)
	return {"speaker": speaker, "comm": comm, "text": text}


static func _parse_direction(body: String, conds: Array[String], raw: String) -> Dictionary:
	var w := body.substr(1).split(" ", false)
	if w.is_empty():
		return {"kind": "raw", "conditions": conds, "text": body, "raw": raw}
	var raw_verb := w[0]
	var meanwhile := raw_verb.ends_with("+")
	var verb := raw_verb.trim_suffix("+")
	var cue := {
		"kind": "direction",
		"conditions": conds,
		"verb": verb,
		"meanwhile": meanwhile,
		"raw": raw,
	}
	match verb:
		"cast":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["sheet"] = w[2] if w.size() > 2 and w[2] != "left" else ""
			cue["x"] = _num(w, 3, 0.0)
			cue["has_y"] = w.size() > 4 and w[4].is_valid_float()
			cue["y"] = _num(w, 4, 0.0)
			cue["anim"] = w[5] if w.size() > 5 and w[5] != "left" else ""
			cue["left"] = w.has("left")
		"walk":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["x"] = _num(w, 2, 0.0)
			cue["has_speed"] = w.size() > 3 and w[3].is_valid_float()
			cue["speed"] = _num(w, 3, StoryScene.WALK_SPEED)
		"act":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["anim"] = w[2] if w.size() > 2 else "idle"
		"face":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["left"] = w.has("left")
		"drop":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["x"] = _num(w, 2, 0.0)
			cue["has_y"] = w.size() > 3 and w[3].is_valid_float()
			cue["y"] = _num(w, 3, 0.0)
		"leap", "fly":
			cue["actor"] = w[1] if w.size() > 1 else ""
			cue["x"] = _num(w, 2, 0.0)
			cue["y"] = _num(w, 3, 0.0)
			cue["seconds"] = _num(w, 4, 0.7 if verb == "leap" else 1.0)
		"gone", "follow":
			cue["actor"] = w[1] if w.size() > 1 else ""
		"clear":
			cue["has_distance"] = w.size() > 1 and w[1].is_valid_float()
			cue["distance"] = _num(w, 1, 700.0)
		"camera":
			if w.size() > 1 and w[1] == "hero":
				cue["mode"] = "hero"
				cue["x"] = 0.0
				cue["y"] = 0.0
				cue["seconds"] = 0.0
			else:
				cue["mode"] = "pan"
				cue["x"] = _num(w, 1, 0.0)
				cue["y"] = _num(w, 2, 0.0)
				cue["seconds"] = _num(w, 3, 0.0)
		"fade":
			cue["mode"] = "out" if w.size() > 1 and w[1] == "out" else "in"
			cue["has_seconds"] = w.size() > 2 and w[2].is_valid_float()
			cue["seconds"] = _num(w, 2, 0.5)
		"hero":
			cue["x"] = _num(w, 1, 0.0)
			cue["left"] = w.has("left")
		"hide":
			cue["target"] = w[1] if w.size() > 1 else "hero"
		"wait":
			cue["seconds"] = _num(w, 1, 1.0)
		"cue":
			cue["name"] = w[1] if w.size() > 1 else ""
		"sound":
			cue["event"] = w[1] if w.size() > 1 else ""
		"music":
			cue["track"] = w[1] if w.size() > 1 else ""
		"shake":
			cue["strength"] = _num(w, 1, 2.0)
			cue["seconds"] = _num(w, 2, 0.3)
		"mark":
			cue["id"] = w[1] if w.size() > 1 else ""
		"join":
			cue["hero"] = w[1] if w.size() > 1 else "sakura"
		"film":
			cue["name"] = w[1] if w.size() > 1 else ""
		_:
			cue["args"] = w.slice(1)
	return cue


## Serialises a structured cue dictionary back to its StoryScene string form.
static func format_entry(cue: Dictionary) -> String:
	var prefix := ""
	var conds: Array = cue.get("conditions", [])
	if not conds.is_empty():
		var cleaned: PackedStringArray = []
		for c: Variant in conds:
			var s := String(c).strip_edges()
			if s != "":
				cleaned.append(s)
		if not cleaned.is_empty():
			prefix = " ".join(cleaned) + " "

	match cue.get("kind", "raw"):
		"dialogue":
			var out := _format_speech(String(cue.get("speaker", "")), bool(cue.get("comm", false)), String(cue.get("text", "")))
			for fb: Dictionary in cue.get("fallbacks", []):
				var sep := String(fb.get("sep", " | "))
				out += sep + _format_speech(String(fb.get("speaker", "")), bool(fb.get("comm", false)), String(fb.get("text", "")))
			return prefix + out
		"direction":
			return prefix + _format_direction(cue)
		_:
			return prefix + String(cue.get("text", ""))


static func _format_speech(speaker: String, comm: bool, text: String) -> String:
	var head := speaker.strip_edges()
	if comm:
		head += " (COMM)"
	return "%s: %s" % [head, text] if head != "" else text


static func _format_direction(cue: Dictionary) -> String:
	var verb := String(cue.get("verb", ""))
	var tag := "@" + verb + ("+" if bool(cue.get("meanwhile", false)) else "")
	var parts: PackedStringArray = [tag]
	match verb:
		"cast":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append(String(cue.get("sheet", "renji")))
			parts.append(_fmt_num(float(cue.get("x", 0.0))))
			var y := float(cue.get("y", 0.0))
			var anim := String(cue.get("anim", ""))
			if bool(cue.get("has_y", false)) or not is_zero_approx(y) or anim != "":
				parts.append(_fmt_num(y))
			if anim != "":
				parts.append(anim)
			if bool(cue.get("left", false)):
				parts.append("left")
		"walk":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append(_fmt_num(float(cue.get("x", 0.0))))
			var speed := float(cue.get("speed", StoryScene.WALK_SPEED))
			if bool(cue.get("has_speed", false)) or not is_equal_approx(speed, StoryScene.WALK_SPEED):
				parts.append(_fmt_num(speed))
		"act":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append(String(cue.get("anim", "idle")))
		"face":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append("left" if bool(cue.get("left", false)) else "right")
		"drop":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append(_fmt_num(float(cue.get("x", 0.0))))
			var y := float(cue.get("y", 0.0))
			if bool(cue.get("has_y", false)) or not is_zero_approx(y):
				parts.append(_fmt_num(y))
		"leap", "fly":
			parts.append(String(cue.get("actor", "RENJI")))
			parts.append(_fmt_num(float(cue.get("x", 0.0))))
			parts.append(_fmt_num(float(cue.get("y", 0.0))))
			parts.append(_fmt_num(float(cue.get("seconds", 0.7 if verb == "leap" else 1.0))))
		"gone", "follow":
			parts.append(String(cue.get("actor", "RENJI")))
		"clear":
			var dist := float(cue.get("distance", 700.0))
			if bool(cue.get("has_distance", false)) or not is_equal_approx(dist, 700.0):
				parts.append(_fmt_num(dist))
		"camera":
			if String(cue.get("mode", "pan")) == "hero":
				parts.append("hero")
			else:
				parts.append(_fmt_num(float(cue.get("x", 0.0))))
				parts.append(_fmt_num(float(cue.get("y", 0.0))))
				parts.append(_fmt_num(float(cue.get("seconds", 0.0))))
		"fade":
			parts.append(String(cue.get("mode", "in")))
			parts.append(_fmt_num(float(cue.get("seconds", 0.5))))
		"hero":
			parts.append(_fmt_num(float(cue.get("x", 0.0))))
			if bool(cue.get("left", false)):
				parts.append("left")
		"hide":
			parts.append(String(cue.get("target", "hero")))
		"wait":
			parts.append(_fmt_num(float(cue.get("seconds", 1.0))))
		"cue":
			parts.append(String(cue.get("name", "")))
		"sound":
			parts.append(String(cue.get("event", "")))
		"music":
			parts.append(String(cue.get("track", "")))
		"shake":
			parts.append(_fmt_num(float(cue.get("strength", 2.0))))
			parts.append(_fmt_num(float(cue.get("seconds", 0.3))))
		"mark":
			parts.append(String(cue.get("id", "")))
		"join":
			parts.append(String(cue.get("hero", "sakura")))
		"film":
			parts.append(String(cue.get("name", "")))
		_:
			for arg: Variant in cue.get("args", PackedStringArray()):
				parts.append(String(arg))
	return " ".join(parts)


## Parses a FilmShot.people entry ("sheet anim x y z [left]").
static func parse_film_person(raw: String) -> Dictionary:
	var w := raw.split(" ", false)
	return {
		"sheet": w[0] if w.size() > 0 else "renji",
		"anim": w[1] if w.size() > 1 else "idle",
		"x": _num(w, 2, 0.0),
		"y": _num(w, 3, 0.0),
		"z": _num(w, 4, 0.0),
		"left": w.has("left"),
	}


static func format_film_person(person: Dictionary) -> String:
	var parts: PackedStringArray = [
		String(person.get("sheet", "renji")),
		String(person.get("anim", "idle")),
		_fmt_num(float(person.get("x", 0.0))),
		_fmt_num(float(person.get("y", 0.0))),
		_fmt_num(float(person.get("z", 0.0))),
	]
	if bool(person.get("left", false)):
		parts.append("left")
	return " ".join(parts)


## Creates a sensible default cue when adding a new beat in the Director.
static func make_default(kind_or_verb: String, actor := "RENJI") -> Dictionary:
	if kind_or_verb == "dialogue":
		return {
			"kind": "dialogue",
			"conditions": [] as Array[String],
			"speaker": actor,
			"comm": false,
			"text": "...",
			"fallbacks": [] as Array[Dictionary],
		}
	match kind_or_verb:
		"cast":
			return parse_entry("@cast %s %s 0" % [actor, actor.to_lower()])
		"act":
			return parse_entry("@act %s idle" % actor)
		"walk":
			return parse_entry("@walk %s 120 80" % actor)
		"face":
			return parse_entry("@face %s right" % actor)
		"drop":
			return parse_entry("@drop %s 0 0" % actor)
		"leap":
			return parse_entry("@leap %s 120 -60 0.7" % actor)
		"fly":
			return parse_entry("@fly %s 120 -60 1.0" % actor)
		"gone":
			return parse_entry("@gone %s" % actor)
		"follow":
			return parse_entry("@follow %s" % actor)
		"music":
			return parse_entry("@music hub")
		"sound":
			return parse_entry("@sound jump")
		"camera":
			return parse_entry("@camera 0 0 1.0")
		"fade":
			return parse_entry("@fade in 0.8")
		"wait":
			return parse_entry("@wait 0.5")
		"shake":
			return parse_entry("@shake 2 0.3")
		"clear":
			return parse_entry("@clear 700")
		"hide":
			return parse_entry("@hide hero")
		"hero":
			return parse_entry("@hero 0")
		"mark":
			return parse_entry("@mark new_mark")
		"join":
			return parse_entry("@join sakura")
		"cue":
			return parse_entry("@cue trigger")
		"film":
			return parse_entry("@film prologue")
		_:
			return parse_entry("@wait 0.5")


## Short human-readable label for the Cue List.
static func summary(cue: Dictionary) -> String:
	var cond_prefix := ""
	var conds: Array = cue.get("conditions", [])
	if not conds.is_empty():
		cond_prefix = "[%s] " % " ".join(PackedStringArray(conds))
	match cue.get("kind", "raw"):
		"dialogue":
			var who := String(cue.get("speaker", "?")) + (" (COMM)" if bool(cue.get("comm", false)) else "")
			var text := String(cue.get("text", ""))
			if text.length() > 54:
				text = text.substr(0, 51) + "..."
			var extra := ""
			var fbs: Array = cue.get("fallbacks", [])
			if not fbs.is_empty():
				extra = " (+%d alt)" % fbs.size()
			return "%s%s: %s%s" % [cond_prefix, who, text, extra]
		"direction":
			var verb := String(cue.get("verb", ""))
			var plus := "+" if bool(cue.get("meanwhile", false)) else ""
			match verb:
				"cast":
					return "%sCast %s (%s) at (%s, %s)" % [cond_prefix, cue.actor, cue.sheet, _fmt_num(cue.x), _fmt_num(cue.y)]
				"act":
					return "%sAnim %s -> %s" % [cond_prefix, cue.actor, cue.anim]
				"walk":
					return "%sWalk%s %s -> x=%s (spd %s)" % [cond_prefix, plus, cue.actor, _fmt_num(cue.x), _fmt_num(cue.speed)]
				"face":
					return "%sFace %s %s" % [cond_prefix, cue.actor, "left" if cue.left else "right"]
				"drop":
					return "%sDrop%s %s at (%s, %s)" % [cond_prefix, plus, cue.actor, _fmt_num(cue.x), _fmt_num(cue.y)]
				"leap", "fly":
					return "%s%s%s %s -> (%s, %s) in %ss" % [cond_prefix, verb.capitalize(), plus, cue.actor, _fmt_num(cue.x), _fmt_num(cue.y), _fmt_num(cue.seconds)]
				"gone":
					return "%sGone %s" % [cond_prefix, cue.actor]
				"music":
					return "%sMusic: %s" % [cond_prefix, cue.track]
				"sound":
					return "%sSound: %s" % [cond_prefix, cue.event]
				"camera":
					if cue.mode == "hero":
						return "%sCamera -> Hero" % cond_prefix
					return "%sCamera%s -> (%s, %s) in %ss" % [cond_prefix, plus, _fmt_num(cue.x), _fmt_num(cue.y), _fmt_num(cue.seconds)]
				"follow":
					return "%sCamera Follow %s" % [cond_prefix, cue.actor]
				"fade":
					return "%sFade%s %s (%ss)" % [cond_prefix, plus, cue.mode, _fmt_num(cue.seconds)]
				"wait":
					return "%sWait %ss" % [cond_prefix, _fmt_num(cue.seconds)]
				"shake":
					return "%sShake %s for %ss" % [cond_prefix, _fmt_num(cue.strength), _fmt_num(cue.seconds)]
				"hero":
					return "%sHero at x=%s%s" % [cond_prefix, _fmt_num(cue.x), " (left)" if cue.left else ""]
				"hide":
					return "%sHide %s" % [cond_prefix, cue.target]
				"clear":
					return "%sClear enemies within %spx" % [cond_prefix, _fmt_num(cue.distance)]
				"mark":
					return "%sMark: %s" % [cond_prefix, cue.id]
				"join":
					return "%sJoin party: %s" % [cond_prefix, cue.hero]
				"cue":
					return "%sCue: %s" % [cond_prefix, cue.name]
				"film":
					return "%sPlay Film: %s" % [cond_prefix, cue.name]
				_:
					return cond_prefix + format_entry(cue)
		_:
			return cond_prefix + String(cue.get("text", ""))


## High-level category for colour-coding in the Cue List.
static func category(cue: Dictionary) -> String:
	if cue.get("kind") == "dialogue":
		return "dialogue"
	if cue.get("kind") != "direction":
		return "other"
	match String(cue.get("verb", "")):
		"act", "face":
			return "animation"
		"walk", "drop", "leap", "fly", "gone":
			return "movement"
		"cast", "hide", "hero":
			return "cast"
		"music", "sound":
			return "audio"
		"camera", "follow", "fade", "shake", "clear", "film":
			return "camera"
		"wait":
			return "timing"
		"mark", "join", "cue":
			return "story"
		_:
			return "other"


## Returns {actor_name: sheet_name} for all actors on stage up to `before_index`.
static func actors_before(entries: PackedStringArray, before_index: int, room_actors: Array[String] = []) -> Dictionary:
	var actors := {}
	for name: String in room_actors:
		actors[name] = ""
	var limit := mini(before_index, entries.size())
	for i in limit:
		var cue := parse_entry(entries[i])
		if cue.kind == "direction" and cue.verb == "cast":
			actors[String(cue.actor)] = String(cue.sheet)
	return actors


## Validates every entry in a cutscene and returns [{index, message}].
static func validate(entries: PackedStringArray, room_actors: Array[String] = []) -> Array[Dictionary]:
	var warnings: Array[Dictionary] = []
	var cast_sheets := {}
	for name: String in room_actors:
		cast_sheets[name] = ""

	for i in entries.size():
		var raw := entries[i]
		var cue := parse_entry(raw)
		if cue.kind == "dialogue":
			var body := bare(raw)
			for version in body.replace(" || ", " | ").split(" | "):
				if speaker_of(version) == "":
					warnings.append({"index": i, "message": "Missing speaker name in dialogue."})
				elif not fits_caption(version):
					warnings.append({"index": i, "message": "Dialogue is too long for the caption box."})
		elif cue.kind == "direction":
			var verb := String(cue.verb)
			if not VERBS.has(verb):
				warnings.append({"index": i, "message": "Unknown stage direction @%s." % verb})
				continue
			match verb:
				"cast":
					var sheet := String(cue.sheet)
					if StoryScene.sheet_path(sheet) == "":
						warnings.append({"index": i, "message": "Character sheet '%s' not found." % sheet})
					cast_sheets[String(cue.actor)] = sheet
				"walk", "act", "face", "drop", "leap", "fly", "gone":
					var actor := String(cue.actor)
					if not cast_sheets.has(actor):
						warnings.append({"index": i, "message": "'%s' is not on stage before @%s." % [actor, verb]})
					elif verb == "act":
						var sheet := String(cast_sheets[actor])
						if sheet != "":
							var anims := CutsceneCatalogue.animations_for_sheet(sheet)
							if not anims.is_empty() and not anims.has(String(cue.anim)):
								warnings.append({"index": i, "message": "Animation '%s' not found on sheet '%s'." % [cue.anim, sheet]})
				"sound":
					if not SFX_SCRIPT.EVENTS.has(StringName(cue.event)):
						warnings.append({"index": i, "message": "Sound effect '%s' is not in Sfx.EVENTS." % cue.event})
				"film":
					if not ResourceLoader.exists("res://scenes/story/%s.tscn" % cue.name):
						warnings.append({"index": i, "message": "Film scene 'scenes/story/%s.tscn' not found." % cue.name})
	return warnings


static func _num(w: PackedStringArray, i: int, fallback: float) -> float:
	return w[i].to_float() if i < w.size() and w[i].is_valid_float() else fallback


static func _fmt_num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return str(snappedf(v, 0.001))
