extends CanvasLayer
## Survivor Journal [J] showing Active/Completed Story Chapters, Side Quests,
## and collected environmental notes / radio transmissions.

@onready var quests_list: VBoxContainer = %QuestsList
@onready var notes_list: VBoxContainer = %NotesList
@onready var note_reader_title: Label = %NoteReaderTitle
@onready var note_reader_body: Label = %NoteReaderBody
@onready var btn_close: Button = %BtnJournalClose

var _quest_system: QuestSystem = null


func _ready() -> void:
	visible = false
	btn_close.pressed.connect(close_journal)
	GameManager.quest_state_changed.connect(refresh)
	GameManager.note_collected.connect(_on_note_collected)


func _exit_tree() -> void:
	if GameManager != null:
		if GameManager.quest_state_changed.is_connected(refresh):
			GameManager.quest_state_changed.disconnect(refresh)
		if GameManager.note_collected.is_connected(_on_note_collected):
			GameManager.note_collected.disconnect(_on_note_collected)
	_quest_system = null


func bind_quest_system(qs: QuestSystem) -> void:
	_quest_system = qs
	refresh()


func open_journal() -> void:
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_journal() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)


func toggle_journal() -> void:
	if visible:
		close_journal()
	else:
		open_journal()


func refresh() -> void:
	if not visible or not is_inside_tree():
		return
	_rebuild_quests()
	_rebuild_notes()


func _on_note_collected(_nid: String, title: String, body: String) -> void:
	note_reader_title.text = title
	note_reader_body.text = body
	refresh()


func _rebuild_quests() -> void:
	for c in quests_list.get_children():
		c.queue_free()
	if _quest_system == null:
		return

	for qid in _quest_system.active_quest_ids:
		var q: QuestData = GameManager.quest_registry.get(qid, null) as QuestData
		if q == null:
			continue
		var card := _make_quest_card(q, false)
		quests_list.add_child(card)

	for qid in _quest_system.completed_quest_ids:
		var q: QuestData = GameManager.quest_registry.get(qid, null) as QuestData
		if q == null:
			continue
		var card := _make_quest_card(q, true)
		quests_list.add_child(card)


func _make_quest_card(q: QuestData, completed: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var title := Label.new()
	var prefix := "[DONE] " if completed else "[ACTIVE] "
	title.text = "%s%s — %s" % [prefix, q.chapter_label, q.title]
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color("#5A9B50") if completed else Color("#C98842"))
	var obj := Label.new()
	obj.text = "Objective: %s" % q.objective_summary
	obj.add_theme_font_size_override("font_size", 12)
	obj.add_theme_color_override("font_color", Color("#E2DDD3"))
	obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var desc := Label.new()
	desc.text = q.description
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82, 0.72))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	vb.add_child(obj)
	vb.add_child(desc)
	panel.add_child(vb)
	return panel


func _rebuild_notes() -> void:
	for c in notes_list.get_children():
		c.queue_free()
	if GameManager.collected_notes.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No notes or radio logs recorded yet."
		empty_lbl.add_theme_font_size_override("font_size", 12)
		empty_lbl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82, 0.6))
		notes_list.add_child(empty_lbl)
		return

	for note_dict in GameManager.collected_notes:
		var btn := Button.new()
		var n_title := str(note_dict.get("title", "Note"))
		var n_body := str(note_dict.get("body", ""))
		var n_day := int(note_dict.get("day", 1))
		btn.text = "Day %d — %s" % [n_day, n_title]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func():
			note_reader_title.text = n_title
			note_reader_body.text = n_body
		)
		notes_list.add_child(btn)
