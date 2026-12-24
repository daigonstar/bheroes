class_name MaterialData
extends Resource
## A crafting material: enemies drop it, wards hide it, and the crew keeps it in
## one shared pile. Files live in data/materials/ and are picked up automatically
## by Party. To hide some in a stage, place an ItemPickup with this id.

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
## Where to look for more, shown in the inventory.
@export var source := ""
@export var icon_color := Color(0.8, 0.8, 0.9)
## Place in the inventory, lowest first.
@export var order := 0
