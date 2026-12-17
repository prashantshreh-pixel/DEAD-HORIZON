extends Node
## Versioned, atomic JSON save/load persistence manager (Windows-safe swap).

const SAVE_VERSION: int = 2
const SAVE_DIR: String = "user://saves"
const DEFAULT_SLOT: String = "slot_1"

signal game_saved(slot_name: String)
signal game_loaded(slot_name: String)
signal save_error(reason: String)


func get_save_path(slot_name: String = DEFAULT_SLOT) -> String:
	return "%s/%s.json" % [SAVE_DIR, slot_name]


func has_save(slot_name: String = DEFAULT_SLOT) -> bool:
	return FileAccess.file_exists(get_save_path(slot_name))


func get_save_preview(slot_name: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return {}
	var data := parsed as Dictionary
	var time_d: Dictionary = data.get("time", {}) as Dictionary
	var game_d: Dictionary = data.get("game", {}) as Dictionary
	return {
		"day": int(time_d.get("day", 1)),
		"hour": float(time_d.get("hour", 7.5)),
		"region_id": str(game_d.get("current_region_id", "01_greenfield_village")),
	}


func save_game(world_snapshot: Dictionary = {}, player_snapshot: Dictionary = {}, quests_snapshot: Dictionary = {}, slot_name: String = DEFAULT_SLOT) -> bool:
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
		"quests": quests_snapshot,
		"player": player_snapshot,
		"world": world_snapshot,
	}

	var json_text := JSON.stringify(payload, "  ")
	var final_path := get_save_path(slot_name)
	var tmp_path := final_path + ".tmp"
	var bak_path := final_path + ".bak"

	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		save_error.emit("Unable to open temp save file for writing.")
		return false
	file.store_string(json_text)
	file.flush()
	file.close()

	var verify: Variant = JSON.parse_string(FileAccess.get_file_as_string(tmp_path))
	if not (verify is Dictionary):
		save_error.emit("Save integrity verification failed.")
		return false

	var tmp_abs := ProjectSettings.globalize_path(tmp_path)
	var final_abs := ProjectSettings.globalize_path(final_path)
	var bak_abs := ProjectSettings.globalize_path(bak_path)

	var had_existing := FileAccess.file_exists(final_path)
	if had_existing:
		if FileAccess.file_exists(bak_path):
			DirAccess.remove_absolute(bak_abs)
		var bak_err := DirAccess.rename_absolute(final_abs, bak_abs)
		if bak_err != OK:
			save_error.emit("Failed backing up existing save (code %d)." % bak_err)
			return false

	var rename_err := DirAccess.rename_absolute(tmp_abs, final_abs)
	if rename_err != OK:
		if had_existing and FileAccess.file_exists(bak_path):
			DirAccess.rename_absolute(bak_abs, final_abs)
		save_error.emit("Failed atomic rename for save file (code %d)." % rename_err)
		return false

	if had_existing and FileAccess.file_exists(bak_path):
		DirAccess.remove_absolute(bak_abs)

	game_saved.emit(slot_name)
	return true


func load_game(slot_name: String = DEFAULT_SLOT) -> Dictionary:
	var path := get_save_path(slot_name)
	if not FileAccess.file_exists(path):
		save_error.emit("Save slot '%s' not found." % slot_name)
		return {}

	var raw_text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		save_error.emit("Corrupted JSON in save slot '%s'." % slot_name)
		return {}

	var data: Dictionary = _migrate_save(parsed as Dictionary)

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
	if version < 2:
		var game_d: Dictionary = data.get("game", {}) as Dictionary
		if not game_d.has("difficulty_mode"):
			game_d["difficulty_mode"] = "Survivor"
		if not game_d.has("nights_survived"):
			game_d["nights_survived"] = 0
		data["game"] = game_d
		data["save_version"] = SAVE_VERSION
	return data
