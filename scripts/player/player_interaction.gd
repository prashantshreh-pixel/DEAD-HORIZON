class_name PlayerInteraction
extends Area2D
## Detects overlapping Interactable zones, highlights the nearest valid target,
## handles instant [E] interactions and hold-[E] timed gathering.

signal nearest_interactable_changed(interactable: Interactable)
signal gather_progress_changed(progress: float, active: bool)

var _candidates: Array[Interactable] = []
var _current_target: Interactable = null
var _is_holding_gather: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8  # Layer 4: interactables
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	set_process(false)


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		_cancel_active_gather()
		_set_current_target(null)
		return

	_refresh_nearest_target()
	_process_hold_gather(delta)
	if _candidates.is_empty() and not _is_holding_gather:
		set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_gameplay_active():
		return
	if event.is_action_pressed("interact") and _current_target != null:
		var actor := get_parent()
		if _current_target.can_interact(actor) and not _current_target.requires_hold_to_interact():
			_current_target.interact(actor)
			nearest_interactable_changed.emit(_current_target)
			get_viewport().set_input_as_handled()


func get_current_target() -> Interactable:
	return _current_target


func is_gathering() -> bool:
	return _is_holding_gather


func _process_hold_gather(delta: float) -> void:
	var actor := get_parent()
	var is_moving := false
	if actor is CharacterBody2D:
		is_moving = (actor as CharacterBody2D).velocity.length_squared() > 784.0

	if _current_target != null and _current_target.requires_hold_to_interact() and Input.is_action_pressed("interact") and not is_moving:
		_is_holding_gather = true
		_current_target.advance_hold_interact(actor, delta)
		gather_progress_changed.emit(_current_target.get_hold_progress(), true)
		if not _current_target.can_interact(actor):
			_cancel_active_gather()
			_refresh_nearest_target()
	else:
		if _is_holding_gather:
			_cancel_active_gather()


func _cancel_active_gather() -> void:
	if is_instance_valid(_current_target):
		_current_target.cancel_hold_interact()
	if _is_holding_gather:
		_is_holding_gather = false
		gather_progress_changed.emit(0.0, false)


func _on_area_entered(area: Area2D) -> void:
	if area is Interactable and not _candidates.has(area):
		_candidates.append(area as Interactable)
		set_process(true)
		_refresh_nearest_target()


func _on_area_exited(area: Area2D) -> void:
	if not is_inside_tree():
		return
	if area is Interactable:
		_candidates.erase(area as Interactable)
		_refresh_nearest_target()
		if _candidates.is_empty() and not _is_holding_gather:
			set_process(false)


func _exit_tree() -> void:
	_candidates.clear()
	_current_target = null
	_is_holding_gather = false


func _refresh_nearest_target() -> void:
	var actor := get_parent()
	var best: Interactable = null
	var best_dist_sq: float = INF

	for i in range(_candidates.size() - 1, -1, -1):
		var candidate := _candidates[i]
		if not is_instance_valid(candidate):
			_candidates.remove_at(i)
			continue
		if not candidate.can_interact(actor):
			continue
		var d_sq := global_position.distance_squared_to(candidate.global_position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = candidate

	_set_current_target(best)


func _set_current_target(next_target: Interactable) -> void:
	if _current_target == next_target:
		return
	_cancel_active_gather()
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(false)
	_current_target = next_target
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(true)
	nearest_interactable_changed.emit(_current_target)
