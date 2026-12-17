extends Node
## Slot + weight inventory, equipment slots, quickbar links, external container transfers,
## and Item/Recipe registries.

const DEFAULT_SLOT_COUNT: int = 20
const QUICKBAR_SIZE: int = 6
const BASE_MAX_WEIGHT: float = 35.0
const ITEMS_DIR: String = "res://resources/items"
const RECIPES_DIR: String = "res://resources/recipes"

const EQUIPMENT_SLOTS: Array[String] = [
	"MainHand",
	"Secondary",
	"Head",
	"Body",
	"Backpack",
]

signal inventory_changed()
signal equipment_changed(slot_name: String)
signal weight_changed(current_weight: float, max_weight: float)
signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)
signal item_used(item_data: ItemData, slot_idx: int)
signal quickbar_changed(selected_index: int)
signal drop_requested(item_id: String, quantity: int, durability: int)
signal placement_requested(item_data: ItemData, slot_idx: int)

## Loaded from res://resources/items/*.tres -> { item_id: ItemData }
var item_registry: Dictionary = {}
## Loaded from res://resources/recipes/*.tres -> { recipe_id: CraftingRecipe }
var recipe_registry: Dictionary = {}

## Array of Dictionaries: {} if empty, else { "item_id": String, "quantity": int, "durability": int }
var slots: Array[Dictionary] = []
## { equip_slot_name: Dictionary (same format as a slot, or {} if empty) }
var equipment: Dictionary = {}
## Indices into `slots` bound to hotkeys 1..6
var quickbar_indices: Array[int] = [0, 1, 2, 3, 4, 5]
var selected_quickbar_slot: int = 0
var _cached_weight: float = 0.0
var _cached_recipes: Array[CraftingRecipe] = []
var _suppress_change_signals: bool = false


func _ready() -> void:
	_load_registries()
	reset_inventory()


func _load_registries() -> void:
	item_registry.clear()
	recipe_registry.clear()
	_cached_recipes.clear()

	for res in _load_resources_in_dir(ITEMS_DIR):
		if res is ItemData and not res.item_id.is_empty():
			item_registry[res.item_id] = res

	for res in _load_resources_in_dir(RECIPES_DIR):
		if res is CraftingRecipe and not res.recipe_id.is_empty():
			recipe_registry[res.recipe_id] = res


func _load_resources_in_dir(dir_path: String) -> Array[Resource]:
	var loaded: Array[Resource] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return loaded
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir():
			var clean_name := file_name.trim_suffix(".remap")
			if clean_name.ends_with(".tres") or clean_name.ends_with(".res"):
				var full_path := dir_path.path_join(clean_name)
				var res := ResourceLoader.load(full_path)
				if res != null:
					loaded.append(res)
		file_name = dir.get_next()
	dir.list_dir_end()
	return loaded


func reset_inventory() -> void:
	slots.clear()
	for _i in range(DEFAULT_SLOT_COUNT):
		slots.append({})
	equipment.clear()
	for eq_name in EQUIPMENT_SLOTS:
		equipment[eq_name] = {}
	quickbar_indices = [0, 1, 2, 3, 4, 5]
	selected_quickbar_slot = 0
	_emit_all_changed()
	quickbar_changed.emit(selected_quickbar_slot)


func get_item_data(item_id: String) -> ItemData:
	return item_registry.get(item_id, null) as ItemData


func get_all_recipes() -> Array[CraftingRecipe]:
	if _cached_recipes.is_empty() and not recipe_registry.is_empty():
		for recipe in recipe_registry.values():
			_cached_recipes.append(recipe as CraftingRecipe)
	return _cached_recipes.duplicate()


func set_equipment_slot(slot_name: String, slot_dict: Dictionary) -> void:
	if not equipment.has(slot_name):
		return
	equipment[slot_name] = slot_dict
	equipment_changed.emit(slot_name)
	_emit_all_changed()


func get_max_weight() -> float:
	var bonus: float = 0.0
	var backpack: Dictionary = equipment.get("Backpack", {})
	if not backpack.is_empty():
		var data := get_item_data(str(backpack.get("item_id", "")))
		if data != null:
			bonus += data.carry_weight_bonus
	return BASE_MAX_WEIGHT + bonus


