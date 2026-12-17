extends Node2D
## Enterable building controller: fades roof smoothly when the player steps inside,
## drives the warm interior safehouse lantern at dusk/night, and registers discovery.

@export var location_id: String = "greenfield_abandoned_house"
@export var location_display_name: String = "Abandoned Farmhouse"

@onready var roof_overlay: Node2D = $RoofOverlay
@onready var interior_trigger: Area2D = $InteriorTrigger
@onready var front_door_interact: Interactable = $FrontDoor/InteractZone
@onready var lantern_light: PointLight2D = get_node_or_null("SafehouseLantern") as PointLight2D

var _roof_tween: Tween = null
var _lantern_time: float = 0.0


func _ready() -> void:
	if interior_trigger != null:
		interior_trigger.body_entered.connect(_on_interior_body_entered)
		interior_trigger.body_exited.connect(_on_interior_body_exited)


func _process(delta: float) -> void:
	if lantern_light == null:
		return
	var dark := TimeManager.is_night() or TimeManager.get_phase() == TimeManager.DayPhase.SUNSET
	if not dark and lantern_light.energy <= 0.001:
		if lantern_light.enabled:
			lantern_light.enabled = false
		return
	_lantern_time += delta * 5.0
	var target_energy := (0.76 + sin(_lantern_time) * 0.05) if dark else 0.0
	lantern_light.energy = lerpf(lantern_light.energy, target_energy, clampf(delta * 3.0, 0.0, 1.0))
	if not dark and lantern_light.energy < 0.01:
		lantern_light.energy = 0.0
	lantern_light.enabled = lantern_light.energy > 0.02


func get_door_interactable() -> Interactable:
	return front_door_interact


func _on_interior_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	GameManager.is_player_indoors = true
	_fade_roof(0.06)
	GameManager.discover_location(location_id, location_display_name)


func _on_interior_body_exited(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	GameManager.is_player_indoors = false
	_fade_roof(1.0)


func _fade_roof(target_alpha: float) -> void:
	if roof_overlay == null:
		return
	if _roof_tween != null and _roof_tween.is_valid():
		_roof_tween.kill()
	_roof_tween = create_tween()
	_roof_tween.tween_property(roof_overlay, "modulate:a", target_alpha, 0.22).set_trans(Tween.TRANS_SINE)


func _exit_tree() -> void:
	if GameManager != null:
		GameManager.is_player_indoors = false
	if _roof_tween != null and _roof_tween.is_valid():
		_roof_tween.kill()
