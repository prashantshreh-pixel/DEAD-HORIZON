"""
DEAD HORIZON — Cohesive 32-Bit Pixel-Art Starter Asset Generator
Generates exact-spec isometric tiles, characters, props, and 32x32 item icons
strictly using the "Overgrown Twilight" palette defined in docs/VISUAL_IDENTITY.md.
"""

import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Official "Overgrown Twilight" Palette
C = {
    "trans": (0, 0, 0, 0),
    "ink": (27, 31, 35, 255),          # #1B1F23
    "shadow": (18, 22, 26, 115),       # Semi-transparent ground shadow
    "pine_dark": (34, 51, 36, 255),
    "pine_mid": (42, 61, 44, 255),     # #2A3D2C
    "moss": (73, 101, 65, 255),        # #496541
    "moss_dark": (56, 79, 50, 255),
    "sage": (116, 139, 87, 255),       # #748B57
    "dirt_dark": (78, 61, 46, 255),
    "dirt_mid": (104, 83, 62, 255),
    "dirt_light": (128, 106, 80, 255),
    "asphalt_dark": (62, 66, 70, 255),
    "asphalt": (82, 87, 91, 255),      # #52575B
    "asphalt_light": (104, 110, 115, 255),
    "concrete": (122, 128, 132, 255),  # #7A8084
    "concrete_light": (148, 154, 158, 255),
    "wood_dark": (76, 54, 38, 255),
    "wood_mid": (110, 80, 56, 255),    # #6E5038
    "wood_light": (146, 110, 78, 255),
    "rust_dark": (98, 48, 30, 255),
    "rust": (138, 69, 42, 255),        # #8A452A
    "amber": (201, 136, 66, 255),      # #C98842
    "ember": (235, 178, 88, 255),
    "water_dark": (48, 86, 114, 255),
    "water": (72, 130, 168, 255),      # #4882A8
    "water_light": (122, 176, 208, 255),
    "cloth_dark": (152, 146, 136, 255),
    "cloth": (196, 190, 178, 255),
    "bone": (226, 221, 211, 255),      # #E2DDD3
    "skin_dark": (166, 124, 96, 255),
    "skin": (204, 158, 126, 255),
    "hair": (68, 48, 36, 255),
    "jacket_dark": (68, 78, 54, 255),
    "jacket": (92, 106, 72, 255),
    "jeans_dark": (44, 62, 84, 255),
    "jeans": (62, 86, 114, 255),
    "pack_dark": (94, 68, 44, 255),
    "pack": (126, 94, 60, 255),
    "zom_skin_dark": (92, 110, 80, 255),
    "zom_skin": (124, 142, 107, 255),  # #7C8E6B
    "zom_shirt_dark": (54, 68, 72, 255),
    "zom_shirt": (76, 94, 98, 255),
    "crimson": (184, 59, 59, 255),     # #B83B3B
    "steel_dark": (70, 78, 84, 255),
    "steel": (118, 128, 136, 255),
    "steel_light": (168, 178, 186, 255),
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


def in_iso_diamond(x: int, y: int, w: int = 64, h: int = 32) -> bool:
    cx = (w - 1) / 2.0
    cy = (h - 1) / 2.0
    return abs(x - cx) / (w / 2.0) + abs(y - cy) / (h / 2.0) <= 1.0


def build_tileset() -> None:
    """256x64 atlas of 8 exact 64x32 isometric 2:1 ground tiles."""
    atlas = Image.new("RGBA", (256, 64), C["trans"])
    rng = random.Random(42)

    def draw_tile(col: int, row: int, kind: str) -> None:
        tile = Image.new("RGBA", (64, 32), C["trans"])
        px = tile.load()
        for y in range(32):
            for x in range(64):
                if not in_iso_diamond(x, y):
                    continue
                r = rng.random()
                if kind == "grass":
                    col_v = C["moss"] if r < 0.72 else (C["moss_dark"] if r < 0.88 else C["sage"])
                elif kind == "overgrown":
                    col_v = C["moss_dark"] if r < 0.45 else (C["moss"] if r < 0.80 else C["sage"])
                elif kind == "dirt":
                    col_v = C["dirt_mid"] if r < 0.65 else (C["dirt_dark"] if r < 0.85 else C["dirt_light"])
                elif kind == "asphalt":
                    col_v = C["asphalt"] if r < 0.75 else (C["asphalt_dark"] if r < 0.90 else C["asphalt_light"])
                elif kind == "wood_floor":
                    seam = (x + y * 2) % 8 == 0
                    col_v = C["wood_dark"] if seam else (C["wood_mid"] if r < 0.8 else C["wood_light"])
                elif kind == "concrete":
                    edge = abs(x - 31.5) / 32.0 + abs(y - 15.5) / 16.0 > 0.88
                    col_v = C["asphalt_dark"] if edge else (C["concrete"] if r < 0.8 else C["concrete_light"])
                elif kind == "forest_moss":
                    col_v = C["pine_mid"] if r < 0.58 else (C["pine_dark"] if r < 0.82 else C["moss"])
                elif kind == "puddle":
                    dist = ((x - 32) / 18.0) ** 2 + ((y - 16) / 8.5) ** 2
                    if dist < 0.75:
                        col_v = C["water"] if r < 0.8 else C["water_light"]
                    elif dist < 1.0:
                        col_v = C["water_dark"]
                    else:
                        col_v = C["dirt_dark"] if r < 0.7 else C["dirt_mid"]
                else:
                    col_v = C["moss"]
                px[x, y] = col_v

        # Tile-specific handcrafted pixel details
        d = ImageDraw.Draw(tile)
        if kind == "overgrown":
            for tx, ty in ((20, 14), (34, 10), (42, 18), (28, 22)):
                d.line([(tx, ty), (tx, ty - 3)], fill=C["sage"])
                d.point((tx + 1, ty - 2), fill=C["pine_dark"])
        elif kind == "asphalt":
            # Cracks + weeds growing through cracks
            d.line([(18, 15), (26, 17), (33, 14), (44, 18)], fill=C["ink"])
            d.line([(33, 14), (36, 21)], fill=C["ink"])
            for wx, wy in ((25, 16), (34, 15), (35, 20)):
                d.point((wx, wy), fill=C["moss"])
                d.point((wx, wy - 1), fill=C["sage"])
        elif kind == "dirt":
            for sx, sy in ((24, 13), (38, 19), (30, 17)):
                d.rectangle([sx, sy, sx + 1, sy + 1], fill=C["asphalt_light"])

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


def build_character(is_zombie: bool, rel_path: str) -> None:
    """64x96 character sprite with feet centered at (32, 88)."""
    base = Image.new("RGBA", (64, 96), C["trans"])
    d = ImageDraw.Draw(base)

    # Body sprite drawn on separate layer so shadow does not get outlined
    body = Image.new("RGBA", (64, 96), C["trans"])
    bd = ImageDraw.Draw(body)

    if not is_zombie:
        # Backpack behind torso
        bd.rectangle([20, 42, 27, 62], fill=C["pack_dark"])
        bd.rectangle([21, 43, 25, 59], fill=C["pack"])
        # Boots & Legs
        bd.rectangle([26, 78, 31, 87], fill=C["wood_dark"])
        bd.rectangle([33, 79, 38, 88], fill=C["wood_dark"])
        bd.rectangle([26, 62, 31, 79], fill=C["jeans_dark"])
        bd.rectangle([27, 63, 30, 77], fill=C["jeans"])
        bd.rectangle([33, 62, 38, 80], fill=C["jeans_dark"])
        bd.rectangle([34, 63, 37, 78], fill=C["jeans"])
        # Jacket Torso
        bd.rectangle([24, 41, 40, 63], fill=C["jacket_dark"])
        bd.rectangle([25, 42, 38, 61], fill=C["jacket"])
        bd.rectangle([30, 43, 34, 61], fill=C["bone"])  # Inner shirt strip
        # Arms
        bd.rectangle([21, 44, 25, 60], fill=C["jacket_dark"])
        bd.rectangle([39, 44, 43, 60], fill=C["jacket"])
        bd.rectangle([21, 60, 24, 64], fill=C["skin_dark"])
        bd.rectangle([40, 60, 43, 64], fill=C["skin"])
        # Head & Beard
        bd.rectangle([26, 25, 38, 40], fill=C["skin"])
        bd.rectangle([27, 35, 37, 40], fill=C["hair"])  # Short beard
        bd.rectangle([26, 24, 38, 30], fill=C["hair"])  # Hair
        bd.point((29, 32), fill=C["ink"])
        bd.point((35, 32), fill=C["ink"])
    else:
        # Hunched Walker silhouette
        bd.rectangle([25, 79, 30, 88], fill=C["zom_skin_dark"])
        bd.rectangle([34, 78, 39, 87], fill=C["zom_skin_dark"])
        bd.rectangle([25, 62, 30, 80], fill=C["asphalt_dark"])
        bd.rectangle([34, 62, 39, 79], fill=C["asphalt_dark"])
        # Tattered torso leaned slightly forward
        bd.rectangle([24, 42, 41, 63], fill=C["zom_shirt_dark"])
        bd.rectangle([26, 43, 39, 60], fill=C["zom_shirt"])
        # Blood stain on chest
        bd.rectangle([30, 48, 35, 54], fill=C["crimson"])
        # Outstretched arms
        bd.rectangle([19, 46, 25, 64], fill=C["zom_shirt_dark"])
        bd.rectangle([18, 63, 23, 69], fill=C["zom_skin"])
        bd.rectangle([40, 47, 45, 65], fill=C["zom_shirt"])
        bd.rectangle([41, 64, 46, 70], fill=C["zom_skin"])
        # Head tilted
        bd.rectangle([27, 27, 39, 42], fill=C["zom_skin"])
        bd.rectangle([27, 27, 39, 31], fill=C["zom_skin_dark"])
        bd.rectangle([30, 34, 31, 35], fill=C["ink"])
        bd.rectangle([35, 34, 36, 35], fill=C["ink"])
        bd.rectangle([32, 38, 35, 40], fill=C["crimson"])

    body = add_outline(body)
    # Draw subtle ground contact shadow first
    d.ellipse([20, 83, 44, 92], fill=C["shadow"])
    base.alpha_composite(body)
    save_img(base, rel_path)


def build_props() -> None:
    # 1. Pine Tree (96x128, trunk base at (48, 118))
    tree_base = Image.new("RGBA", (96, 128), C["trans"])
    sd = ImageDraw.Draw(tree_base)
    sd.ellipse([26, 108, 70, 124], fill=C["shadow"])

    tree = Image.new("RGBA", (96, 128), C["trans"])
    td = ImageDraw.Draw(tree)
    # Trunk
    td.rectangle([42, 92, 54, 118], fill=C["wood_dark"])
    td.rectangle([44, 92, 50, 117], fill=C["wood_mid"])
    # 4 Layered Pine Tiers
    tiers = [
        (48, 14, 18, 36),
        (48, 30, 26, 56),
        (48, 48, 34, 78),
        (48, 66, 40, 98),
    ]
    for cx, top_y, half_w, bot_y in tiers:
        td.polygon([(cx, top_y), (cx - half_w, bot_y), (cx + half_w, bot_y)], fill=C["pine_dark"])
        td.polygon([(cx, top_y + 2), (cx - half_w + 4, bot_y - 2), (cx + 2, bot_y - 2)], fill=C["pine_mid"])
        td.polygon([(cx, top_y + 3), (cx - half_w + 10, bot_y - 6), (cx - 2, bot_y - 6)], fill=C["moss"])
        td.polygon([(cx - 1, top_y + 4), (cx - half_w + 16, bot_y - 12), (cx - 6, bot_y - 12)], fill=C["sage"])

    tree = add_outline(tree)
    tree_base.alpha_composite(tree)
    save_img(tree_base, "assets/environment/props/pine_tree.png")

    # 2. Rock Cluster (64x48, base (32, 38))
    rock_base = Image.new("RGBA", (64, 48), C["trans"])
    ImageDraw.Draw(rock_base).ellipse([10, 30, 54, 44], fill=C["shadow"])
    rock = Image.new("RGBA", (64, 48), C["trans"])
    rd = ImageDraw.Draw(rock)
    rd.polygon([(14, 36), (18, 18), (32, 12), (46, 20), (50, 36), (34, 40)], fill=C["asphalt_dark"])
    rd.polygon([(16, 34), (20, 19), (32, 14), (39, 22), (32, 36)], fill=C["asphalt"])
    rd.polygon([(20, 20), (31, 14), (36, 20), (26, 24)], fill=C["concrete"])
    rd.polygon([(38, 36), (42, 26), (52, 28), (54, 37), (44, 39)], fill=C["asphalt"])
    rd.polygon([(42, 27), (48, 28), (45, 32)], fill=C["concrete_light"])
    rock = add_outline(rock)
    rock_base.alpha_composite(rock)
    save_img(rock_base, "assets/environment/props/rock_cluster.png")

    # 3. Isometric Loot Crate (48x48, base (24, 38))
    crate_base = Image.new("RGBA", (48, 48), C["trans"])
    ImageDraw.Draw(crate_base).polygon([(24, 28), (44, 37), (24, 45), (4, 37)], fill=C["shadow"])
    crate = Image.new("RGBA", (48, 48), C["trans"])
    cd = ImageDraw.Draw(crate)
    # Top diamond
    cd.polygon([(24, 10), (40, 18), (24, 26), (8, 18)], fill=C["wood_light"])
    # Left face
    cd.polygon([(8, 18), (24, 26), (24, 40), (8, 32)], fill=C["wood_mid"])
    # Right face
    cd.polygon([(24, 26), (40, 18), (40, 32), (24, 40)], fill=C["wood_dark"])
    # Cross brace & iron corners
    cd.line([(10, 21), (22, 37)], fill=C["wood_dark"], width=2)
    cd.line([(26, 37), (38, 21)], fill=C["ink"], width=2)
    cd.line([(24, 26), (24, 40)], fill=C["ink"])
    cd.rectangle([22, 16, 26, 20], fill=C["steel"])
    crate = add_outline(crate)
    crate_base.alpha_composite(crate)
    save_img(crate_base, "assets/environment/props/loot_crate.png")

    # 4. Wooden Door (32x64)
    door = Image.new("RGBA", (32, 64), C["trans"])
    dd = ImageDraw.Draw(door)
    dd.rectangle([4, 6, 28, 60], fill=C["wood_dark"])
    dd.rectangle([6, 8, 26, 58], fill=C["wood_mid"])
    for x in (11, 16, 21):
        dd.line([(x, 8), (x, 58)], fill=C["wood_dark"])
    dd.rectangle([6, 18, 26, 22], fill=C["wood_light"])
    dd.rectangle([6, 44, 26, 48], fill=C["wood_light"])
    dd.rectangle([21, 32, 24, 36], fill=C["amber"])
    door = add_outline(door)
    save_img(door, "assets/environment/props/wooden_door.png")

    # 5. Abandoned House Wall Segment (64x80)
    wall = Image.new("RGBA", (64, 80), C["trans"])
    wd = ImageDraw.Draw(wall)
    wd.rectangle([2, 10, 62, 78], fill=C["asphalt"])
    for y in range(14, 78, 6):
        wd.line([(2, y), (62, y)], fill=C["asphalt_dark"])
        wd.line([(2, y + 1), (62, y + 1)], fill=C["concrete"])
    # Weathered trim & boarded window accent
    wd.rectangle([18, 24, 46, 50], fill=C["ink"])
    wd.rectangle([20, 26, 44, 48], fill=(38, 46, 54, 255))
    wd.polygon([(16, 30), (48, 34), (48, 39), (16, 35)], fill=C["wood_mid"])
    wd.polygon([(16, 42), (48, 38), (48, 43), (16, 47)], fill=C["wood_dark"])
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
            rib = (x - y * 2) % 6 == 0
            r = rng.random()
            if rib:
                rpx[x, y] = C["rust_dark"] if r < 0.6 else C["asphalt_dark"]
            else:
                rpx[x, y] = C["rust"] if r < 0.45 else (C["asphalt"] if r < 0.85 else C["steel"])
    save_img(roof, "assets/environment/buildings/house_roof_tile.png")

    # 7. Depleted Tree Stump (96x128, pivot (48, 118))
    stump_base = Image.new("RGBA", (96, 128), C["trans"])
    ImageDraw.Draw(stump_base).ellipse([32, 110, 64, 123], fill=C["shadow"])
    stump = Image.new("RGBA", (96, 128), C["trans"])
    st_d = ImageDraw.Draw(stump)
    st_d.rectangle([41, 102, 55, 118], fill=C["wood_dark"])
    st_d.rectangle([43, 103, 51, 117], fill=C["wood_mid"])
    st_d.polygon([(38, 117), (43, 112), (43, 118)], fill=C["wood_dark"])
    st_d.polygon([(58, 117), (53, 112), (53, 118)], fill=C["wood_dark"])
    st_d.ellipse([41, 99, 55, 106], fill=C["wood_light"])
    st_d.ellipse([44, 101, 52, 104], fill=C["amber"])
    stump = add_outline(stump)
    stump_base.alpha_composite(stump)
    save_img(stump_base, "assets/environment/props/tree_stump.png")

    # 8. Depleted Rock Rubble (64x48, pivot (32, 38))
    rubble_base = Image.new("RGBA", (64, 48), C["trans"])
    ImageDraw.Draw(rubble_base).ellipse([14, 32, 50, 43], fill=C["shadow"])
    rubble = Image.new("RGBA", (64, 48), C["trans"])
    rb_d = ImageDraw.Draw(rubble)
    for pts, col in [
        ([(18, 37), (22, 31), (29, 32), (30, 38)], C["asphalt"]),
        ([(32, 39), (35, 33), (44, 34), (46, 39)], C["asphalt_dark"]),
        ([(25, 34), (29, 29), (35, 31), (34, 36)], C["concrete"]),
        ([(40, 35), (44, 31), (48, 34), (45, 37)], C["concrete_light"]),
    ]:
        rb_d.polygon(pts, fill=col)
    rubble = add_outline(rubble)
    rubble_base.alpha_composite(rubble)
    save_img(rubble_base, "assets/environment/props/rock_rubble.png")

    # 9. Story Note / Scrap Paper (32x32)
    note = Image.new("RGBA", (32, 32), C["trans"])
    nd = ImageDraw.Draw(note)
    nd.polygon([(8, 6), (24, 8), (22, 26), (6, 24)], fill=C["bone"])
    nd.line([(10, 12), (20, 13)], fill=C["asphalt_dark"])
    nd.line([(9, 16), (19, 17)], fill=C["asphalt_dark"])
    nd.line([(9, 20), (16, 21)], fill=C["rust"])
    note = add_outline(note)
    save_img(note, "assets/environment/props/story_note.png")

    # 10. Emergency Radio (32x36)
    radio = Image.new("RGBA", (32, 36), C["trans"])
    rad = ImageDraw.Draw(radio)
    rad.line([(23, 4), (23, 15)], fill=C["steel_light"], width=2)
    rad.rectangle([6, 15, 26, 32], fill=C["asphalt_dark"])
    rad.rectangle([8, 17, 24, 30], fill=C["asphalt"])
    rad.rectangle([10, 19, 18, 25], fill=C["ink"])
    rad.rectangle([19, 19, 22, 22], fill=C["amber"])
    rad.rectangle([19, 24, 22, 27], fill=C["crimson"])
    radio = add_outline(radio)
    save_img(radio, "assets/environment/props/emergency_radio.png")

    # 11. Campfire Unlit (48x48, base (24, 34))
    cf_unlit = Image.new("RGBA", (48, 48), C["trans"])
    ImageDraw.Draw(cf_unlit).ellipse([6, 24, 42, 42], fill=C["shadow"])
    cf_u = Image.new("RGBA", (48, 48), C["trans"])
    cud = ImageDraw.Draw(cf_u)
    stones = [(11, 31), (16, 36), (24, 38), (32, 36), (37, 31), (34, 25), (24, 23), (14, 25)]
    for sx, sy in stones:
        cud.ellipse([sx - 4, sy - 3, sx + 4, sy + 3], fill=C["asphalt"])
        cud.ellipse([sx - 3, sy - 2, sx + 2, sy + 1], fill=C["concrete"])
    cud.line([(14, 32), (34, 28)], fill=C["wood_dark"], width=4)
    cud.line([(14, 28), (34, 32)], fill=C["wood_mid"], width=4)
    cf_u = add_outline(cf_u)
    cf_unlit.alpha_composite(cf_u)
    save_img(cf_unlit, "assets/environment/props/campfire_unlit.png")

    # 12. Campfire Lit (48x48, base (24, 34))
    cf_lit = cf_unlit.copy()
    flame = Image.new("RGBA", (48, 48), C["trans"])
    fd = ImageDraw.Draw(flame)
    fd.polygon([(24, 10), (15, 29), (33, 29)], fill=C["crimson"])
    fd.polygon([(24, 14), (18, 29), (30, 29)], fill=C["amber"])
    fd.polygon([(24, 19), (20, 28), (28, 28)], fill=C["ember"])
    flame = add_outline(flame, C["rust_dark"])
    cf_lit.alpha_composite(flame)
    save_img(cf_lit, "assets/environment/props/campfire_lit.png")

    # 13. Sleeping Bag / Bedroll (64x36, base (32, 24))
    bed_base = Image.new("RGBA", (64, 36), C["trans"])
    ImageDraw.Draw(bed_base).polygon([(8, 24), (24, 12), (56, 20), (40, 32)], fill=C["shadow"])
    bed = Image.new("RGBA", (64, 36), C["trans"])
    bd = ImageDraw.Draw(bed)
    bd.polygon([(10, 22), (24, 11), (54, 18), (40, 29)], fill=C["jacket_dark"])
    bd.polygon([(12, 21), (24, 12), (51, 18), (39, 27)], fill=C["jacket"])
    # Pillow & folded quilt flap
    bd.polygon([(14, 20), (24, 12), (32, 14), (22, 22)], fill=C["cloth"])
    bd.line([(23, 22), (48, 19)], fill=C["pine_dark"], width=2)
    bed = add_outline(bed)
    bed_base.alpha_composite(bed)
    save_img(bed_base, "assets/environment/props/sleeping_bag.png")

    # 14. Wooden Barricade (64x48, base (32, 38))
    bar_base = Image.new("RGBA", (64, 48), C["trans"])
    ImageDraw.Draw(bar_base).ellipse([8, 32, 56, 44], fill=C["shadow"])
    bar = Image.new("RGBA", (64, 48), C["trans"])
    brd = ImageDraw.Draw(bar)
    # Upright posts
    for px in (14, 30, 46):
        brd.rectangle([px, 12, px + 5, 39], fill=C["wood_dark"])
        brd.rectangle([px + 1, 13, px + 3, 38], fill=C["wood_mid"])
    # Cross planks
    for py in (17, 25, 32):
        brd.rectangle([8, py, 56, py + 4], fill=C["wood_mid"])
        brd.line([(9, py), (55, py)], fill=C["wood_light"])
    # Diagonal brace & iron bolts
    brd.line([(12, 36), (52, 16)], fill=C["wood_dark"], width=4)
    for bx, by in ((16, 18), (48, 18), (16, 33), (48, 33)):
        brd.rectangle([bx, by, bx + 2, by + 2], fill=C["steel_light"])
    bar = add_outline(bar)
    bar_base.alpha_composite(bar)
    save_img(bar_base, "assets/environment/props/wooden_barricade.png")

    # 15. Workbench (64x56, base (32, 46))
    wb_base = Image.new("RGBA", (64, 56), C["trans"])
    ImageDraw.Draw(wb_base).ellipse([8, 38, 56, 50], fill=C["shadow"])
    wb = Image.new("RGBA", (64, 56), C["trans"])
    wbd = ImageDraw.Draw(wb)
    # Legs
    for lx in (12, 48):
        wbd.rectangle([lx, 24, lx + 5, 45], fill=C["wood_dark"])
    # Lower shelf
    wbd.rectangle([14, 35, 50, 39], fill=C["wood_mid"])
    # Tabletop
    wbd.polygon([(6, 22), (16, 14), (58, 14), (48, 22)], fill=C["wood_light"])
    wbd.rectangle([6, 22, 48, 27], fill=C["wood_mid"])
    wbd.polygon([(48, 22), (58, 14), (58, 19), (48, 27)], fill=C["wood_dark"])
    # Vise & salvaged tools on top
    wbd.rectangle([42, 17, 50, 22], fill=C["steel"])
    wbd.rectangle([18, 16, 28, 19], fill=C["rust"])
    wbd.rectangle([30, 15, 36, 20], fill=C["steel_light"])
    wb = add_outline(wb)
    wb_base.alpha_composite(wb)
    save_img(wb_base, "assets/environment/props/workbench.png")

    # 16. Soft Radial Light Texture (256x256 for PointLight2D)
    light_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    lpx = light_img.load()
    for y in range(256):
        dy = (y - 127.5) / 127.5
        for x in range(256):
            dx = (x - 127.5) / 127.5
            dist = (dx * dx + dy * dy) ** 0.5
            if dist < 1.0:
                falloff = (1.0 - dist) ** 2.1
                a = int(255 * falloff)
                lpx[x, y] = (255, 255, 255, a)
    save_img(light_img, "assets/effects/soft_radial_light.png")

    # 17. Directional Flashlight Cone Light Mask (256x256, beam pointing +X from left-center)
    import math as _math
    cone_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    cpx = cone_img.load()
    ox, oy = 32.0, 128.0
    max_len = 220.0
    half_angle = _math.radians(27.0)
    for y in range(256):
        for x in range(256):
            dx = x - ox
            dy = y - oy
            dist = _math.hypot(dx, dy)
            if dist <= 18.0:
                a = int(235 * (1.0 - (dist / 22.0) ** 2))
                cpx[x, y] = (255, 255, 255, max(0, min(255, a)))
            elif dx > 0.0 and dist < max_len:
                ang = abs(_math.atan2(dy, dx))
                if ang < half_angle:
                    radial = (1.0 - dist / max_len) ** 1.45
                    angular = (1.0 - ang / half_angle) ** 1.35
                    a = int(255 * radial * angular)
                    cpx[x, y] = (255, 255, 255, max(0, min(255, a)))
    save_img(cone_img, "assets/effects/flashlight_cone.png")

    # 18. Workshop Station (64x56, base (32, 46))
    ws_base = Image.new("RGBA", (64, 56), C["trans"])
    ImageDraw.Draw(ws_base).ellipse([6, 38, 58, 50], fill=C["shadow"])
    ws = Image.new("RGBA", (64, 56), C["trans"])
    wsd = ImageDraw.Draw(ws)
    for lx in (10, 48):
        wsd.rectangle([lx, 24, lx + 6, 46], fill=C["steel_dark"])
    wsd.rectangle([12, 34, 52, 40], fill=C["rust_dark"])
    wsd.polygon([(6, 20), (16, 12), (58, 12), (48, 20)], fill=C["steel"])
    wsd.rectangle([6, 20, 48, 26], fill=C["steel_dark"])
    wsd.rectangle([16, 13, 28, 19], fill=C["amber"])
    wsd.rectangle([34, 14, 46, 19], fill=C["steel_light"])
    ws = add_outline(ws)
    ws_base.alpha_composite(ws)
    save_img(ws_base, "assets/environment/props/workshop.png")

    # 19. Power Generator (56x48, base (28, 38))
    gen_base = Image.new("RGBA", (56, 48), C["trans"])
    ImageDraw.Draw(gen_base).ellipse([8, 30, 48, 42], fill=C["shadow"])
    gn = Image.new("RGBA", (56, 48), C["trans"])
    gd = ImageDraw.Draw(gn)
    gd.rectangle([12, 16, 44, 37], fill=C["rust"])
    gd.rectangle([14, 18, 42, 24], fill=C["amber"])
    gd.rectangle([16, 26, 28, 35], fill=C["asphalt_dark"])
    gd.rectangle([31, 26, 40, 34], fill=C["steel"])
    gd.line([(10, 14), (46, 14)], fill=C["steel_light"], width=2)
    gd.line([(10, 14), (10, 38)], fill=C["steel_dark"], width=2)
    gd.line([(46, 14), (46, 38)], fill=C["steel_dark"], width=2)
    gn = add_outline(gn)
    gen_base.alpha_composite(gn)
    save_img(gen_base, "assets/environment/props/generator.png")

    # 20. Rainwater Collector (48x56, base (24, 46))
    rc_base = Image.new("RGBA", (48, 56), C["trans"])
    ImageDraw.Draw(rc_base).ellipse([10, 38, 38, 48], fill=C["shadow"])
    rc = Image.new("RGBA", (48, 56), C["trans"])
    rcd = ImageDraw.Draw(rc)
    rcd.rectangle([12, 16, 36, 44], fill=C["water_dark"])
    rcd.rectangle([14, 18, 34, 42], fill=C["steel_dark"])
    rcd.ellipse([12, 12, 36, 22], fill=C["water"])
    rcd.ellipse([15, 14, 33, 20], fill=C["water_light"])
    rcd.rectangle([12, 27, 36, 30], fill=C["steel"])
    rcd.rectangle([34, 36, 40, 39], fill=C["amber"])
    rc = add_outline(rc)
    rc_base.alpha_composite(rc)
    save_img(rc_base, "assets/environment/props/rain_collector.png")

    # 21. Blackridge Research Terminal (56x64, base (28, 54))
    rt_base = Image.new("RGBA", (56, 64), C["trans"])
    ImageDraw.Draw(rt_base).ellipse([8, 44, 48, 56], fill=C["shadow"])
    rt = Image.new("RGBA", (56, 64), C["trans"])
    rtd = ImageDraw.Draw(rt)
    rtd.rectangle([12, 10, 44, 52], fill=C["asphalt_dark"])
    rtd.rectangle([14, 12, 42, 50], fill=C["steel_dark"])
    rtd.rectangle([17, 15, 39, 31], fill=C["ink"])
    rtd.rectangle([19, 17, 37, 29], fill=C["water"])
    rtd.line([(21, 21), (34, 21)], fill=C["bone"])
    rtd.line([(21, 25), (30, 25)], fill=C["ember"])
    rtd.rectangle([17, 35, 25, 40], fill=C["amber"])
    rtd.rectangle([28, 35, 39, 40], fill=C["crimson"])
    rt = add_outline(rt)
    rt_base.alpha_composite(rt)
    save_img(rt_base, "assets/environment/props/research_terminal.png")







def build_item_icons() -> None:
    """12 crisp 32x32 pixel inventory icons matching docs/VISUAL_IDENTITY.md."""

    def make_icon(name: str, draw_fn) -> None:
        img = Image.new("RGBA", (32, 32), C["trans"])
        draw_fn(ImageDraw.Draw(img))
        img = add_outline(img)
        save_img(img, f"assets/items/{name}.png")

    # 1. Wood (stacked logs)
    def d_wood(d):
        for ox, oy in ((4, 15), (10, 18), (7, 10)):
            d.polygon([(ox, oy + 5), (ox + 12, oy - 2), (ox + 16, oy + 1), (ox + 4, oy + 8)], fill=C["wood_mid"])
            d.polygon([(ox, oy + 5), (ox + 12, oy - 2), (ox + 14, oy - 1), (ox + 2, oy + 6)], fill=C["wood_light"])
            d.ellipse([ox, oy + 4, ox + 5, oy + 9], fill=C["amber"])
            d.point((ox + 2, oy + 6), fill=C["wood_dark"])

    # 2. Stone
    def d_stone(d):
        d.polygon([(6, 22), (8, 12), (17, 8), (25, 13), (26, 22), (16, 25)], fill=C["asphalt_dark"])
        d.polygon([(8, 21), (10, 12), (17, 9), (21, 15), (15, 22)], fill=C["asphalt"])
        d.polygon([(11, 12), (17, 9), (20, 13), (14, 15)], fill=C["concrete_light"])

    # 3. Cloth
    def d_cloth(d):
        d.polygon([(6, 20), (14, 10), (26, 13), (22, 24), (10, 25)], fill=C["cloth_dark"])
        d.polygon([(8, 18), (15, 11), (24, 14), (20, 22)], fill=C["cloth"])
        d.line([(12, 16), (20, 18)], fill=C["cloth_dark"])

    # 4. Plant Fiber
    def d_fiber(d):
        for dx, col in ((-4, C["pine_mid"]), (0, C["moss"]), (4, C["sage"])):
            d.line([(16 + dx, 25), (14 + dx, 14), (18 + dx, 7)], fill=col, width=2)
        d.rectangle([10, 16, 22, 19], fill=C["amber"])

    # 5. Scrap Metal
    def d_scrap(d):
        d.polygon([(6, 20), (20, 8), (25, 12), (11, 24)], fill=C["steel"])
        d.polygon([(8, 12), (24, 20), (21, 25), (6, 17)], fill=C["steel_dark"])
        d.rectangle([14, 14, 18, 18], fill=C["rust"])
        d.point((21, 11), fill=C["steel_light"])

    # 6. Canned Food
    def d_canned(d):
        d.rectangle([9, 8, 23, 25], fill=C["steel"])
        d.rectangle([9, 12, 23, 22], fill=C["rust"])
        d.rectangle([12, 14, 20, 20], fill=C["amber"])
        d.ellipse([9, 6, 23, 11], fill=C["steel_light"])
        d.ellipse([9, 23, 23, 27], fill=C["steel_dark"])

    # 7. Water Bottle
    def d_water(d):
        d.rectangle([13, 5, 19, 9], fill=C["water_light"])
        d.rectangle([11, 10, 21, 26], fill=C["water"])
        d.rectangle([12, 12, 15, 24], fill=C["water_light"])
        d.rectangle([11, 16, 21, 20], fill=C["bone"])

    # 8. Bandage
    def d_bandage(d):
        d.ellipse([6, 12, 18, 24], fill=C["cloth_dark"])
        d.polygon([(12, 12), (25, 10), (26, 20), (14, 24)], fill=C["cloth"])
        d.ellipse([8, 14, 14, 21], fill=C["bone"])
        d.line([(16, 15), (22, 14)], fill=C["crimson"], width=2)
        d.line([(19, 12), (19, 17)], fill=C["crimson"], width=2)

    # 9. Wooden Spear
    def d_spear(d):
        d.line([(6, 26), (22, 10)], fill=C["wood_mid"], width=3)
        d.line([(7, 25), (21, 11)], fill=C["wood_light"], width=1)
        d.polygon([(19, 11), (27, 5), (23, 14)], fill=C["concrete_light"])
        d.rectangle([18, 11, 21, 14], fill=C["amber"])

    # 10. Improvised Axe
    def d_axe(d):
        d.line([(7, 26), (21, 11)], fill=C["wood_mid"], width=3)
        d.polygon([(15, 11), (23, 6), (26, 14), (19, 17)], fill=C["steel"])
        d.polygon([(21, 7), (25, 13), (23, 15), (19, 9)], fill=C["steel_light"])
        d.rectangle([17, 12, 20, 15], fill=C["rust"])

    # 11. Campfire Kit
    def d_campfire(d):
        for sx, sy in ((7, 22), (12, 24), (19, 24), (24, 22)):
            d.ellipse([sx - 3, sy - 2, sx + 3, sy + 2], fill=C["asphalt"])
        d.line([(9, 22), (23, 18)], fill=C["wood_mid"], width=3)
        d.line([(9, 18), (23, 22)], fill=C["wood_dark"], width=3)
        d.polygon([(16, 6), (11, 19), (21, 19)], fill=C["crimson"])
        d.polygon([(16, 10), (13, 19), (19, 19)], fill=C["amber"])
        d.polygon([(16, 13), (14, 18), (18, 18)], fill=C["ember"])

    # 12. Storage Crate Kit
    def d_crate_icon(d):
        d.polygon([(16, 7), (26, 12), (16, 17), (6, 12)], fill=C["wood_light"])
        d.polygon([(6, 12), (16, 17), (16, 26), (6, 21)], fill=C["wood_mid"])
        d.polygon([(16, 17), (26, 12), (26, 21), (16, 26)], fill=C["wood_dark"])
        d.line([(8, 14), (14, 24)], fill=C["wood_dark"], width=2)


    # 13. Wild Berries
    def d_berries(d):
        d.polygon([(8, 14), (16, 7), (24, 14), (16, 19)], fill=C["moss"])
        for bx, by in ((11, 18), (17, 16), (21, 20), (14, 23), (19, 24)):
            d.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=C["crimson"])
            d.point((bx - 1, by - 1), fill=C["amber"])

    # 14. Antibiotics
    def d_antibiotics(d):
        d.rectangle([11, 6, 21, 10], fill=C["bone"])
        d.rectangle([9, 10, 23, 26], fill=C["amber"])
        d.rectangle([10, 13, 22, 22], fill=C["bone"])
        d.line([(13, 17), (19, 17)], fill=C["crimson"], width=2)
        d.line([(16, 14), (16, 20)], fill=C["crimson"], width=2)


    # 15. Wooden Barricade Kit
    def d_barricade(d):
        d.rectangle([6, 8, 10, 26], fill=C["wood_dark"])
        d.rectangle([22, 8, 26, 26], fill=C["wood_dark"])
        for y in (10, 16, 22):
            d.rectangle([4, y, 28, y + 3], fill=C["wood_mid"])
            d.line([(5, y), (27, y)], fill=C["wood_light"])
        d.rectangle([8, 11, 10, 13], fill=C["steel_light"])
        d.rectangle([22, 17, 24, 19], fill=C["steel_light"])


    # 16. Workbench Kit
    def d_workbench_icon(d):
        d.rectangle([7, 16, 10, 26], fill=C["wood_dark"])
        d.rectangle([22, 16, 25, 26], fill=C["wood_dark"])
        d.rectangle([5, 11, 27, 16], fill=C["wood_light"])
        d.rectangle([5, 14, 27, 17], fill=C["wood_mid"])
        d.rectangle([19, 8, 25, 12], fill=C["steel"])
        d.rectangle([9, 9, 15, 11], fill=C["rust"])

    # 17. Field Medkit (Workbench Tier)
    def d_medkit(d):
        d.rectangle([12, 6, 20, 9], fill=C["steel_dark"])
        d.rectangle([6, 9, 26, 25], fill=C["bone"])
        d.rectangle([7, 10, 25, 24], fill=C["cloth"])
        d.rectangle([14, 12, 18, 22], fill=C["crimson"])
        d.rectangle([11, 15, 21, 19], fill=C["crimson"])


    # 18. Flashlight (Secondary Hand)
    def d_flashlight(d):
        d.polygon([(7, 21), (19, 9), (23, 13), (11, 25)], fill=C["steel_dark"])
        d.polygon([(8, 20), (18, 10), (20, 12), (10, 22)], fill=C["steel"])
        d.polygon([(18, 8), (24, 6), (26, 12), (22, 14)], fill=C["amber"])
        d.polygon([(21, 7), (25, 11), (23, 13), (19, 9)], fill=C["ember"])
        d.rectangle([13, 15, 15, 17], fill=C["crimson"])


    # 19. Service Pistol
    def d_pistol(d):
        d.rectangle([7, 10, 25, 16], fill=C["steel"])
        d.rectangle([8, 11, 24, 13], fill=C["steel_light"])
        d.polygon([(9, 16), (15, 16), (13, 26), (7, 25)], fill=C["asphalt_dark"])
        d.rectangle([14, 16, 19, 20], fill=C["steel_dark"])

    # 20. 9mm Ammo
    def d_ammo(d):
        for bx in (8, 14, 20):
            d.rectangle([bx, 12, bx + 4, 24], fill=C["amber"])
            d.rectangle([bx + 1, 8, bx + 3, 12], fill=C["rust"])
            d.rectangle([bx, 23, bx + 4, 25], fill=C["ember"])

    # 21. Fuel Can
    def d_fuel(d):
        d.rectangle([8, 10, 24, 26], fill=C["crimson"])
        d.rectangle([10, 12, 22, 24], fill=C["rust"])
        d.rectangle([12, 6, 20, 10], fill=C["steel"])
        d.line([(12, 15), (20, 21)], fill=C["amber"], width=2)
        d.line([(20, 15), (12, 21)], fill=C["amber"], width=2)

    # 22. Electronics
    def d_electronics(d):
        d.rectangle([6, 8, 26, 24], fill=C["pine_mid"])
        d.rectangle([8, 10, 24, 22], fill=C["moss"])
        d.rectangle([11, 12, 19, 19], fill=C["ink"])
        for px in (9, 14, 20, 23):
            d.point((px, 11), fill=C["amber"])
            d.point((px, 21), fill=C["amber"])

    # 23. Field Backpack
    def d_backpack(d):
        d.rectangle([8, 8, 24, 26], fill=C["pack_dark"])
        d.rectangle([10, 10, 22, 24], fill=C["pack"])
        d.rectangle([10, 17, 22, 24], fill=C["wood_dark"])
        d.rectangle([14, 15, 18, 18], fill=C["amber"])
        d.rectangle([12, 6, 20, 9], fill=C["wood_dark"])

    # 24. Tactical Vest
    def d_vest(d):
        d.polygon([(8, 8), (13, 8), (16, 12), (19, 8), (24, 8), (25, 25), (7, 25)], fill=C["asphalt_dark"])
        d.rectangle([10, 13, 22, 23], fill=C["steel_dark"])
        d.rectangle([11, 17, 15, 22], fill=C["jacket_dark"])
        d.rectangle([17, 17, 21, 22], fill=C["jacket_dark"])

    # 25. Workshop Kit Icon
    def d_workshop_icon(d):
        d.rectangle([5, 11, 27, 17], fill=C["steel"])
        d.rectangle([7, 17, 11, 26], fill=C["steel_dark"])
        d.rectangle([21, 17, 25, 26], fill=C["steel_dark"])
        d.rectangle([10, 7, 22, 12], fill=C["amber"])

    # 26. Generator Kit Icon
    def d_gen_icon(d):
        d.rectangle([7, 11, 25, 25], fill=C["rust"])
        d.rectangle([9, 13, 23, 17], fill=C["amber"])
        d.rectangle([11, 18, 21, 23], fill=C["steel"])

    # 27. Rain Collector Kit Icon
    def d_rain_icon(d):
        d.rectangle([9, 10, 23, 26], fill=C["steel_dark"])
        d.ellipse([9, 7, 23, 13], fill=C["water_light"])
        d.rectangle([9, 18, 23, 20], fill=C["steel"])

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
        ("barricade_kit", d_barricade),
        ("workbench_kit", d_workbench_icon),
        ("field_medkit", d_medkit),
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
    ]
    for name, fn in items:
        make_icon(name, fn)


def main() -> None:
    build_tileset()
    build_character(False, "assets/characters/player/survivor_idle.png")
    build_character(True, "assets/characters/zombies/walker_idle.png")
    build_props()
    build_item_icons()
    print("Generated 51 cohesive 32-bit starter pixel-art assets.")


if __name__ == "__main__":
    main()
