class_name CombatSystem
extends RefCounted
## Lightweight world-space combat feedback utilities (floating damage numbers, status popups).


static func spawn_floating_text(anchor: Node, world_pos: Vector2, text: String, color: Color = Color("#E2DDD3")) -> void:
	if anchor == null or not anchor.is_inside_tree():
		return
	var world_nodes := anchor.get_tree().get_nodes_in_group("world_manager")
	var host: Node = world_nodes[0] if not world_nodes.is_empty() else anchor.get_tree().current_scene
	if host == null:
		return

	var holder := Node2D.new()
	holder.global_position = world_pos + Vector2(randf_range(-8.0, 8.0), -46.0)
	holder.z_index = 40

	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(-28.0, -12.0)
	lbl.size = Vector2(56.0, 24.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color("#1B1F23"))
	lbl.add_theme_constant_override("outline_size", 3)
	holder.add_child(lbl)
	host.add_child(holder)

	var tw := holder.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "position:y", holder.position.y - 26.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 0.0, 0.55).set_delay(0.12)
	tw.chain().tween_callback(holder.queue_free)
