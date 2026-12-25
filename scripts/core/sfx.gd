extends Node
## Sound effects, by name. Anywhere in the game:
##
##     Sfx.play(&"jump")                  # plays the "jump" sound
##     Sfx.play_at(&"enemy_shot", pos)    # quieter the further pos is off screen
##
## Every sound is an "event" listed in EVENTS below. For each event the game
## looks for a file in this order and uses the first it finds:
##
##   1. assets/sfx/<event>.wav  (or .ogg / .mp3)      your own sound
##   2. assets/sfx/placeholder/<event>.wav            the synthesised stand-in
##
## So to replace a sound, drop a file with the event's name in assets/sfx/.
## Add jump_2.wav, jump_3.wav ... next to jump.wav and the game picks one at
## random each time, which stops repeated sounds getting tiring.
##
## Everything plays on the SFX bus, so the "Sound volume" option in the title
## screen's Options menu (the Settings autoload) controls it all.
## Guide: docs/dev/sound-effects.md

signal played(event: StringName)

const DIR := "res://assets/sfx/"
const PLACEHOLDER_DIR := "res://assets/sfx/placeholder/"
const EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]
const MAX_VARIANTS := 8
const BUS := &"SFX"
const VOICES := 16  ## sounds that can play at the same moment

## Every event, with how it plays:
##   volume  decibels; 0 = as recorded, -6 = about half as loud
##   pitch   random pitch wobble each time, 0.08 = up to 8% up or down
##   gap     seconds before the same event can play again (stops ten
##           hits in one frame from turning into one horribly loud one)
const EVENTS := {
	# Hero attacks
	&"swing_light": {"volume": -3.0, "pitch": 0.1, "gap": 0.03},
	&"swing_heavy": {"volume": -1.0, "pitch": 0.06, "gap": 0.05},
	&"swing_super": {"volume": 0.0, "pitch": 0.0, "gap": 0.1},
	&"flame_dash": {"volume": -2.0, "pitch": 0.05, "gap": 0.08},
	&"sakura_wave": {"volume": -2.0, "pitch": 0.04, "gap": 0.08},
	&"smoke_vanish": {"volume": -3.0, "pitch": 0.06, "gap": 0.08},
	&"star_throw": {"volume": -4.0, "pitch": 0.08, "gap": 0.08},
	&"plasma_beam": {"volume": -1.0, "pitch": 0.03, "gap": 0.08},
	&"emp_pulse": {"volume": -2.0, "pitch": 0.03, "gap": 0.1},
	&"slam": {"volume": -2.0, "pitch": 0.05, "gap": 0.08},
	# Hero movement
	&"jump": {"volume": -6.0, "pitch": 0.05, "gap": 0.05},
	&"double_jump": {"volume": -5.0, "pitch": 0.05, "gap": 0.05},
	&"hover": {"volume": -8.0, "pitch": 0.04, "gap": 0.25},
	&"land": {"volume": -6.0, "pitch": 0.1, "gap": 0.08},
	&"land_hard": {"volume": -3.0, "pitch": 0.05, "gap": 0.1},
	&"dodge": {"volume": -4.0, "pitch": 0.08, "gap": 0.05},
	&"ledge_grab": {"volume": -4.0, "pitch": 0.08, "gap": 0.1},
	&"ledge_climb": {"volume": -4.0, "pitch": 0.05, "gap": 0.1},
	# Hero defence and health
	&"guard_block": {"volume": -3.0, "pitch": 0.08, "gap": 0.04},
	&"parry": {"volume": -1.0, "pitch": 0.02, "gap": 0.05},
	&"hero_hurt": {"volume": -2.0, "pitch": 0.06, "gap": 0.08},
	&"hero_death": {"volume": 0.0, "pitch": 0.0, "gap": 0.5},
	&"hero_switch": {"volume": -4.0, "pitch": 0.0, "gap": 0.1},
	&"ember_full": {"volume": -4.0, "pitch": 0.0, "gap": 0.5},
	&"heal": {"volume": -4.0, "pitch": 0.0, "gap": 0.2},
	&"pickup": {"volume": -3.0, "pitch": 0.0, "gap": 0.1},
	&"level_up": {"volume": -3.0, "pitch": 0.0, "gap": 0.3},
	# Hits landing on enemies
	&"hit_light": {"volume": -3.0, "pitch": 0.12, "gap": 0.03},
	&"hit_heavy": {"volume": -1.0, "pitch": 0.08, "gap": 0.04},
	&"hit_thump": {"volume": -1.0, "pitch": 0.06, "gap": 0.06},  # the low end under a heavy hit
	&"enemy_hit": {"volume": -4.0, "pitch": 0.12, "gap": 0.03},
	&"enemy_block": {"volume": -4.0, "pitch": 0.08, "gap": 0.04},
	&"aegis_break": {"volume": -1.0, "pitch": 0.04, "gap": 0.1},
	&"enemy_death": {"volume": -2.0, "pitch": 0.08, "gap": 0.06},
	# Enemy attacks
	&"enemy_windup": {"volume": -8.0, "pitch": 0.1, "gap": 0.1},
	&"enemy_shot": {"volume": -7.0, "pitch": 0.1, "gap": 0.06},
	&"shock_slam": {"volume": -2.0, "pitch": 0.05, "gap": 0.1},
	# Archon Escort boss: the mag-van, its turret and the sergeant
	&"turret_fire": {"volume": -7.0, "pitch": 0.08, "gap": 0.06},
	&"turret_cut": {"volume": 0.0, "pitch": 0.0, "gap": 0.5},
	&"van_rev": {"volume": -3.0, "pitch": 0.03, "gap": 0.5},
	&"van_impact": {"volume": -1.0, "pitch": 0.04, "gap": 0.3},
	&"van_destroyed": {"volume": 0.0, "pitch": 0.0, "gap": 0.5},
	&"van_crash": {"volume": -1.0, "pitch": 0.0, "gap": 0.5},
	# Every boss: the name card, poise running out, and signs of one ahead
	&"boss_card": {"volume": 0.0, "pitch": 0.0, "gap": 0.5},
	&"poise_break": {"volume": -1.0, "pitch": 0.03, "gap": 0.3},
	&"horn": {"volume": -3.0, "pitch": 0.02, "gap": 1.0},
	&"small_bell": {"volume": -4.0, "pitch": 0.0, "gap": 0.1},
	&"bell_toll": {"volume": -3.0, "pitch": 0.02, "gap": 0.8},
	&"overcharge": {"volume": -2.0, "pitch": 0.0, "gap": 0.5},
	# Menus
	&"ui_move": {"volume": -6.0, "pitch": 0.0, "gap": 0.02},
	&"ui_accept": {"volume": -4.0, "pitch": 0.0, "gap": 0.05},
	&"ui_back": {"volume": -4.0, "pitch": 0.0, "gap": 0.05},
	&"menu_open": {"volume": -5.0, "pitch": 0.0, "gap": 0.1},
	&"menu_close": {"volume": -5.0, "pitch": 0.0, "gap": 0.1},
	&"equip": {"volume": -4.0, "pitch": 0.0, "gap": 0.05},
	&"comm": {"volume": -9.0, "pitch": 0.04, "gap": 0.4},  # someone on the radio
	&"static": {"volume": -13.0, "pitch": 0.08, "gap": 0.1},  # a bad line, between shots of a film
	&"phone_ring": {"volume": -10.0, "gap": 0.5},  # a telephone nobody picks up
	&"talk": {"volume": -12.0, "pitch": 0.05, "gap": 0.4},  # a caption opens
}

