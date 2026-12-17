class_name SpikeTrapStructure
extends PlaceableStructure
## Defensive perimeter trap that damages and slows zombies stepping over it.

const DAMAGE_PER_TRIGGER: float = 28.0
const SELF_WEAR: float = 14.0
const RETRIGGER_COOLDOWN: float = 1.15

@onready var hazard_area: Area2D = $HazardArea
@onready var interact_zone: Interactable = $InteractZone

var _cooldowns: Dictionary = {}


func _ready() -> void:
	structure_id = "spike_trap"
	max_health = 90.0
	super._ready()
	collision_layer = 0
	collision_mask = 0
	if hazard_area != null:
		hazard_area.body_entered.connect(_on_body_entered)
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
		_update_prompt()
	set_process(false)


func _process(delta: float) -> void:
	for eid in _cooldowns.keys():
		var left := float(_cooldowns[eid]) - delta
		if left <= 0.0:
			_cooldowns.erase(eid)
		else:
			_cooldowns[eid] = left
	if _cooldowns.is_empty():
		set_process(false)


func _on_body_entered(body: Node2D) -> void:
	if not (body is ZombieController):
		return
	var z := body as ZombieController
	if z.is_dead:
		return
	var key := z.get_instance_id()
	if _cooldowns.has(key):
		return
	_cooldowns[key] = RETRIGGER_COOLDOWN
	set_process(true)
	z.take_damage(DAMAGE_PER_TRIGGER, Vector2.ZERO, null)
	z.apply_slow(0.45, 2.0)
	AudioManager.play_named_sfx_at("trap_snap", global_position, -3.0, 0.1)
	take_damage(SELF_WEAR)


func _on_health_updated() -> void:
	_update_prompt()


func _on_interacted(_actor: Node) -> void:
	if current_health >= max_health:
		GameManager.notify("Spike Trap is sharp and intact (%d/%d)." % [int(current_health), int(max_health)], "info")
		return
	if InventoryManager.remove_item("wood", 1):
		repair(45.0)
		GameManager.notify("Repaired Spike Trap (%d/%d HP)." % [int(current_health), int(max_health)], "loot")
	else:
		GameManager.notify("Need 1 Wood to repair Spike Trap.", "warning")


func _update_prompt() -> void:
	if interact_zone == null:
		return
	interact_zone.prompt_action = "Repair Spike Trap (1 Wood | %d/%d)" % [int(current_health), int(max_health)] if current_health < max_health else "Spike Trap Armed (%d/%d)" % [int(current_health), int(max_health)]
	interact_zone.display_name = ""
