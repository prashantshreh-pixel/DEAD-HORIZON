class_name PlayerCombat
extends Node2D
## Handles tactical mouse-aimed melee swings (with weapon stats & durability),
## visible pixel slash arcs, and stamina-cost dodge rolls with brief i-frames.

signal melee_swung(weapon_name: String)
signal dodge_started()

const UNARMED_DAMAGE: float = 9.0
const UNARMED_RANGE: float = 44.0
const UNARMED_STAMINA: float = 8.0
const DODGE_STAMINA: float = 18.0
const DODGE_DURATION: float = 0.22
const DODGE_SPEED: float = 285.0
const DODGE_COOLDOWN: float = 0.65

@onready var player: PlayerController = get_parent() as PlayerController

var is_dodging: bool = false
var is_invulnerable: bool = false
var dodge_velocity: Vector2 = Vector2.ZERO

var _attack_cooldown: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _slash_arc: Polygon2D = null
var _slash_tween: Tween = null


func _ready() -> void:
	_build_slash_visual()
	set_process(false)


func _process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)

	if is_dodging:
		_dodge_timer -= delta
		if _dodge_timer <= 0.0:
			_end_dodge()

	if not is_dodging and _attack_cooldown <= 0.0 and _dodge_cooldown <= 0.0:
		set_process(false)


func _exit_tree() -> void:
	if _slash_tween != null and _slash_tween.is_valid():
		_slash_tween.kill()


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.is_gameplay_active() or player == null:
		return
	if player.stats != null and player.stats.is_dead:
		return

	if event.is_action_pressed("attack"):
		_try_melee_attack()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("dodge"):
		_try_dodge()
		get_viewport().set_input_as_handled()


func _try_dodge() -> void:
	if is_dodging or _dodge_cooldown > 0.0:
		return
	if player.stats != null:
		if player.stats.stamina < DODGE_STAMINA:
			GameManager.notify("Not enough stamina to dodge!", "warning")
			return
		player.stats.drain_stamina(DODGE_STAMINA)

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector2(input_vec.x, input_vec.y * player.iso_y_scale).normalized() if input_vec.length() > 0.05 else player.facing_direction.normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.DOWN

	is_dodging = true
	is_invulnerable = true
	_dodge_timer = DODGE_DURATION
	_dodge_cooldown = DODGE_COOLDOWN
	set_process(true)
	dodge_velocity = dir * DODGE_SPEED
	if player.sprite != null:
		player.sprite.modulate = Color(0.82, 0.92, 1.0, 0.62)
	dodge_started.emit()


func _end_dodge() -> void:
	is_dodging = false
	is_invulnerable = false
	dodge_velocity = Vector2.ZERO
	if player != null and player.sprite != null:
		player.sprite.modulate = Color.WHITE


func _try_melee_attack() -> void:
	if GameManager.is_placing_structure or is_dodging or _attack_cooldown > 0.0:
		return

	var weapon := InventoryManager.get_equipped_item_data("MainHand")
	if weapon != null and weapon.is_ranged:
		_try_ranged_attack(weapon)
		return
	var dmg := weapon.melee_damage if (weapon != null and weapon.melee_damage > 0.0) else UNARMED_DAMAGE
	var combat_lvl := player.stats.get_skill_level("combat") if player.stats != null else 1
	dmg *= (1.0 + float(combat_lvl - 1) * 0.08)
	var reach := weapon.attack_range if (weapon != null and weapon.attack_range > 0.0) else UNARMED_RANGE
	var stam_cost := weapon.attack_stamina_cost if (weapon != null and weapon.attack_stamina_cost > 0.0) else UNARMED_STAMINA
	var weapon_name := weapon.display_name if weapon != null else "Unarmed Shove"
	var cooldown := 0.50 if (weapon != null and weapon.item_id == "improvised_axe") else 0.40

	if player.stats != null:
		if not player.stats.can_gather() or player.stats.stamina < stam_cost * 0.5:
			GameManager.notify("Too exhausted to swing!", "warning")
			return
		player.stats.drain_stamina(stam_cost)

	_attack_cooldown = cooldown
	set_process(true)
	var aim_vec := (get_global_mouse_position() - player.global_position)
	var aim_dir := aim_vec.normalized() if aim_vec.length_squared() > 4.0 else player.facing_direction.normalized()
	if aim_dir.length_squared() < 0.01:
		aim_dir = Vector2.RIGHT

	player.facing_direction = aim_dir
	if player.sprite != null and absf(aim_dir.x) > 0.1:
		player.sprite.flip_h = aim_dir.x < 0.0

	_play_slash_arc(aim_dir, reach, weapon != null)
	AudioManager.play_named_sfx("melee_swing", -6.0, 0.1)
	GameManager.emit_noise(player.global_position, 185.0, "melee_combat")
	melee_swung.emit(weapon_name)

	var hit_any := false
	var max_reach_sq := (reach + 14.0) * (reach + 14.0)
	var kb_force := 210.0 if weapon == null else (195.0 if weapon.item_id == "improvised_axe" else 165.0)
	for node in get_tree().get_nodes_in_group("enemies"):
		if not (node is ZombieController):
			continue
		var zombie := node as ZombieController
		if zombie.is_dead:
			continue
		var to_enemy := zombie.global_position - player.global_position
		var dist_sq := to_enemy.length_squared()
		if dist_sq > max_reach_sq:
			continue
		var dir_to := to_enemy.normalized() if dist_sq > 0.01 else aim_dir
		if dist_sq > 400.0 and dir_to.dot(aim_dir) < 0.12:
			continue
		var final_dmg := dmg
		var is_ambush := GameManager.is_player_crouching and zombie.ai != null and (zombie.ai.current_state == ZombieAI.State.IDLE or zombie.ai.current_state == ZombieAI.State.SUSPICIOUS)
		if is_ambush:
			final_dmg *= 2.2
			CombatSystem.spawn_floating_text(zombie, zombie.global_position + Vector2(0, -18), "AMBUSH!", Color("#EBB258"))
		zombie.take_damage(final_dmg, dir_to * kb_force, player)
		if player.stats != null:
			player.stats.add_skill_xp("combat", 16.0 if zombie.is_dead else 8.0)
		hit_any = true

	# Also allow melee hunting of Wildlife Deer
	for w_node in get_tree().get_nodes_in_group("wildlife"):
		if not is_instance_valid(w_node) or not w_node.has_method("take_damage"):
			continue
		var to_w: Vector2 = (w_node as Node2D).global_position - player.global_position
		if to_w.length_squared() <= max_reach_sq:
			w_node.call("take_damage", dmg, player)
			hit_any = true

	if hit_any:
		AudioManager.play_named_sfx("melee_hit", -3.0, 0.1)
		player.shake_camera(4.5 if weapon != null else 2.5)
		if weapon != null and weapon.max_durability > 0:
			InventoryManager.damage_equipped_weapon(1)


