"""
DEAD HORIZON — Premium 32-Bit Pixel-Art Asset Pipeline (v3.0)
Generates cohesive, richly shaded, dithered, rim-lit isometric tiles,
characters, NPCs, wildlife, structures, props, 32x32 item icons, and a
1280x720 atmospheric twilight main menu backdrop in the Overgrown Twilight palette.
"""

import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Expanded "Overgrown Twilight" 32-bit Palette (rich shadows, midtones, rim lights)
C = {
    "trans": (0, 0, 0, 0),
    "ink": (22, 26, 30, 255),
    "ink_soft": (36, 42, 48, 255),
    "shadow": (12, 16, 20, 125),
    "shadow_soft": (12, 16, 20, 62),
    "pine_deep": (24, 38, 27, 255),
    "pine_dark": (34, 51, 36, 255),
    "pine_mid": (46, 68, 48, 255),
    "moss_dark": (56, 79, 50, 255),
    "moss": (75, 104, 66, 255),
    "sage": (118, 144, 88, 255),
    "leaf_rim": (152, 174, 112, 255),
    "flower_amber": (214, 164, 84, 255),
    "flower_pale": (220, 216, 198, 255),
    "dirt_deep": (62, 47, 35, 255),
    "dirt_dark": (80, 62, 46, 255),
    "dirt_mid": (106, 84, 63, 255),
    "dirt_light": (134, 110, 84, 255),
    "asphalt_deep": (48, 52, 56, 255),
    "asphalt_dark": (64, 69, 74, 255),
    "asphalt": (84, 89, 94, 255),
    "asphalt_light": (108, 114, 120, 255),
    "road_stripe": (176, 146, 76, 255),
    "concrete_dark": (96, 102, 108, 255),
    "concrete": (124, 130, 136, 255),
    "concrete_light": (154, 160, 166, 255),
    "wood_deep": (54, 38, 26, 255),
    "wood_dark": (78, 55, 38, 255),
    "wood_mid": (114, 82, 57, 255),
    "wood_light": (152, 114, 82, 255),
    "wood_rim": (182, 142, 104, 255),
    "rust_dark": (92, 44, 28, 255),
    "rust": (142, 70, 42, 255),
    "rust_light": (178, 96, 56, 255),
    "amber": (204, 138, 64, 255),
    "ember": (244, 192, 98, 255),
    "flame_white": (255, 240, 196, 255),
    "water_deep": (36, 68, 92, 255),
    "water_dark": (50, 88, 118, 255),
    "water": (74, 134, 174, 255),
    "water_light": (132, 188, 218, 255),
    "water_glint": (208, 232, 244, 255),
    "cloth_dark": (142, 136, 126, 255),
    "cloth": (196, 190, 178, 255),
    "bone": (230, 224, 212, 255),
    "skin_dark": (158, 114, 86, 255),
    "skin": (206, 158, 126, 255),
    "skin_light": (230, 186, 152, 255),
    "hair_dark": (46, 32, 24, 255),
    "hair": (72, 50, 36, 255),
    "jacket_deep": (48, 56, 38, 255),
    "jacket_dark": (68, 80, 54, 255),
    "jacket": (96, 112, 76, 255),
    "jacket_rim": (126, 144, 100, 255),
    "jeans_dark": (40, 56, 78, 255),
    "jeans": (62, 86, 114, 255),
    "jeans_light": (86, 112, 142, 255),
    "pack_dark": (88, 62, 40, 255),
    "pack": (128, 94, 60, 255),
    "pack_light": (158, 120, 80, 255),
    "zom_skin_deep": (68, 84, 60, 255),
    "zom_skin_dark": (92, 110, 80, 255),
    "zom_skin": (124, 144, 108, 255),
    "zom_skin_light": (152, 170, 134, 255),
    "zom_shirt_dark": (48, 60, 64, 255),
    "zom_shirt": (76, 94, 98, 255),
    "crimson_dark": (124, 34, 34, 255),
    "crimson": (186, 56, 56, 255),
    "crimson_bright": (228, 88, 76, 255),
    "steel_deep": (48, 54, 60, 255),
    "steel_dark": (74, 82, 90, 255),
    "steel": (120, 132, 142, 255),
    "steel_light": (176, 188, 198, 255),
    "steel_shine": (220, 230, 238, 255),
    "medic_white": (218, 224, 228, 255),
    "medic_teal": (68, 128, 132, 255),
    "deer_dark": (108, 74, 48, 255),
    "deer_mid": (146, 102, 66, 255),
    "deer_light": (184, 138, 94, 255),
    "cyan_glow": (104, 206, 224, 255),
}


def save_img(img: Image.Image, rel_path: str) -> None:
    full = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full, "PNG")


def add_outline(img: Image.Image, outline_color=C["ink"]) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        dst[x, y] = outline_color
                        break
    return out


def draw_soft_shadow(img: Image.Image, bbox) -> None:
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = bbox
    d.ellipse([x0 - 2, y0 - 1, x1 + 2, y1 + 1], fill=C["shadow_soft"])
    d.ellipse([x0 + 2, y0 + 1, x1 - 2, y1 - 1], fill=C["shadow"])


def in_iso_diamond(x: int, y: int, w: int = 64, h: int = 32) -> bool:
    cx = (w - 1) / 2.0
    cy = (h - 1) / 2.0
    return abs(x - cx) / (w / 2.0) + abs(y - cy) / (h / 2.0) <= 1.0


def build_tileset() -> None:
    """256x64 atlas of 8 richly detailed 64x32 isometric 2:1 ground tiles."""
    atlas = Image.new("RGBA", (256, 64), C["trans"])
    rng = random.Random(4207)

    def draw_tile(col: int, row: int, kind: str) -> None:
        tile = Image.new("RGBA", (64, 32), C["trans"])
        px = tile.load()
        for y in range(32):
            for x in range(64):
                if not in_iso_diamond(x, y):
                    continue
                r = rng.random()
                checker = (x + y) & 1
                edge_dist = abs(x - 31.5) / 32.0 + abs(y - 15.5) / 16.0
                if kind == "grass":
                    if edge_dist > 0.90 and checker:
                        col_v = C["moss_dark"]
                    elif r < 0.62:
                        col_v = C["moss"]
                    elif r < 0.84:
                        col_v = C["moss_dark"]
                    elif r < 0.96:
                        col_v = C["sage"]
                    else:
                        col_v = C["leaf_rim"]
                elif kind == "overgrown":
                    if r < 0.40:
                        col_v = C["pine_mid"]
                    elif r < 0.72:
                        col_v = C["moss_dark"]
                    elif r < 0.92:
                        col_v = C["moss"]
                    else:
                        col_v = C["sage"]
                elif kind == "dirt":
                    rut = abs(y - 16) < 4 and abs(x - 32) < 22
                    if rut and r < 0.55:
                        col_v = C["dirt_dark"]
                    elif r < 0.58:
                        col_v = C["dirt_mid"]
                    elif r < 0.84:
                        col_v = C["dirt_dark"]
                    else:
                        col_v = C["dirt_light"]
                elif kind == "asphalt":
                    if edge_dist > 0.92:
                        col_v = C["asphalt_deep"]
                    elif r < 0.68:
                        col_v = C["asphalt"]
                    elif r < 0.88:
                        col_v = C["asphalt_dark"]
                    else:
                        col_v = C["asphalt_light"]
                elif kind == "wood_floor":
                    plank = (x + y * 2) % 8
                    joint = (x - y * 2) % 18 == 0
                    if plank == 0 or joint:
                        col_v = C["wood_deep"]
                    elif plank == 1:
                        col_v = C["wood_light"] if r < 0.65 else C["wood_mid"]
                    else:
                        col_v = C["wood_mid"] if r < 0.78 else C["wood_dark"]
                elif kind == "concrete":
                    if edge_dist > 0.89:
                        col_v = C["asphalt_dark"]
                    elif edge_dist > 0.84 and y < 16:
                        col_v = C["concrete_light"]
                    elif r < 0.70:
                        col_v = C["concrete"]
                    elif r < 0.88:
                        col_v = C["concrete_dark"]
                    else:
                        col_v = C["concrete_light"]
                elif kind == "forest_moss":
                    if r < 0.45:
                        col_v = C["pine_mid"]
                    elif r < 0.76:
                        col_v = C["pine_dark"]
                    elif r < 0.92:
                        col_v = C["moss_dark"]
                    else:
                        col_v = C["dirt_dark"]
                elif kind == "puddle":
                    dist = ((x - 32) / 18.5) ** 2 + ((y - 16) / 8.8) ** 2
                    if dist < 0.45:
                        col_v = C["water_light"] if (x + y) % 5 == 0 else C["water"]
                    elif dist < 0.78:
                        col_v = C["water"] if r < 0.78 else C["water_dark"]
                    elif dist < 1.0:
                        col_v = C["water_deep"]
                    else:
                        col_v = C["dirt_deep"] if r < 0.65 else C["dirt_dark"]
                else:
                    col_v = C["moss"]
                px[x, y] = col_v

        d = ImageDraw.Draw(tile)
        if kind == "grass":
            for tx, ty in ((22, 14), (39, 17), (31, 22)):
                d.line([(tx, ty), (tx, ty - 2)], fill=C["sage"])
                d.point((tx - 1, ty - 1), fill=C["leaf_rim"])
            d.point((28, 12), fill=C["flower_pale"])
            d.point((43, 15), fill=C["flower_amber"])
        elif kind == "overgrown":
            for tx, ty in ((18, 15), (29, 11), (36, 19), (44, 15), (26, 22)):
                d.line([(tx, ty), (tx, ty - 4)], fill=C["sage"])
                d.line([(tx + 1, ty), (tx + 2, ty - 3)], fill=C["leaf_rim"])
                d.point((tx - 1, ty - 2), fill=C["pine_deep"])
        elif kind == "asphalt":
            # Subtle faded road line & cracked asphalt with weeds
            d.line([(20, 11), (26, 14)], fill=C["road_stripe"])
            d.line([(17, 16), (26, 18), (33, 14), (45, 19)], fill=C["ink"])
            d.line([(33, 14), (36, 22)], fill=C["ink"])
            for wx, wy in ((25, 17), (34, 15), (36, 21)):
                d.point((wx, wy), fill=C["moss"])
                d.point((wx, wy - 1), fill=C["leaf_rim"])
        elif kind == "dirt":
            for sx, sy in ((22, 13), (38, 19), (30, 17), (42, 14)):
                d.rectangle([sx, sy, sx + 1, sy + 1], fill=C["concrete"])
                d.point((sx, sy), fill=C["concrete_light"])
        elif kind == "puddle":
            # Sky reflection glint streaks
            d.line([(24, 14), (29, 14)], fill=C["water_glint"])
            d.line([(33, 17), (37, 17)], fill=C["water_light"])
        elif kind == "concrete":
            # Hairline crack + subtle grime corner
            d.line([(26, 12), (31, 15), (35, 14)], fill=C["asphalt_dark"])

        atlas.paste(tile, (col * 64, row * 32))

    layout = [
        (0, 0, "grass"),
        (1, 0, "overgrown"),
        (2, 0, "dirt"),
        (3, 0, "asphalt"),
        (0, 1, "wood_floor"),
        (1, 1, "concrete"),
        (2, 1, "forest_moss"),
        (3, 1, "puddle"),
    ]
    for col, row, kind in layout:
        draw_tile(col, row, kind)

    save_img(atlas, "assets/environment/tilesets/greenfield_ground_tiles.png")


