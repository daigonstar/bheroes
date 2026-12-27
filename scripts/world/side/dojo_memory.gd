@tool
class_name DojoMemory
extends MemoryScene
## Renji in the old dojo, remembering: an ordinary evening's training, the two
## names on the beam, and the night of the Hollowing. It ends with the fire.
## How Renji and Ignis parted, and what became of Takeda, are other chapters'
## to tell (the design doc's Ignis chapter and Episodes 9 and 10): keep them out.

@export var training := PackedStringArray()
@export var names := PackedStringArray()
@export var night := PackedStringArray()
@export var taken := PackedStringArray()

const RENJI := "res://assets/npcs/renji_young/anims.json"
const IGNIS := "res://assets/heroes/ignis/anims.json"
const TAKEDA := "res://assets/npcs/takeda/anims.json"
const TROOPER := "res://assets/enemies/trooper/anims.json"


func _play_out() -> void:
	_level.rain.visible = false
	# One evening. Two students, one more time.
	var takeda := actor(TAKEDA, 150, &"stand", true)
	var renji := actor(RENJI, -96, &"idle")
	var ignis := actor(IGNIS, 6, &"idle", true)
	wash(Color(1.0, 0.72, 0.36, 0.14), 0.0)
	_dust()
	await fade(0.0, 1.2)
	_spar(renji, ignis)
	await say(training)
	await fade(1.0, 0.7)

	# The same night, later: the beam.
	renji.position.x = -30
	renji.play(&"idle")
	ignis.position.x = -88
	face(ignis, false)
	ignis.play(&"crossed")
	takeda.position.x = 64
	takeda.play(&"stand")
	var brand := _brand()
	wash(Color(1.0, 0.55, 0.25, 0.2), 0.0)
	await fade(0.0, 0.8)
	create_tween().tween_property(brand, ^"modulate:a", 1.0, 0.1 if _skip else 1.6)
	await say(names)
	await fade(1.0, 1.0)

	# The night of the Hollowing.
	_level.rain.visible = true
	brand.queue_free()
	for who: AnimatedSprite2D in [renji, ignis]:
		who.modulate = Color(0.82, 0.62, 0.6)
	renji.position.x = -118
	face(renji, false)
	renji.play(&"block")
	ignis.position.x = -170
	face(ignis, false)
	ignis.play(&"idle")
	takeda.position.x = 96
	face(takeda, true)
	takeda.play(&"kneel")
	takeda.modulate = Color(0.85, 0.74, 1.0)
	_level.hold_light(Color(0.62, 0.34, 0.36))
	wash(Color(1.0, 0.25, 0.05, 0.11), 0.0)
	var fire := _fire()
	var beam := _hollowing(takeda.position.x)
	Sfx.play(&"van_impact")
	GameFeel.shake(2.4, 0.8)
	await fade(0.0, 0.5)
	await say(night)
	var collectors: Array[AnimatedSprite2D] = []
	for x in [190.0, 236.0]:
		var c := actor(TROOPER, x + 150, &"walk", true)
		c.modulate = Color(0.1, 0.06, 0.12)
		collectors.append(c)
		SpriteSheet.keep_step(c, 190.0 / 1.8)
		create_tween().tween_property(c, ^"position:x", x - 40, 0.1 if _skip else 1.8)
	await wait(1.8)
	for c in collectors:
		c.speed_scale = 1.0
		c.play(&"idle")
	await say(taken)
	renji.play(&"hurt")
	ignis.play(&"hurt")
	GameFeel.shake(3.0, 0.9)
	Sfx.play(&"van_impact")
	create_tween().tween_property(beam, ^"modulate:a", 0.0, 0.3)
	wash(Color(1.0, 0.95, 0.9, 1.0), 0.25)
	await wait(0.45)
	_black.color.a = 1.0
	_tint.color.a = 0.0
	fire.queue_free()
	await wait(1.1)


