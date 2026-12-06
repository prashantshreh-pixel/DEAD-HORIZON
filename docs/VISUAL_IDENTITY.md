# PROJECT: DEAD HORIZON — Visual Identity & Art Direction Bible

> **Art Direction:** 32-bit inspired isometric pixel art with grounded, muted post-apocalyptic realism ("Overgrown Twilight").
> **Reference Concepts:**
> - [Greenfield Environment Concept](concept/greenfield_environment_concept.jpg)
> - [Visual Identity, Characters, HUD & Icons Sheet](concept/visual_identity_sheet.jpg)

---

## 1. Official Color Palette — "Overgrown Twilight"

Every tile, sprite, prop, and UI widget uses this unified palette so assets never look mismatched:

| Role | Name | Hex | RGB | Usage |
| :--- | :--- | :---: | :--- | :--- |
| **Outline / Shadow** | Charcoal Ink | `#1B1F23` | `(27, 31, 35)` | 1px tinted outlines & deep crevices *(never pure `#000000`)* |
| **UI Panel Base** | Bunker Slate | `#161A1D` | `(22, 26, 29)` | HUD frames, inventory slots, menus |
| **UI Border / Trim** | Weathered Steel | `#364147` | `(54, 65, 71)` | Borders, dividers, inactive slots |
| **UI Text Primary** | Bone Parchment | `#E2DDD3` | `(226, 221, 211)` | Primary UI typography & labels |
| **UI Accent / Fire** | Oxidized Amber | `#C98842` | `(201, 136, 66)` | Active slot highlight, campfire glow, title emblem |
| **Foliage Dark** | Deep Pine | `#2A3D2C` | `(42, 61, 44)` | Pine shadows, dense undergrowth |
| **Foliage Mid** | Overgrown Moss | `#496541` | `(73, 101, 65)` | Grass tiles, weeds cracking asphalt |
| **Foliage Light** | Sunlit Sage | `#748B57` | `(116, 139, 87)` | Top-left leaf highlights |
| **Road / Concrete** | Cracked Asphalt | `#52575B` | `(82, 87, 91)` | Roads, foundations, stones |
| **Road Highlight** | Dusty Concrete | `#7A8084` | `(122, 128, 132)` | Curb edges, boulder highlights |
| **Timber / Wood** | Weathered Plank | `#6E5038` | `(110, 80, 56)` | Crates, house siding, logs, spear shafts |
| **Rust / Decay** | Rusted Iron | `#8A452A` | `(138, 69, 42)` | Corrugated roofs, wrecked vehicles, scrap |
| **Zombie Skin** | Necrotic Olive | `#7C8E6B` | `(124, 142, 107)` | Walker skin tones |
| **HUD Health** | Muted Crimson | `#B83B3B` | `(184, 59, 59)` | Health bar & damage alerts |
| **HUD Hunger** | Warm Ochre | `#B87D3B` | `(184, 125, 59)` | Hunger bar |
| **HUD Thirst** | Rainwater Blue | `#4882A8` | `(72, 130, 168)` | Thirst bar |
| **HUD Stamina** | Field Green | `#5A9B50` | `(90, 155, 80)` | Stamina bar |

---

## 2. Isometric Geometry & Sprite Specifications

Strict consistency guarantees clean Y-sorting and seamless placeholder-to-final asset swaps:

| Asset Category | Canvas Size | Pivot / Origin Rule | Notes |
| :--- | :---: | :--- | :--- |
| **Ground / Road Tiles** | `64 × 32` px | Center `(32, 16)` | Exact 2:1 isometric diamond; 8 tiles packed in `256 × 64` atlas |
| **Characters (Player / Zombies)** | `64 × 96` px | Bottom-center feet `(32, 88)` | Subtle `20×10` semi-transparent dark ellipse ground shadow |
| **Trees** | `96 × 128` px | Trunk base `(48, 118)` | Collision circle only at trunk base so player walks behind canopy |
| **Rocks** | `64 × 48` px | Base center `(32, 38)` | Multi-stone layered pixel cluster |
| **Loot Crates / Storage** | `48 × 48` px | Base center `(24, 38)` | 2:1 isometric wooden cube with iron bands |
| **Inventory Icons** | `32 × 32` px | Centered | Crisp 1px `#1B1F23` outline, readable at `1×` and `1.5×` UI scale |

### Pixel-Art Rendering Rules
1. **Lighting Direction:** Consistent top-left key light (`315°`) across all sprites and tiles.
2. **Nearest-Neighbor Filtering:** `default_texture_filter = Nearest` globally; no smoothing or mipmaps on pixel art.
3. **Pixel Snapping:** `snap_2d_transforms_to_pixel = true` and `snap_2d_vertices_to_pixel = true`.
4. **Placeholder-to-Final Swap Contract:** All starter pixel-art PNGs live at their final paths under `assets/`. Replacing any asset with upgraded Aseprite artwork requires only overwriting the PNG with the same canvas dimensions and pivot.

---

## 3. Day / Night `CanvasModulate` Lighting Ramp

| Time Window | Phase | Ambient Tint (`CanvasModulate`) | Visual Mood |
| :--- | :--- | :---: | :--- |
| `06:00 – 12:00` | **Morning** | `#E8ECF4` → `#FFFFFF` | Cool crisp dawn mist lifting into daylight |
| `12:00 – 18:00` | **Daytime** | `#FFFFFF` | Clear overgrown exploration visibility |
| `18:00 – 21:00` | **Sunset** | `#F2B679` → `#7C586C` | Warm amber twilight warning player to seek shelter |
| `21:00 – 06:00` | **Night** | `#232B42` | Deep cold darkness; Campfire & Flashlight `PointLight2D` cut through |

---

## 4. UI & HUD Design Principles
- **Uncluttered Viewport:** The world stays center-stage; HUD panels hug the screen edges with subtle dark charcoal backing (`#161A1D` at `88%` opacity) and crisp `1px` `#364147` borders.
- **Readable at a Glance:** Thin segmented bars (Health, Hunger, Thirst, Stamina) with minimal pixel icons, a 6-slot bottom Quickbar showing stack counts and weapon durability strip, and a compact top-right Day/Time badge.
- **Diegetic Tone:** Weathered survival field-manual / abandoned radio aesthetic—never flashy neon or arcade chrome.
