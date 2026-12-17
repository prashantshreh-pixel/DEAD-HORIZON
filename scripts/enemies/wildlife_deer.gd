class_name WildlifeDeer
extends CharacterBody2D
## Ambient forest deer in Whispering Woods: grazes peacefully, bolts when startled
## by sprint/gunfire noise or close players, and drops Raw Venison + Cloth when hunted.

@export var max_health: float = 45.0
@export var walk_speed: float = 42.0
@export var flee_speed: float = 152.0

@onready var sprite: Sprite2D = $Sprite2D

var current_health: float = 45.0
var is_dead: bool = false
var _home_pos: Vector2 = Vector2.ZERO
var _wander_target: Vector2 = Vector2.ZERO
var _wander_timer: float = 2.0
var _flee_timer: float = 0.0
var _flee_dir: Vector2 = Vector2.RIGHT
var _bob_time: float = 0.0


func _ready() -> void:
	add_to_group("wildlife")
	current_health = max_health
	_home_pos = global_position
	_wander_target = _home_pos
	if not GameManager.noise_emitted.is_connected(_on_noise_emitted):
		GameManager.noise_emitted.connect(_on_noise_emitted)


func _exit_tree() -> void:
	if GameManager != null and GameManager.noise_emitted.is_connected(_on_noise_emitted):
		GameManager.noise_emitted.disconnect(_on_noise_emitted)


func _physics_process(delta: float) -> void:
	if is_dead or not GameManager.is_gameplay_active():
		velocity = Vector2.ZERO
		return

	# Check close non-crouching player spook radius
	var player := GameManager.active_player
	if player != null and is_instance_valid(player):
		var spook_r := 72.0 if GameManager.is_player_crouching else 145.0
		var diff := global_position - player.global_position
		if diff.length_squared() < spook_r * spook_r:
			_flee_dir = diff.normalized() if diff.length_squared() > 4.0 else Vector2.RIGHT
			_flee_timer = 3.5

	if _flee_timer > 0.0:
		_flee_timer -= delta
		velocity = velocity.move_toward(_flee_dir * flee_speed, 620.0 * delta)
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.8, 5.5)
			var ang := randf_range(0.0, TAU)
			_wander_target = _home_pos + Vector2(cos(ang), sin(ang) * 0.65) * randf_range(28.0, 95.0)
		var to_w := _wander_target - global_position
		if to_w.length_squared() > 196.0:
			velocity = velocity.move_toward(to_w.normalized() * walk_speed, 320.0 * delta)
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 380.0 * delta)

	move_and_slide()
	if sprite != null:
		if absf(velocity.x) > 4.0:
			sprite.flip_h = velocity.x < 0.0
		if velocity.length_squared() > 64.0:
			_bob_time += delta * (12.0 if _flee_timer > 0.0 else 6.0)
			sprite.offset.y = -26.0 + roundf(absf(sin(_bob_time)) * (-3.0))


func take_damage(amount: float, attacker: Node2D = null) -> void:
	if is_dead or amount <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	CombatSystem.spawn_floating_text(self, global_position, "-%d" % int(roundf(amount)), Color("#E2DDD3"))
	if current_health <= 0.0:
		_die()
		return
	if attacker != null:
		var away := global_position - attacker.global_position
		_flee_dir = away.normalized() if away.length_squared() > 4.0 else Vector2.RIGHT
		_flee_timer = 5.0


func _die() -> void:
	is_dead = true
	set_physics_process(false)
	collision_layer = 0
	get_tree().call_group("world_manager", "spawn_item_pickup", "raw_meat", 2, -1, global_position)
	get_tree().call_group("world_manager", "spawn_item_pickup", "cloth", 1, -1, global_position + Vector2(12, 6))
	GameManager.notify("Hunted Deer — dropped Raw Venison x2 & Hide/Cloth!", "loot")
	queue_free()


func _on_noise_emitted(origin: Vector2, radius: float, _tag: String) -> void:
	if is_dead:
		return
	var diff := global_position - origin
	if diff.length_squared() <= radius * radius:
		_flee_dir = diff.normalized() if diff.length_squared() > 4.0 else Vector2.RIGHT
		_flee_timer = 4.0