def build_character(kind: str, rel_path: str) -> None:
    """High-craft 64x96 character sprite (player, zombie, npc_medic, npc_mechanic)."""
    base = Image.new("RGBA", (64, 96), C["trans"])
    draw_soft_shadow(base, [19, 82, 45, 92])

    body = Image.new("RGBA", (64, 96), C["trans"])
    bd = ImageDraw.Draw(body)

    if kind == "player":
        # Weathered survivor backpack with bedroll strap
        bd.rectangle([18, 41, 27, 63], fill=C["pack_dark"])
        bd.rectangle([19, 42, 25, 60], fill=C["pack"])
        bd.rectangle([19, 41, 25, 45], fill=C["pack_light"])
        bd.rectangle([19, 53, 25, 55], fill=C["amber"])  # Buckle
        # Boots with treads & reinforced jeans
        bd.rectangle([25, 78, 31, 88], fill=C["wood_deep"])
        bd.rectangle([26, 79, 30, 85], fill=C["wood_dark"])
        bd.rectangle([33, 79, 39, 89], fill=C["wood_deep"])
        bd.rectangle([34, 80, 38, 86], fill=C["wood_dark"])
        bd.rectangle([25, 62, 31, 79], fill=C["jeans_dark"])
        bd.rectangle([26, 63, 30, 77], fill=C["jeans"])
        bd.line([(27, 64), (27, 75)], fill=C["jeans_light"])
        bd.rectangle([33, 62, 39, 80], fill=C["jeans_dark"])
        bd.rectangle([34, 63, 38, 78], fill=C["jeans"])
        bd.line([(36, 64), (36, 76)], fill=C["jeans_light"])
        # Utility belt & holster
        bd.rectangle([24, 60, 40, 63], fill=C["wood_deep"])
        bd.rectangle([30, 60, 34, 63], fill=C["amber"])
        # Olive survival jacket with rim-lit shoulders & pockets
        bd.rectangle([24, 41, 40, 61], fill=C["jacket_deep"])
        bd.rectangle([25, 42, 39, 60], fill=C["jacket_dark"])
        bd.rectangle([26, 42, 38, 58], fill=C["jacket"])
        bd.line([(25, 42), (38, 42)], fill=C["jacket_rim"])
        bd.rectangle([30, 43, 34, 60], fill=C["cloth"])  # Inner shirt
        bd.rectangle([31, 43, 33, 59], fill=C["bone"])
        bd.rectangle([26, 51, 29, 55], fill=C["jacket_deep"])  # Left pocket
        bd.rectangle([35, 51, 38, 55], fill=C["jacket_deep"])  # Right pocket
        # Scarf / collar accent (iconic amber trim)
        bd.rectangle([26, 39, 38, 43], fill=C["rust"])
        bd.line([(27, 40), (37, 40)], fill=C["amber"])
        # Arms & gloves
        bd.rectangle([20, 43, 25, 60], fill=C["jacket_dark"])
        bd.rectangle([21, 44, 24, 58], fill=C["jacket"])
        bd.rectangle([39, 43, 44, 60], fill=C["jacket"])
        bd.line([(42, 44), (42, 57)], fill=C["jacket_rim"])
        bd.rectangle([20, 60, 24, 65], fill=C["skin_dark"])
        bd.rectangle([40, 60, 44, 65], fill=C["skin"])
        # Shaded Head, Hair & Beard
        bd.rectangle([26, 23, 38, 40], fill=C["skin_dark"])
        bd.rectangle([27, 24, 38, 38], fill=C["skin"])
        bd.rectangle([29, 25, 36, 31], fill=C["skin_light"])
        bd.rectangle([27, 34, 37, 40], fill=C["hair"])  # Beard
        bd.rectangle([26, 22, 39, 29], fill=C["hair_dark"])
        bd.rectangle([27, 23, 37, 27], fill=C["hair"])
        bd.rectangle([29, 31, 30, 32], fill=C["ink"])
        bd.rectangle([35, 31, 36, 32], fill=C["ink"])
    elif kind == "zombie":
        # Hunched, grim infected with torn ribs, mottled skin & eerie eyes
        bd.rectangle([25, 79, 30, 88], fill=C["zom_skin_deep"])
        bd.rectangle([34, 78, 39, 87], fill=C["zom_skin_deep"])
        bd.rectangle([25, 62, 30, 80], fill=C["asphalt_deep"])
        bd.rectangle([26, 63, 29, 77], fill=C["asphalt_dark"])
        bd.rectangle([34, 62, 39, 79], fill=C["asphalt_deep"])
        bd.rectangle([35, 63, 38, 76], fill=C["asphalt_dark"])
        # Tattered torso
        bd.rectangle([23, 42, 41, 63], fill=C["zom_shirt_dark"])
        bd.rectangle([25, 43, 39, 60], fill=C["zom_shirt"])
        # Exposed torn chest & dried blood
        bd.rectangle([29, 47, 36, 56], fill=C["crimson_dark"])
        bd.rectangle([30, 48, 35, 54], fill=C["crimson"])
        bd.point((32, 50), fill=C["bone"])
        bd.point((34, 52), fill=C["bone"])
        # Reaching clawed arms
        bd.rectangle([18, 45, 25, 64], fill=C["zom_shirt_dark"])
        bd.rectangle([17, 63, 23, 70], fill=C["zom_skin_dark"])
        bd.rectangle([18, 64, 22, 68], fill=C["zom_skin"])
        bd.rectangle([40, 46, 46, 65], fill=C["zom_shirt"])
        bd.rectangle([41, 64, 47, 71], fill=C["zom_skin"])
        bd.point((46, 70), fill=C["crimson"])
        # Tilted decaying head
        bd.rectangle([27, 26, 40, 42], fill=C["zom_skin_dark"])
        bd.rectangle([28, 27, 39, 40], fill=C["zom_skin"])
        bd.rectangle([29, 27, 36, 31], fill=C["zom_skin_light"])
        bd.rectangle([27, 25, 39, 29], fill=C["asphalt_deep"])  # Sparse hair
        bd.rectangle([30, 33, 31, 34], fill=C["ember"])  # Eerie pale eye
        bd.rectangle([36, 33, 37, 34], fill=C["ember"])
        bd.rectangle([32, 37, 36, 40], fill=C["crimson_dark"])
        bd.point((33, 38), fill=C["bone"])
    elif kind == "npc_medic":
        # Dr. Elena Vance — Field Medic in weathered lab coat & teal scrubs
        bd.rectangle([26, 78, 31, 88], fill=C["asphalt_deep"])
        bd.rectangle([33, 78, 38, 88], fill=C["asphalt_deep"])
        bd.rectangle([26, 63, 31, 79], fill=C["medic_teal"])
        bd.rectangle([33, 63, 38, 79], fill=C["medic_teal"])
        # White weathered medical coat + red cross armband
        bd.rectangle([23, 41, 41, 66], fill=C["cloth_dark"])
        bd.rectangle([24, 42, 40, 64], fill=C["medic_white"])
        bd.rectangle([30, 43, 34, 62], fill=C["medic_teal"])
        bd.rectangle([20, 43, 24, 60], fill=C["medic_white"])
        bd.rectangle([40, 43, 44, 60], fill=C["medic_white"])
        bd.rectangle([40, 48, 44, 53], fill=C["crimson"])
        bd.point((42, 50), fill=C["bone"])
        bd.rectangle([20, 60, 23, 64], fill=C["skin"])
        bd.rectangle([41, 60, 44, 64], fill=C["skin"])
        bd.rectangle([26, 24, 38, 40], fill=C["skin"])
        bd.rectangle([25, 22, 39, 30], fill=C["hair_dark"])
        bd.rectangle([24, 28, 27, 38], fill=C["hair_dark"])
        bd.rectangle([29, 31, 30, 32], fill=C["ink"])
        bd.rectangle([35, 31, 36, 32], fill=C["ink"])
    elif kind == "npc_mechanic":
        # Marcus Cole — Ironworks Mechanic in heavy rust-stained coveralls & welding goggles
        bd.rectangle([25, 78, 31, 88], fill=C["ink_soft"])
        bd.rectangle([33, 78, 39, 88], fill=C["ink_soft"])
        bd.rectangle([25, 60, 31, 79], fill=C["asphalt_dark"])
        bd.rectangle([33, 60, 39, 79], fill=C["asphalt_dark"])
        bd.rectangle([23, 41, 41, 62], fill=C["rust_dark"])
        bd.rectangle([24, 42, 40, 60], fill=C["rust"])
        bd.rectangle([28, 43, 36, 58], fill=C["asphalt"])
        bd.rectangle([24, 58, 40, 61], fill=C["amber"])  # Tool belt
        bd.rectangle([19, 43, 24, 60], fill=C["rust"])
        bd.rectangle([40, 43, 45, 60], fill=C["rust_light"])
        bd.rectangle([19, 60, 23, 65], fill=C["asphalt_deep"])  # Heavy gloves
        bd.rectangle([41, 60, 45, 65], fill=C["asphalt_deep"])
        bd.rectangle([26, 24, 38, 40], fill=C["skin_dark"])
        bd.rectangle([27, 25, 37, 38], fill=C["skin"])
        bd.rectangle([26, 22, 38, 27], fill=C["steel_dark"])  # Cap
        bd.rectangle([27, 26, 37, 29], fill=C["cyan_glow"])  # Goggles on brow
        bd.rectangle([31, 26, 33, 29], fill=C["ink"])
        bd.rectangle([29, 32, 30, 33], fill=C["ink"])
        bd.rectangle([35, 32, 36, 33], fill=C["ink"])

    body = add_outline(body)
    base.alpha_composite(body)
    save_img(base, rel_path)


