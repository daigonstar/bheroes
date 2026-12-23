class_name StageBoss
extends Node2D
## What every stage's boss fight shares: the trigger line, the walls that close
## the arena, the camera lock, the boss bar, the entrance, the music's timing,
## and starting over if the party falls. A fight extends this and fills in
## _begin_fight(), _entrance(), _open_fight() and _clear_fight(). See
## archon_escort.gd and relay_captain_fight.gd.
##
## The first time, crossing the line plays the entrance: the hero stands still,
## the song's intro runs under the boss's arrival, the name card lands, and the
## fight opens as the song kicks in (song_kicks_in). After a defeat there's no
## entrance: the boss is ready and the song starts at the kick. Docs:
## docs/dev/boss-fights.md.
##
## phase: 0 waiting at the trigger, 1 and 2 fighting, 3 beaten.

signal started
signal phase_changed(phase: int)
signal beaten
## The fight went back to the start (the hero died mid-fight).
signal fight_reset
## Play the boss's song now, from this many seconds in.
signal music_cue(from: float)
## The entrance is over and the boss is moving.
signal opened

const BOSS_BAR := preload("res://scripts/ui/boss_bar.gd")
## The name card lands this long before the song kicks in.
const CARD_LEAD := 1.1
## If the talk ends with more than this left of the intro, the song jumps ahead.
const LONGEST_WAIT := 3.0

@export var arena_left := 3740.0
@export var arena_right := 5000.0
@export var trigger_x := 3900.0
@export var floor_y := 150.0
@export_group("Entrance")
## Seconds into the boss's song where the drums and guitars come in.
@export var song_kicks_in := 14.0
## The name on the card and on the bar, and the small line with it.
@export var boss_title := "BOSS"
@export var boss_subtitle := ""
@export_group("")

var phase := 0
var hero: HeroController
var camera: Camera2D
var set_root: Node3D
var bar: BossBar

## The entrance has been seen: next time the fight just starts.
var introduced := false
## Holds the hero still while people talk (see StoryScene).
var scene := StoryScene.new()
var card := BossCard.new()

## Goes up when the fight restarts, so a scene still waiting on a timer stops.
var _take := 0
var _song_time := 0.0
var _focus := Node2D.new()
var _walls: Array[StaticBody2D] = []
var _old_limits := Vector2i.ZERO


func _ready() -> void:
	add_to_group(&"boss")
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	bar = BOSS_BAR.new()
	layer.add_child(bar)
	bar.visible = false
	layer.add_child(card)
	add_child(scene)
	add_child(_focus)
	_focus.top_level = true


## Hook up the level's pieces. Call before the hero can reach the trigger.
func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, _p_wreck: CollisionObject2D = null) -> void:
	hero = p_hero
	camera = p_camera
	set_root = p_set_root
	if hero:
		hero.died.connect(_on_hero_died)


func _physics_process(delta: float) -> void:
	_song_time += delta
	if phase == 0 and hero and hero.state != HeroController.State.DEAD \
			and hero.global_position.x >= trigger_x and hero.global_position.x < arena_right \
			and absf(hero.global_position.y - floor_y) < 120.0:
		start_fight()


func start_fight() -> void:
	phase = 1
	_take += 1
	_close_arena()
	_begin_fight()
	started.emit()
	phase_changed.emit(phase)
	_run_entrance()


func _run_entrance() -> void:
	var take := _take
	if introduced:
		music_cue.emit(maxf(song_kicks_in - CARD_LEAD, 0.0))
		_quick_entrance()
	else:
		introduced = true
		hero.velocity.x = 0.0
		hero._invulnerable = 60.0
		scene.hold(hero)
		_song_later(maxf(_entrance_seconds() - song_kicks_in, 0.0))
		await _entrance()
		if take != _take:
			return
		await _wait_for_kick()
		if take != _take:
			return
		look_back()
		scene.release()
		hero._invulnerable = 0.8
	_open_fight()
	opened.emit()


## The song starts so that it kicks in as the talk ends: a long talk begins in
## silence, a short one gets the whole intro under it.
func _song_later(after: float) -> void:
	var take := _take
	_song_time = -after
	if after > 0.0:
		music_cue.emit(-1.0)
		await get_tree().create_timer(after, false).timeout
		if take != _take or _song_time < -0.5 or _song_time > 1.0:
			return
	_song_time = 0.0
	music_cue.emit(0.0)


