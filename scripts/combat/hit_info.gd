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
