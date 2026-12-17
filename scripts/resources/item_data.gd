class_name ItemData
extends Resource
## Data-driven definition for every item in DEAD HORIZON.

@export var item_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D

@export_group("Inventory")
@export var max_stack: int = 20
@export var weight: float = 1.0
@export_enum("Food", "Water", "Medical", "Weapon", "Ammo", "Material", "Tool", "Quest")
var category: String = "Material"

@export_group("Consumable")
@export var is_consumable: bool = false
@export var health_restore: float = 0.0
@export var hunger_restore: float = 0.0
@export var thirst_restore: float = 0.0
@export var stamina_restore: float = 0.0
@export var fatigue_reduce: float = 0.0
@export var infection_reduce: float = 0.0
@export var warmth_restore: float = 0.0

@export_group("Equipment & Combat")
@export_enum("None", "MainHand", "Secondary", "Head", "Body", "Backpack")
var equip_slot: String = "None"
@export var melee_damage: float = 0.0
@export var attack_range: float = 48.0
@export var attack_stamina_cost: float = 10.0
@export var max_durability: int = 0
@export var gather_bonus_wood: float = 1.0
@export var gather_bonus_stone: float = 1.0
@export var carry_weight_bonus: float = 0.0
@export var is_ranged: bool = false
@export var ammo_item_id: String = ""
@export var ranged_damage: float = 0.0
@export var ranged_range: float = 340.0
@export var gunshot_noise_radius: float = 520.0
@export var pellet_count: int = 1
@export var spread_degrees: float = 0.0
@export var bolt_recovery_chance: float = 0.0
@export var ranged_sfx: String = "gunshot"
@export var damage_reduction: float = 0.0
@export var cold_insulation: float = 0.0

@export_group("Utility & Building")
@export var placeable_structure_id: String = ""
@export var is_flare: bool = false
@export var is_repair_kit: bool = false


func is_stackable() -> bool:
	return max_stack > 1 and max_durability <= 0


func is_equippable() -> bool:
	return equip_slot != "None"


func is_placeable() -> bool:
	return not placeable_structure_id.is_empty()
