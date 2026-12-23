class_name HubSpinner
extends Node3D
## Turns whatever model is under it, like the big fan in the bunker's wall.

@export var degrees_per_second := 24.0


func _process(delta: float) -> void:
	rotate_z(deg_to_rad(degrees_per_second) * delta)
