@tool
extends EditorExportPlugin
## Browser exports only. The songs are over 200 MB, which is more than itch.io
## allows in one file and far too much to wait for before the title screen. So
## they stay out of index.pck: each .ogg is copied to a music folder beside
## index.html, and the Music autoload fetches a song when it's wanted.
##
## Other exports (Windows, Linux) are left alone and keep the songs inside.

const FOLDER := "res://assets/music/"
const SONG_LIST := "res://web_songs.json"  ## the same as in scripts/core/music.gd

var _web := false


func _get_name() -> String:
	return "SongsApart"


func _export_begin(features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	_web = features.has("web")
	if not _web:
		return
	var out := ProjectSettings.globalize_path("res://").path_join(path) if path.is_relative_path() else path
	out = out.get_base_dir().path_join("music")
	DirAccess.make_dir_recursive_absolute(out)
	var songs := {}
	for file in DirAccess.get_files_at(FOLDER):
		if file.get_extension() != "ogg":
			continue
		var error := DirAccess.copy_absolute(ProjectSettings.globalize_path(FOLDER + file), out.path_join(file))
		if error != OK:
			push_error("Web export: couldn't copy %s (%s)." % [file, error_string(error)])
		# Fetched songs skip Godot's import, so carry the Loop Offset over.
		var import := ConfigFile.new()
		import.load(FOLDER + file + ".import")
		songs[file.get_basename()] = import.get_value("params", "loop_offset", 0.0)
	add_file(SONG_LIST, JSON.stringify(songs).to_utf8_buffer(), false)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _web and path.begins_with(FOLDER) and path.get_extension() == "ogg":
		skip()
