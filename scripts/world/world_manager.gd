@tool
class_name WorldManager
extends Node2D
## Orchestrates isometric TileMapLayers, runtime NavigationRegion2D obstacle baking,
## world item pickup spawning, camera bounds, full region state snapshots, and debug tools.

const ITEM_PICKUP_SCENE: PackedScene = preload("res://scenes/interactables/item_pickup.tscn")

const TILE_GRASS := Vector2i(0, 0)
const TILE_OVERGROWN := Vector2i(1, 0)
const TILE_DIRT := Vector2i(2, 0)
const TILE_ASPHALT := Vector2i(3, 0)
const TILE_WOOD := Vector2i(0, 1)
const TILE_CONCRETE := Vector2i(1, 1)
const TILE_FOREST_MOSS := Vector2i(2, 1)
const TILE_PUDDLE := Vector2i(3, 1)

const MAP_HALF_COLS: int = 11
const MAP_HALF_ROWS: int = 24
const NAV_HALF_EXTENT := Vector2(640.0, 390.0)

@onready var nav_region: NavigationRegion2D = $NavigationRegion2D
@onready var ground_layer: TileMapLayer = $NavigationRegion2D/GroundLayer
@onready var road_layer: TileMapLayer = $NavigationRegion2D/RoadLayer
@onready var resources_container: Node2D = $NavigationRegion2D/YSortEntities/Resources
@onready var structures_container: Node2D = get_node_or_null("NavigationRegion2D/YSortEntities/Structures") as Node2D
@onready var enemies_container: Node2D = get_node_or_null("NavigationRegion2D/YSortEntities/Enemies") as Node2D
@onready var player: PlayerController = $NavigationRegion2D/YSortEntities/Player
@onready var abandoned_house: Node2D = get_node_or_null("NavigationRegion2D/YSortEntities/Buildings/AbandonedHouse") as Node2D

var debug_enabled: bool = false
var killed_enemy_ids: Array[String] = []
var _nav_rebake_pending: bool = false


func _ready() -> void:
	_paint_greenfield_village()
	if Engine.is_editor_hint():
		return

	add_to_group("world_manager")
	_setup_camera_bounds()
	_connect_world_interactables()
	_connect_enemy_signals()
	if not InventoryManager.drop_requested.is_connected(_on_inventory_drop_requested):
		InventoryManager.drop_requested.connect(_on_inventory_drop_requested)
	call_deferred("_initialize_navigation")


func rebake_navigation() -> void:
	if Engine.is_editor_hint() or nav_region == null or _nav_rebake_pending:
		return
	_nav_rebake_pending = true
	call_deferred("_bake_nav_deferred")


func _exit_tree() -> void:
	_nav_rebake_pending = false
	if InventoryManager != null and InventoryManager.drop_requested.is_connected(_on_inventory_drop_requested):
		InventoryManager.drop_requested.disconnect(_on_inventory_drop_requested)


func spawn_item_pickup(item_id: String, quantity: int, durability: int, world_pos: Vector2) -> void:
	if Engine.is_editor_hint() or resources_container == null or ITEM_PICKUP_SCENE == null:
		return
	var pickup := ITEM_PICKUP_SCENE.instantiate() as ItemPickup
	if pickup == null:
		return
	pickup.position = resources_container.to_local(world_pos)
	resources_container.add_child(pickup)
	pickup.configure(item_id, quantity, durability)


func toggle_debug() -> bool:
	debug_enabled = not debug_enabled
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is ZombieController:
			(node as ZombieController).set_debug_draw(debug_enabled)
	return debug_enabled


func get_player_interaction() -> PlayerInteraction:
	if player != null:
		return player.interaction
	return null


func get_structures_container() -> Node2D:
	return structures_container if structures_container != null else resources_container


func get_nearby_crafting_stations(world_pos: Vector2, radius: float = 125.0) -> Array[String]:
	var found: Array[String] = []
	var radius_sq := radius * radius
	for node in get_tree().get_nodes_in_group("crafting_stations"):
		if node is PlaceableStructure:
			var ps := node as PlaceableStructure
			if ps is CampfireStructure and not (ps as CampfireStructure).is_lit:
				continue
			if not ps.crafting_station_tag.is_empty() and ps.global_position.distance_squared_to(world_pos) <= radius_sq:
				if not found.has(ps.crafting_station_tag):
					found.append(ps.crafting_station_tag)
	return found


func get_player_stats() -> PlayerStats:
	if player != null:
		return player.stats
	return null


func apply_spawn_tag(spawn_tag: String) -> void:
	if player == null:
		return
	match spawn_tag:
		"from_woods":
			player.position = Vector2(448, 152)
		"from_greenfield":
			player.position = Vector2(-410, 0)
		"from_ashford":
			player.position = Vector2(415, 0)
		"from_woods_east":
			player.position = Vector2(-420, 80)
		"from_ironworks":
			player.position = Vector2(420, 80)
		"from_ashford_east":
			player.position = Vector2(-420, 80)
		"from_blackridge":
			player.position = Vector2(420, -80)
		"from_ironworks_east":
			player.position = Vector2(-420, 120)


