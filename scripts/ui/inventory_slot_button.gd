class_name InventorySlotButton
extends Button
## Reusable Overgrown-Twilight item slot widget supporting Nearest-filtered icons,
## stack badge, durability strip, hotbar tag, and native Godot 4 drag-and-drop.

signal slot_clicked(slot_index: int, mouse_button: int)
signal slot_dropped(from_source: String, from_index: int, to_source: String, to_index: int)

var source_id: String = "inventory"
var slot_index: int = -1
var drag_enabled: bool = true

var _icon_rect: TextureRect
var _qty_label: Label
var _hotkey_label: Label
var _durability_bar: ColorRect
var _durability_bg: ColorRect
const COLOR_DUR_HIGH := Color("#5A9B50")
const COLOR_DUR_MID := Color("#C98842")
const COLOR_DUR_LOW := Color("#B83B3B")
const COLOR_DIMMED := Color(0.55, 0.55, 0.55, 0.75)

var _has_item: bool = false
var _is_selected_visual: int = -1

var _style_normal: StyleBoxFlat
var _style_selected: StyleBoxFlat
var _style_hover: StyleBoxFlat


func _ready() -> void:
	custom_minimum_size = Vector2(56, 56)
	focus_mode = Control.FOCUS_NONE
	_build_styles()
	_build_children()
	_apply_selected(false)
	gui_input.connect(_on_gui_input)


func configure(p_source: String, p_index: int, p_drag_enabled: bool = true, slot_size: Vector2 = Vector2(56, 56)) -> void:
	source_id = p_source
	slot_index = p_index
	drag_enabled = p_drag_enabled
	custom_minimum_size = slot_size


func set_slot_data(slot_dict: Dictionary, hotkey_text: String = "", selected: bool = false, dimmed: bool = false) -> void:
	if _icon_rect == null:
		return
	_apply_selected(selected)
	_hotkey_label.text = hotkey_text
	_hotkey_label.visible = not hotkey_text.is_empty()

	if slot_dict.is_empty():
		_has_item = false
		_icon_rect.texture = null
		_qty_label.visible = false
		_durability_bg.visible = false
		tooltip_text = ""
		modulate = Color(1.0, 1.0, 1.0, 0.55 if dimmed else 1.0)
		return

	var item_id := str(slot_dict.get("item_id", ""))
	var qty := int(slot_dict.get("quantity", 1))
	var dur := int(slot_dict.get("durability", 0))
	var data := InventoryManager.get_item_data(item_id)

	_has_item = (data != null)
	if data == null:
		_icon_rect.texture = null
		_qty_label.visible = false
		_durability_bg.visible = false
		return

	_icon_rect.texture = data.icon
	_qty_label.text = str(qty)
	_qty_label.visible = qty > 1
	tooltip_text = "%s (%s) — %.1f kg" % [data.display_name, data.category, data.weight * qty]

	if data.max_durability > 0:
		var ratio := clampf(float(dur) / float(data.max_durability), 0.0, 1.0)
		_durability_bg.visible = true
		_durability_bar.size.x = maxf(2.0, 44.0 * ratio)
		if ratio > 0.5:
			_durability_bar.color = COLOR_DUR_HIGH
		elif ratio > 0.25:
			_durability_bar.color = COLOR_DUR_MID
		else:
			_durability_bar.color = COLOR_DUR_LOW
	else:
		_durability_bg.visible = false

	modulate = COLOR_DIMMED if dimmed else Color.WHITE


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
			slot_clicked.emit(slot_index, mb.button_index)


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not drag_enabled or not _has_item:
		return null
	var preview := TextureRect.new()
	preview.texture = _icon_rect.texture
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.custom_minimum_size = Vector2(40, 40)
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {
		"source_id": source_id,
		"slot_index": slot_index,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not drag_enabled or not (data is Dictionary):
		return false
	var d := data as Dictionary
	return d.has("source_id") and d.has("slot_index")


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var d := data as Dictionary
	slot_dropped.emit(str(d["source_id"]), int(d["slot_index"]), source_id, slot_index)


func _build_styles() -> void:
	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color("#161A1D")
	_style_normal.set_border_width_all(1)
	_style_normal.border_color = Color("#364147")
	_style_normal.set_corner_radius_all(3)

	_style_hover = StyleBoxFlat.new()
	_style_hover.bg_color = Color("#1E2429")
	_style_hover.set_border_width_all(1)
	_style_hover.border_color = Color("#7A8084")
	_style_hover.set_corner_radius_all(3)

	_style_selected = StyleBoxFlat.new()
	_style_selected.bg_color = Color("#242B30")
	_style_selected.set_border_width_all(2)
	_style_selected.border_color = Color("#C98842")
	_style_selected.set_corner_radius_all(3)

	add_theme_stylebox_override("hover", _style_hover)
	add_theme_stylebox_override("pressed", _style_selected)


func _apply_selected(selected: bool) -> void:
	var flag := 1 if selected else 0
	if _is_selected_visual == flag:
		return
	_is_selected_visual = flag
	add_theme_stylebox_override("normal", _style_selected if selected else _style_normal)


func _build_children() -> void:
	_icon_rect = TextureRect.new()
	_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon_rect.offset_left = 8
	_icon_rect.offset_top = 8
	_icon_rect.offset_right = -8
	_icon_rect.offset_bottom = -8
	add_child(_icon_rect)

	_hotkey_label = Label.new()
	_hotkey_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hotkey_label.position = Vector2(4, 2)
	_hotkey_label.add_theme_font_size_override("font_size", 10)
	_hotkey_label.add_theme_color_override("font_color", Color("#C98842"))
	add_child(_hotkey_label)

	_qty_label = Label.new()
	_qty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_qty_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_qty_label.offset_left = -28
	_qty_label.offset_top = -18
	_qty_label.offset_right = -4
	_qty_label.offset_bottom = -2
	_qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_qty_label.add_theme_font_size_override("font_size", 11)
	_qty_label.add_theme_color_override("font_color", Color("#E2DDD3"))
	add_child(_qty_label)

	_durability_bg = ColorRect.new()
	_durability_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_durability_bg.color = Color(0.08, 0.1, 0.12, 0.9)
	_durability_bg.position = Vector2(6, 48)
	_durability_bg.size = Vector2(44, 4)
	_durability_bg.visible = false
	add_child(_durability_bg)

	_durability_bar = ColorRect.new()
	_durability_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_durability_bar.color = Color("#5A9B50")
	_durability_bar.position = Vector2(0, 0)
	_durability_bar.size = Vector2(44, 4)
	_durability_bg.add_child(_durability_bar)
