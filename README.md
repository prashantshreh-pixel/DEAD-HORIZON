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

## Current Status — Phase 0 Complete

- Godot 4 project configured (`1280×720`, Nearest texture filtering, pixel snapping, 8 physics layers, full GDD InputMap)
- Modular directory architecture (`assets/`, `scenes/`, `scripts/`, `resources/`, `docs/`)
- 21 cohesive 32-bit pixel-art starter assets (isometric tileset, survivor, walker, props, 12 item icons)
- 7 data-driven `Resource` classes & 22 starter `.tres` definitions (items, recipes, enemy, loot tables, structures)
- 5 core Autoload singletons (`GameManager`, `InventoryManager`, `TimeManager`, `SaveManager`, `AudioManager`)
- Bootable Phase 0 verification scene (`scenes/main/main.tscn`)

## Getting Started

1. Install **Godot 4.3+** (Standard / GDScript edition).
2. Open `project.godot` in Godot.
3. Press **F5** to launch the project.