func capture_snapshot() -> Dictionary:
	var res_map: Dictionary = {}
	var cont_map: Dictionary = {}
	var pickups_arr: Array[Dictionary] = []

	if resources_container != null:
		for child in resources_container.get_children():
			if child is ItemPickup:
				var pk := child as ItemPickup
				pickups_arr.append({
					"item_id": pk.item_id,
					"quantity": pk.quantity,
					"durability": pk.durability,
					"position": [snappedf(pk.global_position.x, 0.1), snappedf(pk.global_position.y, 0.1)],
				})
				continue
			var zone := child.get_node_or_null("InteractZone")
			if zone is ResourceNode:
				var rn := zone as ResourceNode
				if not rn.entity_id.is_empty():
					res_map[rn.entity_id] = {
						"remaining_hits": rn.remaining_hits,
						"is_depleted": rn.is_depleted,
					}
			elif zone is LootContainer:
				var lc := zone as LootContainer
				if not lc.entity_id.is_empty():
					cont_map[lc.entity_id] = lc.serialize()

	var doors_map: Dictionary = {}
	if abandoned_house != null and abandoned_house.has_method("get_door_interactable"):
		var d_int: Interactable = abandoned_house.call("get_door_interactable") as Interactable
		if d_int != null and d_int.has_method("set_open_state"):
			doors_map[str(d_int.entity_id)] = bool(d_int.is_open)

	var structs_arr: Array[Dictionary] = []
	var sc := get_structures_container()
	if sc != null:
		for child in sc.get_children():
			if child is PlaceableStructure:
				structs_arr.append((child as PlaceableStructure).serialize())

	return {
		"resources": res_map,
		"containers": cont_map,
		"doors": doors_map,
		"killed_enemies": killed_enemy_ids.duplicate(),
		"placed_structures": structs_arr,
		"world_pickups": pickups_arr,
	}


func apply_snapshot(snapshot: Dictionary, structure_registry: Dictionary = {}) -> void:
	if snapshot.is_empty():
		return

	# 1. Restore resources & containers & clear stale pickups
	var res_map: Dictionary = snapshot.get("resources", {}) as Dictionary
	var cont_map: Dictionary = snapshot.get("containers", {}) as Dictionary
	if resources_container != null:
		for child in resources_container.get_children():
			if child is ItemPickup:
				child.queue_free()
				continue
			var zone := child.get_node_or_null("InteractZone")
			if zone is ResourceNode:
				var rn := zone as ResourceNode
				if res_map.has(rn.entity_id) and res_map[rn.entity_id] is Dictionary:
					var rd: Dictionary = res_map[rn.entity_id] as Dictionary
					rn.remaining_hits = int(rd.get("remaining_hits", rn.max_hits))
					rn.set_depleted_state(bool(rd.get("is_depleted", false)))
			elif zone is LootContainer:
				var lc := zone as LootContainer
				if cont_map.has(lc.entity_id) and cont_map[lc.entity_id] is Dictionary:
					lc.deserialize(cont_map[lc.entity_id] as Dictionary)

	# 2. Restore doors
	var doors_map: Dictionary = snapshot.get("doors", {}) as Dictionary
	if abandoned_house != null and abandoned_house.has_method("get_door_interactable"):
		var d_int: Interactable = abandoned_house.call("get_door_interactable") as Interactable
		if d_int != null and d_int.has_method("set_open_state") and doors_map.has(str(d_int.entity_id)):
			d_int.call("set_open_state", bool(doors_map[str(d_int.entity_id)]))

	# 3. Remove killed enemies
	killed_enemy_ids.clear()
	var raw_killed = snapshot.get("killed_enemies", [])
	if raw_killed is Array:
		for eid in raw_killed:
			killed_enemy_ids.append(str(eid))
	if enemies_container != null:
		for child in enemies_container.get_children():
			if child is ZombieController:
				var z := child as ZombieController
				if killed_enemy_ids.has(z.entity_id):
					z.queue_free()

	# 4. Restore player-placed structures
	var sc := get_structures_container()
	if sc != null:
		for child in sc.get_children():
			if child is PlaceableStructure:
				child.queue_free()
		var raw_structs = snapshot.get("placed_structures", [])
		if raw_structs is Array:
			for s_entry in raw_structs:
				if not (s_entry is Dictionary):
					continue
				var sd: Dictionary = s_entry as Dictionary
				var sid := str(sd.get("structure_id", ""))
				var s_data: StructureData = structure_registry.get(sid, null) as StructureData
				if s_data == null or s_data.scene_path.is_empty():
					continue
				var packed := ResourceLoader.load(s_data.scene_path) as PackedScene
				if packed == null:
					continue
				var inst := packed.instantiate() as PlaceableStructure
				if inst == null:
					continue
				var pos_arr = sd.get("position", [0.0, 0.0])
				if pos_arr is Array and pos_arr.size() >= 2:
					inst.position = sc.to_local(Vector2(float(pos_arr[0]), float(pos_arr[1])))
				sc.add_child(inst)
				inst.deserialize(sd)

	# 5. Respawn dropped world pickups
	var raw_pickups = snapshot.get("world_pickups", [])
	if raw_pickups is Array:
		for p_entry in raw_pickups:
			if not (p_entry is Dictionary):
				continue
			var pd: Dictionary = p_entry as Dictionary
			var pos_arr = pd.get("position", [0.0, 0.0])
			var wpos := Vector2(float(pos_arr[0]), float(pos_arr[1])) if (pos_arr is Array and pos_arr.size() >= 2) else Vector2.ZERO
			spawn_item_pickup(str(pd.get("item_id", "")), int(pd.get("quantity", 1)), int(pd.get("durability", -1)), wpos)

	rebake_navigation()


