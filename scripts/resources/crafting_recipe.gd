class_name CraftingRecipe
extends Resource
## Data-driven crafting recipe supporting Basic, Campfire Cooking, Workbench, and Workshop tiers.

@export var recipe_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export var result_item: ItemData
@export var result_quantity: int = 1

@export var ingredients: Array[ItemRequirement] = []
@export_enum("None", "Campfire", "Workbench", "Workshop")
var required_station: String = "None"
@export var crafting_time: float = 0.0
