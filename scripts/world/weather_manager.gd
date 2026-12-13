class_name WeatherManager
extends Node
## Drives Phase 3 weather states (Clear, Fog, Rain, Storm) and visual particle/fog overlays.
## Ambient CanvasModulate lighting is coordinated cleanly by LightingController.

const WEATHER_STATES: Array[String] = ["Clear", "Fog", "Rain", "Storm"]
const COLOR_FOG := Color(0.66, 0.72, 0.75, 0.24)
const COLOR_STORM := Color(0.12, 0.16, 0.22, 0.22)
const COLOR_RAIN := Color(0.22, 0.28, 0.34, 0.12)
const COLOR_CLEAR := Color(0.0, 0.0, 0.0, 0.0)

@export var auto_weather_change_interval_sec: float = 180.0

var _weather_index: int = 0
var _weather_timer: float = 180.0
var _overlay_layer: CanvasLayer = null
var _fog_rect: ColorRect = null
var _rain_particles: CPUParticles2D = null


func _ready() -> void:
	_weather_timer = auto_weather_change_interval_sec
	_build_visual_layers()
	_apply_weather_state("Clear", false)


func _process(delta: float) -> void:
	if GameManager.is_gameplay_active():
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			_weather_timer = auto_weather_change_interval_sec
			_roll_next_weather()


func cycle_weather() -> String:
	_weather_index = (_weather_index + 1) % WEATHER_STATES.size()
	var next_w := WEATHER_STATES[_weather_index]
	_apply_weather_state(next_w, true)
	return next_w


func _roll_next_weather() -> void:
	var roll := randf()
	var next_w := "Clear"
	if roll < 0.48:
		next_w = "Clear"
	elif roll < 0.72:
		next_w = "Fog"
	elif roll < 0.90:
		next_w = "Rain"
	else:
		next_w = "Storm"
	_weather_index = WEATHER_STATES.find(next_w)
	_apply_weather_state(next_w, true)


func _apply_weather_state(weather_name: String, announce: bool) -> void:
	GameManager.set_weather(weather_name)
	if _fog_rect != null:
		match weather_name:
			"Fog":
				_fog_rect.color = COLOR_FOG
			"Storm":
				_fog_rect.color = COLOR_STORM
			"Rain":
				_fog_rect.color = COLOR_RAIN
			_:
				_fog_rect.color = COLOR_CLEAR

	if _rain_particles != null:
		var is_wet := (weather_name == "Rain" or weather_name == "Storm")
		_rain_particles.emitting = is_wet
		_rain_particles.amount = 140 if weather_name == "Storm" else 75
		_rain_particles.initial_velocity_min = 480.0 if weather_name == "Storm" else 340.0
		_rain_particles.initial_velocity_max = 620.0 if weather_name == "Storm" else 420.0

	if announce:
		GameManager.notify("Weather shifting: %s" % weather_name, "info")


func _build_visual_layers() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 4
	add_child(_overlay_layer)

	_fog_rect = ColorRect.new()
	_fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fog_rect.color = Color(0, 0, 0, 0)
	_overlay_layer.add_child(_fog_rect)

	_rain_particles = CPUParticles2D.new()
	_rain_particles.position = Vector2(640, -20)
	_rain_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain_particles.emission_rect_extents = Vector2(720, 10)
	_rain_particles.direction = Vector2(-0.22, 1.0).normalized()
	_rain_particles.spread = 4.0
	_rain_particles.gravity = Vector2.ZERO
	_rain_particles.initial_velocity_min = 340.0
	_rain_particles.initial_velocity_max = 420.0
	_rain_particles.lifetime = 1.9
	_rain_particles.scale_amount_min = 2.0
	_rain_particles.scale_amount_max = 2.5
	_rain_particles.color = Color(0.68, 0.82, 0.92, 0.55)
	_rain_particles.emitting = false
	_overlay_layer.add_child(_rain_particles)
