@tool
class_name BossOmen
extends Node2D
## A sign that something big is ahead: put a few along the way to a boss, each a
## little louder than the last, and the fight has a build-up. It happens once,
## when the hero walks past, and not at all once the boss is beaten.
##
##   RUMBLE       the ground shakes and dust comes down
##   HEADLIGHTS   the rumble, a horn, and lights sweeping past
##   WATCHER      the boss itself, standing where the node is, gone when you come
##                close. Needs Watcher Sheet
##   LANCE        a red line, then a shot into the ground ahead of the hero
##   BELL         a toll, and a violet ring going through everything
##   FIRE         something burns ahead
##   PULSE        violet light running along the ceiling, towards the boss
##   STILL        one tick, and an emerald ring closing in: the Scar holds its breath
##   HUSH         the music dies away. Put it just before the arena
##
## Each ward's signs are in their own scene: scenes/bosses/omens_<ward>.tscn.

enum Kind { RUMBLE, HEADLIGHTS, WATCHER, LANCE, BELL, FIRE, PULSE, HUSH, STILL }

const VIOLET := Color(0.72, 0.42, 1.0)
const WARM := Color(1.0, 0.93, 0.75)
const FLAME := Color(1.0, 0.5, 0.2)
const RED := Color(1.0, 0.35, 0.3)
const SHOWS := {
	Kind.RUMBLE: 1.6, Kind.HEADLIGHTS: 2.6, Kind.WATCHER: 0.7, Kind.LANCE: 1.4,
	Kind.BELL: 2.4, Kind.FIRE: 1.8, Kind.PULSE: 1.8, Kind.HUSH: 0.1, Kind.STILL: 2.2,
}

@export var kind := Kind.RUMBLE:
	set(v):
		kind = v
		queue_redraw()
## How strong it is. Let it grow along the way.
@export_range(0.2, 2.0, 0.1) var strength := 1.0
## Only when the hero is within this many pixels above or below.
@export var y_range := 240.0
@export_group("Watcher")
@export_file("*.json") var watcher_sheet := ""
@export var watcher_anim: StringName = &"idle"
## It leaves when the hero is this close.
@export var leaves_at := 260.0

var done := false
var _age := -1.0
var _at := Vector2.ZERO
var _sprite: AnimatedSprite2D
var _spark_clock := 0.0


func _ready() -> void:
	z_index = -1
	if Engine.is_editor_hint():
		return
	if StoryBeat.mission_over(self):
		done = true
	elif kind == Kind.WATCHER:
		_stand_watch()


func _stand_watch() -> void:
	var sheet := SpriteSheet.load_sheet(watcher_sheet) if watcher_sheet != "" else null
	if sheet == null:
		return
	_sprite = AnimatedSprite2D.new()
	sheet.apply_to(_sprite)
	_sprite.scale.x = -1.0
	_sprite.modulate = Color(0.16, 0.13, 0.22)  # a dark shape against the light
	_sprite.play(watcher_anim)
	add_child(_sprite)


func _boss_beaten() -> bool:
	for boss in get_tree().get_nodes_in_group(&"boss"):
		if boss is StageBoss and boss.phase != 0:
			return true
	return false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _age >= 0.0:
		_run(delta)
		return
	if done:
		return
	if _sprite and _boss_beaten():  # back in a finished ward: nobody keeps watch
		done = true
		_sprite.queue_free()
		_sprite = null
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as HeroController
	if hero == null or absf(hero.global_position.y - global_position.y) > y_range:
		return
	var reach := leaves_at if kind == Kind.WATCHER else 0.0
	if hero.global_position.x >= global_position.x - reach and hero.global_position.x < global_position.x + 600.0:
		happen(hero)


## Show it now.
func happen(hero: HeroController) -> void:
	done = true
	if _boss_beaten():
		if _sprite:
			_sprite.queue_free()
		return
	_age = 0.0
	_at = hero.global_position
	match kind:
		Kind.RUMBLE:
			Sfx.play(&"van_rev", -10.0 + 5.0 * strength, 0.6)
			GameFeel.shake(1.6 * strength, 1.2)
		Kind.HEADLIGHTS:
			Sfx.play(&"horn", -8.0 + 5.0 * strength)
			GameFeel.shake(2.0 * strength, 1.8)
		Kind.WATCHER:
			Sfx.play(&"jump", -6.0, 0.8)
		Kind.LANCE:
			var foot := _at + Vector2(130.0, 0.0)
			var way := Vector2(-0.45, 1.0).normalized()
			StrikeLine.warn(hero.get_parent(), foot - way * 330.0, way, 330.0, {"wait": 0.9, "damage": 0, "color": RED})
		Kind.BELL:
			Sfx.play(&"bell_toll", -10.0 + 7.0 * strength)
		Kind.FIRE:
			Sfx.play(&"flame_dash", -4.0 + 3.0 * strength, 0.7)
			GameFeel.shake(1.8 * strength, 0.5)
		Kind.PULSE:
			Sfx.play(&"overcharge", -12.0 + 5.0 * strength, 0.8)
		Kind.STILL:
			Sfx.play(&"small_bell", -4.0 + 4.0 * strength, 0.6)
		Kind.HUSH:
			Music.stop(2.5)


