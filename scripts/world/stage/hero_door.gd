@tool
class_name HeroDoor
extends BuildingDoor
## A door only one hero can open (docs/dev/hero-secrets.md). It works like any
## BuildingDoor once it's open, and it stays open for everyone. The Seal is
## what's in the way:
##   lasers, grate  a hero who can slip through presses Up, and opens it from inside
##   welded         a beam has to burn it: hit it with a move whose Field Move fits
##   shutter        a HeroSwitch somewhere in sight rolls it up
## Which move that is comes from the file with the same Gate Id in data/gates/.

@export var gate_id: StringName = &""
@export_enum("lasers", "grate", "welded", "shutter") var seal := "lasers":
	set(v):
		seal = v
		queue_redraw()
## Said when someone who can't open it presses Up. One "NAME: words" each.
@export var look := PackedStringArray()
@export_group("Picture")
## The door behind the seal, stretched to the height of the doorway.
@export var door_picture: Texture2D
## A tiling picture for the small housing the door stands in. Empty: only a frame.
@export var housing: Texture2D
@export var housing_size := Vector2(112, 112)

## The doorway, in pixels. Any hero fits through it.
const WAY := Vector2(48, 78)

var _picture: Node2D
## The lamp and the lasers, which the night doesn't dim.
var _glow: Node2D
var _hurtbox: Hurtbox
var _model: StageModel
var _bars: Array[Node3D] = []
## 0 shut, 1 open: the seal goes away over half a second.
var _gone := 0.0


func _ready() -> void:
	locked_until = HeroGateData.open_mark(gate_id)
	super()
	add_to_group(&"map_locked")
	_picture = Node2D.new()
	_picture.z_as_relative = false
	_picture.z_index = -1  # behind the heroes, in front of the 3D set
	_picture.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_picture.draw.connect(_draw_picture)
	add_child(_picture)
	_glow = Node2D.new()
	var bright := CanvasItemMaterial.new()
	bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_glow.material = bright
	_glow.draw.connect(_draw_glow)
	_picture.add_child(_glow)
	if Engine.is_editor_hint():
		return
	if HeroGateData.find(gate_id) == null:
		push_warning("%s: no data/gates file has the id '%s'." % [name, gate_id])
	_gone = 0.0 if locked() else 1.0
	StageModel.on(self, _build)
	if seal == "welded" and locked():
		_hurtbox = Hurtbox.new()
		_hurtbox.collision_layer = Combat.LAYER_ENEMY_HURTBOX
		_hurtbox.collision_mask = 0
		_hurtbox.monitoring = false
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = WAY
		shape.shape = rect
		shape.position = Vector2(0, -WAY.y / 2.0)
		_hurtbox.add_child(shape)
		add_child(_hurtbox)
	Party.marked.connect(func(id: StringName) -> void:
		if id == locked_until:
			_on_opened())


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	if not locked() and _gone < 1.0:
		_gone = minf(_gone + delta * 2.0, 1.0)
		_move_seal()
	var here := get_viewport().get_camera_2d()
	if here and absf(here.get_screen_center_position().x - global_position.x) < 500.0:
		_picture.queue_redraw()
		_glow.queue_redraw()


## The housing, the frame, the door and what seals it, as solid things.
func _build(m: StageModel) -> void:
	_model = m
	var steel := Color(0.5, 0.48, 0.6)
	var w := WAY.x / 2.0
	if housing:
		var hw := housing_size.x / 2.0
		var hh := housing_size.y
		var wall := Color(0.34, 0.33, 0.38)
		m.block(Rect2(-hw, -hh, hw - w, hh), 0.1, 1.3, housing, wall)
		m.block(Rect2(w, -hh, hw - w, hh), 0.1, 1.3, housing, wall)
		m.block(Rect2(-w, -hh, w * 2, hh - WAY.y), 0.1, 1.3, housing, wall)
		m.block(Rect2(-hw - 4, -hh - 5, hw * 2 + 8, 6), 0.0, 1.4, "metal", steel)
	for x: float in [-w - 6, w]:
		m.block(Rect2(x, -WAY.y - 6, 6, WAY.y + 6), 0.02, 0.4, "metal", steel)
	m.block(Rect2(-w, -WAY.y - 6, w * 2, 6), 0.02, 0.4, "metal", steel.lightened(0.15))
	if door_picture:
		var from := door_picture.get_size()
		var wide := minf(from.x * WAY.y / from.y, WAY.x)
		m.block(Rect2(-wide / 2.0, -WAY.y, wide, WAY.y), 0.3, 0.4, door_picture, Color(0.17, 0.17, 0.19), true)
	match seal:
		"grate":
			for i in 7:
				_bars.append(m.turned(Vector2(-w + 3.5 + i * 6.8, 0), [[-WAY.y, 1.4], [0, 1.4]], 0.16, "metal", Color(0.75, 0.72, 0.88), 6))
			for y in [18.0, 46.0]:
				_bars.append(m.block(Rect2(-w, -WAY.y + y, WAY.x, 3), 0.12, 0.2, "metal", Color(0.8, 0.77, 0.92)))
		"welded":
			for y in [12.0, 36.0, 60.0]:
				_bars.append(m.block(Rect2(-w - 4, -WAY.y + y, WAY.x + 8, 9), -0.04, 0.06, "metal", Color(0.7, 0.56, 0.54)))
		"shutter":
			for i in 13:
				_bars.append(m.block(Rect2(-w, -WAY.y + i * 6, WAY.x, 5.4), 0.12, 0.2, "metal", Color(0.55, 0.51, 0.66)))
	_move_seal()


