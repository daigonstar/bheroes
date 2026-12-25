@tool
class_name ChiyoMeeting
extends StoryScene
## The crew meets Chiyo, and Sakura walks her across to the clinic: one cutscene
## that nobody can miss, on the way in or later. It ends at the bench and goes
## straight on into what Sakura remembers there (ChiyoMemory). From then on it's
## up to the player whether to look for the cord. No jokes in any of it.
##
## Cues in Lines: "@cue meet" when Chiyo walks on to the stage, "@cue quest" to
## start her quest, "@cue bench" once she sits down.

## The ChiyoWalk node: Chiyo when she isn't on stage.
@export var chiyo: NodePath
## The bench's ChiyoMemory, which plays right after.
@export var memory: NodePath
@export var quest_id: StringName = &"centre_walk_me"
## From this node to here (in pixels), the hero can't get by without meeting her.
@export var reach := 3500.0
## It waits for talk that has already begun, but not further than this.
@export var patience := 480.0


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	cue.connect(_on_cue)
	finished.connect(_remember)


func _wanted() -> bool:
	return super() and not Party.has_mark(ChiyoWalk.BENCH_MARK) and not Party.quests_done.has(quest_id)


## On the street or on the roofs above it, wherever the hero lands first.
func _can_start(hero: HeroController) -> bool:
	var past := hero.global_position.x - global_position.x
	var above := global_position.y - hero.global_position.y
	if past < 0.0 or past > reach or above < -40.0 or above > 700.0:
		return false
	if past < patience and StoryCaption.talking(get_tree()):
		return false
	return hero.is_on_floor() and hero.state == HeroController.State.MOVE


func play(hero: HeroController) -> void:
	StoryCaption.hush(get_tree())  # nothing cheerful left over for afterwards
	await super(hero)


func _on_cue(what: StringName) -> void:
	var her := get_node_or_null(chiyo) as ChiyoWalk
	match what:
		&"meet":
			if her and not skipped:
				her.on_stage(true)
		&"quest":
			Party.start_quest(quest_id)
		&"bench":
			_hero.global_position.y = global_position.y
			_hero.velocity = Vector2.ZERO
			if her:
				her.on_stage(false)
			var bench := get_node_or_null(memory) as ChiyoMemory
			if bench:
				bench.from_black = true


func _remember() -> void:
	var bench := get_node_or_null(memory) as ChiyoMemory
	if bench and not bench.playing and not Party.has_mark(bench.mark_id):
		bench.play()
