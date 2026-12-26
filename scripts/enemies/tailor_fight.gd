class_name TailorFight
extends StageBoss
## The fight in the workshop under Ward-7 (Kuro's side mission, "Thirty-Two").
## The Tailor wears four of the family, one after another. Three of them are
## only people Kuro was trained by. The fourth is Suzu, and that is where Kuro
## finds out how she died, sends the others back, and doesn't stop.
## A defeat comes back to the one it got to. ThirtyTwo sets this up, and plays the memory in the middle.

const TAILOR_SCENE := preload("res://scenes/enemies/tailor.tscn")
const RED := Color(0.96, 0.2, 0.3)

@export var mark_id: StringName = &""
@export var music: StringName = &"boss_tailor"
## The song for the last part, and how many seconds in it starts. 0 once it has
## its own (it opens at full volume); a borrowed one starts at its drums.
@export var her_music: StringName = &"boss_suzu"
@export var her_music_from := 19.2
@export var meeting := PackedStringArray()
## Said when the first, second and third one break ("@cue snap" is the thread
## going).
@export var uncle := PackedStringArray()
@export var aunt := PackedStringArray()
@export var grandmother := PackedStringArray()
## The last one comes out. Cues: "wear" (Suzu's light over the Tailor), "hop"
## (three steps and the small hop), "rage".
@export var her := PackedStringArray()
## Instead of `her` after a defeat.
@export var her_again := PackedStringArray()
## When it's over. Cues: "strike", "light" (what is left of Suzu goes to the box).
@export var after := PackedStringArray()
@export_group("What gives them away")
## Kuro's hint, a few seconds into each part.
@export var hints := PackedStringArray()
@export_group("Kuro, past caring")
## How many times over Kuro's hits count against the last one.
@export var fury := 1.4
## Kuro starts the last part with at least this share of health.
@export_range(0.0, 1.0, 0.05) var second_wind := 1.0

var tailor: Tailor

var _heard := {}
var _shadow := 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if hero == null or hero.fury <= 1.0 or phase != 1 or StoryScene.showing:
		return
	_shadow -= delta
	if _shadow <= 0.0 and hero.velocity.length() > 60.0:
		_shadow = 0.07
		_leave_shadow()


## A red copy of Kuro, left behind.
func _leave_shadow() -> void:
	var copy := AnimatedSprite2D.new()
	copy.sprite_frames = hero.sprite.sprite_frames
	copy.centered = false
	copy.offset = hero.sprite.offset
	copy.animation = hero.sprite.animation
	copy.frame = hero.sprite.frame
	copy.modulate = Color(RED, 0.4)
	copy.z_index = hero.z_index - 1
	get_parent().add_child(copy)
	copy.global_transform = hero.sprite.global_transform
	var t := copy.create_tween()
	t.tween_property(copy, ^"modulate:a", 0.0, 0.28)
	t.tween_callback(copy.queue_free)


func _begin_fight() -> void:
	if not scene.cue.is_connected(_on_cue):
		scene.cue.connect(_on_cue)
	tailor = TAILOR_SCENE.instantiate() as Tailor
	tailor.position = Vector2(arena_left + (arena_right - arena_left) * 0.62, floor_y)
	tailor.facing = -1
	tailor.frozen = true
	tailor.arena = Vector2(arena_left, arena_right)
	get_parent().add_child(tailor)
	tailor.style_broken.connect(_on_style_broken)
	tailor.defeated.connect(_on_defeated)


## part: how many of them have been said goodbye to.
func _pick_up() -> void:
	for style in part:
		_heard[style] = true
	tailor.hp = roundi(tailor.max_hp * part_health)
	if part == Tailor.SUZU:
		_heard[Tailor.SUZU] = true
	else:
		tailor.wear(part)


## Back at the last one: Kuro goes in alone, and the song is Suzu's.
func _back_to_her() -> void:
	var take := _take
	scene.hold(hero)
	await _bring_her_out()
	if take != _take:
		return
	scene.release()
	hero._invulnerable = 1.0
	tailor.wear(Tailor.SUZU)
	tailor.frozen = false


func _entrance() -> void:
	await scene.perform(StoryCaption.for_crew(meeting))


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	if part == Tailor.SUZU:
		_back_to_her()
		return
	tailor.frozen = false
	bar.show_boss(boss_title, boss_subtitle, tailor.max_hp, tailor.max_hp)
	bar.notch(PackedFloat32Array(Tailor.BREAKS_AT.slice(0, 3)))
	watch(tailor)
	_hint(part)


func _hint(style: int) -> void:
	var take := _take
	await get_tree().create_timer(6.0, false).timeout
	if take == _take and phase == 1 and is_instance_valid(tailor) and tailor.style == style and style < hints.size() and not StoryScene.showing:
		StoryCaption.say(get_tree(), StoryCaption.for_crew([hints[style]]))


func _on_cue(what: StringName) -> void:
	if not is_instance_valid(tailor):
		return
	match what:
		&"snap":
			# The reflex burns out: a thread of light, from the neck down.
			Sfx.play_at(&"turret_cut", tailor.global_position)
			AttackFx.impact(get_parent(), tailor.global_position + Vector2(0, -56), Tailor.THREAD, 40.0)
			for i in 4:
				GameFeel.spark(get_parent(), tailor.position + Vector2(0, -60 + i * 14), Tailor.THREAD, 10)
			GameFeel.shake(2.5, 0.25)
			if not scene.skipped:
				tailor._play(&"hurt", true)
		&"wear":
			tailor.show_suzu()
		&"hop":
			if not scene.skipped:
				_hop_across()
		&"rage":
			_lose_it()
		&"strike":
			if not scene.skipped:
				Sfx.play(&"hit_heavy")
				Sfx.play(&"swing_heavy", -4.0)
				GameFeel.shake(4.0, 0.2)
		&"light":
			if not scene.skipped:
				_let_her_go()


