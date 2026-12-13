extends CanvasLayer
## Dual-pane transfer window between a world LootContainer and Player Inventory.

signal closed()

@onready var container_title: Label = %ContainerTitle
@onready var container_grid: GridContainer = %ContainerGrid
@onready var player_grid: GridContainer = %PlayerGrid
@onready var weight_label: Label = %ContainerWeightLabel
@onready var btn_take_all: Button = %BtnTakeAll
@onready var btn_close: Button = %BtnContainerClose

var _active_container: LootContainer = null
var _container_buttons: Array[InventorySlotButton] = []
var _player_buttons: Array[InventorySlotButton] = []


func _ready() -> void:
	visible = false
	_build_player_grid()
	btn_take_all.pressed.connect(_on_take_all_pressed)
	btn_close.pressed.connect(close_container)
	InventoryManager.inventory_changed.connect(refresh)


func _exit_tree() -> void:
	if InventoryManager != null and InventoryManager.inventory_changed.is_connected(refresh):
		InventoryManager.inventory_changed.disconnect(refresh)
	_active_container = null


func open_container(container: LootContainer) -> void:
	if container == null:
		return
	_active_container = container
	container_title.text = container.display_name.to_upper()
	_rebuild_container_grid(container.container_slots.size())
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_container() -> void:
	if not visible:
		return
	visible = false
	if is_instance_valid(_active_container):
		_active_container.notify_contents_changed()
	_active_container = null
	GameManager.set_state(GameManager.GameState.PLAYING)
	closed.emit()


func refresh() -> void:
	if not visible or not is_instance_valid(_active_container):
		return
	for i in range(_container_buttons.size()):
		var slot := _active_container.container_slots[i] if i < _active_container.container_slots.size() else {}
		_container_buttons[i].set_slot_data(slot, "", false, false)

	for i in range(_player_buttons.size()):
		var slot := InventoryManager.slots[i] if i < InventoryManager.slots.size() else {}
		_player_buttons[i].set_slot_data(slot, "", false, false)

	weight_label.text = "Pack Weight: %.1f / %.0f kg  (Click item to transfer)" % [
		InventoryManager.get_current_weight(),
		InventoryManager.get_max_weight(),
	]
	btn_take_all.disabled = _active_container.is_empty()


func _rebuild_container_grid(slot_count: int) -> void:
	if _container_buttons.size() == slot_count:
		return
	for child in container_grid.get_children():
		child.queue_free()
	_container_buttons.clear()
	for i in range(slot_count):
		var btn := InventorySlotButton.new()
		btn.configure("container", i, false, Vector2(56, 56))
		btn.slot_clicked.connect(_on_container_slot_clicked)
		container_grid.add_child(btn)
		_container_buttons.append(btn)


func _build_player_grid() -> void:
	_player_buttons.clear()
	for i in range(InventoryManager.DEFAULT_SLOT_COUNT):
		var btn := InventorySlotButton.new()
		btn.configure("player", i, false, Vector2(56, 56))
		btn.slot_clicked.connect(_on_player_slot_clicked)
		player_grid.add_child(btn)
		_player_buttons.append(btn)


func _on_container_slot_clicked(slot_idx: int, _mouse_button: int) -> void:
	if not is_instance_valid(_active_container):
		return
	if InventoryManager.transfer_from_external(slot_idx, _active_container.container_slots):
		_active_container.notify_contents_changed()
		refresh()


func _on_player_slot_clicked(slot_idx: int, _mouse_button: int) -> void:
	if not is_instance_valid(_active_container):
		return
	if InventoryManager.transfer_to_external(slot_idx, _active_container.container_slots):
		_active_container.notify_contents_changed()
		refresh()


func _on_take_all_pressed() -> void:
	if not is_instance_valid(_active_container):
		return
	var moved := InventoryManager.take_all_from_external(_active_container.container_slots)
	_active_container.notify_contents_changed()
	if moved > 0:
		GameManager.notify("Took %d items from %s." % [moved, _active_container.display_name], "loot")
	refresh()
