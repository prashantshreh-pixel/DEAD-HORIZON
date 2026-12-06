class_name StructureData
extends Resource
## Data-driven definition for placeable safehouse structures.

@export var structure_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var scene_path: String = ""
@export var preview_texture: Texture2D
@export var max_health: float = 100.0
@export var blocks_navigation: bool = true
@export var provides_storage_slots: int = 0
@export var provides_light: bool = false
@export var crafting_station_tag: String = ""
