# DEAD HORIZON

> *When civilization falls, survival becomes a choice.*

A single-player **isometric 2D zombie-apocalypse survival adventure** built in **Godot 4 (GDScript)** with a grounded 32-bit pixel-art aesthetic.

![Greenfield Village Environment Concept](docs/concept/greenfield_environment_concept.jpg)

## Overview

- **Genre:** Survival / Exploration / Resource Management
- **Camera:** Isometric 2D (`64×32` 2:1 diamond tiles, Y-sorted)
- **Art Style:** 32-bit inspired pixel art (*Overgrown Twilight* palette)
- **Engine:** Godot 4.3+ (`GL Compatibility` renderer, GDScript)
- **Target Platform:** Windows PC (Single-player)

## Documentation

- [MVP Roadmap & Milestone Plan](docs/ROADMAP_MVP.md)
- [Visual Identity & Art Direction Bible](docs/VISUAL_IDENTITY.md)
- [Visual Identity, Characters, HUD & Icons Sheet](docs/concept/visual_identity_sheet.jpg)

## Current Status — Full 5-Region Expanded Edition (`v2.0.0-expanded`, Milestones 0–8+ Complete)

- **Phase 0 (Foundation & Visual Identity):** Godot 4 config, art bible, concept sheets, 21 starter 32-bit pixel-art assets, 7 data-driven `Resource` classes, 22 `.tres` data files, and 5 core Autoload singletons (`SaveManager` hardened for Windows atomic swaps).
- **Milestone 1 (Greenfield Village Prototype):**
  - `64×32` isometric 2:1 `TileSet` & `TileMapLayer` village terrain (overgrown grass, forest moss, dirt path, cracked asphalt road)
  - 1 enterable Abandoned House (Y-sorted walls, openable `[E]` front door with live navmesh rebake, smooth roof fade interior trigger)
  - 5 Y-sorted pine trees & 3 searchable `LootTable`-backed supply crates (1 indoors, 2 outdoors)
  - Smooth 8-directional `PlayerController` with sprint noise emission, pixel-snapped `Camera2D`, and floating `[E]` interaction prompt
  - Patrolling Walker zombie with `ZombieAI` FSM, wall-occluded `RayCast2D` line-of-sight, noise investigation, `NavigationAgent2D` pathfinding, and `F3` debug overlay

- **Milestone 2 (World Interaction & Inventory):**
  - Timed hold-`[E]` gathering on 5 Pine Trees (`Wood` + `Fiber` → stump) & 4 Rock Clusters (`Stone` + `Scrap Metal` → rubble) with progress bar, hit-shake, particle chips, noise emission, tool speed bonus, and automatic navmesh rebake
  - Interactive 12-slot `LootContainer` crates paired with dual-pane `ContainerUI` (click-to-transfer & **Take All**)
  - Full 20-slot + weight `InventoryUI` (`I` / `Tab`) with 5 equipment slots, category filter tabs, drag-and-drop swap/stack-merge, item inspector, split, drop-to-world (`ItemPickup`), and 6-slot Quickbar binding (`1`–`6`)

- **Milestone 3 (Survival Mechanics & Core HUD):**
  - Full 6-stat `PlayerStats` & `SurvivalSystem` (Health, Hunger, Thirst, Stamina + active Fatigue & Infection progression/treatment)
  - Stamina-gated sprinting & timed gathering, consumable restoration (`Canned Food`, `Water Bottle`, `Bandage`, `Wild Berries`, `Antibiotics`), zombie contact attacks with infection chance, Overgrown Twilight bottom-left Survival Vitals HUD, and `DeathScreen` with Restart / Load Save
- **Phase 3 Expansion Foundation (Milestone 8+):**
  - Data-driven 5-Region world architecture (`RegionData` for `01_greenfield_village` → `05_blackridge_military`) + interactive **World Map (`M`)**
  - Seamless `RegionPortal` travel into playable **Region 02 — Whispering Woods** (dense pine forest, Hunter Camp Cache, fast **Runner** & lurking **Crawler** variants)
  - All 4 zombie archetypes (`walker.tres`, `runner.tres`, `brute.tres`, `crawler.tres`), dynamic `WeatherManager` (`Clear` / `Fog` / `Rain` / `Storm` with `F4` cycle + Day/Night `CanvasModulate`), and `QuestSystem` + environmental notes/Emergency Radio + **Journal (`J`)**