## What is left of Suzu gets up from the Tailor and goes towards the box: step,
## step, hop. Only Kuro sees it.
func _let_her_go() -> void:
	scene._put("SUZU", "suzu", Vector2(tailor.global_position.x, floor_y) - scene.global_position, &"idle", false)
	var her_light := scene._cast["SUZU"] as Node2D
	Tailor.as_light(her_light)
	var spr := her_light.get_node(^"Sprite") as AnimatedSprite2D
	var t := her_light.create_tween()
	t.tween_interval(1.6)
	var x := her_light.position.x
	for i in 6:
		var big := i % 3 == 2
		x += 40.0 if big else 28.0
		t.tween_callback(func() -> void:
			scene._act("SUZU", &"rise" if big else &"run")
			if big:
				Sfx.play(&"small_bell", -10.0))
		t.tween_property(her_light, ^"position:x", x, 0.34)
		if big:
			t.parallel().tween_property(spr, ^"position:y", -13.0, 0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			t.parallel().tween_property(spr, ^"position:y", 0.0, 0.17).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.17)
	t.parallel().tween_property(her_light, ^"modulate:a", 0.0, 0.34)


## Step, step, hop. The Tailor shows it off.
func _hop_across() -> void:
	var t := tailor.create_tween()
	var x := tailor.position.x
	for i in 6:
		var big := i % 3 == 2
		x -= 34.0 if big else 20.0
		if big:
			t.tween_callback(tailor.hop.bind(0.4))
		t.tween_property(tailor, ^"position:x", x, 0.4 if big else 0.26).set_trans(Tween.TRANS_SINE)
		t.tween_interval(0.16)


func _lose_it() -> void:
	hero.fury = fury
	hero._set_ember(HeroController.EMBER_MAX)
	if scene.skipped:
		return
	Sfx.play(&"aegis_break")
	GameFeel.shake(5.0, 0.5)
	hero._flash = 1.0
	AttackFx.impact(get_parent(), hero.global_position + Vector2(0, -36), RED, 60.0)
	GameFeel.spark(get_parent(), hero.global_position + Vector2(0, -36), RED, 40)


func _on_style_broken(style: int) -> void:
	var take := _take
	clear_shots()
	scene.hold(hero)
	freeze_enemies(true)
	# After a defeat nobody says it all again.
	var lines: PackedStringArray = [uncle, aunt, grandmother][style]
	await scene.perform(StoryCaption.for_crew(lines) if not _heard.has(style) else PackedStringArray(["@cue snap", "@wait 0.6"]))
	if take != _take:
		return
	_heard[style] = true
	if style == Tailor.HARU:
		await _bring_her_out()
		if take != _take:
			return
	scene.release()
	hero._invulnerable = 1.0
	tailor.wear(style + 1)
	reach(style + 1, Tailor.BREAKS_AT[style])
	freeze_enemies(false)
	if style == Tailor.ISE:  # halfway
		to_chorus(0.5)
	_hint(style + 1)


## The rest of it is Kuro's.
func _bring_her_out() -> void:
	var take := _take
	await scene.perform(["@fade out 0.4"])
	if take != _take:
		return
	hero.fights_alone = true
	hero.can_switch = false
	Party.set_hp(&"kuro", maxi(Party.get_hp(&"kuro"), roundi(Party.max_hp_of(&"kuro") * second_wind)))
	Party.lead_with(&"kuro")
	hero.global_position = Vector2(arena_left + 330.0, floor_y)
	hero.velocity = Vector2.ZERO
	hero.facing = 1
	tailor.global_position = Vector2(arena_left + 580.0, floor_y)
	tailor.facing = -1
	tailor.visual.scale.x = -1.0
	await scene.perform(StoryCaption.for_crew(her if not _heard.has(Tailor.SUZU) else her_again))
	if take != _take:
		return
	_heard[Tailor.SUZU] = true
	bar.show_boss(boss_title, "Wearing Suzu", tailor.hp, tailor.max_hp)
	bar.notch(PackedFloat32Array(Tailor.BREAKS_AT.slice(0, 3)))
	watch(tailor)


## The camera's limits for the fight, after a scene has been somewhere else.
func frame_arena() -> void:
	if camera:
		camera.limit_left = int(arena_left - 16.0)
		camera.limit_right = int(arena_right + 16.0)


func _on_defeated(_e: Node) -> void:
	phase = 3
	clear_shots()
	Party.mark(mark_id)
	bar.visible = false
	var take := _take
	await get_tree().create_timer(1.7, false).timeout
	if take != _take:
		return
	scene.hold(hero)
	await scene.perform(["@fade out 0.12"])
	hero.fury = 1.0
	# Beside him, whichever way he fell.
	var side := -1.0 if tailor.global_position.x > arena_left + 120.0 else 1.0
	hero.global_position = Vector2(tailor.global_position.x + side * 34.0, floor_y)
	hero.facing = int(-side)
	await scene.perform(StoryCaption.for_crew(after))
	scene.release()
	_with_the_crew()
	_open_arena()
	beaten.emit()


func _with_the_crew() -> void:
	if hero:
		hero.fury = 1.0
		hero.fights_alone = false
		hero.can_switch = true
		if Party.lead and not Party.in_pair(Party.lead.id):
			Party.lead_with(Party.main_hero)


func _clear_fight() -> void:
	if is_instance_valid(tailor):
		tailor.queue_free()
	tailor = null
	_with_the_crew()
	StoryCaption.hush(get_tree(), true)
