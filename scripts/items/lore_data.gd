class_name LoreData
extends Resource
## A handcrafted lore entry found in a ward (terminal, plaque, voicelog, note).
## Stored as .tres files under data/lore/ and loaded automatically by Party.

@export var id: StringName = &""
@export var title := ""
@export var location := ""
@export var category := "Field Note"
@export_multiline var body := ""
@export var accent := Color(0.35, 0.92, 1.0)