func _run(delta: float) -> void:
	_age += delta
	_spark_clock -= delta
	if _spark_clock <= 0.0:
		_spark_clock = 0.12
		var world := get_parent()
		match kind:
			Kind.RUMBLE, Kind.HEADLIGHTS:
				_puff(world, _at + Vector2(randf_range(-260, 300), -190), Color(0.6, 0.56, 0.6, 0.7))
			Kind.FIRE:
				_puff(world, _at + Vector2(randf_range(190, 270), randf_range(-120, -10)), FLAME)
	if _sprite:
		_sprite.position.y -= 420.0 * delta  # up and away
		_sprite.modulate.a = maxf(1.0 - _age / 0.6, 0.0)
	if _age >= SHOWS[kind]:
		_age = -1.0
		if _sprite:
			_sprite.queue_free()
			_sprite = null
	queue_redraw()


func _puff(world: Node, at: Vector2, color: Color) -> void:
	GameFeel.spark(world, at - (world as Node2D).global_position if world is Node2D else at, color, 5)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2(0, -120), Vector2(0, 8), RED, 2.0)
		StageDraw.label(self, Vector2(4, -110), "%s (sign of the boss: %s)" % [name, Kind.keys()[kind].to_lower()], RED)
		return
	if _age < 0.0:
		return
	var t := clampf(_age / float(SHOWS[kind]), 0.0, 1.0)
	var fade := sin(t * PI) * strength
	var at := _at - global_position
	match kind:
		Kind.HEADLIGHTS:
			# Two soft beams crossing the picture from right to left.
			var x := lerpf(520.0, -620.0, t)
			for gap: float in [0.0, 46.0]:
				var lamp := at + Vector2(x + gap, -64)
				for k in 4:
					var spread := 26.0 + k * 20.0
					draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2(-260, -spread), lamp + Vector2(-260, spread)]), Color(WARM, 0.085 * fade))
				draw_circle(lamp, 9.0, Color(WARM, 0.35 * fade))
				draw_circle(lamp, 4.0, Color(1, 1, 1, 0.8 * minf(fade, 1.0)))
		Kind.BELL:
			var from := at + Vector2(420, -90)
			for k in 3:
				draw_arc(from, maxf(t * 900.0 - k * 34.0, 1.0), 0.0, TAU, 72, Color(VIOLET, (0.5 - k * 0.13) * (1.0 - t) * strength), 5.0 - k)
		Kind.STILL:
			var mid := at + Vector2(0, -60)
			draw_arc(mid, 520.0 * (1.0 - t) + 20.0, 0.0, TAU, 72, Color(StasisPocket.EMERALD, 0.7 * fade), 2.0)
			for k in 12:
				var way := Vector2.from_angle(TAU * k / 12.0)
				draw_line(mid + way * (500.0 * (1.0 - t) + 26.0), mid + way * (500.0 * (1.0 - t) + 44.0), Color(StasisPocket.PALE, 0.6 * fade), 2.0)
		Kind.FIRE:
			var foot := at + Vector2(230, 0)
			for k in 7:
				var sway := sin(_age * 11.0 + k * 1.7) * 7.0
				var h := (46.0 + 74.0 * fade) * (1.0 - absf(k - 3.0) * 0.2)
				var fx := foot.x + (k - 3) * 9.0
				draw_colored_polygon(PackedVector2Array([Vector2(fx - 9, foot.y), Vector2(fx + 9, foot.y), Vector2(fx + sway, foot.y - h)]),
					Color(FLAME.lightened(0.12 * (3.0 - absf(k - 3.0))), 0.55 * fade))
		Kind.PULSE:
			var y := at.y - 176.0
			var head := at.x + lerpf(-380.0, 520.0, t)
			draw_line(Vector2(at.x - 380.0, y), Vector2(at.x + 420.0, y), Color(VIOLET, 0.18 * fade), 2.0)
			for k in 6:
				draw_line(Vector2(head - k * 26.0, y), Vector2(head - (k + 1) * 26.0, y), Color(VIOLET.lightened(0.3), 0.9 - k * 0.15), 5.0 - k * 0.6)
			draw_circle(Vector2(head, y), 6.0, Color(1, 0.95, 1, 0.9))
