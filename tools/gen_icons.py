#!/usr/bin/env python3
"""Generates placeholder icons for items in the draft tiers (LuV+) that have none.

These are stand-ins: add the item to tools/gt-icon-items.txt and let tools/gen_gt_icons.py make the real
icon from GT textures (issue #40); every item that had a placeholder so far has one.

For every missing icon a "donor" icon is picked and recolored:
  * tier components (luv-motor) -> icon of the tier below (iv-motor), recolored in the tier color
  * metal parts (hsss-plate) -> same part of another material, tinted with the material color
  * otherwise the existing icon with the longest common name suffix
    (hot-atomic-separation-catalyst-ingot -> hot-...-ingot, thaumium-dust -> ...-dust)
The fallback color is derived from the name so items stay distinguishable.

    python tools/gen_icons.py name1 name2 ...
    python tools/gen_icons.py --from-file list.txt

Graphics with no GT texture and no donor are drawn here as code (issue #431: the cauldron, GTNH's is Minecraft's own
block, whose texture is not used); --drawn writes their icon and entity sprites (a file whose pixels did not change is
not rewritten):

    python tools/gen_icons.py --drawn
"""
import argparse, colorsys, hashlib, math, warnings
warnings.filterwarnings("ignore", category=DeprecationWarning)
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "graphics/icons"
TIERS = ["lv", "mv", "hv", "ev", "iv", "luv", "zpm", "uv", "uhv", "uev", "uiv", "umv", "uxv"]
# GT tier colors (hue in degrees)
TIER_HUE = {"luv": 320, "zpm": 190, "uv": 130, "uhv": 0, "uev": 90, "uiv": 150, "umv": 260, "uxv": 45}


# explicit donors (icon to recolor, hue in degrees) where the longest-suffix guess picks a bad one
DONORS = {
    "gasoline-cell": ("diesel-cell", 50),   # issue #91
    # issue #355 step 2: Minecraft's ghast tear and the Twilight Forest's Ur-Ghast trophy and Fiery Tears vial (their
    # textures are not in the GT checkouts)
    "ghast-tear": ("ender-pearl", 200), "ur-ghast-trophy": ("wither-skull", 0), "fiery-tears": ("filled-soul-vial-enderman", 15),
    # issue #355 step 4: Chisel's neonite (not in the GT checkouts)
    "neonite": ("borosilicate-glass-block", 320),
    "npic-wafer": ("uhpic-wafer", 190), "ppic-wafer": ("uhpic-wafer", 130), "qpic-wafer": ("uhpic-wafer", 0),
    "nano-power-ic": ("ultra-high-powered-integrated-circuit", 190),
    "pico-power-ic": ("ultra-high-powered-integrated-circuit", 130),
    "quantum-power-ic": ("ultra-high-powered-integrated-circuit", 0),
    # issue #35: FPIC and APIC (UEV and UIV hue), complex SMDs, quark creation catalyst
    "fpic-wafer": ("uhpic-wafer", 90), "apic-wafer": ("uhpic-wafer", 150),
    "femto-power-ic": ("ultra-high-powered-integrated-circuit", 90),
    "atto-power-ic": ("ultra-high-powered-integrated-circuit", 150),
    "complex-smd-transistor": ("advanced-smd-transistor", 0), "complex-smd-resistor": ("advanced-smd-resistor", 0),
    "complex-smd-capacitor": ("advanced-smd-capacitor", 0), "complex-smd-diode": ("advanced-smd-diode", 0),
    "complex-smd-inductor": ("advanced-smd-inductor", 0),
    "quark-creation-catalyst": ("uev-field-generator", 300),
    # phase 5a metals: the ingots get a hue, their parts take the ingot color
    "cosmic-neutronium-ingot": ("neutronium-ingot", 275), "draconium-ingot": ("tritanium-ingot", 355),
    "infinity-ingot": ("tritanium-ingot", 45), "transcendent-metal-ingot": ("neutronium-ingot", 185),
    "dracofinium-ingot": ("tritanium-ingot", 330), "chromnorox-ingot": ("tritanium-ingot", 200),
    # phase 5b metals (spacetime and universium are the UMV and UXV metals, rhugnor a fusion melt)
    "spacetime-ingot": ("neutronium-ingot", 265), "universium-ingot": ("tritanium-ingot", 205),
    "rhugnor-ingot": ("tritanium-ingot", 320), "hypocosmium-ingot": ("tritanium-ingot", 290),
    # issue #36: quantium (the fluxed electrum and bedrockium ingots have upstream icons), the new dusts
    "quantium-ingot": ("neutronium-ingot", 285), "quantium-dust": ("naquadah-dust", 285),
    "callisto-ice-dust": ("naquadah-dust", 195), "fluxed-electrum-dust": ("naquadah-dust", 50),
    "wheat-seeds": ("wheat", 75),   # issue #360: the greenhouse wheat's seeds
    "mox-fuel": ("uranium-235-dust", 30),   # issue #359: IC2's MOX fuel (no IC2 texture here)
    # issue #615: the rocket parts (Galacticraft's and GalaxySpace's textures are not GT's); the rockets are drawn
    **{f"heavy-duty-alloy-ingot-t{i}": ("copper-ingot", h) for i, h in ((1, 30), (2, 200), (3, 140), (4, 270), (5, 330))},
    **{f"heavy-duty-plate-t{i}": ("dense-steel-plate", h) for i, h in ((1, 30), (2, 200), (3, 140), (4, 270), (5, 330))},
    "compressed-ice-plate": ("triple-ledox-plate", 190), "compressed-sdhc-120-alloy": ("dense-stainless-steel-plate", 40),
    "empty-fuel-canister": ("empty-cell", 0), "small-fuel-canister": ("cn3h7o3-rocket-fuel-cell", 20),
    "medium-fuel-canister": ("cn3h7o3-rocket-fuel-cell", 140), "large-fuel-canister": ("cn3h7o3-rocket-fuel-cell", 260),
    "oxygen-vent": ("component-heat-vent", 180), "parachute": ("polyethylene-sheet", 0),
    "flight-computer-case-t1": ("computer-monitor", 60), "flight-computer-case-t2": ("computer-monitor", 180),
    **{f"rocket-control-computer-t{i}": ("hv-machine-hull", h) for i, h in ((1, 30), (2, 200), (3, 140), (4, 270), (5, 330))},
    "tier-1-rocket-engine": ("conductive-iron-thruster", 0), "heavy-rocket-engine": ("conductive-iron-thruster", 140),
    "heavy-duty-rocket-engine-t3": ("conductive-iron-thruster", 330), "tier-1-booster": ("conductive-iron-thruster", 60),
    "tier-2-booster": ("conductive-iron-thruster", 200), "nose-cone": ("mining-pipe", 0), "heavy-nose-cone": ("mining-pipe", 140),
    "heavy-duty-nose-cone-t3": ("mining-pipe", 330), "rocket-fins": ("steel-rotor", 0), "heavy-rocket-fins": ("steel-rotor", 140),
    "heavy-duty-rocket-fins-t3": ("steel-rotor", 330),
    **{f"lander-t{i}": ("lv-sensor", h) for i, h in ((1, 30), (2, 200), (3, 140))},
}


