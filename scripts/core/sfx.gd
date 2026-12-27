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
const SPATIAL_VOICES := 8  ## stereo-panned world sounds for play_at()

## Every event, with how it plays:
##   volume    decibels; 0 = as recorded, -6 = about half as loud
##   pitch     random pitch wobble each time, 0.08 = up to 8% up or down
##   gap       seconds before the same event can play again (stops ten
##             hits in one frame from turning into one horribly loud one)
##   priority  when true, voice stealing avoids cutting this sound off
##   duck      optional {db, hold, release} to briefly dip the Music bus
const EVENTS := {
	# Hero attacks
	&"swing_light": {"volume": -3.0, "pitch": 0.1, "gap": 0.03},
	&"swing_heavy": {"volume": -1.0, "pitch": 0.06, "gap": 0.05},
	&"swing_super": {"volume": 0.0, "pitch": 0.0, "gap": 0.1, "priority": true, "duck": {"db": -4.0, "hold": 0.25, "release": 0.45}},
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
	&"parry": {"volume": -1.0, "pitch": 0.02, "gap": 0.05, "priority": true, "duck": {"db": -5.0, "hold": 0.12, "release": 0.35}},
	&"hero_hurt": {"volume": -2.0, "pitch": 0.06, "gap": 0.08},
	&"hero_death": {"volume": 0.0, "pitch": 0.0, "gap": 0.5, "priority": true, "duck": {"db": -6.0, "hold": 0.5, "release": 0.8}},
	&"hero_switch": {"volume": -4.0, "pitch": 0.0, "gap": 0.1},
	&"ember_full": {"volume": -4.0, "pitch": 0.0, "gap": 0.5, "priority": true},
	&"heal": {"volume": -4.0, "pitch": 0.0, "gap": 0.2},
	&"pickup": {"volume": -3.0, "pitch": 0.0, "gap": 0.1},
	&"level_up": {"volume": -3.0, "pitch": 0.0, "gap": 0.3, "priority": true, "duck": {"db": -3.5, "hold": 0.3, "release": 0.5}},
	# Hits landing on enemies
	&"hit_light": {"volume": -3.0, "pitch": 0.12, "gap": 0.03},
	&"hit_heavy": {"volume": -1.0, "pitch": 0.08, "gap": 0.04},
	&"hit_thump": {"volume": -1.0, "pitch": 0.06, "gap": 0.06},  # the low end under a heavy hit
	&"enemy_hit": {"volume": -4.0, "pitch": 0.12, "gap": 0.03},
	&"enemy_block": {"volume": -4.0, "pitch": 0.08, "gap": 0.04},
	&"aegis_break": {"volume": -1.0, "pitch": 0.04, "gap": 0.1, "priority": true, "duck": {"db": -4.0, "hold": 0.15, "release": 0.35}},
	&"enemy_death": {"volume": -2.0, "pitch": 0.08, "gap": 0.06},
	# Enemy attacks
	&"enemy_windup": {"volume": -8.0, "pitch": 0.1, "gap": 0.1},
	&"enemy_shot": {"volume": -7.0, "pitch": 0.1, "gap": 0.06},
	&"shock_slam": {"volume": -2.0, "pitch": 0.05, "gap": 0.1},
	# Archon Escort boss: the mag-van, its turret and the sergeant
	&"turret_fire": {"volume": -7.0, "pitch": 0.08, "gap": 0.06},
	&"turret_cut": {"volume": 0.0, "pitch": 0.0, "gap": 0.5, "priority": true, "duck": {"db": -4.0, "hold": 0.2, "release": 0.4}},
	&"van_rev": {"volume": -3.0, "pitch": 0.03, "gap": 0.5},
	&"van_impact": {"volume": -1.0, "pitch": 0.04, "gap": 0.3},
	&"van_destroyed": {"volume": 0.0, "pitch": 0.0, "gap": 0.5, "priority": true, "duck": {"db": -5.0, "hold": 0.35, "release": 0.6}},
	&"van_crash": {"volume": -1.0, "pitch": 0.0, "gap": 0.5, "priority": true},
	# Every boss: the name card, poise running out, and signs of one ahead
	&"boss_card": {"volume": 0.0, "pitch": 0.0, "gap": 0.5, "priority": true, "duck": {"db": -6.0, "hold": 0.45, "release": 0.6}},
	&"poise_break": {"volume": -1.0, "pitch": 0.03, "gap": 0.3, "priority": true, "duck": {"db": -5.0, "hold": 0.2, "release": 0.4}},
	&"horn": {"volume": -3.0, "pitch": 0.02, "gap": 1.0, "priority": true},
	&"small_bell": {"volume": -4.0, "pitch": 0.0, "gap": 0.1},
	&"bell_toll": {"volume": -3.0, "pitch": 0.02, "gap": 0.8, "priority": true},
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
var _last_variant := {}  ## event -> index of last played variant (avoids repeats)
var _players: Array[AudioStreamPlayer] = []
var _voice_priority: Array[bool] = []
var _next_voice := 0
var _spatial_players: Array[AudioStreamPlayer2D] = []
var _spatial_priority: Array[bool] = []
var _next_spatial := 0
var _duck_tween: Tween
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
		_voice_priority.append(false)
	for i in SPATIAL_VOICES:
		var p2d := AudioStreamPlayer2D.new()
		p2d.name = "SpatialVoice%d" % i
		p2d.bus = BUS
		p2d.panning_strength = 0.85
		p2d.attenuation = 0.0
		p2d.max_distance = 4000.0
		add_child(p2d)
		_spatial_players.append(p2d)
		_spatial_priority.append(false)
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
	var info := _prepare_event(event)
	if info.is_empty():
		return false
	var streams: Array = _streams[event]
	var high_priority: bool = info.get("priority", false)
	var player := _free_player(high_priority)
	player.stream = _pick_stream(event, streams)
	player.volume_db = info.get("volume", 0.0) + volume_db
	var wobble: float = info.get("pitch", 0.0)
	player.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-wobble, wobble)))
	player.play()
	if info.has("duck"):
		_duck_music(info["duck"])
	played.emit(event)
	return true


