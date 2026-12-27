class_name ObjectiveHold
extends Node
## Keeps enemies (and anything else) out of the ward until somebody has asked for
## the job they belong to. AmbushArena and QuestFight use it by themselves for a
## mark that a Courier Board contract counts: see Party.objective_open().

signal opened

## The mark the job leaves when it's done.
var mark_id: StringName = &""

var _held: Array[Node] = []
var _homes: Array[Node] = []


## Holds these back if the job isn't open yet. Returns null if it is.
static func place(on: Node, mark: StringName, things: Array) -> ObjectiveHold:
	if Party.objective_open(mark):
		return null
	var hold := ObjectiveHold.new()
	hold.mark_id = mark
	hold._held.assign(things)
	on.add_child(hold)
	return hold


func _ready() -> void:
	Party.quest_started.connect(_check.unbind(1))
	_take_away.call_deferred()  # once the stage has finished setting everyone up


func _take_away() -> void:
	for thing in _held:
		var home := thing.get_parent()
		_homes.append(home)
		if thing is Enemy:
			home.remove_child(thing)  # so nothing that looks for enemies finds it
		else:
			_show(thing, false)
	_check()


func _check() -> void:
	if _homes.size() < _held.size() or not Party.objective_open(mark_id):
		return
	for i in _held.size():
		var thing := _held[i]
		if thing is Enemy:
			_homes[i].add_child(thing)
			thing.modulate.a = 0.0
			thing.create_tween().tween_property(thing, ^"modulate:a", 1.0, 0.5)
		else:
			_show(thing, true)
	_held.clear()
	opened.emit()
	queue_free()


func _show(thing: Node, on: bool) -> void:
	thing.set(&"visible", on)
	thing.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Enemies still waiting aren't in the stage, so they don't go when it does.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for thing in _held:
			if is_instance_valid(thing) and not thing.is_inside_tree():
				thing.free()