## The name card, timed to end as the drums come in.
func _wait_for_kick() -> void:
	var left := song_kicks_in - CARD_LEAD - _song_time
	if scene.skipped or left > LONGEST_WAIT:
		_song_time = song_kicks_in - CARD_LEAD
		music_cue.emit(maxf(_song_time, 0.0))
	elif left > 0.0:
		await scene.wait(left)
	card.show_name(boss_title, boss_subtitle)
	Sfx.play(&"boss_card")
	GameFeel.shake(3.0, 0.3)
	await get_tree().create_timer(CARD_LEAD if not scene.skipped else 0.4, false).timeout


## Back to the start: everything the fight spawned gone, arena open, trigger armed.
func reset_fight() -> void:
	phase = 0
	_take += 1
	scene.release()
	card.hide_name()
	look_back()
	if is_inside_tree():
		StrikeLine.clear(get_tree())
	_clear_fight()
	_open_arena()
	bar.visible = false
	fight_reset.emit()


## Skip the fight: the arena open and the boss gone. For a save where it's
## already done, and for tests. A fight that leaves something behind (Cinder
## Ward's van) adds it in its own version.
func mark_beaten() -> void:
	reset_fight()
	phase = 3


# --- For each fight to fill in --------------------------------------------

## The hero crossed the line: bring in the boss.
func _begin_fight() -> void:
	pass


## The boss arrives and says its piece. The hero is held by `scene` for all of
## it: await scene.say() and scene.wait(), and move the camera with look_at_x().
func _entrance() -> void:
	pass


## About how long _entrance() takes, so the song can be timed to it.
func _entrance_seconds() -> float:
	return 0.0


## Instead of the entrance after a defeat. Don't wait for anything here.
func _quick_entrance() -> void:
	pass


## The boss starts moving and the bar shows.
func _open_fight() -> void:
	pass


## Remove everything the fight spawned.
func _clear_fight() -> void:
	pass


# --- For scenes -------------------------------------------------------------

## How long a list of lines stays up (see StoryCaption).
static func seconds_to_say(lines: PackedStringArray) -> float:
	var out := 0.0
	for line in lines:
		out += 1.7 + line.substr(line.find(":") + 1).strip_edges().length() * 0.045
	return out


## Point the camera at a place in the arena until look_back().
func look_at_point(at: Vector2) -> void:
	if camera is GameCamera:
		_focus.global_position = at
		(camera as GameCamera).target = _focus


func look_back() -> void:
	if camera is GameCamera and (camera as GameCamera).target == _focus and is_instance_valid(hero):
		(camera as GameCamera).target = hero


## Stop everyone and everything in the arena, or let them go again.
func freeze_enemies(on: bool) -> void:
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and e.global_position.x > arena_left - 100.0 and e.global_position.x < arena_right + 100.0 \
				and absf(e.global_position.y - floor_y) < 400.0:
			e.frozen = on


func clear_shots() -> void:
	for node in get_parent().get_children():
		if node is Bolt:
			node.queue_free()
	StrikeLine.clear(get_tree())


# --- Arena ----------------------------------------------------------------

func _close_arena() -> void:
	for x in [arena_left - 16.0, arena_right]:
		var wall := StaticBody2D.new()
		wall.collision_layer = 1
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(16, 400)
		shape.shape = rect
		shape.position = Vector2(8, -200)
		wall.add_child(shape)
		wall.position = Vector2(x, floor_y)
		add_child(wall)
		_walls.append(wall)
	if camera:
		_old_limits = Vector2i(camera.limit_left, camera.limit_right)
		camera.limit_left = int(arena_left - 16.0)
		camera.limit_right = int(arena_right + 16.0)
	GameFeel.shake(2.0, 0.3)


func _open_arena() -> void:
	for w in _walls:
		w.queue_free()
	_walls.clear()
	if camera and _old_limits != Vector2i.ZERO:
		camera.limit_left = _old_limits.x
		camera.limit_right = _old_limits.y


func _on_hero_died() -> void:
	if phase in [0, 3]:
		return
	await get_tree().create_timer(1.2, false).timeout
	# The boss can go down in the same moment as the hero: that's a win.
	if phase in [1, 2]:
		reset_fight()
