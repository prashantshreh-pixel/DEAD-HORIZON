extends Node
## In-game clock and day/night cycle progression (default: 24 real minutes = 1 full day).

enum DayPhase {
	MORNING,  # 06:00 - 12:00
	DAY,      # 12:00 - 18:00
	SUNSET,   # 18:00 - 21:00
	NIGHT,    # 21:00 - 06:00
}

const REAL_SECONDS_PER_GAME_HOUR: float = 60.0
const START_HOUR: float = 7.5  # 07:30 Morning

signal time_updated(day: int, hour: float)
signal phase_changed(new_phase: DayPhase)
signal day_passed(new_day: int)

var current_day: int = 1
var current_hour: float = START_HOUR
var time_scale: float = 1.0
var is_running: bool = false
var _last_phase: DayPhase = DayPhase.MORNING


func _ready() -> void:
	_last_phase = get_phase()


func _process(delta: float) -> void:
	if not is_running or not GameManager.is_gameplay_active():
		return
	var delta_hours := (delta * time_scale) / REAL_SECONDS_PER_GAME_HOUR
	advance_hours(delta_hours)


func reset_clock() -> void:
	current_day = 1
	current_hour = START_HOUR
	_last_phase = get_phase()
	time_updated.emit(current_day, current_hour)
	phase_changed.emit(_last_phase)


func advance_hours(hours: float) -> void:
	if hours <= 0.0:
		return
	current_hour += hours
	while current_hour >= 24.0:
		current_hour -= 24.0
		current_day += 1
		day_passed.emit(current_day)

	var new_phase := get_phase()
	if new_phase != _last_phase:
		_last_phase = new_phase
		phase_changed.emit(new_phase)

	time_updated.emit(current_day, current_hour)


func get_phase() -> DayPhase:
	if current_hour >= 6.0 and current_hour < 12.0:
		return DayPhase.MORNING
	if current_hour >= 12.0 and current_hour < 18.0:
		return DayPhase.DAY
	if current_hour >= 18.0 and current_hour < 21.0:
		return DayPhase.SUNSET
	return DayPhase.NIGHT


func is_night() -> bool:
	return get_phase() == DayPhase.NIGHT


func get_phase_name() -> String:
	match get_phase():
		DayPhase.MORNING:
			return "Morning"
		DayPhase.DAY:
			return "Daytime"
		DayPhase.SUNSET:
			return "Sunset"
		DayPhase.NIGHT:
			return "Night"
	return "Unknown"


func get_formatted_time() -> String:
	var hour_int := int(floor(current_hour)) % 24
	var minute_int := int(floor((current_hour - floor(current_hour)) * 60.0))
	return "%02d:%02d" % [hour_int, minute_int]


func get_day_time_label() -> String:
	return "Day %d  |  %s  (%s)" % [current_day, get_formatted_time(), get_phase_name()]


func serialize() -> Dictionary:
	return {
		"day": current_day,
		"hour": snappedf(current_hour, 0.001),
	}


func deserialize(data: Dictionary) -> void:
	current_day = maxi(1, int(data.get("day", 1)))
	current_hour = clampf(float(data.get("hour", START_HOUR)), 0.0, 23.999)
	_last_phase = get_phase()
	time_updated.emit(current_day, current_hour)
	phase_changed.emit(_last_phase)
