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
## How bright a pixel has to be to count as blade. Raise it when the clothes have
## the blade's hue but are darker (Kuro's scarf).
@export_range(0.0, 1.0) var blade_key_bright := 0.5
## What they can do to the world, in a few words. Shown when picking who goes.
@export var field_note := ""

@export_group("Stats")
@export var max_hp := 100
## Chance (0 to 1) that a hit is a critical one. Supers never are.
@export_range(0.0, 1.0, 0.01) var crit_chance := 0.1
@export var run_speed := 150.0
@export var ground_accel := 1400.0
@export var ground_decel := 1800.0
@export var air_accel := 1170.0
@export var jump_velocity := 435.0
@export var gravity := 1300.0
## Extra gravity while falling, for a snappier arc.
@export var fall_gravity_scale := 1.7
## Keep this at 600 or less: any faster and a hero can drop past a ledge between
## two frames without grabbing it.
@export var max_fall_speed := 600.0
## How much faster than running a hero moves through the air. It makes up for the
## short, sharp jump, so jumps still reach as far as the levels need.
@export var air_speed := 1.2
@export var body_size := Vector2(16, 46)
## How tall the hero is to an attack while crouching. 35 is under a trooper's
## rifle shots, but not under a shot aimed at them.
@export var crouch_height := 35.0
## The crouch, borrowed from other animations on the sheet: "animation:frame",
## on the way down, ending on the pose to hold. A sheet with its own "crouch"
## animation uses that instead.
@export var crouch_frames: PackedStringArray = []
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
## Up + heavy on the ground.
@export var up_heavy: StringName = &""
## Hit after a successful parry (press light during the counter window).
@export var counter_move: StringName = &""
## Super, spent from a full ember meter.
@export var super_move: StringName = &""

@export_group("Abilities")
## Dash attack (the dash button). Empty: the hero has no dash.
@export var dash_move: StringName = &""
@export var dash_speed := 360.0
@export var dash_time := 0.22
## Light pressed during the dash, or just after it, does this move instead
## (Kuro's Ambush). It turns to the nearest enemy first.
@export var dash_follow: StringName = &""
## The dash is a puff of smoke: see-through, and it hurts nobody by itself.
@export var dash_smoke := false
## Extra mid-air jumps after leaving the ground (Sakura's Petal Jump = 1).
@export var air_jumps := 0
@export var air_jump_velocity := 418.0
@export var air_jump_anim: StringName = &"petal_jump"
## Seconds the hero can hover per jump: press jump again in the air and hold it (Volt).
@export var hover_time := 0.0
## How fast they sink meanwhile.
@export var hover_sink := 14.0
## The moves that open ways through the world, for HeroDoor and HeroSwitch.
## Known names: flame_dash, sakura_wave, petal_jump, smoke_vanish (slips through
## lasers and grates), plasma_beam (burns welds). See docs/dev/hero-secrets.md.
@export var field_moves: Array[StringName] = []
@export var can_dodge := true
## Speed of the roll. 440 covers about 135 px, nearly two hero heights.
@export var dodge_speed := 440.0
## Seconds after a roll begins that still count as a perfect dodge.
@export var perfect_dodge_window := 0.2
## Seconds after a roll ends before another may start.
@export var dodge_cooldown := 0.16
@export var can_guard := true
## Seconds after raising guard that count as a parry.
@export var parry_window := 0.16
## Scales the PARRY_EDGE bonus per stack (1.0 is the baseline 30/50/70%).
@export var parry_edge_scale := 1.0
## Scales chip damage taken through a non-parry guard on boss/bite hits.
@export var guard_chip_mult := 1.0
## Upward speed bump applied when an airborne hit lands (Sakura's air juggling).
@export var air_hit_lift := 0.0
## Landing an air finisher or dive refunds one air jump (once per jump).
@export var air_jump_on_dive_hit := false
## Move usable on Dash while hovering without losing hover lift (Volt).
@export var hover_attack_move: StringName = &""
@export var can_grab_ledges := true
## How far above the feet (px) the hands are in the last ledge_grab frame.
## The hero hangs so the hands sit on the ledge's top edge, and only grabs
## ledges that are right at that height. Measure it on the sprite sheet: the
## top of the raised hand, minus a few pixels for the grip. 0 = body height.
@export var ledge_reach := 0.0


## Height of the hands above the feet while hanging from a ledge.
func get_ledge_reach() -> float:
	return ledge_reach if ledge_reach > 0.0 else body_size.y


func get_move(move_id: StringName) -> AttackData:
	for m in moves:
		if m.id == move_id:
			return m
	return null
