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
## entrance: the boss is ready and the song starts at the kick. A fight with a
## scene or a turn in the middle calls reach() there, and from then on it starts
## again from that point (_pick_up()), even after leaving the game. Docs:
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
## Nobody starts a boss with fewer of these than TONICS.
const TONIC: StringName = &"ember_tonic"
const TONICS := 2

@export var arena_left := 3740.0
@export var arena_right := 5000.0
@export var trigger_x := 3900.0
@export var floor_y := 150.0
@export_group("Entrance")
## Seconds into the boss's song where the drums and guitars come in.
@export var song_kicks_in := 14.0
## Seconds into the song where each chorus starts. When the fight changes halfway
## the song jumps to the next one.
@export var choruses := PackedFloat32Array()
## The name on the card and on the bar, and the small line with it.
@export var boss_title := "BOSS"
@export var boss_subtitle := ""
@export_group("Weak point")
## Said once each try, if nobody has found the boss's weak point yet.
@export var weakness_hint := PackedStringArray()
@export_group("")

var phase := 0
## How far the fight has got, for starting again after a defeat: 0 is the
## beginning. Each fight counts its own parts.
var part := 0
## The boss's share of health when it got there.
var part_health := 1.0
var hero: HeroController
var camera: Camera2D
var set_root: Node3D
var bar: BossBar

## The entrance has been seen: next time the fight just starts.
var introduced := false
## Holds the hero still while people talk (see StoryScene).
var scene := StoryScene.new()
var card := BossCard.new()
## The hint, the partner and the words over the bar.
var cues := BossCues.new()

## Goes up when the fight restarts, so a scene still waiting on a timer stops.
var _take := 0
var _song_time := 0.0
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
	add_child(cues)
	cues.bar = bar
	add_child(scene)
	scene.by_hand = true


## Hook up the level's pieces. Call before the hero can reach the trigger.
func setup(p_hero: HeroController, p_camera: Camera2D, p_set_root: Node3D, _p_wreck: CollisionObject2D = null) -> void:
	hero = p_hero
	cues.hero = p_hero
	camera = p_camera
	set_root = p_set_root
	if hero:
		hero.died.connect(_on_hero_died)


func _physics_process(delta: float) -> void:
	_song_time += delta
	if phase == 3 and (part > 0 or Party.boss_bags.has(_key())):
		_forget()
	if phase == 0 and hero and hero.state != HeroController.State.DEAD \
			and hero.global_position.x >= trigger_x and hero.global_position.x < arena_right \
			and absf(hero.global_position.y - floor_y) < 120.0:
		start_fight()


func start_fight() -> void:
	phase = 1
	_take += 1
	scene.global_position = Vector2(arena_left, floor_y)
	_close_arena()
	_recall()
	_fill_bag()
	_begin_fight()
	if part > 0:
		_pick_up()
	started.emit()
	phase_changed.emit(phase)
	_run_entrance()


func _run_entrance() -> void:
	var take := _take
	if introduced:
		var from := choruses[0] if part > 0 and not choruses.is_empty() else song_kicks_in
		_song_time = maxf(from - CARD_LEAD, 0.0)
		music_cue.emit(_song_time)
		_quick_entrance()
	else:
		introduced = true
		scene.hold(hero)
		_song_later(maxf(_entrance_seconds() - song_kicks_in, 0.0))
		await _entrance()
		if take != _take:
			return
		await _wait_for_kick()
		if take != _take:
			return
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


## The bar follows this boss, and everything around it wakes up. Call it in
## _open_fight() with the boss.
func watch(boss: BossBody, hint := weakness_hint) -> void:
	bar.track(boss)
	cues.hint = hint
	cues.watch(boss)
	if not boss.turning.is_connected(to_chorus):
		boss.turning.connect(to_chorus)


## Jump ahead in the song so that the next chorus starts in `lead` seconds.
func to_chorus(lead := 0.0) -> void:
	var at := BossCues.next_chorus(choruses, _song_time, lead)
	if at >= 0.0:
		_song_time = at
		music_cue.emit(at)


## Back to the start: everything the fight spawned gone, arena open, trigger armed.
func reset_fight() -> void:
	phase = 0
	_take += 1
	scene.release()
	card.hide_name()
	cues.stop()
	if is_inside_tree():
		StrikeLine.clear(get_tree())
	_clear_fight()
	_open_arena()
	bar.visible = false
	fight_reset.emit()


# --- How far it got -------------------------------------------------------

## The fight has got to its next part: a defeat comes back here from now on.
## health: the boss's share of it.
func reach(next: int, health: float) -> void:
	if next <= part:
		return
	part = next
	part_health = health
	Party.boss_progress[_key()] = [part, part_health]
	Saves.request()


## Every try starts with the healing items the first one did: what was used up in
## a fight that was lost comes back. Whatever has been added since stays.
func _fill_bag() -> void:
	var bag: Dictionary = Party.boss_bags.get(_key(), {TONIC: TONICS})
	for id: StringName in bag:
		Party.add_supply(id, maxi(int(bag[id]) - Party.count_of(id), 0))
	Party.boss_bags[_key()] = Party.supplies.duplicate()


func _recall() -> void:
	var saved: Array = Party.boss_progress.get(_key(), [0, 1.0])
	part = int(saved[0])
	part_health = float(saved[1])
	if part > 0:
		introduced = true


func _forget() -> void:
	part = 0
	part_health = 1.0
	Party.boss_progress.erase(_key())
	Party.boss_bags.erase(_key())
	Saves.request()


## What this fight is called in a save: its class name.
func _key() -> String:
	return (get_script() as Script).get_global_name()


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


## Straight after _begin_fight(), when starting again from a later part: put the
## boss and the arena the way they were at `part`, with part_health.
func _pick_up() -> void:
	pass


## The boss arrives and says its piece. The hero is held by `scene` for all of
## it: await scene.perform([...]). Positions in it count from the arena's left edge,
## at floor height.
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

## About how long scene.perform() takes over a list: lines are up for as long as
## StoryCaption shows them, "@wait" and "@camera" for the seconds they name.
static func seconds_to_play(entries: PackedStringArray) -> float:
	var out := 0.0
	for entry in entries:
		if not entry.begins_with("@"):
			out += 2.3 + entry.substr(entry.find(":") + 1).strip_edges().length() * 0.05
		elif entry.begins_with("@wait ") or entry.begins_with("@camera "):
			out += entry.get_slice(" ", entry.get_slice_count(" ") - 1).to_float()
	return out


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
		_fill_bag()
		Saves.request()
