class_name WatchtowerStructure
extends PlaceableStructure
## Elevated lookout structure: stepping inside its watch zone zooms out the Camera2D
## smoothly and doubles Mini-Map infected radar range.

@onready var lookout_zone: Area2D = $LookoutZone
@onready var beacon_light: PointLight2D = $BeaconLight


func _ready() -> void:
	structure_id = "watchtower"
	max_health = 200.0
	super._ready()
	if lookout_zone != null:
		lookout_zone.body_entered.connect(_on_body_entered)
		lookout_zone.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameManager.watchtower_active = true
		GameManager.notify("Watchtower Vantage: Extended vision & Mini-Map radar active.", "info")


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		GameManager.watchtower_active = false


func _exit_tree() -> void:
	super._exit_tree()
	if GameManager != null:
		GameManager.watchtower_active = false
