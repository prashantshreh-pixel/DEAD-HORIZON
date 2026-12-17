class_name MiniMapUI
extends Control
## Crisp 10Hz tactical corner radar showing region bounds, player heading,
## safehouse structures, portals, friendly NPCs, wildlife, and nearby infected.

const WORLD_HALF := Vector2(640.0, 390.0)
const BASE_RADAR_RADIUS: float = 285.0
const WATCHTOWER_RADAR_RADIUS: float = 560.0

const COL_BG := Color(0.06, 0.08, 0.09, 0.90)
const COL_GRID := Color(0.24, 0.30, 0.33, 0.32)
const COL_BORDER := Color(0.79, 0.53, 0.26, 0.78)
const COL_STRUCT := Color(0.88, 0.64, 0.32, 0.95)
const COL_NPC := Color(0.42, 0.85, 0.55, 1.0)
const COL_ENEMY := Color(0.90, 0.30, 0.28, 0.95)
const COL_DEER := Color(0.82, 0.76, 0.58, 0.85)
const COL_PLAYER := Color(0.96, 0.95, 0.90, 1.0)
const COL_RADAR_RING := Color(0.45, 0.75, 0.88, 0.26)

var _accum: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(156, 102)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not visible:
		return
	_accum += delta
	if _accum >= 0.10:
		_accum = 0.0
		queue_redraw()


func _world_to_map(wpos: Vector2) -> Vector2:
	var nx := clampf((wpos.x + WORLD_HALF.x) / (WORLD_HALF.x * 2.0), 0.03, 0.97)
	var ny := clampf((wpos.y + WORLD_HALF.y) / (WORLD_HALF.y * 2.0), 0.04, 0.96)
	return Vector2(nx * size.x, ny * size.y)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, COL_BG, true)
	# Subtle radar grid lines
	draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), COL_GRID, 1.0)
	draw_line(Vector2(0.0, size.y * 0.5), Vector2(size.x, size.y * 0.5), COL_GRID, 1.0)

	var player := GameManager.active_player
	var player_pos := player.global_position if (player != null and is_instance_valid(player)) else Vector2.ZERO
	var radar_r := WATCHTOWER_RADAR_RADIUS if GameManager.watchtower_active else BASE_RADAR_RADIUS
	var radar_r_sq := radar_r * radar_r

	# Placed safehouse structures
	for node in get_tree().get_nodes_in_group("placed_structures"):
		if node is Node2D and is_instance_valid(node):
			var mp := _world_to_map((node as Node2D).global_position)
			draw_rect(Rect2(mp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), COL_STRUCT, true)

	# Friendly NPCs
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is Node2D and is_instance_valid(node):
			var mp := _world_to_map((node as Node2D).global_position)
			draw_circle(mp, 3.0, COL_NPC)

	# Wildlife Deer
	for node in get_tree().get_nodes_in_group("wildlife"):
		if node is Node2D and is_instance_valid(node):
			var wp := (node as Node2D).global_position
			if wp.distance_squared_to(player_pos) <= radar_r_sq:
				draw_circle(_world_to_map(wp), 2.0, COL_DEER)

	# Nearby Infected within radar radius
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is ZombieController and is_instance_valid(node):
			var z := node as ZombieController
			if z.is_dead:
				continue
			if z.global_position.distance_squared_to(player_pos) <= radar_r_sq:
				draw_circle(_world_to_map(z.global_position), 2.5, COL_ENEMY)

	# Player position + heading dot + radar circle
	if player != null and is_instance_valid(player):
		var pm := _world_to_map(player_pos)
		var ring_px := (radar_r / (WORLD_HALF.x * 2.0)) * size.x
		draw_arc(pm, minf(ring_px, size.x * 0.48), 0.0, TAU, 28, COL_RADAR_RING, 1.0)
		draw_circle(pm, 3.2, COL_PLAYER)
		if player is PlayerController:
			var dir := (player as PlayerController).facing_direction.normalized()
			draw_line(pm, pm + dir * 7.0, COL_BORDER, 1.8)

	draw_rect(rect, COL_BORDER, false, 1.5)
