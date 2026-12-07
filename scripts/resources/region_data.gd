class_name RegionData
extends Resource
## Metadata for each interconnected region in DEAD HORIZON (01-05).

@export var region_id: String = ""
@export var region_number: int = 1
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var scene_path: String = ""
@export_enum("Low", "Moderate", "High", "Extreme")
var danger_level: String = "Low"
@export var key_resources: PackedStringArray = PackedStringArray()
@export var connected_regions: PackedStringArray = PackedStringArray()
@export var map_position: Vector2 = Vector2(0.5, 0.5)
@export var is_playable_now: bool = false
