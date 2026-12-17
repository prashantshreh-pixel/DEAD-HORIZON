extends Node
## Main scene orchestrating interconnected Regions, multi-region Save/Load persistence,
## Lighting & Weather, Quests, Crafting, Base Building, HUD, Modals, PauseMenu & DeathScreen.

@onready var world_container: Node2D = $WorldContainer
@onready var building_system: BuildingSystem = $BuildingSystem
@onready var lighting_controller: LightingController = $LightingController
@onready var weather_manager: WeatherManager = $WeatherManager
@onready var quest_system: QuestSystem = $QuestSystem
@onready var crafting_system: CraftingSystem = $CraftingSystem
@onready var hud: CanvasLayer = $PrototypeHUD
@onready var inventory_ui: CanvasLayer = $InventoryUI
@onready var crafting_ui: CanvasLayer = $CraftingUI
@onready var container_ui: CanvasLayer = $ContainerUI
@onready var journal_ui: CanvasLayer = $JournalUI
@onready var world_map_ui: CanvasLayer = $WorldMapUI
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var atmosphere_controller: AtmosphereController = $AtmosphereController
@onready var horde_manager: HordeManager = $HordeManager
@onready var death_screen: CanvasLayer = $DeathScreen
@onready var ending_screen: CanvasLayer = $EndingScreen
@onready var trade_ui: CanvasLayer = $TradeUI

var _active_world: WorldManager = null
var _region_snapshots: Dictionary = {}
var _debug_enabled: bool = false


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.PLAYING)
	TimeManager.time_scale = 1.0
	TimeManager.is_running = true

	hud.call("bind_quest_system", quest_system)
	journal_ui.call("bind_quest_system", quest_system)
	crafting_ui.call("bind_crafting_system", crafting_system)

	GameManager.container_open_requested.connect(_on_container_open_requested)
	GameManager.region_travel_requested.connect(_on_region_travel_requested)
	GameManager.crafting_open_requested.connect(_on_crafting_open_requested)
	GameManager.finale_requested.connect(_on_finale_requested)
	GameManager.trade_open_requested.connect(_on_trade_open_requested)
	GameManager.flare_deployed.connect(_on_flare_deployed)
	ending_screen.connect("main_menu_requested", _on_return_to_main_menu)
	InventoryManager.placement_requested.connect(_on_placement_requested)
	building_system.placement_state_changed.connect(_on_placement_state_changed)

	pause_menu.connect("save_requested", _on_pause_save_requested)
	pause_menu.connect("load_requested", _on_load_save_requested)
	pause_menu.connect("main_menu_requested", _on_return_to_main_menu)
	death_screen.connect("restart_requested", _on_restart_requested)
	death_screen.connect("load_save_requested", _on_load_save_requested)

	if GameManager.should_load_save_on_start and SaveManager.has_save():
		GameManager.should_load_save_on_start = false
		_load_saved_game()
	else:
		GameManager.should_load_save_on_start = false
		if InventoryManager.get_current_weight() <= 0.0:
			_grant_starter_supplies()
		_load_region("01_greenfield_village", "default", false)
		GameManager.notify("Welcome to Greenfield Village. Press [Esc] to Pause/Save or [F5] to Quick Save.", "info")

	AudioManager.start_world_ambience()


func _grant_starter_supplies() -> void:
	InventoryManager.add_item("bandage", 1)
	InventoryManager.add_item("water_bottle", 1)
	InventoryManager.add_item("canned_food", 1)
	if InventoryManager.get_equipped_item_data("Secondary") == null:
		InventoryManager.set_equipment_slot("Secondary", {"item_id": "flashlight", "quantity": 1, "durability": 0})


func save_current_game(slot_name: String = SaveManager.DEFAULT_SLOT) -> bool:
	if _active_world != null and is_instance_valid(_active_world):
		_region_snapshots[GameManager.current_region_id] = _active_world.capture_snapshot()

	var player_snap: Dictionary = {}
	if _active_world != null and _active_world.player != null:
		var p := _active_world.player
		player_snap["position"] = [snappedf(p.global_position.x, 0.1), snappedf(p.global_position.y, 0.1)]
		if p.stats != null:
			player_snap["stats"] = p.stats.serialize()

	var ok := SaveManager.save_game(
		{"regions": _region_snapshots.duplicate(true)},
		player_snap,
		quest_system.serialize(),
		slot_name
	)
	if ok:
		GameManager.notify("Game Saved (%s)." % TimeManager.get_day_time_label(), "loot")
	else:
		GameManager.notify("Failed to save game!", "warning")
	return ok


