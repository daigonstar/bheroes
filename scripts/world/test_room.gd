extends Node2D
## Test room: one hero, a training dummy and a trooper. F2 resets the room,
## F1 shows hitboxes.

@onready var hero: HeroController = $Hero
@onready var camera: GameCamera = $Camera
@onready var spawn: Marker2D = $Spawn


func _ready() -> void:
	camera.target = hero
	hero.global_position = spawn.global_position
	hero.died.connect(_on_hero_died)
	camera.snap_to_target()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset_room"):
		Engine.time_scale = 1.0
		Party.reset()
		get_tree().reload_current_scene()
	elif event.is_action_pressed(&"debug_hitboxes"):
		Combat.debug_draw = not Combat.debug_draw


func _on_hero_died() -> void:
	await get_tree().create_timer(1.5).timeout
	hero.respawn(spawn.global_position)
	camera.snap_to_target()
