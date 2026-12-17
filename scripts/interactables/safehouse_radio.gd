class_name SafehouseRadio
extends Interactable
## Interactive shortwave radio inside Greenfield Safehouse broadcasting daily weather
## forecasts, Blood Moon horde alerts, regional tips, and outbreak lore transmissions.

const BROADCASTS: Array[Dictionary] = [
	{
		"id": "radio_b1",
		"title": "Freq 104.2 — Emergency Weather Band",
		"body": "Automated meteorological buoy online: expect sudden fog banks and freezing storms after 21:00. Keep campfires fueled or shelter indoors.",
	},
	{
		"id": "radio_b2",
		"title": "Freq 118.7 — Ashford Survivor Relay",
		"body": "This is Dr. Elena Vance near Ashford Hospital plaza. If anyone still has clean food or water, I have medical supplies and antibiotics to barter.",
	},
	{
		"id": "radio_b3",
		"title": "Freq 129.4 — Ironworks Salvage Channel",
		"body": "Marcus Cole speaking from the Ironworks foundry. Bring scrap metal or electronics and I can trade heavy firepower — pump shotguns, crossbows, and fuel.",
	},
	{
		"id": "radio_b4",
		"title": "Freq 144.0 — Blackridge Quarantine Alert",
		"body": "WARNING: Automated perimeter sensors detect nocturnal horde migrations every 3rd night. Reinforce barricades and deploy spike traps before sunset.",
	},
]

var _broadcast_index: int = 0


func _ready() -> void:
	super._ready()
	display_name = "Shortwave Radio"
	prompt_action = "Tune"


func get_prompt_text() -> String:
	return "[E] Tune Shortwave Radio (Forecast & Transmissions)"


func _on_interact(_actor: Node) -> void:
	AudioManager.play_named_sfx("radio_static", -4.0, 0.05)
	var b: Dictionary = BROADCASTS[_broadcast_index % BROADCASTS.size()]
	_broadcast_index += 1
	GameManager.collect_note(str(b["id"]), str(b["title"]), str(b["body"]))
	var days_until_horde := 3 - (GameManager.nights_survived % 3)
	GameManager.notify("Radio: Weather=%s | Next Horde in ~%d night(s) | See Journal [J]." % [GameManager.current_weather, days_until_horde], "info")
