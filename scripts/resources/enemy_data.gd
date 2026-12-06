class_name EnemyData
extends Resource
## Data-driven stats and perception config for zombie archetypes.

@export var enemy_id: String = ""
@export var display_name: String = ""
@export_enum("Walker", "Runner", "Brute", "Crawler")
var archetype: String = "Walker"

@export_group("Vitals & Movement")
@export var max_health: float = 60.0
@export var walk_speed: float = 42.0
@export var chase_speed: float = 78.0
@export var knockback_resistance: float = 0.0

@export_group("Combat")
@export var attack_damage: float = 12.0
@export var attack_range: float = 34.0
@export var attack_cooldown: float = 1.4
@export var infection_chance: float = 0.15

@export_group("Perception")
@export var sight_range: float = 220.0
@export var lose_interest_range: float = 340.0
@export var hearing_multiplier: float = 1.0
@export var night_detection_multiplier: float = 1.35

@export_group("Drops")
@export var death_loot_table: LootTable
