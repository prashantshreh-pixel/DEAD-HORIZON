class_name NPCSurvivor
extends Interactable
## Sheltered friendly survivor offering lore dialogue and item-for-item barter trading.

@export var npc_id: String = "npc_elena"
@export var npc_name: String = "Dr. Elena Vance"
@export var npc_role: String = "Field Medic"
@export_multiline var greeting_text: String = "Stay quiet out there. Trade me food or wood and I can patch you up with real meds."
@export_enum("Medic", "Mechanic") var trader_preset: String = "Medic"
@export var sprite_texture: Texture2D

@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	super._ready()
	add_to_group("npcs")
	display_name = "%s (%s)" % [npc_name, npc_role]
	prompt_action = "Trade with"
	if sprite != null and sprite_texture != null:
		sprite.texture = sprite_texture


func get_trade_offers() -> Array[Dictionary]:
	if trader_preset == "Mechanic":
		return [
			{"give_id": "scrap_metal", "give_qty": 4, "get_id": "crowbar", "get_qty": 1},
			{"give_id": "scrap_metal", "give_qty": 6, "get_id": "shotgun", "get_qty": 1},
			{"give_id": "scrap_metal", "give_qty": 2, "get_id": "shotgun_shell", "get_qty": 4},
			{"give_id": "electronics", "give_qty": 2, "get_id": "crossbow", "get_qty": 1},
			{"give_id": "wood", "give_qty": 4, "get_id": "crossbow_bolt", "get_qty": 8},
			{"give_id": "scrap_metal", "give_qty": 3, "get_id": "fuel_can", "get_qty": 1},
			{"give_id": "cloth", "give_qty": 2, "get_id": "repair_kit", "get_qty": 1},
		]
	# Medic preset
	return [
		{"give_id": "canned_food", "give_qty": 1, "get_id": "antibiotics", "get_qty": 1},
		{"give_id": "wood", "give_qty": 4, "get_id": "bandage", "get_qty": 2},
		{"give_id": "water_bottle", "give_qty": 2, "get_id": "medkit", "get_qty": 1},
		{"give_id": "wild_berries", "give_qty": 3, "get_id": "herbal_tea", "get_qty": 1},
		{"give_id": "scrap_metal", "give_qty": 2, "get_id": "lockpick", "get_qty": 2},
		{"give_id": "cloth", "give_qty": 2, "get_id": "noise_flare", "get_qty": 2},
	]


func _on_interact(_actor: Node) -> void:
	AudioManager.play_named_sfx("ui_click", -3.0)
	GameManager.trade_open_requested.emit(self)


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite != null:
		sprite.modulate = Color(1.18, 1.15, 1.05, 1.0) if highlighted else Color.WHITE
