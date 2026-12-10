class_name LightingController
extends Node
## Drives smooth 24-hour Overgrown-Twilight CanvasModulate lighting across
## Morning (06-12), Daytime (12-18), Sunset (18-21), and Night (21-06),
## combined cleanly with WeatherManager conditions.

var _canvas_modulate: CanvasModulate = null
var _target_tint: Color = Color.WHITE


func _ready() -> void:
	_canvas_modulate = CanvasModulate.new()
	_canvas_modulate.color = _compute_target_tint()
	add_child(_canvas_modulate)
	if not TimeManager.phase_changed.is_connected(_on_phase_changed):
		TimeManager.phase_changed.connect(_on_phase_changed)


func _process(delta: float) -> void:
	if _canvas_modulate == null:
		return
	_target_tint = _compute_target_tint()
	_canvas_modulate.color = _canvas_modulate.color.lerp(_target_tint, clampf(delta * 2.8, 0.0, 1.0))


func get_darkness_factor() -> float:
	var hour := TimeManager.current_hour
	if hour >= 21.0 or hour < 5.5:
		return 1.0
	if hour >= 5.5 and hour < 8.0:
		return 1.0 - (hour - 5.5) / 2.5
	if hour >= 18.0 and hour < 21.0:
		return (hour - 18.0) / 3.0
	return 0.0


func _compute_target_tint() -> Color:
	var hour := TimeManager.current_hour
	var time_tint := Color.WHITE

	if hour >= 5.5 and hour < 8.5:
		# Dawn -> crisp Morning
		var t := (hour - 5.5) / 3.0
		if t < 0.45:
			time_tint = Color("#1A2238").lerp(Color("#B8C6DF"), t / 0.45)
		else:
			time_tint = Color("#B8C6DF").lerp(Color.WHITE, (t - 0.45) / 0.55)
	elif hour >= 8.5 and hour < 17.5:
		# Clear Daylight
		time_tint = Color.WHITE
	elif hour >= 17.5 and hour < 21.0:
		# Golden-amber Sunset -> Dusk Violet -> Deep Night
		var t := (hour - 17.5) / 3.5
		if t < 0.45:
			time_tint = Color.WHITE.lerp(Color("#F0AE6C"), t / 0.45)
		elif t < 0.78:
			time_tint = Color("#F0AE6C").lerp(Color("#694D68"), (t - 0.45) / 0.33)
		else:
			time_tint = Color("#694D68").lerp(Color("#1A2238"), (t - 0.78) / 0.22)
	else:
		# Deep Night (21:00 - 05:30) — PointLight2D sources punch cleanly through darkness
		time_tint = Color("#1A2238")

	var weather_tint := Color.WHITE
	match GameManager.current_weather:
		"Fog":
			weather_tint = Color(0.86, 0.90, 0.92, 1.0)
		"Rain":
			weather_tint = Color(0.80, 0.85, 0.92, 1.0)
		"Storm":
			weather_tint = Color(0.64, 0.69, 0.78, 1.0)

	return time_tint * weather_tint


func _on_phase_changed(new_phase: TimeManager.DayPhase) -> void:
	if not GameManager.is_gameplay_active():
		return
	match new_phase:
		TimeManager.DayPhase.SUNSET:
			GameManager.notify("Sunset approaching — return to shelter or ready your flashlight [F].", "warning")
		TimeManager.DayPhase.NIGHT:
			GameManager.notify("Night has fallen. Infected are faster and more alert in the dark!", "warning")
		TimeManager.DayPhase.MORNING:
			GameManager.notify("Dawn breaks over %s — Day %d." % [GameManager.get_current_region_name(), TimeManager.current_day], "loot")
