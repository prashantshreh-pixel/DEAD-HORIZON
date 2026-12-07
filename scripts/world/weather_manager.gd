class_name WeatherManager
extends Node
## Drives dynamic Day/Night atmosphere tinting (CanvasModulate) combined with
## Phase 3 weather events (Clear, Fog, Rain, Storm) and visual particle/fog overlays.

const WEATHER_STATES: Array[String] = ["Clear", "Fog", "Rain", "Storm"]

@export var auto_weather_change_interval_sec: float = 180.0

var _weather_index: int = 0
var _weather_timer: float = 180.0
var _canvas_modulate: CanvasModulate = null
var _overlay_layer: CanvasLayer = null
var _fog_rect: ColorRect = null
var _rain_particles: CPUParticles2D = null
var _target_tint: Color = Color.WHITE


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

	_update_atmosphere_tint(delta)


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
				_fog_rect.color = Color(0.68, 0.74, 0.76, 0.24)
			"Storm":
				_fog_rect.color = Color(0.14, 0.18, 0.24, 0.22)
			"Rain":
				_fog_rect.color = Color(0.24, 0.30, 0.36, 0.12)
			_:
				_fog_rect.color = Color(0.0, 0.0, 0.0, 0.0)

	if _rain_particles != null:
		var is_wet := (weather_name == "Rain" or weather_name == "Storm")
		_rain_particles.emitting = is_wet
		_rain_particles.amount = 140 if weather_name == "Storm" else 75
		_rain_particles.initial_velocity_min = 480.0 if weather_name == "Storm" else 340.0
		_rain_particles.initial_velocity_max = 620.0 if weather_name == "Storm" else 420.0

	if announce:
		GameManager.notify("Weather shifting: %s" % weather_name, "info")


func _update_atmosphere_tint(delta: float) -> void:
	if _canvas_modulate == null:
		return
	var hour := TimeManager.current_hour
	var time_tint := Color.WHITE
	if hour >= 6.0 and hour < 9.0:
		var t := (hour - 6.0) / 3.0
		time_tint = Color("#9BA8C4").lerp(Color.WHITE, t)
	elif hour >= 9.0 and hour < 17.5:
		time_tint = Color.WHITE
	elif hour >= 17.5 and hour < 21.0:
		var t := (hour - 17.5) / 3.5
		if t < 0.5:
			time_tint = Color.WHITE.lerp(Color("#F2B679"), t * 2.0)
		else:
			time_tint = Color("#F2B679").lerp(Color("#323B58"), (t - 0.5) * 2.0)
	else:
		time_tint = Color("#2C3552")

	var weather_tint := Color.WHITE
	match GameManager.current_weather:
		"Fog":
			weather_tint = Color(0.88, 0.92, 0.94, 1.0)
		"Rain":
			weather_tint = Color(0.82, 0.86, 0.92, 1.0)
		"Storm":
			weather_tint = Color(0.68, 0.72, 0.80, 1.0)

	_target_tint = time_tint * weather_tint
	_canvas_modulate.color = _canvas_modulate.color.lerp(_target_tint, clampf(delta * 2.5, 0.0, 1.0))


func _build_visual_layers() -> void:
	_canvas_modulate = CanvasModulate.new()
	_canvas_modulate.color = Color.WHITE
	add_child(_canvas_modulate)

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
