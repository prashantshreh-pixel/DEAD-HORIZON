extends CanvasLayer
## Finale Choice & Multiple Endings Screen (GDD Section 4).

signal continue_exploring_requested()
signal main_menu_requested()

const ENDINGS: Dictionary = {
	"rebuild": {
		"title": "ENDING I — NEW DAWN OVER GREENFIELD",
		"text": "You transmit the Blackridge medical synthesis files across every open band. Within weeks, scattered survivors converge on Greenfield Village and Ashford Hospital. Your fortified farmhouse becomes the seed of a new, resilient settlement.",
	},
	"leave": {
		"title": "ENDING II — BEYOND THE DEAD HORIZON",
		"text": "You decrypt the northern evacuation coordinates and pack every supply you can carry. Leaving the quarantine valley behind at sunrise, you cross the ridge toward coastal outposts where civilization still endures.",
	},
	"destroy": {
		"title": "ENDING III — ASHES OF BLACKRIDGE",
		"text": "You trigger the containment purge and sprint clear as the subterranean archive collapses in smoke. Whatever caused the outbreak will never be weaponized again — the future belongs solely to the survivors.",
	},
}

@onready var choice_box: VBoxContainer = %ChoiceBox
@onready var epilogue_box: VBoxContainer = %EpilogueBox
@onready var epilogue_title: Label = %EpilogueTitle
@onready var epilogue_body: Label = %EpilogueBody
@onready var run_stats_label: Label = %EndingStatsLabel
@onready var btn_rebuild: Button = %BtnEndRebuild
@onready var btn_leave: Button = %BtnEndLeave
@onready var btn_destroy: Button = %BtnEndDestroy
@onready var btn_cancel: Button = %BtnEndCancel
@onready var btn_keep_playing: Button = %BtnKeepPlaying
@onready var btn_to_menu: Button = %BtnEndMainMenu


func _ready() -> void:
	visible = false
	btn_rebuild.pressed.connect(_select_ending.bind("rebuild"))
	btn_leave.pressed.connect(_select_ending.bind("leave"))
	btn_destroy.pressed.connect(_select_ending.bind("destroy"))
	btn_cancel.pressed.connect(close_finale)
	btn_keep_playing.pressed.connect(func():
		close_finale()
		continue_exploring_requested.emit()
	)
	btn_to_menu.pressed.connect(func():
		visible = false
		main_menu_requested.emit()
	)


func open_finale() -> void:
	choice_box.visible = true
	epilogue_box.visible = false
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)


func close_finale() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)


func _select_ending(ending_id: String) -> void:
	AudioManager.play_named_sfx("craft_done", -2.0)
	GameManager.completed_ending_id = ending_id
	var data: Dictionary = ENDINGS.get(ending_id, ENDINGS["rebuild"]) as Dictionary
	epilogue_title.text = str(data.get("title", "FINALE"))
	epilogue_body.text = str(data.get("text", ""))
	run_stats_label.text = "Days Survived: %d  |  Regions Explored: %d / 5  |  Notes Recorded: %d" % [
		TimeManager.current_day,
		GameManager.visited_regions.size(),
		GameManager.collected_notes.size(),
	]
	choice_box.visible = false
	epilogue_box.visible = true
