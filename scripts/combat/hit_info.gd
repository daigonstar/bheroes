class_name HitInfo
extends RefCounted
## What one hit does to whoever it lands on.

var damage := 0
var knockback := Vector2.ZERO
var hitstun := 0.0
var launches := false
var hitstop := 0.0
var shake := 0.0
var facing := 1
var source: Node2D
## Breaks a Phase-Weave Aegis instead of glancing off it.
var breaks_aegis := false
## A grab or similar: goes through guard and parry.
var unblockable := false
## Super meter (Ember) this takes from a hero it lands on: the Glass Choir's pulses.
var ember_drain := 0.0
## The field move behind this hit, if it is one: what a HeroDoor or HeroSwitch asks for.
var field_move: StringName = &""
## Share of the damage that armour can't take away (0 to 1). Bosses use it, so
## good gear softens their hits but never turns them into a tickle. A blocked
## hit with bite also costs a little health: only a parry or a dodge is free.
var bite := 0.0


func copy() -> HitInfo:
	var hit := HitInfo.new()
	for p in ["damage", "knockback", "hitstun", "launches", "hitstop", "shake", "facing", "source",
			"breaks_aegis", "unblockable", "ember_drain", "bite", "field_move"]:
		hit.set(p, get(p))
	return hit
