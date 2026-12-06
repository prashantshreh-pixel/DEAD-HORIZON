extends Interactable
## Searchable supply crate powered by a data-driven LootTable resource.

@export var loot_table: LootTable
@export var container_label: String = "Supply Crate"

var is_searched: bool = false
var cached_contents: Array[Dictionary] = []

@onready var sprite: Sprite2D = get_parent().get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	super._ready()
	display_name = container_label
	prompt_action = "Search"


func get_prompt_text() -> String:
	if is_searched:
		return "[E] %s (Empty)" % display_name
	return "[E] Search %s" % display_name


func _on_interact(_actor: Node) -> void:
	if is_searched:
		GameManager.notify("%s is already empty." % display_name, "info")
		return

	is_searched = true
	GameManager.emit_noise(global_position, 130.0, "loot_search")

	var summary_parts: Array[String] = []
	if loot_table != null:
		var rolled := loot_table.roll_loot()
		for entry in rolled:
			var item: ItemData = entry.get("item", null) as ItemData
			var qty: int = int(entry.get("quantity", 1))
			if item == null:
				continue
			var leftover := InventoryManager.add_item(item.item_id, qty)
			var taken := qty - leftover
			if taken > 0:
				summary_parts.append("%s x%d" % [item.display_name, taken])
			if leftover > 0:
				cached_contents.append({"item_id": item.item_id, "quantity": leftover})

	if sprite != null:
		sprite.modulate = Color(0.72, 0.72, 0.72, 1.0)

	if summary_parts.is_empty():
		GameManager.notify("Searched %s — nothing useful inside." % display_name, "info")
	else:
		GameManager.notify("Looted %s: %s" % [display_name, ", ".join(summary_parts)], "loot")


func _on_highlight_changed(highlighted: bool) -> void:
	if sprite == null:
		return
	if highlighted:
		sprite.modulate = Color(1.2, 1.16, 1.0, 1.0)
	else:
		sprite.modulate = Color(0.72, 0.72, 0.72, 1.0) if is_searched else Color.WHITE
