class_name FlareDecoy
extends Node2D
## Burning red road flare dropped on the ground: illuminates darkness and pulses
## loud acoustic lures every 1.4s for 10 seconds to pull zombies away from the player.

const DURATION_SEC: float = 10.0
const PULSE_INTERVAL: float = 1.4
const LURE_RADIUS: float = 420.0
const LIGHT_TEX: Texture2D = preload("res://assets/effects/soft_radial_light.png")

var _time_left: float = DURATION_SEC
var _pulse_timer: float = 0.05
var _flicker: float = 0.0
var _light: PointLight2D = null
var _sparks: CPUParticles2D = null


func _ready() -> void:
	z_index = 8
	_light = PointLight2D.new()
	_light.texture = LIGHT_TEX
	_light.color = Color(1.0, 0.28, 0.22, 1.0)
	_light.energy = 1.45
	_light.texture_scale = 1.5
	add_child(_light)

	_sparks = CPUParticles2D.new()
	_sparks.amount = 14
	_sparks.lifetime = 0.55
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 40.0
	_sparks.gravity = Vector2(0, -24)
	_sparks.initial_velocity_min = 24.0
	_sparks.initial_velocity_max = 52.0
	_sparks.scale_amount_min = 2.0
	_sparks.scale_amount_max = 3.2
	_sparks.color = Color(1.0, 0.42, 0.28, 0.9)
	add_child(_sparks)

	AudioManager.play_named_sfx_at("flare_hiss", global_position, -2.0)
	GameManager.notify("Dropped Road Flare — luring nearby infected!", "info")


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return
	_time_left -= delta
	_flicker += delta * 18.0
	if _light != null:
		_light.energy = (1.35 + sin(_flicker) * 0.22) * clampf(_time_left / 2.0, 0.0, 1.0)
	_pulse_timer -= delta
	if _pulse_timer <= 0.0:
		_pulse_timer = PULSE_INTERVAL
		GameManager.emit_noise(global_position, LURE_RADIUS, "flare")
	if _time_left <= 0.0:
		queue_free()
