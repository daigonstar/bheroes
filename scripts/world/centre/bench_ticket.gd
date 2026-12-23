@tool
class_name BenchTicket
extends QuestSwitch
## The bench outside the clinic. While Chiyo sits there it is how you talk to
## her (Not Yet holds her words); once her cord is found and she has been
## called in, it is the ticket she left behind.

@export var needs_first: StringName = &"centre_chiyo_bench"


func usable() -> bool:
	return Party.has_mark(needs_first) and super()


func _process(delta: float) -> void:
	prompt = "PICK UP THE TICKET" if needs.all(Party.has_mark) else "TALK"
	super(delta)


func _draw() -> void:
	super()
	if Engine.is_editor_hint() or not usable() or not needs.all(Party.has_mark):
		return
	draw_rect(Rect2(-5, -23, 10, 6), Color(0.1, 0.1, 0.16))
	draw_rect(Rect2(-4, -22, 8, 4), Color(0.95, 0.96, 1.0))
	draw_rect(Rect2(-2, -21, 4, 1), Color(0.3, 0.5, 0.9))