## Renji and Ignis trading the same three moves until the scene moves on.
func _spar(renji: AnimatedSprite2D, ignis: AnimatedSprite2D) -> void:
	var turn := 0
	while playing and not _skip and is_instance_valid(renji) and renji.position.x < -90.0:
		await wait(0.9)
		if not is_instance_valid(renji) or renji.position.x > -90.0 or _skip:
			return
		if turn % 2 == 0:
			renji.play([&"light1", &"light2", &"heavy"][(turn / 2) % 3])
			ignis.play(&"block")
		else:
			ignis.play(&"light" if turn % 4 == 1 else &"heavy")
			renji.play(&"block")
		Sfx.play(&"enemy_block")
		GameFeel.spark(_stage, _stage.global_position + Vector2(-46, -42), Color(1.0, 0.7, 0.35), 7)
		await wait(0.55)
		if is_instance_valid(renji) and renji.position.x < -90.0:
			renji.play(&"idle")
			ignis.play(&"idle")
		turn += 1


## Two names burning into the beam.
func _brand() -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(64, -128)
	n.modulate.a = 0.0
	n.draw.connect(func() -> void:
		var ink := Color(1.0, 0.55, 0.2)
		n.draw_rect(Rect2(-34, -9, 68, 18), Color(0.2, 0.11, 0.07))
		n.draw_rect(Rect2(-34, -9, 68, 1), Color(0.5, 0.3, 0.18))
		var font := ThemeDB.fallback_font
		n.draw_string(font, Vector2(-30, 3), "RENJI", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)
		n.draw_string(font, Vector2(4, 3), "IGNIS", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink))
	_stage.add_child(n)
	return n


func _dust() -> void:
	_particles(Color(1.0, 0.9, 0.65, 0.5), 26, Vector2(300, 90), Vector2(0, -90), 8.0, 1.0)


func _fire() -> Node2D:
	var root := Node2D.new()
	_stage.add_child(root)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for x in [-300.0, -262.0, -226.0, -52.0, -14.0, 22.0, 168.0, 204.0, 240.0, 276.0, 306.0]:
		var flames := _particles(Color.WHITE, 70, Vector2(20, 2), Vector2(x, 2), 78.0, 2.0, root)
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.86, 0.4, 0.95))
		ramp.set_color(1, Color(0.7, 0.08, 0.05, 0.0))
		ramp.add_point(0.45, Color(1.0, 0.42, 0.1, 0.85))
		flames.color_ramp = ramp
		flames.lifetime = 0.9
		flames.spread = 12.0
		flames.material = add
	_particles(Color(1.0, 0.6, 0.2), 60, Vector2(320, 8), Vector2(0, 0), 70.0, 1.0, root)
	return root


func _particles(color: Color, amount: int, half: Vector2, at: Vector2, rise: float, dot: float, parent: Node = null) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 2.6
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = half
	p.direction = Vector2(0.2, -1)
	p.spread = 24.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = rise * 0.6
	p.initial_velocity_max = rise * 1.2
	p.scale_amount_min = dot
	p.scale_amount_max = dot * 1.7
	p.color = color
	p.position = at
	(parent if parent else _stage).add_child(p)
	return p


## The violet lines that took everyone's minds, coming down through the roof.
func _hollowing(x: float) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(x, -52)
	n.draw.connect(func() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for k in 4:
			var pts := PackedVector2Array()
			for i in 13:
				var u := i / 12.0
				var sway := sin(t * (3.0 + k) + u * 7.0 + k * 2.0) * 16.0 * u + (k - 1.5) * 46.0 * u * u
				pts.append(Vector2(sway, -u * 250.0))
			n.draw_polyline(pts, Color(0.62, 0.4, 1.0, 0.3), 5.0)
			n.draw_polyline(pts, Color(0.9, 0.82, 1.0, 0.9), 1.5)
		n.draw_circle(Vector2.ZERO, 11.0 + 2.0 * sin(t * 14.0), Color(0.7, 0.5, 1.0, 0.35)))
	_stage.add_child(n)
	var again := func() -> void: n.queue_redraw()
	get_tree().process_frame.connect(again)
	n.tree_exiting.connect(func() -> void: get_tree().process_frame.disconnect(again))
	return n
