class_name InteractionPrompt
extends PanelContainer
## Floating Overgrown-Twilight prompt anchored above the active world Interactable.

@onready var prompt_label: Label = $PromptLabel

var _target: Interactable = null


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_target(interactable: Interactable) -> void:
	_target = interactable
	if _target == null or not is_instance_valid(_target):
		visible = false
		return
	prompt_label.text = _target.get_prompt_text()
	visible = true
	_update_screen_position()


func _process(_delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		visible = false
		return
	prompt_label.text = _target.get_prompt_text()
	_update_screen_position()


func _update_screen_position() -> void:
	var world_pos := _target.get_prompt_world_position()
	var canvas_xform := get_viewport().get_canvas_transform()
	var screen_pos := canvas_xform * world_pos
	position = Vector2(roundf(screen_pos.x - size.x * 0.5), roundf(screen_pos.y - size.y))
