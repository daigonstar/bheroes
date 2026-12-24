class_name HeroBeam
extends RefCounted
## A hero's beam (Volt's Plasma Beam and Overclock Railbeam): it crosses its
## whole range the moment it's fired, goes through every enemy on the way and
## stops at the first wall. The light is a RailBeam that hurts nobody; the hits go
## through the hero's own hit code, so weapons, doors and the meter all count.


static func fire(source: HeroController, move: AttackData, color: Color) -> void:
	var from := source.global_position + Vector2(move.projectile_offset.x * source.facing, move.projectile_offset.y)
	var beam := RailBeam.fire(source.get_parent(), from, Vector2(source.facing, 0), move.projectile_range, null, 0, color)
	beam.width = move.projectile_size.y / RailBeam.THICKNESS
	Sfx.play(&"plasma_beam")
	GameFeel.shake(move.shake * 0.5)
	# From the hero's own body on, so nobody is safe by standing too close.
	var start := source.global_position.x
	var end := from.x + beam.to.x
	source.projectile_hits(move, Rect2(minf(start, end), from.y - move.projectile_size.y / 2.0, absf(end - start), move.projectile_size.y), [], source.facing)
