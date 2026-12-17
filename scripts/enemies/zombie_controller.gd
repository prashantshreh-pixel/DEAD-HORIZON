class_name ZombieController
extends CharacterBody2D
## Zombie character body supporting all 4 GDD archetypes, health/knockback/death loot,
## overhead mini HP bar, 6-state ZombieAI FSM, lunge telegraphs, and F3 debug draw.

signal died(entity_id: String, death_position: Vector2)

@export var entity_id: String = "greenfield_walker_01"
@export var enemy_data: EnemyData

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var los_ray: RayCast2D = $LineOfSight
@onready var ai: ZombieAI = $ZombieAI
@onready var alert_label: Label = $AlertBadge
@onready var health_bar: ProgressBar = $HealthBar

var current_health: float = 60.0
var is_dead: bool = false
var debug_draw_enabled: bool = false

var _shamble_time: float = 0.0
var _base_sprite_offset: Vector2 = Vector2(0, -40)
var _base_tint: Color = Color.WHITE
var _knockback_vel: Vector2 = Vector2.ZERO
const COLOR_ALERT_CHASE := Color("#B83B3B")
const COLOR_ALERT_INVESTIGATE := Color("#C98842")

var _lunge_tween: Tween = null
var _flash_tween: Tween = null
var _death_tween: Tween = null
var _hit_particles: CPUParticles2D = null
var _slow_mult: float = 1.0
var _slow_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	if enemy_data == null:
		enemy_data = load("res://resources/enemies/walker.tres") as EnemyData
	current_health = enemy_data.max_health if enemy_data != null else 60.0
	_apply_archetype_visuals()
	_setup_hit_particles()
	if sprite != null:
		_base_sprite_offset = sprite.offset
	if health_bar != null:
		health_bar.max_value = current_health
		health_bar.value = current_health
		health_bar.visible = false
	ai.setup(self, enemy_data, nav_agent, los_ray)
	ai.state_changed.connect(_on_ai_state_changed)
	ai.attack_windup_started.connect(_on_attack_windup)
	ai.attack_performed.connect(_on_attack_performed)
	_on_ai_state_changed(ai.current_state)


func _physics_process(delta: float) -> void:
	if is_dead or not GameManager.is_gameplay_active():
		velocity = Vector2.ZERO
		return

	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_mult = 1.0
	var desired_vel := ai.tick(delta) * _slow_mult
	if _knockback_vel.length_squared() > 9.0:
		velocity = _knockback_vel
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 920.0 * delta)
	else:
		_knockback_vel = Vector2.ZERO
		velocity = velocity.move_toward(desired_vel, 520.0 * delta)

	move_and_slide()
	_update_visuals(delta)
	if debug_draw_enabled:
		queue_redraw()


func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO, attacker: Node2D = null) -> void:
	if is_dead or amount <= 0.0:
		return

	current_health = maxf(0.0, current_health - amount)
	var resist := clampf(enemy_data.knockback_resistance, 0.0, 0.95) if enemy_data != null else 0.0
	_knockback_vel = knockback * (1.0 - resist)

	if health_bar != null:
		health_bar.value = current_health
		health_bar.visible = current_health > 0.0

	CombatSystem.spawn_floating_text(self, global_position, "-%d" % int(roundf(amount)), Color("#E2DDD3"))
	_play_hit_feedback()

	if current_health <= 0.0:
		_die()
		return

	if attacker != null and ai != null:
		ai.alert_to_attacker(attacker)


func _die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	if body_collision != null:
		body_collision.set_deferred("disabled", true)
	collision_layer = 0
	collision_mask = 0
	if alert_label != null:
		alert_label.visible = false
	if health_bar != null:
		health_bar.visible = false

	var dname := enemy_data.display_name if enemy_data != null else "Infected"
	AudioManager.play_named_sfx_at("zombie_die", global_position, -3.0, 0.1)
	GameManager.notify("Eliminated %s." % dname, "loot")
	_spawn_death_loot()
	died.emit(entity_id, global_position)

	if sprite != null:
		var fall_dir := -82.0 if sprite.flip_h else 82.0
		_death_tween = create_tween()
		_death_tween.set_parallel(true)
		_death_tween.tween_property(sprite, "rotation_degrees", fall_dir, 0.28).set_trans(Tween.TRANS_QUAD)
		_death_tween.tween_property(sprite, "modulate:a", 0.0, 0.85).set_delay(0.35)
		_death_tween.chain().tween_callback(queue_free)
	else:
		queue_free()


func _exit_tree() -> void:
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	if _death_tween != null and _death_tween.is_valid():
		_death_tween.kill()


func _spawn_death_loot() -> void:
	if enemy_data != null and enemy_data.death_loot_table != null:
		for entry in enemy_data.death_loot_table.roll_loot():
			var item: ItemData = entry.get("item", null) as ItemData
			var qty := int(entry.get("quantity", 1))
			if item != null:
				get_tree().call_group("world_manager", "spawn_item_pickup", item.item_id, qty, item.max_durability, global_position)
		return

	# Default scavenging drop chance from infected clothing/pockets
	var roll := randf()
	if roll < 0.55:
		get_tree().call_group("world_manager", "spawn_item_pickup", "cloth", randi_range(1, 2), -1, global_position)
	elif roll < 0.78:
		get_tree().call_group("world_manager", "spawn_item_pickup", "scrap_metal", 1, -1, global_position)
	elif roll < 0.90:
		get_tree().call_group("world_manager", "spawn_item_pickup", "bandage", 1, -1, global_position)


