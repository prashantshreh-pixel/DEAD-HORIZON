class_name LockedVault
extends LootContainer
## Locked steel supply vault requiring an Improvised Lockpick (silent) or
## Steel Crowbar (loud 340px breach) before it can be searched.

@export var is_locked: bool = true


func get_prompt_text() -> String:
	if is_locked:
		if InventoryManager.has_item("lockpick", 1):
			return "[E] Pick Lock on %s (Silent — Uses 1 Lockpick)" % display_name
		if InventoryManager.has_item("crowbar", 1) or (InventoryManager.get_equipped_item_data("MainHand") != null and InventoryManager.get_equipped_item_data("MainHand").item_id == "crowbar"):
			return "[E] Pry Open %s with Crowbar (LOUD!)" % display_name
		return "[Locked] %s (Requires Lockpick or Crowbar)" % display_name
	return super.get_prompt_text()


func _on_interact(actor: Node) -> void:
	if is_locked:
		if InventoryManager.remove_item("lockpick", 1):
			is_locked = false
			AudioManager.play_named_sfx("flashlight_click", -2.0)
			GameManager.notify("Silently picked %s!" % display_name, "loot")
			super._on_interact(actor)
			return
		var main_w := InventoryManager.get_equipped_item_data("MainHand")
		var has_crowbar := InventoryManager.has_item("crowbar", 1) or (main_w != null and main_w.item_id == "crowbar")
		if has_crowbar:
			is_locked = false
			AudioManager.play_named_sfx_at("lock_breach", global_position, -2.0)
			GameManager.emit_noise(global_position, 340.0, "breach")
			GameManager.notify("Forced %s open with Crowbar — loud clang echoed!" % display_name, "warning")
			super._on_interact(actor)
			return
		AudioManager.play_named_sfx("flashlight_click", -5.0)
		GameManager.notify("%s is locked! Craft a Lockpick [C] or find a Crowbar." % display_name, "warning")
		return
	super._on_interact(actor)


func serialize() -> Dictionary:
	var d := super.serialize()
	d["is_locked"] = is_locked
	return d


func deserialize(data: Dictionary) -> void:
	is_locked = bool(data.get("is_locked", true))
	super.deserialize(data)
