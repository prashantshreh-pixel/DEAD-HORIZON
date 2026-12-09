class_name StorageCrateStructure
extends PlaceableStructure
## Player-built safehouse storage crate with 20 persistent slots.

@onready var container: LootContainer = $InteractZone


func _ready() -> void:
	structure_id = "storage_crate"
	super._ready()
	if container != null:
		container.entity_id = entity_id
		container.slot_count = 20
		container.is_initialized = true
		container.container_label = "Safehouse Storage"
		container.display_name = "Safehouse Storage"
		container._ensure_slot_array()


func serialize() -> Dictionary:
	var d := super.serialize()
	if container != null:
		d["container"] = container.serialize()
	return d


func deserialize(data: Dictionary) -> void:
	super.deserialize(data)
	if container != null and data.has("container") and data["container"] is Dictionary:
		container.deserialize(data["container"])