func _move_seal() -> void:
	for bar in _bars:
		bar.visible = _gone < 1.0
		if seal != "welded":  # up into the frame
			bar.position.y = _gone * WAY.y / StageModel.PX
			bar.visible = bar.visible and _gone < 0.5 or _gone == 0.0


func needs() -> StringName:
	var gate := HeroGateData.find(gate_id)
	return gate.needs if gate else &""


## For the ward map: the lock on it goes away once this is true.
func map_open() -> bool:
	return not locked()


func travel(hero: HeroController) -> bool:
	if locked():
		if seal in ["lasers", "grate"] and hero and hero.hero.field_moves.has(needs()):
			open()
		else:
			Sfx.play_at(&"ui_back", global_position)
			StoryCaption.hush(get_tree())
			StoryCaption.say(get_tree(), StoryCaption.for_crew(look))
			return false
	return super(hero)


func open() -> void:
	Party.mark(locked_until)


## Only the right beam burns a weld. Everything else glances off.
func take_hit(hit: HitInfo) -> bool:
	if not locked() or hit == null:
		return false
	var at := global_position - Vector2(0, WAY.y / 2.0)
	if hit.field_move != needs():
		Sfx.play_at(&"enemy_block", at)
		AttackFx.guard_impact(get_parent(), at, Color(1.0, 0.7, 0.4), 12.0)
		return false
	open()
	return true


func _on_opened() -> void:
	if _hurtbox:
		_hurtbox.queue_free()
		_hurtbox = null
	var at := global_position - Vector2(0, WAY.y / 2.0)
	Sfx.play_at(&"aegis_break", at)
	GameFeel.spark(get_parent(), at, _seal_color(), 24)
	AttackFx.flash_light(get_parent(), at, _seal_color(), 1.6, 90.0, 0.3)
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	super(body)
	if body is HeroController and gate_id != &"":
		Party.mark(HeroGateData.seen_mark(gate_id))


func _seal_color() -> Color:
	return {"lasers": Color(1.0, 0.24, 0.26), "grate": Color(0.72, 0.6, 1.0),
		"welded": Color(1.0, 0.6, 0.25), "shutter": Color(1.0, 0.49, 0.71)}[seal]


func _draw_picture() -> void:
	if _model:
		return
	var on := _picture
	var dark := Color(0.07, 0.06, 0.1)
	var steel := Color(0.3, 0.29, 0.36)
	var way := Rect2(Vector2(-WAY.x / 2.0, -WAY.y), WAY)
	if housing:
		var r := Rect2(Vector2(-housing_size.x / 2.0, -housing_size.y), housing_size)
		on.draw_texture_rect_region(housing, r, Rect2(Vector2.ZERO, housing_size), Color(0.62, 0.6, 0.68))
		on.draw_rect(Rect2(r.position - Vector2(4, 4), Vector2(r.size.x + 8, 6)), steel)
		on.draw_rect(Rect2(r.position - Vector2(4, 4), Vector2(r.size.x + 8, 1)), steel.lightened(0.35))
		on.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(0, 0, 0, 0.35))
		on.draw_rect(Rect2(r.end.x - 3, r.position.y, 3, r.size.y), Color(0, 0, 0, 0.35))
	on.draw_rect(way.grow_individual(6, 6, 6, 0), dark)
	on.draw_rect(way.grow_individual(5, 5, 5, 0), steel)
	on.draw_rect(way.grow_individual(5, 5, 5, -WAY.y - 3), steel.lightened(0.3))
	on.draw_rect(way.grow_individual(1, 1, 1, 0), dark)
	if door_picture:
		# As tall as the doorway, trimmed at the sides if it's too wide.
		var from := door_picture.get_size()
		var take := Vector2(minf(from.x, WAY.x * from.y / WAY.y), from.y)
		var wide := take.x * WAY.y / from.y
		on.draw_texture_rect_region(door_picture, Rect2(-wide / 2.0, -WAY.y, wide, WAY.y),
			Rect2(Vector2((from.x - take.x) / 2.0, 0), take), Color(0.7, 0.68, 0.76))
	_draw_seal(on, way)


