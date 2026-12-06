extends Node
## Versioned, atomic JSON save/load persistence manager.

const SAVE_VERSION: int = 1
const SAVE_DIR: String = "user://saves"
const DEFAULT_SLOT: String = "slot_1"

signal game_saved(slot_name: String)
signal game_loaded(slot_name: String)
signal save_error(reason: String)


func get_save_path(slot_name: String = DEFAULT_SLOT) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot_name]


func has_save(slot_name: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_save_path(slot_name))


func save_game(world_snapshot: Dictionary = {}, player_snapshot: Dictionary = {}, slot_name: String = DEFAULT_SLOT) -> bool:
	var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	if err != OK:
		save_error.emit("Failed to create save directory (code %d)." % err)
		return false

	var payload := {
		"save_version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"game": GameManager.serialize(),
		"time": TimeManager.serialize(),
		"inventory": InventoryManager.serialize(),
		"player": player_snapshot,
		"world": world_snapshot,
	}

	var json_text := JSON.stringify(payload, "  ")
	var final_path := get_save_path(slot_name)
	var tmp_path := final_path + ".tmp"

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		save_error.emit("Unable to open temp save file for writing.")
		return false
	file.store_string(json_text)
	file.flush()
	file.close()

	# Verify JSON integrity before swapping over existing save
	var verify := JSON.parse_string(FileAccess.get_file_as_string(tmp_path))
	if not (verify is Dictionary):
		save_error.emit("Save integrity verification failed.")
		return false

	var tmp_abs := ProjectSettings.globalize_path(tmp_path)
	var final_abs := ProjectSettings.globalize_path(final_path)
	var rename_err := DirAccess.rename_absolute(tmp_abs, final_abs)
	if rename_err != OK:
		save_error.emit("Failed atomic rename for save file (code %d)." % rename_err)
		return false

	game_saved.emit(slot_name)
	return true


func load_game(slot_name: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		save_error.emit("Save slot '%s' not found." % slot_name)
		return {}

	var raw_text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		save_error.emit("Corrupted JSON in save slot '%s'." % slot_name)
		return {}

	var data: Dictionary = _migrate_save(parsed)

	if data.has("game") and data["game"] is Dictionary:
		GameManager.deserialize(data["game"])
	if data.has("time") and data["time"] is Dictionary:
		TimeManager.deserialize(data["time"])
	if data.has("inventory") and data["inventory"] is Dictionary:
		InventoryManager.deserialize(data["inventory"])

	game_loaded.emit(slot_name)
	return data


func delete_save(slot_name: String = DEFAULT_SLOT) -> bool:
	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK


func _migrate_save(data: Dictionary) -> Dictionary:
	var version := int(data.get("save_version", 1))
	if version < SAVE_VERSION:
		# Future schema migrations go here.
		data["save_version"] = SAVE_VERSION
	return data
