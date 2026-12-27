class_name IgnisDuel
extends StageBoss
## The rival duel on the barge (Chapter 4, "Old Fire, Same Scars"): Renji
## against Ignis, one to one. Nobody else can be switched in.
## Phase 1: just the two of them. At 65% health they lock and have it out.
## Phase 2: Ignis is angry and the deck starts to burn through (FireJets).
## At 30% Sakura has had enough of both of them. Nobody wins. Ignis leaves
## without the manifest, and the crew has it. If Renji falls it starts
## over, or from phase 2 once it has got there.

const IGNIS_SCENE := preload("res://scenes/enemies/ignis_rival.tscn")
const SAKURA := "res://assets/heroes/sakura/anims.json"
const VOLT := "res://assets/heroes/volt/anims.json"
const LOADER := "res://assets/enemies/loader_mech/anims.json"
const PINK := Color(1.0, 0.62, 0.84)
const CYAN := Color(0.35, 0.95, 1.0)
const FLAME := Color(1.0, 0.5, 0.2)

@export_group("What they say")
@export var meeting := PackedStringArray()
## Said instead when the duel starts over.
@export var again := PackedStringArray()
@export var locked := PackedStringArray()
@export var reads_you := PackedStringArray()
@export var stop_it := PackedStringArray()
@export var flustered := PackedStringArray()
@export var volt_says := PackedStringArray()
@export var goodbye := PackedStringArray()
@export var after := PackedStringArray()
@export_group("What it leaves")
@export var mark_id: StringName = &"dock19_manifest"
@export var lore_id: StringName = &"dock19_manifest"
@export var drop_item: StringName = &""
@export var xp_reward := 420
@export var credit_reward := 90
@export_group("")

var ignis: IgnisRival
var sakura: CrewCameo
var volt: CrewCameo
var fires: Array[FireJet] = []

var _props: Array[Node] = []


func _begin_fight() -> void:
	_renji_alone()
	ignis = IGNIS_SCENE.instantiate() as IgnisRival
	ignis.position = Vector2(minf(hero.global_position.x + 330.0, arena_right - 200.0), floor_y)
	ignis.facing = -1
	ignis.frozen = true
	get_parent().add_child(ignis)
	ignis.locked_blades.connect(_on_locked)
	ignis.had_enough.connect(_on_had_enough)
	ignis.read_you.connect(_on_read)


## They've had it out already: Ignis is angry and the deck is burning.
func _pick_up() -> void:
	phase = 2
	ignis.hp = ceili(ignis.max_hp * part_health)
	ignis._locked = true
	ignis.angry = true
	_light_deck()


## Renji leads and fights alone until it's over.
func _renji_alone() -> void:
	hero.fights_alone = true
	hero.can_switch = false
	if Party.get_hp(&"renji") <= 0:
		Party.set_hp(&"renji", Party.max_hp_of(&"renji") / 2)
	Party.lead_with(&"renji")


func _with_the_crew() -> void:
	if hero:
		hero.fights_alone = false
		hero.can_switch = true
		if Party.lead and not Party.in_pair(Party.lead.id):
			Party.lead_with(Party.main_hero)


func _entrance() -> void:
	var take := _take
	await scene.perform(["@camera %d 0 0.5" % int(ignis.position.x - 90.0 - arena_left)])
	if take != _take:
		return
	_throw_loader()
	await scene.wait(1.1)
	if take != _take:
		return
	ignis.strike_pose(&"idle")
	await scene.perform(["@camera %d 0 0.8" % int((ignis.position.x + hero.position.x) / 2.0 - arena_left)])
	await scene.say(meeting)


func _entrance_seconds() -> float:
	return 2.4 + seconds_to_play(meeting)


func _quick_entrance() -> void:
	StoryCaption.say(get_tree(), again)


func _open_fight() -> void:
	bar.show_boss(boss_title, boss_subtitle, ignis.hp, ignis.max_hp)
	bar.notch(PackedFloat32Array([ignis.locks_at, ignis.stops_at]))
	watch(ignis)
	ignis.frozen = false


