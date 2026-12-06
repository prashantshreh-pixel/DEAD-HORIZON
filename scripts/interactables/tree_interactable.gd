extends Interactable
## Greenfield Village pine tree (Sprint 1 inspection/sway; Milestone 2 adds timed chopping).

@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D
var _sway_tween: Tween = null


func _ready() -> void:
	super._ready()
	if display_name == "Object":
		display_name = "Pine Tree"
	if prompt_action == "Inspect":
		prompt_action = "Check"


func _on_interact(_actor: Node) -> void:
	_play_shake()
	GameManager.emit_noise(global_position, 110.0, "tree_rustle")
	GameManager.notify("Sturdy pine tree — wood gathering unlocks in Milestone 2.", "info")


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.14, 1.14, 1.06, 1.0) if highlighted else Color.WHITE


func _play_shake() -> void:
	if sprite == null:
		return
	if _sway_tween != null and _sway_tween.is_valid():
		_sway_tween.kill()
	_sway_tween = create_tween()
	sprite.rotation_degrees = 0.0
	_sway_tween.tween_property(sprite, "rotation_degrees", 2.8, 0.06)
	_sway_tween.tween_property(sprite, "rotation_degrees", -2.2, 0.08)
	_sway_tween.tween_property(sprite, "rotation_degrees", 0.0, 0.07)
