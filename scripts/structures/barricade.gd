class_name BarricadeStructure
extends PlaceableStructure
## Destructible safehouse barrier blocking infected paths; repairable with 1 Wood.

const REPAIR_AMOUNT: float = 45.0

@onready var interact_zone: Interactable = $InteractZone
@onready var health_bar: ProgressBar = $HealthBar


func _ready() -> void:
	structure_id = "wooden_barricade"
	max_health = 140.0
	super._ready()
	add_to_group("barricades")
	if health_bar != null:
		health_bar.max_value = max_health
		health_bar.value = current_health
		health_bar.visible = false
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
		_update_prompt()


func _on_health_updated() -> void:
	if health_bar != null:
		health_bar.value = current_health
		health_bar.visible = current_health < max_health and current_health > 0.0
	_update_prompt()


func _on_interacted(_actor: Node) -> void:
	if current_health >= max_health:
		GameManager.notify("Wooden Barricade is intact (%d/%d HP)." % [int(current_health), int(max_health)], "info")
		return
	if InventoryManager.remove_item("wood", 1):
		repair(REPAIR_AMOUNT)
		GameManager.notify("Repaired Wooden Barricade (%d/%d HP)." % [int(current_health), int(max_health)], "loot")
	else:
		GameManager.notify("Need 1 Wood to repair Barricade.", "warning")


func _update_prompt() -> void:
	if interact_zone == null:
		return
	if current_health < max_health:
		interact_zone.prompt_action = "Repair Barricade (1 Wood | %d/%d)" % [int(current_health), int(max_health)]
	else:
		interact_zone.prompt_action = "Barricade (%d/%d HP)" % [int(current_health), int(max_health)]
	interact_zone.display_name = ""
