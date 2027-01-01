class_name StoryCaption
extends Control
## The caption box for conversations during play: the speaker's face, name and
## line, near the bottom of the screen, without stopping the game.
##
##   StoryCaption.say(get_tree(), ["RENJI: ..."])    now, whatever is going on
##   StoryCaption.chat(get_tree(), ["RENJI: ..."])   banter: waits until the
##                                                   fight nearby is over
## Lines queue up. "NAME (COMM): ..." is somebody on the radio: a crackle, and a
## cyan picture. Everything said is kept in heard, for the pause menu's Comms page.
##
## Someone who hasn't joined yet can't talk. Quests and banter give another line
## for that after a bar: "SAKURA: Who lived here? | RENJI: Everybody lived here."
## Without one the line is left out. With two bars, whoever is along says it:
## "RENJI: How many. || SAKURA: How many are there?" See for_crew().
##
## A line can depend on what has happened (Party.happened): "?thirty_two KURO: ..."
## is only said once that quest, mission or mark is done, "!thirty_two KURO: ..."
## only until then. See so_far().

const GROUP := &"story_caption"
const BOX := Rect2(96, 236, 448, 67)
## In a cutscene the box sits lower, so it doesn't cover anyone's feet.
const SCENE_Y := 262.0
const FACE := Rect2(5, 6, 50, 50)
## With the drawn box (assets/ui/ui_dialogue) the face sits in its socket.
const ART_DIR := "res://assets/ui/ui_dialogue/"
const ART_FACE := Rect2(11, 11, 36, 36)
const ART_TEXT_X := 66.0
const TEXT_X := 64.0
const TEXT_W := BOX.size.x - TEXT_X - 10.0
const TEXT_SIZE := 15
const FONT := preload("res://assets/fonts/BarlowCondensed-Medium.ttf")
const NAME_FONT := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const COMM := Color(0.42, 0.92, 1.0)
## Banter never waits longer than this for a fight to end.
const PATIENCE := 25.0
const LOG_LENGTH := 120
## Lines have to fit whichever name the player gives Volt.
const LONGEST_NAME := "Hikari"
const COLORS := {
	"RENJI": Color(1.0, 0.62, 0.3), "SAKURA": Color(1.0, 0.66, 0.85), "KURO": Color(0.72, 0.6, 1.0),
	"VOLT": Color(0.4, 0.95, 1.0), "CAPTAIN": Color(1.0, 0.4, 0.36), "IGNIS": Color(1.0, 0.46, 0.26), "TAKEDA": Color(0.95, 0.88, 0.7),
	"LANTERN": Color(1.0, 0.8, 0.42), "SERGEANT": Color(0.5, 0.86, 1.0), "TROOPER": Color(0.6, 0.78, 0.9),
	"HANA": Color(1.0, 0.78, 0.5), "MR. OKABE": Color(0.75, 0.9, 0.7), "MISS IMAI": Color(0.65, 0.85, 1.0),
	"CHIYO": Color(0.86, 0.72, 0.95), "LITTLE SAKURA": Color(1.0, 0.66, 0.85), "VOSS": Color(0.72, 0.5, 1.0),
	"SHIRANE": Color(0.8, 0.9, 1.0), "REI": Color(1.0, 0.85, 0.4), "JUNO": Color(1.0, 0.45, 0.62), "MIKI": Color(0.5, 0.95, 1.0),
	"MR. ARISUGAWA": Color(0.9, 0.78, 0.5), "HARUTO": Color(0.95, 0.65, 0.45), "NOZOMI": Color(1.0, 0.8, 0.45), "KIT": Color(0.6, 1.0, 0.75), "JOSS": Color(1.0, 0.7, 0.42),
	"CANTOR": Color(0.8, 0.62, 1.0), "CHOIR": Color(0.66, 0.6, 0.86), "ASTRELLA": Color(1.0, 0.88, 0.56), "OTTA": Color(0.56, 0.72, 1.0),
	"REMY": Color(1.0, 0.72, 0.4), "IVES": Color(0.72, 0.8, 1.0), "PELL": Color(0.64, 0.9, 0.6), "MARN": Color(1.0, 0.7, 0.66), "DAVI": Color(0.7, 0.85, 0.9),
	"NEWSREADER": Color(1.0, 0.82, 0.66), "SHOPPER": Color(1.0, 0.7, 0.72), "OFFICE WORKER": Color(0.72, 0.82, 1.0), "CONDUCTOR": Color(0.7, 0.92, 0.86),
	"NAO": Color(0.5, 0.9, 0.82), "ITSUKI": Color(0.86, 0.6, 0.66), "MOTHER": Color(0.8, 0.74, 0.86), "SHEPHERD": Color(0.62, 0.86, 1.0),
	"TAM": Color(1.0, 0.76, 0.3), "LIO": Color(0.95, 0.5, 0.45), "TAILOR": Color(0.95, 0.84, 0.6), "SUZU": Color(0.66, 0.78, 1.0),
	"EDDA": Color(0.98, 0.84, 0.66), "TEN": Color(1.0, 0.45, 0.5), "NINE": Color(0.6, 0.92, 1.0), "LIFT": Color(0.8, 0.88, 0.96), "SCHOOL": Color(0.8, 0.88, 0.96),
	"CHRONO": Color(0.2, 0.83, 0.6), "VOICE": Color(0.2, 0.83, 0.6), "MRS. OYAMA": Color(0.95, 0.7, 0.55), "TOMOE": Color(0.55, 0.85, 1.0), "MRS. HANE": Color(0.95, 0.84, 0.6),
	"VOLUNTEER": Color(0.92, 0.95, 1.0), "NEIGHBOUR": Color(0.85, 0.75, 0.7),
}
## Faces are cut from these sheets when there is no drawn portrait. A finished
## one goes in assets/ui/portraits_talk/<name>.png and is used instead.
const SHEETS := {
	"RENJI": "heroes/renji", "SAKURA": "heroes/sakura", "KURO": "heroes/kuro", "VOLT": "heroes/volt", "IGNIS": "heroes/ignis",
	"ASTRELLA": "heroes/astrella", "LANTERN": "npcs/lantern", "TAKEDA": "npcs/takeda", "SUBARU": "npcs/subaru",
	"CHRONO": "enemies/chrono", "MRS. OYAMA": "npcs/ward3_oyama", "TOMOE": "npcs/ward3_tomoe", "MRS. HANE": "npcs/ward3_sato",
	"VOLUNTEER": "npcs/ward3_volunteer", "NEIGHBOUR": "npcs/ward3_taro",
	"SHOPPER": "npcs/centre_crowd_01", "OFFICE WORKER": "npcs/centre_crowd_02",
	"NAO": "npcs/gate_nao", "SHEPHERD": "enemies/loader_mech", "TAM": "npcs/tam", "LIO": "npcs/lio", "TAILOR": "enemies/tailor", "SUZU": "npcs/suzu", "EDDA": "npcs/edda", "TEN": "enemies/ten", "NINE": "heroes/volt", "CHIYO": "npcs/centre_chiyo", "LITTLE SAKURA": "npcs/centre_sakura_child",
	"TROOPER": "enemies/trooper", "SERGEANT": "enemies/escort_sergeant", "CAPTAIN": "enemies/relay_captain", "SAMURAI": "enemies/red_samurai",
	"SHIRANE": "enemies/clinic_director", "CANTOR": "enemies/arch_cantor", "CHOIR": "enemies/choir_chanter",
	"HANA": "npcs/cinder_hana", "MISS IMAI": "npcs/cinder_imai", "MR. OKABE": "npcs/cinder_okabe", "MAGS": "npcs/cinder_mags", "WICK": "npcs/cinder_wick", "MR. LUND": "npcs/cinder_lund",
	"NADIA": "npcs/cinder_nadia", "INES": "npcs/ward7_ines", "DOV": "npcs/ward7_dov", "MINA": "npcs/ward7_mina", "JIRO": "npcs/ward7_jiro", "SATO": "npcs/ward7_sato",
	"KID": "npcs/ward7_kid", "OTTA": "npcs/metro_otta", "REMY": "npcs/metro_remy", "IVES": "npcs/metro_ives", "PELL": "npcs/metro_pell", "MARN": "npcs/metro_marn",
	"DAVI": "npcs/metro_davi", "BRAM": "npcs/dock19_bram", "MAREK": "npcs/dock19_marek", "TOVE": "npcs/dock19_tove", "NELL": "npcs/dock19_nell", "INGA": "npcs/dock19_inga",
	"SEFA": "npcs/dock19_sefa", "ILSE": "npcs/dock19_ilse", "AGDA": "npcs/dock19_agda", "RUY": "npcs/dock19_ruy", "AMA": "npcs/ward3_folk_2", "KIT": "npcs/centre_kit",
	"REI": "npcs/centre_rei", "MIKI": "npcs/centre_miki", "JUNO": "npcs/centre_juno", "MR. ARISUGAWA": "npcs/centre_arisugawa", "HARUTO": "npcs/centre_haruto", "NOZOMI": "npcs/centre_nozomi",
	"GRAN": "npcs/centre_nozomi_gran", "JOSS": "npcs/centre_joss", "PATIENT": "npcs/centre_joss", "BROKER": "npcs/centre_broker", "STALL": "npcs/centre_bun_seller", "FLOWER SELLER": "npcs/centre_florist",
	"COMMUTER": "npcs/centre_crowd_02", "GUARD": "npcs/centre_guard", "RECEPTIONIST": "npcs/centre_receptionist", "COLLECTOR": "npcs/centre_crowd_09", "GUEST": "npcs/centre_guest", "WAITER": "npcs/centre_waiter",
}
const PORTRAIT_DIR := "res://assets/ui/portraits_talk/"

