# PROJECT: DEAD HORIZON — MVP Roadmap & Milestone Plan

> **Target:** Single-player isometric 2D zombie-apocalypse survival adventure built in **Godot 4 (GDScript)**.
> **Philosophy:** Ship a tight, playable vertical slice (**Greenfield Village**) first—where exploration is rewarding, resources matter, combat is risky, and every night feels tense—before scaling to all five world regions.

---

## Visual Milestone Flow

```mermaid
flowchart LR
    P0["Phase 0\nFoundation &\nVisual Identity"] --> M1["Milestone 1 (Sprint 1)\nGreenfield Isometric\nPrototype"]
    M1 --> M2["Milestone 2\nGathering, Loot &\nInventory"]
    M2 --> M3["Milestone 3\nSurvival Stats &\nCore HUD"]
    M3 --> M4["Milestone 4\nCrafting, Melee &\nZombie AI FSM"]
    M4 --> M5["Milestone 5\nSafehouse &\nBase Building"]
    M5 --> M6["Milestone 6\nDay/Night Cycle &\n2D Lighting"]
    M6 --> M7["Milestone 7\nSave/Load, Audio &\nMVP Playtest"]
    M7 --> M8["Milestone 8+\nPost-MVP Expansion\n(5 Regions & Story)"]
```

---

## MVP Scope Guardrails

| Included in MVP (Milestones 0–7) | Deferred to Post-MVP (Milestone 8+) |
| :--- | :--- |
| 1 explorable village (**Greenfield Village**) | Whispering Woods, Ashford City, Ironworks, Blackridge |
| 8-dir isometric player movement, sprint, dodge, camera | Vehicles & fast travel |
| Enterable abandoned house (roof-fade interior) | Multi-story interiors & complex door locks |
| Gathering: Trees (`Wood`/`Fiber`), Rocks (`Stone`), Loot Crates | Farming, fishing, hunting wildlife |
| Slot + weight inventory, stacking, splitting, dropping, 6-slot hotbar | Complex grid rotation / Tetris physics |
| Survival stats: **Health, Hunger, Thirst, Stamina** *(Fatigue/Infection hooks ready)* | Active Fatigue/Infection balance & cold warmth mechanics |
| Crafting (Basic tier): Bandage, Wooden Spear, Campfire, Improvised Axe, Storage Crate | Workbench/Workshop advanced tiers, firearms & ammo |
| 1 Zombie type (**Walker**) with 6-state FSM + `NavigationAgent2D` | Runner, Brute, Crawler & dynamic hordes |
| Melee combat with durability, knockback, hit feedback | Firearms, stealth takedowns, skill trees |
| Safehouse building: Storage Crate, Campfire, Sleeping Area, Barricade | Generators, rainwater collectors, gardens, watchtowers |
| 24-minute Day/Night cycle + `CanvasModulate` + `PointLight2D` | Rain, fog, storms (`WeatherManager`) |
| Atomic versioned JSON Save/Load (`save_version = 1`) | Multi-slot cloud sync & migration scripts |
| Main Menu, HUD, Inventory, Crafting, Container & Pause UI + Core SFX | Quests, radio storytelling, NPC traders, multiple endings |

---

## Detailed Milestone Breakdown

### Phase 0 — Foundation & Visual Identity *(Completed)*
- [x] Establish visual identity ("Overgrown Twilight" 32-bit pixel palette, concept boards, geometry/pivot spec)
- [x] Create Godot 4 project configuration (`project.godot`: Compatibility renderer, `1280×720`, Nearest filtering, pixel snapping, 8 physics layers, full GDD InputMap)
- [x] Scaffold full modular directory structure (`assets/`, `scenes/`, `scripts/`, `resources/`, `docs/`)
- [x] Generate cohesive pixel-art starter asset kit (isometric tileset, survivor, walker, props, 12 item icons)
- [x] Build core data-driven `Resource` classes (`ItemData`, `ItemRequirement`, `CraftingRecipe`, `LootEntry`, `LootTable`, `EnemyData`, `StructureData`)
- [x] Author starter MVP `.tres` resources (12 items, 5 recipes, Walker enemy, 2 loot tables, 2 structures)
- [x] Implement the 5 core Autoload singletons (`GameManager`, `InventoryManager`, `TimeManager`, `SaveManager`, `AudioManager`)
- [x] Create bootable Phase 0 verification scene (`scenes/main/main.tscn`)

**Exit Gate:** Project opens in Godot 4 with zero warnings/errors and displays live autoload diagnostics.

---

### Milestone 1 (Sprint 1) — Greenfield Village Playable Prototype *(Completed)*
- [x] Build `TileSet` resource from `greenfield_ground_tiles.png` (`64×32` isometric 2:1)
- [x] Build `greenfield_village.tscn` with cracked asphalt road, grass, **1 enterable abandoned house** (roof fade trigger + openable door), **5 trees**, **3 loot containers**, and **1 Walker zombie**
- [x] Implement `player.tscn` + `player_controller.gd` (8-dir movement, sprint, facing states, Y-sorted foot pivot)
- [x] Add pixel-snapped smooth `Camera2D`
- [x] Implement `player_interaction.gd` + floating `[E]` prompt
- [x] Implement `NavigationRegion2D` + basic zombie sight detection & chasing

**Deliverable:** Walk around Greenfield Village, enter/exit the abandoned house with crisp Y-sorting, interact with objects, and get chased by a zombie.

---

