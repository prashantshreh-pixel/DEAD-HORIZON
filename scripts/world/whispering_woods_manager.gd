@tool
class_name WhisperingWoodsManager
extends WorldManager
## Region 02 — Whispering Woods: dense overgrown forest floor, winding dirt trail,
## hunter camp supplies, wild berries/antibiotics, and faster infected threats.


func _paint_greenfield_village() -> void:
	if ground_layer == null or road_layer == null:
		return
	ground_layer.clear()
	road_layer.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 909102

	for y in range(-MAP_HALF_ROWS, MAP_HALF_ROWS + 1):
		for x in range(-MAP_HALF_COLS, MAP_HALF_COLS + 1):
			var cell := Vector2i(x, y)
			var r := rng.randf()

			# Dense pine-forest moss & overgrown undergrowth
			var ground_tile := TILE_FOREST_MOSS
			if r < 0.28:
				ground_tile = TILE_OVERGROWN
			elif r > 0.94:
				ground_tile = TILE_PUDDLE

			# Winding woodland trail entering from west (Greenfield Village) to Hunter's Clearing
			if y >= -2 and y <= 2 and x <= 3:
				ground_tile = TILE_DIRT
			elif absi(x - 2) <= 1 and y >= -8 and y <= 8:
				ground_tile = TILE_DIRT

			ground_layer.set_cell(cell, 0, ground_tile)