func _connect_enemy_signals() -> void:
	if enemies_container == null:
		return
	for child in enemies_container.get_children():
		if child is ZombieController:
			var z := child as ZombieController
			if not z.died.is_connected(_on_enemy_died):
				z.died.connect(_on_enemy_died)


func _on_enemy_died(eid: String, _pos: Vector2) -> void:
	if not eid.is_empty() and not killed_enemy_ids.has(eid):
		killed_enemy_ids.append(eid)


func _on_inventory_drop_requested(item_id: String, quantity: int, durability: int) -> void:
	var drop_origin := player.global_position if player != null else Vector2.ZERO
	var jitter := Vector2(randf_range(-16.0, 16.0), randf_range(8.0, 18.0))
	spawn_item_pickup(item_id, quantity, durability, drop_origin + jitter)
	var data := InventoryManager.get_item_data(item_id)
	if data != null:
		GameManager.notify("Dropped %s x%d." % [data.display_name, quantity], "info")


func _paint_greenfield_village() -> void:
	if ground_layer == null or road_layer == null:
		return
	ground_layer.clear()
	road_layer.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 202604

	for y in range(-MAP_HALF_ROWS, MAP_HALF_ROWS + 1):
		for x in range(-MAP_HALF_COLS, MAP_HALF_COLS + 1):
			var cell := Vector2i(x, y)
			var edge_dist := maxi(absi(x) - (MAP_HALF_COLS - 3), absi(y) - (MAP_HALF_ROWS - 5))
			var r := rng.randf()

			var ground_tile := TILE_GRASS
			if edge_dist >= 0:
				ground_tile = TILE_FOREST_MOSS if r < 0.72 else TILE_OVERGROWN
			elif r < 0.34:
				ground_tile = TILE_OVERGROWN
			elif r > 0.965:
				ground_tile = TILE_PUDDLE

			if absi(x) <= 1 and y >= 0 and y <= 8:
				ground_tile = TILE_DIRT

			if x >= -2 and x <= 2 and y >= -10 and y <= 0:
				ground_tile = TILE_CONCRETE

			ground_layer.set_cell(cell, 0, ground_tile)

			if y >= 8 and y <= 12:
				road_layer.set_cell(cell, 0, TILE_ASPHALT)


func _setup_camera_bounds() -> void:
	if player == null:
		return
	player.set_camera_bounds(Rect2i(-620, -370, 1240, 740))


func _connect_world_interactables() -> void:
	if abandoned_house != null and abandoned_house.has_method("get_door_interactable"):
		var door_interact: Interactable = abandoned_house.call("get_door_interactable") as Interactable
		if door_interact != null and door_interact.has_signal("door_toggled"):
			door_interact.connect("door_toggled", _on_door_toggled)


func _on_door_toggled(_is_open: bool) -> void:
	rebake_navigation()


func _initialize_navigation() -> void:
	if nav_region == null:
		return
	var nav_poly := NavigationPolygon.new()
	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1
	nav_poly.source_geometry_mode = NavigationPolygon.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_poly.agent_radius = 13.0
	nav_poly.add_outline(PackedVector2Array([
		Vector2(-NAV_HALF_EXTENT.x, -NAV_HALF_EXTENT.y),
		Vector2(NAV_HALF_EXTENT.x, -NAV_HALF_EXTENT.y),
		Vector2(NAV_HALF_EXTENT.x, NAV_HALF_EXTENT.y),
		Vector2(-NAV_HALF_EXTENT.x, NAV_HALF_EXTENT.y),
	]))
	nav_region.navigation_polygon = nav_poly
	_bake_nav_deferred()


func _bake_nav_deferred() -> void:
	if not is_inside_tree() or nav_region == null or nav_region.navigation_polygon == null:
		_nav_rebake_pending = false
		return
	await get_tree().physics_frame
	_nav_rebake_pending = false
	if is_inside_tree() and is_instance_valid(nav_region) and nav_region.navigation_polygon != null:
		nav_region.bake_navigation_polygon(false)
