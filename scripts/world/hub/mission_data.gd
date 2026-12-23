class_name MissionData
extends Resource
## One entry on the safehouse mission board. Files live in data/missions/ and
## show up on the board by themselves, lowest order first.

@export var id: StringName = &""
@export var title := ""
@export var place := ""
@export_multiline var briefing := ""
@export_file("*.tscn") var scene := ""
@export var order := 0
