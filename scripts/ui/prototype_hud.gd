extends CanvasLayer
## Core Survival HUD (Milestone 3 + Phase 3):
## Bottom-left Survival Vitals (HP, Hunger, Thirst, Stamina + conditional Fatigue/Infection),
## 6-slot Quickbar, Active Objective tracker, Region/Weather/Time header, and floating [E] prompt.

@onready var location_title: Label = %LocationTitle
@onready var objective_label: Label = %ObjectiveLabel
@onready var clock_label: Label = %ClockLabel
@onready var weather_label: Label = %WeatherLabel
@onready var flashlight_label: Label = %FlashlightLabel
@onready var bag_label: Label = %BagLabel
@onready var debug_label: Label = %DebugLabel
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel
@onready var placement_banner: PanelContainer = %PlacementBanner
@onready var placement_label: Label = %PlacementLabel
@onready var interaction_prompt: InteractionPrompt = %InteractionPrompt
@onready var quickbar_row: HBoxContainer = %QuickbarRow
@onready var weapon_icon: TextureRect = %WeaponIcon
@onready var weapon_name_lbl: Label = %WeaponName
@onready var weapon_meta_lbl: Label = %WeaponMeta

@onready var hp_bar: ProgressBar = %HPBar
@onready var hp_val: Label = %HPVal
@onready var hunger_bar: ProgressBar = %HungerBar
@onready var hunger_val: Label = %HungerVal
@onready var thirst_bar: ProgressBar = %ThirstBar
@onready var thirst_val: Label = %ThirstVal
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var stamina_val: Label = %StaminaVal
@onready var fatigue_row: HBoxContainer = %FatigueRow
@onready var fatigue_bar: ProgressBar = %FatigueBar
@onready var fatigue_val: Label = %FatigueVal
@onready var infection_row: HBoxContainer = %InfectionRow
@onready var infection_bar: ProgressBar = %InfectionBar
@onready var infection_val: Label = %InfectionVal

var _quickbar_buttons: Array[InventorySlotButton] = []
var _toast_timer: float = 0.0
var _bound_stats: PlayerStats = null
var _quest_system: QuestSystem = null


func _ready() -> void:
	toast_panel.visible = false
	placement_banner.visible = false
	debug_label.visible = false
	fatigue_row.visible = false
	infection_row.visible = false
	_build_quickbar()
	GameManager.notification_requested.connect(_on_notification_requested)
	GameManager.region_changed.connect(_on_region_changed)
	GameManager.weather_changed.connect(_on_weather_changed)
	GameManager.flashlight_toggled.connect(_on_flashlight_toggled)
	GameManager.quest_state_changed.connect(_refresh_objective)
	InventoryManager.inventory_changed.connect(_refresh_inventory_hud)
	InventoryManager.quickbar_changed.connect(_on_quickbar_changed)
	InventoryManager.equipment_changed.connect(_on_equipment_changed)
	_refresh_inventory_hud()
	_refresh_region_weather()
	_on_flashlight_toggled(GameManager.is_player_flashlight_on)


func bind_quest_system(qs: QuestSystem) -> void:
	_quest_system = qs
	_refresh_objective()


func bind_player_interaction(player_interaction: PlayerInteraction) -> void:
	if player_interaction == null:
		return
	if not player_interaction.nearest_interactable_changed.is_connected(_on_interactable_changed):
		player_interaction.nearest_interactable_changed.connect(_on_interactable_changed)
	if not player_interaction.gather_progress_changed.is_connected(_on_gather_progress_changed):
		player_interaction.gather_progress_changed.connect(_on_gather_progress_changed)


func bind_player_stats(stats: PlayerStats) -> void:
	if _bound_stats != null and is_instance_valid(_bound_stats):
		if _bound_stats.health_changed.is_connected(_on_health_changed):
			_bound_stats.health_changed.disconnect(_on_health_changed)
		if _bound_stats.hunger_changed.is_connected(_on_hunger_changed):
			_bound_stats.hunger_changed.disconnect(_on_hunger_changed)
		if _bound_stats.thirst_changed.is_connected(_on_thirst_changed):
			_bound_stats.thirst_changed.disconnect(_on_thirst_changed)
		if _bound_stats.stamina_changed.is_connected(_on_stamina_changed):
			_bound_stats.stamina_changed.disconnect(_on_stamina_changed)
		if _bound_stats.fatigue_changed.is_connected(_on_fatigue_changed):
			_bound_stats.fatigue_changed.disconnect(_on_fatigue_changed)
		if _bound_stats.infection_changed.is_connected(_on_infection_changed):
			_bound_stats.infection_changed.disconnect(_on_infection_changed)

	_bound_stats = stats
	if _bound_stats == null:
		return

	_bound_stats.health_changed.connect(_on_health_changed)
	_bound_stats.hunger_changed.connect(_on_hunger_changed)
	_bound_stats.thirst_changed.connect(_on_thirst_changed)
	_bound_stats.stamina_changed.connect(_on_stamina_changed)
	_bound_stats.fatigue_changed.connect(_on_fatigue_changed)
	_bound_stats.infection_changed.connect(_on_infection_changed)

	_on_health_changed(_bound_stats.health, _bound_stats.max_health)
	_on_hunger_changed(_bound_stats.hunger, _bound_stats.max_hunger)
	_on_thirst_changed(_bound_stats.thirst, _bound_stats.max_thirst)
	_on_stamina_changed(_bound_stats.stamina, _bound_stats.max_stamina)
	_on_fatigue_changed(_bound_stats.fatigue, PlayerStats.MAX_STAT)
	_on_infection_changed(_bound_stats.infection, PlayerStats.MAX_STAT)