func recalculate_weight() -> float:
	var total: float = 0.0
	for slot in slots:
		if slot.is_empty():
			continue
		var data := get_item_data(str(slot.get("item_id", "")))
		if data != null:
			total += data.weight * int(slot.get("quantity", 0))
	for eq_slot in equipment.values():
		if eq_slot is Dictionary and not eq_slot.is_empty():
			var data := get_item_data(str(eq_slot.get("item_id", "")))
			if data != null:
				total += data.weight * int(eq_slot.get("quantity", 1))
	_cached_weight = snappedf(total, 0.01)
	return _cached_weight


func get_current_weight() -> float:
	return _cached_weight


func is_overencumbered() -> bool:
	return _cached_weight > get_max_weight()


## Returns the leftover quantity that could not fit (0 means all added).
func add_item(item_id: String, quantity: int = 1, durability: int = -1) -> int:
	var data := get_item_data(item_id)
	if data == null or quantity <= 0:
		return quantity

	var remaining := _insert_into_slot_array(slots, data, quantity, durability)
	var added := quantity - remaining
	if added > 0:
		item_added.emit(item_id, added)
		_emit_all_changed()
	return remaining


func _insert_into_slot_array(target: Array[Dictionary], data: ItemData, quantity: int, durability: int = -1) -> int:
	var remaining := quantity
	var stackable := data.is_stackable()

	if stackable:
		for i in range(target.size()):
			if remaining <= 0:
				break
			var slot := target[i]
			if not slot.is_empty() and slot.get("item_id") == data.item_id:
				var space := data.max_stack - int(slot.get("quantity", 0))
				if space > 0:
					var to_add := mini(space, remaining)
					slot["quantity"] = int(slot["quantity"]) + to_add
					remaining -= to_add

	for i in range(target.size()):
		if remaining <= 0:
			break
		if target[i].is_empty():
			var to_add := mini(data.max_stack, remaining) if stackable else 1
			var item_dur := durability if durability >= 0 else data.max_durability
			target[i] = {
				"item_id": data.item_id,
				"quantity": to_add,
				"durability": item_dur,
			}
			remaining -= to_add

	return remaining


func count_item(item_id: String) -> int:
	var total := 0
	for slot in slots:
		if not slot.is_empty() and slot.get("item_id") == item_id:
			total += int(slot.get("quantity", 0))
	return total


func has_item(item_id: String, quantity: int = 1) -> bool:
	return count_item(item_id) >= quantity


func remove_item(item_id: String, quantity: int = 1) -> bool:
	if quantity <= 0 or not has_item(item_id, quantity):
		return false

	var remaining := quantity
	for i in range(slots.size() - 1, -1, -1):
		if remaining <= 0:
			break
		var slot := slots[i]
		if not slot.is_empty() and slot.get("item_id") == item_id:
			var qty := int(slot.get("quantity", 0))
			if qty <= remaining:
				remaining -= qty
				slots[i] = {}
			else:
				slot["quantity"] = qty - remaining
				remaining = 0

	item_removed.emit(item_id, quantity)
	_emit_all_changed()
	return true


func swap_or_merge_slots(from_idx: int, to_idx: int) -> bool:
	if from_idx < 0 or from_idx >= slots.size() or to_idx < 0 or to_idx >= slots.size():
		return false
	if from_idx == to_idx:
		return false
	var src := slots[from_idx]
	var dst := slots[to_idx]
	if src.is_empty():
		return false

	# Merge if identical stackable item
	if not dst.is_empty() and src.get("item_id") == dst.get("item_id"):
		var data := get_item_data(str(src.get("item_id", "")))
		if data != null and data.is_stackable():
			var dst_qty := int(dst.get("quantity", 0))
			var src_qty := int(src.get("quantity", 0))
			var space := data.max_stack - dst_qty
			if space > 0:
				var moved := mini(space, src_qty)
				dst["quantity"] = dst_qty + moved
				if src_qty - moved <= 0:
					slots[from_idx] = {}
				else:
					src["quantity"] = src_qty - moved
				_emit_all_changed()
				return true

	# Otherwise swap slots
	slots[from_idx] = dst
	slots[to_idx] = src
	_emit_all_changed()
	return true


