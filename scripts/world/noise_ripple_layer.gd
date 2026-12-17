class_name NoiseRippleLayer
extends Node2D
## Renders crisp expanding acoustic sound-wave rings in world space whenever
## GameManager.noise_emitted fires, making noise-management tactics immediately readable.

const MAX_RIPPLES: int = 18
const COLOR_LOUD := Color(0.92, 0.36, 0.28, 0.75)
const COLOR_FLARE := Color(1.0, 0.58, 0.28, 0.82)
const COLOR_MEDIUM := Color(0.86, 0.64, 0.32, 0.58)
const COLOR_QUIET := Color(0.62, 0.82, 0.88, 0.42)

## Each entry: { "pos": Vector2, "max_r": float, "age": float, "dur": float, "color": Color }
var _ripples: Array[Dictionary] = []


func _ready() -> void:
	z_index = 25
	set_process(false)
	if not GameManager.noise_emitted.is_connected(_on_noise_emitted):
		GameManager.noise_emitted.connect(_on_noise_emitted)


func _exit_tree() -> void:
	if GameManager != null and GameManager.noise_emitted.is_connected(_on_noise_emitted):
		GameManager.noise_emitted.disconnect(_on_noise_emitted)
	_ripples.clear()


func _on_noise_emitted(origin: Vector2, radius: float, source_tag: String) -> void:
	if radius < 40.0:
		return
	if _ripples.size() >= MAX_RIPPLES:
		_ripples.remove_at(0)
	var col := COLOR_MEDIUM
	if source_tag == "gunshot" or source_tag == "breach" or radius >= 360.0:
		col = COLOR_LOUD
	elif source_tag == "flare":
		col = COLOR_FLARE
	elif radius <= 120.0:
		col = COLOR_QUIET
	_ripples.append({
		"pos": origin,
		"max_r": minf(radius, 420.0),
		"age": 0.0,
		"dur": 0.62 if radius >= 300.0 else 0.46,
		"color": col,
	})
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	for i in range(_ripples.size() - 1, -1, -1):
		_ripples[i]["age"] = float(_ripples[i]["age"]) + delta
		if float(_ripples[i]["age"]) >= float(_ripples[i]["dur"]):
			_ripples.remove_at(i)
	queue_redraw()
	if _ripples.is_empty():
		set_process(false)


func _draw() -> void:
	for r in _ripples:
		var t := clampf(float(r["age"]) / maxf(float(r["dur"]), 0.05), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 2.2)
		var cur_r := maxf(8.0, float(r["max_r"]) * eased)
		var base_col: Color = r["color"] as Color
		var c := Color(base_col.r, base_col.g, base_col.b, base_col.a * (1.0 - t))
		var local_pos := to_local(r["pos"] as Vector2)
		draw_arc(local_pos, cur_r, 0.0, TAU, 36, c, 2.0 if t < 0.5 else 1.2)
