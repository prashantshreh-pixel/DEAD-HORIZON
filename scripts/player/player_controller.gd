class_name PlayerController
extends CharacterBody2D
## 8-directional smooth isometric player controller with stamina-gated sprint,
## melee combat + dodge roll, PlayerStats + SurvivalSystem, and pixel-snapped camera shake.

@export_group("Movement")
@export var walk_speed: float = 115.0
@export var sprint_speed: float = 175.0
@export var sprint_stamina_per_sec: float = 14.5
@export var acceleration: float = 1100.0
@export var friction: float = 1250.0
@export_range(0.5, 1.0, 0.01) var iso_y_scale: float = 0.82

@export_group("Noise")
@export var sprint_noise_radius: float = 210.0
@export var sprint_noise_interval: float = 0.45

@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D
@onready var interaction: PlayerInteraction = $InteractionArea
@onready var stats: PlayerStats = $PlayerStats
@onready var survival: SurvivalSystem = $SurvivalSystem
@onready var combat: PlayerCombat = $PlayerCombat

var facing_direction: Vector2 = Vector2.DOWN
var is_sprinting: bool = false
var is_crouching: bool = false

var _walk_bob_time: float = 0.0
var _step_sfx_timer: float = 0.0
var _sprint_noise_timer: float = 0.0
var _base_sprite_offset: Vector2 = Vector2(0, -40)
var _flash_tween: Tween = null
var _shake_intensity: float = 0.0


func _ready() -> void:
	add_to_group("player")
	GameManager.active_player = self
	if sprite != null:
		_base_sprite_offset = sprite.offset
	if stats != null:
		stats.damaged.connect(_on_damaged)
		if not GameManager.cached_player_stats.is_empty():
			stats.deserialize(GameManager.cached_player_stats)
	GameManager.set_crouch_state(false)


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_gameplay_active() or (stats != null and stats.is_dead):
		return
	if event.is_action_pressed("crouch"):
		toggle_crouch()
		get_viewport().set_input_as_handled()


func toggle_crouch() -> void:
	is_crouching = not is_crouching
	GameManager.set_crouch_state(is_crouching)
	if sprite != null:
		sprite.scale = Vector2(1.04, 0.86) if is_crouching else Vector2.ONE
		sprite.modulate = Color(0.76, 0.82, 0.86, 0.92) if is_crouching else Color.WHITE


func is_invulnerable() -> bool:
	return combat != null and combat.is_invulnerable


func shake_camera(intensity: float = 4.0) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)


func _physics_process(delta: float) -> void:
	_update_camera_shake(delta)
	if not GameManager.is_gameplay_active() or (stats != null and stats.is_dead):
		is_sprinting = false
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
		move_and_slide()
		return

	if combat != null and combat.is_dodging:
		is_sprinting = false
		velocity = combat.dodge_velocity
		move_and_slide()
		return

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var input_len_sq := input_vec.length_squared()
	var overencumbered := InventoryManager.is_overencumbered()
	var wants_sprint := Input.is_action_pressed("sprint") and input_len_sq > 0.01
	if wants_sprint and is_crouching:
		toggle_crouch()
	var can_sprint := (stats == null or stats.can_sprint()) and not overencumbered and not is_crouching
	is_sprinting = wants_sprint and can_sprint

	var target_speed := sprint_speed if is_sprinting else (walk_speed * 0.62 if is_crouching else walk_speed)
	if overencumbered:
		target_speed *= 0.65
	elif stats != null and stats.fatigue >= 80.0:
		target_speed *= 0.85

	if is_sprinting and stats != null:
		var fit_lvl := stats.get_skill_level("fitness")
		var stam_mult := maxf(0.6, 1.0 - float(fit_lvl - 1) * 0.08)
		stats.drain_stamina(sprint_stamina_per_sec * stam_mult * delta)
		stats.add_skill_xp("fitness", 6.5 * delta)

	if input_len_sq > 0.0025:
		var iso_dir := Vector2(input_vec.x, input_vec.y * iso_y_scale).normalized()
		var target_velocity := iso_dir * target_speed
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
		facing_direction = iso_dir
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)

	move_and_slide()
	_update_visuals(delta)
	_update_sprint_noise(delta)


func set_camera_bounds(bounds: Rect2i) -> void:
	if camera == null:
		return
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.position.x + bounds.size.x
	camera.limit_bottom = bounds.position.y + bounds.size.y


func _on_damaged(amount: float, _cause: String) -> void:
	shake_camera(5.0)
	AudioManager.play_named_sfx("player_hurt", -3.0, 0.08)
	CombatSystem.spawn_floating_text(self, global_position, "-%d" % int(roundf(amount)), Color("#E06666"))
	if sprite == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.4, 0.45, 0.45, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.22)


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return
	var target_zoom := Vector2(0.76, 0.76) if GameManager.watchtower_active else Vector2.ONE
	if not camera.zoom.is_equal_approx(target_zoom):
		camera.zoom = camera.zoom.lerp(target_zoom, clampf(delta * 4.5, 0.0, 1.0))
	if _shake_intensity > 0.15:
		camera.offset = Vector2(
			roundf(randf_range(-_shake_intensity, _shake_intensity)),
			roundf(randf_range(-_shake_intensity, _shake_intensity))
		)
		_shake_intensity = lerpf(_shake_intensity, 0.0, clampf(delta * 16.0, 0.0, 1.0))
	elif _shake_intensity > 0.0 or camera.offset != Vector2.ZERO:
		_shake_intensity = 0.0
		camera.offset = Vector2.ZERO


func _update_visuals(delta: float) -> void:
	if sprite == null:
		return

	if absf(facing_direction.x) > 0.15:
		sprite.flip_h = facing_direction.x < 0.0

	var speed_ratio := velocity.length() / maxf(walk_speed, 1.0)
	if speed_ratio > 0.12:
		var bob_rate := 13.0 if is_sprinting else 9.0
		_walk_bob_time += delta * bob_rate
		var bob_y := absf(sin(_walk_bob_time)) * (-3.5 if is_sprinting else -2.2)
		sprite.offset = _base_sprite_offset + Vector2(0.0, roundf(bob_y))
		sprite.rotation_degrees = sin(_walk_bob_time) * (3.2 if is_sprinting else 1.8)
		_step_sfx_timer -= delta
		if not is_crouching and _step_sfx_timer <= 0.0:
			_step_sfx_timer = 0.28 if is_sprinting else 0.42
			AudioManager.play_named_sfx("footstep", -10.0, 0.14)
	else:
		_walk_bob_time = 0.0
		sprite.offset = _base_sprite_offset
		sprite.rotation_degrees = lerpf(sprite.rotation_degrees, 0.0, clampf(delta * 14.0, 0.0, 1.0))


func _update_sprint_noise(delta: float) -> void:
	var sprint_thresh := walk_speed * 0.8
	if is_sprinting and velocity.length_squared() > sprint_thresh * sprint_thresh:
		_sprint_noise_timer -= delta
		if _sprint_noise_timer <= 0.0:
			_sprint_noise_timer = sprint_noise_interval
			GameManager.emit_noise(global_position, sprint_noise_radius, "player_sprint")
	else:
		_sprint_noise_timer = 0.0


func _exit_tree() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if GameManager != null and GameManager.active_player == self:
		GameManager.set_crouch_state(false)
		GameManager.watchtower_active = false
		GameManager.active_player = null
