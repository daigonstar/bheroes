class_name Hurtbox
extends Area2D
## The part of a character that can be hit. Passes hits on to its parent,
## which must have take_hit(hit: HitInfo) -> bool.

func receive(hit: HitInfo) -> bool:
	var target := get_parent()
	if target and target.has_method("take_hit"):
		return target.take_hit(hit)
	return false
