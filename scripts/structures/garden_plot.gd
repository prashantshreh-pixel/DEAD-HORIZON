class_name GardenPlotStructure
extends PlaceableStructure
## Sustainable safehouse planter passively growing Wild Berries (2.5x faster during Rain/Storm).

const GROW_RATE_CLEAR: float = 1.4  # ~71s per harvest
const GROW_RATE_WET: float = 3.5    # ~28s in Rain/Storm

@export var empty_texture: Texture2D
@export var grown_texture: Texture2D

var growth_percent: float = 40.0
var _last_prompt_pct: int = -1

@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "garden_plot"
	max_health = 70.0
	super._ready()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
	_sync_visuals()


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return
	if growth_percent < 100.0:
		var wet := GameManager.current_weather == "Rain" or GameManager.current_weather == "Storm"
		growth_percent = minf(100.0, growth_percent + (GROW_RATE_WET if wet else GROW_RATE_CLEAR) * delta)
		if growth_percent >= 100.0:
			_sync_visuals()
		else:
			_update_prompt()


func _on_interacted(_actor: Node) -> void:
	if growth_percent < 100.0:
		GameManager.notify("Garden Plot is %d%% grown (grows faster in Rain)." % int(growth_percent), "info")
		return
	var leftover := InventoryManager.add_item("wild_berries", 3)
	if leftover >= 3:
		GameManager.notify("Pack is full — make space to harvest berries.", "warning")
		return
	growth_percent = 0.0
	AudioManager.play_named_sfx("pickup_item", -4.0)
	GameManager.notify("Harvested Wild Berries x%d from Garden Plot!" % (3 - leftover), "loot")
	_sync_visuals()


func _sync_visuals() -> void:
	var ready := growth_percent >= 100.0
	if sprite != null:
		sprite.texture = grown_texture if (ready and grown_texture != null) else empty_texture
	set_process(not ready)
	_last_prompt_pct = -1
	_update_prompt()


func _update_prompt() -> void:
	if interact_zone == null:
		return
	var pct := 100 if growth_percent >= 100.0 else int(growth_percent)
	if pct == _last_prompt_pct:
		return
	_last_prompt_pct = pct
	interact_zone.prompt_action = "Harvest Wild Berries (x3)" if pct >= 100 else "Garden Plot (%d%% grown)" % pct
	interact_zone.display_name = ""


func serialize() -> Dictionary:
	var d := super.serialize()
	d["growth_percent"] = snappedf(growth_percent, 0.1)
	return d


func deserialize(data: Dictionary) -> void:
	super.deserialize(data)
	growth_percent = clampf(float(data.get("growth_percent", 0.0)), 0.0, 100.0)
	_sync_visuals()
