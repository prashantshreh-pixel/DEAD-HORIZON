extends Node
## Pooled global & 2D spatial audio playback manager with auto-loaded SFX/ambience
## library, automatic Day/Night ambience switching, persisted volume settings,
## and leak-free shutdown across both real audio drivers and headless Dummy driver.

const GLOBAL_SFX_POOL_SIZE: int = 8
const SPATIAL_SFX_POOL_SIZE: int = 12
const SFX_DIR: String = "res://assets/audio/sfx"
const AMBIENCE_DIR: String = "res://assets/audio/ambience"
const SETTINGS_PATH: String = "user://settings.json"

var master_volume: float = 0.85
var sfx_volume: float = 0.85
var ambience_volume: float = 0.55

var _sfx_library: Dictionary = {}
var _ambience_library: Dictionary = {}
var _global_players: Array[AudioStreamPlayer] = []
var _spatial_players: Array[AudioStreamPlayer2D] = []
var _ambience_player: AudioStreamPlayer
var _global_cursor: int = 0
var _spatial_cursor: int = 0
var _active_ambience_name: String = ""
var _is_dummy_audio: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_dummy_audio = (AudioServer.get_driver_name() == "Dummy")
	_load_settings()
	_build_pools()
	_load_audio_libraries()
	_apply_bus_volumes()
	if not TimeManager.phase_changed.is_connected(_on_phase_changed):
		TimeManager.phase_changed.connect(_on_phase_changed)
	if not GameManager.weather_changed.is_connected(_on_weather_changed):
		GameManager.weather_changed.connect(_on_weather_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		shutdown_audio()


func _build_pools() -> void:
	for _i in range(GLOBAL_SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_global_players.append(p)

	for _i in range(SPATIAL_SFX_POOL_SIZE):
		var p2d := AudioStreamPlayer2D.new()
		p2d.max_distance = 680.0
		add_child(p2d)
		_spatial_players.append(p2d)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.finished.connect(_on_ambience_finished)
	add_child(_ambience_player)


func _load_audio_libraries() -> void:
	_sfx_library = _scan_audio_dir(SFX_DIR)
	_ambience_library = _scan_audio_dir(AMBIENCE_DIR)


func _scan_audio_dir(dir_path: String) -> Dictionary:
	var map: Dictionary = {}
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return map
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir():
			var clean := fname.trim_suffix(".import").trim_suffix(".remap")
			if clean.ends_with(".wav") or clean.ends_with(".ogg"):
				var key := clean.get_basename()
				if not map.has(key):
					var res := ResourceLoader.load(dir_path.path_join(clean))
					if res is AudioStream:
						map[key] = res
		fname = dir.get_next()
	dir.list_dir_end()
	return map


func set_volumes(p_master: float, p_sfx: float, p_ambience: float) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	ambience_volume = clampf(p_ambience, 0.0, 1.0)
	_apply_bus_volumes()
	_save_settings()


func _apply_bus_volumes() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.001)
	if _ambience_player != null:
		_ambience_player.volume_db = linear_to_db(maxf(ambience_volume, 0.0001)) - 8.0


func play_named_sfx(sfx_name: String, volume_offset_db: float = -4.0, pitch_jitter: float = 0.07) -> void:
	if _is_dummy_audio or sfx_volume <= 0.001:
		return
	var stream: AudioStream = _sfx_library.get(sfx_name, null) as AudioStream
	if stream == null:
		return
	var vol_db := linear_to_db(maxf(sfx_volume, 0.0001)) + volume_offset_db
	play_sfx(stream, vol_db, pitch_jitter)


func play_named_sfx_at(sfx_name: String, world_pos: Vector2, volume_offset_db: float = -3.0, pitch_jitter: float = 0.08) -> void:
	if _is_dummy_audio or sfx_volume <= 0.001:
		return
	var stream: AudioStream = _sfx_library.get(sfx_name, null) as AudioStream
	if stream == null:
		return
	var vol_db := linear_to_db(maxf(sfx_volume, 0.0001)) + volume_offset_db
	play_sfx_at(stream, world_pos, vol_db, pitch_jitter)


func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	if _is_dummy_audio or stream == null or _global_players.is_empty():
		return
	var player := _global_players[_global_cursor]
	_global_cursor = (_global_cursor + 1) % _global_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func play_sfx_at(stream: AudioStream, world_pos: Vector2, volume_db: float = 0.0, pitch_jitter: float = 0.08) -> void:
	if _is_dummy_audio or stream == null or _spatial_players.is_empty():
		return
	var player := _spatial_players[_spatial_cursor]
	_spatial_cursor = (_spatial_cursor + 1) % _spatial_players.size()
	player.global_position = world_pos
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func start_world_ambience() -> void:
	if GameManager.current_weather == "Rain" or GameManager.current_weather == "Storm":
		play_named_ambience("rain_loop")
	else:
		var target := "night_ambience" if TimeManager.is_night() else "day_wind"
		play_named_ambience(target)


func play_named_ambience(ambience_name: String) -> void:
	if _active_ambience_name == ambience_name and (_is_dummy_audio or (_ambience_player != null and _ambience_player.playing)):
		return
	var stream: AudioStream = _ambience_library.get(ambience_name, null) as AudioStream
	if stream == null:
		return
	_active_ambience_name = ambience_name
	if _is_dummy_audio:
		return
	play_ambience(stream, linear_to_db(maxf(ambience_volume, 0.0001)) - 8.0)


func play_ambience(stream: AudioStream, volume_db: float = -10.0) -> void:
	if _is_dummy_audio or stream == null or _ambience_player == null:
		return
	if _ambience_player.stream == stream and _ambience_player.playing:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db
	_ambience_player.play()


func stop_ambience() -> void:
	_active_ambience_name = ""
	if _ambience_player != null and is_instance_valid(_ambience_player):
		_ambience_player.stop()
		_ambience_player.stream = null


func shutdown_audio() -> void:
	_active_ambience_name = ""
	if _ambience_player != null and is_instance_valid(_ambience_player):
		_ambience_player.stop()
		_ambience_player.stream = null
	for p in _global_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p2d in _spatial_players:
		if is_instance_valid(p2d):
			p2d.stop()
			p2d.stream = null


func _on_ambience_finished() -> void:
	if not _is_dummy_audio and not _active_ambience_name.is_empty() and _ambience_player != null and _ambience_player.stream != null:
		_ambience_player.play()


func _on_phase_changed(new_phase: TimeManager.DayPhase) -> void:
	if _active_ambience_name.is_empty():
		return
	if GameManager.current_weather == "Rain" or GameManager.current_weather == "Storm":
		play_named_ambience("rain_loop")
		return
	if new_phase == TimeManager.DayPhase.NIGHT:
		play_named_ambience("night_ambience")
	else:
		play_named_ambience("day_wind")


func _on_weather_changed(_new_weather: String) -> void:
	if _active_ambience_name.is_empty():
		return
	start_world_ambience()


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"master_volume": snappedf(master_volume, 0.01),
		"sfx_volume": snappedf(sfx_volume, 0.01),
		"ambience_volume": snappedf(ambience_volume, 0.01),
	}, "  "))
	f.close()


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is Dictionary:
		var d := parsed as Dictionary
		master_volume = clampf(float(d.get("master_volume", 0.85)), 0.0, 1.0)
		sfx_volume = clampf(float(d.get("sfx_volume", 0.85)), 0.0, 1.0)
		ambience_volume = clampf(float(d.get("ambience_volume", 0.55)), 0.0, 1.0)


func _exit_tree() -> void:
	if TimeManager != null and TimeManager.phase_changed.is_connected(_on_phase_changed):
		TimeManager.phase_changed.disconnect(_on_phase_changed)
	if GameManager != null and GameManager.weather_changed.is_connected(_on_weather_changed):
		GameManager.weather_changed.disconnect(_on_weather_changed)
	shutdown_audio()
	_global_players.clear()
	_spatial_players.clear()
	_sfx_library.clear()
	_ambience_library.clear()
