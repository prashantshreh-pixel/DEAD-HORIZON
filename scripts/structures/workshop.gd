class_name WorkshopStructure
extends PlaceableStructure
## Tier-3 industrial crafting station unlocking Workshop & Workbench schematics.

@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "workshop"
	crafting_station_tag = "Workshop"
	super._ready()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	GameManager.crafting_open_requested.emit(["Workbench", "Workshop"])
