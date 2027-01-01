@tool
class_name FireJet
extends ArcHazard
## A burst pipe that throws flame straight up, stops, and throws it again.
## It flickers low just before it goes off, so there's time to step back. Same
## settings as an ArcHazard: put it on the floor, set its width and height, and
## give neighbours different phase offsets. Guarding doesn't stop fire.

const FLAME := Color(1.0, 0.58, 0.24)


func _shock_overlapping() -> void:
	var rect := Rect2(global_position + Vector2(4, -height * 0.85), Vector2(width - 8.0, height * 0.85))
	for box in Combat.query(get_world_2d(), rect, Combat.LAYER_HERO_HURTBOX):
		var target := box.get_parent() as Node2D
		if target == null or _cooldowns.has(target):
			continue
		var hit := HitInfo.new()
		hit.damage = damage
		var push := -1.0 if target.global_position.x < global_position.x + width * 0.5 else 1.0
		hit.knockback = Vector2(push * 110.0, -150.0)
		hit.hitstun = 0.3
		hit.shake = 1.6
		hit.unblockable = true
		hit.source = self
		if box.receive(hit):
			_cooldowns[target] = 0.6
			AttackFx.impact(get_parent(), target.global_position + Vector2(0, -20), FLAME, 14.0)


func _build_model(m: StageModel) -> void:
	_model = m
	m.block(Rect2(0, -5, width, 5), -0.1, 0.32, "metal", Color(0.4, 0.3, 0.3))
	m.block(Rect2(-4, -7, 5, 7), -0.14, 0.36, "metal", Color(0.5, 0.38, 0.34))
	m.block(Rect2(width - 1, -7, 5, 7), -0.14, 0.36, "metal", Color(0.5, 0.38, 0.34))


func _draw() -> void:
	# The split pipe it comes out of.
	if _model == null:
		draw_rect(Rect2(0, -5, width, 5), Color(0.13, 0.1, 0.12))
		draw_rect(Rect2(0, -5, width, 1), Color(0.45, 0.32, 0.28))
	for x in range(6, int(width) - 6, 12):
		draw_rect(Rect2(x, -6, 5, 2), Color(1.0, 0.45, 0.15, 0.9 if is_warning() or is_active() else 0.4))
	if Engine.is_editor_hint():
		draw_rect(Rect2(0, -height, width, height), Color(FLAME, 0.18))
		draw_rect(Rect2(0, -height, width, height), Color(FLAME, 0.8), false, 1.0)
		StageDraw.label(self, Vector2(2, -height - 4), "%s (fire %d dmg)" % [name, damage], FLAME)
		return
	if is_warning():
		DockFire.draw_flames(self, Rect2(0, -14, width, 12), _clock, 0.85)
	elif is_active():
		var t := phase_time() - idle_time - warn_time
		var grow := minf(1.0, minf(t * 8.0, (active_time - t) * 6.0))
		DockFire.draw_flames(self, Rect2(0, -height * grow - 2.0, width, height * grow), _clock, 1.0)
