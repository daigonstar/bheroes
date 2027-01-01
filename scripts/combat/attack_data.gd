class_name AttackData
extends Resource
## One attack in a hero's or enemy's moveset. Timing follows the animation:
## the hitbox is live from active_start to active_end (animation frames).

@export var id: StringName = &"light"
@export var animation: StringName = &"light"
## Name shown briefly under the HUD combo counter when a signature branch lands.
@export var display_name := ""
## Playback speed for this attack's animation (1.0 is normal).
@export var speed_scale := 1.0
@export_group("Hit")
@export var damage := 10
## Hitbox relative to the feet, facing right (x forward, y up is negative).
@export var hitbox := Rect2(8, -48, 40, 32)
@export var active_start := 1
@export var active_end := 1
@export var knockback := Vector2(120, -40)
@export var hitstun := 0.3
## Sends the target flying into a knockdown.
@export var launches := false
## Breaks an enemy's Phase-Weave Aegis (heavy blows, Flame Dash, supers).
@export var breaks_aegis := false
## The field move this attack is, if it opens something in the world, e.g.
## &"sakura_wave" (docs/dev/hero-secrets.md). Empty for ordinary attacks.
@export var field_move: StringName = &""
## Extra damage from behind, as a share of the damage: 0.8 is 80% more (Kuro).
@export var from_behind := 0.0
## Times the damage, weapon included. Supers use it to be worth a full meter.
@export var power := 1.0
## Goes off all around the hero: draws rings of light as it lands (EMP Pulse).
@export var pulse := false
## Signature visual effect style for combo branches: flame_vortex, forge_slam,
## petal_cyclone, shadow_echo, or arc_discharge. Empty for ordinary swings.
@export var fx_style: StringName = &""
## Leaves glowing silhouette afterimages trailing behind the hero during the move.
@export var afterimages := false
## Light super-armour: non-launching hits still hurt but don't interrupt this swing.
@export var armour := false
## Marks the target on hit so a follow-up backstab or ambush pops it (Kuro).
@export var marks_target := false
## Applies a Static charge to the target on hit (Volt).
@export var applies_static := false
## Detonates an existing Static charge for bonus damage and Aegis break (Volt).
@export var pops_static := false
## Cancels into dash_move on Dash press from cancel_frame onward (Sakura).
@export var dash_cancel := false
@export var hitstop := 0.06
@export var shake := 1.5
@export_group("Movement")
## Forward speed added when the attack starts.
@export var lunge := 0.0
## Vertical speed set when the attack starts (negative rises, positive dives).
## Zero leaves the hero's vertical speed alone.
@export var rise := 0.0
## Keep falling under gravity (air attacks).
@export var airborne := false
## A dive: the attack lasts until the hero lands (falling ember).
@export var until_landing := false
@export_group("Projectile")
## Above zero, the attack fires a travelling wave (HeroWave) on its first
## active frame instead of hitting with its own hitbox (Sakura Wave).
@export var projectile_speed := 0.0
## What flies: a crescent of air, three throwing stars, or a beam that crosses
## its whole range the moment it's fired and stops only at a wall.
@export_enum("wave", "stars", "beam") var projectile_look := "wave"
## How far the wave flies before it fades, in pixels.
@export var projectile_range := 320.0
## Where the wave starts, relative to the feet, facing right.
@export var projectile_offset := Vector2(24, -34)
## The wave's hitbox, centred on it.
@export var projectile_size := Vector2(36, 44)
@export_group("Chaining")
## Attack that light or heavy chains into, and the frame from which it may.
@export var next_light: StringName = &""
@export var next_heavy: StringName = &""
## Pause-combo branches: taken when pressed in the post-swing window after the
## animation finishes rather than buffered mid-swing.
@export var delay_light: StringName = &""
@export var delay_heavy: StringName = &""
@export var cancel_frame := 2


func make_hit(facing: int, source: Node2D) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.knockback = Vector2(knockback.x * facing, knockback.y)
	hit.hitstun = hitstun
	hit.launches = launches
	hit.breaks_aegis = breaks_aegis
	hit.hitstop = hitstop
	hit.shake = shake
	hit.source = source
	hit.field_move = field_move
	hit.facing = facing
	hit.move_name = display_name
	return hit
