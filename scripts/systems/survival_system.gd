class_name SurvivalSystem
extends Node
## Ticks survival needs (hunger, thirst, stamina recovery, fatigue, infection)
## and binds consumable usage from InventoryManager into PlayerStats.

@export var hunger_drain_per_sec: float = 0.085
@export var thirst_drain_per_sec: float = 0.125
@export var fatigue_gain_per_sec: float = 0.045
@export var stamina_regen_per_sec: float = 16.0
@export var starvation_damage_per_sec: float = 0.75
@export var dehydration_damage_per_sec: float = 1.35
@export var infection_growth_per_sec: float = 0.18
@export var severe_infection_damage_per_sec: float = 0.9

@onready var stats: PlayerStats = get_parent().get_node_or_null("PlayerStats") as PlayerStats
@onready var controller: PlayerController = get_parent() as PlayerController

var _warning_cooldown: float = 0.0


func _ready() -> void:
	if not InventoryManager.item_used.is_connected(_on_item_used):
		InventoryManager.item_used.connect(_on_item_used)


func _exit_tree() -> void:
	if InventoryManager != null and InventoryManager.item_used.is_connected(_on_item_used):
		InventoryManager.item_used.disconnect(_on_item_used)


func _process(delta: float) -> void:
	if stats == null or stats.is_dead or not GameManager.is_gameplay_active():
		return

	var sprinting := controller != null and controller.is_sprinting
	var effort_mult := 1.45 if sprinting else 1.0
	var weather_fatigue_mult := 1.4 if GameManager.current_weather == "Storm" else (1.15 if TimeManager.is_night() else 1.0)

	# Hunger & thirst drain gently over time
	stats.modify_hunger(-hunger_drain_per_sec * effort_mult * delta)
	stats.modify_thirst(-thirst_drain_per_sec * effort_mult * delta)
	stats.modify_fatigue(fatigue_gain_per_sec * effort_mult * weather_fatigue_mult * delta)

	# Stamina recovery when not sprinting or actively gathering
	var gathering := controller != null and controller.interaction != null and controller.interaction.is_gathering()
	if not sprinting and not gathering:
		var regen := stamina_regen_per_sec
		if stats.fatigue > 65.0:
			regen *= 0.55
		if stats.thirst < 15.0:
			regen *= 0.7
		stats.recover_stamina(regen * delta)

	# Consequences when depleted
	if stats.hunger <= 0.0:
		stats.apply_damage(starvation_damage_per_sec * delta, "Starvation")
	if stats.thirst <= 0.0:
		stats.apply_damage(dehydration_damage_per_sec * delta, "Dehydration")

	# Infection progression if exposed
	if stats.infection > 0.0:
		stats.add_infection(infection_growth_per_sec * delta)
		if stats.infection >= 50.0:
			stats.apply_damage(severe_infection_damage_per_sec * delta, "Severe Infection")
		if stats.infection >= 100.0:
			stats.apply_damage(stats.max_health, "Overwhelming Infection")

	_tick_warnings(delta)


func _tick_warnings(delta: float) -> void:
	if _warning_cooldown > 0.0:
		_warning_cooldown -= delta
		return
	if stats.thirst <= 15.0:
		GameManager.notify("You are severely dehydrated! Drink water soon.", "warning")
		_warning_cooldown = 18.0
	elif stats.hunger <= 15.0:
		GameManager.notify("You are starving! Find food soon.", "warning")
		_warning_cooldown = 18.0
	elif stats.infection >= 40.0:
		GameManager.notify("Infection is spreading! Use Antibiotics.", "warning")
		_warning_cooldown = 18.0
	elif stats.fatigue >= 80.0:
		GameManager.notify("Exhausted — stamina recovery is slowed.", "warning")
		_warning_cooldown = 22.0


func _on_item_used(item_data: ItemData, _slot_idx: int) -> void:
	if stats != null and item_data != null:
		stats.consume_item(item_data)
