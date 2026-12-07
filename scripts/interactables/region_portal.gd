class_name RegionPortal
extends Interactable
## Trail signpost / boundary portal transitioning the player between interconnected regions.

@export var target_region_id: String = "02_whispering_woods"
@export var target_region_label: String = "Whispering Woods"
@export var spawn_tag: String = "from_greenfield"


func _ready() -> void:
	super._ready()
	display_name = target_region_label
	prompt_action = "Travel to"


func get_prompt_text() -> String:
	return "[E] Travel to %s" % target_region_label


func _on_interact(_actor: Node) -> void:
	GameManager.request_region_travel(target_region_id, spawn_tag)
