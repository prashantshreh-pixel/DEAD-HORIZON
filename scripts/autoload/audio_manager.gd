extends Node
## Pooled global and 2D spatial audio playback manager.

const GLOBAL_SFX_POOL_SIZE: int = 8
const SPATIAL_SFX_POOL_SIZE: int = 12

var _global_players: Array[AudioStreamPlayer] = []
var _spatial_players: Array[AudioStreamPlayer2D] = []
var _ambience_player: AudioStreamPlayer
var _global_cursor: int = 0
var _spatial_cursor: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i in range(GLOBAL_SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_global_players.append(p)

	for _i in range(SPATIAL_SFX_POOL_SIZE):
		var p2d := AudioStreamPlayer2D.new()
		p2d.max_distance = 640.0
		add_child(p2d)
		_spatial_players.append(p2d)

	_ambience_player = AudioStreamPlayer.new()
	add_child(_ambience_player)


func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_jitter: float = 0.05) -> void:
	if stream == null:
		return
	var player := _global_players[_global_cursor]
	_global_cursor = (_global_cursor + 1) % _global_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func play_sfx_at(stream: AudioStream, world_pos: Vector2, volume_db: float = 0.0, pitch_jitter: float = 0.08) -> void:
	if stream == null:
		return
	var player := _spatial_players[_spatial_cursor]
	_spatial_cursor = (_spatial_cursor + 1) % _spatial_players.size()
	player.global_position = world_pos
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func play_ambience(stream: AudioStream, volume_db: float = -10.0) -> void:
	if stream == null:
		return
	if _ambience_player.stream == stream and _ambience_player.playing:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = volume_db
	_ambience_player.play()


func stop_ambience() -> void:
	if _ambience_player != null:
		_ambience_player.stop()