func _build_slash_visual() -> void:
	_slash_arc = Polygon2D.new()
	_slash_arc.visible = false
	_slash_arc.z_index = 12
	_slash_arc.position = Vector2(0, -18)
	_slash_arc.polygon = PackedVector2Array([
		Vector2(10, -18),
		Vector2(28, -24),
		Vector2(44, -10),
		Vector2(48, 0),
		Vector2(44, 10),
		Vector2(28, 24),
		Vector2(10, 18),
		Vector2(26, 8),
		Vector2(30, 0),
		Vector2(26, -8),
	])
	_slash_arc.color = Color(0.89, 0.87, 0.83, 0.78)
	add_child(_slash_arc)


func _play_slash_arc(aim_dir: Vector2, reach: float, armed: bool) -> void:
	if _slash_arc == null:
		return
	if _slash_tween != null and _slash_tween.is_valid():
		_slash_tween.kill()
	var scale_factor := clampf(reach / 46.0, 0.85, 1.45)
	_slash_arc.rotation = aim_dir.angle()
	_slash_arc.scale = Vector2(scale_factor * 0.7, scale_factor * 0.85)
	_slash_arc.color = Color(0.88, 0.65, 0.34, 0.88) if armed else Color(0.85, 0.84, 0.80, 0.62)
	_slash_arc.modulate.a = 1.0
	_slash_arc.visible = true

	_slash_tween = create_tween()
	_slash_tween.set_parallel(true)
	_slash_tween.tween_property(_slash_arc, "scale", Vector2(scale_factor, scale_factor), 0.08).set_trans(Tween.TRANS_QUAD)
	_slash_tween.tween_property(_slash_arc, "modulate:a", 0.0, 0.16)
	_slash_tween.chain().tween_callback(func(): _slash_arc.visible = false)