## How far off screen (in game pixels) a play_at() sound fades to nothing.
const FADE_DISTANCE := 480.0

var _streams := {}  ## event -> Array of AudioStream (one per variant)
var _paths := {}  ## event -> Array of file paths, for tests and debugging
var _last_ms := {}  ## event -> when it last played
var _players: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _warned := {}


func _ready() -> void:
	# Keep playing while the game is paused, so the pause menu has sounds.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.name = "Voice%d" % i
		p.bus = BUS
		add_child(p)
		_players.append(p)
	reload()
	Party.leveled_up.connect(func(_id: StringName, _level: int) -> void: play(&"level_up"))
	Party.consumable_used.connect(func(_item: Resource, _id: StringName) -> void: play(&"heal"))


## Looks for every event's files again. Call it after adding sounds while the
## game is running (the editor imports new files when you switch back to it).
func reload() -> void:
	_streams.clear()
	_paths.clear()
	for event in EVENTS:
		var paths := find_files(event)
		_paths[event] = paths
		var list: Array[AudioStream] = []
		for path in paths:
			var stream := load(path) as AudioStream
			if stream:
				list.append(stream)
		_streams[event] = list


## The files used for an event: your own in assets/sfx/ if there are any,
## otherwise the placeholder.
func find_files(event: StringName) -> PackedStringArray:
	for dir in [DIR, PLACEHOLDER_DIR]:
		var found := PackedStringArray()
		for i in range(1, MAX_VARIANTS + 1):
			var base := String(event) if i == 1 else "%s_%d" % [event, i]
			var path := _existing(dir + base)
			if path == "":
				break
			found.append(path)
		if not found.is_empty():
			return found
	return PackedStringArray()


