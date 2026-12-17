extends CanvasLayer
## Overgrown-Twilight Crafting Screen [C] supporting tier filters,
## live ingredient validation, and tactile timed craft execution.

const TIER_FILTERS: Array[Dictionary] = [
	{"id": "All", "label": "All Recipes"},
	{"id": "None", "label": "Basic"},
	{"id": "Campfire", "label": "Campfire"},
	{"id": "Workbench", "label": "Workbench"},
	{"id": "Workshop", "label": "Workshop"},
]

@onready var tier_bar: HBoxContainer = %TierBar
@onready var recipe_list: VBoxContainer = %RecipeList
@onready var detail_icon: TextureRect = %CraftDetailIcon
@onready var detail_name: Label = %CraftDetailName
@onready var detail_meta: Label = %CraftDetailMeta
@onready var detail_desc: Label = %CraftDetailDesc
@onready var ingredients_list: VBoxContainer = %IngredientsList
@onready var craft_progress: ProgressBar = %CraftProgress
@onready var btn_craft: Button = %BtnCraft
@onready var btn_close: Button = %BtnCraftClose

var _crafting_system: CraftingSystem = null
var _available_stations: Array[String] = []
var _active_tier: String = "All"
var _selected_recipe: CraftingRecipe = null
var _tier_buttons: Dictionary = {}

var _is_crafting: bool = false
var _craft_elapsed: float = 0.0
var _craft_duration: float = 0.5


func _ready() -> void:
	visible = false
	craft_progress.visible = false
	_build_tier_tabs()
	btn_craft.pressed.connect(_on_craft_pressed)
	btn_close.pressed.connect(close_crafting)
	InventoryManager.inventory_changed.connect(refresh)
	set_process(false)


func _exit_tree() -> void:
	if InventoryManager != null and InventoryManager.inventory_changed.is_connected(refresh):
		InventoryManager.inventory_changed.disconnect(refresh)
	_selected_recipe = null
	_crafting_system = null


func bind_crafting_system(cs: CraftingSystem) -> void:
	_crafting_system = cs
	refresh()


func open_crafting(stations: Array[String] = []) -> void:
	_available_stations = stations.duplicate()
	_cancel_crafting()
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_crafting() -> void:
	if not visible:
		return
	_cancel_crafting()
	visible = false
	GameManager.set_state(GameManager.GameState.PLAYING)


func _process(delta: float) -> void:
	if not _is_crafting or _selected_recipe == null:
		return
	_craft_elapsed += delta
	craft_progress.value = clampf(_craft_elapsed / maxf(_craft_duration, 0.1), 0.0, 1.0) * 100.0
	if _craft_elapsed >= _craft_duration:
		var recipe := _selected_recipe
		_cancel_crafting()
		if _crafting_system != null:
			_crafting_system.craft_recipe(recipe, _available_stations)
		refresh()


func refresh() -> void:
	if not visible or not is_inside_tree() or _crafting_system == null:
		return
	_rebuild_recipe_list()
	_refresh_detail()