## What Ignis was busy with: a cargo loader, thrown the length of the deck.
func _throw_loader() -> void:
	var sheet := SpriteSheet.load_sheet(LOADER)
	if sheet == null:
		return
	var spr := AnimatedSprite2D.new()
	sheet.apply_to(spr)
	spr.position = ignis.position + Vector2(-20, -10)
	spr.play(&"ko")
	get_parent().add_child(spr)
	_props.append(spr)
	ignis.strike_pose(&"heavy")
	Sfx.play(&"van_impact")
	GameFeel.shake(6.0, 0.4)
	AttackFx.impact(get_parent(), ignis.position + Vector2(-26, -44), FLAME, 60.0)
	var t := create_tween().set_parallel()
	t.tween_property(spr, ^"position:x", arena_left - 260.0, 1.1)
	t.tween_property(spr, ^"rotation", -5.0, 1.1)
	t.tween_property(spr, ^"position:y", floor_y - 170.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.chain().tween_callback(spr.queue_free)


func _on_read(first: bool) -> void:
	bar.say("HE KNOWS THAT ONE")
	if first:
		StoryCaption.say(get_tree(), reads_you)


## 65%: fist against blade, both of them talking through their teeth.
func _on_locked() -> void:
	var take := _take
	_clear_shots()
	scene.hold(hero)
	hero._invulnerable = 2.0
	var side := 1 if ignis.global_position.x >= hero.global_position.x else -1
	ignis.global_position = Vector2(clampf(hero.global_position.x + side * 40.0, arena_left + 60.0, arena_right - 60.0), floor_y)
	ignis.facing = -side
	hero.facing = side
	ignis.strike_pose(&"lock")
	AttackFx.guard_impact(get_parent(), ignis.global_position + Vector2(-side * 20, -42), FLAME, 40.0)
	GameFeel.shake(3.0, 0.3)
	await scene.say(locked)
	if take != _take:
		return
	scene.release()
	AttackFx.impact(get_parent(), ignis.global_position + Vector2(-side * 20, -42), FLAME, 60.0)
	Sfx.play(&"overcharge")
	GameFeel.shake(5.0, 0.4)
	hero.velocity = Vector2(-side * 260.0, -160.0)
	ignis.velocity = Vector2(side * 240.0, -140.0)
	hero._invulnerable = 1.0
	phase = 2
	phase_changed.emit(2)
	to_chorus()
	_light_deck()
	ignis.angry = true
	ignis.frozen = false
	reach(1, ignis.locks_at)


## The fire under the deck comes through in three places, one after another.
func _light_deck() -> void:
	var span := arena_right - arena_left
	for i in 3:
		var jet := FireJet.new()
		jet.width = 96.0
		jet.height = 88.0
		jet.idle_time = 3.2
		jet.warn_time = 0.9
		jet.active_time = 1.1
		jet.phase_offset = i * 1.75
		jet.damage = 10
		jet.position = Vector2(arena_left + span * (0.2 + 0.3 * i) - 48.0, floor_y)
		get_parent().add_child(jet)
		fires.append(jet)


func _clear_shots() -> void:
	for node in get_parent().get_children():
		if node is Bolt:
			node.queue_free()
	for jet in fires:
		if is_instance_valid(jet):
			jet.queue_free()
	fires.clear()


## 30%: "Stop it, both of you!"
func _on_had_enough() -> void:
	phase = 3  # nothing after this can lose the fight
	_ending()


func _ending() -> void:
	var take := _take
	_clear_shots()
	bar.visible = false
	hero.velocity = Vector2.ZERO
	hero._invulnerable = 60.0
	scene.hold(hero)
	var side := 1 if ignis.global_position.x >= hero.global_position.x else -1
	var mid := clampf((hero.global_position.x + ignis.global_position.x) / 2.0, arena_left + 130.0, arena_right - 130.0)
	sakura = CrewCameo.drop_in(get_parent(), SAKURA, Vector2(mid, floor_y), side, PINK)
	while is_instance_valid(sakura) and not sakura.has_landed():
		await get_tree().physics_frame
	if take != _take:
		return
	# Her landing throws them both back.
	sakura.play(&"blossom_spiral")
	Sfx.play(&"sakura_wave")
	AttackFx.impact(get_parent(), Vector2(mid, floor_y - 40.0), PINK, 70.0)
	GameFeel.shake(5.0, 0.35)
	hero.facing = side
	hero.velocity = Vector2(-side * 240.0, -120.0)
	ignis.facing = -side
	ignis.velocity = Vector2(side * 260.0, -140.0)
	ignis.strike_pose(&"hurt")
	await scene.wait(0.5)
	if is_instance_valid(sakura):
		sakura.play(&"idle")
	await scene.say(stop_it)
	# The flames on his fists go out one after the other.
	if not scene.skipped:
		GameFeel.spark(get_parent(), ignis.global_position + Vector2(-side * 14, -40), Color(0.6, 0.6, 0.65), 16)
	if is_instance_valid(sakura):
		sakura.facing = side
	ignis.strike_pose(&"flustered")
	await scene.say(flustered)
	volt = CrewCameo.drop_in(get_parent(), VOLT, Vector2(clampf(mid - side * 170.0, arena_left + 40.0, arena_right - 40.0), floor_y), side, CYAN)
	await scene.wait(0.6)
	await scene.say(volt_says)
	# Backs away from her, straight over a crate.
	if not scene.skipped:
		ignis.strike_pose(&"knockdown")
		ignis.set_physics_process(false)
		Sfx.play(&"land_hard")
		GameFeel.shake(2.0, 0.2)
		var fall := create_tween()
		fall.tween_property(ignis, ^"global_position:x", clampf(ignis.global_position.x + side * 34.0, arena_left + 40.0, arena_right - 40.0), 0.4)
		await scene.wait(1.0)
		await _throw_slate()
	await scene.say(goodbye.slice(0, 1))
	# Says the last of it over his shoulder.
	if is_instance_valid(ignis) and not scene.skipped:
		_turn_to_go()
		ignis.strike_pose(&"leave")
	await scene.say(goodbye.slice(1))
	if is_instance_valid(ignis):
		_ignis_leaves()
	await scene.wait(0.8)
	await scene.say(after)
	_finish()


## The data-slate, underarm and without looking, end over end to Renji.
func _throw_slate() -> void:
	ignis.strike_pose(&"throw")
	await scene.wait(0.33)  # the row draws the slate until it has left his hand
	if scene.skipped or not is_instance_valid(ignis):
		return
	var slate := Polygon2D.new()
	slate.polygon = PackedVector2Array([Vector2(-7, -5), Vector2(7, -5), Vector2(7, 5), Vector2(-7, 5)])
	slate.color = Color(0.55, 0.68, 0.74)
	slate.z_index = 12
	slate.position = ignis.position + Vector2(ignis.facing * 40, -45)
	get_parent().add_child(slate)
	_props.append(slate)
	Sfx.play(&"swing_light")
	var to := hero.position + Vector2(0, -44)
	var top := minf(slate.position.y, to.y) - 60.0
	var across := create_tween().set_parallel()
	across.tween_property(slate, ^"position:x", to.x, 0.6)
	across.tween_property(slate, ^"rotation", TAU * 2.0, 0.6)
	var arc := create_tween().set_trans(Tween.TRANS_QUAD)
	arc.tween_property(slate, ^"position:y", top, 0.3).set_ease(Tween.EASE_OUT)
	arc.tween_property(slate, ^"position:y", to.y, 0.3).set_ease(Tween.EASE_IN)
	await scene.wait(0.62)
	if is_instance_valid(slate):
		slate.queue_free()
	Sfx.play(&"pickup")


func _turn_to_go() -> void:
	ignis.set_physics_process(false)
	ignis.facing = 1
	ignis.visual.scale.x = 1.0


## Up and over the warehouse roof, without looking back.
func _ignis_leaves() -> void:
	_turn_to_go()
	var who := ignis
	who.sprite.play(&"rise")
	Sfx.play(&"flame_dash")
	GameFeel.spark(get_parent(), who.global_position, FLAME, 24)
	var t := who.create_tween().set_parallel()
	t.tween_property(who, ^"position:x", who.position.x + 320.0, 0.9)
	t.tween_property(who, ^"position:y", who.position.y - 420.0, 0.9).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(who.queue_free)


func _finish() -> void:
	scene.release()
	_with_the_crew()
	hero._invulnerable = 1.0
	for c: Variant in [sakura, volt]:
		if is_instance_valid(c):
			_walk_off(c)
	if Party.mark(mark_id):
		var mission := MissionData.around(self)
		Party.gain_kill_xp(xp_reward, mission.hero_level if mission else 0)
		Party.add_credits(credit_reward)
		if drop_item != &"":
			Party.give(drop_item)
	Party.discover_lore(lore_id)
	bar.visible = false
	_open_arena()
	beaten.emit()


## Sakura and Volt go on ahead to the pier.
func _walk_off(who: CrewCameo) -> void:
	who.facing = 1
	who.play(&"run")
	SpriteSheet.keep_step(who.sprite, 260.0)
	var far := arena_right + 60.0
	var t := who.create_tween()
	t.tween_property(who, ^"position:x", far, maxf((far - who.position.x) / 260.0, 0.1))
	t.tween_callback(who.queue_free)


func _clear_fight() -> void:
	_with_the_crew()
	if is_inside_tree():
		_clear_shots()
	for node: Variant in [ignis, sakura, volt] + _props:
		if is_instance_valid(node):
			node.queue_free()
	_props.clear()
	ignis = null
	sakura = null
	volt = null
	StoryCaption.hush(get_tree())


## Skip the fight (tests, or a save where it's done).
func mark_beaten() -> void:
	reset_fight()
	phase = 3
