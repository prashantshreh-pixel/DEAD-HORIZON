class_name HordeManager
extends Node
## Drives periodic Blood Moon Horde Nights (every 3rd night or via F7 debug test),
## spawning escalating infected waves at map perimeters that march toward the survivor.

const ZOMBIE_SCENE: PackedScene = preload("res://scenes/enemies/zombie.tscn")
const WALKER_DATA: EnemyData = preload("res://resources/enemies/walker.tres")
const RUNNER_DATA: EnemyData = preload("res://resources/enemies/runner.tres")
const HORDE_EVERY_N_NIGHTS: int = 3

var wave_number: int = 0
var _remaining_to_spawn: int = 0
var _spawn_timer: float = 0.0
var _world_ref: WorldManager = null


func _ready() -> void:
	set_process(false)
	if not TimeManager.phase_changed.is_connected(_on_phase_changed):
		TimeManager.phase_changed.connect(_on_phase_changed)


func _exit_tree() -> void:
	if TimeManager != null and TimeManager.phase_changed.is_connected(_on_phase_changed):
		TimeManager.phase_changed.disconnect(_on_phase_changed)
	_world_ref = null


func bind_world(world: WorldManager) -> void:
	_world_ref = world


func trigger_horde() -> void:
	if _world_ref == null or not is_instance_valid(_world_ref):
		return
	wave_number += 1
	GameManager.horde_active = true
	_remaining_to_spawn = clampi(3 + wave_number * 2, 4, 10)
	_spawn_timer = 1.0
	set_process(true)
	AudioManager.play_named_sfx("horde_horn", -2.0, 0.03)
	GameManager.horde_state_changed.emit(true, wave_number)
	GameManager.notify("BLOOD MOON HORDE (Wave %d) — Defend your safehouse!" % wave_number, "warning")


func stop_horde() -> void:
	if not GameManager.horde_active and _remaining_to_spawn <= 0:
		return
	GameManager.horde_active = false
	_remaining_to_spawn = 0
	set_process(false)
	GameManager.horde_state_changed.emit(false, wave_number)


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return
	if _remaining_to_spawn <= 0:
		set_process(false)
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = 2.6
		_spawn_horde_infected()
		_remaining_to_spawn -= 1


func _spawn_horde_infected() -> void:
	if _world_ref == null or not is_instance_valid(_world_ref) or _world_ref.enemies_container == null:
		return
	var player := GameManager.active_player
	var anchor := player.global_position if player != null else Vector2.ZERO
	var ang := randf_range(0.0, TAU)
	var spawn_pos := anchor + Vector2(cos(ang), sin(ang) * 0.65) * randf_range(340.0, 440.0)
	spawn_pos.x = clampf(spawn_pos.x, -560.0, 560.0)
	spawn_pos.y = clampf(spawn_pos.y, -320.0, 320.0)

	var z := ZOMBIE_SCENE.instantiate() as ZombieController
	if z == null:
		return
	z.entity_id = "horde_w%d_%d" % [wave_number, Time.get_ticks_msec()]
	z.enemy_data = RUNNER_DATA if randf() < 0.35 else WALKER_DATA
	z.global_position = spawn_pos
	_world_ref.enemies_container.add_child(z)
	if z.ai != null:
		z.ai.force_chase_position(anchor)


func _on_phase_changed(new_phase: TimeManager.DayPhase) -> void:
	if not GameManager.is_gameplay_active():
		return
	if new_phase == TimeManager.DayPhase.NIGHT:
		GameManager.nights_survived += 1
		if GameManager.nights_survived % HORDE_EVERY_N_NIGHTS == 0:
			trigger_horde()
	elif new_phase == TimeManager.DayPhase.MORNING and GameManager.horde_active:
		stop_horde()
		GameManager.notify("Dawn broke — the Blood Moon horde retreated!", "loot")