func split_slot(slot_idx: int, split_qty: int = -1) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var slot := slots[slot_idx]
	if slot.is_empty():
		return false
	var qty := int(slot.get("quantity", 0))
	if qty <= 1:
		return false

	var empty_idx := _find_first_empty_slot()
	if empty_idx == -1:
		return false

	var move_qty := split_qty if split_qty > 0 and split_qty < qty else int(qty / 2)
	slot["quantity"] = qty - move_qty
	slots[empty_idx] = {
		"item_id": slot["item_id"],
		"quantity": move_qty,
		"durability": int(slot.get("durability", 0)),
	}
	_emit_all_changed()
	return true


func drop_slot(slot_idx: int, amount: int = -1) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var slot := slots[slot_idx]
	if slot.is_empty():
		return false
	var item_id := str(slot.get("item_id", ""))
	var qty := int(slot.get("quantity", 0))
	var dur := int(slot.get("durability", 0))
	var drop_qty := qty if (amount <= 0 or amount >= qty) else amount
	if drop_qty >= qty:
		slots[slot_idx] = {}
	else:
		slot["quantity"] = qty - drop_qty
	item_removed.emit(item_id, drop_qty)
	_emit_all_changed()
	drop_requested.emit(item_id, drop_qty, dur)
	return true


func clear_slot(slot_idx: int) -> Dictionary:
	if slot_idx < 0 or slot_idx >= slots.size():
		return {}
	var removed := slots[slot_idx].duplicate()
	slots[slot_idx] = {}
	if not removed.is_empty():
		item_removed.emit(str(removed.get("item_id", "")), int(removed.get("quantity", 0)))
		_emit_all_changed()
	return removed


func use_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var slot := slots[slot_idx]
	if slot.is_empty():
		return false
	var data := get_item_data(str(slot.get("item_id", "")))
	if data == null:
		return false

	if data.is_equippable():
		return equip_from_slot(slot_idx)

	if data.is_placeable():
		placement_requested.emit(data, slot_idx)
		return true

	if data.is_repair_kit:
		if not repair_equipped_weapon(0.5):
			return false
		var qty_r := int(slot.get("quantity", 1))
		if qty_r <= 1:
			slots[slot_idx] = {}
		else:
			slot["quantity"] = qty_r - 1
		item_removed.emit(data.item_id, 1)
		_emit_all_changed()
		AudioManager.play_named_sfx("craft_done", -4.0)
		return true

	if data.is_flare:
		var qty_f := int(slot.get("quantity", 1))
		if qty_f <= 1:
			slots[slot_idx] = {}
		else:
			slot["quantity"] = qty_f - 1
		item_removed.emit(data.item_id, 1)
		_emit_all_changed()
		var pos := GameManager.active_player.global_position if GameManager.active_player != null else Vector2.ZERO
		GameManager.flare_deployed.emit(pos)
		return true

	if data.is_consumable:
		var qty := int(slot.get("quantity", 1))
		if qty <= 1:
			slots[slot_idx] = {}
		else:
			slot["quantity"] = qty - 1
		item_removed.emit(data.item_id, 1)
		item_used.emit(data, slot_idx)
		_emit_all_changed()
		GameManager.notify("Used %s." % data.display_name, "info")
		return true

	return false


func equip_from_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var slot := slots[slot_idx]
	if slot.is_empty():
		return false
	var data := get_item_data(str(slot.get("item_id", "")))
	if data == null or not data.is_equippable():
		return false

	var target_eq := data.equip_slot
	var previous: Dictionary = equipment.get(target_eq, {}).duplicate()
	equipment[target_eq] = slot.duplicate()
	slots[slot_idx] = previous
	equipment_changed.emit(target_eq)
	_emit_all_changed()
	GameManager.notify("Equipped %s." % data.display_name, "info")
	return true