func set_placement_banner(active: bool, structure_name: String) -> void:
	placement_banner.visible = active
	if active:
		placement_label.text = "BUILDING: %s  —  [LMB] Place  |  [Shift+LMB] Place Multiple  |  [RMB / Esc] Cancel" % structure_name


func set_debug_status(enabled: bool) -> void:
	debug_label.visible = enabled


func _process(delta: float) -> void:
	clock_label.text = TimeManager.get_day_time_label()
	_tint_clock_by_phase()
	if debug_label.visible and GameManager.active_player != null:
		var pos := GameManager.active_player.global_position
		var enemy_info := ""
		for node in get_tree().get_nodes_in_group("enemies"):
			if node is ZombieController:
				var z := node as ZombieController
				enemy_info = "  |  %s AI: %s" % [z.enemy_data.display_name, z.ai.get_state_name()]
				break
		debug_label.text = "DEBUG [F3]  Pos: (%.0f, %.0f)  Weather: %s%s" % [pos.x, pos.y, GameManager.current_weather, enemy_info]

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast_panel.visible = false


func _on_health_changed(v: float, mv: float) -> void:
	hp_bar.max_value = mv
	hp_bar.value = v
	hp_val.text = "%d/%d" % [int(ceilf(v)), int(mv)]


func _on_hunger_changed(v: float, mv: float) -> void:
	hunger_bar.max_value = mv
	hunger_bar.value = v
	hunger_val.text = "%d%%" % int(roundf(v))


func _on_thirst_changed(v: float, mv: float) -> void:
	thirst_bar.max_value = mv
	thirst_bar.value = v
	thirst_val.text = "%d%%" % int(roundf(v))


func _on_stamina_changed(v: float, mv: float) -> void:
	stamina_bar.max_value = mv
	stamina_bar.value = v
	stamina_val.text = "%d%%" % int(roundf(v))


func _on_fatigue_changed(v: float, mv: float) -> void:
	fatigue_row.visible = v >= 35.0
	fatigue_bar.max_value = mv
	fatigue_bar.value = v
	fatigue_val.text = "%d%%" % int(roundf(v))


func _on_infection_changed(v: float, mv: float) -> void:
	infection_row.visible = v > 0.0
	infection_bar.max_value = mv
	infection_bar.value = v
	infection_val.text = "%d%%" % int(ceilf(v))


func _on_region_changed(_rid: String, _dname: String) -> void:
	_refresh_region_weather()


func _on_flashlight_toggled(is_on: bool) -> void:
	if flashlight_label == null:
		return
	if is_on:
		flashlight_label.text = "Flashlight [F]: ON (Visible!)"
		flashlight_label.add_theme_color_override("font_color", Color("#EBB258"))
	else:
		flashlight_label.text = "Flashlight [F]: OFF (Stealth)"
		flashlight_label.add_theme_color_override("font_color", Color("#8A949A"))


func _tint_clock_by_phase() -> void:
	match TimeManager.get_phase():
		TimeManager.DayPhase.MORNING:
			clock_label.add_theme_color_override("font_color", Color("#B8D0EC"))
		TimeManager.DayPhase.DAY:
			clock_label.add_theme_color_override("font_color", Color("#E2DDD3"))
		TimeManager.DayPhase.SUNSET:
			clock_label.add_theme_color_override("font_color", Color("#E89B4A"))
		TimeManager.DayPhase.NIGHT:
			clock_label.add_theme_color_override("font_color", Color("#E06666"))


func _on_weather_changed(_w: String) -> void:
	_refresh_region_weather()


func _refresh_region_weather() -> void:
	location_title.text = "DEAD HORIZON  —  %s" % GameManager.get_current_region_name()
	weather_label.text = "Weather [F4]: %s" % GameManager.current_weather


func _refresh_objective() -> void:
	if _quest_system != null:
		objective_label.text = "Objective [J]: %s" % _quest_system.get_primary_objective_text()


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


func _on_equipment_changed(_slot_name: String) -> void:
	_refresh_weapon_badge()


func _refresh_inventory_hud() -> void:
	_update_bag_summary()
	_refresh_quickbar()
	_refresh_weapon_badge()


func _refresh_weapon_badge() -> void:
	var eq := InventoryManager.get_equipped_slot_dict("MainHand")
	if eq.is_empty():
		weapon_icon.texture = null
		weapon_name_lbl.text = "Unarmed Shove"
		weapon_meta_lbl.text = "LMB: 9 DMG  |  Space: Dodge"
		return
	var data := InventoryManager.get_item_data(str(eq.get("item_id", "")))
	if data == null:
		return
	weapon_icon.texture = data.icon
	weapon_name_lbl.text = data.display_name
	var dur := int(eq.get("durability", data.max_durability))
	if data.is_ranged:
		var ammo_cnt := InventoryManager.count_item(data.ammo_item_id)
		weapon_meta_lbl.text = "DMG %.0f  |  AMMO %d  |  DUR %d/%d" % [data.ranged_damage, ammo_cnt, dur, data.max_durability]
	elif data.max_durability > 0:
		weapon_meta_lbl.text = "DMG %.0f  |  DUR %d/%d" % [data.melee_damage, dur, data.max_durability]
	else:
		weapon_meta_lbl.text = "DMG %.0f" % data.melee_damage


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
	bag_label.text = "Pack [I]: %d items (%.1f/%.0f kg)%s" % [total_items, cur_w, max_w, suffix]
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
	_toast_timer = 4.0
