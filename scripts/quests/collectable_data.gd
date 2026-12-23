class_name CollectableData
extends Resource
## Something small to find in a ward: a name tag, an ember core, a memory.
## Files live in data/collectables/. A KeepsakePickup with the same id puts it
## in the world; Party.keepsakes remembers it was found.

enum Kind {
	KEEPSAKE,  ## one of a set to collect
	EMBER_CORE,  ## raises everyone's max HP for good
	MEMORY,  ## a Hollow's lost memory, needed by a side quest
}

@export var id: StringName = &""
@export var title := ""
## The id of the mission it's in (data/missions/), e.g. &"cinder_ward".
@export var ward: StringName = &""
@export var kind := Kind.KEEPSAKE
## The set it belongs to, for the pause menu, e.g. "Dojo name tags".
@export var set_name := ""
@export_multiline var body := ""
@export var color := Color(1.0, 0.72, 0.38)
