class_name LootContainer
extends Interactable
## Searchable supply container backed by a LootTable and persistent 12-slot storage.

signal contents_changed()

const DEFAULT_SLOTS: int = 12

@export var loot_table: LootTable
@export var container_label: String = "Supply Crate"
@export var slot_count: int = DEFAULT_SLOTS

var is_initialized: bool = false
var container_slots: Array[Dictionary] = []

@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	super._ready()
	display_name = container_label
	prompt_action = "Search"
	_ensure_slot_array()


func is_empty() -> bool:
	for slot in container_slots:
		if not slot.is_empty():
			return false
	return true


func get_prompt_text() -> String:
	if is_initialized and is_empty():
		return "[E] Open %s (Empty)" % display_name
	if is_initialized:
		return "[E] Open %s" % display_name
	return "[E] Search %s" % display_name


func _on_interact(_actor: Node) -> void:
	if not is_initialized:
		_roll_initial_loot()
		GameManager.emit_noise(global_position, 130.0, "loot_search")
	_refresh_visual_state()
	GameManager.container_open_requested.emit(self)


func notify_contents_changed() -> void:
	_refresh_visual_state()
	contents_changed.emit()


func _ensure_slot_array() -> void:
	if container_slots.size() == slot_count:
		return
	container_slots.clear()
	for _i in range(slot_count):
		container_slots.append({})


func _roll_initial_loot() -> void:
	is_initialized = true
	_ensure_slot_array()
	if loot_table == null:
		return
	var rolled := loot_table.roll_loot()
	var cursor := 0
	for entry in rolled:
		var item: ItemData = entry.get("item", null) as ItemData
		var qty: int = int(entry.get("quantity", 1))
		if item == null or cursor >= container_slots.size():
			continue
		container_slots[cursor] = {
			"item_id": item.item_id,
			"quantity": qty,
			"durability": item.max_durability,
		}
		cursor += 1


func _refresh_visual_state() -> void:
	if sprite == null:
		return
	if _is_highlighted:
		sprite.modulate = Color(1.2, 1.16, 1.0, 1.0)
	else:
		sprite.modulate = Color(0.72, 0.72, 0.72, 1.0) if (is_initialized and is_empty()) else Color.WHITE


func _on_highlight_changed(_highlighted: bool) -> void:
	_refresh_visual_state()


func serialize() -> Dictionary:
	return {
		"entity_id": entity_id,
		"is_initialized": is_initialized,
		"slots": container_slots.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	is_initialized = bool(data.get("is_initialized", false))
	_ensure_slot_array()
	var raw_slots = data.get("slots", [])
	if raw_slots is Array:
		for i in range(mini(raw_slots.size(), container_slots.size())):
			if raw_slots[i] is Dictionary:
				container_slots[i] = raw_slots[i].duplicate(true)
	_refresh_visual_state()