func _existing(base_path: String) -> String:
	for ext in EXTENSIONS:
		var path := base_path + "." + ext
		if ResourceLoader.exists(path):
			return path
	return ""


## Plays an event. volume_db is added to the event's own volume; pitch
## multiplies its pitch (1.0 = normal). Returns true if a sound started.
func play(event: StringName, volume_db := 0.0, pitch := 1.0) -> bool:
	if not EVENTS.has(event):
		if not _warned.has(event):
			_warned[event] = true
			push_warning("Sfx: no event called '%s'. Add it to EVENTS in scripts/core/sfx.gd." % event)
		return false
	var streams: Array = _streams.get(event, [])
	if streams.is_empty():
		return false
	var info: Dictionary = EVENTS[event]
	var now := Time.get_ticks_msec()
	if _last_ms.has(event) and now - int(_last_ms[event]) < int(info.get("gap", 0.0) * 1000.0):
		return false
	_last_ms[event] = now
	var player := _free_player()
	player.stream = streams[randi() % streams.size()]
	player.volume_db = info.get("volume", 0.0) + volume_db
	var wobble: float = info.get("pitch", 0.0)
	player.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-wobble, wobble)))
	player.play()
	played.emit(event)
	return true


## Plays an event that happens at a spot in the level. On screen it plays at
## full volume; off screen it gets quieter, and far away it doesn't play.
func play_at(event: StringName, world_pos: Vector2, volume_db := 0.0, pitch := 1.0) -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam:
		var view := get_viewport().get_visible_rect().size / cam.zoom
		var screen := Rect2(cam.get_screen_center_position() - view * 0.5, view)
		var off := 0.0
		if not screen.has_point(world_pos):
			off = (screen.get_center() - world_pos).length() - (view * 0.5).length()
		var k := clampf(1.0 - off / FADE_DISTANCE, 0.0, 1.0)
		if k <= 0.0:
			return false
		volume_db += linear_to_db(k)
	return play(event, volume_db, pitch)


## True if the event has a sound file (yours or the placeholder).
func has_sound(event: StringName) -> bool:
	return not _streams.get(event, []).is_empty()


## The files an event plays from, as found by the last reload().
func files_for(event: StringName) -> PackedStringArray:
	return _paths.get(event, PackedStringArray())


## Stops every sound effect (used when changing scenes, for example).
func stop_all() -> void:
	for p in _players:
		p.stop()


## Let go of every sound when the game quits, so nothing is left playing.
func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	_streams.clear()


func _free_player() -> AudioStreamPlayer:
	for i in _players.size():
		var p := _players[(_next_voice + i) % _players.size()]
		if not p.playing:
			_next_voice = (_next_voice + i + 1) % _players.size()
			return p
	# All busy: cut one off, taking turns.
	var p := _players[_next_voice]
	_next_voice = (_next_voice + 1) % _players.size()
	return p
