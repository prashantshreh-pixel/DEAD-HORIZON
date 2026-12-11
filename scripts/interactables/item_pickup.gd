class_name ItemPickup
extends Node2D
## Physical world drop that can be picked back up into InventoryManager.

@export var item_id: String = ""
@export var quantity: int = 1
@export var durability: int = -1

@onready var sprite: Sprite2D = $Sprite2D
@onready var interact_zone: Interactable = $InteractZone

var _bob_time: float = 0.0
var _base_y: float = -10.0


func _ready() -> void:
	_apply_item_visuals()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_picked_up)


func configure(new_item_id: String, new_qty: int, new_dur: int = -1) -> void:
	item_id = new_item_id
	quantity = maxi(1, new_qty)
	durability = new_dur
	if is_inside_tree():
		_apply_item_visuals()


func _process(delta: float) -> void:
	_bob_time += delta * 3.2
	if sprite != null:
		sprite.position.y = _base_y + sin(_bob_time) * 2.0


func _apply_item_visuals() -> void:
	var data := InventoryManager.get_item_data(item_id)
	if data == null:
		return
	if sprite != null and data.icon != null:
		sprite.texture = data.icon
	if interact_zone != null:
		interact_zone.prompt_action = "Pick up"
		interact_zone.display_name = "%s x%d" % [data.display_name, quantity] if quantity > 1 else data.display_name


func _on_picked_up(_actor: Node) -> void:
	var data := InventoryManager.get_item_data(item_id)
	if data == null:
		queue_free()
		return
	var leftover := InventoryManager.add_item(item_id, quantity, durability)
	var taken := quantity - leftover
	if taken <= 0:
		GameManager.notify("Inventory full — cannot pick up %s." % data.display_name, "warning")
		return
	AudioManager.play_named_sfx("pickup_item", -5.0, 0.08)
	GameManager.notify("Picked up %s x%d" % [data.display_name, taken], "loot")
	if leftover <= 0:
		queue_free()
	else:
		quantity = leftover
		_apply_item_visuals()
