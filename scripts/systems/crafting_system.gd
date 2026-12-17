class_name CraftingSystem
extends Node
## Atomic data-driven crafting engine validating stations and ingredients,
## consuming resources safely, and spawning world drops if the pack is full.

signal recipe_crafted(recipe: CraftingRecipe)


func get_sorted_recipes() -> Array[CraftingRecipe]:
	var list := InventoryManager.get_all_recipes()
	list.sort_custom(func(a: CraftingRecipe, b: CraftingRecipe) -> bool:
		if a.required_station != b.required_station:
			return _station_rank(a.required_station) < _station_rank(b.required_station)
		return a.display_name < b.display_name
	)
	return list


func can_craft(recipe: CraftingRecipe, available_stations: Array[String] = []) -> Dictionary:
	if recipe == null or recipe.result_item == null:
		return {"ok": false, "reason": "Invalid recipe"}

	if recipe.required_station != "None" and not available_stations.has(recipe.required_station):
		return {"ok": false, "reason": "Requires %s" % recipe.required_station}

	for req in recipe.ingredients:
		if req == null or req.item == null:
			continue
		if not InventoryManager.has_item(req.item.item_id, req.quantity):
			return {"ok": false, "reason": "Missing %s" % req.item.display_name}

	return {"ok": true, "reason": "Ready"}


func craft_recipe(recipe: CraftingRecipe, available_stations: Array[String] = []) -> bool:
	var check := can_craft(recipe, available_stations)
	if not bool(check.get("ok", false)):
		GameManager.notify("Cannot craft: %s" % str(check.get("reason", "Unavailable")), "warning")
		return false

	# Deduct all ingredients atomically
	var removed_log: Array[Dictionary] = []
	for req in recipe.ingredients:
		if req == null or req.item == null:
			continue
		if not InventoryManager.remove_item(req.item.item_id, req.quantity):
			# Rollback any partial deduction
			for entry in removed_log:
				InventoryManager.add_item(str(entry["item_id"]), int(entry["qty"]))
			return false
		removed_log.append({"item_id": req.item.item_id, "qty": req.quantity})

	# Grant crafted output (or drop on ground if pack is full)
	var out_item := recipe.result_item
	var qty := maxi(1, recipe.result_quantity)
	var leftover := InventoryManager.add_item(out_item.item_id, qty, out_item.max_durability)
	if leftover > 0 and GameManager.active_player != null:
		var drop_pos := GameManager.active_player.global_position + Vector2(randf_range(-16.0, 16.0), 12.0)
		get_tree().call_group("world_manager", "spawn_item_pickup", out_item.item_id, leftover, out_item.max_durability, drop_pos)
		GameManager.notify("Pack full — dropped %s x%d nearby." % [out_item.display_name, leftover], "warning")

	if GameManager.active_player != null:
		GameManager.emit_noise(GameManager.active_player.global_position, 140.0, "craft_item")

	AudioManager.play_named_sfx("cook_sizzle" if recipe.required_station == "Campfire" else "craft_done", -4.0, 0.05)
	GameManager.notify("Crafted %s x%d!" % [out_item.display_name, qty], "loot")
	recipe_crafted.emit(recipe)
	return true


func _station_rank(station: String) -> int:
	match station:
		"None":
			return 0
		"Campfire":
			return 1
		"Workbench":
			return 2
		"Workshop":
			return 3
	return 3
