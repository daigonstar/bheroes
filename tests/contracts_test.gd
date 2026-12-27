extends Node
## Nothing a Courier Board contract counts can be met or done before somebody has
## asked for it: the contract, or a side quest that needs the same thing.
##   godot --headless --path . --fixed-fps 60 res://tests/contracts_test.tscn

var failures: Array[String] = []
var level: CinderWardLevel
var seen := {}


func _ready() -> void:
	StoryScene.openings = false
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		failures.append(what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func open_stage(scene: String) -> void:
	level = load(scene).instantiate()
	add_child(level)
	await frames(4)


func close_stage() -> void:
	level.queue_free()
	await frames(3)


## The quests that need this mark: the contracts, or the others.
func quests_for(mark: StringName, board: bool) -> Array:
	return Party.quests.values().filter(func(q: QuestData) -> bool:
		return q.board == board and q.steps.any(func(s: QuestStep) -> bool: return s.needs.has(mark)))


## Everything in the stage that leaves a mark a contract counts.
func jobs() -> Array[Node]:
	var out: Array[Node] = []
	for node in level.find_children("*", "", true, false):
		if not node is ObjectiveHold and &"mark_id" in node and node.mark_id != &"" and not quests_for(node.mark_id, true).is_empty():
			out.append(node)
	return out


func hold_of(job: Node) -> ObjectiveHold:
	for child in job.get_children():
		if child is ObjectiveHold:
			return child
	return null


func check_shut(job: Node) -> void:
	var mark: StringName = job.mark_id
	if job is QuestSwitch:
		job.needs.map(Party.mark)
		check(not job.usable(), "%s: no prompt yet" % mark)
		job.use()
	elif job is AmbushBoss:
		check(job.body == null, "%s: the boss isn't here" % mark)
	elif job is AmbushArena:
		check(hold_of(job) != null and job._enemies.all(func(e: Node) -> bool: return not e.is_inside_tree()), "%s: the arena is empty" % mark)
		for path: NodePath in job.also_held:
			check(not job.get_node(path).visible and not job.get_node(path).can_process(), "%s: %s is put away" % [mark, job.get_node(path).name])
		level.hero.global_position = job.global_position + Vector2(job.trigger_offset + 30.0, 0)
		await frames(4)
		check(not job.is_locked(), "%s: walking through starts nothing" % mark)
	elif job is QuestFight:
		check(hold_of(job) != null and hold_of(job)._held.all(func(e: Node) -> bool: return not e.is_inside_tree()), "%s: nobody is there to fight" % mark)
	else:
		check(false, "%s: %s doesn't wait for its contract" % [mark, job.name])
	check(not Party.has_mark(mark), "%s: can't be done yet" % mark)


func is_open(job: Node) -> bool:
	if job is QuestSwitch:
		return job.usable()
	if job is AmbushBoss:
		return job.body != null
	if job is AmbushArena:
		return hold_of(job) == null and job.also_held.all(func(p: NodePath) -> bool: return job.get_node(p).visible and job.get_node(p).can_process()) and job._has_living_enemies() and job._enemies.all(func(e: Node) -> bool: return e.is_inside_tree())
	return hold_of(job) == null and job._left > 0


func _run() -> void:
	for mission in MissionData.all():
		print(mission.title)
		Party.reset()
		await open_stage(mission.scene)
		for job in jobs():
			seen[job.mark_id] = true
			await check_shut(job)
		# A side quest that needs the same thing opens it on the spot.
		for job in jobs():
			for quest: QuestData in quests_for(job.mark_id, false):
				Party.start_quest(quest.id)
				await frames(3)
				check(is_open(job), "%s: \"%s\" opens it" % [job.mark_id, quest.title])
		await close_stage()
		# So does the contract, taken in the bunker before coming here.
		Party.reset()
		for quest: QuestData in Party.quests.values():
			if quest.board:
				Party.start_quest(quest.id)
		await open_stage(mission.scene)
		for job in jobs():
			check(is_open(job), "%s: the contract opens it" % job.mark_id)
		await close_stage()
	for quest: QuestData in Party.quests.values():
		for step in quest.steps:
			for mark in step.needs:
				if quest.board:
					check(seen.has(mark), "\"%s\": %s is in a ward" % [quest.title, mark])
	print("%d failure(s)" % failures.size())
	Sfx.stop_all()
	await frames(4)
	get_tree().quit(1 if failures else 0)
