class_name AtmosphereController
extends Node
## Drives premium full-screen cinematic post-processing (Overgrown Twilight vignette,
## low-HP crimson pulse, freezing frost rim, stealth focus, subtle film grain) and
## region-specific floating ambient particles (pollen, fireflies, urban ash, embers, bio-mist).

const POST_SHADER: Shader = preload("res://shaders/survival_post_fx.gdshader")

var _fx_layer: CanvasLayer = null
var _fx_rect: ColorRect = null
var _fx_mat: ShaderMaterial = null
var _ambient_particles: CPUParticles2D = null
var _pulse_time: float = 0.0
var _bound_stats: PlayerStats = null


func _ready() -> void:
	_build_overlay()
	if not GameManager.region_changed.is_connected(_on_region_changed):
		GameManager.region_changed.connect(_on_region_changed)
	_apply_region_particles(GameManager.current_region_id)


func _exit_tree() -> void:
	if GameManager != null and GameManager.region_changed.is_connected(_on_region_changed):
		GameManager.region_changed.disconnect(_on_region_changed)
	_bound_stats = null


func bind_player_stats(stats: PlayerStats) -> void:
	_bound_stats = stats


func _build_overlay() -> void:
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 5
	add_child(_fx_layer)

	_fx_rect = ColorRect.new()
	_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = POST_SHADER
	_fx_rect.material = _fx_mat
	_fx_layer.add_child(_fx_rect)

	_ambient_particles = CPUParticles2D.new()
	_ambient_particles.position = Vector2(640, 360)
	_ambient_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient_particles.emission_rect_extents = Vector2(660, 370)
	_ambient_particles.amount = 26
	_ambient_particles.lifetime = 5.5
	_ambient_particles.preprocess = 2.0
	_ambient_particles.direction = Vector2(0.4, -0.3).normalized()
	_ambient_particles.spread = 45.0
	_ambient_particles.gravity = Vector2.ZERO
	_ambient_particles.initial_velocity_min = 6.0
	_ambient_particles.initial_velocity_max = 18.0
	_ambient_particles.scale_amount_min = 1.5
	_ambient_particles.scale_amount_max = 3.2
	_ambient_particles.color = Color(0.92, 0.82, 0.56, 0.34)
	_fx_layer.add_child(_ambient_particles)


func _process(delta: float) -> void:
	if _fx_mat == null:
		return
	_pulse_time += delta

	var base_vig := 0.52 if TimeManager.is_night() else (0.42 if GameManager.current_weather == "Storm" else 0.30)
	_fx_mat.set_shader_parameter("vignette_strength", base_vig)
	_fx_mat.set_shader_parameter("stealth_intensity", 1.0 if GameManager.is_player_crouching else 0.0)

	var dmg_pulse := 0.0
	var cold_val := 0.0
	var inf_val := 0.0
	if _bound_stats != null and is_instance_valid(_bound_stats):
		if _bound_stats.health < 38.0:
			var severity := clampf((38.0 - _bound_stats.health) / 38.0, 0.0, 1.0)
			dmg_pulse = severity * (0.65 + 0.35 * sin(_pulse_time * 5.2))
		if _bound_stats.temperature < 38.0:
			cold_val = clampf((38.0 - _bound_stats.temperature) / 38.0, 0.0, 1.0)
		if _bound_stats.infection > 15.0:
			inf_val = clampf((_bound_stats.infection - 15.0) / 85.0, 0.0, 1.0)

	if GameManager.horde_active:
		dmg_pulse = maxf(dmg_pulse, 0.25 + 0.12 * sin(_pulse_time * 3.0))

	_fx_mat.set_shader_parameter("damage_pulse", dmg_pulse)
	_fx_mat.set_shader_parameter("cold_intensity", cold_val)
	_fx_mat.set_shader_parameter("infection_intensity", inf_val)


func _on_region_changed(region_id: String, _dname: String) -> void:
	_apply_region_particles(region_id)


func _apply_region_particles(region_id: String) -> void:
	if _ambient_particles == null:
		return
	match region_id:
		"02_whispering_woods":
			_ambient_particles.amount = 34
			_ambient_particles.color = Color(0.68, 0.94, 0.54, 0.45)  # Forest fireflies
			_ambient_particles.direction = Vector2(0.2, -0.6).normalized()
		"03_ashford_city":
			_ambient_particles.amount = 30
			_ambient_particles.color = Color(0.76, 0.78, 0.80, 0.30)  # Urban ash
			_ambient_particles.direction = Vector2(-0.6, 0.35).normalized()
		"04_ironworks_district":
			_ambient_particles.amount = 36
			_ambient_particles.color = Color(0.95, 0.56, 0.24, 0.46)  # Drifting embers
			_ambient_particles.direction = Vector2(0.5, -0.7).normalized()
		"05_blackridge_military":
			_ambient_particles.amount = 28
			_ambient_particles.color = Color(0.55, 0.84, 0.92, 0.32)  # Cold mist
			_ambient_particles.direction = Vector2(-0.8, 0.1).normalized()
		_:
			_ambient_particles.amount = 24
			_ambient_particles.color = Color(0.92, 0.82, 0.58, 0.30)  # Golden twilight motes
			_ambient_particles.direction = Vector2(0.4, -0.25).normalized()
