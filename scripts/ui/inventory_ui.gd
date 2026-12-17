extends CanvasLayer
## Full slot + weight Inventory UI (GDD Section 3.3).
## Supports category filtering, drag-and-drop reordering/merging, equipment,
## stack splitting, dropping to world pickups, and quickbar binding (1-6).

signal closed()

const CATEGORY_FILTERS: Array[Dictionary] = [
	{"id": "All", "label": "All"},
	{"id": "Consumables", "label": "Food & Water"},
	{"id": "Medical", "label": "Medical"},
	{"id": "Gear", "label": "Weapons & Tools"},
	{"id": "Material", "label": "Materials"},
]

@onready var root_control: Control = $RootControl
@onready var weight_label: Label = %WeightLabel
@onready var weight_bar: ProgressBar = %WeightBar
@onready var filter_bar: HBoxContainer = %FilterBar
@onready var equipment_list: VBoxContainer = %EquipmentList
@onready var slot_grid: GridContainer = %SlotGrid
@onready var inspector_icon: TextureRect = %InspectorIcon
@onready var inspector_name: Label = %InspectorName
@onready var inspector_meta: Label = %InspectorMeta
@onready var inspector_desc: Label = %InspectorDesc
@onready var btn_use: Button = %BtnUse
@onready var btn_split: Button = %BtnSplit
@onready var btn_drop_one: Button = %BtnDropOne
@onready var btn_drop_all: Button = %BtnDropAll
@onready var hotbar_bind_row: HBoxContainer = %HotbarBindRow
@onready var btn_close: Button = %BtnClose

var _slot_buttons: Array[InventorySlotButton] = []
var _equip_buttons: Dictionary = {}
var _filter_buttons: Dictionary = {}
var _active_filter: String = "All"
var _selected_slot_idx: int = -1
var _skills_label: Label = null


func _ready() -> void:
	visible = false
	_build_filter_tabs()
	_build_equipment_rows()
	_build_inventory_grid()
	_build_hotbar_bind_buttons()

	btn_use.pressed.connect(_on_use_pressed)
	btn_split.pressed.connect(_on_split_pressed)
	btn_drop_one.pressed.connect(_on_drop_one_pressed)
	btn_drop_all.pressed.connect(_on_drop_all_pressed)
	btn_close.pressed.connect(close_inventory)

	InventoryManager.inventory_changed.connect(refresh)
	InventoryManager.equipment_changed.connect(_on_equipment_changed)


func _exit_tree() -> void:
	if InventoryManager != null:
		if InventoryManager.inventory_changed.is_connected(refresh):
			InventoryManager.inventory_changed.disconnect(refresh)
		if InventoryManager.equipment_changed.is_connected(_on_equipment_changed):
			InventoryManager.equipment_changed.disconnect(_on_equipment_changed)


func open_inventory() -> void:
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_inventory() -> void:
	if not visible:
		return
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)
	closed.emit()


func toggle_inventory() -> void:
	if visible:
		close_inventory()
	else:
		open_inventory()


func refresh() -> void:
	if not visible or not is_inside_tree():
		return
	_refresh_weight()
	_refresh_equipment()
	_refresh_slots()
	_refresh_inspector()
	_refresh_skills()


func _on_equipment_changed(_slot_name: String) -> void:
	refresh()


