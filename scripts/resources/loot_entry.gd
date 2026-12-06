class_name LootEntry
extends Resource
## Weighted entry inside a LootTable.

@export var item: ItemData
@export_range(0.01, 100.0, 0.01) var weight: float = 1.0
@export var min_quantity: int = 1
@export var max_quantity: int = 1
