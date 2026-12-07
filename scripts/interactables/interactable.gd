class_name Interactable
extends Area2D
## Base interaction component for world props, containers, doors, pickups, and resource nodes.

signal interacted(actor: Node)

@export var entity_id: String = ""
@export var display_name: String = "Object"
@export var prompt_action: String = "Inspect"
@export var prompt_offset: Vector2 = Vector2(0, -48)
@export var interaction_enabled: bool = true

var _is_highlighted: bool = false


func _ready() -> void:
	collision_layer = 8  # Layer 4: interactables
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_actor: Node) -> bool:
	return interaction_enabled


func requires_hold_to_interact() -> bool:
	return false


func get_hold_progress() -> float:
	return 0.0


func advance_hold_interact(_actor: Node, _delta: float) -> void:
	pass


func cancel_hold_interact() -> void:
	pass


func get_prompt_text() -> String:
	return "[E] %s %s" % [prompt_action, display_name]


func get_prompt_world_position() -> Vector2:
	return global_position + prompt_offset


func set_highlighted(highlighted: bool) -> void:
	if _is_highlighted == highlighted:
		return
	_is_highlighted = highlighted
	_on_highlight_changed(highlighted)


func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	_on_interact(actor)
	interacted.emit(actor)


func _on_interact(_actor: Node) -> void:
	pass


func _on_highlight_changed(_highlighted: bool) -> void:
	pass
