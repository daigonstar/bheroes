extends Node
## Plays the game's music: one track at a time, on the Music bus (so the
## Music volume in Options controls it), crossfading from one track to the
## next. Runs even while the game is paused.
##
## A track is a file in assets/music/ named after it. Drop the file in and the
## game picks it up; no code to change:
##   assets/music/cinder_street.ogg      (or .mp3 / .wav)
## A track with no file plays the one it borrows in BORROWED, until you add the
## real file. With nothing to borrow it is silent and the game carries on as
## normal, so you can name tracks in scenes before you've written them.
##
## Tracks loop, apart from the ones listed in PLAY_ONCE (short jingles). For a
## track with an intro, set its Loop Offset in Godot's Import dock (seconds
## into the file where the loop starts): see docs/dev/music.md.
##
## Scenes choose their music in the Inspector: the title screen, each
## StageZone and the StageBossArena have a Music field. From a script:
##   Music.play(&"boss_escort")        crossfade to a track
##   Music.play(&"boss_escort", 0.3)   faster crossfade (seconds)
##   Music.play_from(&"boss_escort", 9.0)   start 9 seconds in
##   Music.stop()                      fade out to silence
##
## In the browser version the songs aren't inside the game: they sit in a music
## folder on the website and each one is fetched the first time it's asked for
## (see "In the browser" below and docs/dev/web-build.md). play() then starts
## the song when it arrives, and play_from() starts it where it should be by
## then, so a boss fight stays in time with its song.

## Emitted when a different track is asked for (even one with no file yet).
signal track_changed(track: StringName)

const FOLDER := "res://assets/music/"
const EXTENSIONS: Array[String] = ["ogg", "mp3", "wav"]
const DEFAULT_FADE := 1.0
const BUS := &"Music"
## Tracks that play once and stop instead of looping.
const PLAY_ONCE: Array[StringName] = [&"mission_clear", &"game_over"]
## Tracks that aren't made yet, and the finished track each one borrows. A file
## with the track's own name always wins, so there's nothing to change here when
## you add one; you can delete its line whenever you like.
const BORROWED := {
	&"ward7_high_roof": &"ward7_rooftops",
	&"dock19_light": &"centre_gardens",
	&"ward3_barrier": &"centre_backstreets",
	&"ward3_avenue": &"ward7_street",
	&"ward3_intake": &"dock19_sheds",
	&"ward3_scar": &"centre_ward_zero",
	&"ward3_tenements": &"cinder_lantern_row",
	&"ward3_exchange": &"metro_halt",
	&"ward3_school": &"centre_gardens",
	&"boss_chrono": &"boss_ten",
}

## Written by addons/web_export into browser builds: song name -> Loop Offset.
const SONG_LIST := "res://web_songs.json"
## How many fetched songs to keep. Older ones are fetched again if needed.
const KEEP_SONGS := 8

## The track asked for last (empty when stopped). Set even when its file is
## missing, so the game knows what should be playing.
var current: StringName = &""

var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tween: Tween
var _extra := {}  ## track -> AudioStream given by add_track()
var _warned := {}

var _web_songs := {}  ## what SONG_LIST says; empty outside a browser build
var _web_folder := ""  ## the music folder's address
var _fetched := {}  ## song -> AudioStream, oldest first
var _fetching := {}  ## song -> its HTTPRequest
## The song play() is waiting for, its fade, and where to start: seconds into the
## song at _wait_since, or -1 for "from the top whenever it's here".
var _waiting: StringName = &""
var _wait_fade := 0.0
var _wait_from := -1.0
var _wait_since := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "Player%d" % i
		p.bus = BUS
		# Browsers would otherwise unpack a whole song before its first note,
		# which freezes the game for a moment.
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		p.finished.connect(_on_finished.bind(p))
		add_child(p)
		_players.append(p)
	if OS.has_feature("web") and FileAccess.file_exists(SONG_LIST):
		_web_songs = JSON.parse_string(FileAccess.get_file_as_string(SONG_LIST))
		_web_folder = str(JavaScriptBridge.eval("new URL('music/', document.baseURI).href"))


## Crossfades to `track` over `fade` seconds (0 = cut straight to it). Asking
## for the track that's already playing does nothing, so zones can call this
## freely without restarting the song.
func play(track: StringName, fade := DEFAULT_FADE) -> void:
	if track == &"":
		stop(fade)
		return
	if track == current:
		return
	var before := find_stream(current)
	current = track
	_waiting = &""
	track_changed.emit(track)
	var stream := find_stream(track)
	if stream != null and stream == before and is_playing():
		return  # both names share one song (see BORROWED), so let it carry on
	if stream == null and _web_song(track) != &"":
		_waiting = _web_song(track)
		_wait_fade = fade
		_wait_from = -1.0
		_fetch(_waiting)
		_fade_to(null, fade)
		return
	if stream == null:
		if not _warned.has(track):
			_warned[track] = true
			print("Music: no file for '%s' in %s yet, playing silence." % [track, FOLDER])
		_fade_to(null, fade)
		return
	_set_looping(stream, not PLAY_ONCE.has(track))
	_fade_to(stream, fade)


