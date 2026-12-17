extends CanvasLayer
## Overgrown-Twilight NPC Barter Trading Modal for sheltered survivors.

@onready var npc_portrait: TextureRect = %TradePortrait
@onready var npc_title: Label = %TradeNPCTitle
@onready var npc_quote: Label = %TradeNPCQuote
@onready var offers_list: VBoxContainer = %TradeOffersList
@onready var btn_close: Button = %BtnTradeClose

var _active_npc: NPCSurvivor = null


func _ready() -> void:
	visible = false
	btn_close.pressed.connect(close_trade)
	InventoryManager.inventory_changed.connect(refresh)


func _exit_tree() -> void:
	if InventoryManager != null and InventoryManager.inventory_changed.is_connected(refresh):
		InventoryManager.inventory_changed.disconnect(refresh)
	_active_npc = null


func open_trade(npc: NPCSurvivor) -> void:
	if npc == null:
		return
	_active_npc = npc
	npc_title.text = "%s  —  %s" % [npc.npc_name.to_upper(), npc.npc_role]
	npc_quote.text = '"%s"' % npc.greeting_text
	if npc.sprite != null and npc.sprite.texture != null:
		npc_portrait.texture = npc.sprite.texture
	visible = true
	GameManager.set_state(GameManager.GameState.UI_MODAL)
	refresh()


func close_trade() -> void:
	if not visible:
		return
	visible = false
	_active_npc = null
	GameManager.set_state(GameManager.GameState.PLAYING)


func refresh() -> void:
	if not visible or not is_inside_tree() or not is_instance_valid(_active_npc):
		return
	for c in offers_list.get_children():
		c.queue_free()

	for offer in _active_npc.get_trade_offers():
		var give_id := str(offer["give_id"])
		var give_qty := int(offer["give_qty"])
		var get_id := str(offer["get_id"])
		var get_qty := int(offer["get_qty"])
		var give_item := InventoryManager.get_item_data(give_id)
		var get_item := InventoryManager.get_item_data(get_id)
		if give_item == null or get_item == null:
			continue

		var owned := InventoryManager.count_item(give_id)
		var can_afford := owned >= give_qty

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var ico_get := TextureRect.new()
		ico_get.texture = get_item.icon
		ico_get.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico_get.custom_minimum_size = Vector2(30, 30)
		ico_get.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "Receive: %s x%d   |   Cost: %s x%d (Have %d)" % [
			get_item.display_name, get_qty, give_item.display_name, give_qty, owned
		]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color("#E2DDD3") if can_afford else Color(0.72, 0.72, 0.72, 0.65))

		var btn := Button.new()
		btn.text = "Barter"
		btn.custom_minimum_size = Vector2(84, 30)
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = not can_afford
		btn.pressed.connect(_execute_trade.bind(give_id, give_qty, get_id, get_qty))

		row.add_child(ico_get)
		row.add_child(lbl)
		row.add_child(btn)
		offers_list.add_child(row)


func _execute_trade(give_id: String, give_qty: int, get_id: String, get_qty: int) -> void:
	if not InventoryManager.remove_item(give_id, give_qty):
		return
	var get_item := InventoryManager.get_item_data(get_id)
	var dur := get_item.max_durability if get_item != null else -1
	var leftover := InventoryManager.add_item(get_id, get_qty, dur)
	if leftover > 0 and GameManager.active_player != null:
		get_tree().call_group("world_manager", "spawn_item_pickup", get_id, leftover, dur, GameManager.active_player.global_position)
	AudioManager.play_named_sfx("trade_coin", -3.0, 0.05)
	if get_item != null:
		GameManager.notify("Traded for %s x%d!" % [get_item.display_name, get_qty], "loot")
	refresh()
