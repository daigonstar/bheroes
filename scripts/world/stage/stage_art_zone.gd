@tool
class_name StageArtZone
extends Node2D
## A stretch of the level that uses one art style. The 3D set builder dresses
## the blocks inside it with detailed set pieces, and the game adds that
## style's 2D foreground (scripts/world/street_2d.gd).
##   x of the node   where the zone starts
##   y of the node   the zone's floor height (foreground pieces sit around it)
##   width           how long the zone is (drag the side handles)
## Only drawn in the editor.

const STYLE_COLORS := {
	"street": Color(1.0, 0.55, 0.25), "yard": Color(0.95, 0.85, 0.3),
	"tunnel": Color(0.55, 0.75, 1.0), "rooftop": Color(0.8, 0.5, 1.0),
	"crane": Color(1.0, 0.75, 0.3), "slaughterhouse": Color(0.6, 0.95, 0.85),
}

@export_enum("street", "yard", "tunnel", "rooftop", "crane", "slaughterhouse", "bare") var style := "street":
	set(v):
		style = v
		queue_redraw()
@export var width := 1500.0:
	set(v):
		width = maxf(v, 8.0)
		queue_redraw()

## Lights shine on the road below the kerb. Turn off where you see the ground cut open there.
@export var wet_road := true

## Handles in the editor resize this. Only x is used; y is how tall the band
## is drawn.
var size: Vector2:
	get: return Vector2(width, 16)
	set(v): width = v.x


func _ready() -> void:
	visible = Engine.is_editor_hint()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var c: Color = STYLE_COLORS.get(style, Color.WHITE)
	draw_rect(Rect2(0, 0, width, 16), Color(c, 0.25))
	draw_rect(Rect2(0, 0, width, 16), c, false, 1.0)
	draw_line(Vector2(0, -320), Vector2(0, 200), Color(c, 0.6), 1.0)
	StageDraw.label(self, Vector2(6, 12), "art: " + style, c)
