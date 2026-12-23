class_name WardData
extends Resource
## One ward on the city map. Files live in data/wards/ and show up by
## themselves. The map's 3D model (tools/blender/build_city_map.py) puts each
## ward's buildings at the same spot, so rebuild it if you change At or Layer.

enum Layer { UNDERCITY, STREET, SPIRES }

const LAYER_NAMES := ["Undercity", "Street", "Spires"]
## How high each layer's ground sits in the model.
const LAYER_HEIGHTS := [-1.1, 0.0, 1.1]

@export var id: StringName = &""
@export var title := ""
@export var layer := Layer.STREET
## Where it is on the map: x to the right, y towards the back.
@export var at := Vector2.ZERO
## Wards you can walk to from here. One direction is enough.
@export var links: Array[StringName] = []
## The mission played here: the id of a file in data/missions/. Until that file
## exists the ward shows as "No signal".
@export var mission: StringName = &""


## The middle of the ward in the map model.
func spot() -> Vector3:
	return Vector3(at.x, LAYER_HEIGHTS[layer], -at.y)
