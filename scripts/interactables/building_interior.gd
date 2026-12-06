extends Node2D
## Enterable building controller: fades roof smoothly when the player steps inside
## and registers location discovery with GameManager.

@export var location_id: String = "greenfield_abandoned_house"
@export var location_display_name: String = "Abandoned Farmhouse"

@onready var roof_overlay: Node2D = $RoofOverlay
@onready var interior_trigger: Area2D = $InteriorTrigger
@onready var front_door_interact: Interactable = $FrontDoor/InteractZone

var _roof_tween: Tween = null


func _ready() -> void:
	if interior_trigger != null:
		interior_trigger.body_entered.connect(_on_interior_body_entered)
		interior_trigger.body_exited.connect(_on_interior_body_exited)


func get_door_interactable() -> Interactable:
	return front_door_interact


func _on_interior_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_fade_roof(0.06)
	GameManager.discover_location(location_id, location_display_name)


func _on_interior_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_fade_roof(1.0)


func _fade_roof(target_alpha: float) -> void:
	if roof_overlay == null:
		return
	if _roof_tween != null and _roof_tween.is_valid():
		_roof_tween.kill()
	_roof_tween = create_tween()
	_roof_tween.tween_property(roof_overlay, "modulate:a", target_alpha, 0.22).set_trans(Tween.TRANS_SINE)
