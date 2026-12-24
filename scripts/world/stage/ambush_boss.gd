class_name AmbushBoss
extends Node
## Makes a boss out of an ambush: put this under an AmbushArena and point Boss at
## one of the enemies inside. When the walls close its name lands on the screen,
## its health bar shows and its song plays. If the party falls it's back at full
## health. The arena still decides when it's won.

const BOSS_BAR := preload("res://scripts/ui/boss_bar.gd")

@export var boss: NodePath
@export var title := "BOSS"
@export var subtitle := ""
@export var music: StringName = &""
## Seconds into the song where the band comes in.
@export var song_kicks_in := 0.0

var bar: BossBar
var card := BossCard.new()
var body: BossBody

var _music_before: StringName = &""
var _home := Vector2.ZERO


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	bar = BOSS_BAR.new()
	layer.add_child(bar)
	bar.visible = false
	layer.add_child(card)
	body = get_node_or_null(boss) as BossBody
	var arena := get_parent() as AmbushArena
	if body == null or arena == null:
		push_warning("%s: needs an AmbushArena above it and a boss to point at." % name)
		return
	_home = body.position
	arena.started.connect(_on_started)
	arena.cleared.connect(_over)
	arena.reset.connect(_on_reset)


func _on_started() -> void:
	if not is_instance_valid(body) or body.state == Enemy.State.DEAD:
		return
	_music_before = Music.current
	if music != &"":
		Music.play_from(music, maxf(song_kicks_in - 1.1, 0.0), 0.25)
	card.show_name(title, subtitle)
	Sfx.play(&"boss_card")
	GameFeel.shake(4.0, 0.5)
	body.frozen = true
	await get_tree().create_timer(1.1, false).timeout
	if is_instance_valid(body) and (get_parent() as AmbushArena).is_locked():
		body.frozen = false
		bar.show_boss(title, subtitle, body.hp, body.max_hp)
		bar.track(body)


func _on_reset() -> void:
	_over()
	if is_instance_valid(body) and body.state != Enemy.State.DEAD:
		body.hp = body.max_hp
		body.poise = body.poise_max
		body.desperate = false
		body.frozen = false
		body.position = _home


func _over() -> void:
	bar.visible = false
	card.hide_name()
	if music != &"" and Music.current == music:
		Music.play(_music_before, 2.0)
