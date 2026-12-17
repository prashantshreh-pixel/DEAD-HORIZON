class_name CampfireStructure
extends PlaceableStructure
## Fuelable safehouse Campfire providing flickering warm light, embers, and nearby warmth/fatigue relief.

const MAX_FUEL_SECONDS: float = 360.0
const WOOD_FUEL_GAIN: float = 120.0
const WARMTH_RADIUS: float = 120.0
const WARMTH_RADIUS_SQ: float = 120.0 * 120.0

@export var starting_fuel: float = 180.0
@export var lit_texture: Texture2D
@export var unlit_texture: Texture2D

var fuel_seconds: float = 180.0
var is_lit: bool = true

var _flicker_time: float = 0.0
var _embers: CPUParticles2D = null
var _last_prompt_mins: int = -2

@onready var fire_light: PointLight2D = $PointLight2D
@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "campfire"
	crafting_station_tag = "Campfire"
	super._ready()
	fuel_seconds = starting_fuel
	is_lit = fuel_seconds > 0.0
	_setup_embers()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
	_sync_fire_visuals()


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return

	if not is_lit:
		set_process(false)
		return

	fuel_seconds = maxf(0.0, fuel_seconds - delta)
	_flicker_time += delta * 7.5
	if fire_light != null:
		fire_light.energy = 1.12 + sin(_flicker_time) * 0.1 + cos(_flicker_time * 2.3) * 0.06
		fire_light.texture_scale = 1.35 + sin(_flicker_time * 1.4) * 0.04
	_apply_nearby_warmth(delta)
	if fuel_seconds <= 0.0:
		is_lit = false
		_sync_fire_visuals()
		GameManager.notify("A campfire burned out.", "info")
	elif interact_zone != null:
		_update_prompt()


func _apply_nearby_warmth(delta: float) -> void:
	var player := GameManager.active_player
	if player == null or not (player is PlayerController):
		return
	if global_position.distance_squared_to(player.global_position) <= WARMTH_RADIUS_SQ:
		var stats: PlayerStats = (player as PlayerController).stats
		if stats != null and not stats.is_dead:
			stats.modify_fatigue(-2.4 * delta)
			stats.modify_temperature(11.0 * delta)


func _on_interacted(_actor: Node) -> void:
	if is_lit and fuel_seconds >= 90.0:
		GameManager.crafting_open_requested.emit(["Campfire"])
		return
	if InventoryManager.remove_item("wood", 1):
		fuel_seconds = minf(MAX_FUEL_SECONDS, fuel_seconds + WOOD_FUEL_GAIN)
		is_lit = true
		_sync_fire_visuals()
		GameManager.notify("Stoked Campfire (+2 min fuel). Interact again or press [C] to cook!", "loot")
	elif is_lit:
		GameManager.crafting_open_requested.emit(["Campfire"])
	else:
		GameManager.notify("Need 1 Wood to light the Campfire.", "warning")


func _update_prompt() -> void:
	var mins := int(ceilf(fuel_seconds / 60.0)) if is_lit else -1
	if mins == _last_prompt_mins:
		return
	_last_prompt_mins = mins
	if is_lit:
		interact_zone.prompt_action = "Cook / Stoke (%dm left)" % mins
		interact_zone.display_name = ""
	else:
		interact_zone.prompt_action = "Light Campfire (1 Wood)"
		interact_zone.display_name = ""


func _sync_fire_visuals() -> void:
	if sprite != null:
		sprite.texture = lit_texture if is_lit else unlit_texture
	if fire_light != null:
		fire_light.enabled = is_lit
	if _embers != null:
		_embers.emitting = is_lit
	set_process(is_lit)
	if interact_zone != null:
		_last_prompt_mins = -2
		_update_prompt()


func _setup_embers() -> void:
	_embers = CPUParticles2D.new()
	_embers.amount = 10
	_embers.lifetime = 0.9
	_embers.direction = Vector2(0, -1)
	_embers.spread = 28.0
	_embers.gravity = Vector2(0, -18)
	_embers.initial_velocity_min = 14.0
	_embers.initial_velocity_max = 28.0
	_embers.scale_amount_min = 1.5
	_embers.scale_amount_max = 2.5
	_embers.color = Color("#EBB258")
	_embers.position = Vector2(0, -14)
	_embers.emitting = is_lit
	add_child(_embers)


func serialize() -> Dictionary:
	var d := super.serialize()
	d["fuel_seconds"] = snappedf(fuel_seconds, 0.1)
	d["is_lit"] = is_lit
	return d


func deserialize(data: Dictionary) -> void:
	super.deserialize(data)
	fuel_seconds = float(data.get("fuel_seconds", 0.0))
	is_lit = bool(data.get("is_lit", fuel_seconds > 0.0))
	_sync_fire_visuals()
