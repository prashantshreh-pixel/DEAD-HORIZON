class_name LootTable
extends Resource
## Weighted random loot table for containers and world spawns.

@export var table_id: String = ""
@export var min_rolls: int = 1
@export var max_rolls: int = 3
@export var entries: Array[LootEntry] = []


func roll_loot(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if entries.is_empty():
		return results

	var generator := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()

	var total_weight: float = 0.0
	for entry in entries:
		if entry != null and entry.item != null and entry.weight > 0.0:
			total_weight += entry.weight

	if total_weight <= 0.0:
		return results

	var roll_count := generator.randi_range(mini(min_rolls, max_rolls), maxi(min_rolls, max_rolls))
	for _i in range(roll_count):
		var pick := generator.randf_range(0.0, total_weight)
		var running := 0.0
		for entry in entries:
			if entry == null or entry.item == null or entry.weight <= 0.0:
				continue
			running += entry.weight
			if pick <= running:
				var qty := generator.randi_range(
					mini(entry.min_quantity, entry.max_quantity),
					maxi(entry.min_quantity, entry.max_quantity)
				)
				results.append({
					"item": entry.item,
					"quantity": maxi(1, qty),
				})
				break

	return results