def existing():
    return {p.stem for p in ICONS.glob("*.png")}


def donor_for(name, have):
    tok = name.split("-")
    if tok[0] in TIERS:
        i = TIERS.index(tok[0])
        for j in range(i - 1, -1, -1):
            cand = "-".join([TIERS[j]] + tok[1:])
            if cand in have:
                return cand, TIER_HUE.get(tok[0])
    best, best_len = None, 0
    for h in sorted(have):
        ht = h.split("-")
        n = 0
        while n < min(len(ht), len(tok)) and ht[-1 - n] == tok[-1 - n]:
            n += 1
        if n > best_len:
            best, best_len = h, n
    if best is None:
        best = "nyi" if "nyi" in have else sorted(have)[0]
    return best, None


PART_TOKENS = {"plate", "rod", "long", "gear", "large", "frame", "ring", "bolt", "screw", "rotor", "round",
               "foil", "wire", "fine", "cable", "dust", "ingot", "nugget", "spring", "dense", "hot", "16x", "magnetic"}


def material_color(name, have):
    """Material color from its ingot/dust icon (for metal parts like hsss-plate)."""
    tok = [t for t in name.split("-") if t not in PART_TOKENS]
    if not tok or len(tok) == len(name.split("-")):
        return None
    mat = "-".join(tok)
    for cand in (f"{mat}-ingot", f"{mat}-dust", f"{mat}-plate"):
        if cand in have and cand != name:
            img = Image.open(ICONS / f"{cand}.png").convert("RGBA")
            px = [p for p in img.getdata() if p[3] > 128]
            if px:
                return tuple(sum(p[i] for p in px) // len(px) for i in range(3))
    return None


def colorize(img, rgb):
    """Like GT: multiply a grayscale template with the material color."""
    img = img.convert("RGBA")
    px = img.load()
    lums = [(0.3 * r + 0.59 * g + 0.11 * b) for r, g, b, a in img.getdata() if a > 16]
    mean = sum(lums) / len(lums) if lums else 128
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            l = (0.3 * r + 0.59 * g + 0.11 * b) / mean
            px[x, y] = tuple(min(255, int(c * l)) for c in rgb) + (a,)
    return img


def recolor(img, hue_deg):
    img = img.convert("RGBA")
    px = img.load()
    sat_px = 0
    total = 0
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            total += 1
            _, _, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s > 0.25:
                sat_px += 1
    colorful = total and sat_px / total > 0.15
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 16:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if colorful:
                if s > 0.2:
                    h = hue_deg / 360
            else:
                h, s = hue_deg / 360, max(s, 0.45)
            nr, ng, nb = colorsys.hls_to_rgb(h, l, s)
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return img


# --- issue #431: the cauldron, drawn from scratch ---------------------------------------------------------------------
# An iron pot seen from the front above: a rim with a lip, a round belly, three short legs, lit from the upper left like
# the other 32 x 32 machine icons, with their 1 px dark outline. Shapes are ellipses tested at the pixel centres; the
# shading picks one of a few tones (pixel art, no smooth gradients).
ENTITY = ROOT / "graphics/entity/fork"
IRON = [(16, 16, 19), (31, 31, 35), (44, 44, 50), (58, 58, 65), (74, 74, 82), (93, 93, 102), (118, 118, 128)]
WATER = [(20, 46, 102), (30, 70, 140), (46, 100, 178), (84, 146, 214), (176, 214, 246)]
CAULDRON_CX, CAULDRON_RIM_Y, CAULDRON_RIM_RX, CAULDRON_RIM_RY = 16, 9.5, 13.5, 5.0
CAULDRON_HOLE_RX, CAULDRON_HOLE_RY = 10.5, 3.3
CAULDRON_BELLY_Y, CAULDRON_BELLY_RX, CAULDRON_BELLY_RY = 16.5, 14.0, 11.0
CAULDRON_LEGS = [(5, 9, 23, 29), (23, 27, 23, 29), (14, 18, 26, 31)]   # x0, x1, y0, y1: pixel columns and rows [0, 1)
CAULDRON_FRAMES = 4   # the working strip: the glints on the water drift one pixel a frame


def tone(palette, s):
    return palette[max(0, min(len(palette) - 1, int(round(s * (len(palette) - 1)))))] + (255,)


def in_ellipse(x, y, ex, ey, rx, ry):
    return ((x - ex) / rx) ** 2 + ((y - ey) / ry) ** 2 <= 1


def cauldron_part(x, y):
    cx, rim_y, X, Y = CAULDRON_CX, CAULDRON_RIM_Y, x + 0.5, y + 0.5
    if in_ellipse(X, Y, cx, rim_y, CAULDRON_HOLE_RX, CAULDRON_HOLE_RY):
        return "hole"
    if in_ellipse(X, Y, cx, rim_y, CAULDRON_RIM_RX, CAULDRON_RIM_RY):
        return "rim"
    if any(in_ellipse(X, Y, cx, rim_y + d, CAULDRON_RIM_RX, CAULDRON_RIM_RY) for d in (0.5, 1.0, 1.5)):
        return "lip"
    if Y >= rim_y and in_ellipse(X, Y, cx, CAULDRON_BELLY_Y, CAULDRON_BELLY_RX, CAULDRON_BELLY_RY):
        return "body"
    if any(x0 <= x < x1 and y0 <= y < y1 for x0, x1, y0, y1 in CAULDRON_LEGS):
        return "leg"
    return None


def draw_cauldron(frame=None):
    """32 x 32 RGBA: the empty pot (frame None), or with water and the glints of that frame"""
    cx, rim_y = CAULDRON_CX, CAULDRON_RIM_Y
    water = (cx, rim_y + 0.9, CAULDRON_HOLE_RX - 0.6, CAULDRON_HOLE_RY - 0.5)
    parts = {(x, y): cauldron_part(x, y) for y in range(32) for x in range(32)}
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for (x, y), p in parts.items():
        X, Y = x + 0.5, y + 0.5
        if p is None:
            continue
        if p == "rim":     # the top of the rim, the lightest part
            s = 0.8 - 0.25 * (X - cx) / CAULDRON_RIM_RX - 0.1 * (Y - rim_y) / CAULDRON_RIM_RY
        elif p == "lip":   # the outer face of the rim
            s = 0.55 - 0.4 * (X - cx) / CAULDRON_RIM_RX
        elif p == "body":  # round belly: light on the left, a highlight band, dark below and under the lip
            half = CAULDRON_BELLY_RX * math.sqrt(max(0.0, 1 - ((Y - CAULDRON_BELLY_Y) / CAULDRON_BELLY_RY) ** 2)) or 1
            n = (X - cx) / half
            s = 0.5 - 0.32 * n - 0.35 * max(0.0, (Y - 18) / 9)
            if -0.8 < n < -0.45 and Y < 21:
                s += 0.17
            if parts.get((x, y - 1)) == "lip":
                s -= 0.3
        elif p == "leg":
            x0 = next(l[0] for l in CAULDRON_LEGS if l[0] <= x < l[1])
            s = 0.5 if x == x0 + 1 else 0.3
        else:              # the inside: the far wall lit, darker towards the front
            v = (Y - (rim_y - CAULDRON_HOLE_RY)) / (2 * CAULDRON_HOLE_RY)
            s = 0.36 - 0.3 * v + 0.08 * (cx - X) / CAULDRON_HOLE_RX
        px[x, y] = tone(IRON, s)
        if p == "hole" and frame is not None and in_ellipse(X, Y, *water):
            px[x, y] = tone(WATER, 0.55 - 0.25 * (X - cx) / CAULDRON_HOLE_RX - 0.1 * (Y - rim_y) / CAULDRON_HOLE_RY)
    out = img.copy()
    o = out.load()
    for (x, y), p in parts.items():
        if p is None:
            continue
        nb = [parts.get((x + dx, y + dy)) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        if None in nb:
            o[x, y] = IRON[0] + (255,)          # the outline
        elif p == "hole" and "rim" in nb and y + 0.5 < rim_y:
            o[x, y] = IRON[1] + (255,)          # the shadow of the far rim on the inside
    if frame is not None:
        glint = (water[0], water[1], water[2] - 0.6, water[3] - 0.3)
        for gx, gy, length in ((10, 10, 3), (17, 11, 2)):
            for i in range(length):
                x = gx + (frame + i) % 8
                if parts.get((x, gy)) == "hole" and in_ellipse(x + 0.5, gy + 0.5, *glint):
                    o[x, gy] = WATER[-1] + (255,)
    return out


# --- issue #501: the Nether Portal and the Flint and Steel, drawn from scratch -----------------------------------------
# The portal seen from above, a 3 x 3 tile pad (Minecraft's frame lies flat in Factorio's top-down view): a ring of
# obsidian blocks with their bevels around a purple swirl. Drawn at 32 px per tile, the sprite scaled 2x (nearest).
OBSIDIAN = [(10, 6, 16), (20, 12, 30), (32, 20, 48), (46, 32, 66), (70, 52, 96)]
PORTAL = [(58, 10, 110), (88, 22, 156), (122, 44, 196), (160, 86, 228), (210, 160, 250)]
STEEL = [(36, 38, 44), (70, 74, 84), (112, 118, 130), (168, 174, 186), (220, 224, 232)]
FLINT = [(24, 24, 26), (44, 44, 48), (66, 66, 72), (96, 96, 104)]


def draw_portal(size):
    """size x size RGBA: the obsidian ring (a fifth of the side) and the swirl inside"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c, ring = size / 2, max(2, size // 5)
    block = max(2, ring)
    for y in range(size):
        for x in range(size):
            X, Y = x + 0.5, y + 0.5
            inner = ring <= x < size - ring and ring <= y < size - ring
            if not inner:
                bx, by = x % block, y % block
                s = 0.55 + (0.3 if bx == 0 or by == 0 else 0) - (0.35 if bx == block - 1 or by == block - 1 else 0)
                s += 0.08 * (((x // block) * 7 + (y // block) * 3) % 3 - 1)
                px[x, y] = tone(OBSIDIAN, s)
            else:
                dx, dy = (X - c) / (c - ring), (Y - c) / (c - ring)
                r = math.hypot(dx, dy)
                a = math.atan2(dy, dx)
                s = 0.5 + 0.35 * math.sin(3 * a + 7 * r) - 0.25 * r
                px[x, y] = tone(PORTAL, s)
    for i in range(size):   # the outline
        for x, y in ((i, 0), (i, size - 1), (0, i), (size - 1, i)):
            px[x, y] = OBSIDIAN[0] + (255,)
    return img


def draw_flint_and_steel():
    """32 x 32 RGBA: a dark flint (lower left) and a steel striker ring (upper right), each with its outline"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for y in range(32):
        for x in range(32):
            X, Y = x + 0.5, y + 0.5
            if in_ellipse(X, Y, 11, 21, 8.5, 6.5):            # the flint
                s = 0.7 - 0.06 * (X - 6) - 0.04 * (Y - 16)
                px[x, y] = tone(FLINT, s)
            ring = in_ellipse(X, Y, 20, 12, 9.5, 8) and not in_ellipse(X, Y, 20, 12.5, 5.5, 4.2)
            if ring and not (Y > 16 and 15 < X < 25):            # the striker, open at the bottom
                px[x, y] = tone(STEEL, 0.75 - 0.05 * (X - 12) - 0.03 * (Y - 5))
    out = img.copy()
    o = out.load()
    for y in range(32):
        for x in range(32):
            if px[x, y][3] and any(not (0 <= x + dx < 32 and 0 <= y + dy < 32) or px[x + dx, y + dy][3] == 0
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = (12, 12, 14, 255)
    return out


GRASS = [(30, 62, 26), (44, 88, 36), (62, 116, 46), (88, 146, 62), (124, 176, 86)]
TWILIGHT = [(16, 22, 60), (30, 40, 96), (52, 66, 140), (86, 104, 186), (150, 170, 232)]
FLOWERS = [(214, 46, 46), (240, 210, 60), (236, 236, 240)]
CRYSTAL = [(40, 30, 96), (70, 62, 156), (104, 104, 210), (150, 160, 240), (214, 224, 255)]


def draw_twilight_portal(size):
    """size x size RGBA: GTNH's 2x2 pool of the Twilight Portal, a grass border with 12 flowers (a quarter of the side)
    and the lit pool inside"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c, ring = size / 2, max(2, size // 4)
    for y in range(size):
        for x in range(size):
            X, Y = x + 0.5, y + 0.5
            if ring <= x < size - ring and ring <= y < size - ring:
                dx, dy = (X - c) / (c - ring), (Y - c) / (c - ring)
                s = 0.45 + 0.3 * math.sin(5 * dx + 3 * dy) * math.cos(4 * dy - 2 * dx) - 0.2 * math.hypot(dx, dy)
                px[x, y] = tone(TWILIGHT, s)
            else:
                px[x, y] = tone(GRASS, 0.55 + 0.12 * (((x * 5 + y * 3) % 7) / 6 - 0.5))
    #  the 12 flowers: one in each cell of the 4x4 ring around the 2x2 pool
    f, cell = max(1, size // 16), size / 4
    seen = [((i + 0.5) * cell, (j + 0.5) * cell) for j in range(4) for i in range(4) if i in (0, 3) or j in (0, 3)]
    for i, (u, t) in enumerate(seen):
        col = FLOWERS[i % len(FLOWERS)] + (255,)
        for y in range(int(t - f), int(t + f) + 1):
            for x in range(int(u - f), int(u + f) + 1):
                if 0 <= x < size and 0 <= y < size and (x - u + 0.5) ** 2 + (y - t + 0.5) ** 2 <= (f + 0.3) ** 2:
                    px[x, y] = col
    for i in range(size):   # the outline
        for x, y in ((i, 0), (i, size - 1), (0, i), (size - 1, i)):
            px[x, y] = GRASS[0] + (255,)
    return img


def draw_twilight_crystal():
    """32 x 32 RGBA: an upright blue-violet crystal (a hexagon of facets), lit from the upper left, with its outline"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for y in range(32):
        for x in range(32):
            X, Y = x + 0.5, y + 0.5
            w = 9 - abs(Y - 16) * 0.55 if abs(Y - 16) > 8 else 9
            if abs(X - 16) <= w and 2 <= Y <= 30:
                facet = 0.85 if X < 13 else (0.55 if X < 19 else 0.3)
                px[x, y] = tone(CRYSTAL, facet - 0.012 * (Y - 2))
    out = img.copy()
    o = out.load()
    for y in range(32):
        for x in range(32):
            if px[x, y][3] and any(not (0 <= x + dx < 32 and 0 <= y + dy < 32) or px[x + dx, y + dy][3] == 0
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = (14, 10, 30, 255)
    return out


END_FRAME = [(64, 84, 70), (96, 120, 98), (150, 170, 128), (196, 204, 150), (226, 228, 182)]
END_EYE = [(20, 60, 40), (40, 110, 70), (80, 170, 110), (160, 230, 170)]
END_SKY = [(4, 6, 12), (10, 16, 28), (22, 34, 54)]


def draw_end_portal(size):
    """size x size RGBA: Minecraft's End Portal, a 5x5 grid: 12 frame blocks (3 per side, the corners empty) each with an
    Eye of Ender, the 3x3 starry void inside"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cell = size / 5
    for y in range(size):
        for x in range(size):
            i, j = int(x // cell), int(y // cell)
            u, v = (x % cell) / cell, (y % cell) / cell
            if 1 <= i <= 3 and 1 <= j <= 3:
                h = (x * 73 + y * 151) % 97
                px[x, y] = (230, 240, 255, 255) if h == 0 else tone(END_SKY, 0.3 + 0.35 * math.sin(x * 0.7 + y * 0.3))
            elif (i in (0, 4)) != (j in (0, 4)):
                s = 0.55 + (0.25 if u < 0.12 or v < 0.12 else 0) - (0.3 if u > 0.88 or v > 0.88 else 0)
                px[x, y] = tone(END_FRAME, s)
                if (u - 0.5) ** 2 + (v - 0.5) ** 2 <= 0.07:
                    px[x, y] = tone(END_EYE, 0.85 - 1.5 * math.hypot(u - 0.45, v - 0.45))
    return img


ENDER_BODY = [(14, 18, 22), (26, 34, 40), (40, 54, 60), (62, 82, 86), (96, 120, 120)]
ENDER_TRIM = [(30, 70, 60), (50, 120, 100), (90, 180, 150), (170, 230, 210)]
ENDER_CODE = [(240, 240, 240), (230, 128, 40), (190, 70, 190)]   # white, orange, magenta: three wool colours


def outline(img, colour):
    out = img.copy()
    px, o = img.load(), out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and any(not (0 <= x + dx < w and 0 <= y + dy < h) or px[x + dx, y + dy][3] == 0
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = colour
    return out


def draw_ender_chest():
    """32 x 32 RGBA: EnderStorage's Ender Chest: a dark chest with green trim and the three-colour code on its lid"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for y in range(6, 29):
        for x in range(3, 29):
            lid = y < 13
            s = 0.6 - 0.012 * (x - 3) - (0.15 if not lid else 0) + (0.2 if y in (6, 13) else 0)
            px[x, y] = tone(ENDER_BODY, s)
            if x in (3, 28) or y in (6, 28) or y == 13:
                px[x, y] = tone(ENDER_TRIM, 0.55)
    for i, c in enumerate(ENDER_CODE):   # the three colour buttons on the lid
        for y in range(8, 11):
            for x in range(8 + 6 * i, 12 + 6 * i):
                px[x, y] = c + (255,)
    for y in range(13, 18):   # the latch
        for x in range(14, 18):
            px[x, y] = tone(ENDER_TRIM, 0.85)
    return outline(img, (6, 8, 10, 255))


def draw_ender_tank():
    """32 x 32 RGBA: EnderStorage's Ender Tank: a dark tank with a green window and the three-colour code on top"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for y in range(3, 30):
        for x in range(6, 26):
            s = 0.62 - 0.018 * (x - 6)
            px[x, y] = tone(ENDER_BODY, s)
            if x in (6, 25) or y in (3, 29, 8):
                px[x, y] = tone(ENDER_TRIM, 0.55)
    for y in range(11, 27):   # the window with the fluid
        for x in range(10, 22):
            px[x, y] = tone(ENDER_TRIM, 0.3 + 0.03 * (y - 11) if y > 16 else 0.15)
    for i, c in enumerate(ENDER_CODE):
        for y in range(4, 7):
            for x in range(9 + 5 * i, 12 + 5 * i):
                px[x, y] = c + (255,)
    return outline(img, (6, 8, 10, 255))


def draw_ender_tank_sprite():
    """96 x 96 RGBA (a 3 x 3 storage tank at 32 pixels a tile): issue #654, the Ender Tank seen from above at an angle: a
    dark round tank with green bands, the window where the game draws the fluid (the storage tank's window box), and the
    three-colour code on its lid"""
    size = 96
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cx, top, bottom, rx = 48, 14, 88, 40
    for y in range(size):
        for x in range(size):
            X, Y = x + 0.5, y + 0.5
            body = abs(X - cx) <= rx and top <= Y <= bottom
            lid = in_ellipse(X, Y, cx, top, rx, 10)
            base = in_ellipse(X, Y, cx, bottom, rx, 6)
            if not (body or lid or base):
                continue
            shade = 0.72 - 0.5 * (X - (cx - rx)) / (2 * rx)
            if lid:
                px[x, y] = tone(ENDER_BODY, 0.75 - 0.25 * (X - (cx - rx)) / (2 * rx))
                if not in_ellipse(X, Y, cx, top, rx - 3, 7):
                    px[x, y] = tone(ENDER_TRIM, 0.7)
            else:
                px[x, y] = tone(ENDER_BODY, shade)
                if int(Y) in (34, 35, 70, 71) or abs(X - cx) > rx - 2:
                    px[x, y] = tone(ENDER_TRIM, 0.35 + 0.4 * shade)
    for y in range(40, 66):   # the window frame around the fluid box; open inside: the game draws the fluid below
        for x in range(36, 61):
            if x in (36, 60) or y in (40, 65):
                px[x, y] = tone(ENDER_TRIM, 0.85)
            else:
                px[x, y] = (0, 0, 0, 0)
    for i, c in enumerate(ENDER_CODE):   # the code on the lid
        for y in range(10, 17):
            for x in range(28 + 15 * i, 38 + 15 * i):
                if in_ellipse(x + 0.5, y + 0.5, 33 + 15 * i, 13.5, 5.5, 4):
                    px[x, y] = c + (255,)
    return outline(img, (6, 8, 10, 255))


# --- issue #555: the torch, drawn from scratch (GTNH's is Minecraft's own, whose texture is not used): a wooden stick with
# a coal head and its flame, standing upright; the entity sprite is the icon scaled 2x (nearest), drawn at scale 0.5
WOOD = [(66, 42, 20), (96, 64, 32), (128, 88, 46), (158, 114, 64)]
COAL_HEAD = [(20, 18, 16), (40, 36, 32), (62, 56, 50)]
FLAME = [(196, 70, 14), (238, 128, 24), (252, 190, 48), (255, 236, 150), (255, 252, 226)]


def draw_torch():
    """32 x 32 RGBA: the stick (x 14..17, y 13..30), the coal head (y 10..12) and the flame above it"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for y in range(13, 31):
        for x in range(14, 18):
            px[x, y] = tone(WOOD, 0.85 - 0.25 * (x - 14) - 0.01 * (y - 13))
    for y in range(10, 13):
        for x in range(14, 18):
            px[x, y] = tone(COAL_HEAD, 0.8 - 0.3 * (x - 14))
    for y in range(1, 11):
        for x in range(10, 22):
            X, Y = x + 0.5, y + 0.5
            if in_ellipse(X, Y, 16, 7.5, 4.2, 6.0) and not (Y < 4 and abs(X - 16) > 2.2):
                core = 1 - math.hypot((X - 16) / 4.2, (Y - 8.5) / 6.0)
                px[x, y] = tone(FLAME, 0.15 + 0.95 * core)
    return outline(img, (24, 14, 6, 255))


# --- issue #574: the planet icons of the Nether, the Twilight Forest and The End (the map generator shows one per surface
# a vein is on; they had Vulcanus' and Nauvis' globes): a lit globe with the surface's ground and its spots
MOON = [(46, 46, 50), (84, 84, 89), (122, 122, 127), (160, 160, 165), (200, 200, 204)]   # issue #879
MOON_CRATERS = [(0.25, -0.3, 0.2), (-0.35, 0.05, 0.27), (0.3, 0.4, 0.23), (-0.15, -0.6, 0.13), (-0.25, 0.6, 0.12)]
# plan #878: the other worlds the rockets reach: ground, spots (None: none), share of spots, their grid, craters
WORLDS = {
    "mars": ([(56, 22, 14), (104, 46, 28), (156, 78, 46), (196, 112, 68), (228, 156, 108)],
             [(40, 18, 14), (74, 34, 24), (108, 54, 38), (134, 72, 50)], 0.3, 12, MOON_CRATERS[:2]),
    "callisto": ([(28, 24, 22), (54, 48, 44), (84, 76, 70), (112, 102, 94), (140, 130, 120)],
                 [(120, 130, 142), (160, 172, 184), (196, 208, 218), (232, 240, 246)], 0.2, 4, []),
    "europa": ([(110, 128, 142), (150, 168, 182), (190, 206, 218), (220, 232, 240), (246, 250, 252)], None, 0, 1, []),
    "ross128b": ([(48, 26, 12), (92, 52, 22), (140, 84, 36), (180, 118, 56), (214, 158, 90)],
                 [(14, 34, 52), (24, 58, 84), (40, 88, 118), (70, 126, 152)], 0.35, 13, []),
    "venus": ([(96, 66, 26), (142, 104, 48), (186, 146, 76), (218, 182, 112), (242, 216, 154)],
              [(130, 92, 42), (172, 130, 66), (206, 168, 98), (232, 202, 138)], 0.5, 9, []),
    "ross128ba": ([(38, 32, 46), (72, 62, 86), (112, 98, 128), (148, 132, 166), (190, 174, 206)],
                  [(28, 22, 34), (52, 44, 64), (82, 70, 96), (110, 96, 126)], 0.25, 10, MOON_CRATERS[1:]),
}
ASTEROID = [(40, 36, 32), (74, 68, 62), (110, 102, 94), (146, 136, 126), (182, 172, 160)]
ASTEROIDS = [(-0.38, -0.3, 0.42), (0.42, -0.48, 0.24), (0.36, 0.28, 0.5), (-0.5, 0.5, 0.26), (-0.05, 0.78, 0.14)]
NETHERRACK = [(40, 10, 12), (70, 18, 20), (104, 32, 30), (138, 52, 44), (170, 78, 62)]
NETHER_LAVA = [(200, 70, 10), (236, 120, 20), (255, 180, 60), (255, 230, 140)]
FOREST = [(12, 34, 18), (22, 58, 28), (36, 84, 40), (58, 112, 54), (92, 142, 72)]
FOREST_TREE = [(8, 22, 12), (16, 40, 20), (28, 62, 30)]
END_VOID = [(10, 6, 18), (22, 12, 36), (38, 22, 58), (58, 36, 84)]
END_STONE = [(150, 150, 96), (190, 190, 128), (219, 222, 158), (240, 242, 196)]


def spot(x, y, seed, scale):
    """a value in [0, 1) per cell of a grid of `scale` pixels, the same for a seed"""
    cx, cy = int(x // scale), int(y // scale)
    return ((cx * 73856093) ^ (cy * 19349663) ^ (seed * 83492791)) % 1000 / 1000


def draw_planet(kind):
    """64 x 64 RGBA: a globe lit from the upper left, its ground and spots by kind (nether, twilight, end, moon, asteroids or
    a row of WORLDS)"""
    size = 64
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c, r = size / 2, size / 2 - 2
    for y in range(size):
        for x in range(size):
            X, Y = x + 0.5, y + 0.5
            dx, dy = (X - c) / r, (Y - c) / r
            d2 = dx * dx + dy * dy
            if kind == "asteroids":   # five lumps, each lit from the upper left
                for ax, ay, ar in ASTEROIDS:
                    u, v = (dx - ax) / ar, (dy - ay) / ar
                    a = math.atan2(v, u)
                    q = math.hypot(u, v) / (0.88 + 0.12 * math.sin(3 * a + 9 * ar) * math.cos(2 * a))
                    if q <= 1:
                        px[x, y] = tone(ASTEROID, 0.5 - 0.35 * (u + v) + 0.2 * (spot(x, y, 8, 3) - 0.5))
                continue
            if d2 > 1:
                continue
            light = 0.55 + 0.45 * (-0.6 * dx - 0.6 * dy + 0.53 * math.sqrt(1 - d2))
            if kind == "nether":
                if spot(x, y, 1, 6) > 0.84 and d2 < 0.9:
                    px[x, y] = tone(NETHER_LAVA, light)
                else:
                    px[x, y] = tone(NETHERRACK, light + 0.15 * (spot(x, y, 2, 3) - 0.5))
            elif kind == "twilight":
                if spot(x, y, 3, 4) > 0.55:
                    px[x, y] = tone(FOREST_TREE, light * 0.9)
                else:
                    px[x, y] = tone(FOREST, light)
            elif kind == "moon":   # issue #879: maria and craters, a lighter rim around a darker floor
                s = light - (0.18 if spot(x, y, 6, 11) > 0.62 else 0)
                for cx, cy, cr in MOON_CRATERS:
                    q = math.hypot(dx - cx, dy - cy) / cr
                    s += -0.22 if q < 0.75 else 0.2 if q < 1.05 else 0
                px[x, y] = tone(MOON, s)
            elif kind in WORLDS:
                base, spots, share, grid, craters = WORLDS[kind]
                #  (the spots' edges wave, so they do not show the grid)
                wx, wy = x + 3 * math.sin(y * 0.45), y + 3 * math.sin(x * 0.4)
                s = light
                for cx, cy, cr in craters:
                    q = math.hypot(dx - cx, dy - cy) / cr
                    s += -0.2 if q < 0.75 else 0.18 if q < 1.05 else 0
                if kind == "europa" and min(abs(math.sin(1.6 * dx + 2.6 * dy + 0.7 + 0.7 * math.sin(4.3 * dx))),
                                           abs(math.sin(2.7 * dx - 1.2 * dy + 0.9 * math.sin(3.7 * dy + 1)))) < 0.075:
                    px[x, y] = tone(WORLDS["mars"][0], s)
                elif spots and spot(wx + 40, wy + 40, 7, grid) < share:
                    px[x, y] = tone(spots, s)
                else:
                    px[x, y] = tone(base, s)
            else:
                land = math.hypot(dx + 0.15, dy + 0.1) < 0.55 or spot(x, y, 5, 9) > 0.8
                px[x, y] = tone(END_STONE if land else END_VOID, light)
    out = img.copy()
    o = out.load()
    for y in range(size):   # a dark outline
        for x in range(size):
            if px[x, y][3] == 0 and any(0 <= x + a < size and 0 <= y + b < size and px[x + a, y + b][3] > 0
                                         for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = (10, 10, 12, 255)
    return out


SEAWEED = [(18, 52, 26), (30, 84, 40), (52, 120, 58), (90, 160, 84), (140, 196, 120)]


def draw_seaweed():
    """32 x 32 RGBA: issue #631, Pam's HarvestCraft seaweed (no texture in the checkouts): three wavy green fronds
    rising from a common base, lit from the left, with a dark outline"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = img.load()
    for i, (x0, phase, top) in enumerate(((11, 0.0, 4), (16, 1.6, 2), (21, 3.1, 6))):
        for y in range(top, 29):
            t = (29 - y) / (29 - top)
            cx = x0 + 3.0 * math.sin(phase + y * 0.45) * t + (i - 1) * 4 * t
            w = 2.6 - 1.4 * t
            for x in range(32):
                d = (x + 0.5 - cx) / w
                if abs(d) <= 1:
                    px[x, y] = tone(SEAWEED, 0.75 - 0.35 * (d + 1) / 2 + 0.15 * math.sin(y * 0.9 + i))
    out = img.copy()
    o = out.load()
    for y in range(32):
        for x in range(32):
            if px[x, y][3] and any(not (0 <= x + dx < 32 and 0 <= y + dy < 32) or px[x + dx, y + dy][3] == 0
                                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o[x, y] = (8, 24, 12, 255)
    return out


STAR = [(255, 120, 30), (255, 170, 60), (255, 215, 110), (255, 240, 180), (255, 255, 240)]


def draw_star(size=192):
    """size x size RGBA: issue #654, the godforge's star (GT renders a star over the forge while it runs): a white-hot
    core, a yellow-orange disc and a soft corona with eight faint rays, fading out to the edge"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = size / 2
    core, disc = size * 0.11, size * 0.2
    for y in range(size):
        for x in range(size):
            dx, dy = x + 0.5 - c, y + 0.5 - c
            r = math.hypot(dx, dy)
            if r <= disc:
                t = 1 - r / disc
                px[x, y] = tone(STAR, 0.55 + 0.45 * t) if r > core else STAR[-1] + (255,)
                continue
            ang = math.atan2(dy, dx)
            ray = max(0.0, math.cos(4 * ang)) ** 12
            fall = max(0.0, 1 - (r - disc) / (c - disc))
            a = int(255 * min(1.0, fall ** 2.2 * (0.55 + 0.6 * ray)))
            if a > 0:
                px[x, y] = tone(STAR, 0.25 + 0.5 * fall)[:3] + (a,)
    return img


def draw_buggy_wheel():
    """issue #911: the wheel of the Moon Buggy: a tyre with treads around a steel rim with five spokes"""
    big = 8   # drawn at 8x and scaled down for smooth edges
    img = Image.new("RGBA", (32 * big, 32 * big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = 16 * big

    def ring(r, **kw):
        d.ellipse([c - r * big, c - r * big, c + r * big, c + r * big], **kw)
    for i in range(16):
        a = math.tau * i / 16
        x, y = c + 13.6 * big * math.cos(a), c + 13.6 * big * math.sin(a)
        d.ellipse([x - 1.7 * big, y - 1.7 * big, x + 1.7 * big, y + 1.7 * big], fill=(34, 34, 38, 255))
    ring(13.6, fill=(52, 52, 58, 255))
    ring(9.4, fill=(150, 154, 164, 255), outline=(24, 24, 28, 255), width=big)
    ring(7.2, fill=(66, 68, 76, 255))
    for i in range(5):
        a = math.tau * i / 5 - math.pi / 2
        d.line([(c, c), (c + 8 * big * math.cos(a), c + 8 * big * math.sin(a))], fill=(206, 210, 218, 255), width=2 * big)
    ring(2.6, fill=(226, 228, 234, 255), outline=(90, 92, 100, 255), width=big // 2)
    return img.resize((32, 32), Image.LANCZOS)


def draw_rocket(body, band):
    """issue #615: a tier's rocket: a white hull with the tier's colour band, a red nose, fins and a flame"""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(16, 1), (12, 9), (20, 9)], fill=(200, 40, 40, 255), outline=(90, 20, 20, 255))
    d.rectangle([12, 9, 20, 24], fill=body, outline=(60, 60, 70, 255))
    d.rectangle([12, 15, 20, 18], fill=band)
    d.ellipse([14, 10, 18, 14], fill=(120, 190, 230, 255), outline=(40, 60, 80, 255))
    d.polygon([(12, 18), (7, 26), (12, 24)], fill=band, outline=(60, 60, 70, 255))
    d.polygon([(20, 18), (25, 26), (20, 24)], fill=band, outline=(60, 60, 70, 255))
    d.polygon([(13, 25), (19, 25), (16, 31)], fill=(255, 170, 40, 255))
    d.polygon([(15, 25), (17, 25), (16, 29)], fill=(255, 240, 150, 255))
    return img


# --- issue #850 (the maintainer's option B): the front marker of the square machines that turn: a dark plate with a light
# rim and an amber arrow pointing out of the machine's front; one 64 x 64 frame per direction (north, east, south, west,
# the arrow turned clockwise), drawn at scale 0.5 on the front edge by prototypes/fork-rotated-graphics.lua
MARKER = 64


def draw_direction_marker():
    """64 x 64 RGBA, north: the plate (x 8..55, y 18..45) and the arrow pointing up"""
    big = 4   # drawn at 4x and scaled down for smooth edges
    img = Image.new("RGBA", (MARKER * big, MARKER * big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([8 * big, 18 * big, 56 * big - 1, 46 * big - 1], radius=5 * big, fill=(28, 30, 34, 225),
                        outline=(196, 200, 206, 255), width=2 * big)
    d.polygon([(32 * big, 21 * big), (17 * big, 41 * big), (47 * big, 41 * big)], fill=(255, 190, 56, 255),
              outline=(120, 70, 10, 255))
    return img.resize((MARKER, MARKER), Image.LANCZOS)


def draw_direction_markers():
    """the four directions side by side (256 x 64): north, east, south, west"""
    north = draw_direction_marker()
    sheet = Image.new("RGBA", (MARKER * 4, MARKER), (0, 0, 0, 0))
    for i, angle in enumerate((0, -90, 180, 90)):   # PIL turns counter-clockwise
        sheet.paste(north.rotate(angle), (MARKER * i, 0))
    return sheet


def save_if_changed(img, path):
    if path.exists():
        old = Image.open(path).convert("RGBA")
        if old.size == img.size and old.tobytes() == img.tobytes():
            return
    img.save(path, optimize=True)
    print("written", path.relative_to(ROOT))


def drawn():
    """the drawn graphics: icon, idle sprite (the empty pot) and working strip (water, vertical frames)"""
    idle = draw_cauldron()
    save_if_changed(idle, ICONS / "cauldron.png")
    save_if_changed(idle, ENTITY / "cauldron-idle.png")
    strip = Image.new("RGBA", (32, 32 * CAULDRON_FRAMES), (0, 0, 0, 0))
    for i in range(CAULDRON_FRAMES):
        strip.paste(draw_cauldron(i), (0, 32 * i))
    save_if_changed(strip, ENTITY / "cauldron-working.png")
    #  issue #501: the Nether Portal (icon and sprite) and the Flint and Steel
    save_if_changed(draw_portal(32), ICONS / "nether-portal.png")
    save_if_changed(draw_portal(96).resize((192, 192), Image.NEAREST), ENTITY / "nether-portal.png")
    save_if_changed(draw_flint_and_steel(), ICONS / "flint-and-steel.png")
    #  issue #502: the Twilight Portal (icon and sprite, 4x4) and the Twilight Crystal
    save_if_changed(draw_twilight_portal(32), ICONS / "twilight-portal.png")
    save_if_changed(draw_twilight_portal(128).resize((256, 256), Image.NEAREST), ENTITY / "twilight-portal.png")
    save_if_changed(draw_twilight_crystal(), ICONS / "twilight-crystal.png")
    #  issue #503: the End Portal (icon and sprite, 5x5)
    save_if_changed(draw_end_portal(32), ICONS / "end-portal.png")
    save_if_changed(draw_end_portal(160).resize((320, 320), Image.NEAREST), ENTITY / "end-portal.png")
    #  issue #504: the Ender Chest and the Ender Tank
    save_if_changed(draw_ender_chest(), ICONS / "ender-chest.png")
    save_if_changed(draw_ender_tank(), ICONS / "ender-tank.png")
    #  issue #654: their entity sprites (the chest's icon at 2x, the tank drawn for its 3 x 3 at 2x)
    save_if_changed(draw_ender_chest().resize((64, 64), Image.NEAREST), ENTITY / "ender-chest.png")
    save_if_changed(draw_ender_tank_sprite().resize((192, 192), Image.NEAREST), ENTITY / "ender-tank.png")
    #  issue #555: the torch (icon and sprite)
    save_if_changed(draw_torch(), ICONS / "gt-torch.png")
    save_if_changed(draw_torch().resize((64, 64), Image.NEAREST), ENTITY / "gt-torch.png")
    #  issue #574: the planet icons of the Nether, the Twilight Forest and The End
    for planet, kind in (("gt-nether", "nether"), ("gt-twilight", "twilight"), ("gt-end", "end"), ("gt-moon", "moon"),
                         ("gt-asteroids", "asteroids"), *(("gt-" + k, k) for k in WORLDS)):
        save_if_changed(draw_planet(kind), ICONS / (planet + ".png"))
    #  issue #654: the godforge's star (its working visualisation)
    save_if_changed(draw_star(), ENTITY / "godforge-star.png")
    #  issue #631: the greenhouse's seaweed
    save_if_changed(draw_seaweed(), ICONS / "seaweed.png")
    #  issue #615: the rockets T1 to T5 (the hull grey to white, the band in the tier colour of HV, EV, IV, LuV, ZPM)
    for i, band in enumerate(((235, 140, 40), (150, 150, 160), (60, 110, 200), (200, 60, 200), (220, 220, 60)), 1):
        save_if_changed(draw_rocket((225, 225, 230, 255), band + (255,)), ICONS / f"tier-{i}-rocket.png")
    #  issue #911: the wheel of the Moon Buggy
    save_if_changed(draw_buggy_wheel(), ICONS / "buggy-wheel.png")
    #  issue #850: the front marker of the square machines that turn
    save_if_changed(draw_direction_markers(), ENTITY / "direction-marker.png")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("names", nargs="*")
    ap.add_argument("--from-file", type=Path)
    ap.add_argument("--drawn", action="store_true", help="write the graphics drawn as code (issue #431)")
    a = ap.parse_args()
    if a.drawn:
        drawn()
    names = list(a.names)
    if a.from_file:
        names += [l.strip() for l in a.from_file.read_text().splitlines() if l.strip()]
    have = existing()
    for n in names:
        if n in have:
            continue
        donor, hue = DONORS.get(n) or donor_for(n, have)
        mc = material_color(n, have) if hue is None else None
        if mc:
            img = colorize(Image.open(ICONS / f"{donor}.png"), mc)
        else:
            if hue is None:
                hue = int(hashlib.md5(n.encode()).hexdigest()[:4], 16) % 360
            img = recolor(Image.open(ICONS / f"{donor}.png"), hue)
        img.save(ICONS / f"{n}.png")
        print(f"{n:55s} <- {donor}")


if __name__ == "__main__":
    main()
