class_name PlayerLight
extends Node2D
## Manages the survivor's toggleable directional Flashlight [F / RMB] and subtle
## close-range night silhouette halo. Turning the beam on expands visibility
## while alerting distant infected to your position.

@onready var cone_light: PointLight2D = $FlashlightCone
@onready var halo_light: PointLight2D = $PersonalHalo

var is_flashlight_on: bool = false


func _ready() -> void:
	is_flashlight_on = GameManager.is_player_flashlight_on
	_apply_light_state()


func _process(delta: float) -> void:
	if not GameManager.is_gameplay_active():
		return

	# Aim directional flashlight beam smoothly toward mouse cursor
	if cone_light != null and is_flashlight_on:
		var to_mouse := get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 16.0:
			var target_angle := to_mouse.angle()
			cone_light.rotation = lerp_angle(cone_light.rotation, target_angle, clampf(delta * 16.0, 0.0, 1.0))

	# Personal close-range visibility halo subtly engages at Sunset & Night
	if halo_light != null:
		var dark := TimeManager.is_night() or TimeManager.get_phase() == TimeManager.DayPhase.SUNSET
		var target_energy := (0.45 if is_flashlight_on else 0.28) if dark else 0.0
		if not is_equal_approx(halo_light.energy, target_energy):
			halo_light.energy = lerpf(halo_light.energy, target_energy, clampf(delta * 4.0, 0.0, 1.0))
			if absf(halo_light.energy - target_energy) < 0.005:
				halo_light.energy = target_energy
			halo_light.enabled = halo_light.energy > 0.02


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_gameplay_active() or GameManager.is_placing_structure:
		return
	if event.is_action_pressed("toggle_flashlight") or event.is_action_pressed("alt_action"):
		toggle_flashlight()
		get_viewport().set_input_as_handled()


func toggle_flashlight() -> void:
	is_flashlight_on = not is_flashlight_on
	GameManager.set_flashlight_state(is_flashlight_on)
	_apply_light_state()
	AudioManager.play_named_sfx("flashlight_click", -5.0, 0.04)
	if is_flashlight_on:
		GameManager.notify("Flashlight ON — visibility improved (infected spot you farther!).", "info")
	else:
		GameManager.notify("Flashlight OFF — lower visibility, better stealth.", "info")


func _apply_light_state() -> void:
	if cone_light != null:
		cone_light.enabled = is_flashlight_on
