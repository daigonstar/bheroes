@tool
extends EditorPlugin
## Turns on SongsApart (songs_apart.gd) for every export made from this project.

const SongsApart := preload("res://addons/web_export/songs_apart.gd")

var _songs := SongsApart.new()


func _enter_tree() -> void:
	add_export_plugin(_songs)


func _exit_tree() -> void:
	remove_export_plugin(_songs)