func _build_filter_tabs() -> void:
	for f in CATEGORY_FILTERS:
		var btn := Button.new()
		var fid: String = str(f["id"])
		btn.text = str(f["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_set_filter.bind(fid))
		filter_bar.add_child(btn)
		_filter_buttons[fid] = btn
	_update_filter_highlights()


func _set_filter(filter_id: String) -> void:
	_active_filter = filter_id
	_update_filter_highlights()
	_refresh_slots()


func _update_filter_highlights() -> void:
	for fid in _filter_buttons.keys():
		var btn: Button = _filter_buttons[fid] as Button
		if btn != null:
			btn.modulate = Color("#C98842") if fid == _active_filter else Color("#E2DDD3")


func _build_equipment_rows() -> void:
	for eq_name in InventoryManager.EQUIPMENT_SLOTS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var slot_btn := InventorySlotButton.new()
		slot_btn.configure("equip_" + eq_name, 0, false, Vector2(46, 46))
		slot_btn.slot_clicked.connect(_on_equip_slot_clicked.bind(eq_name))
		var lbl := Label.new()
		lbl.text = eq_name
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color("#E2DDD3"))
		row.add_child(slot_btn)
		row.add_child(lbl)
		equipment_list.add_child(row)
		_equip_buttons[eq_name] = {"button": slot_btn, "label": lbl}
	var sep := HSeparator.new()
	equipment_list.add_child(sep)
	_skills_label = Label.new()
	_skills_label.add_theme_font_size_override("font_size", 11)
	_skills_label.add_theme_color_override("font_color", Color("#C98842"))
	_skills_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	equipment_list.add_child(_skills_label)


func _build_inventory_grid() -> void:
	_slot_buttons.clear()
	for i in range(InventoryManager.DEFAULT_SLOT_COUNT):
		var btn := InventorySlotButton.new()
		btn.configure("inventory", i, true, Vector2(58, 58))
		btn.slot_clicked.connect(_on_inventory_slot_clicked)
		btn.slot_dropped.connect(_on_slot_dropped)
		slot_grid.add_child(btn)
		_slot_buttons.append(btn)


func _build_hotbar_bind_buttons() -> void:
	for h in range(InventoryManager.QUICKBAR_SIZE):
		var btn := Button.new()
		btn.text = str(h + 1)
		btn.custom_minimum_size = Vector2(30, 26)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_bind_hotbar.bind(h))
		hotbar_bind_row.add_child(btn)


func _refresh_weight() -> void:
	var cur := InventoryManager.get_current_weight()
	var max_w := InventoryManager.get_max_weight()
	var ratio := cur / maxf(max_w, 0.1)
	weight_bar.max_value = max_w
	weight_bar.value = minf(cur, max_w)
	if ratio > 1.0:
		weight_label.text = "Weight: %.1f / %.0f kg  (OVERENCUMBERED)" % [cur, max_w]
		weight_label.add_theme_color_override("font_color", Color("#E06666"))
	elif ratio > 0.8:
		weight_label.text = "Weight: %.1f / %.0f kg  (Heavy)" % [cur, max_w]
		weight_label.add_theme_color_override("font_color", Color("#C98842"))
	else:
		weight_label.text = "Weight: %.1f / %.0f kg" % [cur, max_w]
		weight_label.add_theme_color_override("font_color", Color("#E2DDD3"))


func _refresh_skills() -> void:
	if _skills_label == null:
		return
	var p := GameManager.active_player
	if p is PlayerController and (p as PlayerController).stats != null:
		var st: PlayerStats = (p as PlayerController).stats
		_skills_label.text = "SKILLS (%s)
Scavenging Lv.%d (%d%%)
Combat Lv.%d (%d%%)
Carpentry Lv.%d (%d%%)
Fitness Lv.%d (%d%%)" % [
			GameManager.difficulty_mode,
			st.get_skill_level("scavenging"), int(st.get_skill_xp_ratio("scavenging") * 100.0),
			st.get_skill_level("combat"), int(st.get_skill_xp_ratio("combat") * 100.0),
			st.get_skill_level("carpentry"), int(st.get_skill_xp_ratio("carpentry") * 100.0),
			st.get_skill_level("fitness"), int(st.get_skill_xp_ratio("fitness") * 100.0),
		]


func _refresh_equipment() -> void:
	for eq_name in InventoryManager.EQUIPMENT_SLOTS:
		var entry: Dictionary = _equip_buttons.get(eq_name, {})
		if entry.is_empty():
			continue
		var btn: InventorySlotButton = entry["button"] as InventorySlotButton
		var lbl: Label = entry["label"] as Label
		var eq_data: Dictionary = InventoryManager.equipment.get(eq_name, {})
		btn.set_slot_data(eq_data, "", false, false)
		if eq_data.is_empty():
			lbl.text = "%s\n(Empty)" % eq_name
		else:
			var item := InventoryManager.get_item_data(str(eq_data.get("item_id", "")))
			lbl.text = "%s\n%s" % [eq_name, item.display_name if item != null else "Unknown"]


func _refresh_slots() -> void:
	for i in range(_slot_buttons.size()):
		var slot := InventoryManager.slots[i] if i < InventoryManager.slots.size() else {}
		var hotkey_tag := _get_hotkey_tag_for_slot(i)
		var matches := _matches_filter(slot)
		_slot_buttons[i].set_slot_data(slot, hotkey_tag, i == _selected_slot_idx, not matches)


