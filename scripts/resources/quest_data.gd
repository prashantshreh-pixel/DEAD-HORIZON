class_name QuestData
extends Resource
## Data-driven main story chapter or side quest definition.

@export var quest_id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
@export_enum("MainStory", "SideQuest")
var quest_type: String = "MainStory"
@export var chapter_label: String = "Chapter 1"
@export var objective_summary: String = ""
@export_enum("DiscoverLocation", "CollectItem", "TravelRegion", "ReadNote")
var trigger_kind: String = "DiscoverLocation"
@export var trigger_target_id: String = ""
@export var trigger_target_qty: int = 1
@export var next_quest_id: String = ""
