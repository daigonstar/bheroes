class_name QuestStep
extends Resource
## One line of a side quest. It is done once the party has every mark it needs.
## A mark is just a name, such as &"lantern_1". Marks are left by the things in
## the world: KeepsakePickup (pick up), QuestPlace (reach), QuestLamp (light),
## QuestFight and AmbushArena (beat a group), QuestGiver (talk to). A mission's id
## counts too, such as &"cinder_ward": done once that ward's relay is taken.

## What the side quest page says, e.g. "Light the lanterns on Lantern Row".
@export var text := ""
## The marks that finish this step, in any order.
@export var needs: Array[StringName] = []
