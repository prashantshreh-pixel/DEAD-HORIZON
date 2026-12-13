extends CanvasLayer
## Interactive 5-Region World Map [M] showing Greenfield Village -> Blackridge Military Zone.

@onready var region_list: VBoxContainer = %RegionList
@onready var detail_title: Label = %RegionDetailTitle
@onready var detail_danger: Label = %RegionDetailDanger
@onready var detail_desc: Label = %RegionDetailDesc
@onready var detail_resources: Label = %RegionDetailResources
@onready var btn_close: Button = %BtnMapClose

var _selected_region_id: String = "01_greenfield_village"


func _ready() -> void:
	visible = false
	btn_close.pressed.connect(close_map)
	GameManager.region_changed.connect(_on_region_changed)


func _exit_tree() -> void:
	if GameManager != null and GameManager.region_changed.is_connected(_on_region_changed):
		GameManager.region_changed.disconnect(_on_region_changed)


func open_map() -> void:
	_selected_region_id = GameManager.current_region_id
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_map() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)


func toggle_map() -> void:
	if visible:
		close_map()
	else:
		open_map()


func _on_region_changed(region_id: String, _dname: String) -> void:
	_selected_region_id = region_id
	if visible:
		refresh()


func refresh() -> void:
	if not visible or not is_inside_tree():
		return
	for c in region_list.get_children():
		c.queue_free()

	var ordered := GameManager.get_ordered_regions()
	for reg in ordered:
		var btn := Button.new()
		var is_here := reg.region_id == GameManager.current_region_id
		var is_visited := GameManager.visited_regions.has(reg.region_id)
		var status_tag := "  [YOU ARE HERE]" if is_here else ("  [Explored]" if is_visited else ("  [Accessible]" if reg.is_playable_now else "  [Locked / Post-MVP]"))
		btn.text = "%02d. %s%s" % [reg.region_number, reg.display_name, status_tag]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		if is_here:
			btn.modulate = Color("#C98842")
		elif not reg.is_playable_now:
			btn.modulate = Color(0.68, 0.72, 0.75, 0.8)
		btn.pressed.connect(_select_region.bind(reg.region_id))
		region_list.add_child(btn)

	_show_region_details(_selected_region_id)


func _select_region(region_id: String) -> void:
	_selected_region_id = region_id
	_show_region_details(region_id)


func _show_region_details(region_id: String) -> void:
	var reg := GameManager.get_region_data(region_id)
	if reg == null:
		return
	detail_title.text = "%02d. %s" % [reg.region_number, reg.display_name]
	var avail := "Playable Region — Travel via Trail Signpost" if reg.is_playable_now else "Planned Expansion Region (Milestone 8+)"
	detail_danger.text = "Threat Level: %s  |  %s" % [reg.danger_level, avail]
	match reg.danger_level:
		"Low":
			detail_danger.add_theme_color_override("font_color", Color("#5A9B50"))
		"Moderate":
			detail_danger.add_theme_color_override("font_color", Color("#C98842"))
		_:
			detail_danger.add_theme_color_override("font_color", Color("#E06666"))
	detail_desc.text = reg.description
	detail_resources.text = "Key Supplies: %s" % ", ".join(reg.key_resources)