func _refresh_inspector() -> void:
	var has_sel := _selected_slot_idx >= 0 and _selected_slot_idx < InventoryManager.slots.size() and not InventoryManager.slots[_selected_slot_idx].is_empty()
	if not has_sel:
		inspector_icon.texture = null
		inspector_name.text = "Select an item"
		inspector_meta.text = "Drag slots to reorder or merge stacks."
		inspector_desc.text = "Right-click a slot to quickly use or equip."
		btn_use.disabled = true
		btn_split.disabled = true
		btn_drop_one.disabled = true
		btn_drop_all.disabled = true
		return

	var slot := InventoryManager.slots[_selected_slot_idx]
	var data := InventoryManager.get_item_data(str(slot.get("item_id", "")))
	if data == null:
		return
	var qty := int(slot.get("quantity", 1))
	var dur := int(slot.get("durability", 0))

	inspector_icon.texture = data.icon
	inspector_name.text = "%s  x%d" % [data.display_name, qty] if qty > 1 else data.display_name
	var meta_parts: Array[String] = [data.category, "%.1f kg" % (data.weight * qty)]
	if data.melee_damage > 0.0:
		meta_parts.append("DMG %.0f" % data.melee_damage)
	if data.max_durability > 0:
		meta_parts.append("DUR %d/%d" % [dur, data.max_durability])
	if data.hunger_restore > 0.0:
		meta_parts.append("+%.0f Hunger" % data.hunger_restore)
	if data.thirst_restore > 0.0:
		meta_parts.append("+%.0f Thirst" % data.thirst_restore)
	if data.health_restore > 0.0:
		meta_parts.append("+%.0f Health" % data.health_restore)
	inspector_meta.text = "  |  ".join(meta_parts)
	inspector_desc.text = data.description

	if data.is_equippable():
		btn_use.text = "Equip"
		btn_use.disabled = false
	elif data.is_placeable():
		btn_use.text = "Place"
		btn_use.disabled = false
	elif data.is_consumable:
		btn_use.text = "Use"
		btn_use.disabled = false
	else:
		btn_use.text = "Use"
		btn_use.disabled = true

	btn_split.disabled = qty <= 1
	btn_drop_one.disabled = false
	btn_drop_all.disabled = qty <= 1


func _matches_filter(slot: Dictionary) -> bool:
	if _active_filter == "All" or slot.is_empty():
		return true
	var data := InventoryManager.get_item_data(str(slot.get("item_id", "")))
	if data == null:
		return false
	match _active_filter:
		"Consumables":
			return data.category == "Food" or data.category == "Water"
		"Medical":
			return data.category == "Medical"
		"Gear":
			return data.category == "Weapon" or data.category == "Tool" or data.category == "Ammo"
		"Material":
			return data.category == "Material" or data.category == "Quest"
	return true


func _get_hotkey_tag_for_slot(slot_idx: int) -> String:
	for h in range(InventoryManager.quickbar_indices.size()):
		if InventoryManager.quickbar_indices[h] == slot_idx:
			return str(h + 1)
	return ""


func _on_inventory_slot_clicked(slot_idx: int, mouse_button: int) -> void:
	_selected_slot_idx = slot_idx
	if mouse_button == MOUSE_BUTTON_RIGHT:
		InventoryManager.use_slot(slot_idx)
	refresh()


func _on_equip_slot_clicked(_slot_idx: int, _mouse_button: int, eq_name: String) -> void:
	InventoryManager.unequip_slot(eq_name)
	refresh()


func _on_slot_dropped(from_source: String, from_idx: int, to_source: String, to_idx: int) -> void:
	if from_source == "inventory" and to_source == "inventory":
		if InventoryManager.swap_or_merge_slots(from_idx, to_idx):
			_selected_slot_idx = to_idx
			refresh()


func _on_use_pressed() -> void:
	if _selected_slot_idx >= 0:
		InventoryManager.use_slot(_selected_slot_idx)
		refresh()


func _on_split_pressed() -> void:
	if _selected_slot_idx >= 0:
		InventoryManager.split_slot(_selected_slot_idx)
		refresh()


func _on_drop_one_pressed() -> void:
	if _selected_slot_idx >= 0:
		InventoryManager.drop_slot(_selected_slot_idx, 1)
		refresh()


func _on_drop_all_pressed() -> void:
	if _selected_slot_idx >= 0:
		InventoryManager.drop_slot(_selected_slot_idx, -1)
		refresh()


func _on_bind_hotbar(hotbar_idx: int) -> void:
	if _selected_slot_idx >= 0:
		InventoryManager.bind_quickbar(hotbar_idx, _selected_slot_idx)
		GameManager.notify("Bound slot to Quickbar [%d]." % (hotbar_idx + 1), "info")
		refresh()