- **Milestone 4 (Crafting, Melee Combat & Full Zombie FSM):**
  - Data-driven atomic `CraftingSystem` + Overgrown Twilight **Crafting UI (`C`)** with tier filters (`Hand`, `Workbench`, `Workshop`), live ingredient checklist, timed craft bar, and 6 starter recipes (`Bandage`, `Wooden Spear`, `Campfire`, `Improvised Axe`, `Storage Crate`, `Wooden Barricade`)
  - Mouse-aimed melee combat (`Left Click`) with visible slash arcs, weapon reach/damage/stamina costs, weapon durability depletion & breakage, HUD **Equipped Weapon Badge**, camera shake, floating damage numbers, and invulnerable **Dodge Roll (`Space`)**
  - Full 6-state `ZombieAI` FSM (`IDLE → SUSPICIOUS → INVESTIGATING → CHASING → ATTACKING → RETURNING`) with attack windup telegraph, overhead health bar, knockback resistance, hit particles, collapse death animation, and scavenging loot drops

- **Milestone 5 (Safehouse & Base Building):**
  - Interactive `BuildingSystem` placement mode (16px grid snap, green/red collision validation ghost, `LMB` place, `Shift+LMB` multi-place, `RMB`/`Esc` cancel, automatic `NavigationRegion2D` rebake)
  - 5 working safehouse structures: fuelable **Campfire** (flickering amber `PointLight2D`, ember particles, warmth fatigue relief), 20-slot **Storage Crate**, Farmhouse **Sleeping Area** (safety-checked 6h sleep fade & recovery), destructible/repairable **Wooden Barricade** (zombies bash barricades in their path), and Intermediate-tier **Workbench** unlocking **Field Medkits**

- **Milestone 6 (Day/Night Cycle & Lighting):**
  - Dedicated `LightingController` driving smooth 4-phase Overgrown Twilight `CanvasModulate` transitions (`Morning` → `Daytime` → amber `Sunset` → deep `Night`) + weather tint coordination, phase warnings, and `F6` (+3h) time-skip test key
  - Toggleable mouse-aimed directional **Tactical Flashlight (`F` / `RMB`)** (`PlayerLight` + custom cone light mask) that improves night visibility while increasing infected detection range by `+45%`
  - Warm dusk/night **Safehouse Interior Lantern** in the Abandoned Farmhouse, flickering **Campfire `PointLight2D`**, trail signpost beacons, and heightened nighttime zombie aggression (`+18%` chase speed, `+25%` hearing, expanded vision)

- **Milestone 7 (Persistence, Audio, Menus & MVP QA):**
  - Complete multi-region atomic JSON Save/Load (`F5` Quick Save + Pause Menu Save/Load + Main Menu Continue): preserves player position/6 stats/equipment, inventory + weapon durability, Day/Time/Weather, Quests & Notes, depleted trees/rocks, container inventories, door states, eliminated enemies, dropped pickups, and all player-placed structures (Campfire fuel, 20-slot Storage Crates, Barricades, Workbenches)
  - Branded **Main Menu** (`scenes/main/main_menu.tscn`) and **Pause Menu (`Esc`)** (`scenes/ui/pause_menu.tscn`) with live persisted Master/SFX/Ambience volume sliders
  - 16 synthesized retro-atmospheric WAV audio files (`14` gameplay SFX + `2` seamless Day/Night ambient loops) driven by `AudioManager`
  - Automated headless Godot 4.7.2 QA verification (`tools/verify_mvp_headless.gd`) confirming all 9 MVP acceptance criteria pass end-to-end

- **Milestone 8+ (Full Post-MVP Expansion):**
  - **All 5 Interconnected Playable Regions:** Greenfield Village ⇄ Whispering Woods ⇄ **Ashford City** (Hospital medical caches & logs) ⇄ **Ironworks District** (Fuel, Electronics, Scrap & **Brutes**) ⇄ **Blackridge Military Zone** (Armory & Finale Research Terminal)
  - **Firearms, Armor & Backpack Gear:** **9mm Service Pistol** (`45 DMG`, raycasted tracers, loud `520px` gunshot noise wave attracting distant infected), **9mm Ammo**, **Tactical Vest** (`35%` damage mitigation), and **Field Backpack** (`+20 kg` carry limit)
  - **Tier-3 Safehouse Progression:** **Workshop** station unlocking **9mm Ammo**, **Power Generator** (wide fuel-powered floodlight with loud engine noise), **Rainwater Collector** (`3×` faster water harvest during rain/storms), and **Tactical Vest**
  - **Complete Story Arc & 3 Multiple Endings:** Chapters 1–5 + Finale **Blackridge Research Terminal** allowing players to *Broadcast Cure & Rebuild*, *Leave the Quarantine Region*, or *Purge Blackridge*

## Getting Started

1. Install **Godot 4.3+** (Standard / GDScript edition).
2. Open `project.godot` in Godot.
3. Press **F5** to launch the project.