## Everything said since the game was started, oldest first: {who, comm, text}.
static var heard: Array[Dictionary] = []
static var _faces := {}
static var _art_cache := {}

## Waiting lines: {line, polite}. Polite ones (banter) wait for quiet.
var _queue: Array[Dictionary] = []
var _polite := false  ## the line showing now is banter
var _held := false  ## a cutscene is on: banter waits for it to end
var _waited := 0.0
var _speaker := ""
var _comm := false
var _text := ""
var _left := 0.0
var _age := 0.0


static func say(tree: SceneTree, lines: PackedStringArray) -> void:
	_add(tree, lines, false)


## Banter: only from people who are in the crew, and only once it's quiet.
static func chat(tree: SceneTree, lines: PackedStringArray) -> void:
	_add(tree, for_crew(lines), true)


static func _add(tree: SceneTree, lines: PackedStringArray, polite: bool) -> void:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box:
		for line in so_far(lines):
			box._queue.append({"line": line, "polite": polite})


## The lines that are true by now, without the "?mark " or "!mark " in front.
static func so_far(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for line in lines:
		if conditions(line).all(func(c: String) -> bool: return Party.happened(StringName(c.substr(1))) == c.begins_with("?")):
			out.append(bare(line))
	return out


## What a line waits for: ["?thirty_two", "!astrella_kuro_glad"], or nothing.
static func conditions(line: String) -> Array[String]:
	var out: Array[String] = []
	for word in line.split(" "):
		if word.length() < 2 or not word[0] in "?!" or not word.substr(1).is_valid_ascii_identifier():
			break
		out.append(word)
	return out


## A line without its conditions.
static func bare(line: String) -> String:
	for c in conditions(line):
		line = line.substr(c.length() + 1)
	return line


## Who is here changes how a line is heard: somebody back at the bunker says it
## on the comm, and somebody walking next to you doesn't need one.
static func as_heard(line: String) -> String:
	var who := speaker_of(line)
	if Party.get_hero(StringName(who.to_lower())) == null:
		return line
	var words := line.substr(line.find(":"))
	return (who if Party.in_pair(StringName(who.to_lower())) else who + " (COMM)") + words


## Lines as this crew would say them (see the top of this file).
## in_person: everyone is there, whoever is out on the mission (a memory).
static func for_crew(lines: PackedStringArray, in_person := false) -> PackedStringArray:
	var out := PackedStringArray()
	for line in so_far(lines):
		if " || " in line:
			line = _whoever_is_here(line.split(" || "))
		var bar := line.find(" | ")
		var first := line.substr(0, bar) if bar >= 0 else line
		if in_crew(speaker_of(first)):
			out.append(first if in_person else as_heard(first))
		elif bar >= 0:
			out.append(line.substr(bar + 3) if in_person else as_heard(line.substr(bar + 3)))
	return out


## The version whose speaker is out on this mission; failing that, the first.
static func _whoever_is_here(versions: PackedStringArray) -> String:
	for version in versions:
		if Party.in_pair(StringName(speaker_of(version).to_lower())):
			return version
	return versions[0]


static func in_crew(who: String) -> bool:
	match who:
		"SAKURA":
			return Party.unlocked.has(&"sakura")
		"KURO", "VOLT":
			return Party.has_mark(StringName(who.to_lower() + "_joined"))
	return true


static func speaker_of(line: String) -> String:
	line = bare(line)
	return line.get_slice(":", 0).trim_suffix("(COMM)").strip_edges() if ":" in line else ""


## Drops whatever is showing or waiting (a fight started over). With keep_chat,
## banter that hasn't been said yet still comes afterwards.
static func hush(tree: SceneTree, keep_chat := false) -> void:
	if tree == null:  # asked while the stage was closing
		return
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box:
		var kept: Array[Dictionary] = []
		if keep_chat:
			if box._polite and box._left > 0.6:  # cut off mid-line: say it again
				kept.append({"line": box._line(), "polite": true, "again": true})
			kept.append_array(box._queue.filter(func(q: Dictionary) -> bool: return q.polite))
		box._queue = kept
		box._left = 0.0
		box.queue_redraw()


## Cutscenes hold banter back until they are over.
static func hold_chat(tree: SceneTree, on: bool) -> void:
	if tree == null:  # asked while the stage was closing
		return
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box:
		box._held = on


## Whether anything is being said or waiting to be.
static func talking(tree: SceneTree) -> bool:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	return box != null and box.is_talking()


## Cut the line that's showing short and go on to the next.
static func next(tree: SceneTree) -> void:
	var box := tree.get_first_node_in_group(GROUP) as StoryCaption
	if box and box._left > 0.12:
		box._left = 0.12


## Is anyone fighting the hero right now?
static func fighting(tree: SceneTree) -> bool:
	var hero := tree.get_first_node_in_group(&"hero") as Node2D
	if hero == null:
		return false
	for node in tree.get_nodes_in_group(&"enemy"):
		var enemy := node as Enemy
		if enemy and not enemy.passive and enemy.state not in [Enemy.State.IDLE, Enemy.State.DEAD] \
				and absf(enemy.global_position.x - hero.global_position.x) < 420.0 \
				and absf(enemy.global_position.y - hero.global_position.y) < 220.0:
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(PauseMenu.COVERED)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_talking() -> bool:
	return _left > 0.0 or _queue.any(func(q: Dictionary) -> bool: return not _held or not q.polite)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		_age += delta
		queue_redraw()
		return
	var i := _next_index(delta)
	if i >= 0:
		_start(_queue.pop_at(i))


## Which waiting line comes now: anything urgent first, then banter if it's quiet.
func _next_index(delta: float) -> int:
	for i in _queue.size():
		if not _queue[i].polite:
			return i
	if _queue.is_empty() or _held:
		return -1
	_waited += delta
	if _waited < PATIENCE and fighting(get_tree()):
		return -1
	_waited = 0.0
	return 0


func _start(item: Dictionary) -> void:
	var line: String = item.line
	var fresh := _age > _shown_for() + 1.0 or _speaker == ""
	var head := line.get_slice(":", 0) if ":" in line else ""
	_comm = head.contains("(COMM)")
	_speaker = speaker_of(line)
	_text = Party.with_names(line.substr(line.find(":") + 1).strip_edges())
	_polite = item.polite
	_age = 0.0
	_left = _shown_for()
	if not item.has("again"):
		heard.append({"who": _speaker, "comm": _comm, "text": _text})
		if heard.size() > LOG_LENGTH:
			heard.pop_front()
	if _comm:
		Sfx.play(&"comm")
	elif fresh:
		Sfx.play(&"talk")
	queue_redraw()


## Time to notice the box, then to read it.
func _shown_for() -> float:
	return 2.0 + _text.length() * 0.05


func _line() -> String:
	return "%s%s: %s" % [_speaker, " (COMM)" if _comm else "", _text]


## The name over the box. _speaker stays VOLT for her picture and colour.
static func name_of(who: String) -> String:
	return Party.with_names(who)


static func color_of(who: String) -> Color:
	return COLORS.get(who, Color(0.85, 0.85, 0.95))


## Does a line fit the box? Used by the tests.
static func fits(line: String) -> bool:
	var text := line.substr(line.find(":") + 1).strip_edges().replace("Volt", LONGEST_NAME)
	return FONT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, TEXT_W, TEXT_SIZE).y <= FONT.get_height(TEXT_SIZE) * 2.2


