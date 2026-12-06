class_name PlayerInteraction
extends Area2D
## Detects overlapping Interactable zones, highlights the nearest valid target,
## and triggers interaction when the player presses E (`interact`).

signal nearest_interactable_changed(interactable: Interactable)

var _candidates: Array[Interactable] = []
var _current_target: Interactable = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8  # Layer 4: interactables
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _process(_delta: float) -> void:
	if not GameManager.is_gameplay_active():
		_set_current_target(null)
		return
	_refresh_nearest_target()


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_gameplay_active():
		return
	if event.is_action_pressed("interact") and _current_target != null:
		var actor := get_parent()
		if _current_target.can_interact(actor):
			_current_target.interact(actor)
			# Re-emit so prompt label refreshes immediately (e.g. Open -> Close Door, Search -> Empty)
			nearest_interactable_changed.emit(_current_target)
			get_viewport().set_input_as_handled()


func get_current_target() -> Interactable:
	return _current_target


func _on_area_entered(area: Area2D) -> void:
	if area is Interactable and not _candidates.has(area):
		_candidates.append(area as Interactable)
		_refresh_nearest_target()


func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_candidates.erase(area as Interactable)
		_refresh_nearest_target()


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
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(false)
	_current_target = next_target
	if is_instance_valid(_current_target):
		_current_target.set_highlighted(true)
	nearest_interactable_changed.emit(_current_target)
