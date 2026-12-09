@tool
class_name WorldManager
extends Node2D
## Orchestrates the Greenfield Village isometric TileMapLayers, runtime NavigationRegion2D
## obstacle baking, world item pickup spawning, camera bounds, and debug visibility.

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
@onready var player: PlayerController = $NavigationRegion2D/YSortEntities/Player
@onready var abandoned_house: Node2D = get_node_or_null("NavigationRegion2D/YSortEntities/Buildings/AbandonedHouse") as Node2D

var debug_enabled: bool = false


func _ready() -> void:
	_paint_greenfield_village()
	if Engine.is_editor_hint():
		return

	add_to_group("world_manager")
	_setup_camera_bounds()
	_connect_world_interactables()
	if not InventoryManager.drop_requested.is_connected(_on_inventory_drop_requested):
		InventoryManager.drop_requested.connect(_on_inventory_drop_requested)
	call_deferred("_initialize_navigation")


func rebake_navigation() -> void:
	if Engine.is_editor_hint() or nav_region == null:
		return
	call_deferred("_bake_nav_deferred")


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
	for node in get_tree().get_nodes_in_group("crafting_stations"):
		if node is PlaceableStructure:
			var ps := node as PlaceableStructure
			if not ps.crafting_station_tag.is_empty() and ps.global_position.distance_to(world_pos) <= radius:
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
	if spawn_tag == "from_woods":
		player.position = Vector2(448, 152)
	elif spawn_tag == "from_greenfield":
		player.position = Vector2(-410, 0)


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
	nav_poly.parsed_collision_mask = 1  # Layer 1: world_static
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
	if nav_region == null or nav_region.navigation_polygon == null:
		return
	await get_tree().physics_frame
	if is_instance_valid(nav_region):
		nav_region.bake_navigation_polygon(false)