def build_wildlife_deer() -> None:
    """64x64 forest deer sprite with antlers & shaded coat."""
    base = Image.new("RGBA", (64, 64), C["trans"])
    draw_soft_shadow(base, [14, 48, 50, 58])
    body = Image.new("RGBA", (64, 64), C["trans"])
    d = ImageDraw.Draw(body)
    # Slender legs
    for lx in (20, 25, 39, 44):
        d.rectangle([lx, 38, lx + 2, 53], fill=C["deer_dark"])
        d.rectangle([lx, 51, lx + 2, 54], fill=C["ink_soft"])
    # Torso & white tail
    d.ellipse([17, 26, 47, 42], fill=C["deer_dark"])
    d.ellipse([19, 27, 45, 39], fill=C["deer_mid"])
    d.ellipse([23, 28, 41, 34], fill=C["deer_light"])
    d.ellipse([15, 29, 20, 35], fill=C["bone"])
    # Neck & head
    d.polygon([(40, 30), (46, 17), (51, 19), (46, 34)], fill=C["deer_mid"])
    d.ellipse([44, 14, 56, 23], fill=C["deer_light"])
    d.point((52, 18), fill=C["ink"])
    d.point((55, 20), fill=C["ink"])
    # Antlers
    d.line([(47, 15), (44, 8), (41, 6)], fill=C["bone"], width=2)
    d.line([(44, 11), (47, 7)], fill=C["bone"], width=1)
    d.line([(50, 15), (53, 8), (56, 6)], fill=C["bone"], width=2)
    body = add_outline(body)
    base.alpha_composite(body)
    save_img(base, "assets/characters/wildlife_deer.png")


