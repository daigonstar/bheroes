@tool
class_name FilmShot
extends Node
## One shot of a StoryFilm: a place, where the camera goes, who stands there and
## what is said. Everything is in the Inspector. Shots play from the top of the
## scene tree down; drag them to change the order.
##
## Numbers for places are metres in the 3D set: x to the right, y up, and z
## towards you (so most of a ward is at z below 0). In a ward of the game, a
## game position of (400, -80) is x 10, y 2.

## Big words in the corner, e.g. the ward's name. Empty: none.
@export var title := ""
## Small words under them.
@export var status := ""
## Who says what, like the Lines of a StoryScene: "NAME: words". No @ directions.
@export var lines := PackedStringArray()
## How long the shot lasts at least, in seconds, even if nothing is said.
@export var hold := 1.0

@export_group("Place")
## The 3D set, from assets/3d/.
@export_file("*.glb") var place := ""
## The set's texture folders, as on the ward's own Ps1Set.
@export_dir var own_textures := ""
@export var more_textures := PackedStringArray()
@export var light_energy_scale := 0.75
## Sky, fog and glow. (Copy the one from the ward's WorldEnvironment.)
@export var environment: Environment
@export var moon_color := Color(0.74, 0.82, 1.0)
@export var moon_energy := 0.42
## People standing there: "sheet animation x y z", and "left" to face left.
## The sheets are the folders in assets/heroes, assets/npcs and assets/enemies.
@export var people := PackedStringArray()
## Colour of the light on them.
@export var people_tint := Color(0.85, 0.8, 0.9)
## Something else that moves through the picture (a train), and its way.
@export_file("*.glb") var mover := ""
@export var mover_from := Vector3.ZERO
@export var mover_to := Vector3.ZERO

@export_group("Camera")
@export var from := Vector3(0, 3, 12)
@export var look_from := Vector3(0, 3, 0)
@export var to := Vector3(2, 3, 12)
@export var look_to := Vector3(2, 3, 0)
@export var field_of_view := 50.0
## How long the move takes. Then the camera stays where it is.
@export var seconds := 10.0

@export_group("Painted picture")
## A picture to show instead of the 3D set, 16:9. The camera leans in slowly.
@export var picture: Texture2D

@export_group("Look and sound")
## Starts with a burst of static, like a bad line, instead of a clean cut.
@export var static_cut := false
## Seen through an old street camera: thin lines over the picture.
@export var street_camera := false
@export var rain := false
## Fades in from black, in seconds.
@export var fade_in := 0.0
## Music from here on (assets/music/). Empty: whatever is playing goes on.
@export var music: StringName = &""
## No music from here on.
@export var silence := false
## A sound at the start (scripts/core/sfx.gd).
@export var sound: StringName = &""


## Where the camera is and what it looks at, `age` seconds in.
func camera_at(age: float) -> Array[Vector3]:
	var u := clampf(age / maxf(seconds, 0.01), 0.0, 1.0)
	u = u * (2.0 - u) * 0.35 + u * 0.65  # eases to a stop
	return [from.lerp(to, u), look_from.lerp(look_to, u)]


## The files this shot needs, so they can load during the shot before it.
func files() -> PackedStringArray:
	var out := PackedStringArray()
	for path in ([] if picture else [place, mover]):
		if path != "":
			out.append(path)
	return out