func _load_saved_game(slot_name: String = SaveManager.DEFAULT_SLOT) -> bool:
	var loaded := SaveManager.load_game(slot_name)
	if loaded.is_empty():
		return false

	_region_snapshots.clear()
	var world_d: Dictionary = loaded.get("world", {}) as Dictionary
	var raw_regions = world_d.get("regions", {})
	if raw_regions is Dictionary:
		_region_snapshots = (raw_regions as Dictionary).duplicate(true)

	var quests_d = loaded.get("quests", {})
	if quests_d is Dictionary and not (quests_d as Dictionary).is_empty():
		quest_system.deserialize(quests_d as Dictionary)

	var player_d: Dictionary = loaded.get("player", {}) as Dictionary
	var stats_d = player_d.get("stats", {})
	if stats_d is Dictionary:
		GameManager.cached_player_stats = (stats_d as Dictionary).duplicate(true)

	GameManager.set_state(GameManager.GameState.PLAYING)
	_load_region(GameManager.current_region_id, "saved", false)

	if _active_world != null and _active_world.player != null:
		var pos_arr = player_d.get("position", [])
		if pos_arr is Array and pos_arr.size() >= 2:
			_active_world.player.global_position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
		if _active_world.player.stats != null and stats_d is Dictionary:
			_active_world.player.stats.deserialize(stats_d as Dictionary)

	AudioManager.start_world_ambience()
	GameManager.notify("Loaded Saved Game — %s." % TimeManager.get_day_time_label(), "loot")
	return true


func _load_region(region_id: String, spawn_tag: String, save_outgoing_snapshot: bool = true) -> void:
	var reg := GameManager.get_region_data(region_id)
	if reg == null or not reg.is_playable_now or reg.scene_path.is_empty():
		GameManager.notify("That route is currently impassable.", "warning")
		return

	if _active_world != null and is_instance_valid(_active_world):
		if save_outgoing_snapshot:
			_region_snapshots[GameManager.current_region_id] = _active_world.capture_snapshot()
			var old_stats := _active_world.get_player_stats()
			if old_stats != null:
				GameManager.cached_player_stats = old_stats.serialize()
		_active_world.queue_free()
		_active_world = null

	var packed := ResourceLoader.load(reg.scene_path) as PackedScene
	if packed == null:
		GameManager.notify("Failed to load region: %s" % reg.display_name, "warning")
		return

	var next_world := packed.instantiate() as WorldManager
	world_container.add_child(next_world)
	_active_world = next_world

	if _region_snapshots.has(region_id) and _region_snapshots[region_id] is Dictionary:
		_active_world.apply_snapshot(_region_snapshots[region_id] as Dictionary, building_system.structure_registry)

	if spawn_tag != "saved":
		_active_world.apply_spawn_tag(spawn_tag)

	if _debug_enabled:
		_active_world.toggle_debug()

	GameManager.set_active_region(region_id)
	_bind_world_signals(_active_world)
	if spawn_tag != "saved":
		GameManager.notify("Entered %s" % reg.display_name, "info")


func _bind_world_signals(world: WorldManager) -> void:
	if world == null:
		return
	hud.call("bind_player_interaction", world.get_player_interaction())
	var stats := world.get_player_stats()
	hud.call("bind_player_stats", stats)
	if atmosphere_controller != null:
		atmosphere_controller.bind_player_stats(stats)
	if horde_manager != null:
		horde_manager.bind_world(world)
	if stats != null and not stats.player_died.is_connected(_on_player_died):
		stats.player_died.connect(_on_player_died)


func _on_region_travel_requested(target_region_id: String, spawn_tag: String) -> void:
	building_system.cancel_placement()
	_close_all_modals()
	call_deferred("_load_region", target_region_id, spawn_tag, true)


func _on_finale_requested() -> void:
	building_system.cancel_placement()
	_close_all_modals()
	ending_screen.call("open_finale")


func _on_trade_open_requested(npc: Node) -> void:
	if npc is NPCSurvivor:
		building_system.cancel_placement()
		_close_all_modals()
		trade_ui.call("open_trade", npc)


func _on_flare_deployed(world_pos: Vector2) -> void:
	if _active_world == null or not is_instance_valid(_active_world):
		return
	var flare := FlareDecoy.new()
	flare.global_position = world_pos
	_active_world.add_child(flare)


func _on_player_died(cause: String) -> void:
	building_system.cancel_placement()
	_close_all_modals()
	death_screen.call("show_death", cause)


func _on_restart_requested() -> void:
	_region_snapshots.clear()
	GameManager.reset_run()
	_grant_starter_supplies()
	quest_system.reset_quests()
	_load_region("01_greenfield_village", "default", false)
	AudioManager.start_world_ambience()


func _on_pause_save_requested() -> void:
	var ok := save_current_game()
	pause_menu.call("show_save_feedback", ok)


func _on_load_save_requested() -> void:
	if not _load_saved_game():
		_on_restart_requested()


func _on_return_to_main_menu() -> void:
	AudioManager.stop_ambience()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _on_placement_requested(item_data: ItemData, _slot_idx: int) -> void:
	_close_all_modals()
	building_system.begin_placement(item_data)


func _on_placement_state_changed(active: bool, structure_name: String) -> void:
	GameManager.is_placing_structure = active
	hud.call("set_placement_banner", active, structure_name)


