extends CanvasLayer
## In-game Pause Menu [Esc] supporting Resume, Atomic Save, Load Last Save,
## live Audio Volume sliders, Return to Main Menu, and Quit.

signal resume_requested()
signal save_requested()
signal load_requested()
signal main_menu_requested()

@onready var status_label: Label = %PauseSaveStatus
@onready var btn_resume: Button = %BtnResume
@onready var btn_save: Button = %BtnSaveGame
@onready var btn_load: Button = %BtnLoadGame
@onready var btn_menu: Button = %BtnMainMenu
@onready var btn_quit: Button = %BtnPauseQuit
@onready var slider_master: HSlider = %PauseMasterSlider
@onready var slider_sfx: HSlider = %PauseSFXSlider
@onready var slider_amb: HSlider = %PauseAmbSlider


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	btn_resume.pressed.connect(_on_resume)
	btn_save.pressed.connect(_on_save)
	btn_load.pressed.connect(_on_load)
	btn_menu.pressed.connect(_on_main_menu)
	btn_quit.pressed.connect(func():
		AudioManager.shutdown_audio()
		get_tree().quit()
	)

	slider_master.value_changed.connect(_on_vol_changed)
	slider_sfx.value_changed.connect(_on_vol_changed)
	slider_amb.value_changed.connect(_on_vol_changed)


func open_pause() -> void:
	slider_master.value = AudioManager.master_volume
	slider_sfx.value = AudioManager.sfx_volume
	slider_amb.value = AudioManager.ambience_volume
	btn_load.disabled = not SaveManager.has_save()
	status_label.text = "%s  —  %s" % [GameManager.get_current_region_name(), TimeManager.get_day_time_label()]
	visible = true
	GameManager.set_state(GameManager.GameState.PAUSED)


func close_pause() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)


func show_save_feedback(ok: bool) -> void:
	btn_load.disabled = not SaveManager.has_save()
	status_label.text = "Game Saved Successfully (Slot 1)." if ok else "Save Failed — Check disk permissions."


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		_on_resume()
		get_viewport().set_input_as_handled()


func _on_vol_changed(_v: float) -> void:
	AudioManager.set_volumes(slider_master.value, slider_sfx.value, slider_amb.value)


func _on_resume() -> void:
	AudioManager.play_named_sfx("ui_click")
	close_pause()
	resume_requested.emit()


func _on_save() -> void:
	AudioManager.play_named_sfx("ui_click")
	save_requested.emit()


func _on_load() -> void:
	AudioManager.play_named_sfx("ui_click")
	close_pause()
	load_requested.emit()


func _on_main_menu() -> void:
	AudioManager.play_named_sfx("ui_click")
	visible = false
	GameManager.set_state(GameManager.GameState.MAIN_MENU)
	main_menu_requested.emit()
