extends Interactable
## Openable building door that dynamically toggles physics collision, vision blocking, and navmesh.

signal door_toggled(is_open: bool)

@export var starts_open: bool = false

var is_open: bool = false

@onready var door_body: StaticBody2D = get_parent() as StaticBody2D
@onready var body_shape: CollisionShape2D = get_parent().get_node_or_null("DoorCollision") as CollisionShape2D
@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	super._ready()
	display_name = "Door"
	if entity_id.is_empty():
		entity_id = "greenfield_house_front_door"
	_apply_door_state(starts_open, false)


func get_prompt_text() -> String:
	return "[E] Close Door" if is_open else "[E] Open Door"


func set_open_state(open_state: bool) -> void:
	_apply_door_state(open_state, false)


func _on_interact(_actor: Node) -> void:
	_apply_door_state(not is_open, true)


func _apply_door_state(open_state: bool, notify_world: bool) -> void:
	is_open = open_state
	if body_shape != null:
		body_shape.set_deferred("disabled", is_open)
	if door_body != null:
		# Layer 1 (world_static) + Layer 7 (vision_blocker = 64) when closed
		door_body.collision_layer = 0 if is_open else 65
	if sprite != null:
		sprite.position = Vector2(18, 0) if is_open else Vector2.ZERO
		sprite.scale = Vector2(0.35, 1.0) if is_open else Vector2(1.4, 1.0)
		sprite.modulate = Color(0.85, 0.85, 0.85, 0.72) if is_open else Color.WHITE

	if notify_world:
		AudioManager.play_named_sfx_at("door_toggle", global_position, -5.0, 0.06)
		GameManager.emit_noise(global_position, 150.0, "door_toggle")
		door_toggled.emit(is_open)


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite == null:
		return
	if highlighted:
		sprite.modulate = Color(1.22, 1.15, 0.96, 0.95)
	else:
		sprite.modulate = Color(0.85, 0.85, 0.85, 0.72) if is_open else Color.WHITE
