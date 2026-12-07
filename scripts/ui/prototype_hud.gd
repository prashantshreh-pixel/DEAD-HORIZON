extends CanvasLayer
## Milestone 2 HUD: clock badge, pack weight readout, 6-slot Quickbar,
## floating [E] / [Hold E] prompt with gather bar, and toast notifications.

@onready var clock_label: Label = %ClockLabel
@onready var bag_label: Label = %BagLabel
@onready var debug_label: Label = %DebugLabel
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel
@onready var interaction_prompt: InteractionPrompt = %InteractionPrompt
@onready var quickbar_row: HBoxContainer = %QuickbarRow

var _quickbar_buttons: Array[InventorySlotButton] = []
var _toast_timer: float = 0.0


func _ready() -> void:
	toast_panel.visible = false
	debug_label.visible = false
	_build_quickbar()
	GameManager.notification_requested.connect(_on_notification_requested)
	InventoryManager.inventory_changed.connect(_refresh_inventory_hud)
	InventoryManager.quickbar_changed.connect(_on_quickbar_changed)
	_refresh_inventory_hud()


func bind_player_interaction(player_interaction: PlayerInteraction) -> void:
	if player_interaction == null:
		return
	if not player_interaction.nearest_interactable_changed.is_connected(_on_interactable_changed):
		player_interaction.nearest_interactable_changed.connect(_on_interactable_changed)
	if not player_interaction.gather_progress_changed.is_connected(_on_gather_progress_changed):
		player_interaction.gather_progress_changed.connect(_on_gather_progress_changed)


func set_debug_status(enabled: bool) -> void:
	debug_label.visible = enabled


func _process(delta: float) -> void:
	clock_label.text = TimeManager.get_day_time_label()
	if debug_label.visible and GameManager.active_player != null:
		var pos := GameManager.active_player.global_position
		var walker_info := ""
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is ZombieController:
				var z := node as ZombieController
				walker_info = "  |  Walker AI: %s" % z.ai.get_state_name()
				break
		debug_label.text = "DEBUG [F3]  Player: (%.0f, %.0f)%s" % [pos.x, pos.y, walker_info]

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false


func _build_quickbar() -> void:
	_quickbar_buttons.clear()
	for i in range(InventoryManager.QUICKBAR_SIZE):
		var btn := InventorySlotButton.new()
		btn.configure("quickbar", i, false, Vector2(54, 54))
		btn.slot_clicked.connect(_on_quickbar_clicked)
		quickbar_row.add_child(btn)
		_quickbar_buttons.append(btn)


func _on_quickbar_clicked(hotbar_idx: int, _mouse_button: int) -> void:
	if GameManager.is_gameplay_active():
		InventoryManager.activate_quickbar(hotbar_idx)


func _on_quickbar_changed(_selected_idx: int) -> void:
	_refresh_quickbar()


func _refresh_inventory_hud() -> void:
	_update_bag_summary()
	_refresh_quickbar()


func _refresh_quickbar() -> void:
	for i in range(_quickbar_buttons.size()):
		var slot := InventoryManager.get_quickbar_slot(i)
		var is_sel := (i == InventoryManager.selected_quickbar_slot)
		_quickbar_buttons[i].set_slot_data(slot, str(i + 1), is_sel, false)


func _on_interactable_changed(interactable: Interactable) -> void:
	interaction_prompt.set_target(interactable)


func _on_gather_progress_changed(progress: float, active: bool) -> void:
	interaction_prompt.set_gather_progress(progress, active)


func _update_bag_summary() -> void:
	var total_items := 0
	for slot in InventoryManager.slots:
		if not slot.is_empty():
			total_items += int(slot.get("quantity", 0))
	var cur_w := InventoryManager.get_current_weight()
	var max_w := InventoryManager.get_max_weight()
	var suffix := " [HEAVY]" if InventoryManager.is_overencumbered() else ""
	bag_label.text = "Pack [I]: %d items  (%.1f / %.0f kg)%s" % [total_items, cur_w, max_w, suffix]
	bag_label.add_theme_color_override("font_color", Color("#E06666") if InventoryManager.is_overencumbered() else Color("#C98842"))


func _on_notification_requested(message: String, severity: String) -> void:
	toast_label.text = message
	match severity:
		"warning":
			toast_label.add_theme_color_override("font_color", Color("#E06666"))
		"loot":
			toast_label.add_theme_color_override("font_color", Color("#C98842"))
		_:
			toast_label.add_theme_color_override("font_color", Color("#E2DDD3"))
	toast_panel.visible = true
	_toast_timer = 3.8
