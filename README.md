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

## Current Status — Milestone 2 (World Interaction & Inventory) Complete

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

## Getting Started

1. Install **Godot 4.3+** (Standard / GDScript edition).
2. Open `project.godot` in Godot.
3. Press **F5** to launch the project.
