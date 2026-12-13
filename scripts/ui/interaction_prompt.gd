class_name InteractionPrompt
extends PanelContainer
## Floating Overgrown-Twilight prompt anchored above the active world Interactable,
## with an integrated progress bar for timed hold-to-gather actions.

@onready var prompt_label: Label = $VBox/PromptLabel
@onready var gather_bar: ProgressBar = $VBox/GatherBar

var _target: Interactable = null
var _last_text: String = ""


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if gather_bar != null:
		gather_bar.visible = false
	set_process(false)


func set_target(interactable: Interactable) -> void:
	_target = interactable
	if _target == null or not is_instance_valid(_target):
		visible = false
		set_process(false)
		if gather_bar != null:
			gather_bar.visible = false
		return
	_update_label(_target.get_prompt_text())
	visible = true
	set_process(true)
	_update_screen_position()


func set_gather_progress(progress: float, active: bool) -> void:
	if gather_bar == null:
		return
	gather_bar.visible = active
	gather_bar.value = clampf(progress, 0.0, 1.0) * 100.0
	reset_size()


func _process(_delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		visible = false
		set_process(false)
		return
	_update_label(_target.get_prompt_text())
	_update_screen_position()


func _update_label(new_text: String) -> void:
	if new_text == _last_text:
		return
	_last_text = new_text
	prompt_label.text = new_text
	reset_size()


func _update_screen_position() -> void:
	if not is_inside_tree() or _target == null or not is_instance_valid(_target):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var world_pos := _target.get_prompt_world_position()
	var canvas_xform := vp.get_canvas_transform()
	var screen_pos := canvas_xform * world_pos
	position = Vector2(roundf(screen_pos.x - size.x * 0.5), roundf(screen_pos.y - size.y))