## Like play(), but from `seconds` into the song. If it's already playing it
## jumps there. Boss fights use it to land on the moment the band comes in.
func play_from(track: StringName, seconds: float, fade := DEFAULT_FADE) -> void:
	var stream := find_stream(track)
	if track == current and stream != null and is_playing():
		_fade_to(stream, fade)  # the same song, crossfaded into its other part
	else:
		play(track, fade)
	if _waiting != &"":
		_wait_from = seconds
		_wait_since = Time.get_ticks_msec()
	elif is_playing() and stream != null:
		active_player().seek(seconds)


## Fades the music out to silence.
func stop(fade := DEFAULT_FADE) -> void:
	current = &""
	_waiting = &""
	_fade_to(null, fade)


## True while a track is audible (false for a track with no file).
func is_playing() -> bool:
	return _players[_active].playing


## The player the current track is on (tests and effects use this).
func active_player() -> AudioStreamPlayer:
	return _players[_active]


## True if `track` has a file (or was added with add_track).
func has_track(track: StringName) -> bool:
	return find_stream(track) != null or _web_song(track) != &""


## Fetches a song ahead of time so it starts on the beat. Only does something in
## the browser version; everywhere else the songs are already here.
func get_ready_for(track: StringName) -> void:
	if find_stream(track) == null and _web_song(track) != &"":
		_fetch(_web_song(track))


## The stream for a track: one added with add_track, else the first of
## assets/music/<track>.ogg / .mp3 / .wav that exists, else the track it borrows
## in BORROWED. Null if none.
func find_stream(track: StringName) -> AudioStream:
	if _extra.has(track):
		return _extra[track]
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, track, ext]
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	if _fetched.has(track):
		return _fetched[track]
	if BORROWED.has(track) and not _web_songs.has(track):
		return find_stream(BORROWED[track])
	return null


## Uses `stream` for `track` instead of a file. For tests, or music made in
## code. Pass null to go back to the file.
func add_track(track: StringName, stream: AudioStream) -> void:
	if stream == null:
		_extra.erase(track)
	else:
		_extra[track] = stream


func _fade_to(stream: AudioStream, fade: float) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	var new: AudioStreamPlayer = null
	if stream != null:
		_active = 1 - _active
		new = _players[_active]
		new.stop()
		new.stream = stream
		_set_level(0.0 if fade > 0.0 else 1.0, new)
		new.play()
	# Everything else goes quiet: the last track, and one still on its way out
	# from the change before that.
	var leaving := _players.filter(func(p: AudioStreamPlayer) -> bool: return p != new)
	if fade <= 0.0:
		for p: AudioStreamPlayer in leaving:
			p.stop()
		return
	_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for p: AudioStreamPlayer in leaving:
		if p.playing:
			_tween.tween_method(_set_level.bind(p), _get_level(p), 0.0, fade)
	if new:
		_tween.tween_method(_set_level.bind(new), 0.0, 1.0, fade)
	_tween.chain().tween_callback(func() -> void:
		for p: AudioStreamPlayer in leaving:
			p.stop())


# --- In the browser ---------------------------------------------------------

## The song on the website that `track` plays, itself or the one it borrows.
## Empty if there is none, and always outside a browser build.
func _web_song(track: StringName) -> StringName:
	if _web_songs.has(track):
		return track
	return _web_song(BORROWED[track]) if BORROWED.has(track) else &""


func _fetch(song: StringName) -> void:
	if _fetching.has(song) or _fetched.has(song):
		return
	var request := HTTPRequest.new()
	request.download_chunk_size = 1 << 20  # one chunk arrives per frame
	add_child(request)
	_fetching[song] = request
	request.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		request.queue_free()
		var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200
		_arrived(song, AudioStreamOggVorbis.load_from_buffer(body) if ok else null))
	if request.request("%s%s.ogg" % [_web_folder, song]) != OK:
		request.queue_free()
		_arrived(song, null)


## A song is here (null: it couldn't be fetched, so it stays silent and the next
## play() tries again). Starts it if it's still the one wanted.
func _arrived(song: StringName, stream: AudioStreamOggVorbis) -> void:
	_fetching.erase(song)
	if stream == null:
		push_warning("Music: couldn't fetch '%s'." % song)
		if _waiting == song:
			_waiting = &""
			current = &""
		return
	stream.loop_offset = float(_web_songs.get(song, 0.0))
	_fetched[song] = stream
	for old: StringName in _fetched.keys():
		if _fetched.size() <= KEEP_SONGS:
			break
		if old != song and old != _web_song(current):
			_fetched.erase(old)
	if _waiting != song:
		return
	_waiting = &""
	_set_looping(stream, not PLAY_ONCE.has(current))
	_fade_to(stream, _wait_fade)
	if _wait_from >= 0.0:
		active_player().seek(_wait_from + (Time.get_ticks_msec() - _wait_since) / 1000.0)


## Volume as 0..1 (how loud it sounds), not decibels.
func _set_level(level: float, player: AudioStreamPlayer) -> void:
	player.volume_db = linear_to_db(maxf(level, 0.0001))


func _get_level(player: AudioStreamPlayer) -> float:
	return db_to_linear(player.volume_db)


## Ogg and mp3 loop seamlessly by themselves (keeping any Loop Offset set
## in the Import dock). Wav files are restarted in _on_finished instead.
func _set_looping(stream: AudioStream, loop: bool) -> void:
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.set("loop", loop)


func _on_finished(player: AudioStreamPlayer) -> void:
	if player != _players[_active] or current == &"" or PLAY_ONCE.has(current):
		return
	player.play()