func unequip_slot(eq_slot_name: String) -> bool:
	if not equipment.has(eq_slot_name):
		return false
	var eq: Dictionary = equipment[eq_slot_name]
	if eq.is_empty():
		return false
	var empty_idx := _find_first_empty_slot()
	if empty_idx == -1:
		GameManager.notify("Inventory is full — cannot unequip.", "warning")
		return false
	slots[empty_idx] = eq.duplicate()
	equipment[eq_slot_name] = {}
	equipment_changed.emit(eq_slot_name)
	_emit_all_changed()
	return true


func get_equipped_item_data(eq_slot_name: String) -> ItemData:
	var eq: Dictionary = equipment.get(eq_slot_name, {})
	if eq.is_empty():
		return null
	return get_item_data(str(eq.get("item_id", "")))

func get_equipped_slot_dict(eq_slot_name: String) -> Dictionary:
	return equipment.get(eq_slot_name, {}) as Dictionary


func damage_equipped_weapon(amount: int = 1) -> bool:
	if amount <= 0:
		return false
	var eq: Dictionary = equipment.get("MainHand", {})
	if eq.is_empty():
		return false
	var data := get_item_data(str(eq.get("item_id", "")))
	if data == null or data.max_durability <= 0:
		return false
	var next_dur := maxi(0, int(eq.get("durability", data.max_durability)) - amount)
	if next_dur <= 0:
		equipment["MainHand"] = {}
		equipment_changed.emit("MainHand")
		_emit_all_changed()
		GameManager.notify("Your %s broke!" % data.display_name, "warning")
		return true
	eq["durability"] = next_dur
	equipment_changed.emit("MainHand")
	_emit_all_changed()
	return false


func repair_equipped_weapon(ratio: float = 0.5) -> bool:
	var eq: Dictionary = equipment.get("MainHand", {})
	if eq.is_empty():
		GameManager.notify("Equip a weapon in Main Hand to repair it.", "warning")
		return false
	var data := get_item_data(str(eq.get("item_id", "")))
	if data == null or data.max_durability <= 0:
		GameManager.notify("Equipped item does not require repair.", "info")
		return false
	var cur := int(eq.get("durability", data.max_durability))
	if cur >= data.max_durability:
		GameManager.notify("%s is already at full durability." % data.display_name, "info")
		return false
	var gain := maxi(5, int(roundf(float(data.max_durability) * ratio)))
	eq["durability"] = mini(data.max_durability, cur + gain)
	equipment_changed.emit("MainHand")
	_emit_all_changed()
	GameManager.notify("Repaired %s (%d/%d DUR)." % [data.display_name, int(eq["durability"]), data.max_durability], "loot")
	return true



func select_quickbar(hotbar_idx: int) -> void:
	if hotbar_idx < 0 or hotbar_idx >= QUICKBAR_SIZE:
		return
	selected_quickbar_slot = hotbar_idx
	quickbar_changed.emit(selected_quickbar_slot)


func bind_quickbar(hotbar_idx: int, slot_idx: int) -> void:
	if hotbar_idx < 0 or hotbar_idx >= QUICKBAR_SIZE:
		return
	if slot_idx < 0 or slot_idx >= slots.size():
		return
	quickbar_indices[hotbar_idx] = slot_idx
	quickbar_changed.emit(selected_quickbar_slot)
	inventory_changed.emit()


func get_quickbar_slot_index(hotbar_idx: int) -> int:
	if hotbar_idx < 0 or hotbar_idx >= quickbar_indices.size():
		return -1
	return quickbar_indices[hotbar_idx]


func get_quickbar_slot(hotbar_idx: int) -> Dictionary:
	var idx := get_quickbar_slot_index(hotbar_idx)
	if idx < 0 or idx >= slots.size():
		return {}
	return slots[idx]


func activate_quickbar(hotbar_idx: int) -> void:
	select_quickbar(hotbar_idx)
	var inv_idx := get_quickbar_slot_index(hotbar_idx)
	if inv_idx >= 0 and inv_idx < slots.size() and not slots[inv_idx].is_empty():
		use_slot(inv_idx)


