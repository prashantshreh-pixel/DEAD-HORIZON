@tool
class_name IronworksManager
extends WorldManager
## Region 04 — Ironworks District: weathered industrial concrete, fuel & electronics salvage,
## and heavy Brute infected guarding the eastern road to Blackridge.


func _paint_greenfield_village() -> void:
	if ground_layer == null or road_layer == null:
		return
	ground_layer.clear()
	road_layer.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 404505

	for y in range(-MAP_HALF_ROWS, MAP_HALF_ROWS + 1):
		for x in range(-MAP_HALF_COLS, MAP_HALF_COLS + 1):
			var cell := Vector2i(x, y)
			var r := rng.randf()
			var g_tile := TILE_CONCRETE if r < 0.68 else (TILE_DIRT if r < 0.9 else TILE_PUDDLE)
			ground_layer.set_cell(cell, 0, g_tile)

			if (y >= 2 and y <= 7) or (y >= -9 and y <= -4 and x >= -2):
				road_layer.set_cell(cell, 0, TILE_ASPHALT)
