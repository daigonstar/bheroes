class_name MissionData
extends Resource
## One mission. Files live in data/missions/. The city map in the hub lights up
## the ward whose Mission is this id (data/wards/).

const DIR := "res://data/missions"

@export var id: StringName = &""
@export var title := ""
@export var place := ""
@export_multiline var briefing := ""
@export_file("*.tscn") var scene := ""
@export var order := 0
## Heroes who turn up in the middle of this mission's story. The first time
## through they can't also be picked for it at the city map.
@export var arrivals: Array[StringName] = []
## Ordinary enemies in this mission's stage do this many times their written damage.
## Heroes level up and find armour, so later missions need more. Bosses have their own Power.
@export_range(0.5, 5.0, 0.05) var enemy_power := 1.0


static func find(mission_id: StringName) -> MissionData:
	for m in all():
		if m.id == mission_id:
			return m
	return null


## The mission played in this scene, or null.
static func for_scene(path: String) -> MissionData:
	if path == "":
		return null
	for m in all():
		if m.scene == path:
			return m
	return null


## Every mission in the game, lowest order first.
static func all() -> Array[MissionData]:
	var out: Array[MissionData] = []
	for file in ResourceLoader.list_directory(DIR):
		var m := load(DIR.path_join(file)) as MissionData
		if m:
			out.append(m)
	out.sort_custom(func(a: MissionData, b: MissionData) -> bool: return a.order < b.order)
	return out