## Plays an event that happens at a spot in the level. On screen it pans left
## or right with the source; off screen it gets quieter, and far away it
## doesn't play.
func play_at(event: StringName, world_pos: Vector2, volume_db := 0.0, pitch := 1.0) -> bool:
	var cam := get_viewport().get_camera_2d()
	if not cam:
		return play(event, volume_db, pitch)
	var view := get_viewport().get_visible_rect().size / cam.zoom
	var screen := Rect2(cam.get_screen_center_position() - view * 0.5, view)
	var off := 0.0
	if not screen.has_point(world_pos):
		off = (screen.get_center() - world_pos).length() - (view * 0.5).length()
	var k := clampf(1.0 - off / FADE_DISTANCE, 0.0, 1.0)
	if k <= 0.0:
		return false
	var info := _prepare_event(event)
	if info.is_empty():
		return false
	var streams: Array = _streams[event]
	var high_priority: bool = info.get("priority", false)
	var player := _free_spatial_player(high_priority)
	player.global_position = world_pos
	player.stream = _pick_stream(event, streams)
	player.volume_db = info.get("volume", 0.0) + volume_db + linear_to_db(k)
	var wobble: float = info.get("pitch", 0.0)
	player.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-wobble, wobble)))
	player.play()
	if info.has("duck"):
		_duck_music(info["duck"])
	played.emit(event)
	return true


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
	for p2d in _spatial_players:
		p2d.stop()


## Let go of every sound when the game quits, so nothing is left playing.
func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null
	for p2d in _spatial_players:
		p2d.stop()
		p2d.stream = null
	_streams.clear()


func _prepare_event(event: StringName) -> Dictionary:
	if not EVENTS.has(event):
		if not _warned.has(event):
			_warned[event] = true
			push_warning("Sfx: no event called '%s'. Add it to EVENTS in scripts/core/sfx.gd." % event)
		return {}
	var streams: Array = _streams.get(event, [])
	if streams.is_empty():
		return {}
	var info: Dictionary = EVENTS[event]
	var now := Time.get_ticks_msec()
	if _last_ms.has(event) and now - int(_last_ms[event]) < int(info.get("gap", 0.0) * 1000.0):
		return {}
	_last_ms[event] = now
	return info


func _pick_stream(event: StringName, streams: Array) -> AudioStream:
	if streams.size() <= 1:
		return streams[0]
	var prev: int = _last_variant.get(event, -1)
	var idx := randi() % streams.size()
	if idx == prev:
		idx = (idx + 1 + randi() % (streams.size() - 1)) % streams.size()
	_last_variant[event] = idx
	return streams[idx]


func _duck_music(cfg: Dictionary) -> void:
	var bus_idx := AudioServer.get_bus_index(&"Music")
	if bus_idx == -1:
		return
	var amp: AudioEffectAmplify = null
	for i in AudioServer.get_bus_effect_count(bus_idx):
		var fx := AudioServer.get_bus_effect(bus_idx, i)
		if fx is AudioEffectAmplify:
			amp = fx
			break
	if amp == null:
		return
	var target_db := minf(amp.volume_db, float(cfg.get("db", -4.0)))
	var hold := float(cfg.get("hold", 0.15))
	var release := float(cfg.get("release", 0.35))
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween().set_ignore_time_scale(true)
	_duck_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tween.tween_property(amp, "volume_db", target_db, 0.025)
	_duck_tween.tween_interval(hold)
	_duck_tween.tween_property(amp, "volume_db", 0.0, release).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _free_player(high_priority := false) -> AudioStreamPlayer:
	for i in _players.size():
		var idx := (_next_voice + i) % _players.size()
		if not _players[idx].playing:
			_next_voice = (idx + 1) % _players.size()
			_voice_priority[idx] = high_priority
			return _players[idx]
	# All busy: prefer stealing a low-priority voice before a priority one.
	for i in _players.size():
		var idx := (_next_voice + i) % _players.size()
		if not _voice_priority[idx]:
			_next_voice = (idx + 1) % _players.size()
			_voice_priority[idx] = high_priority
			return _players[idx]
	var idx := _next_voice
	_next_voice = (idx + 1) % _players.size()
	_voice_priority[idx] = high_priority
	return _players[idx]


func _free_spatial_player(high_priority := false) -> AudioStreamPlayer2D:
	for i in _spatial_players.size():
		var idx := (_next_spatial + i) % _spatial_players.size()
		if not _spatial_players[idx].playing:
			_next_spatial = (idx + 1) % _spatial_players.size()
			_spatial_priority[idx] = high_priority
			return _spatial_players[idx]
	for i in _spatial_players.size():
		var idx := (_next_spatial + i) % _spatial_players.size()
		if not _spatial_priority[idx]:
			_next_spatial = (idx + 1) % _spatial_players.size()
			_spatial_priority[idx] = high_priority
			return _spatial_players[idx]
	var idx := _next_spatial
	_next_spatial = (idx + 1) % _spatial_players.size()
	_spatial_priority[idx] = high_priority
	return _spatial_players[idx]
