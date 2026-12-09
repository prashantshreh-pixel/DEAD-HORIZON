class_name WorkbenchStructure
extends PlaceableStructure
## Safehouse Intermediate crafting station unlocking Workbench-tier recipes.

@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "workbench"
	crafting_station_tag = "Workbench"
	super._ready()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)


func _on_interacted(_actor: Node) -> void:
	GameManager.crafting_open_requested.emit(["Workbench"])
