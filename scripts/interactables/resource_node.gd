class_name ResourceNode
extends Interactable
## Timed gathering interactable for Trees (wood/fiber) and Rocks (stone/scrap).
## Holding [E] fills gather progress, emits noise & particle chips, grants resources,
## and transforms into a depleted stump/rubble while rebaking world navigation.

signal resource_harvested(entity_id: String, remaining_hits: int)
signal resource_depleted(entity_id: String)

@export_enum("Wood", "Stone") var resource_kind: String = "Wood"
@export var max_hits: int = 3
@export var gather_duration: float = 1.1
@export var primary_item_id: String = "wood"
@export var primary_yield_per_hit: int = 2
@export var bonus_item_id: String = "fiber"
@export var bonus_yield_chance: float = 0.75
@export var bonus_yield_qty: int = 1
@export var gather_noise_radius: float = 240.0
@export var depleted_texture: Texture2D
@export var chip_color: Color = Color("#6E5038")

var remaining_hits: int = 3
var is_depleted: bool = false

var _gather_progress: float = 0.0
var _sway_tween: Tween = null
var _particles: CPUParticles2D = null

@onready var parent_body: StaticBody2D = get_parent() as StaticBody2D
@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D
@onready var body_collision: CollisionShape2D = get_parent().get_node_or_null("BodyCollision") as CollisionShape2D


func _ready() -> void:
	super._ready()
	remaining_hits = max_hits
	_setup_chip_particles()


func can_interact(_actor: Node) -> bool:
	return interaction_enabled and not is_depleted


func requires_hold_to_interact() -> bool:
	return not is_depleted


func get_hold_progress() -> float:
	return clampf(_gather_progress, 0.0, 1.0)


func get_prompt_text() -> String:
	if is_depleted:
		return "%s (Depleted)" % display_name
	return "[Hold E] %s %s (%d/%d)" % [prompt_action, display_name, remaining_hits, max_hits]


var _exhausted_warn_cd: float = 0.0


func advance_hold_interact(actor: Node, delta: float) -> void:
	if is_depleted:
		return
	_exhausted_warn_cd = maxf(0.0, _exhausted_warn_cd - delta)
	if actor is PlayerController:
		var p_stats: PlayerStats = (actor as PlayerController).stats
		if p_stats != null:
			if not p_stats.can_gather():
				if _exhausted_warn_cd <= 0.0:
					GameManager.notify("Too exhausted to gather — catch your breath!", "warning")
					_exhausted_warn_cd = 2.0
				return
			p_stats.drain_stamina(7.5 * delta)
	var speed_mult := _get_tool_speed_multiplier()
	if actor is PlayerController and (actor as PlayerController).stats != null:
		var scav_lvl := (actor as PlayerController).stats.get_skill_level("scavenging")
		speed_mult *= (1.0 + float(scav_lvl - 1) * 0.10)
	_gather_progress += (delta * speed_mult) / maxf(gather_duration, 0.1)
	if _gather_progress >= 1.0:
		_gather_progress = 0.0
		_complete_gather_hit()


func cancel_hold_interact() -> void:
	_gather_progress = 0.0


func set_depleted_state(depleted: bool) -> void:
	is_depleted = depleted
	if is_depleted:
		remaining_hits = 0
		interaction_enabled = false
		if sprite != null and depleted_texture != null:
			sprite.texture = depleted_texture
			sprite.modulate = Color.WHITE
		if body_collision != null:
			body_collision.set_deferred("disabled", true)
		if parent_body != null:
			parent_body.collision_layer = 0


func _complete_gather_hit() -> void:
	remaining_hits = maxi(0, remaining_hits - 1)
	_play_hit_feedback()
	AudioManager.play_named_sfx_at("wood_chop" if resource_kind == "Wood" else "rock_mine", global_position, -4.0, 0.1)
	GameManager.emit_noise(global_position, gather_noise_radius, "gather_" + resource_kind.to_lower())

	var gained_parts: Array[String] = []
	_grant_item(primary_item_id, primary_yield_per_hit, gained_parts)
	if not bonus_item_id.is_empty() and randf() <= bonus_yield_chance:
		_grant_item(bonus_item_id, bonus_yield_qty, gained_parts)

	if not gained_parts.is_empty():
		GameManager.notify("Gathered %s" % ", ".join(gained_parts), "loot")

	if GameManager.active_player is PlayerController and (GameManager.active_player as PlayerController).stats != null:
		(GameManager.active_player as PlayerController).stats.add_skill_xp("scavenging", 14.0)
	resource_harvested.emit(entity_id, remaining_hits)

	if remaining_hits <= 0:
		set_depleted_state(true)
		resource_depleted.emit(entity_id)
		get_tree().call_group("world_manager", "rebake_navigation")


func _grant_item(item_id: String, qty: int, summary_out: Array[String]) -> void:
	var data := InventoryManager.get_item_data(item_id)
	if data == null or qty <= 0:
		return
	var leftover := InventoryManager.add_item(item_id, qty)
	var added := qty - leftover
	if added > 0:
		summary_out.append("+%d %s" % [added, data.display_name])
	if leftover > 0:
		get_tree().call_group("world_manager", "spawn_item_pickup", item_id, leftover, data.max_durability, global_position + Vector2(randf_range(-16, 16), 12))
		GameManager.notify("Pack full — dropped %s x%d on ground." % [data.display_name, leftover], "warning")


func _get_tool_speed_multiplier() -> float:
	var main_tool := InventoryManager.get_equipped_item_data("MainHand")
	if main_tool == null:
		return 1.0
	if resource_kind == "Wood":
		return maxf(1.0, main_tool.gather_bonus_wood)
	if resource_kind == "Stone":
		return maxf(1.0, main_tool.gather_bonus_stone)
	return 1.0


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null and not is_depleted:
		sprite.modulate = Color(1.16, 1.16, 1.06, 1.0) if highlighted else Color.WHITE


func _play_hit_feedback() -> void:
	if _particles != null:
		_particles.restart()
		_particles.emitting = true
	if sprite == null:
		return
	if _sway_tween != null and _sway_tween.is_valid():
		_sway_tween.kill()
	_sway_tween = create_tween()
	sprite.rotation_degrees = 0.0
	_sway_tween.tween_property(sprite, "rotation_degrees", 4.0, 0.05)
	_sway_tween.tween_property(sprite, "rotation_degrees", -3.2, 0.07)
	_sway_tween.tween_property(sprite, "rotation_degrees", 0.0, 0.06)


func _exit_tree() -> void:
	if _sway_tween != null and _sway_tween.is_valid():
		_sway_tween.kill()


func _setup_chip_particles() -> void:
	_particles = CPUParticles2D.new()
	_particles.one_shot = true
	_particles.explosiveness = 0.85
	_particles.amount = 10
	_particles.lifetime = 0.35
	_particles.direction = Vector2(0, -1)
	_particles.spread = 65.0
	_particles.initial_velocity_min = 45.0
	_particles.initial_velocity_max = 95.0
	_particles.gravity = Vector2(0, 260)
	_particles.scale_amount_min = 2.0
	_particles.scale_amount_max = 3.5
	_particles.color = chip_color
	_particles.position = Vector2(0, -18)
	_particles.emitting = false
	add_child(_particles)
