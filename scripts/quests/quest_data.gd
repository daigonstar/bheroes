class_name QuestData
extends Resource
## A side quest. Files live in data/quests/ and Party loads them all. The quest
## holds only words, steps and rewards; how far you are is kept in Party
## (keepsakes, quests_active, quests_done). See docs/dev/side-quests.md.

@export var id: StringName = &""
@export var title := ""
## The id of the mission it belongs to (data/missions/), e.g. &"cinder_ward".
@export var ward: StringName = &""
## One hero's own side mission: only offered when they come back to a ward whose
## story is done (Party.quest_offered). Empty: for anybody.
@export var hero: StringName = &""
@export var giver := ""
@export var place := ""
@export_multiline var summary := ""
@export var steps: Array[QuestStep] = []

@export_group("Reward")
## A piece of equipment (data/items/). Leave empty for none.
@export var reward_item: StringName = &""
@export var reward_credits := 0
@export var reward_xp := 0
## Shown on the quest page once it's finished: how it ended.
@export_multiline var ending := ""