func _draw() -> void:
	if _left <= 0.0:
		return
	var a := clampf(minf(_age, _left) * 7.0, 0.0, 1.0)
	var col := color_of(_speaker)
	var edge := COMM if _comm else col
	var box := Rect2(Vector2(BOX.position.x, (SCENE_Y if _held else BOX.position.y) + (1.0 - a) * 6.0), BOX.size)
	var art := _box_art(_comm)
	var face_at := Rect2(box.position + FACE.position, FACE.size)
	var x := box.position.x + 14.0
	var text_x := TEXT_X
	if art:
		# Taller than the painting, so both lines fit: only the strip under the face socket stretches.
		UiKit.nine_edges(self, "ui_dialogue", "comms_box" if _comm else "dialogue_box", box, 66, 51, 14, 7, Color(1, 1, 1, a))
		face_at = Rect2(box.position + ART_FACE.position, ART_FACE.size)
		text_x = ART_TEXT_X
	else:
		draw_rect(box.grow(2.0), Color(0.0, 0.0, 0.0, 0.5 * a))
		draw_rect(box, Color(0.035, 0.025, 0.075, 0.94 * a))
		draw_rect(Rect2(box.position, Vector2(box.size.x, 2)), Color(edge, a))
		draw_rect(Rect2(box.position, Vector2(3, box.size.y)), Color(edge, a))
	if draw_face(self, _speaker, face_at, a, _comm):
		x = box.position.x + text_x
	elif art:  # the drawn box always has the socket: somebody we can't see
		x = box.position.x + text_x
		draw_rect(face_at, Color(col.darkened(0.85), a))
		var shade := Color(col.darkened(0.6), a)
		var mid := face_at.get_center()
		draw_circle(mid + Vector2(0, -4), 7.0, shade)
		draw_rect(Rect2(mid.x - 12, mid.y + 7, 24, face_at.end.y - mid.y - 7), shade)
	if art:
		var tag_w := NAME_FONT.get_string_size(name_of(_speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12
		UiKit.fill(self, "ui_dialogue", "name_plate_enemy" if _is_enemy(_speaker) else "name_plate", Rect2(x - 5, box.position.y + 3, tag_w, 17), Color(1, 1, 1, 0.9 * a))
	draw_string(NAME_FONT, Vector2(x, box.position.y + 17), name_of(_speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col, a))
	if _comm:
		var w := NAME_FONT.get_string_size(name_of(_speaker), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(get_theme_default_font(), Vector2(x + w + 8, box.position.y + 15), "ON COMM", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(COMM, 0.8 * a))
	draw_multiline_string(FONT, Vector2(x, box.position.y + 34), _text, HORIZONTAL_ALIGNMENT_LEFT,
		TEXT_W, TEXT_SIZE, 2, Color(0.97, 0.95, 1.0, a))


static func _is_enemy(who: String) -> bool:
	return (SHEETS.get(who, "") as String).begins_with("enemies/")


static func _box_art(comm: bool) -> Texture2D:
	var path := ART_DIR + ("comms_box.png" if comm else "dialogue_box.png")
	# Kept in a variable: a texture nobody holds is freed after the draw and drawn blank next time.
	if not _art_cache.has(path):
		_art_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _art_cache[path]


## A speaker's picture in a frame. False if there is none.
static func draw_face(on: CanvasItem, who: String, at: Rect2, a := 1.0, comm := false) -> bool:
	var face := face_of(who)
	if face == null:
		return false
	var col := COMM if comm else color_of(who)
	on.draw_rect(at, Color(col.darkened(0.78), a))
	on.draw_texture_rect(face, at.grow(-1.0), false, Color(0.62, 0.95, 1.0, a) if comm else Color(1, 1, 1, a))
	if comm:  # a bad picture on a small screen
		for y in range(int(at.position.y) + 1, int(at.end.y), 3):
			on.draw_rect(Rect2(at.position.x, y, at.size.x, 1), Color(0.0, 0.1, 0.16, 0.38 * a))
	on.draw_rect(at, Color(col, a), false, 1.0)
	return true


static func face_of(who: String) -> Texture2D:
	if not _faces.has(who):
		_faces[who] = _find_face(who)
	return _faces[who]


static func _find_face(who: String) -> Texture2D:
	var id := who.to_lower().replace(" ", "_").replace(".", "")
	for path: String in [PORTRAIT_DIR + id + ".png", "res://assets/ui/portraits_hud/%s_normal.png" % id]:
		if ResourceLoader.exists(path):
			return load(path)
	var json := "res://assets/%s/anims.json" % SHEETS.get(who, "?")
	if not FileAccess.file_exists(json):
		return null
	# The head: a square at the top of the first standing picture.
	var sheet := SpriteSheet.load_sheet(json)
	var anim := &"idle" if sheet.frames.has_animation(&"idle") else StringName(sheet.frames.get_animation_names()[0])
	var whole := sheet.frames.get_frame_texture(anim, 0) as AtlasTexture
	var img := whole.atlas.get_image().get_region(Rect2i(whole.region.position * sheet.density, whole.region.size * sheet.density))
	var used := img.get_used_rect()
	# Tove's lighting pole stands taller than Tove: start where somebody begins.
	while used.size.y > 40 and img.get_region(Rect2i(used.position, Vector2i(used.size.x, 12))).get_used_rect().size.x < 14:
		used = Rect2i(used.position + Vector2i(0, 12), used.size - Vector2i(0, 12))
	var side := int(used.size.y * 0.36)
	var head := img.get_region(Rect2i(used.position, Vector2i(used.size.x, side))).get_used_rect()
	# Weapons stick out: the head is where the most is drawn.
	var middle := 0.0
	var count := 0.0
	for y in range(0, side, 2):
		for x in range(head.position.x, head.end.x, 2):
			if img.get_pixel(used.position.x + x, used.position.y + y).a > 0.5:
				middle += x
				count += 1.0
	middle = middle / maxf(count, 1.0)
	var out := Image.create_empty(side, side, false, img.get_format())
	out.blit_rect(img, Rect2i(Vector2i(used.position.x + int(middle) - side / 2, used.position.y - side / 14), Vector2i(side, side)), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)