def build_props() -> None:
    # 1. Pine Tree (96x128) — lush 5-tier shaded conifer with rim highlights
    tree_base = Image.new("RGBA", (96, 128), C["trans"])
    draw_soft_shadow(tree_base, [22, 106, 74, 124])
    tree = Image.new("RGBA", (96, 128), C["trans"])
    td = ImageDraw.Draw(tree)
    td.rectangle([41, 90, 55, 118], fill=C["wood_deep"])
    td.rectangle([43, 91, 52, 117], fill=C["wood_dark"])
    td.rectangle([44, 92, 48, 116], fill=C["wood_mid"])
    td.line([(45, 94), (45, 115)], fill=C["wood_light"])
    tiers = [
        (48, 10, 16, 32),
        (48, 24, 24, 48),
        (48, 40, 31, 66),
        (48, 56, 37, 84),
        (48, 72, 42, 100),
    ]
    for cx, top_y, half_w, bot_y in tiers:
        td.polygon([(cx, top_y), (cx - half_w, bot_y), (cx + half_w, bot_y)], fill=C["pine_deep"])
        td.polygon([(cx, top_y + 1), (cx - half_w + 3, bot_y - 2), (cx + half_w - 6, bot_y - 2)], fill=C["pine_dark"])
        td.polygon([(cx, top_y + 2), (cx - half_w + 7, bot_y - 4), (cx + 4, bot_y - 4)], fill=C["pine_mid"])
        td.polygon([(cx - 1, top_y + 3), (cx - half_w + 11, bot_y - 8), (cx - 1, bot_y - 7)], fill=C["moss"])
        td.polygon([(cx - 2, top_y + 4), (cx - half_w + 15, bot_y - 12), (cx - 5, bot_y - 12)], fill=C["sage"])
        td.line([(cx - 1, top_y + 3), (cx - half_w + 12, bot_y - 11)], fill=C["leaf_rim"])
    tree = add_outline(tree)
    tree_base.alpha_composite(tree)
    save_img(tree_base, "assets/environment/props/pine_tree.png")

    # 2. Mossy Rock Cluster (64x48)
    rock_base = Image.new("RGBA", (64, 48), C["trans"])
    draw_soft_shadow(rock_base, [9, 30, 55, 44])
    rock = Image.new("RGBA", (64, 48), C["trans"])
    rd = ImageDraw.Draw(rock)
    rd.polygon([(12, 36), (17, 17), (32, 10), (47, 19), (51, 36), (34, 40)], fill=C["asphalt_deep"])
    rd.polygon([(15, 35), (19, 18), (32, 12), (42, 21), (34, 37)], fill=C["asphalt"])
    rd.polygon([(19, 19), (32, 12), (38, 19), (26, 25)], fill=C["concrete"])
    rd.polygon([(22, 18), (31, 13), (34, 16), (26, 20)], fill=C["concrete_light"])
    # Moss patch on rock crown
    rd.polygon([(26, 13), (33, 12), (35, 16), (29, 17)], fill=C["moss"])
    rd.point((29, 14), fill=C["sage"])
    rd.polygon([(38, 36), (42, 25), (52, 27), (54, 37), (44, 39)], fill=C["asphalt_dark"])
    rd.polygon([(42, 26), (49, 27), (46, 32)], fill=C["concrete_light"])
    rock = add_outline(rock)
    rock_base.alpha_composite(rock)
    save_img(rock_base, "assets/environment/props/rock_cluster.png")

    # 3. Isometric Loot Crate (48x48) with beveled wood & iron bands
    crate_base = Image.new("RGBA", (48, 48), C["trans"])
    draw_soft_shadow(crate_base, [4, 28, 44, 45])
    crate = Image.new("RGBA", (48, 48), C["trans"])
    cd = ImageDraw.Draw(crate)
    cd.polygon([(24, 9), (41, 18), (24, 27), (7, 18)], fill=C["wood_light"])
    cd.line([(12, 16), (24, 10), (36, 16)], fill=C["wood_rim"])
    cd.polygon([(7, 18), (24, 27), (24, 41), (7, 32)], fill=C["wood_mid"])
    cd.polygon([(24, 27), (41, 18), (41, 32), (24, 41)], fill=C["wood_dark"])
    cd.line([(10, 21), (22, 38)], fill=C["wood_deep"], width=2)
    cd.line([(26, 38), (38, 21)], fill=C["ink_soft"], width=2)
    cd.line([(24, 27), (24, 41)], fill=C["ink"])
    cd.rectangle([21, 15, 27, 20], fill=C["steel"])
    cd.rectangle([22, 16, 26, 18], fill=C["steel_shine"])
    crate = add_outline(crate)
    crate_base.alpha_composite(crate)
    save_img(crate_base, "assets/environment/props/loot_crate.png")

    # 4. Wooden Door (32x64)
    door = Image.new("RGBA", (32, 64), C["trans"])
    dd = ImageDraw.Draw(door)
    dd.rectangle([4, 6, 28, 60], fill=C["wood_deep"])
    dd.rectangle([6, 8, 26, 58], fill=C["wood_mid"])
    for x in (11, 16, 21):
        dd.line([(x, 8), (x, 58)], fill=C["wood_dark"])
        dd.line([(x + 1, 8), (x + 1, 58)], fill=C["wood_light"])
    dd.rectangle([6, 17, 26, 22], fill=C["wood_light"])
    dd.rectangle([6, 44, 26, 49], fill=C["wood_light"])
    dd.rectangle([20, 31, 25, 36], fill=C["amber"])
    dd.point((22, 32), fill=C["ember"])
    door = add_outline(door)
    save_img(door, "assets/environment/props/wooden_door.png")

    # 5. Abandoned House Wall Segment (64x80) — weathered clapboard + warm interior peek
    wall = Image.new("RGBA", (64, 80), C["trans"])
    wd = ImageDraw.Draw(wall)
    wd.rectangle([2, 10, 62, 78], fill=C["asphalt_dark"])
    for y in range(12, 78, 6):
        wd.rectangle([2, y, 62, y + 4], fill=C["asphalt"])
        wd.line([(2, y), (62, y)], fill=C["concrete"])
        wd.line([(2, y + 5), (62, y + 5)], fill=C["asphalt_deep"])
    # Creeping ivy along bottom wall
    for ix, iy in ((6, 72), (10, 68), (52, 74), (56, 66)):
        wd.ellipse([ix - 3, iy - 3, ix + 3, iy + 3], fill=C["moss_dark"])
        wd.point((ix, iy - 1), fill=C["sage"])
    # Boarded window
    wd.rectangle([17, 23, 47, 51], fill=C["wood_deep"])
    wd.rectangle([20, 26, 44, 48], fill=(32, 40, 48, 255))
    wd.line([(22, 28), (32, 38)], fill=(64, 80, 96, 255))
    wd.polygon([(15, 29), (49, 34), (49, 39), (15, 34)], fill=C["wood_mid"])
    wd.line([(16, 30), (48, 35)], fill=C["wood_light"])
    wd.polygon([(15, 42), (49, 38), (49, 43), (15, 47)], fill=C["wood_dark"])
    wall = add_outline(wall)
    save_img(wall, "assets/environment/buildings/house_wall_segment.png")

    # 6. Corrugated Rusted Roof Tile (64x32 diamond)
    roof = Image.new("RGBA", (64, 32), C["trans"])
    rpx = roof.load()
    rng = random.Random(99)
    for y in range(32):
        for x in range(64):
            if not in_iso_diamond(x, y):
                continue
            rib = (x - y * 2) % 6
            r = rng.random()
            if rib == 0:
                rpx[x, y] = C["rust_dark"] if r < 0.65 else C["asphalt_deep"]
            elif rib == 1:
                rpx[x, y] = C["rust_light"] if r < 0.45 else C["steel"]
            else:
                rpx[x, y] = C["rust"] if r < 0.45 else (C["asphalt"] if r < 0.85 else C["moss_dark"])
    save_img(roof, "assets/environment/buildings/house_roof_tile.png")

    # 7. Depleted Tree Stump (96x128)
    stump_base = Image.new("RGBA", (96, 128), C["trans"])
    draw_soft_shadow(stump_base, [30, 109, 66, 123])
    stump = Image.new("RGBA", (96, 128), C["trans"])
    st_d = ImageDraw.Draw(stump)
    st_d.rectangle([40, 102, 56, 118], fill=C["wood_deep"])
    st_d.rectangle([42, 103, 52, 117], fill=C["wood_mid"])
    st_d.polygon([(37, 117), (42, 112), (42, 118)], fill=C["wood_dark"])
    st_d.polygon([(59, 117), (54, 112), (54, 118)], fill=C["wood_dark"])
    st_d.ellipse([40, 99, 56, 106], fill=C["wood_light"])
    st_d.ellipse([43, 101, 53, 104], fill=C["amber"])
    stump = add_outline(stump)
    stump_base.alpha_composite(stump)
    save_img(stump_base, "assets/environment/props/tree_stump.png")

    # 8. Depleted Rock Rubble (64x48)
    rubble_base = Image.new("RGBA", (64, 48), C["trans"])
    draw_soft_shadow(rubble_base, [13, 31, 51, 43])
    rubble = Image.new("RGBA", (64, 48), C["trans"])
    rb_d = ImageDraw.Draw(rubble)
    for pts, col in [
        ([(17, 37), (22, 30), (29, 32), (30, 38)], C["asphalt"]),
        ([(32, 39), (35, 32), (45, 34), (47, 39)], C["asphalt_dark"]),
        ([(25, 34), (29, 28), (36, 31), (34, 36)], C["concrete"]),
        ([(40, 35), (44, 30), (49, 34), (45, 37)], C["concrete_light"]),
    ]:
        rb_d.polygon(pts, fill=col)
    rubble = add_outline(rubble)
    rubble_base.alpha_composite(rubble)
    save_img(rubble_base, "assets/environment/props/rock_rubble.png")

    # 9. Story Note
    note = Image.new("RGBA", (32, 32), C["trans"])
    nd = ImageDraw.Draw(note)
    nd.polygon([(8, 6), (24, 8), (22, 26), (6, 24)], fill=C["bone"])
    nd.line([(10, 12), (20, 13)], fill=C["asphalt_dark"])
    nd.line([(9, 16), (19, 17)], fill=C["asphalt_dark"])
    nd.line([(9, 20), (16, 21)], fill=C["rust"])
    note = add_outline(note)
    save_img(note, "assets/environment/props/story_note.png")

    # 10. Emergency Radio & Safehouse Shortwave Radio
    radio = Image.new("RGBA", (32, 36), C["trans"])
    rad = ImageDraw.Draw(radio)
    rad.line([(23, 3), (23, 15)], fill=C["steel_shine"], width=2)
    rad.rectangle([5, 15, 27, 33], fill=C["asphalt_deep"])
    rad.rectangle([7, 17, 25, 31], fill=C["asphalt"])
    rad.rectangle([9, 19, 18, 25], fill=C["ink"])
    rad.line([(10, 22), (17, 22)], fill=C["cyan_glow"])
    rad.rectangle([20, 19, 23, 22], fill=C["ember"])
    rad.rectangle([20, 25, 23, 28], fill=C["crimson"])
    radio = add_outline(radio)
    save_img(radio, "assets/environment/props/emergency_radio.png")
    save_img(radio, "assets/environment/props/safehouse_radio.png")

    # 11-12. Campfire Unlit & Lit (with bright white-gold core)
    cf_unlit = Image.new("RGBA", (48, 48), C["trans"])
    draw_soft_shadow(cf_unlit, [5, 24, 43, 42])
    cf_u = Image.new("RGBA", (48, 48), C["trans"])
    cud = ImageDraw.Draw(cf_u)
    stones = [(11, 31), (16, 36), (24, 38), (32, 36), (37, 31), (34, 25), (24, 23), (14, 25)]
    for sx, sy in stones:
        cud.ellipse([sx - 4, sy - 3, sx + 4, sy + 3], fill=C["asphalt_dark"])
        cud.ellipse([sx - 3, sy - 2, sx + 2, sy + 1], fill=C["concrete"])
    cud.line([(14, 32), (34, 28)], fill=C["wood_deep"], width=4)
    cud.line([(14, 28), (34, 32)], fill=C["wood_mid"], width=4)
    cf_u = add_outline(cf_u)
    cf_unlit.alpha_composite(cf_u)
    save_img(cf_unlit, "assets/environment/props/campfire_unlit.png")

    cf_lit = cf_unlit.copy()
    flame = Image.new("RGBA", (48, 48), C["trans"])
    fd = ImageDraw.Draw(flame)
    fd.polygon([(24, 8), (14, 29), (34, 29)], fill=C["crimson"])
    fd.polygon([(24, 13), (17, 29), (31, 29)], fill=C["amber"])
    fd.polygon([(24, 18), (20, 28), (28, 28)], fill=C["ember"])
    fd.polygon([(24, 22), (22, 28), (26, 28)], fill=C["flame_white"])
    flame = add_outline(flame, C["rust_dark"])
    cf_lit.alpha_composite(flame)
    save_img(cf_lit, "assets/environment/props/campfire_lit.png")

    # 13. Sleeping Bag
    bed_base = Image.new("RGBA", (64, 36), C["trans"])
    draw_soft_shadow(bed_base, [8, 12, 56, 33])
    bed = Image.new("RGBA", (64, 36), C["trans"])
    bd = ImageDraw.Draw(bed)
    bd.polygon([(10, 22), (24, 11), (54, 18), (40, 29)], fill=C["jacket_dark"])
    bd.polygon([(12, 21), (24, 12), (51, 18), (39, 27)], fill=C["jacket"])
    bd.polygon([(14, 20), (24, 12), (32, 14), (22, 22)], fill=C["bone"])
    bd.line([(23, 22), (48, 19)], fill=C["pine_dark"], width=2)
    bed = add_outline(bed)
    bed_base.alpha_composite(bed)
    save_img(bed_base, "assets/environment/props/sleeping_bag.png")

    # 14. Wooden Barricade
    bar_base = Image.new("RGBA", (64, 48), C["trans"])
    draw_soft_shadow(bar_base, [8, 32, 56, 44])
    bar = Image.new("RGBA", (64, 48), C["trans"])
    brd = ImageDraw.Draw(bar)
    for px_c in (14, 30, 46):
        brd.rectangle([px_c, 11, px_c + 5, 39], fill=C["wood_deep"])
        brd.rectangle([px_c + 1, 12, px_c + 3, 38], fill=C["wood_mid"])
    for py_c in (16, 24, 31):
        brd.rectangle([8, py_c, 56, py_c + 4], fill=C["wood_mid"])
        brd.line([(9, py_c), (55, py_c)], fill=C["wood_rim"])
    brd.line([(12, 36), (52, 16)], fill=C["wood_dark"], width=4)
    for bx, by in ((16, 17), (48, 17), (16, 32), (48, 32)):
        brd.rectangle([bx, by, bx + 2, by + 2], fill=C["steel_shine"])
    bar = add_outline(bar)
    bar_base.alpha_composite(bar)
    save_img(bar_base, "assets/environment/props/wooden_barricade.png")

    # 15. Workbench
    wb_base = Image.new("RGBA", (64, 56), C["trans"])
    draw_soft_shadow(wb_base, [8, 38, 56, 50])
    wb = Image.new("RGBA", (64, 56), C["trans"])
    wbd = ImageDraw.Draw(wb)
    for lx in (12, 48):
        wbd.rectangle([lx, 24, lx + 5, 45], fill=C["wood_deep"])
    wbd.rectangle([14, 35, 50, 39], fill=C["wood_mid"])
    wbd.polygon([(6, 22), (16, 14), (58, 14), (48, 22)], fill=C["wood_light"])
    wbd.line([(16, 15), (56, 15)], fill=C["wood_rim"])
    wbd.rectangle([6, 22, 48, 27], fill=C["wood_mid"])
    wbd.polygon([(48, 22), (58, 14), (58, 19), (48, 27)], fill=C["wood_dark"])
    wbd.rectangle([42, 17, 50, 22], fill=C["steel"])
    wbd.rectangle([18, 16, 28, 19], fill=C["rust"])
    wbd.rectangle([30, 15, 36, 20], fill=C["steel_shine"])
    wb = add_outline(wb)
    wb_base.alpha_composite(wb)
    save_img(wb_base, "assets/environment/props/workbench.png")

    # 16-17. Soft Radial Light & Directional Flashlight Cone (256x256)
    light_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    lpx = light_img.load()
    for y in range(256):
        dy = (y - 127.5) / 127.5
        for x in range(256):
            dx = (x - 127.5) / 127.5
            dist = (dx * dx + dy * dy) ** 0.5
            if dist < 1.0:
                a = int(255 * ((1.0 - dist) ** 2.0))
                lpx[x, y] = (255, 255, 255, a)
    save_img(light_img, "assets/effects/soft_radial_light.png")

    cone_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    cpx = cone_img.load()
    ox, oy = 32.0, 128.0
    max_len = 224.0
    half_angle = math.radians(28.0)
    for y in range(256):
        for x in range(256):
            dx = x - ox
            dy = y - oy
            dist = math.hypot(dx, dy)
            if dist <= 18.0:
                a = int(235 * (1.0 - (dist / 22.0) ** 2))
                cpx[x, y] = (255, 255, 255, max(0, min(255, a)))
            elif dx > 0.0 and dist < max_len:
                ang = abs(math.atan2(dy, dx))
                if ang < half_angle:
                    radial = (1.0 - dist / max_len) ** 1.4
                    angular = (1.0 - ang / half_angle) ** 1.3
                    cpx[x, y] = (255, 255, 255, max(0, min(255, int(255 * radial * angular))))
    save_img(cone_img, "assets/effects/flashlight_cone.png")

    # 18. Workshop Station
    ws_base = Image.new("RGBA", (64, 56), C["trans"])
    draw_soft_shadow(ws_base, [6, 38, 58, 50])
    ws = Image.new("RGBA", (64, 56), C["trans"])
    wsd = ImageDraw.Draw(ws)
    for lx in (10, 48):
        wsd.rectangle([lx, 24, lx + 6, 46], fill=C["steel_deep"])
    wsd.rectangle([12, 34, 52, 40], fill=C["rust_dark"])
    wsd.polygon([(6, 20), (16, 12), (58, 12), (48, 20)], fill=C["steel"])
    wsd.line([(16, 13), (56, 13)], fill=C["steel_shine"])
    wsd.rectangle([6, 20, 48, 26], fill=C["steel_dark"])
    wsd.rectangle([16, 13, 28, 19], fill=C["amber"])
    wsd.rectangle([34, 14, 46, 19], fill=C["steel_light"])
    ws = add_outline(ws)
    ws_base.alpha_composite(ws)
    save_img(ws_base, "assets/environment/props/workshop.png")

    # 19. Power Generator
    gen_base = Image.new("RGBA", (56, 48), C["trans"])
    draw_soft_shadow(gen_base, [8, 30, 48, 42])
    gn = Image.new("RGBA", (56, 48), C["trans"])
    gd = ImageDraw.Draw(gn)
    gd.rectangle([12, 16, 44, 37], fill=C["rust"])
    gd.rectangle([14, 18, 42, 24], fill=C["amber"])
    gd.rectangle([16, 26, 28, 35], fill=C["asphalt_deep"])
    gd.rectangle([31, 26, 40, 34], fill=C["steel"])
    gd.line([(10, 14), (46, 14)], fill=C["steel_shine"], width=2)
    gd.line([(10, 14), (10, 38)], fill=C["steel_dark"], width=2)
    gd.line([(46, 14), (46, 38)], fill=C["steel_dark"], width=2)
    gn = add_outline(gn)
    gen_base.alpha_composite(gn)
    save_img(gen_base, "assets/environment/props/generator.png")

    # 20. Rainwater Collector
    rc_base = Image.new("RGBA", (48, 56), C["trans"])
    draw_soft_shadow(rc_base, [10, 38, 38, 48])
    rc = Image.new("RGBA", (48, 56), C["trans"])
    rcd = ImageDraw.Draw(rc)
    rcd.rectangle([12, 16, 36, 44], fill=C["water_deep"])
    rcd.rectangle([14, 18, 34, 42], fill=C["steel_dark"])
    rcd.ellipse([12, 12, 36, 22], fill=C["water"])
    rcd.ellipse([15, 14, 33, 20], fill=C["water_light"])
    rcd.line([(19, 16), (26, 16)], fill=C["water_glint"])
    rcd.rectangle([12, 27, 36, 30], fill=C["steel"])
    rcd.rectangle([34, 36, 40, 39], fill=C["amber"])
    rc = add_outline(rc)
    rc_base.alpha_composite(rc)
    save_img(rc_base, "assets/environment/props/rain_collector.png")

    # 21. Blackridge Research Terminal
    rt_base = Image.new("RGBA", (56, 64), C["trans"])
    draw_soft_shadow(rt_base, [8, 44, 48, 56])
    rt = Image.new("RGBA", (56, 64), C["trans"])
    rtd = ImageDraw.Draw(rt)
    rtd.rectangle([12, 10, 44, 52], fill=C["asphalt_deep"])
    rtd.rectangle([14, 12, 42, 50], fill=C["steel_dark"])
    rtd.rectangle([17, 15, 39, 31], fill=C["ink"])
    rtd.rectangle([19, 17, 37, 29], fill=C["water"])
    rtd.line([(21, 20), (35, 20)], fill=C["cyan_glow"])
    rtd.line([(21, 24), (31, 24)], fill=C["ember"])
    rtd.rectangle([17, 35, 25, 40], fill=C["amber"])
    rtd.rectangle([28, 35, 39, 40], fill=C["crimson"])
    rt = add_outline(rt)
    rt_base.alpha_composite(rt)
    save_img(rt_base, "assets/environment/props/research_terminal.png")

    # 22. Spike Trap (56x36, base (28, 24))
    st_base = Image.new("RGBA", (56, 36), C["trans"])
    draw_soft_shadow(st_base, [8, 16, 48, 32])
    st = Image.new("RGBA", (56, 36), C["trans"])
    std = ImageDraw.Draw(st)
    std.polygon([(28, 14), (48, 23), (28, 31), (8, 23)], fill=C["wood_dark"])
    std.polygon([(28, 16), (44, 23), (28, 29), (12, 23)], fill=C["wood_mid"])
    for sx, sy in ((20, 21), (28, 18), (36, 21), (24, 25), (32, 25)):
        std.polygon([(sx - 2, sy + 2), (sx, sy - 9), (sx + 2, sy + 2)], fill=C["steel"])
        std.line([(sx, sy - 9), (sx, sy + 1)], fill=C["steel_shine"])
        std.point((sx, sy - 8), fill=C["crimson"])
    st = add_outline(st)
    st_base.alpha_composite(st)
    save_img(st_base, "assets/environment/props/spike_trap.png")

    # 23. Garden Plot Empty & Grown (64x44)
    gp_empty = Image.new("RGBA", (64, 44), C["trans"])
    draw_soft_shadow(gp_empty, [6, 16, 58, 39])
    gpe = Image.new("RGBA", (64, 44), C["trans"])
    gpd = ImageDraw.Draw(gpe)
    gpd.polygon([(32, 10), (56, 22), (32, 34), (8, 22)], fill=C["wood_mid"])
    gpd.polygon([(32, 13), (51, 22), (32, 31), (13, 22)], fill=C["dirt_deep"])
    for offset in (-5, 0, 5):
        gpd.line([(20 + offset, 22 + offset // 2), (44 + offset, 22 + offset // 2)], fill=C["dirt_dark"], width=2)
    gpe = add_outline(gpe)
    gp_empty.alpha_composite(gpe)
    save_img(gp_empty, "assets/environment/props/garden_plot_empty.png")

    gp_grown = gp_empty.copy()
    plants = Image.new("RGBA", (64, 44), C["trans"])
    pld = ImageDraw.Draw(plants)
    for px_c, py_c in ((24, 21), (32, 18), (40, 22), (32, 25)):
        pld.ellipse([px_c - 6, py_c - 6, px_c + 6, py_c + 2], fill=C["moss_dark"])
        pld.ellipse([px_c - 5, py_c - 7, px_c + 4, py_c], fill=C["sage"])
        pld.point((px_c - 1, py_c - 3), fill=C["crimson_bright"])
        pld.point((px_c + 2, py_c - 2), fill=C["crimson"])
    plants = add_outline(plants)
    gp_grown.alpha_composite(plants)
    save_img(gp_grown, "assets/environment/props/garden_plot_grown.png")

    # 24. Watchtower (80x128, base (40, 118))
    wt_base = Image.new("RGBA", (80, 128), C["trans"])
    draw_soft_shadow(wt_base, [14, 104, 66, 122])
    wt = Image.new("RGBA", (80, 128), C["trans"])
    wtd = ImageDraw.Draw(wt)
    # 4 tall timber stilts + X cross-braces
    for lx in (20, 54):
        wtd.rectangle([lx, 46, lx + 6, 116], fill=C["wood_deep"])
        wtd.rectangle([lx + 1, 47, lx + 4, 115], fill=C["wood_mid"])
    wtd.line([(23, 52), (57, 88)], fill=C["wood_dark"], width=4)
    wtd.line([(57, 52), (23, 88)], fill=C["wood_dark"], width=4)
    wtd.line([(23, 84), (57, 112)], fill=C["wood_dark"], width=4)
    wtd.line([(57, 84), (23, 112)], fill=C["wood_dark"], width=4)
    # Ladder rungs
    for ry in range(56, 114, 10):
        wtd.rectangle([34, ry, 46, ry + 2], fill=C["wood_light"])
    # Upper lookout platform + sandbag rail + rusted canopy
    wtd.rectangle([12, 42, 68, 50], fill=C["wood_light"])
    wtd.rectangle([14, 28, 66, 42], fill=C["wood_mid"])
    wtd.line([(15, 29), (65, 29)], fill=C["wood_rim"])
    wtd.polygon([(40, 8), (72, 24), (40, 32), (8, 24)], fill=C["rust"])
    wtd.polygon([(40, 10), (66, 23), (40, 29), (14, 23)], fill=C["rust_light"])
    # Hanging beacon lantern
    wtd.rectangle([38, 32, 42, 38], fill=C["ember"])
    wt = add_outline(wt)
    wt_base.alpha_composite(wt)
    save_img(wt_base, "assets/environment/props/watchtower.png")

    # 25. Locked Steel Vault / Safe (48x52)
    lv_base = Image.new("RGBA", (48, 52), C["trans"])
    draw_soft_shadow(lv_base, [6, 34, 42, 48])
    lv = Image.new("RGBA", (48, 52), C["trans"])
    lvd = ImageDraw.Draw(lv)
    lvd.polygon([(24, 10), (42, 18), (24, 26), (6, 18)], fill=C["steel_light"])
    lvd.polygon([(6, 18), (24, 26), (24, 44), (6, 36)], fill=C["steel"])
    lvd.polygon([(24, 26), (42, 18), (42, 36), (24, 44)], fill=C["steel_dark"])
    lvd.rectangle([11, 25, 19, 35], fill=C["asphalt_deep"])
    lvd.rectangle([13, 27, 17, 33], fill=C["amber"])  # Padlock
    lvd.rectangle([28, 26, 38, 30], fill=C["crimson"])  # Hazard stripe
    lv = add_outline(lv)
    lv_base.alpha_composite(lv)
    save_img(lv_base, "assets/environment/props/locked_vault.png")


def build_main_menu_backdrop() -> None:
    """Atmospheric 640x360 crisp pixel-art twilight apocalypse skyline (scaled cleanly to 1280x720)."""
    w, h = 640, 360
    img = Image.new("RGBA", (w, h), (14, 18, 24, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(777)

    # Twilight gradient sky (deep slate-blue -> dusky violet -> warm amber horizon)
    for y in range(h):
        t = y / float(h)
        if t < 0.52:
            k = t / 0.52
            r = int(16 + k * 28)
            g = int(22 + k * 24)
            b = int(34 + k * 30)
        elif t < 0.72:
            k = (t - 0.52) / 0.20
            r = int(44 + k * 76)
            g = int(46 + k * 34)
            b = int(64 - k * 14)
        else:
            k = (t - 0.72) / 0.28
            r = int(28 - k * 14)
            g = int(34 - k * 18)
            b = int(30 - k * 14)
        d.line([(0, y), (w, y)], fill=(r, g, b, 255))

    # Faint crescent moon & stars
    for _ in range(55):
        sx = rng.randint(10, w - 10)
        sy = rng.randint(8, 145)
        br = rng.randint(140, 220)
        d.point((sx, sy), fill=(br, br + 5, min(255, br + 15), 255))
    d.ellipse([488, 36, 526, 74], fill=(228, 224, 206, 255))
    d.ellipse([498, 32, 534, 68], fill=(24, 30, 44, 255))

    # Distant ruined Ashford City skyline silhouette
    x = 0
    while x < w:
        bw = rng.randint(18, 44)
        bh = rng.randint(40, 125)
        top = 248 - bh
        d.rectangle([x, top, x + bw, 252], fill=(24, 28, 34, 255))
        # Jagged ruined roofs & faint glowing windows
        d.polygon([(x, top), (x + bw // 2, top - rng.randint(0, 10)), (x + bw, top + rng.randint(0, 8))], fill=(24, 28, 34, 255))
        for wy in range(top + 10, 236, 10):
            for wx in range(x + 4, x + bw - 5, 7):
                if rng.random() < 0.11:
                    d.rectangle([wx, wy, wx + 2, wy + 3], fill=(210, 142, 66, 200))
        x += bw - 3

    # Midground rolling pine ridge
    for tx in range(-10, w + 20, 18):
        th = rng.randint(36, 74)
        d.polygon([(tx, 265 - th), (tx - 16, 272), (tx + 16, 272)], fill=(20, 32, 24, 255))

    # Foreground safehouse silhouette on right with warm lit window & chimney smoke
    d.rectangle([420, 210, 550, 290], fill=(18, 22, 24, 255))
    d.polygon([(408, 214), (485, 174), (562, 214)], fill=(26, 24, 24, 255))
    d.rectangle([514, 172, 528, 205], fill=(18, 20, 22, 255))
    # Warm glowing safehouse window
    d.rectangle([456, 234, 488, 262], fill=(238, 172, 74, 255))
    d.line([(472, 234), (472, 262)], fill=(28, 22, 18, 255), width=2)
    d.line([(456, 248), (488, 248)], fill=(28, 22, 18, 255), width=2)
    # Warm campfire glow outside farmhouse
    d.ellipse([362, 268, 418, 304], fill=(196, 118, 46, 70))
    d.polygon([(390, 270), (382, 288), (398, 288)], fill=(240, 168, 72, 255))

    # Foreground dark ground & road edge
    d.polygon([(0, 278), (w, 268), (w, h), (0, h)], fill=(14, 18, 17, 255))
    d.polygon([(140, 360), (295, 274), (355, 274), (275, 360)], fill=(32, 36, 40, 255))

    save_img(img, "assets/ui/main_menu_bg.png")


def build_item_icons() -> None:
    """All 42 crisp 32x32 pixel inventory icons."""

    def make_icon(name: str, draw_fn) -> None:
        img = Image.new("RGBA", (32, 32), C["trans"])
        draw_fn(ImageDraw.Draw(img))
        img = add_outline(img)
        save_img(img, f"assets/items/{name}.png")

    def d_wood(d):
        for ox, oy in ((4, 15), (10, 18), (7, 10)):
            d.polygon([(ox, oy + 5), (ox + 12, oy - 2), (ox + 16, oy + 1), (ox + 4, oy + 8)], fill=C["wood_mid"])
            d.polygon([(ox, oy + 5), (ox + 12, oy - 2), (ox + 14, oy - 1), (ox + 2, oy + 6)], fill=C["wood_rim"])
            d.ellipse([ox, oy + 4, ox + 5, oy + 9], fill=C["amber"])
            d.point((ox + 2, oy + 6), fill=C["wood_deep"])

    def d_stone(d):
        d.polygon([(6, 22), (8, 12), (17, 8), (25, 13), (26, 22), (16, 25)], fill=C["asphalt_deep"])
        d.polygon([(8, 21), (10, 12), (17, 9), (21, 15), (15, 22)], fill=C["asphalt"])
        d.polygon([(11, 12), (17, 9), (20, 13), (14, 15)], fill=C["concrete_light"])

    def d_cloth(d):
        d.polygon([(6, 20), (14, 10), (26, 13), (22, 24), (10, 25)], fill=C["cloth_dark"])
        d.polygon([(8, 18), (15, 11), (24, 14), (20, 22)], fill=C["cloth"])
        d.line([(12, 16), (20, 18)], fill=C["cloth_dark"])

    def d_fiber(d):
        for dx, col in ((-4, C["pine_mid"]), (0, C["moss"]), (4, C["sage"])):
            d.line([(16 + dx, 25), (14 + dx, 14), (18 + dx, 7)], fill=col, width=2)
        d.rectangle([10, 16, 22, 19], fill=C["amber"])

    def d_scrap(d):
        d.polygon([(6, 20), (20, 8), (25, 12), (11, 24)], fill=C["steel"])
        d.polygon([(8, 12), (24, 20), (21, 25), (6, 17)], fill=C["steel_dark"])
        d.rectangle([14, 14, 18, 18], fill=C["rust"])
        d.point((21, 11), fill=C["steel_shine"])

    def d_canned(d):
        d.rectangle([9, 8, 23, 25], fill=C["steel"])
        d.rectangle([9, 12, 23, 22], fill=C["rust"])
        d.rectangle([12, 14, 20, 20], fill=C["amber"])
        d.ellipse([9, 6, 23, 11], fill=C["steel_shine"])
        d.ellipse([9, 23, 23, 27], fill=C["steel_dark"])

    def d_water(d):
        d.rectangle([13, 5, 19, 9], fill=C["water_light"])
        d.rectangle([11, 10, 21, 26], fill=C["water"])
        d.rectangle([12, 12, 15, 24], fill=C["water_glint"])
        d.rectangle([11, 16, 21, 20], fill=C["bone"])

    def d_bandage(d):
        d.ellipse([6, 12, 18, 24], fill=C["cloth_dark"])
        d.polygon([(12, 12), (25, 10), (26, 20), (14, 24)], fill=C["cloth"])
        d.ellipse([8, 14, 14, 21], fill=C["bone"])
        d.line([(16, 15), (22, 14)], fill=C["crimson"], width=2)
        d.line([(19, 12), (19, 17)], fill=C["crimson"], width=2)

    def d_spear(d):
        d.line([(6, 26), (22, 10)], fill=C["wood_mid"], width=3)
        d.line([(7, 25), (21, 11)], fill=C["wood_rim"], width=1)
        d.polygon([(19, 11), (27, 5), (23, 14)], fill=C["steel_shine"])
        d.rectangle([18, 11, 21, 14], fill=C["amber"])

    def d_axe(d):
        d.line([(7, 26), (21, 11)], fill=C["wood_mid"], width=3)
        d.polygon([(15, 11), (23, 6), (26, 14), (19, 17)], fill=C["steel"])
        d.polygon([(21, 7), (25, 13), (23, 15), (19, 9)], fill=C["steel_shine"])
        d.rectangle([17, 12, 20, 15], fill=C["rust"])

    def d_campfire(d):
        for sx, sy in ((7, 22), (12, 24), (19, 24), (24, 22)):
            d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=C["asphalt"])
        d.line([(9, 22), (23, 18)], fill=C["wood_mid"], width=3)
        d.line([(9, 18), (23, 22)], fill=C["wood_dark"], width=3)
        d.polygon([(16, 6), (11, 19), (21, 19)], fill=C["crimson"])
        d.polygon([(16, 10), (13, 19), (19, 19)], fill=C["amber"])
        d.polygon([(16, 13), (14, 18), (18, 18)], fill=C["flame_white"])

    def d_crate_icon(d):
        d.polygon([(16, 7), (26, 12), (16, 17), (6, 12)], fill=C["wood_light"])
        d.polygon([(6, 12), (16, 17), (16, 26), (6, 21)], fill=C["wood_mid"])
        d.polygon([(16, 17), (26, 12), (26, 21), (16, 26)], fill=C["wood_dark"])
        d.line([(8, 14), (14, 24)], fill=C["wood_deep"], width=2)

    def d_berries(d):
        d.polygon([(8, 14), (16, 7), (24, 14), (16, 19)], fill=C["moss"])
        for bx, by in ((11, 18), (17, 16), (21, 20), (14, 23), (19, 24)):
            d.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=C["crimson"])
            d.point((bx - 1, by - 1), fill=C["ember"])

    def d_antibiotics(d):
        d.rectangle([11, 6, 21, 10], fill=C["bone"])
        d.rectangle([9, 10, 23, 26], fill=C["amber"])
        d.rectangle([10, 13, 22, 22], fill=C["bone"])
        d.line([(13, 17), (19, 17)], fill=C["crimson"], width=2)
        d.line([(16, 14), (16, 20)], fill=C["crimson"], width=2)

    def d_barricade(d):
        d.rectangle([6, 8, 10, 26], fill=C["wood_deep"])
        d.rectangle([22, 8, 26, 26], fill=C["wood_deep"])
        for y in (10, 16, 22):
            d.rectangle([4, y, 28, y + 3], fill=C["wood_mid"])
            d.line([(5, y), (27, y)], fill=C["wood_rim"])
        d.rectangle([8, 11, 10, 13], fill=C["steel_shine"])
        d.rectangle([22, 17, 24, 19], fill=C["steel_shine"])

    def d_workbench_icon(d):
        d.rectangle([7, 16, 10, 26], fill=C["wood_deep"])
        d.rectangle([22, 16, 25, 26], fill=C["wood_deep"])
        d.rectangle([5, 11, 27, 16], fill=C["wood_light"])
        d.rectangle([5, 14, 27, 17], fill=C["wood_mid"])
        d.rectangle([19, 8, 25, 12], fill=C["steel"])
        d.rectangle([9, 9, 15, 11], fill=C["rust"])

    def d_medkit(d):
        d.rectangle([12, 6, 20, 9], fill=C["steel_dark"])
        d.rectangle([6, 9, 26, 25], fill=C["bone"])
        d.rectangle([7, 10, 25, 24], fill=C["cloth"])
        d.rectangle([14, 12, 18, 22], fill=C["crimson"])
        d.rectangle([11, 15, 21, 19], fill=C["crimson"])

    def d_flashlight(d):
        d.polygon([(7, 21), (19, 9), (23, 13), (11, 25)], fill=C["steel_dark"])
        d.polygon([(8, 20), (18, 10), (20, 12), (10, 22)], fill=C["steel"])
        d.polygon([(18, 8), (24, 6), (26, 12), (22, 14)], fill=C["amber"])
        d.polygon([(21, 7), (25, 11), (23, 13), (19, 9)], fill=C["flame_white"])
        d.rectangle([13, 15, 15, 17], fill=C["crimson"])

    def d_pistol(d):
        d.rectangle([7, 10, 25, 16], fill=C["steel"])
        d.rectangle([8, 11, 24, 13], fill=C["steel_shine"])
        d.polygon([(9, 16), (15, 16), (13, 26), (7, 25)], fill=C["asphalt_deep"])
        d.rectangle([14, 16, 19, 20], fill=C["steel_dark"])

    def d_ammo(d):
        for bx in (8, 14, 20):
            d.rectangle([bx, 12, bx + 4, 24], fill=C["amber"])
            d.rectangle([bx + 1, 8, bx + 3, 12], fill=C["rust"])
            d.rectangle([bx, 23, bx + 4, 25], fill=C["ember"])

    def d_fuel(d):
        d.rectangle([8, 10, 24, 26], fill=C["crimson"])
        d.rectangle([10, 12, 22, 24], fill=C["rust"])
        d.rectangle([12, 6, 20, 10], fill=C["steel"])
        d.line([(12, 15), (20, 21)], fill=C["amber"], width=2)
        d.line([(20, 15), (12, 21)], fill=C["amber"], width=2)

    def d_electronics(d):
        d.rectangle([6, 8, 26, 24], fill=C["pine_mid"])
        d.rectangle([8, 10, 24, 22], fill=C["moss"])
        d.rectangle([11, 12, 19, 19], fill=C["ink"])
        for px_c in (9, 14, 20, 23):
            d.point((px_c, 11), fill=C["ember"])
            d.point((px_c, 21), fill=C["ember"])

    def d_backpack(d):
        d.rectangle([8, 8, 24, 26], fill=C["pack_dark"])
        d.rectangle([10, 10, 22, 24], fill=C["pack"])
        d.rectangle([10, 17, 22, 24], fill=C["wood_dark"])
        d.rectangle([14, 15, 18, 18], fill=C["ember"])
        d.rectangle([12, 6, 20, 9], fill=C["wood_deep"])

    def d_vest(d):
        d.polygon([(8, 8), (13, 8), (16, 12), (19, 8), (24, 8), (25, 25), (7, 25)], fill=C["asphalt_deep"])
        d.rectangle([10, 13, 22, 23], fill=C["steel_dark"])
        d.rectangle([11, 17, 15, 22], fill=C["jacket_dark"])
        d.rectangle([17, 17, 21, 22], fill=C["jacket_dark"])

    def d_workshop_icon(d):
        d.rectangle([5, 11, 27, 17], fill=C["steel"])
        d.rectangle([7, 17, 11, 26], fill=C["steel_dark"])
        d.rectangle([21, 17, 25, 26], fill=C["steel_dark"])
        d.rectangle([10, 7, 22, 12], fill=C["amber"])

    def d_gen_icon(d):
        d.rectangle([7, 11, 25, 25], fill=C["rust"])
        d.rectangle([9, 13, 23, 17], fill=C["amber"])
        d.rectangle([11, 18, 21, 23], fill=C["steel"])

    def d_rain_icon(d):
        d.rectangle([9, 10, 23, 26], fill=C["steel_dark"])
        d.ellipse([9, 7, 23, 13], fill=C["water_light"])
        d.rectangle([9, 18, 23, 20], fill=C["steel"])

    # --- Milestone 9 New Item Icons ---
    def d_crossbow(d):
        d.line([(7, 24), (24, 9)], fill=C["wood_mid"], width=3)
        d.arc([8, 6, 26, 22], 210, 35, fill=C["steel_light"], width=2)
        d.line([(12, 12), (24, 20)], fill=C["bone"], width=1)
        d.polygon([(22, 8), (27, 6), (25, 12)], fill=C["steel_shine"])

    def d_bolt(d):
        for off in (-3, 0, 3):
            d.line([(8 + off, 24), (22 + off, 10)], fill=C["wood_light"], width=2)
            d.point((23 + off, 9), fill=C["steel_shine"])
            d.point((8 + off, 24), fill=C["crimson"])

    def d_shotgun(d):
        d.line([(5, 23), (27, 10)], fill=C["steel_dark"], width=4)
        d.line([(6, 22), (26, 10)], fill=C["steel_light"], width=1)
        d.polygon([(5, 23), (12, 19), (10, 26), (4, 26)], fill=C["wood_mid"])
        d.rectangle([14, 15, 20, 18], fill=C["wood_dark"])

    def d_shell(d):
        for bx in (8, 16):
            d.rectangle([bx, 11, bx + 6, 21], fill=C["crimson"])
            d.rectangle([bx + 1, 12, bx + 2, 20], fill=C["crimson_bright"])
            d.rectangle([bx, 21, bx + 6, 26], fill=C["amber"])

    def d_crowbar(d):
        d.line([(8, 24), (22, 10)], fill=C["crimson"], width=3)
        d.line([(20, 10), (26, 10), (26, 14)], fill=C["steel_shine"], width=2)
        d.line([(6, 25), (10, 25)], fill=C["steel_light"], width=2)

    def d_lockpick(d):
        d.line([(7, 24), (21, 10)], fill=C["steel_light"], width=2)
        d.line([(21, 10), (24, 8), (25, 11)], fill=C["steel_shine"], width=2)
        d.line([(10, 25), (23, 14)], fill=C["amber"], width=2)

    def d_flare(d):
        d.rectangle([12, 11, 20, 26], fill=C["crimson"])
        d.rectangle([13, 15, 19, 20], fill=C["bone"])
        d.ellipse([11, 5, 21, 13], fill=C["crimson_bright"])
        d.ellipse([13, 7, 19, 11], fill=C["flame_white"])

    def d_raw_meat(d):
        d.ellipse([7, 10, 25, 24], fill=C["crimson"])
        d.ellipse([9, 12, 22, 21], fill=C["crimson_bright"])
        d.ellipse([13, 14, 18, 19], fill=C["bone"])

    def d_cooked_venison(d):
        d.ellipse([7, 10, 25, 24], fill=C["wood_dark"])
        d.ellipse([9, 12, 23, 22], fill=C["rust"])
        d.line([(12, 14), (16, 20)], fill=C["wood_deep"], width=2)
        d.line([(17, 13), (21, 19)], fill=C["wood_deep"], width=2)
        d.point((14, 12), fill=C["ember"])

    def d_hot_stew(d):
        d.ellipse([6, 13, 26, 26], fill=C["steel_dark"])
        d.ellipse([8, 12, 24, 19], fill=C["rust_light"])
        d.point((13, 15), fill=C["sage"])
        d.point((18, 16), fill=C["ember"])
        d.line([(12, 10), (13, 6)], fill=C["bone"])
        d.line([(18, 10), (19, 6)], fill=C["bone"])

    def d_herbal_tea(d):
        d.rectangle([9, 12, 22, 25], fill=C["cloth"])
        d.ellipse([21, 15, 26, 22], fill=C["cloth_dark"])
        d.rectangle([11, 13, 20, 16], fill=C["sage"])
        d.line([(14, 10), (15, 6)], fill=C["bone"])
        d.line([(18, 10), (17, 7)], fill=C["bone"])

    def d_spike_trap_kit(d):
        d.rectangle([6, 19, 26, 25], fill=C["wood_mid"])
        for sx in (10, 16, 22):
            d.polygon([(sx - 2, 19), (sx, 9), (sx + 2, 19)], fill=C["steel_shine"])

    def d_garden_plot_kit(d):
        d.rectangle([6, 17, 26, 25], fill=C["wood_mid"])
        d.rectangle([8, 18, 24, 23], fill=C["dirt_deep"])
        d.ellipse([10, 9, 17, 17], fill=C["sage"])
        d.ellipse([16, 10, 23, 18], fill=C["moss"])
        d.point((13, 12), fill=C["crimson_bright"])

    def d_watchtower_kit(d):
        d.line([(9, 26), (13, 12)], fill=C["wood_dark"], width=2)
        d.line([(23, 26), (19, 12)], fill=C["wood_dark"], width=2)
        d.rectangle([9, 12, 23, 16], fill=C["wood_light"])
        d.polygon([(16, 5), (25, 11), (7, 11)], fill=C["rust"])

    def d_repair_kit(d):
        d.rectangle([6, 11, 26, 25], fill=C["rust_dark"])
        d.rectangle([8, 13, 24, 23], fill=C["rust"])
        d.rectangle([12, 7, 20, 11], fill=C["steel"])
        d.line([(11, 18), (21, 18)], fill=C["steel_shine"], width=2)
        d.rectangle([14, 15, 18, 21], fill=C["amber"])

    items = [
        ("wood", d_wood),
        ("stone", d_stone),
        ("cloth", d_cloth),
        ("fiber", d_fiber),
        ("scrap_metal", d_scrap),
        ("canned_food", d_canned),
        ("water_bottle", d_water),
        ("bandage", d_bandage),
        ("wooden_spear", d_spear),
        ("improvised_axe", d_axe),
        ("campfire_kit", d_campfire),
        ("storage_crate_kit", d_crate_icon),
        ("wild_berries", d_berries),
        ("antibiotics", d_antibiotics),
        ("wooden_barricade_kit", d_barricade),
        ("workbench_kit", d_workbench_icon),
        ("medkit", d_medkit),
        ("flashlight", d_flashlight),
        ("service_pistol", d_pistol),
        ("ammo_9mm", d_ammo),
        ("fuel_can", d_fuel),
        ("electronics", d_electronics),
        ("field_backpack", d_backpack),
        ("tactical_vest", d_vest),
        ("workshop_kit", d_workshop_icon),
        ("generator_kit", d_gen_icon),
        ("rain_collector_kit", d_rain_icon),
        ("crossbow", d_crossbow),
        ("crossbow_bolt", d_bolt),
        ("shotgun", d_shotgun),
        ("shotgun_shell", d_shell),
        ("crowbar", d_crowbar),
        ("lockpick", d_lockpick),
        ("noise_flare", d_flare),
        ("raw_meat", d_raw_meat),
        ("cooked_venison", d_cooked_venison),
        ("hot_stew", d_hot_stew),
        ("herbal_tea", d_herbal_tea),
        ("spike_trap_kit", d_spike_trap_kit),
        ("garden_plot_kit", d_garden_plot_kit),
        ("watchtower_kit", d_watchtower_kit),
        ("repair_kit", d_repair_kit),
    ]
    for name, fn in items:
        make_icon(name, fn)


def main() -> None:
    build_tileset()
    build_character("player", "assets/characters/player/player_placeholder.png")
    build_character("zombie", "assets/characters/zombies/zombie_placeholder.png")
    build_character("npc_medic", "assets/characters/npc_medic.png")
    build_character("npc_mechanic", "assets/characters/npc_mechanic.png")
    build_wildlife_deer()
    build_props()
    build_main_menu_backdrop()
    build_item_icons()
    print("Generated DEAD HORIZON v3.0 premium pixel-art assets successfully.")


if __name__ == "__main__":
    main()
