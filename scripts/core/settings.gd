extends Node
## Player settings: fullscreen, volume and the player's own buttons (ButtonMap). Saved to user://settings.cfg and
## applied on boot, so they hold whether the game starts at the title screen
## or straight in a level. Also makes sure the Music and SFX buses exist, so
## Robb's tracks and sound effects always have somewhere to go.

signal changed

const PATH := "user://settings.cfg"
const BUSES: Array[StringName] = [&"Music", &"SFX"]
const STEPS := 10
## Browsers skip the SFX bus's compressor and limiter, so loud moments would
## crackle. Turning the sounds down there leaves room for several at once.
const WEB_SFX_DB := -7.0

var fullscreen := false
var music_volume := 8  ## 0..STEPS
var sfx_volume := 8  ## 0..STEPS
var hints := true  ## the tutorial's button prompts (LessonGuide)
var screen_shake := true  ## the camera jumps when a hit lands
var rumble := true  ## the controller buzzes when a hit lands
var minimap := true  ## the small map in the HUD; the ward map turns it on and off
## For testing: every ward is open, whatever the story says, and the pause menu
## always offers the bunker. Only in the editor and debug builds, never in a
## released game (Options on the title screen).
var all_wards_open := false


func _ready() -> void:
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	_setup_bus_effects()
	load_settings()
	apply()


func _setup_bus_effects() -> void:
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	if sfx_idx != -1 and AudioServer.get_bus_effect_count(sfx_idx) == 0:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -12.0
		comp.ratio = 3.0
		comp.attack_us = 2000.0
		comp.release_ms = 80.0
		comp.gain = 1.5
		AudioServer.add_bus_effect(sfx_idx, comp)
		var lim := AudioEffectLimiter.new()
		lim.ceiling_db = -0.5
		lim.threshold_db = -1.5
		AudioServer.add_bus_effect(sfx_idx, lim)

	var music_idx := AudioServer.get_bus_index(&"Music")
	if music_idx != -1 and AudioServer.get_bus_effect_count(music_idx) == 0:
		# Dedicated gain stage for transient SFX ducking (keeps bus volume clean).
		var duck := AudioEffectAmplify.new()
		duck.volume_db = 0.0
		AudioServer.add_bus_effect(music_idx, duck)

	var master_idx := AudioServer.get_bus_index(&"Master")
	if master_idx != -1 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var master_lim := AudioEffectLimiter.new()
		master_lim.ceiling_db = -0.3
		master_lim.threshold_db = -1.0
		AudioServer.add_bus_effect(master_idx, master_lim)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	fullscreen = cfg.get_value("video", "fullscreen", fullscreen)
	minimap = cfg.get_value("game", "minimap", minimap)
	hints = cfg.get_value("game", "hints", hints)
	screen_shake = cfg.get_value("game", "screen_shake", screen_shake)
	rumble = cfg.get_value("game", "rumble", rumble)
	music_volume = clampi(cfg.get_value("audio", "music", music_volume), 0, STEPS)
	all_wards_open = OS.is_debug_build() and cfg.get_value("testing", "all_wards_open", all_wards_open)
	sfx_volume = clampi(cfg.get_value("audio", "sfx", sfx_volume), 0, STEPS)
	ButtonMap.load_from(cfg)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("game", "minimap", minimap)
	cfg.set_value("game", "hints", hints)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.set_value("game", "rumble", rumble)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	ButtonMap.save_to(cfg)
	if OS.is_debug_build():
		cfg.set_value("testing", "all_wards_open", all_wards_open)
	cfg.save(PATH)


func apply() -> void:
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	_set_bus(&"Music", music_volume)
	_set_bus(&"SFX", sfx_volume)
	changed.emit()


func _set_bus(bus: StringName, steps: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_mute(i, steps <= 0)
	var quieter := WEB_SFX_DB if bus == &"SFX" and OS.has_feature("web") else 0.0
	AudioServer.set_bus_volume_db(i, linear_to_db(float(steps) / STEPS) + quieter)
