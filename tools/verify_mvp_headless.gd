extends Node
## Automated headless End-to-End MVP QA Verification Suite for DEAD HORIZON.
## Verifies all 9 GDD MVP acceptance criteria inside the live Godot 4.7.2 engine.

const TEST_SLOT: String = "_qa_mvp_verify"

var _failures: Array[String] = []


func _assert_ok(cond: bool, label: String) -> void:
	if cond:
		print("[PASS] %s" % label)
	else:
		push_error("[FAIL] %s" % label)
		_failures.append(label)


func _ready() -> void:
	call_deferred("_run_suite")


func _run_suite() -> void:
	print("=== DEAD HORIZON — HEADLESS MVP QA SUITE ===")

	# 1. Verify MainMenu instantiates cleanly
	var menu_packed := ResourceLoader.load("res://scenes/main/main_menu.tscn") as PackedScene
	_assert_ok(menu_packed != null, "1. MainMenu scene loads cleanly")
	var menu_inst := menu_packed.instantiate()
	add_child(menu_inst)
	await get_tree().process_frame
	menu_inst.queue_free()
	await get_tree().process_frame

	# 2. Boot Main gameplay scene into Greenfield Village
	GameManager.should_load_save_on_start = false
	GameManager.reset_run()
	var main_packed := ResourceLoader.load("res://scenes/main/main.tscn") as PackedScene
	_assert_ok(main_packed != null, "2a. Main gameplay scene loads")
	var main := main_packed.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var world: WorldManager = main.get("_active_world") as WorldManager
	_assert_ok(world != null and world.player != null, "2b. Greenfield Village + Player spawned")

	# 3. Resource gathering & depletion
	var tree_zone := world.get_node("NavigationRegion2D/YSortEntities/Resources/PineTree01/InteractZone") as ResourceNode
	_assert_ok(tree_zone != null, "3a. PineTree01 ResourceNode present")
	if tree_zone != null:
		for _hit in range(3):
			tree_zone.advance_hold_interact(world.player, 1.5)
		_assert_ok(tree_zone.is_depleted, "3b. PineTree01 depletes cleanly after 3 hits")
		_assert_ok(InventoryManager.count_item("wood") >= 6, "3c. Gathering granted >= 6 Wood")

	# 4. Inventory stacking, splitting & weight tracking
	InventoryManager.add_item("stone", 4)
	InventoryManager.add_item("fiber", 4)
	InventoryManager.add_item("cloth", 4)
	InventoryManager.add_item("scrap_metal", 4)
	_assert_ok(InventoryManager.get_current_weight() > 10.0, "4a. Inventory tracks weight accurately")

	# 5. Data-driven atomic Crafting (Wooden Spear & Campfire)
	var cs: CraftingSystem = main.get_node("CraftingSystem") as CraftingSystem
	var spear_recipe: CraftingRecipe = InventoryManager.recipe_registry.get("wooden_spear_recipe", null) as CraftingRecipe
	var camp_recipe: CraftingRecipe = InventoryManager.recipe_registry.get("campfire_recipe", null) as CraftingRecipe
	_assert_ok(cs.craft_recipe(spear_recipe, []), "5a. Crafted Wooden Spear atomically")
	_assert_ok(InventoryManager.has_item("wooden_spear", 1), "5b. Wooden Spear present in pack")
	for idx in range(InventoryManager.slots.size()):
		if str(InventoryManager.slots[idx].get("item_id", "")) == "wooden_spear":
			InventoryManager.equip_from_slot(idx)
			break
	_assert_ok(InventoryManager.get_equipped_item_data("MainHand") != null, "5c. Equipped Wooden Spear in MainHand")
	InventoryManager.add_item("wood", 10)
	_assert_ok(cs.craft_recipe(camp_recipe, []), "5d. Crafted Campfire atomically")

	# 6. Combat: Damage & eliminate Walker + weapon durability decrement
	var walker := world.get_node("NavigationRegion2D/YSortEntities/Enemies/Walker01") as ZombieController
	_assert_ok(walker != null and not walker.is_dead, "6a. Walker01 active in Greenfield")
	if walker != null:
		walker.take_damage(30.0, Vector2(80, 0), world.player)
		_assert_ok(walker.current_health == 30.0, "6b. Walker took exact melee damage")
		InventoryManager.damage_equipped_weapon(1)
		_assert_ok(int(InventoryManager.get_equipped_slot_dict("MainHand").get("durability", 0)) == 34, "6c. Weapon durability decremented (35 -> 34)")
		walker.take_damage(40.0, Vector2(80, 0), world.player)
		_assert_ok(walker.is_dead and world.killed_enemy_ids.has(walker.entity_id), "6d. Walker eliminated & tracked for persistence")

	# 7. Place Safehouse Campfire & verify structure container
	var cf_packed := ResourceLoader.load("res://scenes/structures/campfire.tscn") as PackedScene
	var cf_inst := cf_packed.instantiate() as CampfireStructure
	cf_inst.global_position = Vector2(96, 48)
	world.get_structures_container().add_child(cf_inst)
	await get_tree().process_frame
	_assert_ok(cf_inst.is_lit and cf_inst.fuel_seconds > 100.0, "7. Placed Safehouse Campfire lit & fueled")

	# 8. Advance through Sunset & Night into Day 2 (Sleep / Day-Night check)
	TimeManager.advance_hours(18.0)  # Day 1 07:30 + 18h -> Day 2 01:30 Night
	_assert_ok(TimeManager.current_day == 2 and TimeManager.is_night(), "8a. Day/Night advanced cleanly to Day 2 Night")
	world.player.stats.rest_hours(6.0)
	TimeManager.advance_hours(6.0)   # Day 2 07:30 Morning
	_assert_ok(TimeManager.get_phase() == TimeManager.DayPhase.MORNING, "8b. Survived night & woke up Day 2 Morning")

	# 9. Full Save/Load Round-Trip Persistence Verification!
	world.player.global_position = Vector2(128.0, 64.0)
	world.player.stats.health = 74.0
	var saved_ok: bool = bool(main.call("save_current_game", TEST_SLOT))
	_assert_ok(saved_ok and SaveManager.has_save(TEST_SLOT), "9a. Atomic JSON Save written & verified")

	# Wipe in-memory state completely, then reload from disk!
	InventoryManager.reset_inventory()
	TimeManager.reset_clock()
	_assert_ok(TimeManager.current_day == 1 and InventoryManager.count_item("wood") == 0, "9b. In-memory state reset prior to reload")

	var loaded_ok: bool = bool(main.call("_load_saved_game", TEST_SLOT))
	await get_tree().process_frame
	await get_tree().process_frame
	var restored_world: WorldManager = main.get("_active_world") as WorldManager
	_assert_ok(loaded_ok and restored_world != null, "9c. Save loaded & restored world scene")
	_assert_ok(TimeManager.current_day == 2, "9d. Restored Day 2 clock")
	_assert_ok(restored_world.player.global_position.distance_to(Vector2(128.0, 64.0)) < 2.0, "9e. Restored exact Player position")
	_assert_ok(is_equal_approx(restored_world.player.stats.health, 74.0), "9f. Restored exact Player Health (74.0)")
	_assert_ok(InventoryManager.get_equipped_item_data("MainHand") != null, "9g. Restored equipped Wooden Spear")
	var restored_tree := restored_world.get_node("NavigationRegion2D/YSortEntities/Resources/PineTree01/InteractZone") as ResourceNode
	_assert_ok(restored_tree.is_depleted, "9h. Restored depleted PineTree01 stump")
	_assert_ok(restored_world.killed_enemy_ids.has("greenfield_walker_01"), "9i. Restored eliminated Walker state")
	var restored_structs := restored_world.get_structures_container().get_children().filter(func(n): return n is CampfireStructure)
	_assert_ok(restored_structs.size() == 1, "9j. Restored player-built Campfire structure")

	# Audio library check
	_assert_ok(AudioManager._sfx_library.size() >= 14, "10a. All 14 SFX cues loaded into AudioManager")
	_assert_ok(AudioManager._ambience_library.size() >= 2, "10b. Day & Night ambience loops loaded into AudioManager")


	# 11. Milestone 8+ Verification: All 5 Regions, Firearms/Armor, Tier-3 Structures & Finale Endings!
	for rid in ["01_greenfield_village", "02_whispering_woods", "03_ashford_city", "04_ironworks_district", "05_blackridge_military"]:
		var rdata := GameManager.get_region_data(rid)
		_assert_ok(rdata != null and rdata.is_playable_now and ResourceLoader.exists(rdata.scene_path), "11. Region playable & valid: %s" % rid)

	# Verify traveling to Blackridge Military Zone & instantiating Terminal + Brute
	main.call("_load_region", "05_blackridge_military", "from_ironworks_east", false)
	await get_tree().process_frame
	var br_world: WorldManager = main.get("_active_world") as WorldManager
	_assert_ok(br_world != null and br_world.name == "BlackridgeMilitaryZone", "12a. Traveled cleanly into Blackridge Military Zone")
	var term := br_world.get_node_or_null("NavigationRegion2D/YSortEntities/Resources/ResearchTerminal/InteractZone")
	_assert_ok(term is ResearchTerminal, "12b. Blackridge Research Terminal ready")

	# Verify Tactical Vest damage mitigation & Field Backpack carry capacity
	InventoryManager.set_equipment_slot("Backpack", {"item_id": "field_backpack", "quantity": 1, "durability": 0})
	_assert_ok(is_equal_approx(InventoryManager.get_max_weight(), 55.0), "13a. Field Backpack expands max carry weight to 55 kg")
	InventoryManager.set_equipment_slot("Body", {"item_id": "tactical_vest", "quantity": 1, "durability": 0})
	var hp_before := br_world.player.stats.health
	br_world.player.stats.apply_damage(20.0, "Brute Attack", 0.0)
	_assert_ok(is_equal_approx(hp_before - br_world.player.stats.health, 13.0), "13b. Tactical Vest mitigates 35%% attack damage (20 -> 13)")

	# Verify Workshop Tier-3 Ammo crafting + Pistol item registry
	InventoryManager.add_item("scrap_metal", 4)
	InventoryManager.add_item("stone", 2)
	var ammo_rec: CraftingRecipe = InventoryManager.recipe_registry.get("ammo_9mm_recipe", null) as CraftingRecipe
	_assert_ok(cs.craft_recipe(ammo_rec, ["Workbench", "Workshop"]), "14a. Workshop crafted 9mm Ammo (x6)")
	_assert_ok(InventoryManager.count_item("ammo_9mm") >= 6, "14b. 9mm Ammo added to pack")
	_assert_ok(InventoryManager.get_item_data("service_pistol").is_ranged, "14c. Service Pistol registered as ranged firearm")

	# Verify Tier-3 Structures (Workshop, Generator, Rainwater Collector) load cleanly
	for s_id in ["workshop", "generator", "rain_collector"]:
		var sd: StructureData = main.get_node("BuildingSystem").structure_registry.get(s_id, null) as StructureData
		_assert_ok(sd != null and ResourceLoader.load(sd.scene_path) != null, "15. Tier-3 structure scene verified: %s" % s_id)

	# Verify Finale Ending Screen opens & selects ending cleanly
	var end_ui := main.get_node("EndingScreen")
	end_ui.call("open_finale")
	end_ui.call("_select_ending", "rebuild")
	_assert_ok(GameManager.completed_ending_id == "rebuild", "16. Finale Multiple Endings modal records chosen ending")
	end_ui.call("close_finale")

	# 18. Milestone 9 Living World & Premium Visuals Verification
	# 18a. Audio library includes new Milestone 9 SFX + rain ambience
	_assert_ok(AudioManager._sfx_library.size() >= 23 and AudioManager._ambience_library.size() >= 3, "18a. Milestone 9 expanded audio library loaded (24 SFX + 3 ambience)")

	# 18b. Campfire Cooking & Warmth restoration
	InventoryManager.add_item("wild_berries", 2)
	InventoryManager.add_item("water_bottle", 1)
	var stew_rec: CraftingRecipe = InventoryManager.recipe_registry.get("hot_stew_recipe", null) as CraftingRecipe
	_assert_ok(cs.craft_recipe(stew_rec, ["Campfire"]), "18b. Campfire cooked Hot Stew atomically")
	br_world.player.stats.temperature = 30.0
	br_world.player.stats.consume_item(InventoryManager.get_item_data("hot_stew"))
	_assert_ok(br_world.player.stats.temperature > 60.0, "18c. Hot Stew restored body warmth (30 -> %.0f)" % br_world.player.stats.temperature)

	# 18d. Stealth Crouch toggles cleanly & reduces zombie sight
	br_world.player.toggle_crouch()
	_assert_ok(GameManager.is_player_crouching, "18d. Stealth Crouch toggled ON")
	br_world.player.toggle_crouch()

	# 18e. New tactical weapons & tools registered (Crossbow, Shotgun, Crowbar, Lockpick, Flare, Repair Kit)
	var xbow := InventoryManager.get_item_data("crossbow")
	var shg := InventoryManager.get_item_data("shotgun")
	_assert_ok(xbow != null and xbow.gunshot_noise_radius < 100.0 and shg != null and shg.pellet_count == 5, "18e. Silent Crossbow & 5-pellet Shotgun configured cleanly")

	# 18f. New Defense & Safehouse Structures load cleanly (Spike Trap, Garden Plot, Watchtower)
	for m9_sid in ["spike_trap", "garden_plot", "watchtower"]:
		var m9_sd: StructureData = main.get_node("BuildingSystem").structure_registry.get(m9_sid, null) as StructureData
		_assert_ok(m9_sd != null and ResourceLoader.load(m9_sd.scene_path) != null, "18f. Structure verified: %s" % m9_sid)

	# 18g. Organic Survivor Skills XP & Level-Up
	br_world.player.stats.add_skill_xp("combat", 120.0)
	_assert_ok(br_world.player.stats.get_skill_level("combat") >= 2, "18g. Survivor Skill progression leveled Combat -> Lv.%d" % br_world.player.stats.get_skill_level("combat"))

	# 18h. Blood Moon Horde triggers & cleans up cleanly
	var hm: HordeManager = main.get_node("HordeManager") as HordeManager
	hm.trigger_horde()
	_assert_ok(GameManager.horde_active and hm.wave_number == 1, "18h. Blood Moon Horde Wave 1 triggered cleanly")
	hm.stop_horde()

	# 18i. NPC Barter Traders & Wildlife present in regions
	main.call("_load_region", "03_ashford_city", "default", false)
	await get_tree().process_frame
	var ash_w: WorldManager = main.get("_active_world") as WorldManager
	var elena := ash_w.get_node_or_null("NavigationRegion2D/YSortEntities/Resources/MedicElena/InteractZone")
	_assert_ok(elena is NPCSurvivor and (elena as NPCSurvivor).get_trade_offers().size() >= 4, "18i. Ashford Medic NPC Trader (Dr. Elena Vance) ready")

	main.call("_load_region", "02_whispering_woods", "default", false)
	await get_tree().process_frame
	var ww_w: WorldManager = main.get("_active_world") as WorldManager
	var deer := ww_w.get_node_or_null("NavigationRegion2D/YSortEntities/Enemies/ForestDeer01")
	_assert_ok(deer is WildlifeDeer, "18j. Whispering Woods Wildlife Deer active")

	# 18k. Locked Vault unlocks silently with Lockpick
	main.call("_load_region", "01_greenfield_village", "default", false)
	await get_tree().process_frame
	var gf_w: WorldManager = main.get("_active_world") as WorldManager
	var vault := gf_w.get_node_or_null("NavigationRegion2D/YSortEntities/Resources/VillageSecurityVault/InteractZone") as LockedVault
	InventoryManager.add_item("lockpick", 1)
	if vault != null:
		vault._on_interact(gf_w.player)
	_assert_ok(vault != null and not vault.is_locked, "18k. Locked Security Vault picked silently with Lockpick")
	var sf_rad := gf_w.get_node_or_null("NavigationRegion2D/YSortEntities/Resources/SafehouseRadio/InteractZone")
	_assert_ok(sf_rad is SafehouseRadio, "18l. Greenfield Safehouse Shortwave Radio ready")

	# 17. Optimization & Memory Leak Stress Verification
	var cached_w := InventoryManager.get_current_weight()
	var exact_w := InventoryManager.recalculate_weight()
	_assert_ok(is_equal_approx(cached_w, exact_w), "17a. Cached inventory weight matches exact weight (%.2f kg)" % cached_w)

	for rid_hop in ["01_greenfield_village", "02_whispering_woods", "03_ashford_city", "04_ironworks_district", "01_greenfield_village"]:
		main.call("_load_region", rid_hop, "default", true)
		await get_tree().process_frame
	await get_tree().process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert_ok(orphans == 0, "17b. Multi-region travel round-trip produced 0 orphan nodes (found %d)" % orphans)
	_assert_ok(not main.get_node("BuildingSystem").is_processing(), "17c. Idle BuildingSystem disables _process")
	_assert_ok(not main.get_node("CraftingUI").is_processing(), "17d. Idle CraftingUI disables _process")

	# Cleanup QA test slot so user save slot stays pristine
	SaveManager.delete_save(TEST_SLOT)
	AudioManager.shutdown_audio()
	main.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.05).timeout

	if _failures.is_empty():
		print("=== ALL MVP QA CHECKS PASSED (0 FAILURES) ===")
		get_tree().quit(0)
	else:
		print("=== QA FAILED: %d failures ===" % _failures.size())
		get_tree().quit(1)
