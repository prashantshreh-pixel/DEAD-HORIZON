class_name ZombieController
extends CharacterBody2D
## Zombie character body combining ZombieAI FSM, NavigationAgent2D, shamble visuals,
## alert indicator badge, and optional F3 debug drawing.

@export var entity_id: String = "greenfield_walker_01"
@export var enemy_data: EnemyData

@onready var sprite: Sprite2D = $Sprite2D
@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var los_ray: RayCast2D = $LineOfSight
@onready var ai: ZombieAI = $ZombieAI
@onready var alert_label: Label = $AlertBadge

var debug_draw_enabled: bool = false
var _shamble_time: float = 0.0
var _base_sprite_offset: Vector2 = Vector2(0, -40)


func _ready() -> void:
	add_to_group("enemies")
	if enemy_data == null:
		enemy_data = load("res://resources/enemies/walker.tres") as EnemyData
	if sprite != null:
		_base_sprite_offset = sprite.offset
	ai.setup(self, enemy_data, nav_agent, los_ray)
	ai.state_changed.connect(_on_ai_state_changed)
	_on_ai_state_changed(ai.current_state)


func _physics_process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		velocity = Vector2.ZERO
		return

	var desired_vel := ai.tick(delta)
	velocity = velocity.move_toward(desired_vel, 480.0 * delta)
	move_and_slide()
	_update_visuals(delta)
	if debug_draw_enabled:
		queue_redraw()


func set_debug_draw(enabled: bool) -> void:
	debug_draw_enabled = enabled
	queue_redraw()


func _update_visuals(delta: float) -> void:
	if sprite == null:
		return
	if absf(velocity.x) > 4.0:
		sprite.flip_h = velocity.x < 0.0
	if velocity.length() > 8.0:
		var chasing := ai.current_state == ZombieAI.State.CHASING
		_shamble_time += delta * (9.5 if chasing else 5.5)
		var bob := absf(sin(_shamble_time)) * (-2.6 if chasing else -1.5)
		sprite.offset = _base_sprite_offset + Vector2(0.0, roundf(bob))
		sprite.rotation_degrees = sin(_shamble_time) * (4.2 if chasing else 2.0)
	else:
		sprite.offset = _base_sprite_offset
		sprite.rotation_degrees = lerpf(sprite.rotation_degrees, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func _on_ai_state_changed(new_state: ZombieAI.State) -> void:
	if alert_label == null:
		return
	match new_state:
		ZombieAI.State.CHASING:
			alert_label.text = "!"
			alert_label.add_theme_color_override("font_color", Color("#B83B3B"))
			alert_label.visible = true
		ZombieAI.State.SUSPICIOUS, ZombieAI.State.INVESTIGATING:
			alert_label.text = "?"
			alert_label.add_theme_color_override("font_color", Color("#C98842"))
			alert_label.visible = true
		_:
			alert_label.visible = false


func _draw() -> void:
	if not debug_draw_enabled or ai == null:
		return
	var sight_r := ai.get_effective_sight_range()
	var ring_col := Color(0.72, 0.23, 0.23, 0.45) if ai.current_state == ZombieAI.State.CHASING else Color(0.79, 0.53, 0.26, 0.35)
	draw_arc(Vector2.ZERO, sight_r, 0.0, TAU, 48, ring_col, 1.5)
	if nav_agent != null and not nav_agent.is_navigation_finished():
		var next_local := to_local(nav_agent.get_next_path_position())
		draw_line(Vector2.ZERO, next_local, Color(0.45, 0.78, 0.48, 0.8), 2.0)
