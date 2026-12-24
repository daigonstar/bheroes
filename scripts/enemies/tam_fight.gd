class_name TamFight
extends StageBoss
## The high roof over Ward-7 (Kuro's side mission, "Thirty-Two"): Kuro alone
## against his sister's reflexes, in a boy who can't put them down. There is
## nothing to win by hitting: block until Tam is out of breath (see Tam).
## ThirtyTwo plays the last scene when this is over.

const TAM_SCENE := preload("res://scenes/enemies/tam.tscn")

@export var music: StringName = &"boss_tam"
@export var meeting := PackedStringArray()
## Said the first time the player hits him.
@export var no_use := PackedStringArray()
## Said as his breath goes: one entry for 80%, 60%, 40% and 20% left. Two lines
## in one entry are parted by " / ".
@export var on_the_way := PackedStringArray()

var tam: Tam

var _said := 0
var _scolded := false


func _begin_fight() -> void:
	_said = 0
	_kuro_alone()
	tam = TAM_SCENE.instantiate() as Tam
	tam.position = Vector2(arena_left + (arena_right - arena_left) * 0.66, floor_y)
	tam.facing = -1
	tam.frozen = true
	get_parent().add_child(tam)
	tam.struck.connect(_on_struck)
	tam.tired.connect(_on_tired)
	tam.spent.connect(_on_spent)


func _kuro_alone() -> void:
	hero.fights_alone = true
	hero.can_switch = false
	if Party.get_hp(&"kuro") <= 0:
		Party.set_hp(&"kuro", Party.max_hp_of(&"kuro") / 2)
	Party.lead_with(&"kuro")


func _with_the_crew() -> void:
	if hero:
		hero.fights_alone = false
		hero.can_switch = true
		if Party.lead and not Party.in_pair(Party.lead.id):
			Party.lead_with(Party.main_hero)


func _entrance() -> void:
	await scene.perform(StoryCaption.for_crew(meeting))


func _entrance_seconds() -> float:
	return seconds_to_play(meeting)


func _open_fight() -> void:
	tam.frozen = false
	bar.show_boss(boss_title, boss_subtitle, tam.max_hp, tam.max_hp)
	bar.track(tam)
	bar.say("LET HIM TIRE")


func _on_struck() -> void:
	bar.say("LET HIM TIRE")
	if not _scolded:
		_scolded = true
		StoryCaption.say(get_tree(), StoryCaption.for_crew(no_use))


func _on_tired(left: float) -> void:
	while _said < on_the_way.size() and left <= 0.8 - _said * 0.2 and left > 0.0:
		StoryCaption.hush(get_tree())
		StoryCaption.say(get_tree(), on_the_way[_said].split(" / "))
		_said += 1


func _on_spent() -> void:
	phase = 3
	clear_shots()
	bar.visible = false
	StoryCaption.hush(get_tree(), true)
	_open_arena()
	beaten.emit()


## The last scene has its own Tam.
func leave() -> void:
	if is_instance_valid(tam):
		tam.queue_free()
	tam = null
	_with_the_crew()


func _clear_fight() -> void:
	leave()
	StoryCaption.hush(get_tree(), true)
