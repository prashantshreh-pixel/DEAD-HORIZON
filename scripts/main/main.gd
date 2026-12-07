extends Node
## Main scene orchestrating Greenfield Village, HUD, InventoryUI, and ContainerUI.

@onready var world: WorldManager = $GreenfieldVillage
@onready var hud: CanvasLayer = $PrototypeHUD
@onready var inventory_ui: CanvasLayer = $InventoryUI
@onready var container_ui: CanvasLayer = $ContainerUI


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.PLAYING)
	TimeManager.time_scale = 1.0
	TimeManager.is_running = true

	# Give survivor minimal Day 1 pocket supplies on a fresh empty pack
	if InventoryManager.get_current_weight() <= 0.0:
		InventoryManager.add_item("bandage", 1)
		InventoryManager.add_item("water_bottle", 1)

	if world != null and hud != null and hud.has_method("bind_player_interaction"):
		hud.call("bind_player_interaction", world.get_player_interaction())

	if not GameManager.container_open_requested.is_connected(_on_container_open_requested):
		GameManager.container_open_requested.connect(_on_container_open_requested)

	GameManager.notify("Greenfield Village — Hold [E] to gather trees/rocks, [E] to search crates, [I] for pack.", "info")


func _on_container_open_requested(container: Node) -> void:
	if container is LootContainer and container_ui != null:
		if inventory_ui != null and inventory_ui.visible:
			inventory_ui.call("close_inventory")
		container_ui.call("open_container", container)


func _unhandled_input(event: InputEvent) -> void:
	# Close modal overlays cleanly with Esc
	if event.is_action_pressed("pause"):
		if container_ui != null and container_ui.visible:
			container_ui.call("close_container")
			get_viewport().set_input_as_handled()
			return
		if inventory_ui != null and inventory_ui.visible:
			inventory_ui.call("close_inventory")
			get_viewport().set_input_as_handled()
			return

	# Pressing E again while ContainerUI is open closes it cleanly
	if event.is_action_pressed("interact") and container_ui != null and container_ui.visible:
		container_ui.call("close_container")
		get_viewport().set_input_as_handled()
		return

	# Toggle Inventory with I (or Tab)
	if event.is_action_pressed("toggle_inventory") or event.is_action_pressed("toggle_status"):
		if container_ui != null and container_ui.visible:
			container_ui.call("close_container")
		if inventory_ui != null:
			inventory_ui.call("toggle_inventory")
			get_viewport().set_input_as_handled()
			return

	# Hotbar keys 1-6 during active gameplay
	if GameManager.is_gameplay_active():
		for i in range(InventoryManager.QUICKBAR_SIZE):
			if event.is_action_pressed("hotbar_%d" % (i + 1)):
				InventoryManager.activate_quickbar(i)
				get_viewport().set_input_as_handled()
				return

	# F3 Debug overlay toggle
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_F3 and world != null:
			var enabled := world.toggle_debug()
			if hud != null and hud.has_method("set_debug_status"):
				hud.call("set_debug_status", enabled)
			get_viewport().set_input_as_handled()
