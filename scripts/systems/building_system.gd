class_name BuildingSystem
extends Node2D
## Manages safehouse structure placement mode with translucent green/red ghost preview,
## 16px grid snapping, physics collision validation, and automatic NavigationRegion2D rebaking.

const STRUCTURES_DIR: String = "res://resources/structures"
const MAX_BUILD_DISTANCE: float = 165.0
const SNAP_GRID_SIZE: float = 16.0

signal placement_state_changed(active: bool, structure_name: String)
signal structure_placed(structure: Node2D)

## { structure_id: StructureData }
var structure_registry: Dictionary = {}

var is_placing: bool = false
var _active_item: ItemData = null
var _active_structure: StructureData = null
var _ghost_sprite: Sprite2D = null
var _is_valid_spot: bool = false
var _target_world_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	z_index = 30
	_load_structure_registry()
	_ghost_sprite = Sprite2D.new()
	_ghost_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ghost_sprite.visible = false
	add_child(_ghost_sprite)


func _load_structure_registry() -> void:
	structure_registry.clear()
	var dir := DirAccess.open(STRUCTURES_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var clean := fname.trim_suffix(".remap")
			if clean.ends_with(".tres") or clean.ends_with(".res"):
				var res := ResourceLoader.load(STRUCTURES_DIR.path_join(clean))
				if res is StructureData and not res.structure_id.is_empty():
					structure_registry[res.structure_id] = res
		fname = dir.get_next()
	dir.list_dir_end()


func begin_placement(item_data: ItemData) -> bool:
	if item_data == null or not item_data.is_placeable():
		return false
	var s_data: StructureData = structure_registry.get(item_data.placeable_structure_id, null) as StructureData
	if s_data == null or s_data.scene_path.is_empty():
		GameManager.notify("Structure blueprint not found.", "warning")
		return false

	_active_item = item_data
	_active_structure = s_data
	is_placing = true
	_ghost_sprite.texture = s_data.preview_texture if s_data.preview_texture != null else item_data.icon
	_ghost_sprite.offset = Vector2(0, -14)
	_ghost_sprite.visible = true
	placement_state_changed.emit(true, s_data.display_name)
	return true


func cancel_placement() -> void:
	if not is_placing:
		return
	is_placing = false
	_active_item = null
	_active_structure = null
	if _ghost_sprite != null:
		_ghost_sprite.visible = false
	placement_state_changed.emit(false, "")


func _process(_delta: float) -> void:
	if not is_placing:
		return
	if not GameManager.is_gameplay_active() or GameManager.active_player == null:
		cancel_placement()
		return

	var raw_mouse := get_global_mouse_position()
	var snapped_pos := Vector2(
		roundf(raw_mouse.x / SNAP_GRID_SIZE) * SNAP_GRID_SIZE,
		roundf(raw_mouse.y / SNAP_GRID_SIZE) * SNAP_GRID_SIZE
	)
	_target_world_pos = snapped_pos
	_ghost_sprite.global_position = snapped_pos
	_is_valid_spot = _validate_position(snapped_pos)
	_ghost_sprite.modulate = Color(0.45, 0.95, 0.52, 0.72) if _is_valid_spot else Color(0.95, 0.35, 0.35, 0.72)


func _unhandled_input(event: InputEvent) -> void:
	if not is_placing:
		return
	if event.is_action_pressed("alt_action") or event.is_action_pressed("pause"):
		cancel_placement()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("attack"):
		_try_confirm_placement()
		get_viewport().set_input_as_handled()


func _validate_position(world_pos: Vector2) -> bool:
	var player := GameManager.active_player
	if player == null:
		return false
	if player.global_position.distance_to(world_pos) > MAX_BUILD_DISTANCE:
		return false

	var space := get_world_2d().direct_space_state
	if space == null:
		return true
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 16.0
	query.shape = circle
	query.transform = Transform2D(0.0, world_pos)
	query.collision_mask = 7  # world_static (1) | player (2) | enemies (4)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return space.intersect_shape(query, 1).is_empty()


func _try_confirm_placement() -> void:
	if not _is_valid_spot or _active_item == null or _active_structure == null:
		GameManager.notify("Cannot place here — area blocked or too far.", "warning")
		return
	if not InventoryManager.has_item(_active_item.item_id, 1):
		cancel_placement()
		return

	var packed := ResourceLoader.load(_active_structure.scene_path) as PackedScene
	if packed == null:
		GameManager.notify("Failed to load structure scene.", "warning")
		cancel_placement()
		return

	var world_nodes := get_tree().get_nodes_in_group("world_manager")
	if world_nodes.is_empty() or not (world_nodes[0] is WorldManager):
		return
	var wm := world_nodes[0] as WorldManager
	var container := wm.get_structures_container()
	if container == null:
		return

	if not InventoryManager.remove_item(_active_item.item_id, 1):
		return

	var inst := packed.instantiate() as Node2D
	inst.position = container.to_local(_target_world_pos)
	container.add_child(inst)

	# Pop-in tactile scale tween
	inst.scale = Vector2(0.75, 0.75)
	var tw := inst.create_tween()
	tw.tween_property(inst, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_named_sfx_at("build_place", _target_world_pos, -4.0, 0.07)
	GameManager.emit_noise(_target_world_pos, 165.0, "build_structure")
	GameManager.notify("Placed %s." % _active_structure.display_name, "loot")
	wm.rebake_navigation()
	structure_placed.emit(inst)

	# Keep placing if Shift is held and player still has kits; otherwise finish cleanly
	if not Input.is_action_pressed("sprint") or not InventoryManager.has_item(_active_item.item_id, 1):
		cancel_placement()
