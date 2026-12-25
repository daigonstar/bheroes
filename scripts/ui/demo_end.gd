class_name DemoEnd
extends CanvasLayer
## The thank-you screen at the end of the demo. The City Centre shows it once
## the city has turned on the crew (CityCentreLevel.finish_demo), with the
## mission already finished and saved, so closing the game here loses nothing.
##
## Change the words, sizes and colours in scenes/ui/demo_end.tscn.

## Buttons do nothing for this long, so moving the last line on can't choose one.
const DELAY := 1.0

@export var music: StringName = &"title_theme"

@onready var screen: Control = $Screen
@onready var notice: Label = $Screen/Notice
@onready var buttons: Array[Button] = [$Screen/Bunker, $Screen/Title]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Music.play(music, 1.5)
	notice.text = ""
	buttons[0].pressed.connect(go_to_bunker)
	buttons[1].pressed.connect(quit_to_title)
	for button in buttons:
		button.disabled = true
		button.focus_entered.connect(Sfx.play.bind(&"ui_move"))
	# A painted frame behind the thank-you words, just above the dark backing.
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void: UiKit.nine(frame, "ui_menu", "menu_frame", Rect2(80, 120, 480, 134), 16))
	screen.add_child(frame)
	screen.move_child(frame, 1)
	screen.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(screen, ^"modulate:a", 1.0, DELAY)
	t.tween_callback(func() -> void:
		for button in buttons:
			button.disabled = false
		buttons[0].grab_focus())


## Back home, to carry on with side quests and secrets. The hub saves on arrival.
func go_to_bunker() -> void:
	_leave(Saves.HUB_SCENE)


## Continue on the title screen starts in the bunker.
func quit_to_title() -> void:
	if Saves.slot > 0 and not Saves.save_now():
		notice.text = "Couldn't save"
		return
	Saves.slot = 0  # saved already
	_leave(PauseMenu.TITLE_SCENE)


func _leave(scene: String) -> void:
	Sfx.play(&"ui_accept")
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
