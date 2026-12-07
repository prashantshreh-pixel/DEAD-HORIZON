extends Node
## Global game state, pause orchestration, noise events, and discovery registry.

enum GameState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	UI_MODAL,
	DEAD,
}

signal state_changed(new_state: GameState)
signal noise_emitted(origin: Vector2, radius: float, source_tag: String)
signal location_discovered(location_id: String, display_name: String)
signal notification_requested(message: String, severity: String)
signal container_open_requested(container: Node)

var current_state: GameState = GameState.MAIN_MENU
var current_region_id: String = "greenfield_village"
var discovered_locations: Array[String] = []
var active_player: Node2D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	current_state = new_state
	get_tree().paused = (current_state == GameState.PAUSED)
	state_changed.emit(current_state)


func is_gameplay_active() -> bool:
	return current_state == GameState.PLAYING


func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		set_state(GameState.PAUSED)
	elif current_state == GameState.PAUSED:
		set_state(GameState.PLAYING)


func emit_noise(origin: Vector2, radius: float, source_tag: String = "generic") -> void:
	if radius <= 0.0:
		return
	noise_emitted.emit(origin, radius, source_tag)


func discover_location(location_id: String, display_name: String = "") -> bool:
	if location_id.is_empty() or discovered_locations.has(location_id):
		return false
	discovered_locations.append(location_id)
	var label := display_name if not display_name.is_empty() else location_id
	location_discovered.emit(location_id, label)
	notify("Discovered: %s" % label, "info")
	return true


func notify(message: String, severity: String = "info") -> void:
	notification_requested.emit(message, severity)


func reset_run() -> void:
	current_region_id = "greenfield_village"
	discovered_locations.clear()
	InventoryManager.reset_inventory()
	TimeManager.reset_clock()
	set_state(GameState.PLAYING)


func serialize() -> Dictionary:
	return {
		"current_region_id": current_region_id,
		"discovered_locations": discovered_locations.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	current_region_id = str(data.get("current_region_id", "greenfield_village"))
	discovered_locations.clear()
	var raw_locs = data.get("discovered_locations", [])
	if raw_locs is Array:
		for loc in raw_locs:
			discovered_locations.append(str(loc))
