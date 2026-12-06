extends Control
## Phase 0 Foundation Verification Boot Screen.
## Validates autoloads, resource registries, pixel-art starter assets, and InputMap bindings.

const PALETTE_SWATCHES: Array[Dictionary] = [
	{"name": "Bunker Slate", "color": Color("#161A1D")},
	{"name": "Weathered Steel", "color": Color("#364147")},
	{"name": "Deep Pine", "color": Color("#2A3D2C")},
	{"name": "Overgrown Moss", "color": Color("#496541")},
	{"name": "Cracked Asphalt", "color": Color("#52575B")},
	{"name": "Weathered Plank", "color": Color("#6E5038")},
	{"name": "Rusted Iron", "color": Color("#8A452A")},
	{"name": "Oxidized Amber", "color": Color("#C98842")},
	{"name": "Muted Crimson", "color": Color("#B83B3B")},
	{"name": "Rainwater Blue", "color": Color("#4882A8")},
]

const MONITORED_ACTIONS: Array[String] = [
	"move_up", "move_down", "move_left", "move_right",
	"sprint", "interact", "attack", "alt_action", "dodge",
	"toggle_inventory", "toggle_crafting", "toggle_map",
	"toggle_journal", "toggle_status", "pause",
]

@onready var status_label: Label = %StatusLabel
@onready var clock_label: Label = %ClockLabel
@onready var input_label: Label = %InputLabel
@onready var swatch_bar: HBoxContainer = %SwatchBar
@onready var items_grid: GridContainer = %ItemsGrid


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.PLAYING)
	TimeManager.time_scale = 20.0  # Accelerated clock for Phase 0 verification
	TimeManager.is_running = true

	_populate_palette()
	_populate_item_gallery()
	_update_diagnostics()


func _process(_delta: float) -> void:
	clock_label.text = "TimeManager (20x preview):  %s" % TimeManager.get_day_time_label()
	var pressed: Array[String] = []
	for action in MONITORED_ACTIONS:
		if Input.is_action_pressed(action):
			pressed.append(action)
	if pressed.is_empty():
		input_label.text = "InputMap Live Check:  Press WASD / Shift / E / I / C / Space / Click to test..."
	else:
		input_label.text = "InputMap Active:  %s" % ", ".join(pressed)


func _populate_palette() -> void:
	for swatch in PALETTE_SWATCHES:
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(92, 54)
		var rect := ColorRect.new()
		rect.color = swatch["color"]
		rect.custom_minimum_size = Vector2(88, 28)
		var lbl := Label.new()
		lbl.text = swatch["name"]
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color("#E2DDD3"))
		box.add_child(rect)
		box.add_child(lbl)
		swatch_bar.add_child(box)


func _populate_item_gallery() -> void:
	var ids := InventoryManager.item_registry.keys()
	ids.sort()
	for item_id in ids:
		var item: ItemData = InventoryManager.get_item_data(item_id)
		if item == null:
			continue
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(148, 56)
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 8)
		var tex := TextureRect.new()
		tex.texture = item.icon
		tex.custom_minimum_size = Vector2(36, 36)
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var info := Label.new()
		info.text = "%s\n[%s | %.1fkg]" % [item.display_name, item.category, item.weight]
		info.add_theme_font_size_override("font_size", 12)
		info.add_theme_color_override("font_color", Color("#E2DDD3"))
		hbox.add_child(tex)
		hbox.add_child(info)
		card.add_child(hbox)
		items_grid.add_child(card)


func _update_diagnostics() -> void:
	var item_count := InventoryManager.item_registry.size()
	var recipe_count := InventoryManager.recipe_registry.size()
	var has_save := SaveManager.has_save()
	status_label.text = (
		"Autoloads Online:  GameManager | InventoryManager (%d items, %d recipes) | TimeManager | SaveManager (save exists: %s) | AudioManager"
		% [item_count, recipe_count, str(has_save)]
	)