func _build_tier_tabs() -> void:
	for t in TIER_FILTERS:
		var btn := Button.new()
		var tid := str(t["id"])
		btn.text = str(t["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_set_tier.bind(tid))
		tier_bar.add_child(btn)
		_tier_buttons[tid] = btn
	_update_tier_highlights()


func _set_tier(tid: String) -> void:
	_active_tier = tid
	_cancel_crafting()
	_update_tier_highlights()
	refresh()


func _update_tier_highlights() -> void:
	for tid in _tier_buttons.keys():
		var btn: Button = _tier_buttons[tid] as Button
		if btn != null:
			btn.modulate = Color("#C98842") if tid == _active_tier else Color("#E2DDD3")


func _rebuild_recipe_list() -> void:
	for child in recipe_list.get_children():
		child.queue_free()

	var recipes := _crafting_system.get_sorted_recipes()
	var visible_recipes: Array[CraftingRecipe] = []
	for recipe in recipes:
		if _active_tier != "All" and recipe.required_station != _active_tier:
			continue
		visible_recipes.append(recipe)

	if _selected_recipe == null or not visible_recipes.has(_selected_recipe):
		_selected_recipe = visible_recipes[0] if not visible_recipes.is_empty() else null

	for recipe in visible_recipes:
		var check := _crafting_system.can_craft(recipe, _available_stations)
		var ok := bool(check.get("ok", false))
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 42)
		if recipe.result_item != null and recipe.result_item.icon != null:
			btn.icon = recipe.result_item.icon
			btn.expand_icon = false
		var status_tag := "[READY]" if ok else "[LOCKED]"
		btn.text = "  %s  %s" % [recipe.display_name, status_tag]
		if recipe == _selected_recipe:
			btn.modulate = Color("#C98842")
		elif ok:
			btn.modulate = Color("#A8D69E")
		else:
			btn.modulate = Color(0.72, 0.75, 0.78, 0.85)
		btn.pressed.connect(_select_recipe.bind(recipe))
		recipe_list.add_child(btn)


func _select_recipe(recipe: CraftingRecipe) -> void:
	_cancel_crafting()
	_selected_recipe = recipe
	refresh()


func _refresh_detail() -> void:
	for child in ingredients_list.get_children():
		child.queue_free()

	if _selected_recipe == null or _selected_recipe.result_item == null:
		detail_icon.texture = null
		detail_name.text = "No Recipe Selected"
		detail_meta.text = ""
		detail_desc.text = ""
		btn_craft.disabled = true
		return

	var r := _selected_recipe
	var out_item := r.result_item
	detail_icon.texture = out_item.icon
	detail_name.text = "%s  (x%d)" % [r.display_name, r.result_quantity]
	var station_str := "Hand Crafting" if r.required_station == "None" else "Station: %s" % r.required_station
	var stats_str := ""
	if out_item.melee_damage > 0.0:
		stats_str = "  |  DMG %.0f  |  DUR %d" % [out_item.melee_damage, out_item.max_durability]
	elif out_item.health_restore > 0.0:
		stats_str = "  |  +%.0f HP" % out_item.health_restore
	detail_meta.text = "%s%s" % [station_str, stats_str]
	detail_desc.text = r.description if not r.description.is_empty() else out_item.description

	for req in r.ingredients:
		if req == null or req.item == null:
			continue
		var owned := InventoryManager.count_item(req.item.item_id)
		var enough := owned >= req.quantity
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var ico := TextureRect.new()
		ico.texture = req.item.icon
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.custom_minimum_size = Vector2(24, 24)
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lbl := Label.new()
		lbl.text = "%s:  %d / %d" % [req.item.display_name, owned, req.quantity]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#5A9B50") if enough else Color("#E06666"))
		row.add_child(ico)
		row.add_child(lbl)
		ingredients_list.add_child(row)

	var check := _crafting_system.can_craft(r, _available_stations)
	var ok := bool(check.get("ok", false))
	btn_craft.disabled = not ok or _is_crafting
	btn_craft.text = "Crafting..." if _is_crafting else ("Craft %s" % r.display_name if ok else str(check.get("reason", "Missing Materials")))


func _on_craft_pressed() -> void:
	if _selected_recipe == null or _crafting_system == null or _is_crafting:
		return
	var check := _crafting_system.can_craft(_selected_recipe, _available_stations)
	if not bool(check.get("ok", false)):
		return
	_is_crafting = true
	_craft_elapsed = 0.0
	_craft_duration = clampf(_selected_recipe.crafting_time * 0.35, 0.35, 1.0)
	craft_progress.value = 0.0
	craft_progress.visible = true
	btn_craft.disabled = true
	btn_craft.text = "Crafting..."
	set_process(true)


func _cancel_crafting() -> void:
	_is_crafting = false
	_craft_elapsed = 0.0
	set_process(false)
	if craft_progress != null:
		craft_progress.visible = false
		craft_progress.value = 0.0
