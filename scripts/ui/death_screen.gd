extends CanvasLayer
## Displayed when PlayerStats.player_died fires; allows Restart Run or Load Last Save.

signal restart_requested()
signal load_save_requested()

@onready var cause_label: Label = %CauseLabel
@onready var summary_label: Label = %SummaryLabel
@onready var btn_restart: Button = %BtnRestart
@onready var btn_load: Button = %BtnLoadSave


func _ready() -> void:
	visible = false
	btn_restart.pressed.connect(func():
		visible = false
		restart_requested.emit()
	)
	btn_load.pressed.connect(func():
		visible = false
		load_save_requested.emit()
	)


func show_death(cause: String) -> void:
	cause_label.text = "Cause of Death: %s" % cause
	summary_label.text = "Survived %d day(s)  |  %d location(s) discovered" % [
		TimeManager.current_day,
		GameManager.discovered_locations.size(),
	]
	btn_load.disabled = not SaveManager.has_save()
	visible = true
