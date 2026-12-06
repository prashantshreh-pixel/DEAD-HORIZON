extends CanvasLayer
## Lightweight Sprint 1 Prototype HUD: clock badge, carried item counter,
## floating [E] prompt, and transient toast feed.

@onready var clock_label: Label = %ClockLabel
@onready var bag_label: Label = %BagLabel
@onready var debug_label: Label = %DebugLabel
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel
@onready var interaction_prompt: InteractionPrompt = %InteractionPrompt

var _toast_timer: float = 0.0


func _ready() -> void:
	toast_panel.visible = false
	debug_label.visible = false
	GameManager.notification_requested.connect(_on_notification_requested)
	InventoryManager.inventory_changed.connect(_update_bag_summary)
	_update_bag_summary()


func bind_player_interaction(player_interaction: PlayerInteraction) -> void:
	if player_interaction == null:
		return
	if not player_interaction.nearest_interactable_changed.is_connected(_on_interactable_changed):
		player_interaction.nearest_interactable_changed.connect(_on_interactable_changed)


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


func _on_interactable_changed(interactable: Interactable) -> void:
	interaction_prompt.set_target(interactable)


func _update_bag_summary() -> void:
	var total_items := 0
	for slot in InventoryManager.slots:
		if not slot.is_empty():
			total_items += int(slot.get("quantity", 0))
	bag_label.text = "Pack: %d items  (%.1f / %.0f kg)" % [
		total_items,
		InventoryManager.get_current_weight(),
		InventoryManager.get_max_weight(),
	]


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
