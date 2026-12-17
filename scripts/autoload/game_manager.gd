extends Node
## Global game state, pause orchestration, noise events, discovery, weather,
## notes archive, and Region/Quest registries.

enum GameState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	UI_MODAL,
	DEAD,
}

const REGIONS_DIR: String = "res://resources/regions"
const QUESTS_DIR: String = "res://resources/quests"

signal state_changed(new_state: GameState)
signal noise_emitted(origin: Vector2, radius: float, source_tag: String)
signal location_discovered(location_id: String, display_name: String)
signal notification_requested(message: String, severity: String)
signal container_open_requested(container: Node)
signal crafting_open_requested(stations: Array[String])
signal weather_changed(new_weather: String)
signal flashlight_toggled(is_on: bool)
signal region_travel_requested(target_region_id: String, spawn_tag: String)
signal region_changed(region_id: String, display_name: String)
signal note_collected(note_id: String, title: String, body: String)
signal quest_state_changed()
signal finale_requested()
signal crouch_toggled(is_crouching: bool)
signal trade_open_requested(npc: Node)
signal horde_state_changed(active: bool, wave_num: int)
signal flare_deployed(world_pos: Vector2)

var current_state: GameState = GameState.MAIN_MENU
var current_region_id: String = "01_greenfield_village"
var current_weather: String = "Clear"
var discovered_locations: Array[String] = []
var visited_regions: Array[String] = ["01_greenfield_village"]
var collected_notes: Array[Dictionary] = []
var active_player: Node2D = null
var is_placing_structure: bool = false
var is_player_flashlight_on: bool = false
var cached_player_stats: Dictionary = {}
var should_load_save_on_start: bool = false
var completed_ending_id: String = ""
var difficulty_mode: String = "Survivor"  # "Scavenger" | "Survivor" | "Hardcore"
var is_player_crouching: bool = false
var is_player_indoors: bool = false
var watchtower_active: bool = false
var horde_active: bool = false
var nights_survived: int = 0

## { region_id: RegionData }
var region_registry: Dictionary = {}
## { quest_id: QuestData }
var quest_registry: Dictionary = {}
var _ordered_regions_cache: Array[RegionData] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_registries()


func _load_registries() -> void:
	region_registry.clear()
	quest_registry.clear()
	_ordered_regions_cache.clear()
	for res in _load_resources_in_dir(REGIONS_DIR):
		if res is RegionData and not res.region_id.is_empty():
			region_registry[res.region_id] = res
	for res in _load_resources_in_dir(QUESTS_DIR):
		if res is QuestData and not res.quest_id.is_empty():
			quest_registry[res.quest_id] = res


func _load_resources_in_dir(dir_path: String) -> Array[Resource]:
	var loaded: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return loaded
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
				var res := ResourceLoader.load(dir_path.path_join(clean_name))
				if res != null:
					loaded.append(res)
		file_name = dir.get_next()
	dir.list_dir_end()
	return loaded


func get_region_data(region_id: String) -> RegionData:
	return region_registry.get(region_id, null) as RegionData


func get_current_region_name() -> String:
	var data := get_region_data(current_region_id)
	return data.display_name if data != null else current_region_id


func get_ordered_regions() -> Array[RegionData]:
	if _ordered_regions_cache.is_empty() and not region_registry.is_empty():
		for r in region_registry.values():
			_ordered_regions_cache.append(r as RegionData)
		_ordered_regions_cache.sort_custom(func(a: RegionData, b: RegionData) -> bool: return a.region_number < b.region_number)
	return _ordered_regions_cache


func _exit_tree() -> void:
	active_player = null
	_ordered_regions_cache.clear()
	region_registry.clear()
	quest_registry.clear()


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


func set_flashlight_state(is_on: bool) -> void:
	if is_player_flashlight_on == is_on:
		return
	is_player_flashlight_on = is_on
	flashlight_toggled.emit(is_player_flashlight_on)


func set_crouch_state(crouching: bool) -> void:
	if is_player_crouching == crouching:
		return
	is_player_crouching = crouching
	crouch_toggled.emit(is_player_crouching)


func get_difficulty_damage_mult() -> float:
	match difficulty_mode:
		"Scavenger":
			return 0.65
		"Hardcore":
			return 1.35
	return 1.0


func get_difficulty_drain_mult() -> float:
	match difficulty_mode:
		"Scavenger":
			return 0.65
		"Hardcore":
			return 1.30
	return 1.0


func set_weather(weather_name: String) -> void:
	if current_weather == weather_name:
		return
	current_weather = weather_name
	weather_changed.emit(current_weather)


func set_active_region(region_id: String) -> void:
	current_region_id = region_id
	if not visited_regions.has(region_id):
		visited_regions.append(region_id)
	region_changed.emit(region_id, get_current_region_name())


func request_region_travel(target_region_id: String, spawn_tag: String = "default") -> void:
	region_travel_requested.emit(target_region_id, spawn_tag)


func collect_note(note_id: String, title: String, body: String) -> bool:
	for existing in collected_notes:
		if str(existing.get("note_id", "")) == note_id:
			notify("%s: Already logged in Journal [J]." % title, "info")
			return false
	collected_notes.append({
		"note_id": note_id,
		"title": title,
		"body": body,
		"day": TimeManager.current_day,
	})
	note_collected.emit(note_id, title, body)
	notify("Journal Updated [J]: %s" % title, "loot")
	return true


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
	current_region_id = "01_greenfield_village"
	current_weather = "Clear"
	discovered_locations.clear()
	visited_regions = ["01_greenfield_village"]
	collected_notes.clear()
	cached_player_stats.clear()
	is_player_flashlight_on = false
	is_player_crouching = false
	is_player_indoors = false
	watchtower_active = false
	horde_active = false
	nights_survived = 0
	completed_ending_id = ""
	InventoryManager.reset_inventory()
	TimeManager.reset_clock()
	set_state(GameState.PLAYING)


func serialize() -> Dictionary:
	return {
		"current_region_id": current_region_id,
		"current_weather": current_weather,
		"discovered_locations": discovered_locations.duplicate(),
		"visited_regions": visited_regions.duplicate(),
		"collected_notes": collected_notes.duplicate(true),
		"is_player_flashlight_on": is_player_flashlight_on,
		"completed_ending_id": completed_ending_id,
		"difficulty_mode": difficulty_mode,
		"nights_survived": nights_survived,
	}


func deserialize(data: Dictionary) -> void:
	current_region_id = str(data.get("current_region_id", "01_greenfield_village"))
	current_weather = str(data.get("current_weather", "Clear"))
	is_player_flashlight_on = bool(data.get("is_player_flashlight_on", false))
	completed_ending_id = str(data.get("completed_ending_id", ""))
	difficulty_mode = str(data.get("difficulty_mode", "Survivor"))
	nights_survived = int(data.get("nights_survived", 0))
	is_player_crouching = false
	is_player_indoors = false
	watchtower_active = false
	horde_active = false
	discovered_locations.clear()
	var raw_locs = data.get("discovered_locations", [])
	if raw_locs is Array:
		for loc in raw_locs:
			discovered_locations.append(str(loc))
	visited_regions.clear()
	var raw_reg = data.get("visited_regions", ["01_greenfield_village"])
	if raw_reg is Array:
		for r in raw_reg:
			visited_regions.append(str(r))
	collected_notes.clear()
	var raw_notes = data.get("collected_notes", [])
	if raw_notes is Array:
		for n in raw_notes:
			if n is Dictionary:
				collected_notes.append(n.duplicate(true))
