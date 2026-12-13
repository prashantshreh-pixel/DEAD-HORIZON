class_name RainCollectorStructure
extends PlaceableStructure
## Sustainable safehouse water collector filling passively (3x faster in Rain/Storm).

const FILL_RATE_CLEAR: float = 1.25  # ~80s to fill 1 clean water bottle
const FILL_RATE_WET: float = 3.75    # ~27s during Rain or Storm

var water_percent: float = 35.0
var _last_prompt_pct: int = -1

@onready var interact_zone: Interactable = $InteractZone


func _ready() -> void:
	structure_id = "rain_collector"
	super._ready()
	if interact_zone != null:
		interact_zone.interacted.connect(_on_interacted)
	set_process(water_percent < 100.0)
	_update_prompt()


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return
	if water_percent < 100.0:
		var wet := GameManager.current_weather == "Rain" or GameManager.current_weather == "Storm"
		var rate := FILL_RATE_WET if wet else FILL_RATE_CLEAR
		water_percent = minf(100.0, water_percent + rate * delta)
	_update_prompt()
	if water_percent >= 100.0:
		set_process(false)


func _on_interacted(_actor: Node) -> void:
	if water_percent < 100.0:
		GameManager.notify("Rainwater Collector is %d%% full." % int(water_percent), "info")
		return
	var leftover := InventoryManager.add_item("water_bottle", 1)
	if leftover > 0:
		GameManager.notify("Pack is full — make space to collect water.", "warning")
		return
	water_percent = 0.0
	set_process(true)
	AudioManager.play_named_sfx("pickup_item", -4.0)
	GameManager.notify("Collected purified Water Bottle from Rainwater Collector!", "loot")
	_last_prompt_pct = -1
	_update_prompt()


func _update_prompt() -> void:
	if interact_zone == null:
		return
	var pct := 100 if water_percent >= 100.0 else int(water_percent)
	if pct == _last_prompt_pct:
		return
	_last_prompt_pct = pct
	if pct >= 100:
		interact_zone.prompt_action = "Collect Clean Water Bottle"
	else:
		interact_zone.prompt_action = "Rain Collector (%d%% full)" % pct
	interact_zone.display_name = ""


func serialize() -> Dictionary:
	var d := super.serialize()
	d["water_percent"] = snappedf(water_percent, 0.1)
	return d


func deserialize(data: Dictionary) -> void:
	super.deserialize(data)
	water_percent = clampf(float(data.get("water_percent", 0.0)), 0.0, 100.0)
	set_process(water_percent < 100.0)
	_last_prompt_pct = -1
	_update_prompt()
