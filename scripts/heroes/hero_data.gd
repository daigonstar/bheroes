class_name HeroData
extends Resource
## Everything that makes one hero play differently. The hero scene is shared;
## switching heroes swaps this resource. Add a hero by making a new .tres in
## data/heroes/ and registering it in Party.ROSTER_PATHS.

@export var id: StringName = &"renji"
@export var display_name := "Renji"
@export var accent := Color(1.0, 0.52, 0.15)
## anims.json for the sprite sheet (see SpriteSheet for the layout).
@export_file("*.json") var sprite_sheet := "res://assets/heroes/renji/anims.json"
@export var portrait: Texture2D
## Hue (0-1) of the blade and slash glow on this hero's sheet. Weapon tints
## recolour pixels near it. Renji's blade glows orange.
@export_range(0.0, 1.0) var blade_key_hue := 0.05
@export_range(0.0, 0.5) var blade_key_width := 0.09

@export_group("Stats")
@export var max_hp := 100
@export var run_speed := 150.0
@export var ground_accel := 1400.0
@export var ground_decel := 1800.0
@export var air_accel := 900.0
@export var jump_velocity := 380.0
@export var gravity := 1000.0
## Extra gravity while falling, for a snappier arc.
@export var fall_gravity_scale := 1.5
@export var max_fall_speed := 520.0
@export var body_size := Vector2(16, 46)
@export_group("Growth per level")
@export var hp_growth := 6.0
@export var attack_growth := 0.5
@export var defense_growth := 0.34

@export_group("Moves")
@export var moves: Array[AttackData] = []
## Attack ids for the first press of each button.
@export var ground_light: StringName = &"light"
@export var ground_heavy: StringName = &"heavy"
@export var air_light: StringName = &"air"
@export var air_heavy: StringName = &"air"


func get_move(move_id: StringName) -> AttackData:
	for m in moves:
		if m.id == move_id:
			return m
	return null