### Milestone 2 — World Interaction, Gathering & Inventory *(Completed)*
- [x] Implement timed gathering on trees (`Wood`/`Fiber`) & rocks (`Stone`) with progress ring, hit-shake, and depletion + navmesh rebake
- [x] Implement `LootContainer` rolling `LootTable` resources on first search
- [x] Build `inventory_ui.tscn` (20 slots, weight bar, category filters, stack/split/drop/equip/use, 6-slot Quickbar)
- [x] Build `container_ui.tscn` for transferring items between world crates and player inventory
- [x] Add world `item_pickup.tscn` for dropped items

**Deliverable:** Gather resources, loot crates, and manage inventory/weight seamlessly.

---

### Milestone 3 — Survival Mechanics & Core HUD *(Completed)*
- [x] Implement `player_stats.gd` & `survival_system.gd` (Health, Hunger, Thirst, Stamina decay/recovery + Fatigue/Infection extension hooks)
- [x] Wire food, water, and bandage consumption from Hotbar (`1–6`) & Inventory
- [x] Build `hud.tscn` (compact survival bars, quickbar, equipped weapon/durability, day/time readout)
- [x] Build `death_screen.tscn` with run stats and restart/reload options

**Deliverable:** Complete survival pressure loop (starvation, dehydration, stamina management, healing, death).

---

### Milestone 4 — Crafting, Melee Combat & Full Zombie AI *(Completed)*
- [x] Implement `crafting_system.gd` (atomic ingredient verification/removal, station check) & `crafting_ui.tscn`
- [x] Implement `player_combat.gd` + `combat_system.gd` (mouse-aimed melee arc, weapon damage/range/durability, dodge roll `Space`, hitstop & knockback)
- [x] Upgrade `zombie_ai.gd` to full 6-state FSM (`Idle → Suspicious → Investigating → Chasing → Attacking → Returning`)
- [x] Wire `GameManager.noise_emitted` into zombie hearing detection and `RayCast2D` line-of-sight
- [x] Add zombie damage, hit flash, death state, and optional loot drop

**Deliverable:** Craft Bandages/Spear/Axe and fight Walkers in risky tactical melee combat.

---

### Milestone 5 — Safehouse & Base Building *(Completed)*
- [x] Implement `building_system.gd` (isometric placement ghost preview, green/red collision validity, Left-click place, Right-click cancel)
- [x] Implement `campfire.tscn` (fuelable light & warmth, basic cooking hook)
- [x] Implement `storage_crate.tscn` (persistent player-placed 20-slot storage)
- [x] Implement `sleeping_spot.tscn` inside the starter house (pass night hours safely if no zombies nearby, restore stamina/small health)
- [x] Implement destructible `barricade.tscn` with automatic `NavigationRegion2D` rebake

**Deliverable:** Establish and upgrade the Greenfield Village starter safehouse.

---

### Milestone 6 — Day/Night Cycle & Lighting *(Completed)*
- [x] Build `lighting_controller.gd` driving `CanvasModulate` smoothly across Morning (`06–12`), Day (`12–18`), Sunset (`18–21`), and Night (`21–06`)
- [x] Add `PointLight2D` lighting for Campfire (flicker), player Flashlight/Torch toggle (increases zombie detection range), and safehouse glow
- [x] Add nighttime zombie aggression modifier (expanded vision/hearing pressure after `21:00`)

**Deliverable:** Tense day/night exploration rhythm that encourages returning to shelter before nightfall.

---

### Milestone 7 — Persistence, Audio & MVP Polish *(Completed — MVP Shipped!)*
- [x] Wire full world serialization into `SaveManager` (player stats/pos/equipment, inventory + durability, time/day, depleted resources, container inventories, doors, placed structures, killed zombies, discovered locations)
- [x] Build `main_menu.tscn` (New Game, Continue, Settings, Quit) and `pause_menu.tscn` (Resume, Save, Load, Quit)
- [x] Add core SFX & ambient audio loops via `AudioManager`
- [x] Performance, pixel-snapping, and end-to-end QA pass against all 9 MVP acceptance tests

**MVP Acceptance Criteria (All 9 Must Pass):**
1. Start a new game from Main Menu.
2. Explore Greenfield Village and enter the abandoned house.
3. Collect wood, stone, and food/water from trees, rocks, and crates.
4. Open and manage inventory (stack, split, drop, equip, hotbar).
5. Craft a basic tool/weapon (e.g., Wooden Spear / Bandage / Campfire).
6. Encounter and fight a Walker zombie.
7. Return to the safehouse and store supplies / light campfire.
8. Survive through Sunset and Night into Day 2.
9. Save, exit, and reload with complete world & player state preserved.

---

### Milestone 8+ — Post-MVP Expansion Roadmap *(Foundation Built & Playable)*
1. **World Expansion:** Interconnected chunk portals (`WorldManager`) unlocking **Whispering Woods → Ashford City → Ironworks District → Blackridge Military Zone**.
2. **Zombie Variety & Noise Stealth:** Add **Runner**, **Brute**, and **Crawler** `.tres` + scenes; wire noise propagation from chopping, door breaking, gunfire, and generators.
3. **Full 6-Stat Survival & Weather:** Enable **Fatigue** & **Infection** systems, antibiotics, warmth, and `WeatherManager` (Rain, Fog, Storm, Cold Nights).
4. **Tier 2–3 Crafting & Base Progression:** Workbench & Workshop stations, Rainwater Collector, Vegetable Garden, Power Generator, Watchtower, reinforced walls, firearms.
5. **Narrative & Endings:** Radio transmissions, optional environmental notes, Journal (`J`), World Map (`M`), side quests, and Chapters 1–5 + Finale multiple endings.
