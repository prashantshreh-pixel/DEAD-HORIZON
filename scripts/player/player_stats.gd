class_name PlayerStats
extends Node
## Manages the 6 core survival attributes (Health, Hunger, Thirst, Stamina, Fatigue, Infection).

signal health_changed(value: float, max_value: float)
signal hunger_changed(value: float, max_value: float)
signal thirst_changed(value: float, max_value: float)
signal stamina_changed(value: float, max_value: float)
signal fatigue_changed(value: float, max_value: float)
signal infection_changed(value: float, max_value: float)
signal damaged(amount: float, cause: String)
signal player_died(cause: String)

const MAX_STAT: float = 100.0

@export var max_health: float = 100.0
@export var max_hunger: float = 100.0
@export var max_thirst: float = 100.0
@export var max_stamina: float = 100.0

var health: float = 100.0
var hunger: float = 85.0
var thirst: float = 70.0
var stamina: float = 90.0
var fatigue: float = 20.0
var infection: float = 0.0

var is_dead: bool = false
var _exhausted_lock: bool = false


func _ready() -> void:
	_emit_all()


func reset_stats() -> void:
	health = max_health
	hunger = 85.0
	thirst = 70.0
	stamina = 90.0
	fatigue = 20.0
	infection = 0.0
	is_dead = false
	_exhausted_lock = false
	_emit_all()


func apply_damage(amount: float, cause: String = "Injuries", infection_exposure: float = 0.0) -> void:
	if is_dead or amount <= 0.0:
		return
	var final_dmg := amount
	if cause.ends_with("Attack"):
		var reduction := 0.0
		for eq_name in ["Body", "Head"]:
			var eq_item := InventoryManager.get_equipped_item_data(eq_name)
			if eq_item != null:
				reduction += eq_item.damage_reduction
		final_dmg = amount * (1.0 - clampf(reduction, 0.0, 0.75))
	health = clampf(health - final_dmg, 0.0, max_health)
	health_changed.emit(health, max_health)
	damaged.emit(final_dmg, cause)

	if infection_exposure > 0.0:
		add_infection(infection_exposure)

	if health <= 0.0:
		is_dead = true
		GameManager.set_state(GameManager.GameState.DEAD)
		player_died.emit(cause)


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	health = clampf(health + amount, 0.0, max_health)
	health_changed.emit(health, max_health)


func modify_hunger(delta_val: float) -> void:
	if is_dead:
		return
	var next_val := clampf(hunger + delta_val, 0.0, max_hunger)
	if not is_equal_approx(next_val, hunger):
		hunger = next_val
		hunger_changed.emit(hunger, max_hunger)


func modify_thirst(delta_val: float) -> void:
	if is_dead:
		return
	var next_val := clampf(thirst + delta_val, 0.0, max_thirst)
	if not is_equal_approx(next_val, thirst):
		thirst = next_val
		thirst_changed.emit(thirst, max_thirst)


func drain_stamina(amount: float) -> bool:
	if is_dead or amount <= 0.0:
		return false
	var next_val := clampf(stamina - amount, 0.0, max_stamina)
	if not is_equal_approx(next_val, stamina):
		stamina = next_val
		stamina_changed.emit(stamina, max_stamina)
	if stamina <= 0.5:
		_exhausted_lock = true
	return stamina > 0.0


func recover_stamina(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var next_val := clampf(stamina + amount, 0.0, max_stamina)
	if not is_equal_approx(next_val, stamina):
		stamina = next_val
		stamina_changed.emit(stamina, max_stamina)
	if _exhausted_lock and stamina >= 15.0:
		_exhausted_lock = false


func can_sprint() -> bool:
	return not is_dead and not _exhausted_lock and stamina > 2.0


func can_gather() -> bool:
	return not is_dead and not _exhausted_lock and stamina > 1.0


func modify_fatigue(delta_val: float) -> void:
	if is_dead:
		return
	var next_val := clampf(fatigue + delta_val, 0.0, MAX_STAT)
	if not is_equal_approx(next_val, fatigue):
		fatigue = next_val
		fatigue_changed.emit(fatigue, MAX_STAT)


func add_infection(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var was_zero := infection <= 0.0
	infection = clampf(infection + amount, 0.0, MAX_STAT)
	infection_changed.emit(infection, MAX_STAT)
	if was_zero and infection > 0.0:
		GameManager.notify("You were infected! Treat it with Antibiotics.", "warning")


func reduce_infection(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	infection = clampf(infection - amount, 0.0, MAX_STAT)
	infection_changed.emit(infection, MAX_STAT)


func consume_item(item: ItemData) -> void:
	if is_dead or item == null or not item.is_consumable:
		return
	var effects: Array[String] = []
	if item.health_restore > 0.0:
		heal(item.health_restore)
		effects.append("+%.0f HP" % item.health_restore)
	if item.hunger_restore > 0.0:
		modify_hunger(item.hunger_restore)
		effects.append("+%.0f Hunger" % item.hunger_restore)
	if item.thirst_restore > 0.0:
		modify_thirst(item.thirst_restore)
		effects.append("+%.0f Thirst" % item.thirst_restore)
	if item.stamina_restore > 0.0:
		recover_stamina(item.stamina_restore)
		effects.append("+%.0f Stamina" % item.stamina_restore)
	if item.fatigue_reduce > 0.0:
		modify_fatigue(-item.fatigue_reduce)
		effects.append("-%.0f Fatigue" % item.fatigue_reduce)
	if item.infection_reduce > 0.0:
		reduce_infection(item.infection_reduce)
		effects.append("-%.0f Infection" % item.infection_reduce)
	if not effects.is_empty():
		GameManager.notify("%s: %s" % [item.display_name, ", ".join(effects)], "loot")


func rest_hours(hours: float) -> void:
	if is_dead or hours <= 0.0:
		return
	modify_fatigue(-hours * 12.0)
	recover_stamina(max_stamina)
	modify_hunger(-hours * 2.5)
	modify_thirst(-hours * 3.5)
	if hunger > 45.0 and thirst > 45.0 and infection <= 0.0:
		heal(hours * 4.5)


func _emit_all() -> void:
	health_changed.emit(health, max_health)
	hunger_changed.emit(hunger, max_hunger)
	thirst_changed.emit(thirst, max_thirst)
	stamina_changed.emit(stamina, max_stamina)
	fatigue_changed.emit(fatigue, MAX_STAT)
	infection_changed.emit(infection, MAX_STAT)


func serialize() -> Dictionary:
	return {
		"health": snappedf(health, 0.1),
		"hunger": snappedf(hunger, 0.1),
		"thirst": snappedf(thirst, 0.1),
		"stamina": snappedf(stamina, 0.1),
		"fatigue": snappedf(fatigue, 0.1),
		"infection": snappedf(infection, 0.1),
	}


func deserialize(data: Dictionary) -> void:
	health = clampf(float(data.get("health", max_health)), 0.0, max_health)
	hunger = clampf(float(data.get("hunger", 85.0)), 0.0, max_hunger)
	thirst = clampf(float(data.get("thirst", 70.0)), 0.0, max_thirst)
	stamina = clampf(float(data.get("stamina", 90.0)), 0.0, max_stamina)
	fatigue = clampf(float(data.get("fatigue", 20.0)), 0.0, MAX_STAT)
	infection = clampf(float(data.get("infection", 0.0)), 0.0, MAX_STAT)
	is_dead = (health <= 0.0)
	_exhausted_lock = (stamina <= 1.0)
	_emit_all()