func _on_crafting_open_requested(extra_stations: Array[String]) -> void:
	building_system.cancel_placement()
	_close_all_modals()
	var stations := _collect_available_stations()
	for st in extra_stations:
		if not stations.has(st):
			stations.append(st)
	crafting_ui.call("open_crafting", stations)


func _collect_available_stations() -> Array[String]:
	if _active_world != null and GameManager.active_player != null:
		return _active_world.get_nearby_crafting_stations(GameManager.active_player.global_position)
	return []


func _on_container_open_requested(container: Node) -> void:
	if container is LootContainer:
		_close_all_modals()
		container_ui.call("open_container", container)


func _close_all_modals() -> bool:
	var closed_any := false
	if container_ui.visible:
		container_ui.call("close_container")
		closed_any = true
	if inventory_ui.visible:
		inventory_ui.call("close_inventory")
		closed_any = true
	if crafting_ui.visible:
		crafting_ui.call("close_crafting")
		closed_any = true
	if journal_ui.visible:
		journal_ui.call("close_journal")
		closed_any = true
	if world_map_ui.visible:
		world_map_ui.call("close_map")
		closed_any = true
	if ending_screen.visible:
		ending_screen.call("close_finale")
		closed_any = true
	if trade_ui.visible:
		trade_ui.call("close_trade")
		closed_any = true
	return closed_any


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.current_state == GameManager.GameState.DEAD or GameManager.current_state == GameManager.GameState.PAUSED:
		return

	if event.is_action_pressed("pause"):
		if building_system.is_placing:
			building_system.cancel_placement()
			get_viewport().set_input_as_handled()
			return
		if _close_all_modals():
			get_viewport().set_input_as_handled()
			return
		pause_menu.call("open_pause")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact") and container_ui.visible:
		container_ui.call("close_container")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory") or event.is_action_pressed("toggle_status"):
		var was_open := inventory_ui.visible
		_close_all_modals()
		if not was_open:
			inventory_ui.call("open_inventory")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_crafting"):
		var was_open := crafting_ui.visible
		_close_all_modals()
		building_system.cancel_placement()
		if not was_open:
			crafting_ui.call("open_crafting", _collect_available_stations())
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_journal"):
		var was_open := journal_ui.visible
		_close_all_modals()
		if not was_open:
			journal_ui.call("open_journal")
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_map"):
		var was_open := world_map_ui.visible
		_close_all_modals()
		if not was_open:
			world_map_ui.call("open_map")
		get_viewport().set_input_as_handled()
		return

	if GameManager.is_gameplay_active():
		for i in range(InventoryManager.QUICKBAR_SIZE):
			if event.is_action_pressed("hotbar_%d" % (i + 1)):
				InventoryManager.activate_quickbar(i)
				get_viewport().set_input_as_handled()
				return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_F3 and _active_world != null:
			_debug_enabled = _active_world.toggle_debug()
			hud.call("set_debug_status", _debug_enabled)
			get_viewport().set_input_as_handled()
		elif key_ev.keycode == KEY_F4 and weather_manager != null:
			weather_manager.cycle_weather()
			get_viewport().set_input_as_handled()
		elif key_ev.keycode == KEY_F5 and GameManager.is_gameplay_active():
			save_current_game()
			get_viewport().set_input_as_handled()
		elif key_ev.keycode == KEY_F6:
			TimeManager.advance_hours(3.0)
			GameManager.notify("Skipped +3 hours -> %s" % TimeManager.get_day_time_label(), "info")
			get_viewport().set_input_as_handled()
		elif key_ev.keycode == KEY_F7 and horde_manager != null and GameManager.is_gameplay_active():
			horde_manager.trigger_horde()
			get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if GameManager != null:
		if GameManager.container_open_requested.is_connected(_on_container_open_requested):
			GameManager.container_open_requested.disconnect(_on_container_open_requested)
		if GameManager.region_travel_requested.is_connected(_on_region_travel_requested):
			GameManager.region_travel_requested.disconnect(_on_region_travel_requested)
		if GameManager.crafting_open_requested.is_connected(_on_crafting_open_requested):
			GameManager.crafting_open_requested.disconnect(_on_crafting_open_requested)
		if GameManager.finale_requested.is_connected(_on_finale_requested):
			GameManager.finale_requested.disconnect(_on_finale_requested)
		if GameManager.trade_open_requested.is_connected(_on_trade_open_requested):
			GameManager.trade_open_requested.disconnect(_on_trade_open_requested)
		if GameManager.flare_deployed.is_connected(_on_flare_deployed):
			GameManager.flare_deployed.disconnect(_on_flare_deployed)
	if InventoryManager != null and InventoryManager.placement_requested.is_connected(_on_placement_requested):
		InventoryManager.placement_requested.disconnect(_on_placement_requested)
	_region_snapshots.clear()
	_active_world = null
