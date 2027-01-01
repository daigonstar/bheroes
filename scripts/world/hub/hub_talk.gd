@tool
class_name HubTalk
extends Resource
## What somebody in the hub says from one point in the story on. A HubTalks file
## holds a list of these, oldest first (data/hub/lantern.tres).

## The point in the story: a cleared mission (cinder_ward, ward7, flooded_metro,
## dock19, city_centre), a mark, or a finished quest.
@export var after: StringName = &""
## Stop offering this talk once this mark, mission or quest has happened
## (or once this quest is active). Empty: stays valid once reached.
@export var until: StringName = &""
## Only needed when two talks in one list follow the same point: a name for
## remembering that this one has been heard. Never change it afterwards.
@export var id: StringName = &""
## Personal conversation: not dropped by later story news and doesn't light the
## amber news diamond. Plays as a reward when the player chats after normal news.
@export var keep_news := false
## Extra mark recorded in Party once `first` is heard (e.g. a quest hint mark).
@export var gives_mark: StringName = &""
## The news. Said once, the first time you talk after that point.
@export var first: PackedStringArray = []
## Said every time after that. Empty: what they said before this point.
@export var lines: PackedStringArray = []
## Extra conversations to rotate through after `lines`, so nobody repeats the
## same remark every time you stop by.
@export var more: Array[PackedStringArray] = []

@export_group("Where they are and what they do")
## They stand here from now on, in pixels from the left. 0: stay put.
@export var move_to := 0.0
## Tick to also relocate them vertically to Move To Y (another floor).
@export var change_floor := false
## Target floor y (in pixels) when Change Floor is ticked.
@export var move_to_y := 0.0
## What they do in turn now: rows of their sheet. Empty: no change.
@export var routine: PackedStringArray = []
## How far they go when "walk" comes up in it. 0: no change.
@export var strolls := 0.0
## Vertical offset (in pixels) for cross-floor strolls. 0: no change.
@export var stroll_y := 0.0
## No laughing or waving when you stop talking (their After Talk).
@export var quiet := false


func happened() -> bool:
	if not Party.happened(after):
		return false
	return until == &"" or not (Party.happened(until) or Party.quests_active.has(until))
