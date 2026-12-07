class_name ZombieAI
extends Node
## 6-state Finite State Machine for DEAD HORIZON zombies (Walker, Runner, Brute, Crawler).

enum State {
	IDLE,
	SUSPICIOUS,
	INVESTIGATING,
	CHASING,
	ATTACKING,
	RETURNING,
}

signal state_changed(new_state: State)
signal attack_performed(target: Node2D)

var current_state: State = State.IDLE
var home_position: Vector2 = Vector2.ZERO
var target_position: Vector2 = Vector2.ZERO
var tracked_player: Node2D = null

var _controller: CharacterBody2D = null
var _enemy_data: EnemyData = null
var _nav_agent: NavigationAgent2D = null
var _los_ray: RayCast2D = null

var _wander_timer: float = 2.0
var _wander_target: Vector2 = Vector2.ZERO
var _lost_sight_timer: float = 0.0
var _investigate_timer: float = 0.0
var _repath_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0


func setup(controller: CharacterBody2D, data: EnemyData, nav_agent: NavigationAgent2D, los_ray: RayCast2D) -> void:
	_controller = controller
	_enemy_data = data
	_nav_agent = nav_agent
	_los_ray = los_ray
	home_position = controller.global_position
	_wander_target = home_position
	if not GameManager.noise_emitted.is_connected(_on_noise_emitted):
		GameManager.noise_emitted.connect(_on_noise_emitted)


func get_state_name() -> String:
	match current_state:
		State.IDLE:
			return "IDLE"
		State.SUSPICIOUS:
			return "SUSPICIOUS"
		State.INVESTIGATING:
			return "INVESTIGATING"
		State.CHASING:
			return "CHASING"
		State.ATTACKING:
			return "ATTACKING"
		State.RETURNING:
			return "RETURNING"
	return "UNKNOWN"


func get_effective_sight_range() -> float:
	var base_range := _enemy_data.sight_range if _enemy_data != null else 220.0
	if TimeManager.is_night() and _enemy_data != null:
		base_range *= _enemy_data.night_detection_multiplier
	if GameManager.current_weather == "Fog":
		base_range *= 0.72
	return base_range


func tick(delta: float) -> Vector2:
	if _controller == null or _enemy_data == null:
		return Vector2.ZERO

	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	var player := GameManager.active_player
	var can_see := _can_see_player(player)

	if can_see and player != null:
		tracked_player = player
		target_position = player.global_position
		_lost_sight_timer = 0.0
		if current_state != State.CHASING and current_state != State.ATTACKING:
			_set_state(State.CHASING)
			GameManager.notify("A %s spotted you!" % _enemy_data.display_name, "warning")

	match current_state:
		State.IDLE:
			return _tick_idle(delta)
		State.SUSPICIOUS, State.INVESTIGATING:
			return _tick_investigating(delta)
		State.CHASING:
			return _tick_chasing(delta, can_see)
		State.ATTACKING:
			return _tick_attacking(delta)
		State.RETURNING:
			return _tick_returning(delta)

	return Vector2.ZERO


func _tick_idle(delta: float) -> Vector2:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(2.5, 5.0)
		var angle := randf_range(0.0, TAU)
		var dist := randf_range(24.0, 68.0)
		_wander_target = home_position + Vector2(cos(angle), sin(angle) * 0.65) * dist
		_set_nav_target(_wander_target)

	if _controller.global_position.distance_to(_wander_target) <= 14.0 or _nav_agent.is_navigation_finished():
		return Vector2.ZERO
	return _steer_along_nav(_enemy_data.walk_speed * 0.55)


func _tick_investigating(delta: float) -> Vector2:
	_investigate_timer -= delta
	if _nav_agent.is_navigation_finished() or _controller.global_position.distance_to(target_position) <= 18.0:
		if _investigate_timer <= 0.0:
			_set_state(State.RETURNING)
			_set_nav_target(home_position)
		return Vector2.ZERO
	return _steer_along_nav(_enemy_data.walk_speed)


func _tick_chasing(delta: float, can_see: bool) -> Vector2:
	if tracked_player == null or not is_instance_valid(tracked_player):
		_set_state(State.RETURNING)
		_set_nav_target(home_position)
		return Vector2.ZERO

	var dist_to_player := _controller.global_position.distance_to(tracked_player.global_position)
	if not can_see:
		_lost_sight_timer += delta
		if dist_to_player > _enemy_data.lose_interest_range or _lost_sight_timer >= 4.0:
			tracked_player = null
			_set_state(State.RETURNING)
			_set_nav_target(home_position)
			return Vector2.ZERO
	else:
		target_position = tracked_player.global_position

	if dist_to_player <= _enemy_data.attack_range:
		_set_state(State.ATTACKING)
		return Vector2.ZERO

	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = 0.2
		_set_nav_target(target_position)

	return _steer_along_nav(_enemy_data.chase_speed)


func _tick_attacking(_delta: float) -> Vector2:
	if tracked_player == null or not is_instance_valid(tracked_player):
		_set_state(State.RETURNING)
		return Vector2.ZERO

	var dist := _controller.global_position.distance_to(tracked_player.global_position)
	if dist > _enemy_data.attack_range * 1.25:
		_set_state(State.CHASING)
		return Vector2.ZERO

	if _attack_cooldown_timer <= 0.0:
		_attack_cooldown_timer = _enemy_data.attack_cooldown
		_deliver_bite(tracked_player)

	return Vector2.ZERO


func _deliver_bite(target: Node2D) -> void:
	attack_performed.emit(target)
	if target is PlayerController:
		var p_stats: PlayerStats = (target as PlayerController).stats
		if p_stats != null:
			var inf_gain := randf_range(12.0, 22.0) if randf() <= _enemy_data.infection_chance else 0.0
			p_stats.apply_damage(_enemy_data.attack_damage, "%s Attack" % _enemy_data.display_name, inf_gain)


func _tick_returning(_delta: float) -> Vector2:
	if _controller.global_position.distance_to(home_position) <= 18.0 or _nav_agent.is_navigation_finished():
		_set_state(State.IDLE)
		return Vector2.ZERO
	return _steer_along_nav(_enemy_data.walk_speed * 0.85)


func _steer_along_nav(speed: float) -> Vector2:
	var next_point := _nav_agent.get_next_path_position()
	var dir := next_point - _controller.global_position
	if dir.length_squared() < 4.0:
		return Vector2.ZERO
	return dir.normalized() * speed


func _set_nav_target(pos: Vector2) -> void:
	if _nav_agent != null:
		_nav_agent.target_position = pos


func _can_see_player(player: Node2D) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var to_player := player.global_position - _controller.global_position
	if to_player.length() > get_effective_sight_range():
		return false
	if _los_ray == null:
		return true
	_los_ray.target_position = to_player
	_los_ray.force_raycast_update()
	return not _los_ray.is_colliding()


func _on_noise_emitted(origin: Vector2, radius: float, _source_tag: String) -> void:
	if _controller == null or _enemy_data == null:
		return
	if current_state == State.CHASING or current_state == State.ATTACKING:
		return
	var hearing_range := radius * _enemy_data.hearing_multiplier
	if _controller.global_position.distance_to(origin) <= hearing_range:
		target_position = origin
		_investigate_timer = 2.6
		_set_nav_target(origin)
		_set_state(State.SUSPICIOUS)


func _set_state(next_state: State) -> void:
	if current_state == next_state:
		return
	current_state = next_state
	state_changed.emit(current_state)
