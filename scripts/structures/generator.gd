class_name GeneratorStructure
extends PlaceableStructure
## Fuel-powered safehouse floodlight generator. Casts wide perimeter light at night
## while emitting periodic loud noise (380px) that can attract nearby infected.

const MAX_FUEL_SECONDS: float = 600.0
const FUEL_CAN_GAIN: float = 300.0
const NOISE_RADIUS: float = 380.0
const NOISE_INTERVAL: float = 3.5

var fuel_seconds: float = 240.0
var is_running: bool = true
var _noise_timer: float = 2.0
var _hum_time: float = 0.0
var _last_prompt_mins: int = -2

@onready var flood_light: PointLight2D = $PointLight2D
@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "generator"
	super._ready()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
	_sync_visuals()


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return
	if not is_running:
		set_process(false)
		return
	fuel_seconds = maxf(0.0, fuel_seconds - delta)
	_hum_time += delta * 18.0
	if sprite != null:
		sprite.position.x = sin(_hum_time) * 0.5
	_noise_timer -= delta
	if _noise_timer <= 0.0:
		_noise_timer = NOISE_INTERVAL
		GameManager.emit_noise(global_position, NOISE_RADIUS, "generator")
	if fuel_seconds <= 0.0:
		is_running = false
		_sync_visuals()
		GameManager.notify("Power Generator ran out of fuel.", "warning")
	else:
		_update_prompt()


func _on_interacted(_actor: Node) -> void:
	if fuel_seconds < MAX_FUEL_SECONDS - 10.0 and InventoryManager.remove_item("fuel_can", 1):
		fuel_seconds = minf(MAX_FUEL_SECONDS, fuel_seconds + FUEL_CAN_GAIN)
		is_running = true
		_sync_visuals()
		AudioManager.play_named_sfx("build_place", -5.0)
		GameManager.notify("Refueled Generator (+5 min power).", "loot")
		return
	if fuel_seconds > 0.0:
		is_running = not is_running
		_sync_visuals()
		AudioManager.play_named_sfx("flashlight_click", -3.0)
		GameManager.notify("Generator %s." % ("STARTED" if is_running else "SHUT OFF"), "info")
	else:
		GameManager.notify("Need a Fuel Can to power the Generator.", "warning")


func _sync_visuals() -> void:
	if flood_light != null:
		flood_light.enabled = is_running
	if sprite != null and not is_running:
		sprite.position.x = 0.0
	set_process(is_running)
	_last_prompt_mins = -2
	_update_prompt()


func _update_prompt() -> void:
	if interact_zone == null:
		return
	var mins := int(ceilf(fuel_seconds / 60.0)) if is_running else -1
	if mins == _last_prompt_mins:
		return
	_last_prompt_mins = mins
	if is_running:
		interact_zone.prompt_action = "Generator ON (%dm | Refuel/Toggle)" % mins
	else:
		interact_zone.prompt_action = "Start / Refuel Generator (Fuel Can)"
	interact_zone.display_name = ""


func serialize() -> Dictionary:
	var d := super.serialize()
	d["fuel_seconds"] = snappedf(fuel_seconds, 0.1)
	d["is_running"] = is_running
	return d


func deserialize(data: Dictionary) -> void:
	super.deserialize(data)
	fuel_seconds = float(data.get("fuel_seconds", 0.0))
	is_running = bool(data.get("is_running", false))
	_sync_visuals()
