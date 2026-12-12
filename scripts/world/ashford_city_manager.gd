@tool
class_name AshfordCityManager
extends WorldManager
## Region 03 — Ashford City: cracked urban streets, concrete hospital plaza,
## high-value medical caches, and denser infected patrols.


func _paint_greenfield_village() -> void:
	if ground_layer == null or road_layer == null:
		return
	ground_layer.clear()
	road_layer.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 303404

	for y in range(-MAP_HALF_ROWS, MAP_HALF_ROWS + 1):
		for x in range(-MAP_HALF_COLS, MAP_HALF_COLS + 1):
			var cell := Vector2i(x, y)
			var r := rng.randf()
			var g_tile := TILE_CONCRETE if r < 0.72 else TILE_OVERGROWN
			if y >= -12 and y <= -2 and x >= -5 and x <= 5:
				g_tile = TILE_WOOD if r < 0.12 else TILE_CONCRETE
			ground_layer.set_cell(cell, 0, g_tile)

			# Wide east-west boulevard + north-south hospital intersection
			if (y >= 3 and y <= 8) or (x >= -2 and x <= 1):
				road_layer.set_cell(cell, 0, TILE_ASPHALT)
