class_name HubDoor
extends Node3D
## A 3D door that slides back into the wall when the hero comes near and shuts
## behind them. It never blocks the way. Put the door's model under this node.

## How far it slides (metres, away from the camera).
@export var slide := 1.6
## How close the hero has to be (metres).
@export var reach := 2.4

var open := 0.0

@onready var _closed := position


## The hub calls this every frame with the hero's position in metres.
func update(hero_at: Vector2, delta: float) -> void:
	var near := absf(hero_at.x - _closed.x) < reach and absf(hero_at.y - _closed.y) < 2.0
	open = move_toward(open, 1.0 if near else 0.0, delta * 3.2)
	position = _closed - Vector3(0, 0, slide * smoothstep(0.0, 1.0, open))