func transfer_to_external(slot_idx: int, ext_slots: Array[Dictionary]) -> bool:
	if slot_idx < 0 or slot_idx >= slots.size():
		return false
	var slot := slots[slot_idx]
	if slot.is_empty():
		return false
	var data := get_item_data(str(slot.get("item_id", "")))
	if data == null:
		return false
	var qty := int(slot.get("quantity", 1))
	var dur := int(slot.get("durability", data.max_durability))
	var leftover := _insert_into_slot_array(ext_slots, data, qty, dur)
	var moved := qty - leftover
	if moved <= 0:
		GameManager.notify("Container is full.", "warning")
		return false
	if leftover <= 0:
		slots[slot_idx] = {}
	else:
		slot["quantity"] = leftover
	item_removed.emit(data.item_id, moved)
	_emit_all_changed()
	return true


func transfer_from_external(ext_idx: int, ext_slots: Array[Dictionary]) -> bool:
	if ext_idx < 0 or ext_idx >= ext_slots.size():
		return false
	var ext_slot := ext_slots[ext_idx]
	if ext_slot.is_empty():
		return false
	var item_id := str(ext_slot.get("item_id", ""))
	var qty := int(ext_slot.get("quantity", 1))
	var dur := int(ext_slot.get("durability", -1))
	var leftover := add_item(item_id, qty, dur)
	var moved := qty - leftover
	if moved <= 0:
		GameManager.notify("Inventory is full.", "warning")
		return false
	if leftover <= 0:
		ext_slots[ext_idx] = {}
	else:
		ext_slot["quantity"] = leftover
	return true


func take_all_from_external(ext_slots: Array[Dictionary]) -> int:
	var total_moved := 0
	_suppress_change_signals = true
	for i in range(ext_slots.size()):
		if ext_slots[i].is_empty():
			continue
		var before_qty := int(ext_slots[i].get("quantity", 0))
		if transfer_from_external(i, ext_slots):
			var after_qty := int(ext_slots[i].get("quantity", 0)) if not ext_slots[i].is_empty() else 0
			total_moved += (before_qty - after_qty)
	_suppress_change_signals = false
	if total_moved > 0:
		_emit_all_changed()
	return total_moved


func _find_first_empty_slot() -> int:
	for i in range(slots.size()):
		if slots[i].is_empty():
			return i
	return -1


func _emit_all_changed() -> void:
	recalculate_weight()
	if _suppress_change_signals:
		return
	inventory_changed.emit()
	weight_changed.emit(_cached_weight, get_max_weight())


func _exit_tree() -> void:
	_cached_recipes.clear()
	item_registry.clear()
	recipe_registry.clear()


func serialize() -> Dictionary:
	return {
		"slots": slots.duplicate(true),
		"equipment": equipment.duplicate(true),
		"quickbar_indices": quickbar_indices.duplicate(),
		"selected_quickbar_slot": selected_quickbar_slot,
	}


func deserialize(data: Dictionary) -> void:
	reset_inventory()
	var raw_slots = data.get("slots", [])
	if raw_slots is Array:
		for i in range(mini(raw_slots.size(), slots.size())):
			if raw_slots[i] is Dictionary:
				slots[i] = raw_slots[i].duplicate(true)
	var raw_eq = data.get("equipment", {})
	if raw_eq is Dictionary:
		for eq_name in EQUIPMENT_SLOTS:
			if raw_eq.has(eq_name) and raw_eq[eq_name] is Dictionary:
				equipment[eq_name] = raw_eq[eq_name].duplicate(true)
	var raw_qb = data.get("quickbar_indices", [])
	if raw_qb is Array and raw_qb.size() == QUICKBAR_SIZE:
		for i in range(QUICKBAR_SIZE):
			quickbar_indices[i] = int(raw_qb[i])
	selected_quickbar_slot = clampi(int(data.get("selected_quickbar_slot", 0)), 0, QUICKBAR_SIZE - 1)
	_emit_all_changed()
	quickbar_changed.emit(selected_quickbar_slot)