func _try_ranged_attack(weapon: ItemData) -> void:
	if not weapon.ammo_item_id.is_empty() and not InventoryManager.has_item(weapon.ammo_item_id, 1):
		_attack_cooldown = 0.25
		set_process(true)
		AudioManager.play_named_sfx("flashlight_click", -2.0, 0.05)
		GameManager.notify("Out of ammo for %s!" % weapon.display_name, "warning")
		return

	if not weapon.ammo_item_id.is_empty():
		InventoryManager.remove_item(weapon.ammo_item_id, 1)

	_attack_cooldown = 0.32
	set_process(true)
	var aim_vec := get_global_mouse_position() - player.global_position
	var aim_dir := aim_vec.normalized() if aim_vec.length_squared() > 4.0 else player.facing_direction.normalized()
	if aim_dir.length_squared() < 0.01:
		aim_dir = Vector2.RIGHT

	player.facing_direction = aim_dir
	if player.sprite != null and absf(aim_dir.x) > 0.1:
		player.sprite.flip_h = aim_dir.x < 0.0

	var muzzle_pos := player.global_position + Vector2(0, -24) + aim_dir * 14.0
	var space := get_world_2d().direct_space_state
	var combat_lvl := player.stats.get_skill_level("combat") if player.stats != null else 1
	var base_dmg := weapon.ranged_damage * (1.0 + float(combat_lvl - 1) * 0.08)
	var pellets := maxi(1, weapon.pellet_count)
	var spread_rad := deg_to_rad(weapon.spread_degrees)
	var enemies := get_tree().get_nodes_in_group("enemies")
	var wildlife := get_tree().get_nodes_in_group("wildlife")

	for p_idx in range(pellets):
		var angle_off := 0.0
		if pellets > 1:
			var frac := (float(p_idx) / float(pellets - 1)) - 0.5
			angle_off = frac * spread_rad + randf_range(-0.04, 0.04)
		var ray_dir := aim_dir.rotated(angle_off)
		var end_pos := muzzle_pos + ray_dir * weapon.ranged_range

		if space != null:
			var wall_query := PhysicsRayQueryParameters2D.create(muzzle_pos, end_pos, 65)
			var wall_hit := space.intersect_ray(wall_query)
			if not wall_hit.is_empty():
				end_pos = wall_hit["position"]

		var max_dist := muzzle_pos.distance_to(end_pos)
		var best_zombie: ZombieController = null
		var best_wildlife: Node2D = null
		var best_proj: float = max_dist

		for node in enemies:
			if not (node is ZombieController):
				continue
			var z := node as ZombieController
			if z.is_dead:
				continue
			var z_center := z.global_position + Vector2(0, -24)
			var to_z := z_center - muzzle_pos
			var proj := to_z.dot(ray_dir)
			if proj < 0.0 or proj > best_proj:
				continue
			if (to_z - ray_dir * proj).length_squared() <= 520.0:
				best_proj = proj
				best_zombie = z
				best_wildlife = null

		for w_node in wildlife:
			if not is_instance_valid(w_node) or not (w_node is Node2D):
				continue
			var wn := w_node as Node2D
			var w_center := wn.global_position + Vector2(0, -18)
			var to_w := w_center - muzzle_pos
			var proj := to_w.dot(ray_dir)
			if proj < 0.0 or proj > best_proj:
				continue
			if (to_w - ray_dir * proj).length_squared() <= 520.0:
				best_proj = proj
				best_wildlife = wn
				best_zombie = null

		if best_zombie != null:
			end_pos = best_zombie.global_position + Vector2(0, -24)
			var hit_dmg := base_dmg
			if GameManager.is_player_crouching and best_zombie.ai != null and (best_zombie.ai.current_state == ZombieAI.State.IDLE or best_zombie.ai.current_state == ZombieAI.State.SUSPICIOUS):
				hit_dmg *= 1.85
				CombatSystem.spawn_floating_text(best_zombie, best_zombie.global_position + Vector2(0, -18), "SNIPE!", Color("#EBB258"))
			best_zombie.take_damage(hit_dmg, ray_dir * (260.0 if pellets > 1 else 210.0), player)
			if player.stats != null:
				player.stats.add_skill_xp("combat", 14.0 if best_zombie.is_dead else 6.0)
			if weapon.bolt_recovery_chance > 0.0 and randf() <= weapon.bolt_recovery_chance:
				get_tree().call_group("world_manager", "spawn_item_pickup", weapon.ammo_item_id, 1, -1, best_zombie.global_position)
		elif best_wildlife != null and best_wildlife.has_method("take_damage"):
			end_pos = best_wildlife.global_position + Vector2(0, -18)
			best_wildlife.call("take_damage", base_dmg, player)
			if weapon.bolt_recovery_chance > 0.0 and randf() <= weapon.bolt_recovery_chance:
				get_tree().call_group("world_manager", "spawn_item_pickup", weapon.ammo_item_id, 1, -1, best_wildlife.global_position)

		_spawn_bullet_tracer(muzzle_pos, end_pos)

	var sfx_cue := weapon.ranged_sfx if not weapon.ranged_sfx.is_empty() else "gunshot"
	AudioManager.play_named_sfx(sfx_cue, -1.0, 0.06)
	player.shake_camera(9.0 if pellets > 1 else (3.0 if weapon.gunshot_noise_radius < 120.0 else 6.5))
	var n_tag := "crossbow" if weapon.gunshot_noise_radius < 120.0 else "gunshot"
	GameManager.emit_noise(player.global_position, weapon.gunshot_noise_radius, n_tag)
	InventoryManager.damage_equipped_weapon(1)
	melee_swung.emit(weapon.display_name)


func _spawn_bullet_tracer(from_pos: Vector2, to_pos: Vector2) -> void:
	var world_nodes := get_tree().get_nodes_in_group("world_manager")
	var host: Node = world_nodes[0] if not world_nodes.is_empty() else get_tree().current_scene
	if host == null:
		return
	var line := Line2D.new()
	line.z_index = 35
	line.width = 2.4
	line.default_color = Color(1.0, 0.88, 0.55, 0.95)
	line.add_point(from_pos)
	line.add_point(to_pos)
	host.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.12)
	tw.tween_callback(line.queue_free)
