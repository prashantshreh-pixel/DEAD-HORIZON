extends Node
## Main scene orchestrating the playable Greenfield Village world and UI layer.

@onready var world: WorldManager = $GreenfieldVillage
@onready var hud: CanvasLayer = $PrototypeHUD


func _ready() -> void:
	GameManager.set_state(GameManager.GameState.PLAYING)
	TimeManager.time_scale = 1.0
	TimeManager.is_running = true

	if world != null and hud != null and hud.has_method("bind_player_interaction"):
		hud.call("bind_player_interaction", world.get_player_interaction())

	GameManager.notify("Welcome to Greenfield Village. Explore the house and watch the road.", "info")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_F3 and world != null:
			var enabled := world.toggle_debug()
			if hud != null and hud.has_method("set_debug_status"):
				hud.call("set_debug_status", enabled)
			get_viewport().set_input_as_handled()
