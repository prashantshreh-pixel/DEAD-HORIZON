extends Control
## Branded DEAD HORIZON Main Menu with Continue (save preview), New Game,
## live Audio Settings & Controls drawer, and Quit.

@onready var btn_continue: Button = %BtnContinue
const DIFFICULTIES: Array[String] = ["Scavenger", "Survivor", "Hardcore"]

@onready var btn_new_game: Button = %BtnNewGame
@onready var btn_difficulty: Button = %BtnDifficulty
@onready var btn_settings: Button = %BtnSettings
@onready var btn_quit: Button = %BtnQuit
@onready var save_info_label: Label = %SaveInfoLabel
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var slider_master: HSlider = %SliderMaster
@onready var slider_sfx: HSlider = %SliderSFX
@onready var slider_ambience: HSlider = %SliderAmbience


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.MAIN_MENU)
	TimeManager.is_running = false
	AudioManager.play_named_ambience("day_wind")
	settings_panel.visible = false

	_sync_save_button()
	_sync_volume_sliders()

	btn_continue.pressed.connect(_on_continue_pressed)
	btn_new_game.pressed.connect(_on_new_game_pressed)
	btn_difficulty.pressed.connect(_on_difficulty_pressed)
	btn_settings.pressed.connect(_on_settings_pressed)
	_sync_difficulty_button()
	_spawn_menu_embers()
	btn_quit.pressed.connect(_on_quit_pressed)

	slider_master.value_changed.connect(_on_volume_changed)
	slider_sfx.value_changed.connect(_on_volume_changed)
	slider_ambience.value_changed.connect(_on_volume_changed)


func _sync_save_button() -> void:
	var exists := SaveManager.has_save()
	btn_continue.disabled = not exists
	if exists:
		var preview := SaveManager.get_save_preview()
		var day := int(preview.get("day", 1))
		var hr := float(preview.get("hour", 7.5))
		var rid := str(preview.get("region_id", "01_greenfield_village"))
		var reg := GameManager.get_region_data(rid)
		var rname := reg.display_name if reg != null else rid
		var hh := int(floor(hr)) % 24
		var mm := int(floor((hr - floor(hr)) * 60.0))
		save_info_label.text = "Saved Run: Day %d  (%02d:%02d)  —  %s" % [day, hh, mm, rname]
	else:
		save_info_label.text = "No saved run yet — start a New Game to begin survival."


func _sync_volume_sliders() -> void:
	slider_master.value = AudioManager.master_volume
	slider_sfx.value = AudioManager.sfx_volume
	slider_ambience.value = AudioManager.ambience_volume


func _on_volume_changed(_val: float) -> void:
	AudioManager.set_volumes(slider_master.value, slider_sfx.value, slider_ambience.value)


func _on_continue_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	GameManager.should_load_save_on_start = true
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _sync_difficulty_button() -> void:
	match GameManager.difficulty_mode:
		"Scavenger":
			btn_difficulty.text = "Difficulty: Scavenger (Relaxed -35% Dmg)"
		"Hardcore":
			btn_difficulty.text = "Difficulty: Hardcore (+35% Dmg & Drain)"
		_:
			btn_difficulty.text = "Difficulty: Survivor (Balanced)"


func _on_difficulty_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	var idx := DIFFICULTIES.find(GameManager.difficulty_mode)
	GameManager.difficulty_mode = DIFFICULTIES[(idx + 1) % DIFFICULTIES.size()]
	_sync_difficulty_button()


func _spawn_menu_embers() -> void:
	var embers := CPUParticles2D.new()
	embers.position = Vector2(920, 620)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(560, 80)
	embers.amount = 34
	embers.lifetime = 4.6
	embers.preprocess = 2.5
	embers.direction = Vector2(-0.25, -1.0).normalized()
	embers.spread = 22.0
	embers.gravity = Vector2(0, -10)
	embers.initial_velocity_min = 18.0
	embers.initial_velocity_max = 44.0
	embers.scale_amount_min = 2.0
	embers.scale_amount_max = 4.0
	embers.color = Color(0.96, 0.66, 0.28, 0.72)
	add_child(embers)


func _on_new_game_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	GameManager.should_load_save_on_start = false
	GameManager.reset_run()
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	settings_panel.visible = not settings_panel.visible


func _on_quit_pressed() -> void:
	AudioManager.shutdown_audio()
	get_tree().quit()
