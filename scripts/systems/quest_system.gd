class_name QuestSystem
extends Node
## Tracks active and completed Main Story Chapters & Side Objectives from QuestData resources.

var active_quest_ids: Array[String] = []
var completed_quest_ids: Array[String] = []


func _ready() -> void:
	reset_quests()
	if not GameManager.location_discovered.is_connected(_on_location_discovered):
		GameManager.location_discovered.connect(_on_location_discovered)
	if not GameManager.note_collected.is_connected(_on_note_collected):
		GameManager.note_collected.connect(_on_note_collected)
	if not GameManager.region_changed.is_connected(_on_region_changed):
		GameManager.region_changed.connect(_on_region_changed)
	if not InventoryManager.item_added.is_connected(_on_item_added):
		InventoryManager.item_added.connect(_on_item_added)


func _exit_tree() -> void:
	if GameManager != null:
		if GameManager.location_discovered.is_connected(_on_location_discovered):
			GameManager.location_discovered.disconnect(_on_location_discovered)
		if GameManager.note_collected.is_connected(_on_note_collected):
			GameManager.note_collected.disconnect(_on_note_collected)
		if GameManager.region_changed.is_connected(_on_region_changed):
			GameManager.region_changed.disconnect(_on_region_changed)
	if InventoryManager != null and InventoryManager.item_added.is_connected(_on_item_added):
		InventoryManager.item_added.disconnect(_on_item_added)


func reset_quests() -> void:
	active_quest_ids.clear()
	completed_quest_ids.clear()
	_start_quest("ch1_safehouse", false)
	_start_quest("side_gather_timber", false)
	GameManager.quest_state_changed.emit()


func get_primary_objective_text() -> String:
	for qid in active_quest_ids:
		var q: QuestData = GameManager.quest_registry.get(qid, null) as QuestData
		if q != null and q.quest_type == "MainStory":
			return "%s: %s" % [q.chapter_label, q.objective_summary]
	if not active_quest_ids.is_empty():
		var q: QuestData = GameManager.quest_registry.get(active_quest_ids[0], null) as QuestData
		if q != null:
			return "%s: %s" % [q.chapter_label, q.objective_summary]
	return "Explore & Survive the Outbreak"


func _start_quest(quest_id: String, announce: bool = true) -> void:
	if quest_id.is_empty() or active_quest_ids.has(quest_id) or completed_quest_ids.has(quest_id):
		return
	if not GameManager.quest_registry.has(quest_id):
		return
	active_quest_ids.append(quest_id)
	if announce:
		var q: QuestData = GameManager.quest_registry[quest_id] as QuestData
		GameManager.notify("New Objective [J]: %s" % q.title, "loot")
	GameManager.quest_state_changed.emit()


func _complete_quest(quest_id: String) -> void:
	if not active_quest_ids.has(quest_id):
		return
	active_quest_ids.erase(quest_id)
	if not completed_quest_ids.has(quest_id):
		completed_quest_ids.append(quest_id)
	var q: QuestData = GameManager.quest_registry.get(quest_id, null) as QuestData
	if q != null:
		GameManager.notify("Completed: %s" % q.title, "loot")
		if not q.next_quest_id.is_empty():
			_start_quest(q.next_quest_id, true)
	GameManager.quest_state_changed.emit()


func _evaluate_trigger(kind: String, target_id: String) -> void:
	for qid in active_quest_ids.duplicate():
		var q: QuestData = GameManager.quest_registry.get(qid, null) as QuestData
		if q == null or q.trigger_kind != kind or q.trigger_target_id != target_id:
			continue
		if kind == "CollectItem":
			if InventoryManager.count_item(target_id) >= q.trigger_target_qty:
				_complete_quest(qid)
		else:
			_complete_quest(qid)


func _on_location_discovered(location_id: String, _display_name: String) -> void:
	_evaluate_trigger("DiscoverLocation", location_id)


func _on_note_collected(note_id: String, _title: String, _body: String) -> void:
	_evaluate_trigger("ReadNote", note_id)


func _on_region_changed(region_id: String, _display_name: String) -> void:
	_evaluate_trigger("TravelRegion", region_id)


func _on_item_added(item_id: String, _qty: int) -> void:
	_evaluate_trigger("CollectItem", item_id)


func serialize() -> Dictionary:
	return {
		"active_quest_ids": active_quest_ids.duplicate(),
		"completed_quest_ids": completed_quest_ids.duplicate(),
	}


func deserialize(data: Dictionary) -> void:
	active_quest_ids.clear()
	completed_quest_ids.clear()
	var raw_active = data.get("active_quest_ids", [])
	if raw_active is Array:
		for q in raw_active:
			active_quest_ids.append(str(q))
	var raw_done = data.get("completed_quest_ids", [])
	if raw_done is Array:
		for q in raw_done:
			completed_quest_ids.append(str(q))
	GameManager.quest_state_changed.emit()