func apply_slow(mult: float, duration: float) -> void:
	_slow_mult = clampf(mult, 0.25, 1.0)
	_slow_timer = maxf(_slow_timer, duration)


func set_debug_draw(enabled: bool) -> void:
	debug_draw_enabled = enabled
	queue_redraw()


func _apply_archetype_visuals() -> void:
	if sprite == null or enemy_data == null:
		return
	match enemy_data.archetype:
		"Runner":
			sprite.scale = Vector2(0.92, 0.96)
			_base_tint = Color(1.08, 0.88, 0.86, 1.0)
		"Brute":
			sprite.scale = Vector2(1.26, 1.24)
			_base_tint = Color(0.75, 0.82, 0.74, 1.0)
		"Crawler":
			sprite.scale = Vector2(1.04, 0.62)
			_base_tint = Color(0.84, 0.86, 0.76, 1.0)
		_:
			sprite.scale = Vector2.ONE
			_base_tint = Color.WHITE
	sprite.modulate = _base_tint


func _play_hit_feedback() -> void:
	if _hit_particles != null:
		_hit_particles.restart()
		_hit_particles.emitting = true
	if sprite == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.5, 0.6, 0.6, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", _base_tint, 0.16)


func _on_attack_windup(target: Node2D) -> void:
	if sprite == null or target == null:
		return
	var dir := (target.global_position - global_position).normalized()
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	_lunge_tween = create_tween()
	_lunge_tween.tween_property(sprite, "position", -dir * 5.0, 0.16)


func _on_attack_performed(target: Node2D) -> void:
	if sprite == null or target == null:
		return
	var dir := (target.global_position - global_position).normalized()
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	_lunge_tween = create_tween()
	_lunge_tween.tween_property(sprite, "position", dir * 9.0, 0.07)
	_lunge_tween.tween_property(sprite, "position", Vector2.ZERO, 0.14)


func _update_visuals(delta: float) -> void:
	if sprite == null:
		return
	if absf(velocity.x) > 4.0:
		sprite.flip_h = velocity.x < 0.0
	if velocity.length_squared() > 64.0:
		var chasing := ai.current_state == ZombieAI.State.CHASING
		_shamble_time += delta * (10.5 if chasing else 5.5)
		var bob := absf(sin(_shamble_time)) * (-2.6 if chasing else -1.5)
		sprite.offset = _base_sprite_offset + Vector2(0.0, roundf(bob))
		sprite.rotation_degrees = sin(_shamble_time) * (4.2 if chasing else 2.0)
	else:
		sprite.offset = _base_sprite_offset
		sprite.rotation_degrees = lerpf(sprite.rotation_degrees, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func _on_ai_state_changed(new_state: ZombieAI.State) -> void:
	if alert_label == null or is_dead:
		return
	match new_state:
		ZombieAI.State.CHASING, ZombieAI.State.ATTACKING:
			if not alert_label.visible or alert_label.text != "!":
				AudioManager.play_named_sfx_at("zombie_alert", global_position, -5.0, 0.12)
			alert_label.text = "!"
			alert_label.add_theme_color_override("font_color", COLOR_ALERT_CHASE)
			alert_label.visible = true
		ZombieAI.State.SUSPICIOUS, ZombieAI.State.INVESTIGATING:
			alert_label.text = "?"
			alert_label.add_theme_color_override("font_color", COLOR_ALERT_INVESTIGATE)
			alert_label.visible = true
		_:
			alert_label.visible = false


func _setup_hit_particles() -> void:
	_hit_particles = CPUParticles2D.new()
	_hit_particles.one_shot = true
	_hit_particles.explosiveness = 0.9
	_hit_particles.amount = 10
	_hit_particles.lifetime = 0.32
	_hit_particles.direction = Vector2(0, -1)
	_hit_particles.spread = 110.0
	_hit_particles.initial_velocity_min = 45.0
	_hit_particles.initial_velocity_max = 100.0
	_hit_particles.gravity = Vector2(0, 260)
	_hit_particles.scale_amount_min = 2.0
	_hit_particles.scale_amount_max = 3.5
	_hit_particles.color = Color("#7A2929")
	_hit_particles.position = Vector2(0, -28)
	_hit_particles.emitting = false
	add_child(_hit_particles)


func _draw() -> void:
	if not debug_draw_enabled or ai == null or is_dead:
		return
	var sight_r := ai.get_effective_sight_range()
	var ring_col := Color(0.72, 0.23, 0.23, 0.45) if ai.current_state == ZombieAI.State.CHASING else Color(0.79, 0.53, 0.26, 0.35)
	draw_arc(Vector2.ZERO, sight_r, 0.0, TAU, 48, ring_col, 1.5)
	if nav_agent != null and not nav_agent.is_navigation_finished():
		var next_local := to_local(nav_agent.get_next_path_position())
		draw_line(Vector2.ZERO, next_local, Color(0.45, 0.78, 0.48, 0.8), 2.0)
