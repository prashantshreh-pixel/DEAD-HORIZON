class_name PlaceableStructure
extends StaticBody2D
## Base class for player-built safehouse structures (Campfire, Storage Crate, Barricade, Workbench).

signal structure_destroyed(entity_id: String)

@export var structure_id: String = ""
@export var entity_id: String = ""
@export var max_health: float = 100.0
@export var crafting_station_tag: String = ""

var current_health: float = 100.0
var _flash_tween: Tween = null

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	add_to_group("placed_structures")
	if not crafting_station_tag.is_empty():
		add_to_group("crafting_stations")
	if entity_id.is_empty():
		entity_id = "%s_%d" % [structure_id, Time.get_ticks_msec()]
	current_health = max_health


func take_damage(amount: float) -> void:
	if amount <= 0.0 or current_health <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	_play_hit_flash()
	CombatSystem.spawn_floating_text(self, global_position, "-%d" % int(roundf(amount)), Color("#C98842"))
	_on_health_updated()
	if current_health <= 0.0:
		_destroy_structure()


func repair(amount: float) -> bool:
	if current_health >= max_health or amount <= 0.0:
		return false
	current_health = minf(max_health, current_health + amount)
	_on_health_updated()
	return true


func _on_health_updated() -> void:
	pass


func _play_hit_flash() -> void:
	if sprite == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.35, 0.75, 0.65, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.16)


func _exit_tree() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()


func _destroy_structure() -> void:
	GameManager.notify("A %s was destroyed!" % structure_id.replace("_", " ").capitalize(), "warning")
	structure_destroyed.emit(entity_id)
	collision_layer = 0
	get_tree().call_group("world_manager", "rebake_navigation")
	queue_free()


func serialize() -> Dictionary:
	return {
		"structure_id": structure_id,
		"entity_id": entity_id,
		"position": [snappedf(global_position.x, 0.1), snappedf(global_position.y, 0.1)],
		"health": snappedf(current_health, 0.1),
	}


func deserialize(data: Dictionary) -> void:
	entity_id = str(data.get("entity_id", entity_id))
	current_health = clampf(float(data.get("health", max_health)), 0.0, max_health)
	_on_health_updated()
