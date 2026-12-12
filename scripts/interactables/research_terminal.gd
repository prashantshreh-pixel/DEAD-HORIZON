class_name ResearchTerminal
extends Interactable
## Blackridge Military Zone Finale Terminal — logs the final research record and triggers the Ending Choice.


func _ready() -> void:
	super._ready()
	display_name = "Blackridge Research Terminal"
	prompt_action = "Access"


func _on_interact(_actor: Node) -> void:
	AudioManager.play_named_sfx("ui_click", -2.0)
	GameManager.collect_note(
		"note_blackridge_finale",
		"Project Dead Horizon — Blackridge Dossier",
		"Pathogen strain DH-03 escaped containment three years ago. The terminal holds both a viable vaccine synthesis blueprint and evacuation extraction codes — plus a failsafe purge charge."
	)
	GameManager.finale_requested.emit()
