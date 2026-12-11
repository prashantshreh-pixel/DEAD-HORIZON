extends Control
## Branded DEAD HORIZON Main Menu with Continue (save preview), New Game,
## live Audio Settings & Controls drawer, and Quit.

@onready var btn_continue: Button = %BtnContinue
@onready var btn_new_game: Button = %BtnNewGame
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
	btn_settings.pressed.connect(_on_settings_pressed)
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


func _on_new_game_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	GameManager.should_load_save_on_start = false
	GameManager.reset_run()
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	settings_panel.visible = not settings_panel.visible


func _on_quit_pressed() -> void:
	AudioManager.play_named_sfx("ui_click")
	get_tree().quit()
