class_name SleepingSpot
extends Interactable
## Safehouse sleeping area allowing the player to safely pass nighttime hours and recover.

@export var rest_duration_hours: float = 6.0
@export var danger_check_radius: float = 175.0

var _is_sleeping: bool = false
var _sleep_tween: Tween = null
var _active_fade_layer: CanvasLayer = null


func _ready() -> void:
	super._ready()
	display_name = "Bedroll"
	prompt_action = "Sleep (%dh)" % int(rest_duration_hours)


func get_prompt_text() -> String:
	return "[E] Sleep (%d hrs — Recover Fatigue & Stamina)" % int(rest_duration_hours)


func _on_interact(actor: Node) -> void:
	if _is_sleeping:
		return
	if _is_enemy_nearby():
		GameManager.notify("Too dangerous to sleep — infected are nearby!", "warning")
		return
	if actor is PlayerController:
		_begin_sleep_sequence(actor as PlayerController)


func _is_enemy_nearby() -> bool:
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is ZombieController):
			continue
		var z := node as ZombieController
		if z.is_dead:
			continue
		if z.ai.current_state == ZombieAI.State.CHASING or z.ai.current_state == ZombieAI.State.ATTACKING:
			return true
		if z.global_position.distance_squared_to(global_position) <= danger_check_radius * danger_check_radius:
			return true
	return false


func _begin_sleep_sequence(player: PlayerController) -> void:
	_is_sleeping = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	var rect := ColorRect.new()
	rect.color = Color(0.05, 0.06, 0.08, 0.0)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var lbl := Label.new()
	lbl.text = "Resting at Safehouse..."
	lbl.set_anchors_preset(Control.PRESET_CENTER)
	lbl.offset_left = -120
	lbl.offset_right = 120
	lbl.offset_top = -14
	lbl.offset_bottom = 14
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color("#C98842"))
	lbl.modulate.a = 0.0
	rect.add_child(lbl)
	fade_layer.add_child(rect)
	get_tree().current_scene.add_child(fade_layer)
	_active_fade_layer = fade_layer

	_sleep_tween = create_tween()
	_sleep_tween.set_parallel(true)
	_sleep_tween.tween_property(rect, "color:a", 0.94, 0.35)
	_sleep_tween.tween_property(lbl, "modulate:a", 1.0, 0.35)
	_sleep_tween.chain().tween_interval(0.55)
	_sleep_tween.chain().tween_callback(func():
		TimeManager.advance_hours(rest_duration_hours)
		if is_instance_valid(player) and player.stats != null:
			player.stats.rest_hours(rest_duration_hours)
	)
	_sleep_tween.chain().set_parallel(true)
	_sleep_tween.tween_property(rect, "color:a", 0.0, 0.4)
	_sleep_tween.tween_property(lbl, "modulate:a", 0.0, 0.3)
	_sleep_tween.chain().tween_callback(func():
		if is_instance_valid(_active_fade_layer):
			_active_fade_layer.queue_free()
		_active_fade_layer = null
		_is_sleeping = false
		GameManager.set_state(GameManager.GameState.PLAYING)
		GameManager.notify("Rested %d hours. It is now %s." % [int(rest_duration_hours), TimeManager.get_day_time_label()], "loot")
	)


func _exit_tree() -> void:
	if _sleep_tween != null and _sleep_tween.is_valid():
		_sleep_tween.kill()
	if _active_fade_layer != null and is_instance_valid(_active_fade_layer):
		_active_fade_layer.queue_free()
	_active_fade_layer = null
