class_name ChronoFight
extends StageBoss
## The fight in the Stopped Square (Chapter 5, "The Stopped Hour").
##   1  to 65%: Chrono alone, on foot, and never where he was
##   2  two stasis pockets open in the square, which slow his own shots as much as
##      anybody's, and he starts leaving marks to come back to
##   3  below 30%: the time rift, a ring along the floor that slows whoever it
##      catches
## Beaten, he steps back into the crack he came out of, and the way to the relay
## is open. If the party falls after the pockets have opened, it starts again
## from there.

const CHRONO_SCENE := preload("res://scenes/enemies/chrono.tscn")

## How near the ring has to pass to slow somebody: a little further than it hurts,
## so that the hit doesn't get there first.
const RING_REACH := 40.0

## Where the two pockets open, from the arena's left edge, and how high up.
@export var pocket_xs := PackedFloat32Array([270, 690])
@export var pocket_height := 46.0
@export var pocket_radius := 62.0
## How far in from the right he comes out of the air.
@export var comes_in_at := 250.0
## Said over his entrance, with stage directions (see StoryScene).
@export var meeting := PackedStringArray()
## Said when the party comes back after a defeat, one line a try, in this order.
## The last one stays. He remembers every try, and nobody asks him how.
@export var again := PackedStringArray()
## Said once he's down, and by whom he leaves behind.
@export var parting := PackedStringArray()

var chrono: ChronoBoss
var pockets: Array[StasisPocket] = []
var tear: RiftTear
var _tries := 0


func _begin_fight() -> void:
	chrono = CHRONO_SCENE.instantiate() as ChronoBoss
	chrono.position = Vector2(arena_right - comes_in_at, floor_y)
	chrono.facing = -1
	chrono.frozen = true
	chrono.arena = Vector2(arena_left, arena_right)
	get_parent().add_child(chrono)
	chrono.pockets_open.connect(_on_pockets_open)
	chrono.hero_marked.connect(func(_at: Vector2) -> void: bar.say("TIME MARKED — REWIND"))
	chrono.hero_rewound.connect(func(_to: Vector2) -> void: bar.say("REWOUND"))
	chrono.hero_slipped.connect(func() -> void: bar.say("TIME SLIPPED"))
	chrono.defeated.connect(_on_defeated)
	tear = RiftTear.new()
	tear.open_at_start = false
	tear.tall = 104.0
	tear.wide = 34.0
	tear.position = chrono.position
	tear.z_index = -1
	get_parent().add_child(tear)


## From the second part the pockets are what he opens with.
func _pick_up() -> void:
	chrono.hp = floori(chrono.max_hp * part_health)


func _entrance() -> void:
	chrono.visible = false
	var step_out := func(cue: StringName) -> void:
		if cue == &"arrive":
			_arrive()
	scene.cue.connect(step_out)
	await scene.perform(StoryCaption.for_crew(meeting))
	scene.cue.disconnect(step_out)
	_arrive()


func _quick_entrance() -> void:
	if again.is_empty():
		return
	StoryCaption.say(get_tree(), [again[mini(_tries, again.size() - 1)]])
	_tries += 1


func _arrive() -> void:
	if not is_instance_valid(chrono) or chrono.visible:
		return
	chrono.visible = true
	tear.open(0.3)
	GameFeel.shake(2.5, 0.4)
	AttackFx.pulse(get_parent(), chrono.position + Vector2(0, -40), StasisPocket.EMERALD, 80.0)
	await get_tree().create_timer(0.9, false).timeout
	if is_instance_valid(tear):
		tear.close(0.5)


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	chrono.visible = true
	chrono.frozen = false
	bar.show_boss(boss_title, boss_subtitle, chrono.max_hp, chrono.max_hp)
	bar.notch(PackedFloat32Array([chrono.turns_at, chrono.last_stand_at]))
	watch(chrono)


func _on_pockets_open() -> void:
	phase = 2
	reach(1, chrono.turns_at)
	phase_changed.emit(2)
	for x in pocket_xs:
		var p := StasisPocket.new()
		p.radius = pocket_radius
		p.position = Vector2(arena_left + x, floor_y - pocket_height)
		get_parent().add_child(p)
		pockets.append(p)
	bar.say("TIME STOPS IN PLACES")
	StoryCaption.say(get_tree(), ["CHRONO: You're very quick. It doesn't matter. I've got all of today."])


func _physics_process(delta: float) -> void:
	super(delta)
	if phase not in [1, 2] or hero == null or not is_instance_valid(chrono):
		return
	# The ring slows whoever it touches, even through a guard. Off the ground or
	# mid-roll it goes by.
	for ring: Node2D in get_tree().get_nodes_in_group(&"time_rift"):
		if absf(ring.global_position.x - hero.global_position.x) < RING_REACH and hero.global_position.y > floor_y - 30.0 \
				and hero.state != HeroController.State.DODGE and hero._invulnerable <= 0.0 and not hero.is_slowed():
			chrono.drag_down(hero)
			bar.say("SLOWED")
	# Phase 1+ emerald echo blades also apply a short temporal drag on contact.
	for bolt: Node2D in get_tree().get_nodes_in_group(&"chrono_echo"):
		if bolt.global_position.distance_to(hero.global_position + Vector2(0, -34)) < 24.0 \
				and hero.state != HeroController.State.DODGE and hero._invulnerable <= 0.0 and not hero.is_slowed():
			hero.slow_down(0.68, ChronoBoss.ECHO_SLOW)


func _on_defeated(_e: Node) -> void:
	phase = 3
	if is_instance_valid(chrono):
		chrono.hero_echo = Vector2.INF
	StrikeLine.clear(get_tree())
	clear_shots()
	_close_pockets()
	bar.say("CHRONO STEPS BACK")
	StoryCaption.hush(get_tree())
	StoryCaption.say(get_tree(), StoryCaption.for_crew(parting))
	var take := _take
	var him := chrono
	await get_tree().create_timer(2.6, false).timeout
	if take != _take or not is_instance_valid(him):
		return
	tear.position = him.position + Vector2(24 * him.facing, 0)
	tear.open()
	him.leave_ghost()
	create_tween().tween_property(him, ^"modulate:a", 0.0, 0.5)
	await get_tree().create_timer(0.7, false).timeout
	if take != _take:
		return
	if is_instance_valid(tear):
		tear.close(0.6)
	bar.visible = false
	_open_arena()
	beaten.emit()


func _close_pockets() -> void:
	for p in pockets:
		if is_instance_valid(p):
			p.queue_free()
	pockets.clear()


func _clear_fight() -> void:
	_close_pockets()
	for node in [chrono, tear]:
		if is_instance_valid(node):
			node.queue_free()
	chrono = null
	tear = null
	StoryCaption.hush(get_tree(), true)


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3