func _draw_glow() -> void:
	var on := _glow
	var dark := Color(0.07, 0.06, 0.1)
	if seal == "lasers":
		_draw_lasers(on, Rect2(Vector2(-WAY.x / 2.0, -WAY.y), WAY))
	# The lamp over the door: the seal's colour while shut, brighter if someone
	# in the crew could open it now, green once it's open.
	var lamp := _seal_color()
	if Engine.is_editor_hint() or locked():
		var able := not Engine.is_editor_hint() and HeroGateData.opener_here(needs()) != null
		lamp = lamp.lightened(0.25 + 0.25 * sin(_t * 5.0)) if able else lamp.darkened(0.25)
	else:
		lamp = Color(0.45, 1.0, 0.6)
	on.draw_rect(Rect2(-9, -WAY.y - 13, 18, 5), dark)
	on.draw_rect(Rect2(-8, -WAY.y - 12, 16, 3), lamp)
	on.draw_circle(Vector2(0, -WAY.y - 10), 14.0, Color(lamp, 0.12))


func _draw_seal(on: Node2D, way: Rect2) -> void:
	var left := 1.0 - _gone
	var c := _seal_color()
	match seal:
		"grate":
			# Slides up into the frame when it opens.
			var bottom := way.position.y + way.size.y * left
			for i in 7:
				var x := way.position.x + 3.0 + i * 7.0
				on.draw_rect(Rect2(x - 1, way.position.y, 4, maxf(bottom - way.position.y, 4.0)), Color(0.1, 0.09, 0.14))
				on.draw_rect(Rect2(x, way.position.y, 2, maxf(bottom - way.position.y, 4.0)), Color(0.46, 0.44, 0.54))
			for y in [18.0, 46.0]:
				if way.position.y + y < bottom - 4.0:
					on.draw_rect(Rect2(way.position.x, way.position.y + y, way.size.x, 4), Color(0.1, 0.09, 0.14))
					on.draw_rect(Rect2(way.position.x, way.position.y + y, way.size.x, 2), Color(0.52, 0.5, 0.6))
			if left == 1.0:  # a draught comes through it
				for i in 3:
					var t := fposmod(_t * 0.35 + i / 3.0, 1.0)
					on.draw_circle(Vector2(sin(i * 2.4) * 14.0 + t * 8.0, -6.0 - t * 44.0), 3.0 + t * 5.0, Color(0.7, 0.66, 0.85, 0.14 * (1.0 - t)))
		"welded":
			if left > 0.0:
				for y in [12.0, 36.0, 60.0]:
					var r := Rect2(way.position.x - 4, way.position.y + y, way.size.x + 8, 9)
					on.draw_rect(r, Color(0.12, 0.1, 0.13, left))
					on.draw_rect(r.grow(-1), Color(0.44, 0.36, 0.36, left))
					on.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color(0.66, 0.56, 0.54, left))
					for x in [r.position.x + 3.0, r.end.x - 5.0]:
						on.draw_rect(Rect2(x, r.position.y + 3, 2, 3), Color(0.14, 0.12, 0.15, left))
				var bead := Color(0.62, 0.42, 0.34).lerp(Color(1.0, 0.85, 0.5), minf(_gone * 3.0, 1.0))
				for i in 13:
					for x in [way.position.x - 1.0, way.end.x - 2.0]:
						on.draw_rect(Rect2(x, way.position.y + 2 + i * 6, 3, 4), Color(bead, left))
			else:
				for y in [12.0, 36.0, 60.0]:  # what's left of the bars
					on.draw_rect(Rect2(way.position.x - 4, way.position.y + y, 7, 9), Color(0.34, 0.26, 0.26))
					on.draw_rect(Rect2(way.end.x - 3, way.position.y + y, 7, 9), Color(0.34, 0.26, 0.26))
		"shutter":
			var h := maxf(way.size.y * left, 7.0)
			on.draw_rect(Rect2(way.position, Vector2(way.size.x, h)), Color(0.33, 0.31, 0.4))
			var y := h - 5.0
			while y > 0.0:
				on.draw_rect(Rect2(way.position.x, way.position.y + y, way.size.x, 1), Color(0.5, 0.47, 0.58))
				on.draw_rect(Rect2(way.position.x, way.position.y + y + 1, way.size.x, 1), Color(0.18, 0.16, 0.24))
				y -= 6.0
			on.draw_rect(Rect2(way.position.x, way.position.y + h - 3, way.size.x, 3), c.darkened(0.35))


func _draw_lasers(on: Node2D, way: Rect2) -> void:
	var left := 1.0 - _gone
	var c := _seal_color()
	for i in 7:
		var y := way.position.y + 8.0 + i * 10.5
		for x: float in [way.position.x - 2.0, way.end.x - 2.0]:
			on.draw_rect(Rect2(x, y - 2, 4, 4), Color(0.4, 0.14, 0.18))
		if left > 0.0 and (_gone == 0.0 or int(_t * 30.0 + i) % 2 == 0):
			var a := left * (0.85 + 0.15 * sin(_t * 40.0 + i))
			on.draw_line(Vector2(way.position.x, y), Vector2(way.end.x, y), Color(c, 0.3 * a), 5.0)
			on.draw_line(Vector2(way.position.x, y), Vector2(way.end.x, y), Color(c, a), 2.0)
			on.draw_line(Vector2(way.position.x, y), Vector2(way.end.x, y), Color(1, 0.9, 0.85, a), 1.0)
