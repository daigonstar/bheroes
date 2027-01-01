class_name HubLights
extends Street2D
## The 2D lights that match the hub's 3D lamps, without a street's foreground
## clutter (_build_foreground runs right after the lights are made).

## The 3D lamps are turned up to light whole walls; people need less than that.
const HERO_SHARE := 0.55


func _init() -> void:
	wet_road = false  # indoors, or a floor seen side on; a real street turns it on in its scene


func _build_foreground() -> void:
	for child in get_children():
		if child is PointLight2D:
			child.energy *= HERO_SHARE
