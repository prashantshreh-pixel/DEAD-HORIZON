@tool
class_name BlackridgeManager
extends WorldManager
## Region 05 — Blackridge Military Zone: restricted evacuation tarmac, military armory caches
## (Service Pistol, 9mm Ammo, Tactical Vest, Field Backpack), elite infected, and the Finale Terminal.


func _paint_greenfield_village() -> void:
	if ground_layer == null or road_layer == null:
		return
	ground_layer.clear()
	road_layer.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 505606

	for y in range(-MAP_HALF_ROWS, MAP_HALF_ROWS + 1):
		for x in range(-MAP_HALF_COLS, MAP_HALF_COLS + 1):
			var cell := Vector2i(x, y)
			var r := rng.randf()
			var g_tile := TILE_CONCRETE if (absi(x) <= 7 and absi(y) <= 14) else (TILE_FOREST_MOSS if r < 0.7 else TILE_OVERGROWN)
			ground_layer.set_cell(cell, 0, g_tile)

			if y >= 4 and y <= 9:
				road_layer.set_cell(cell, 0, TILE_ASPHALT)
