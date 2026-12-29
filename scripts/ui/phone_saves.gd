extends RefCounted
## Saves that come with the phone version, for the Load Game list of the start screen. A phone has
## no easy way to put a save file in user://, so the start screen copies them there.
##
## The game goes on saving to the quick save after any save is loaded, so the player's own quick
## save is kept as "Before Touch" the first time "Start of Touch" is loaded.

const START := "res://assets/saves/start_of_touch.json"
const INSTALLED := "user://paprika_save.Start_of_Touch.json"
const KEPT := "user://paprika_save.Before_Touch.json"

static func wanted() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--touch")

## Writes the save when it is missing or differs from the one in this version.
static func install() -> void:
	if not wanted():
		return
	var text := FileAccess.get_file_as_string(START)
	if text.is_empty() or FileAccess.file_exists(INSTALLED) and FileAccess.get_file_as_string(INSTALLED) == text:
		return
	var file := FileAccess.open(INSTALLED, FileAccess.WRITE)
	if file != null:
		file.store_string(text)

## Called with the save that is about to be loaded.
static func keep_progress(path: String) -> void:
	if path != INSTALLED or FileAccess.file_exists(KEPT) or not FileAccess.file_exists(GameState.SAVE_PATH):
		return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH), ProjectSettings.globalize_path(KEPT))
