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

@export_group("Hero Mission")
## Mark set when the hero brings this up in the bunker. Once heard, the city
## map, crew picker and arrival lines quietly guide the player there.
@export var known_mark: StringName = &""
## Quiet story note shown on the city map once known_mark is set.
@export var map_note := ""
## Line shown on the crew picker when this hero is chosen once known_mark is set.
@export var picker_hint := ""
## Non-blocking story lines spoken when entering the ward at the start with this hero.
@export var arrive_start := PackedStringArray()
## Non-blocking story lines spoken when entering the ward halfway in with this hero.
@export var arrive_halfway := PackedStringArray()

@export_group("Courier Board")
## Pinned on the Courier Board in the bunker (multi-ward & optional boss contracts).
@export var board := false
## Missions, quests or marks required before this contract appears on the board.
@export var unlock_after: Array[StringName] = []
## Optional custom reward summary for the Courier Board.
@export var reward_note := ""


## One-line reward summary for the Courier Board and turn-in prompt.
func reward_text() -> String:
	if reward_note != "":
		return reward_note
	var parts: Array[String] = []
	if reward_item != &"":
		var item := Party.get_item(reward_item)
		parts.append(item.display_name if item else String(reward_item))
	if reward_credits > 0:
		parts.append("%d cr" % reward_credits)
	if reward_xp > 0:
		parts.append("%d XP" % reward_xp)
	return " · ".join(parts) if not parts.is_empty() else "Gratitude"
