#!/usr/bin/env python3
"""Generates ALL placeholder pixel art (top-down 3/4 view, 32px tiles).

    python3 tools/gen_art.py [--preview out.png]
    godot --headless --path . --import      # let Godot pick up changes

Atlas layouts MUST match scripts/world/defs.gd:
  ground.png   : 32x32 cells, row = ground id - 1, 4 variant columns
  objects.png  : 64x64 cells, column = object id - 1 (object stands on the bottom-centre 32x32)
  creatures/*  : 96x128 sheets, 3 cols (stand, walk1, walk2) x 4 rows (down, left, right, up)
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
ITEMS = os.path.join(ASSETS, "items")
CREATURES = os.path.join(ASSETS, "creatures")
rnd = random.Random(1337)


# ================================================================= helpers
def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mul(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))),
            max(0, min(255, int(c[2] * f))), c[3])


def new(w, h=None):
    return Image.new("RGBA", (w, h or w), (0, 0, 0, 0))


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        if c[3] == 0:
            img.putpixel((x, y), c)  # explicit clear
        elif c[3] < 255:
            base = img.getpixel((x, y))
            a = c[3] / 255
            if base[3] == 0:
                img.putpixel((x, y), c)
            else:
                img.putpixel((x, y), (int(base[0] * (1 - a) + c[0] * a), int(base[1] * (1 - a) + c[1] * a),
                                      int(base[2] * (1 - a) + c[2] * a), max(base[3], c[3])))
        else:
            img.putpixel((x, y), c)


def rect(img, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, c)


def noise_rect(img, x0, y0, x1, y1, pal):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, rnd.choice(pal))


def blob(img, cx, cy, rx, ry, base, jitter=0.08, light=0.35, speck=0.0, speck_col=None):
    """Shaded ellipse lit from the top-left."""
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            d = nx * nx + ny * ny
            if d > 1.0:
                continue
            f = 1.0 + light * (-nx * 0.6 - ny * 0.8) + rnd.uniform(-jitter, jitter)
            if d > 0.8:
                f *= 0.82
            c = mul(base, f)
            if speck and rnd.random() < speck:
                c = speck_col
            put(img, x, y, c)


def shadow(img, cx, cy, rx, ry, a=70):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                put(img, x, y, (0, 0, 0, a))


# ================================================================= ground (32x32)
def g_noise(pal, extra=None):
    img = new(32)
    noise_rect(img, 0, 0, 31, 31, pal)
    if extra:
        extra(img)
    return img


def grass_extra(img):
    for _ in range(26):
        x, y = rnd.randrange(32), rnd.randrange(1, 32)
        put(img, x, y, hexc("3c8a2e")); put(img, x, y - 1, hexc("4c9e3a"))
    for _ in range(6):
        put(img, rnd.randrange(32), rnd.randrange(32), hexc("8fd66a"))


def dirt_extra(img):
    for _ in range(10):
        x, y = rnd.randrange(31), rnd.randrange(31)
        put(img, x, y, hexc("5e3e26")); put(img, x + 1, y, hexc("a37a55"))


def sand_extra(img):
    for _ in range(14):
        put(img, rnd.randrange(32), rnd.randrange(32), hexc("c4a868"))
    for _ in range(5):
        put(img, rnd.randrange(32), rnd.randrange(32), hexc("f4e2b0"))


def water_extra(img):
    for _ in range(5):
        x, y = rnd.randrange(28), rnd.randrange(32)
        for i in range(rnd.randint(3, 6)):
            put(img, x + i, y, hexc("7cc0f0"))


def mountain_tile():
    img = new(32)
    noise_rect(img, 0, 0, 31, 31, [hexc("5d5a57"), hexc("56534f"), hexc("625f5b")])
    # a few chunky boulders with bevels
    for _ in range(5):
        cx, cy = rnd.randrange(4, 28), rnd.randrange(4, 28)
        blob(img, cx, cy, rnd.uniform(5, 9), rnd.uniform(4, 7), hexc("74706b"), light=0.5)
    for _ in range(4):
        x, y = rnd.randrange(32), rnd.randrange(32)
        for _ in range(rnd.randint(3, 6)):
            put(img, x, y, hexc("3b3936")); x += rnd.choice((-1, 0, 1)); y += 1
    return img


def stone_floor():
    img = new(32)
    for y in range(32):
        for x in range(32):
            edge = x % 16 in (0,) or y % 16 in (0,)
            put(img, x, y, hexc("5f5f66") if edge else rnd.choice([hexc("8d8d95"), hexc("85858e"), hexc("92929a")]))
    return img


def wood_floor():
    img = new(32)
    for y in range(32):
        for x in range(32):
            board = y // 8
            joint = (x + board * 11) % 32 == 0
            if y % 8 == 7 or joint:
                put(img, x, y, hexc("6e4524"))
            else:
                put(img, x, y, rnd.choice([hexc("a8743f"), hexc("b07a45"), hexc("a06c3b")]))
    return img


def speckle(pal, dots, n=12):
    def f(img):
        for _ in range(n):
            put(img, rnd.randrange(32), rnd.randrange(32), rnd.choice(dots))
    return lambda: g_noise(pal, f)


def shallow_tile():
    img = g_noise([hexc("4f98c8"), hexc("4a92c2"), hexc("5aa2d0")], water_extra)
    for _ in range(10):
        put(img, rnd.randrange(32), rnd.randrange(32), hexc("c8b880"))  # sand showing through
    return img


def ice_tile():
    img = g_noise([hexc("bfe2f2"), hexc("b4dbee"), hexc("c8e8f6")])
    for _ in range(4):
        x, y = rnd.randrange(32), rnd.randrange(32)
        for i in range(rnd.randint(4, 9)):
            put(img, x + i, y + i // 2, hexc("ffffff"))
    return img


def lava_tile():
    img = new(32)
    for y in range(32):
        for x in range(32):
            v = math.sin(x * 0.4 + rnd.random() * 0.6) + math.cos(y * 0.33 + x * 0.1)
            put(img, x, y, hexc("ffd040") if v > 1.3 else (hexc("ff8a20") if v > 0.2 else hexc("d0401a")))
    for _ in range(6):
        blob(img, rnd.randrange(32), rnd.randrange(32), 2.5, 2, hexc("3a1a12"), light=0.2)
    return img


def cave_wall_tile():
    img = new(32)
    noise_rect(img, 0, 0, 31, 31, [hexc("2a2622"), hexc("26221f"), hexc("2e2a26")])
    for _ in range(4):
        blob(img, rnd.randrange(4, 28), rnd.randrange(4, 28), rnd.uniform(4, 8), rnd.uniform(3, 6), hexc("3d3732"), light=0.5)
    return img


def sandstone_floor():
    img = new(32)
    for y in range(32):
        for x in range(32):
            edge = (x + (8 if (y // 8) % 2 else 0)) % 16 == 0 or y % 8 == 0
            put(img, x, y, hexc("a8865a") if edge else rnd.choice([hexc("d4b07a"), hexc("ccaa74"), hexc("dab680")]))
    return img


def bridge_tile():
    img = new(32)
    for y in range(32):
        for x in range(32):
            plank = x // 6
            edge = x % 6 == 5
            put(img, x, y, hexc("5a3a1e") if edge else mul(rnd.choice([hexc("a8743f"), hexc("9a6a38"), hexc("b07a45")]), 0.95 + 0.1 * (plank % 2)))
    for x in range(0, 32, 6):
        put(img, x + 2, 4, hexc("3a2a1a")); put(img, x + 2, 27, hexc("3a2a1a"))  # nails
    return img


GROUND = [  # row = ground id - 1  (keep in sync with defs.gd)
    ("grass", lambda: g_noise([hexc("4f9a3c"), hexc("55a242"), hexc("4a9238"), hexc("58a646")], grass_extra)),
    ("dirt", lambda: g_noise([hexc("8a6142"), hexc("83593b"), hexc("916848")], dirt_extra)),
    ("sand", lambda: g_noise([hexc("dcc58a"), hexc("d6bd80"), hexc("e3cd94")], sand_extra)),
    ("water", lambda: g_noise([hexc("2f6fb3"), hexc("2c69ab"), hexc("3376bb")], water_extra)),
    ("mountain", mountain_tile),
    ("stone_floor", stone_floor),
    ("wood_floor", wood_floor),
    ("shallow", shallow_tile),
    ("jungle_grass", speckle([hexc("2f7a32"), hexc("2a7230"), hexc("348236")], [hexc("1f5a24"), hexc("4a9a3e")], 30)),
    ("mud", speckle([hexc("5a4a32"), hexc("54442e"), hexc("604f36")], [hexc("3e3222"), hexc("4a6a3a")], 14)),
    ("desert_sand", speckle([hexc("e6c47c"), hexc("e0bd74"), hexc("eccb86")], [hexc("c8a05a"), hexc("f6e0a8")], 20)),
    ("sandstone_floor", sandstone_floor),
    ("snow", speckle([hexc("eef4f8"), hexc("e6eef4"), hexc("f4f8fb")], [hexc("cfdde8"), hexc("ffffff")], 18)),
    ("ice", ice_tile),
    ("dry_grass", speckle([hexc("8a9a4c"), hexc("839346"), hexc("92a254")], [hexc("6a7a38"), hexc("b0b06a")], 26)),
    ("rock_ground", speckle([hexc("8a8478"), hexc("837d72"), hexc("918b7f")], [hexc("6a655c"), hexc("a8a296")], 22)),
    ("ash", speckle([hexc("4a4644"), hexc("44403e"), hexc("504c4a")], [hexc("2e2a28"), hexc("7a5040")], 20)),
    ("lava", lava_tile),
    ("cave_floor", speckle([hexc("4a4038"), hexc("443a33"), hexc("50463d")], [hexc("332b25"), hexc("5e5248")], 18)),
    ("cave_wall", cave_wall_tile),
    ("bridge", bridge_tile),
]


# ================================================================= objects (64x64, footprint = x16..47, y32..63)
BARK = hexc("6b4423")


def o_tree():
    img = new(64)
    shadow(img, 34, 58, 16, 5)
    for y in range(34, 60):
        for x in range(28, 37):
            f = 1.15 if x < 31 else (0.8 if x > 34 else 1.0)
            put(img, x, y, mul(BARK, f * rnd.uniform(0.92, 1.05)))
    leaf = hexc("3f8f3a")
    for cx, cy, rx, ry in ((22, 30, 12, 10), (42, 30, 12, 10), (32, 22, 17, 14), (32, 12, 11, 8)):
        blob(img, cx, cy, rx, ry, leaf, jitter=0.12, light=0.45, speck=0.06, speck_col=hexc("2c6a29"))
    return img


def o_pine():
    img = new(64)
    shadow(img, 33, 58, 13, 5)
    for y in range(48, 60):
        for x in range(29, 35):
            put(img, x, y, mul(BARK, 1.1 if x < 31 else 0.85))
    col = hexc("2f6e3a")
    for top, bot, half in ((4, 22, 9), (14, 36, 13), (26, 50, 16)):
        for y in range(top, bot + 1):
            w = int(half * (y - top) / (bot - top)) + 1
            for x in range(32 - w, 32 + w + 1):
                f = 1.2 if x < 32 - w // 3 else (0.8 if x > 32 + w // 3 else 1.0)
                put(img, x, y, mul(col, f * rnd.uniform(0.9, 1.08)))
    return img


def o_stump():
    img = new(64)
    shadow(img, 33, 57, 9, 3)
    for y in range(50, 58):
        for x in range(26, 39):
            put(img, x, y, mul(BARK, 1.1 if x < 30 else (0.8 if x > 35 else 1.0)))
    blob(img, 32.5, 50, 6.5, 3, hexc("c79a62"), light=0.1)
    put(img, 32, 50, hexc("8a6038")); put(img, 33, 50, hexc("8a6038"))
    return img


def o_bush(berries):
    img = new(64)
    shadow(img, 33, 58, 13, 4)
    blob(img, 32, 49, 13, 10, hexc("3d8a3a"), jitter=0.12, light=0.45, speck=0.07, speck_col=hexc("2c6a29"))
    if berries:
        for _ in range(9):
            x, y = rnd.randint(23, 40), rnd.randint(42, 55)
            rect(img, x, y, x + 1, y + 1, hexc("d0283a")); put(img, x, y, hexc("ff7080"))
    return img


def o_rock(ore=None):
    img = new(64)
    shadow(img, 33, 58, 14, 4)
    blob(img, 32, 49, 14, 11, hexc("85827d"), jitter=0.06, light=0.5)
    blob(img, 26, 45, 6, 5, hexc("95928c"), jitter=0.05, light=0.4)
    if ore:
        for _ in range(7):
            x, y = rnd.randint(22, 41), rnd.randint(42, 55)
            rect(img, x, y, x + 1, y + 1, ore[0]); put(img, x, y, ore[1])
    return img


def o_cactus():
    img = new(64)
    shadow(img, 33, 59, 9, 3)
    g = hexc("4f9a48")

    def col(x0, x1, y0, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                put(img, x, y, mul(g, 1.2 if x == x0 else (0.75 if x == x1 else 1.0)))
    col(29, 35, 26, 59)
    col(22, 26, 36, 46); col(22, 28, 46, 49)
    col(38, 42, 32, 42); col(36, 42, 42, 45)
    for y in range(28, 58, 4):
        put(img, 31, y, hexc("e8f0c0")); put(img, 34, y + 2, hexc("e8f0c0"))
    return img


def o_flowers():
    img = new(64)
    for _ in range(6):
        x, y = rnd.randint(19, 44), rnd.randint(38, 60)
        put(img, x, y + 1, hexc("3c8a2e")); put(img, x, y + 2, hexc("3c8a2e"))
        c = rnd.choice([hexc("f0e050"), hexc("f07080"), hexc("ffffff"), hexc("b080f0")])
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 0)):
            put(img, x + dx, y + dy, c)
        put(img, x, y, hexc("f0a020"))
    return img


def o_tuft():
    img = new(64)
    for _ in range(14):
        x = rnd.randint(22, 42)
        h = rnd.randint(4, 8)
        for i in range(h):
            put(img, x + (i // 3) * rnd.choice((-1, 1)), 56 - i, hexc("5fb24a") if i > h // 2 else hexc("3c8a2e"))
    return img


def o_pebbles():
    img = new(64)
    for _ in range(4):
        blob(img, rnd.randint(22, 42), rnd.randint(44, 58), rnd.uniform(2, 3.5), rnd.uniform(1.5, 2.5), hexc("8d8a85"), light=0.5)
    return img


def wall(front_fn, top_col):
    img = new(64)
    # top face (3/4 view) then front face
    for y in range(20, 36):
        for x in range(16, 48):
            put(img, x, y, mul(top_col, rnd.uniform(0.95, 1.05)))
    for x in range(16, 48):
        put(img, x, 20, mul(top_col, 1.2))
    front_fn(img)
    rect(img, 16, 63, 47, 63, (0, 0, 0, 90))
    return img


def wood_front(img):
    for y in range(36, 64):
        for x in range(16, 48):
            c = hexc("8a5a30") if (x - 16) % 8 else hexc("5a3a1e")
            put(img, x, y, mul(c, rnd.uniform(0.9, 1.05)))
    for x in range(16, 48):
        put(img, x, 36, hexc("4a2f18"))


def stone_front(img):
    for y in range(36, 64):
        for x in range(16, 48):
            row = (y - 36) // 7
            off = 6 if row % 2 else 0
            mortar = (y - 36) % 7 == 6 or (x - 16 + off) % 12 == 11
            put(img, x, y, hexc("4e4e55") if mortar else mul(hexc("85858e"), rnd.uniform(0.9, 1.06)))
    for x in range(16, 48):
        put(img, x, 36, hexc("3a3a40"))


def o_door(open_):
    img = wall(wood_front, hexc("a87444"))
    if open_:
        for y in range(38, 64):
            for x in range(21, 43):
                put(img, x, y, (0, 0, 0, 0))
        for y in range(22, 36):  # see-through top too
            for x in range(21, 43):
                put(img, x, y, (0, 0, 0, 0))
        rect(img, 21, 38, 23, 63, hexc("6b4423"))  # door swung open against the frame
    else:
        rect(img, 21, 38, 42, 63, hexc("74492a"))
        for x in (26, 32, 38):
            rect(img, x, 38, x, 63, hexc("5a3a1e"))
        rect(img, 38, 50, 39, 51, hexc("e0c050"))
    return img


def o_workbench():
    img = new(64)
    shadow(img, 33, 60, 16, 3)
    for y in range(40, 49):
        for x in range(17, 47):
            put(img, x, y, mul(hexc("b8834d"), rnd.uniform(0.93, 1.05)))
    rect(img, 17, 49, 46, 52, hexc("7a5230"))
    for x0 in (18, 43):
        rect(img, x0, 53, x0 + 2, 61, hexc("6b4423"))
    rect(img, 22, 37, 27, 39, hexc("9a9aa2")); rect(img, 25, 35, 26, 37, hexc("6b4423"))  # tools
    rect(img, 36, 38, 42, 39, hexc("d9b27a"))
    return img


def o_furnace():
    img = new(64)
    shadow(img, 33, 61, 16, 3)
    top = hexc("8d8d95")
    for y in range(24, 34):
        for x in range(17, 47):
            put(img, x, y, mul(top, rnd.uniform(0.93, 1.07)))
    stone_front_box(img, 17, 34, 46, 62)
    rect(img, 38, 12, 43, 24, hexc("6a6a72"))
    for y in range(44, 58):
        for x in range(25, 39):
            hot = y > 49 and 27 <= x <= 36
            put(img, x, y, hexc("ffd34d") if hot and rnd.random() < 0.6 else hexc("ff7a20"))
    rect(img, 25, 44, 38, 45, hexc("2a1a10"))
    return img


def stone_front_box(img, x0, y0, x1, y1):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            mortar = (y - y0) % 7 == 6 or (x - x0 + (5 if ((y - y0) // 7) % 2 else 0)) % 10 == 9
            put(img, x, y, hexc("4e4e55") if mortar else mul(hexc("7d7d85"), rnd.uniform(0.9, 1.06)))


def o_anvil():
    img = new(64)
    shadow(img, 33, 60, 14, 3)
    rect(img, 25, 50, 39, 61, hexc("6b4423"))  # wooden base
    rect(img, 25, 50, 26, 61, hexc("8a5a30"))
    D, M, L = hexc("3e3e46"), hexc("5a5a64"), hexc("8a8a96")
    rect(img, 18, 38, 46, 40, L)
    rect(img, 18, 41, 46, 44, M)
    rect(img, 14, 40, 18, 42, M)
    rect(img, 27, 45, 37, 49, D)
    return img


def o_campfire():
    img = new(64)
    for i in range(10):
        a = i / 10 * math.tau
        blob(img, 32 + math.cos(a) * 11, 54 + math.sin(a) * 5, 2.6, 2.0, hexc("7d7a75"), light=0.5)
    for (x0, y0, x1, y1) in ((24, 57, 40, 51), (24, 51, 40, 57)):
        for t in range(17):
            x = x0 + (x1 - x0) * t / 16
            y = y0 + (y1 - y0) * t / 16
            rect(img, int(x), int(y), int(x) + 1, int(y) + 1, hexc("5c3a1e"))
    for y in range(36, 55):
        w = int((y - 36) * 0.45)
        for x in range(32 - w, 33 + w):
            k = abs(x - 32) / max(1, w)
            put(img, x, y, hexc("fff2b0") if k < 0.3 and y > 44 else (hexc("ffc030") if k < 0.6 else hexc("ff6a1a")))
    return img


def o_torch():
    img = new(64)
    shadow(img, 33, 60, 5, 2)
    rect(img, 31, 32, 33, 60, hexc("6b4423"))
    rect(img, 31, 32, 31, 60, hexc("8a5a30"))
    rect(img, 29, 30, 35, 32, hexc("4a4a52"))
    for y in range(18, 30):
        w = int((y - 18) * 0.3)
        for x in range(32 - w, 33 + w):
            put(img, x, y, hexc("fff2b0") if abs(x - 32) < w * 0.4 and y > 23 else hexc("ffa020"))
    return img


def o_palm():
    img = new(64)
    shadow(img, 36, 59, 12, 4)
    x = 32.0
    for y in range(58, 20, -1):  # curved trunk
        x += 0.18
        rect(img, int(x) - 2, y, int(x) + 2, y, mul(hexc("9a7a4a"), 1.1 if (y // 3) % 2 else 0.85))
    top = (int(x), 20)
    for ang in (-160, -120, -60, -20, 30, 150, 200):
        a = math.radians(ang)
        for t in range(18):
            px = top[0] + math.cos(a) * t
            py = top[1] + math.sin(a) * t * 0.6 + (t * t) / 40.0
            rect(img, int(px), int(py), int(px) + 1, int(py) + 1, hexc("3f9a3a") if t < 13 else hexc("2f7a2c"))
    blob(img, top[0], top[1] + 2, 3, 2.5, hexc("6a4a2a"), light=0.3)
    return img


def o_jungle_tree():
    img = new(64)
    shadow(img, 33, 59, 20, 5)
    for y in range(36, 60):
        for x in range(27, 38):
            put(img, x, y, mul(hexc("5a4030"), 1.15 if x < 30 else (0.8 if x > 35 else 1.0)))
    for cx, cy, rx, ry in ((16, 30, 14, 11), (48, 30, 14, 11), (32, 20, 20, 15), (24, 12, 11, 8), (42, 12, 11, 8)):
        blob(img, cx, cy, rx, ry, hexc("1f6a2a"), jitter=0.12, light=0.45, speck=0.08, speck_col=hexc("164d1e"))
    for vx in (14, 22, 44, 52):  # hanging vines
        for y in range(34, 34 + rnd.randint(8, 16)):
            put(img, vx + (y % 3 == 0), y, hexc("2a8a34"))
    return img


def o_fern():
    img = new(64)
    for ang in range(-170, -9, 20):
        a = math.radians(ang)
        for t in range(12):
            put(img, int(32 + math.cos(a) * t), int(58 + math.sin(a) * t * 0.9), hexc("3aa040") if t < 8 else hexc("2a7a30"))
    return img


def o_vine_bush():
    img = new(64)
    shadow(img, 33, 58, 13, 4)
    blob(img, 32, 49, 13, 10, hexc("23702c"), jitter=0.12, light=0.45, speck=0.1, speck_col=hexc("164d1e"))
    for _ in range(5):
        x, y = rnd.randint(22, 42), rnd.randint(42, 56)
        for i in range(5):
            put(img, x + i % 2, y + i, hexc("6ac04a"))
    return img


def o_snow_pine():
    img = o_pine()
    for y in range(64):
        for x in range(64):
            c = img.getpixel((x, y))
            if c[3] and c[1] > c[0] + 20:  # leaves
                above = img.getpixel((x, y - 1)) if y > 0 else (0, 0, 0, 0)
                above2 = img.getpixel((x, y - 2)) if y > 1 else (0, 0, 0, 0)
                if above[3] == 0 or above2[3] == 0 or rnd.random() < 0.06:
                    img.putpixel((x, y), hexc("f4f8ff"))
    return img


def o_dead_tree():
    img = new(64)
    shadow(img, 33, 59, 9, 3)
    col = hexc("6a5a4a")

    def branch(x, y, a, length, w):
        for t in range(length):
            px, py = x + math.cos(a) * t, y + math.sin(a) * t
            rect(img, int(px), int(py), int(px) + w - 1, int(py), col)
        return x + math.cos(a) * length, y + math.sin(a) * length
    ex, ey = branch(31, 59, -math.pi / 2, 30, 4)
    for a, l in ((-2.3, 12), (-0.8, 14), (-1.9, 9), (-1.2, 10)):
        bx, by = branch(ex, ey + rnd.randint(0, 14), a, l, 2)
        branch(bx, by, a + rnd.uniform(-0.6, 0.6), 5, 1)
    return img


def o_bones():
    img = new(64)
    blob(img, 36, 54, 4.5, 3.8, hexc("ece4d2"), light=0.3)
    rect(img, 34, 53, 35, 54, hexc("2a2622")); rect(img, 37, 53, 38, 54, hexc("2a2622"))
    for (x0, y0, x1, y1) in ((22, 58, 30, 52), (24, 52, 31, 58)):
        for t in range(9):
            put(img, int(x0 + (x1 - x0) * t / 8), int(y0 + (y1 - y0) * t / 8), hexc("ece4d2"))
    return img


def o_shell():
    img = new(64)
    for i in range(6):
        a = math.radians(-160 + i * 28)
        for t in range(6):
            put(img, int(32 + math.cos(a) * t), int(56 + math.sin(a) * t * 0.8), hexc("f0b8a8") if i % 2 else hexc("f8d8c8"))
    return img


def o_driftwood():
    img = new(64)
    shadow(img, 32, 58, 14, 3)
    for t in range(26):
        x, y = 19 + t, 54 + int(math.sin(t * 0.3) * 1.5)
        rect(img, x, y, x, y + 3, mul(hexc("9a8a72"), 1.1 if t % 4 else 0.85))
    return img


def o_crystal(col):
    img = new(64)
    shadow(img, 33, 59, 10, 3)
    for (bx, h, w) in ((28, 22, 4), (33, 30, 5), (39, 18, 4), (24, 14, 3)):
        for y in range(58 - h, 59):
            k = (y - (58 - h)) / h
            ww = max(1, int(w * min(1.0, k * 2.5)))
            for x in range(bx - ww, bx + ww + 1):
                put(img, x, y, mul(col, 1.35 if x < bx else 0.85))
    return img


def o_mushroom():
    img = new(64)
    for (cx, cy, r) in ((30, 52, 5), (38, 56, 3.5)):
        rect(img, int(cx) - 1, int(cy), int(cx) + 1, int(cy + r + 2), hexc("eee6d6"))
        blob(img, cx, cy, r, r * 0.7, hexc("d0283a"), light=0.4)
        put(img, int(cx) - 2, int(cy) - 1, hexc("ffffff")); put(img, int(cx) + 1, int(cy) - 2, hexc("ffffff"))
    return img


def o_cave_entrance():
    img = new(64)
    shadow(img, 32, 60, 26, 4)
    blob(img, 32, 40, 30, 22, hexc("6e6a64"), jitter=0.06, light=0.5)
    blob(img, 20, 30, 12, 9, hexc("7c7872"), light=0.4)
    blob(img, 44, 32, 12, 9, hexc("76726c"), light=0.4)
    for y in range(40, 62):
        for x in range(18, 47):
            if ((x - 32) / 13.5) ** 2 + ((y - 62) / 20) ** 2 <= 1:
                put(img, x, y, hexc("0c0a09") if y > 44 else hexc("1e1a17"))
    return img


def o_cave_exit():
    img = new(64)
    for y in range(28, 62):
        for x in range(20, 45):
            d = ((x - 32) / 13) ** 2 + ((y - 45) / 17) ** 2
            if d <= 1:
                put(img, x, y, (255, 240, 200, int(90 * (1 - d))))
    for x0 in (25, 38):
        rect(img, x0, 14, x0 + 1, 60, hexc("7a5230"))
    for y in range(18, 60, 6):
        rect(img, 25, y, 39, y + 1, hexc("9a6a3a"))
    return img


def o_chest(open_):
    img = new(64)
    shadow(img, 33, 60, 14, 3)
    rect(img, 20, 46, 44, 59, hexc("8a5a30"))
    rect(img, 20, 46, 44, 47, hexc("6a4422"))
    for x in (20, 31, 32, 44):
        rect(img, x, 46, x, 59, hexc("d0a040"))
    if open_:
        rect(img, 20, 36, 44, 45, hexc("5a3a1e"))
        rect(img, 22, 46, 42, 49, hexc("f0c840"))
        put(img, 26, 47, hexc("ffffff")); put(img, 36, 48, hexc("ffffff"))
    else:
        rect(img, 20, 40, 44, 46, hexc("9a6a3a"))
        rect(img, 20, 40, 44, 41, hexc("b07a45"))
        rect(img, 31, 44, 33, 49, hexc("e0b040"))
    return img


def o_tent():
    img = new(64)
    shadow(img, 33, 60, 18, 4)
    for y in range(26, 60):
        w = int((y - 26) * 0.5) + 1
        for x in range(32 - w, 33 + w):
            put(img, x, y, mul(hexc("c8b088"), 1.12 if x < 32 else 0.88))
    for y in range(44, 60):
        w = int((y - 44) * 0.3)
        for x in range(32 - w, 33 + w):
            put(img, x, y, hexc("3a2a1e"))
    rect(img, 31, 22, 32, 27, hexc("6b4423"))
    return img


def o_fence():
    img = new(64)
    for x0 in (17, 31, 45):
        rect(img, x0, 42, x0 + 2, 60, hexc("7a5230")); rect(img, x0, 42, x0, 60, hexc("9a6a3a"))
    for y0 in (46, 53):
        rect(img, 16, y0, 47, y0 + 1, hexc("8a5a30"))
    return img


def o_ruin_wall():
    img = wall(stone_front, hexc("9a9aa3"))
    for x in range(16, 48):
        cut = int(abs(math.sin(x * 0.45)) * 18 + rnd.randint(0, 5))
        for y in range(20, 20 + cut):
            put(img, x, y, (0, 0, 0, 0))
    for _ in range(40):
        put(img, rnd.randint(16, 47), rnd.randint(38, 62), hexc("4a7a3a"))  # moss
    return img


def o_sandstone_wall():
    img = wall(stone_front, hexc("d8b882"))
    for y in range(64):
        for x in range(64):
            c = img.getpixel((x, y))
            if c[3] and abs(c[0] - c[1]) < 12:  # grey -> sandstone
                img.putpixel((x, y), (min(255, int(c[0] * 1.25)), int(c[1] * 1.02), int(c[2] * 0.72), c[3]))
    return img


def o_crate():
    img = new(64)
    shadow(img, 33, 60, 12, 3)
    rect(img, 22, 36, 42, 42, hexc("b8834d"))
    rect(img, 22, 42, 42, 59, hexc("9a6a3a"))
    for (x0, y0, x1, y1) in ((22, 42, 42, 59), (42, 42, 22, 59)):
        for t in range(21):
            put(img, int(x0 + (x1 - x0) * t / 20), int(y0 + (y1 - y0) * t / 20), hexc("6e4524"))
    rect(img, 22, 42, 42, 42, hexc("6e4524"))
    return img


def o_boulder():
    img = new(64)
    shadow(img, 33, 59, 20, 5)
    blob(img, 32, 44, 20, 16, hexc("7f7a72"), jitter=0.05, light=0.55)
    blob(img, 24, 36, 9, 7, hexc("908b83"), light=0.4)
    return img


def recolor_rock(base, spots):
    return lambda: o_rock((spots[0], spots[1])) if base is None else tint_rock(base, spots)


def tint_rock(base, spots):
    img = new(64)
    shadow(img, 33, 58, 14, 4)
    blob(img, 32, 49, 14, 11, base, jitter=0.06, light=0.5)
    blob(img, 26, 45, 6, 5, mul(base, 1.12), jitter=0.05, light=0.4)
    if spots:
        for _ in range(7):
            x, y = rnd.randint(22, 41), rnd.randint(42, 55)
            rect(img, x, y, x + 1, y + 1, spots[0]); put(img, x, y, spots[1])
    return img



# ---------------------------------------------------------------- vegetation + structure pieces
def o_oak_small():
    img = new(64)
    shadow(img, 33, 58, 10, 3)
    for y in range(44, 59):
        rect(img, 30, y, 34, y, mul(BARK, 1.1 if y % 3 else 0.9))
    for cx, cy, rx, ry in ((32, 38, 11, 9), (26, 42, 6, 5), (38, 42, 6, 5)):
        blob(img, cx, cy, rx, ry, hexc("4a9a3e"), jitter=0.12, light=0.45, speck=0.06, speck_col=hexc("357a31"))
    return img


def o_birch():
    img = new(64)
    shadow(img, 33, 59, 12, 4)
    for y in range(26, 60):
        for x in range(30, 35):
            c = hexc("eeeae0") if (y * 7 + x) % 11 else hexc("2a2a2a")
            put(img, x, y, mul(c, 1.05 if x < 32 else 0.88))
    for cx, cy, rx, ry in ((32, 18, 12, 12), (24, 24, 8, 7), (40, 24, 8, 7)):
        blob(img, cx, cy, rx, ry, hexc("8cc04a"), jitter=0.14, light=0.45, speck=0.08, speck_col=hexc("6aa03a"))
    return img


def o_old_oak():
    img = new(64)
    shadow(img, 33, 59, 22, 5)
    for y in range(32, 60):
        w = 6 + (y - 32) // 5
        for x in range(32 - w, 33 + w):
            put(img, x, y, mul(hexc("5a3e26"), (1.15 if x < 30 else (0.8 if x > 35 else 1.0)) * rnd.uniform(0.9, 1.05)))
    for _ in range(40):
        put(img, rnd.randint(26, 38), rnd.randint(36, 58), hexc("4a8a3a"))  # moss
    for cx, cy, rx, ry in ((14, 28, 14, 11), (50, 28, 14, 11), (32, 18, 22, 16), (20, 10, 11, 8), (44, 10, 11, 8)):
        blob(img, cx, cy, rx, ry, hexc("2f7a32"), jitter=0.12, light=0.45, speck=0.08, speck_col=hexc("235e26"))
    return img


def o_fallen_log():
    img = new(64)
    shadow(img, 32, 59, 22, 3)
    for x in range(10, 54):
        for y in range(48, 57):
            put(img, x, y, mul(BARK, (1.2 if y < 50 else (0.75 if y > 54 else 1.0)) * rnd.uniform(0.9, 1.05)))
    blob(img, 54, 52, 2.5, 4.5, hexc("c79a62"), light=0.1)
    for _ in range(25):
        put(img, rnd.randint(12, 50), rnd.randint(47, 50), hexc("4a8a3a"))
    return img


def o_mossy_rock():
    img = tint_rock(hexc("7a7a72"), None)
    for _ in range(60):
        x, y = rnd.randint(20, 44), rnd.randint(38, 50)
        if img.getpixel((x, y))[3]:
            put(img, x, y, rnd.choice([hexc("4a8a3a"), hexc("5a9a44")]))
    return img


def o_rock_cluster():
    img = new(64)
    shadow(img, 33, 59, 16, 4)
    for cx, cy, r in ((24, 52, 6), (38, 50, 8), (31, 56, 5), (44, 56, 4)):
        blob(img, cx, cy, r, r * 0.8, hexc("85827d"), light=0.5)
    return img


def o_reeds():
    img = new(64)
    for _ in range(12):
        x = rnd.randint(22, 42)
        h = rnd.randint(10, 18)
        for i in range(h):
            put(img, x + (i // 6), 60 - i, hexc("6a9a3a") if i < h - 3 else hexc("8a6a3a"))
    return img


def o_lily():
    img = new(64)
    for cx, cy in ((28, 52), (37, 56)):
        blob(img, cx, cy, 5, 3, hexc("3a9a3a"), light=0.4)
        put(img, cx, cy, hexc("2a6a2a"))
    blob(img, 29, 51, 1.5, 1.5, hexc("f8c0d8"), light=0.1)
    return img


def o_sapling():
    img = new(64)
    rect(img, 32, 48, 32, 59, BARK)
    blob(img, 32, 46, 5, 4, hexc("5aaa44"), light=0.4)
    return img


def o_web():
    img = new(64)
    c = (240, 240, 250, 200)
    for k in range(8):
        a = k * math.tau / 8
        for t in range(16):
            put(img, int(32 + math.cos(a) * t), int(46 + math.sin(a) * t * 0.8), c)
    for r in (5, 10, 15):
        for k in range(48):
            a = k * math.tau / 48
            put(img, int(32 + math.cos(a) * r), int(46 + math.sin(a) * r * 0.8), c)
    return img


def o_egg_sac():
    img = o_web()
    for cx, cy in ((30, 50), (36, 48), (33, 54)):
        blob(img, cx, cy, 4, 3.5, hexc("e8e4d0"), light=0.4)
    return img


def o_den():
    img = new(64)
    shadow(img, 32, 60, 20, 4)
    for cx, cy, r in ((18, 48, 9), (46, 48, 9), (32, 42, 12)):
        blob(img, cx, cy, r, r * 0.8, hexc("7d7a75"), light=0.5)
    for y in range(46, 62):
        for x in range(22, 43):
            if ((x - 32) / 10) ** 2 + ((y - 62) / 14) ** 2 <= 1:
                put(img, x, y, hexc("14100e"))
    put(img, 20, 60, hexc("ece4d2")); put(img, 21, 59, hexc("ece4d2")); put(img, 44, 61, hexc("ece4d2"))
    return img


def o_bear_cave():
    img = o_cave_entrance()
    for _ in range(30):
        put(img, rnd.randint(8, 56), rnd.randint(20, 40), hexc("4a8a3a"))
    return img


def o_totem():
    img = new(64)
    shadow(img, 33, 60, 8, 3)
    for y in range(18, 60):
        rect(img, 28, y, 36, y, mul(hexc("8a5a30"), 1.1 if (y // 9) % 2 else 0.9))
    for y0, col in ((20, hexc("d03020")), (30, hexc("e0c040")), (40, hexc("3a7ad0"))):
        rect(img, 29, y0, 30, y0 + 2, BLACK); rect(img, 34, y0, 35, y0 + 2, BLACK)
        rect(img, 30, y0 + 5, 34, y0 + 6, col)
    rect(img, 22, 22, 27, 24, hexc("8a5a30")); rect(img, 37, 22, 42, 24, hexc("8a5a30"))
    blob(img, 32, 14, 5, 4, hexc("ece4d2"), light=0.3)  # skull on top
    put(img, 30, 14, BLACK); put(img, 34, 14, BLACK)
    return img


def o_watchtower():
    img = new(64)
    shadow(img, 33, 61, 18, 4)
    for x0 in (18, 44):
        rect(img, x0, 14, x0 + 2, 61, hexc("6b4423"))
    for t in range(40):
        put(img, 20 + t * 24 // 40, 60 - t, hexc("5a3a1e")); put(img, 44 - t * 24 // 40, 60 - t, hexc("5a3a1e"))
    rect(img, 14, 8, 50, 16, hexc("8a5a30")); rect(img, 14, 8, 50, 9, hexc("b07a45"))
    for x in range(16, 50, 5):
        rect(img, x, 2, x + 1, 8, hexc("7a5230"))
    rect(img, 14, 1, 50, 2, hexc("6a4422"))
    return img


def o_grave():
    img = new(64)
    shadow(img, 33, 59, 9, 3)
    blob(img, 32, 54, 8, 3, hexc("5a4a32"), light=0.2)
    for y in range(36, 56):
        w = 6 if y > 40 else int(6 * math.sqrt(max(0, 1 - ((40 - y) / 5.0) ** 2)))
        for x in range(32 - w, 33 + w):
            put(img, x, y, mul(hexc("8a8a92"), 1.1 if x < 31 else 0.85))
    rect(img, 30, 42, 34, 42, hexc("5a5a62")); rect(img, 32, 40, 32, 46, hexc("5a5a62"))
    return img


def o_fairy_stone():
    img = new(64)
    for y in range(22, 62):
        for x in range(10, 54):
            d = ((x - 32) / 20) ** 2 + ((y - 48) / 14) ** 2
            if d < 1:
                put(img, x, y, (200, 255, 230, int(80 * (1 - d))))
    for y in range(36, 58):
        w = 5 - abs(y - 46) // 4
        for x in range(32 - w, 33 + w):
            put(img, x, y, mul(hexc("a0e8d0"), 1.2 if x < 32 else 0.85))
    return img


def o_statue():
    img = new(64)
    shadow(img, 33, 60, 12, 3)
    rect(img, 22, 52, 42, 60, hexc("7a7a82"))
    rect(img, 22, 52, 42, 53, hexc("9a9aa2"))
    rect(img, 28, 30, 36, 51, hexc("9a9aa2")); rect(img, 28, 30, 29, 51, hexc("b0b0b8"))
    blob(img, 32, 25, 5, 5, hexc("a0a0a8"), light=0.4)
    rect(img, 24, 32, 27, 44, hexc("8a8a92")); rect(img, 37, 32, 40, 44, hexc("8a8a92"))
    for _ in range(25):
        put(img, rnd.randint(22, 42), rnd.randint(40, 60), hexc("4a8a3a"))
    return img


def o_well():
    img = new(64)
    shadow(img, 33, 60, 14, 3)
    blob(img, 32, 52, 12, 6, hexc("85858e"), light=0.4)
    blob(img, 32, 51, 8, 3.5, hexc("1a2a3a"), light=0.1)
    for x0 in (20, 43):
        rect(img, x0, 26, x0 + 1, 52, hexc("6b4423"))
    for y in range(20, 28):
        w = (y - 20) * 2
        rect(img, 32 - w, y, 32 + w, y, hexc("8a3a2a"))
    rect(img, 22, 34, 42, 34, hexc("5a3a1e"))
    return img


def o_crops():
    img = new(64)
    for row in range(3):
        for k in range(5):
            x = 20 + k * 6 + (row % 2) * 2
            y = 44 + row * 6
            for i in range(8):
                put(img, x, y + 8 - i, hexc("8aa040") if i < 5 else hexc("e0c050"))
            put(img, x + 1, y, hexc("e0c050"))
    return img


def o_scarecrow():
    img = new(64)
    shadow(img, 33, 60, 7, 2)
    rect(img, 31, 26, 33, 60, hexc("6b4423"))
    rect(img, 20, 32, 44, 34, hexc("6b4423"))
    rect(img, 26, 32, 38, 46, hexc("8a6a3a"))
    blob(img, 32, 24, 5, 5, hexc("d8b870"), light=0.3)
    rect(img, 25, 18, 39, 19, hexc("5a3a1e")); rect(img, 28, 14, 36, 18, hexc("5a3a1e"))
    put(img, 30, 24, BLACK); put(img, 34, 24, BLACK)
    return img


def o_wagon():
    img = new(64)
    shadow(img, 33, 60, 22, 4)
    rect(img, 10, 38, 50, 50, hexc("8a5a30")); rect(img, 10, 38, 50, 40, hexc("b07a45"))
    for x in range(10, 51, 8):
        rect(img, x, 40, x, 50, hexc("5a3a1e"))
    for cx in (16, 44):
        for k in range(24):
            a = k * math.tau / 24
            put(img, int(cx + math.cos(a) * 6), int(54 + math.sin(a) * 6), hexc("4a3020"))
        put(img, cx, 54, hexc("2a1a10"))
    rect(img, 50, 46, 60, 47, hexc("6b4423"))
    return img


def o_barrel():
    img = new(64)
    shadow(img, 33, 60, 9, 3)
    for y in range(40, 60):
        w = 8 - abs(y - 50) // 4
        for x in range(32 - w, 33 + w):
            put(img, x, y, mul(hexc("8a5a30"), 1.15 if x < 31 else 0.85))
    for y in (43, 56):
        rect(img, 25, y, 39, y, hexc("4a4a52"))
    blob(img, 32, 40, 7, 2, hexc("6b4423"), light=0.2)
    return img


def o_logpile():
    img = new(64)
    shadow(img, 33, 60, 18, 3)
    for row, (y0, n) in enumerate(((52, 4), (46, 3), (40, 2))):
        for k in range(n):
            cx = 32 - (n - 1) * 5 + k * 10
            blob(img, cx, y0, 5, 4.5, hexc("c79a62"), light=0.2)
            blob(img, cx, y0, 2, 1.8, hexc("8a6038"), light=0.1)
    return img


def o_ashpit():
    img = new(64)
    for i in range(9):
        a = i / 9 * math.tau
        blob(img, 32 + math.cos(a) * 9, 54 + math.sin(a) * 4, 2.4, 1.8, hexc("7d7a75"), light=0.5)
    blob(img, 32, 54, 6, 3, hexc("3a3634"), light=0.1, speck=0.2, speck_col=hexc("6a4a3a"))
    return img


def o_log_seat():
    img = new(64)
    shadow(img, 32, 59, 14, 3)
    for x in range(18, 46):
        for y in range(50, 56):
            put(img, x, y, mul(BARK, 1.2 if y < 52 else 0.9))
    blob(img, 46, 53, 2, 3, hexc("c79a62"), light=0.1)
    return img


def o_rack():
    img = new(64)
    shadow(img, 33, 60, 14, 3)
    for x0 in (18, 45):
        rect(img, x0, 30, x0 + 1, 60, hexc("6b4423"))
    rect(img, 18, 32, 46, 33, hexc("6b4423"))
    for x0 in (22, 30, 38):
        rect(img, x0, 34, x0 + 4, 46, hexc("a07850"))  # drying hides
    return img


def o_rubble():
    img = new(64)
    for _ in range(7):
        blob(img, rnd.randint(20, 44), rnd.randint(46, 58), rnd.uniform(2, 4), rnd.uniform(1.5, 3), hexc("8a8a92"), light=0.5)
    return img


def o_goo():
    img = new(64)
    blob(img, 32, 54, 12, 5, (110, 210, 90, 170), light=0.3)
    blob(img, 28, 52, 3, 1.5, (230, 255, 220, 200), light=0.1)
    return img


def o_flowers2():
    img = new(64)
    for _ in range(9):
        x, y = rnd.randint(18, 46), rnd.randint(40, 60)
        c = rnd.choice([hexc("f0e050"), hexc("ffffff"), hexc("f07080"), hexc("80a0ff")])
        put(img, x, y + 1, hexc("3c8a2e")); put(img, x, y, c); put(img, x + 1, y, c)
    return img


def o_slime_trap():
    img = new(64)
    blob(img, 32, 54, 13, 5.5, (90, 230, 120, 190), light=0.3)
    for (x, y) in ((25, 52), (36, 55), (30, 57)):
        blob(img, x, y, 2, 1.2, (220, 255, 230, 220), light=0.1)
    return img


def o_spike_trap():
    img = new(64)
    rect(img, 19, 50, 45, 60, hexc("6b4423")); rect(img, 19, 50, 45, 51, hexc("8a5a30"))
    for x in range(21, 45, 4):
        for y0 in (52, 56):
            for t in range(5):
                put(img, x + (t > 2), y0 - t, hexc("e8e0d0") if t > 2 else hexc("6a5a4a"))
    return img


def o_tripwire():
    img = new(64)
    for x0 in (16, 46):
        rect(img, x0, 46, x0 + 1, 58, hexc("6b4423"))
    for x in range(17, 47):
        put(img, x, 50 + (1 if 26 < x < 36 else 0), hexc("a07850"))
    return img


def o_web_trap():
    img = o_web()
    for _ in range(14):
        put(img, rnd.randint(20, 44), rnd.randint(36, 56), (255, 255, 255, 230))
    return img


def o_barricade():
    img = wall(wood_front, hexc("a87444"))
    for x in range(14, 50, 5):
        for t in range(9):
            put(img, x - t // 2, 44 - t, hexc("e8e0d0") if t > 5 else hexc("8a7a6a"))
            put(img, x - t // 2, 56 - t, hexc("e8e0d0") if t > 5 else hexc("8a7a6a"))
    return img


def o_bone_lure():
    img = new(64)
    shadow(img, 32, 59, 12, 3)
    for (x0, y0, x1, y1) in ((20, 58, 30, 52), (24, 52, 34, 58), (34, 58, 44, 54), (28, 55, 40, 55)):
        for t in range(11):
            put(img, int(x0 + (x1 - x0) * t / 10), int(y0 + (y1 - y0) * t / 10), hexc("ece4d2"))
    blob(img, 32, 49, 5, 4.2, hexc("ece4d2"), light=0.3)
    rect(img, 29, 48, 30, 49, BLACK); rect(img, 34, 48, 35, 49, BLACK)
    return img


def o_coin_lure():
    img = new(64)
    shadow(img, 32, 59, 10, 3)
    blob(img, 32, 52, 8, 7, hexc("8a5a30"), light=0.4)
    rect(img, 29, 44, 35, 46, hexc("6b4423"))
    for (x, y) in ((22, 57), (40, 56), (26, 59), (37, 59), (44, 58)):
        blob(img, x, y, 2.2, 1.5, hexc("f0c840"), light=0.4)
    return img


def o_meat_bait():
    img = new(64)
    rect(img, 31, 34, 32, 60, hexc("6b4423"))
    blob(img, 32, 40, 6, 5, hexc("c84a4a"), light=0.4)
    rect(img, 36, 40, 40, 41, hexc("eee6d6"))
    return img


def o_alchemy_table():
    img = o_workbench()
    for (x, col) in ((22, hexc("e8304a")), (30, hexc("50c050")), (38, hexc("8040c0"))):
        rect(img, x, 34, x + 1, 36, hexc("c8d6e0"))
        blob(img, x + 0.5, 38.5, 2.6, 2.4, col, light=0.4)
    return img


def o_queen_mound():
    img = new(64)
    shadow(img, 33, 60, 22, 5)
    blob(img, 32, 46, 22, 15, hexc("8a6142"), jitter=0.1, light=0.5, speck=0.15, speck_col=hexc("6a4a32"))
    for cx, cy in ((26, 38), (38, 40), (32, 48)):
        blob(img, cx, cy, 3, 2, hexc("2a1a10"), light=0.1)
    return img


OBJECTS = [  # column = object id - 1 (keep in sync with defs.gd)
    ("tree", o_tree), ("pine", o_pine), ("stump", o_stump),
    ("bush", lambda: o_bush(True)), ("bush_empty", lambda: o_bush(False)),
    ("rock", lambda: o_rock()), ("copper_rock", lambda: o_rock((hexc("c86e38"), hexc("f0a060")))),
    ("iron_rock", lambda: o_rock((hexc("b0907a"), hexc("ecd6c0")))),
    ("cactus", o_cactus), ("flowers", o_flowers), ("tuft", o_tuft), ("pebbles", o_pebbles),
    ("wood_wall", lambda: wall(wood_front, hexc("a87444"))),
    ("stone_wall", lambda: wall(stone_front, hexc("9a9aa3"))),
    ("door", lambda: o_door(False)), ("door_open", lambda: o_door(True)),
    ("workbench", o_workbench), ("furnace", o_furnace), ("anvil", o_anvil),
    ("campfire", o_campfire), ("torch", o_torch),
    ("palm", o_palm), ("jungle_tree", o_jungle_tree), ("fern", o_fern), ("vine_bush", o_vine_bush),
    ("snow_pine", o_snow_pine), ("ice_rock", lambda: tint_rock(hexc("a8d4ea"), (hexc("e8f8ff"), hexc("ffffff")))),
    ("silver_rock", lambda: o_rock((hexc("c8ccd8"), hexc("ffffff")))), ("dead_tree", o_dead_tree),
    ("sandstone_rock", lambda: tint_rock(hexc("c89a62"), (hexc("a87a48"), hexc("e0b880")))),
    ("gold_rock", lambda: o_rock((hexc("e0b020"), hexc("fff080")))), ("bones", o_bones), ("shell", o_shell),
    ("driftwood", o_driftwood), ("obsidian_rock", lambda: tint_rock(hexc("2a2234"), (hexc("6a4a8a"), hexc("b090e0")))),
    ("fire_crystal", lambda: o_crystal(hexc("ff6a2a"))), ("coal_rock", lambda: o_rock((hexc("1a1a1a"), hexc("3a3a3a")))),
    ("gem_rock", lambda: o_rock((hexc("a040e0"), hexc("60e0ff")))), ("mushroom", o_mushroom),
    ("cave_entrance", o_cave_entrance), ("cave_exit", o_cave_exit),
    ("chest", lambda: o_chest(False)), ("chest_open", lambda: o_chest(True)),
    ("tent", o_tent), ("fence", o_fence), ("ruin_wall", o_ruin_wall), ("sandstone_wall", o_sandstone_wall),
    ("crate", o_crate), ("boulder", o_boulder), ("anthill", lambda: anthill()),
    ("oak_small", o_oak_small), ("birch", o_birch), ("old_oak", o_old_oak), ("fallen_log", o_fallen_log),
    ("mossy_rock", o_mossy_rock), ("rock_cluster", o_rock_cluster), ("reeds", o_reeds), ("lily", o_lily),
    ("sapling", o_sapling), ("web", o_web), ("egg_sac", o_egg_sac), ("den", o_den), ("bear_cave", o_bear_cave),
    ("totem", o_totem), ("watchtower", o_watchtower), ("grave", o_grave), ("fairy_stone", o_fairy_stone),
    ("statue", o_statue), ("well", o_well), ("crops", o_crops), ("scarecrow", o_scarecrow), ("wagon", o_wagon),
    ("barrel", o_barrel), ("logpile", o_logpile), ("ashpit", o_ashpit), ("log_seat", o_log_seat), ("rack", o_rack),
    ("rubble", o_rubble), ("goo", o_goo), ("flowers2", o_flowers2), ("queen_mound", o_queen_mound),
    ("slime_trap", o_slime_trap), ("spike_trap", o_spike_trap), ("tripwire", o_tripwire), ("web_trap", o_web_trap),
    ("barricade", o_barricade), ("bone_lure", o_bone_lure), ("coin_lure", o_coin_lure), ("meat_bait", o_meat_bait),
    ("alchemy_table", o_alchemy_table),
]


# ================================================================= creatures (32x32 frames)
def humanoid(pal, skeleton=False):
    sheet = new(96, 128)
    for row, d in enumerate(("down", "left", "right", "up")):
        for col in range(3):
            img = new(32)
            draw_humanoid(img, pal, "right" if d == "left" else d, col, skeleton)
            if d == "left":
                img = img.transpose(Image.FLIP_LEFT_RIGHT)
            sheet.paste(img, (col * 32, row * 32))
    return sheet


def draw_humanoid(img, p, d, frame, skel):
    S, H, T, P, B = p["skin"], p["hair"], p["shirt"], p["pants"], p["boots"]
    shadow(img, 16, 29, 7, 2.5)
    lift = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[frame]
    if d in ("down", "up"):
        # legs
        for i, x0 in enumerate((12, 17)):
            y1 = 29 - lift[i]
            rect(img, x0, 22, x0 + 2, y1, P)
            rect(img, x0, y1 - 1, x0 + 2, y1, B)
        # torso
        for y in range(13, 23):
            for x in range(11, 22):
                c = T if not skel or y % 3 else mul(T, 0.55)
                put(img, x, y, mul(c, 0.82 if x >= 20 else 1.0))
        rect(img, 11, 21, 21, 21, mul(P, 0.7))
        # arms (swing opposite to legs)
        sw = {0: (0, 0), 1: (0, 1), 2: (1, 0)}[frame]
        for i, x0 in enumerate((9, 22)):
            yo = sw[i]
            rect(img, x0, 14 + yo, x0 + 1, 19 + yo, mul(T, 0.9))
            rect(img, x0, 20 + yo, x0 + 1, 21 + yo, S)
        # head
        blob(img, 16, 8.5, 5.6, 5.6, S, jitter=0.02, light=0.2)
        if d == "down":
            if not skel:
                rect(img, 11, 3, 21, 5, H); rect(img, 11, 6, 11, 9, H); rect(img, 21, 6, 21, 9, H)
                rect(img, 13, 8, 13, 9, hexc("1d1d1d")); rect(img, 18, 8, 18, 9, hexc("1d1d1d"))
            else:
                rect(img, 13, 7, 14, 9, hexc("1d1d1d")); rect(img, 17, 7, 18, 9, hexc("1d1d1d"))
                rect(img, 14, 11, 17, 11, hexc("4a4a4a"))
        else:
            if not skel:
                blob(img, 16, 8, 5.7, 5.6, H, jitter=0.05, light=0.25)
    else:  # right profile
        legs = {0: ((14, 0),), 1: ((12, 0), (18, 0)), 2: ((13, 1), (17, 0))}[frame]
        for x0, up in legs:
            rect(img, x0, 22, x0 + 2, 29 - up, P)
            rect(img, x0, 28 - up, x0 + 3, 29 - up, B)
        for y in range(13, 23):
            for x in range(13, 20):
                c = T if not skel or y % 3 else mul(T, 0.55)
                put(img, x, y, mul(c, 0.85 if x <= 13 else 1.0))
        rect(img, 13, 21, 19, 21, mul(P, 0.7))
        ax = {0: 0, 1: 2, 2: -2}[frame]
        rect(img, 15 + ax, 14, 16 + ax, 19, mul(T, 0.8))
        rect(img, 15 + ax, 20, 16 + ax, 21, S)
        blob(img, 16.5, 8.5, 5.2, 5.6, S, jitter=0.02, light=0.2)
        if not skel:
            rect(img, 12, 3, 20, 5, H); rect(img, 12, 6, 14, 11, H)
            rect(img, 19, 8, 19, 9, hexc("1d1d1d"))
        else:
            rect(img, 18, 7, 19, 9, hexc("1d1d1d"))


def wolf():
    sheet = new(96, 128)
    G, D, L = hexc("8a8580"), hexc("5e5a56"), hexc("b5b0aa")
    for row, d in enumerate(("down", "left", "right", "up")):
        for col in range(3):
            img = new(32)
            shadow(img, 16, 28, 10, 3)
            if d in ("left", "right"):
                lo = {0: (0, 0, 0, 0), 1: (2, 0, 0, 2), 2: (0, 2, 2, 0)}[col]
                for i, x0 in enumerate((8, 11, 19, 22)):
                    rect(img, x0, 21, x0 + 1, 28 - lo[i], D if i % 2 else G)
                blob(img, 15, 18, 10, 5, G, light=0.4)
                rect(img, 3, 13, 6, 15, G); rect(img, 2, 12, 3, 13, L)  # tail
                blob(img, 24, 14, 5, 4.5, G, light=0.4)
                rect(img, 27, 14, 30, 17, G); put(img, 30, 15, hexc("1d1d1d"))
                rect(img, 22, 8, 23, 10, D); rect(img, 25, 8, 26, 10, D)  # ears
                put(img, 26, 13, hexc("f0d030"))
                rect(img, 10, 20, 22, 20, L)
                if d == "left":
                    img = img.transpose(Image.FLIP_LEFT_RIGHT)
            elif d == "down":
                lo = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[col]
                blob(img, 16, 18, 7, 7, mul(G, 0.9), light=0.3)
                rect(img, 12, 22, 13, 28 - lo[0], G); rect(img, 19, 22, 20, 28 - lo[1], G)
                blob(img, 16, 13, 6, 5.5, G, light=0.4)
                rect(img, 10, 6, 12, 9, D); rect(img, 20, 6, 22, 9, D)
                rect(img, 14, 15, 18, 18, L); rect(img, 15, 15, 17, 16, hexc("1d1d1d"))
                put(img, 13, 12, hexc("f0d030")); put(img, 19, 12, hexc("f0d030"))
            else:
                lo = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[col]
                rect(img, 12, 22, 13, 28 - lo[0], D); rect(img, 19, 22, 20, 28 - lo[1], D)
                blob(img, 16, 16, 7, 9, G, light=0.4)
                blob(img, 16, 9, 5, 4.5, G, light=0.3)
                rect(img, 11, 4, 13, 7, D); rect(img, 19, 4, 21, 7, D)
                rect(img, 15, 24, 17, 29, L)
            sheet.paste(img, (col * 32, row * 32))
    return sheet


def slime():
    sheet = new(96, 128)
    for row in range(4):
        for col, (rx, ry, cy) in enumerate(((9, 7, 21), (10.5, 5.5, 23), (8, 8, 20))):
            img = new(32)
            shadow(img, 16, 28, 9, 2.5)
            blob(img, 16, cy, rx, ry, (225, 225, 225, 230), jitter=0.03, light=0.35)
            rect(img, 11, int(cy - ry * 0.5), 12, int(cy - ry * 0.5) + 1, (255, 255, 255, 255))
            if row != 3:  # no face from behind
                ey = int(cy)
                rect(img, 12, ey - 1, 13, ey, (25, 25, 25, 255)); rect(img, 18, ey - 1, 19, ey, (25, 25, 25, 255))
            sheet.paste(img, (col * 32, row * 32))
    return sheet


# ================================================================= forest bestiary
# Every sheet: 3 cols (stand, walk1, walk2) x 4 rows (down, left, right, up), 32px frames.
# Size differences come from the sprite scale in Godot (see monsters.gd).
DIRS = ("down", "left", "right", "up")
BLACK = hexc("1d1d1d")


def build_sheet(draw):
    """draw(img, d, frame) for d in down/right/up; left is the mirrored right."""
    sheet = new(96, 128)
    for row, d in enumerate(DIRS):
        for col in range(3):
            img = new(32)
            draw(img, "right" if d == "left" else d, col)
            if d == "left":
                img = img.transpose(Image.FLIP_LEFT_RIGHT)
            sheet.paste(img, (col * 32, row * 32))
    return sheet


def build_rotated(draw_right):
    """For flat crawlers (ants, spiders, lizards): draw facing right, rotate for up/down."""
    sheet = new(96, 128)
    for col in range(3):
        base = new(32)
        draw_right(base, col)
        views = {"right": base, "left": base.transpose(Image.FLIP_LEFT_RIGHT),
                 "down": base.rotate(-90), "up": base.rotate(90)}
        for row, d in enumerate(DIRS):
            sheet.paste(views[d], (col * 32, row * 32))
    return sheet


# ---------------------------------------------------------------- humanoids with extras
def humanoid2(pal, **o):
    def draw(img, d, frame):
        draw_humanoid(img, pal, d, frame, o.get("skel", False))
        extras(img, d, frame, pal, o)
    return build_sheet(draw)


def extras(img, d, f, pal, o):
    S = pal["skin"]
    if o.get("fur"):
        for _ in range(26):
            x, y = rnd.randint(10, 22), rnd.randint(12, 22)
            if img.getpixel((x, y))[3]:
                put(img, x, y, mul(pal["shirt"], 0.7))
    if o.get("ears"):
        if d in ("down", "up"):
            rect(img, 8, 6, 10, 7, S); put(img, 7, 5, S)
            rect(img, 22, 6, 24, 7, S); put(img, 25, 5, S)
        else:
            rect(img, 12, 5, 13, 8, S); put(img, 11, 4, S)
    if o.get("hood"):
        H = o["hood"]
        if d == "down":
            rect(img, 10, 2, 22, 5, H); rect(img, 10, 6, 11, 12, H); rect(img, 21, 6, 22, 12, H)
            if o.get("mask"):
                rect(img, 12, 10, 20, 12, mul(H, 0.7))
        elif d == "up":
            blob(img, 16, 8, 6.4, 6.4, H, light=0.25)
            rect(img, 12, 12, 20, 14, H)
        else:
            rect(img, 11, 2, 21, 5, H); rect(img, 11, 6, 15, 13, H)
            if o.get("mask"):
                rect(img, 17, 10, 21, 12, mul(H, 0.7))
    if o.get("hat"):
        Hc = o["hat"]
        rect(img, 9, 4, 23, 5, Hc)
        for i in range(6):
            w = 5 - i
            rect(img, 16 - w, 3 - i, 16 + w, 3 - i, Hc)
    if o.get("tusks") and d != "up":
        if d == "down":
            put(img, 13, 12, hexc("f4f0e0")); put(img, 19, 12, hexc("f4f0e0"))
        else:
            put(img, 20, 12, hexc("f4f0e0"))
    if o.get("one_eye") and d != "up":
        if d == "down":
            rect(img, 12, 7, 20, 10, S)
            rect(img, 14, 7, 18, 9, hexc("ffffff")); rect(img, 15, 7, 17, 9, hexc("3a6ad0")); put(img, 16, 8, BLACK)
        else:
            rect(img, 18, 7, 20, 9, hexc("ffffff")); put(img, 19, 8, BLACK)
    if o.get("snout") and d != "up":
        M = o["snout"]
        if d == "down":
            rect(img, 14, 9, 18, 12, M); rect(img, 15, 9, 17, 10, BLACK)
            put(img, 13, 8, hexc("f0d030")); put(img, 19, 8, hexc("f0d030"))
        else:
            rect(img, 19, 8, 24, 11, M); put(img, 24, 8, BLACK); put(img, 19, 7, hexc("f0d030"))
    if o.get("tail"):
        T = o["tail"]
        if d == "right":
            for t in range(8):
                put(img, 11 - t // 2, 20 + int(math.sin(t * 0.7) * 2), T)
        elif d == "up":
            rect(img, 16, 22, 16, 27, T)
    if o.get("glow_eyes") and d != "up":
        if d == "down":
            put(img, 13, 8, o["glow_eyes"]); put(img, 18, 8, o["glow_eyes"])
        else:
            put(img, 19, 8, o["glow_eyes"])
    if o.get("tabard") and d != "up":
        T2 = o["tabard"]
        if d == "down":
            rect(img, 14, 13, 18, 23, T2); rect(img, 15, 15, 17, 16, o.get("emblem", T2))
        else:
            rect(img, 15, 13, 18, 23, T2)
    if o.get("pauldrons"):
        Pc = o["pauldrons"]
        if d in ("down", "up"):
            blob(img, 10, 13, 2.6, 2.2, Pc, light=0.5); blob(img, 22, 13, 2.6, 2.2, Pc, light=0.5)
        else:
            blob(img, 16, 13, 3, 2.2, Pc, light=0.5)
    if o.get("helmet"):
        Hc = o["helmet"]
        if d == "down":
            blob(img, 16, 8, 6, 6, Hc, light=0.5)
            rect(img, 12, 8, 20, 9, o.get("visor", BLACK))
            if o.get("spikes"):
                for x in (11, 16, 21):
                    rect(img, x, 0, x, 3, Hc)
        elif d == "up":
            blob(img, 16, 8, 6, 6, Hc, light=0.5)
            if o.get("spikes"):
                for x in (11, 16, 21):
                    rect(img, x, 0, x, 3, Hc)
        else:
            blob(img, 16.5, 8, 5.8, 6, Hc, light=0.5)
            rect(img, 17, 8, 21, 9, o.get("visor", BLACK))
            if o.get("spikes"):
                for x in (13, 18):
                    rect(img, x, 0, x, 3, Hc)
        if o.get("plume") and d != "up":
            rect(img, 15, 0, 17, 2, o["plume"])
    if o.get("starry"):
        for _ in range(16):
            x, y = rnd.randint(9, 23), rnd.randint(2, 29)
            if img.getpixel((x, y))[3] and img.getpixel((x, y))[0] < 120:
                put(img, x, y, hexc("ffffff") if rnd.random() < 0.6 else hexc("a8c8ff"))
    if o.get("eyes") and d != "up":
        if d == "down":
            put(img, 14, 9, o["eyes"]); put(img, 18, 9, o["eyes"])
        else:
            put(img, 19, 9, o["eyes"])
    if o.get("wings") and d != "up":
        Wc = o["wings"]
        flap = {0: 0, 1: -2, 2: 1}[f]
        for t in range(7):
            if d == "down":
                rect(img, 4 + t // 2, 11 + t + flap, 9, 11 + t + flap, Wc); rect(img, 23, 11 + t + flap, 28 - t // 2, 11 + t + flap, Wc)
            else:
                rect(img, 6 + t // 2, 10 + t + flap, 13, 10 + t + flap, Wc)
    if o.get("horns"):
        Hc = o["horns"]
        if d in ("down", "up"):
            rect(img, 10, 1, 11, 4, Hc); rect(img, 21, 1, 22, 4, Hc)
        else:
            rect(img, 15, 1, 16, 4, Hc)
    if o.get("cap"):
        Cc = o["cap"]
        blob(img, 16, 6, 10, 5, Cc, light=0.45)
        for sx, sy in ((11, 5), (18, 4), (21, 7), (14, 3)):
            put(img, sx, sy, hexc("f4ecd8")); put(img, sx + 1, sy, hexc("f4ecd8"))
    if o.get("crown"):
        Kc = o["crown"]
        rect(img, 11, 2, 21, 3, Kc)
        for x in (11, 14, 16, 18, 21):
            rect(img, x, 0, x, 1, Kc)
        put(img, 16, 2, hexc("d03040"))
    if o.get("shield") and d != "up":
        Sc = o["shield"]
        if d == "down":
            blob(img, 9, 18, 4, 5, Sc, light=0.5); put(img, 9, 18, hexc("d0c080"))
        else:
            blob(img, 20, 17, 3, 5, Sc, light=0.5)
    if o.get("big_eyes") and d != "up":
        E = o["big_eyes"]
        if d == "down":
            for (x0, sx) in ((12, -1), (18, 1)):
                rect(img, x0, 7, x0 + 2, 9, E); put(img, x0 + (2 if sx < 0 else 0), 6, E)
                put(img, x0 + 1, 7, hexc("e0f0ff"))
        else:
            rect(img, 18, 7, 21, 9, E); put(img, 20, 6, E); put(img, 19, 7, hexc("e0f0ff"))
    if o.get("tentacles") and d != "up":
        Tc = o["tentacles"]
        xs = (12, 14, 17, 19) if d == "down" else (17, 19, 21)
        for k, x0 in enumerate(xs):
            for t in range(6):
                put(img, x0 + int(math.sin(t * 0.9 + k + f) * 1.2), 11 + t, Tc if t < 4 else mul(Tc, 1.25))
    w = o.get("weapon")
    if w:
        if d == "down":
            wx, y0 = 24, 10
        elif d == "up":
            wx, y0 = 8, 10
        else:
            wx, y0 = 20 + {0: 0, 1: 2, 2: -2}[f], 10
        if w == "bow":
            for t in range(15):
                put(img, wx + int(math.sin(t / 14 * math.pi) * 2), y0 + t, hexc("8a5a30"))
            rect(img, wx, y0, wx, y0 + 14, hexc("d8d8d8"))
        elif w == "staff":
            rect(img, wx, y0 - 4, wx, y0 + 16, hexc("7a5230"))
            blob(img, wx + 0.5, y0 - 5, 2.2, 2.2, o.get("orb", hexc("60e060")), light=0.3)
        elif w == "club":
            rect(img, wx, y0 + 2, wx + 1, y0 + 14, hexc("6b4423"))
            blob(img, wx + 1, y0 + 1, 2.8, 3.5, hexc("8a5a30"), light=0.4)
        elif w == "sword":
            rect(img, wx, y0 - 2, wx, y0 + 9, hexc("d0d0d8")); rect(img, wx - 1, y0 + 9, wx + 1, y0 + 9, hexc("8a6a2a"))
            rect(img, wx, y0 + 10, wx, y0 + 12, hexc("5a3a1e"))
        elif w == "spear":
            rect(img, wx, y0 - 6, wx, y0 + 16, hexc("7a5230"))
            rect(img, wx - 1, y0 - 9, wx + 1, y0 - 7, hexc("d0d0d8")); put(img, wx, y0 - 10, hexc("ffffff"))
        elif w == "dagger":
            rect(img, wx, y0 + 6, wx, y0 + 11, hexc("d0d0d8")); rect(img, wx, y0 + 12, wx, y0 + 13, hexc("5a3a1e"))


# ---------------------------------------------------------------- quadrupeds
def quad(G, D, L, **o):
    blen = o.get("blen", 10)
    bh = o.get("bh", 5)
    leg = o.get("leg", 7)
    head = o.get("head", 5)
    snout = o.get("snout", 4)
    eye = o.get("eye", hexc("f0d030"))

    def draw(img, d, f):
        top = 28 - leg - bh  # body centre y
        shadow(img, 16, 28, blen + 1, 3)
        if d == "right":
            cx = 15
            lo = {0: (0, 0, 0, 0), 1: (2, 0, 0, 2), 2: (0, 2, 2, 0)}[f]
            xs = (cx - blen + 2, cx - blen + 5, cx + blen - 6, cx + blen - 3)
            for i, x0 in enumerate(xs):
                rect(img, x0, top + bh - 2, x0 + 1, 28 - lo[i], D if i % 2 else G)
            tail = o.get("tail", "thin")
            tx = cx - blen
            if tail == "thin":
                rect(img, tx - 4, top - 3, tx, top - 1, G); rect(img, tx - 5, top - 4, tx - 4, top - 3, L)
            elif tail == "bushy":
                blob(img, tx - 2, top - 2, 4, 2.5, G, light=0.3); rect(img, tx - 6, top - 4, tx - 5, top - 2, L)
            elif tail == "squirrel":
                blob(img, tx - 1, top - 7, 4, 7, G, light=0.4, speck=0.15, speck_col=L)
            elif tail == "stub":
                rect(img, tx - 1, top - 2, tx, top, L)
            blob(img, cx, top, blen, bh, G, light=0.4)
            if o.get("belly"):
                rect(img, cx - blen + 3, top + bh - 2, cx + blen - 3, top + bh - 1, o["belly"])
            if o.get("spikes"):
                for k in range(16):
                    a = math.pi * (1.05 + k / 15 * 0.95)
                    x0, y0 = cx + math.cos(a) * blen * 0.8, top + math.sin(a) * bh * 0.8
                    for t in range(5):
                        put(img, int(x0 + math.cos(a) * t), int(y0 + math.sin(a) * t * 0.8), D if t < 3 else L)
            if o.get("mane"):
                for k in range(8):
                    rect(img, cx + blen - 6 + k // 2, top - bh - 2 + k, cx + blen - 4 + k // 2, top - bh - 1 + k, o["mane"][k % len(o["mane"])])
            hx, hy = cx + blen - 1, top - head + 1
            blob(img, hx, hy, head, head * 0.9, G, light=0.4)
            rect(img, hx + head - 2, hy, hx + head - 2 + snout, hy + 3, o.get("muzzle", G))
            put(img, hx + head - 2 + snout, hy, BLACK)
            put(img, hx + 1, hy - 1, eye)
            ears = o.get("ears", "pointy")
            if ears == "pointy":
                rect(img, hx - 2, hy - head - 2, hx - 1, hy - head + 1, D); rect(img, hx + 1, hy - head - 2, hx + 2, hy - head + 1, D)
            elif ears == "round":
                blob(img, hx - 2, hy - head + 1, 1.8, 1.8, D, light=0.2); blob(img, hx + 2, hy - head + 1, 1.8, 1.8, D, light=0.2)
            if o.get("tusks"):
                put(img, hx + head + snout - 3, hy + 3, hexc("f4f0e0")); put(img, hx + head + snout - 3, hy + 4, hexc("f4f0e0"))
            if o.get("horn"):
                for t in range(7):
                    put(img, hx + 1 + t, hy - head - 1 - t, hexc("f0d060") if t % 2 else hexc("fff0a0"))
            if o.get("antlers"):
                for sx in (-1, 2):
                    for t in range(6):
                        put(img, hx + sx + (t // 2) * (1 if sx > 0 else -1), hy - head - t, hexc("8a6a4a"))
                    put(img, hx + sx + (3 if sx > 0 else -3), hy - head - 3, hexc("8a6a4a"))
        elif d == "down":
            lo = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[f]
            bw = max(5, blen * 0.7)
            if o.get("tail") == "squirrel":
                blob(img, 16, top - 6, 5, 7, G, light=0.4, speck=0.15, speck_col=L)
            blob(img, 16, top + 1, bw, bh + 2, mul(G, 0.9), light=0.3)
            if o.get("spikes"):
                for k in range(12):
                    a = math.pi * (1.0 + k / 11)
                    for t in range(5):
                        put(img, int(16 + math.cos(a) * (bw + t - 1)), int(top + 1 + math.sin(a) * (bh + 2 + t - 1)), D if t < 3 else L)
            rect(img, 12, top + bh, 13, 28 - lo[0], G); rect(img, 19, top + bh, 20, 28 - lo[1], G)
            hy = top - 3
            blob(img, 16, hy, head + 1, head, G, light=0.4)
            rect(img, 14, hy + 1, 18, hy + 4, o.get("muzzle", L)); rect(img, 15, hy + 1, 17, hy + 2, BLACK)
            put(img, 13, hy - 1, eye); put(img, 19, hy - 1, eye)
            ears = o.get("ears", "pointy")
            if ears == "pointy":
                rect(img, 10, hy - head - 1, 12, hy - head + 2, D); rect(img, 20, hy - head - 1, 22, hy - head + 2, D)
            elif ears == "round":
                blob(img, 11, hy - head + 1, 2, 2, D, light=0.2); blob(img, 21, hy - head + 1, 2, 2, D, light=0.2)
            if o.get("tusks"):
                put(img, 13, hy + 4, hexc("f4f0e0")); put(img, 19, hy + 4, hexc("f4f0e0"))
            if o.get("horn"):
                for t in range(6):
                    put(img, 16, hy - head - t, hexc("f0d060") if t % 2 else hexc("fff0a0"))
            if o.get("antlers"):
                for sx in (-1, 1):
                    for t in range(6):
                        put(img, 16 + sx * (3 + t // 2), hy - head - t, hexc("8a6a4a"))
        else:
            lo = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[f]
            rect(img, 12, top + bh, 13, 28 - lo[0], D); rect(img, 19, top + bh, 20, 28 - lo[1], D)
            blob(img, 16, top, max(5, blen * 0.7), bh + 3, G, light=0.4)
            if o.get("spikes"):
                for k in range(30):
                    x, y = rnd.randint(11, 21), rnd.randint(top - bh, top + bh)
                    rect(img, x, y, x, y + 2, D if k % 3 else L)
            blob(img, 16, top - bh - 2, head, head * 0.8, G, light=0.3)
            if o.get("ears", "pointy") == "pointy":
                rect(img, 11, top - bh - head - 3, 13, top - bh - head, D); rect(img, 19, top - bh - head - 3, 21, top - bh - head, D)
            if o.get("tail") == "squirrel":
                blob(img, 16, top + bh + 2, 5, 6, G, light=0.4, speck=0.15, speck_col=L)
            elif o.get("tail") in ("thin", "bushy"):
                rect(img, 15, top + bh + 1, 17, top + bh + 6, L)
    return build_sheet(draw)


# ---------------------------------------------------------------- birds
def bird(body, wing, kind):
    def draw(img, d, f):
        shadow(img, 16, 29, 6, 2)
        flap = {0: 0, 1: -3, 2: 2}[f]
        if kind == "turkey":
            if d == "right":
                for k in range(9):  # fan tail
                    a = math.pi * (0.55 + k / 8 * 0.9)
                    for t in range(9):
                        put(img, int(11 + math.cos(a) * t), int(17 - math.sin(a) * t), hexc("6a4a2a") if t < 7 else hexc("e8e0c0"))
                blob(img, 16, 19, 6, 5, body, light=0.4)
                rect(img, 14 + (f == 1), 24, 15 + (f == 1), 28, hexc("c0902a")); rect(img, 17 - (f == 2), 24, 18 - (f == 2), 28, hexc("c0902a"))
                rect(img, 20, 10, 21, 17, hexc("4a6aa0")); blob(img, 21, 9, 2, 2, hexc("4a6aa0"), light=0.3)
                rect(img, 22, 9, 23, 9, hexc("e0a020")); rect(img, 21, 11, 21, 13, hexc("d02020"))
            else:
                if d == "up" or True:
                    for k in range(9):
                        a = math.pi * (k / 8)
                        for t in range(9):
                            put(img, int(16 + math.cos(a) * t), int(15 - math.sin(a) * t * 0.9), hexc("6a4a2a") if t < 7 else hexc("e8e0c0"))
                blob(img, 16, 19, 6, 6, body, light=0.4)
                rect(img, 13, 24, 14, 28 - (f == 1) * 2, hexc("c0902a")); rect(img, 18, 24, 19, 28 - (f == 2) * 2, hexc("c0902a"))
                if d == "down":
                    blob(img, 16, 12, 2.5, 2.5, hexc("4a6aa0"), light=0.3)
                    put(img, 16, 13, hexc("e0a020")); rect(img, 17, 14, 17, 16, hexc("d02020"))
        else:  # owl: big round eyes, flaps when moving
            blob(img, 16, 18, 7, 8, body, light=0.4, speck=0.12, speck_col=mul(body, 0.7))
            for sx in (-1, 1):
                for t in range(6):
                    rect(img, 16 + sx * (7 + t // 2), 15 + flap + t, 16 + sx * (8 + t // 2), 15 + flap + t, wing)
            rect(img, 10, 9, 11, 11, mul(body, 0.7)); rect(img, 21, 9, 22, 11, mul(body, 0.7))
            if d == "down":
                for ex in (13, 19):
                    blob(img, ex, 14, 2.6, 2.6, hexc("f8e070"), light=0.1); put(img, ex, 14, BLACK)
                rect(img, 16, 16, 16, 17, hexc("d0a030"))
                for y in range(19, 25, 2):
                    rect(img, 13, y, 19, y, mul(body, 1.2))
            elif d == "right":
                blob(img, 20, 14, 2.4, 2.4, hexc("f8e070"), light=0.1); put(img, 21, 14, BLACK)
                rect(img, 23, 16, 23, 17, hexc("d0a030"))
            rect(img, 13, 26, 14, 27, hexc("c0902a")); rect(img, 18, 26, 19, 27, hexc("c0902a"))
    return build_sheet(draw)


# ---------------------------------------------------------------- small and strange things
def frog(G=None, L=None, spots=None):
    G0, L0 = G or hexc("4caa3a"), L or hexc("a8e080")
    def draw(img, d, f):
        shadow(img, 16, 28, 6, 2)
        G, L = G0, L0
        lift = {0: 0, 1: 4, 2: 1}[f]
        cy = 24 - lift
        for sx in (-1, 1):
            rect(img, 16 + sx * 6, cy + 1, 16 + sx * 8, cy + 3 + lift, mul(G, 0.8))
        blob(img, 16, cy, 6.5, 4.5, G, light=0.4)
        if d != "up":
            rect(img, 13, cy + 2, 19, cy + 3, L)
        for ex in ((12, 20) if d in ("down", "up") else (18, 21)):
            blob(img, ex, cy - 4, 1.8, 1.8, G, light=0.2)
            if d != "up":
                put(img, ex, cy - 4, BLACK)
        if spots:
            for sx, sy in ((13, -1), (18, 0), (15, 1), (20, -2), (11, 1)):
                put(img, sx, cy + sy, spots)
    return build_sheet(draw)


def salamander():
    def draw(img, f):
        shadow(img, 16, 18, 12, 3)
        B, S = hexc("e05a20"), hexc("2a1a1a")
        wig = {0: 0, 1: 1, 2: -1}[f]
        for t in range(14):  # tail
            put(img, 9 - t // 2, 16 + int(math.sin(t * 0.6 + wig) * 2), B)
        blob(img, 16, 16, 7, 3, B, light=0.4, speck=0.18, speck_col=S)
        blob(img, 24, 16, 3.5, 2.8, B, light=0.4)
        put(img, 25, 15, hexc("f8e050")); put(img, 25, 17, hexc("f8e050"))
        for x0, s in ((12, wig), (19, -wig)):
            rect(img, x0, 12 - s, x0 + 1, 13 - s, mul(B, 0.8)); rect(img, x0, 19 + s, x0 + 1, 20 + s, mul(B, 0.8))
    return build_rotated(draw)


def ant():
    def draw(img, f):
        shadow(img, 16, 18, 11, 3)
        C = hexc("8a2a1a")
        for i, x0 in enumerate((13, 16, 19)):  # legs
            s = (1 if (i + f) % 2 else -1) if f else 0
            for t in range(5):
                put(img, x0 + s - t // 3, 14 - t, mul(C, 0.7)); put(img, x0 - s - t // 3, 18 + t, mul(C, 0.7))
        blob(img, 9, 16, 5, 4, C, light=0.5)
        blob(img, 16, 16, 3, 2.5, C, light=0.5)
        blob(img, 22, 16, 3.5, 3, C, light=0.5)
        put(img, 23, 15, BLACK); put(img, 23, 17, BLACK)
        for sy in (-1, 1):
            for t in range(4):
                put(img, 25 + t, 16 + sy * (1 + t), mul(C, 0.6))
    return build_rotated(draw)


def spider(C=None, mark=None):
    C = C or hexc("2a2a30")
    mark = mark or hexc("c02020")
    def draw(img, f):
        shadow(img, 16, 17, 13, 4)
        for k in range(4):
            s = (2 if (k + f) % 2 else -2) if f else 0
            for sy in (-1, 1):
                x0 = 13 + k * 2
                pts = [(x0, 16), (x0 - 2 + s, 16 + sy * 6), (x0 - 4 + s, 16 + sy * 11)]
                for (a, b) in zip(pts, pts[1:]):
                    for t in range(7):
                        put(img, int(a[0] + (b[0] - a[0]) * t / 6), int(a[1] + (b[1] - a[1]) * t / 6), C)
        blob(img, 11, 16, 7, 6, C, light=0.45)
        rect(img, 9, 15, 13, 17, mark)
        blob(img, 20, 16, 4, 3.5, mul(C, 1.2), light=0.45)
        for ey in (14, 15, 17, 18):
            put(img, 23, ey, hexc("ff3030"))
    return build_rotated(draw)


def fairy():
    def draw(img, d, f):
        for y in range(32):
            for x in range(32):
                dd = ((x - 16) ** 2 + (y - 16) ** 2) ** 0.5
                if dd < 11:
                    put(img, x, y, (255, 240, 200, int(70 * (1 - dd / 11))))
        flap = {0: 0, 1: 3, 2: -2}[f]
        for sx in (-1, 1):
            blob(img, 16 + sx * 5, 13 - flap * 0.5, 3.5, 5 + flap * 0.3, (200, 230, 255, 150), light=0.2)
        rect(img, 15, 15, 17, 21, hexc("7ae0a0"))
        blob(img, 16, 12, 2.4, 2.4, hexc("f8d8b8"), light=0.2)
        rect(img, 14, 9, 18, 10, hexc("f0e060"))
        if d == "down":
            put(img, 15, 12, BLACK); put(img, 17, 12, BLACK)
    return build_sheet(draw)


def ent():
    def draw(img, d, f):
        shadow(img, 16, 29, 9, 3)
        Bk = hexc("5a3e26")
        lo = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[f]
        for i, x0 in enumerate((11, 18)):  # root legs
            rect(img, x0, 22, x0 + 3, 29 - lo[i], mul(Bk, 0.85))
        for y in range(10, 24):
            for x in range(10, 23):
                put(img, x, y, mul(Bk, (1.15 if x < 13 else (0.8 if x > 20 else 1.0)) * rnd.uniform(0.9, 1.05)))
        for sx, x0 in ((-1, 9), (1, 23)):  # branch arms
            sw = {0: 0, 1: 2, 2: -2}[f] * sx
            for t in range(7):
                put(img, x0 + sx * (t // 2), 13 + t + sw // 2, Bk)
            blob(img, x0 + sx * 3, 21 + sw // 2, 2.5, 2, hexc("2f7a2c"), light=0.3)
        for cx, cy, r in ((16, 6, 7), (10, 9, 4), (22, 9, 4)):
            blob(img, cx, cy, r, r * 0.8, hexc("3a8a34"), light=0.45, speck=0.1, speck_col=hexc("2a6a28"))
        if d == "down":
            put(img, 13, 15, hexc("b0ff60")); put(img, 19, 15, hexc("b0ff60"))
            rect(img, 14, 19, 18, 19, mul(Bk, 0.5))
        elif d == "right":
            put(img, 20, 15, hexc("b0ff60"))
    return build_sheet(draw)


def big_slime_sheet():
    return slime()


def tree_disguise():
    """The ent's 'sleeping' look: the oak tree sprite, shrunk into a 32px frame grid."""
    t = o_tree()
    sheet = new(96, 128)
    small = t.resize((32, 32), Image.NEAREST)
    for row in range(4):
        for col in range(3):
            sheet.paste(small, (col * 32, row * 32))
    return sheet


def anthill():
    img = new(64)
    shadow(img, 33, 59, 15, 4)
    blob(img, 32, 50, 15, 10, hexc("8a6142"), jitter=0.1, light=0.5, speck=0.15, speck_col=hexc("6a4a32"))
    blob(img, 32, 42, 4, 2.5, hexc("2a1a10"), light=0.1)
    for _ in range(5):
        put(img, rnd.randint(20, 44), rnd.randint(44, 58), hexc("8a2a1a"))
    return img


def bestiary():
    F = lambda h: hexc(h)
    return {
        # --- animals
        "squirrel": quad(F("a0622e"), F("7a4a22"), F("e0b080"), blen=6, bh=4, leg=4, head=4, snout=2, tail="squirrel", ears="pointy", eye=BLACK),
        "fox": quad(F("d8702a"), F("8a4418"), F("f4f0e8"), blen=9, bh=4, leg=6, head=4, snout=5, tail="bushy", ears="pointy", muzzle=F("f4f0e8"), belly=F("f4f0e8"), eye=F("2a2a2a")),
        "deer": quad(F("a8743f"), F("6e4a28"), F("f0e6d0"), blen=10, bh=5, leg=10, head=4, snout=4, tail="stub", ears="pointy", antlers=True, belly=F("e8d8b8"), eye=BLACK),
        "boar": quad(F("5a4030"), F("3a2a1e"), F("8a6a4a"), blen=10, bh=6, leg=5, head=6, snout=4, tail="thin", ears="pointy", tusks=True, muzzle=F("9a7a6a"), eye=F("d03020")),
        "black_bear": quad(F("2e2a28"), F("1a1816"), F("6a5a4a"), blen=11, bh=7, leg=6, head=6, snout=3, tail="stub", ears="round", muzzle=F("8a7058"), eye=F("2a1a10")),
        "porcupine": quad(F("6a5a4a"), F("3a302a"), F("e8e0d0"), blen=8, bh=5, leg=3, head=4, snout=3, tail="stub", ears="round", spikes=True, eye=BLACK),
        "wolf": quad(F("8a8580"), F("5e5a56"), F("c5c0ba"), blen=10, bh=5, leg=7, head=5, snout=4, tail="bushy", ears="pointy", belly=F("c5c0ba"), muzzle=F("b5b0aa")),
        "dire_wolf": quad(F("3e3a40"), F("24222a"), F("7a7480"), blen=11, bh=6, leg=7, head=6, snout=5, tail="bushy", ears="pointy", muzzle=F("5a5660"), eye=F("ff3020")),
        "unicorn": quad(F("f4f4fa"), F("c8c8d8"), F("ffffff"), blen=11, bh=5, leg=10, head=4, snout=4, tail="bushy", ears="pointy", horn=True,
                        mane=[F("ff80c0"), F("80c0ff"), F("c080ff"), F("80ffc0")], eye=F("6040c0")),
        "turkey": bird(F("6a4a2a"), F("4a3018"), "turkey"),
        "owl": bird(F("8a7050"), F("6a5034"), "owl"),
        "frog": frog(),
        "salamander": salamander(),
        "huge_ant": ant(),
        "giant_spider": spider(),
        "fairy": fairy(),
        "ent": ent(),
        "ent_sleeping": tree_disguise(),
        # --- humanoids
        "monkey": humanoid2({"skin": F("d8b08a"), "hair": F("6a4426"), "shirt": F("7a4e2a"), "pants": F("6a4426"), "boots": F("5a3a1e")}, tail=F("6a4426"), fur=True),
        "goblin": humanoid2({"skin": F("6aa040"), "hair": F("3a5a20"), "shirt": F("7a5a3a"), "pants": F("5a4a32"), "boots": F("3a2a1e")}, ears=True, weapon="dagger"),
        "goblin_archer": humanoid2({"skin": F("6aa040"), "hair": F("3a5a20"), "shirt": F("4a6a3a"), "pants": F("5a4a32"), "boots": F("3a2a1e")}, ears=True, weapon="bow"),
        "goblin_shaman": humanoid2({"skin": F("78a848"), "hair": F("3a5a20"), "shirt": F("6a3a8a"), "pants": F("4a2a6a"), "boots": F("2a1a3a")}, ears=True, hat=F("4a2a6a"), weapon="staff", orb=F("70ff90")),
        "goblin_brute": humanoid2({"skin": F("4a7a30"), "hair": F("2a4a18"), "shirt": F("6a4a2a"), "pants": F("4a3a22"), "boots": F("2a1e14")}, ears=True, tusks=True, weapon="club"),
        "bandit": humanoid2({"skin": F("e0b080"), "hair": F("3a2a1a"), "shirt": F("6a4a32"), "pants": F("3a3030"), "boots": F("2a1e14")}, hood=F("7a2a24"), mask=True, weapon="dagger"),
        "bandit_archer": humanoid2({"skin": F("e0b080"), "hair": F("3a2a1a"), "shirt": F("4a5a32"), "pants": F("3a3030"), "boots": F("2a1e14")}, hood=F("3a5a2a"), mask=True, weapon="bow"),
        "bandit_chief": humanoid2({"skin": F("d8a878"), "hair": F("2a1a10"), "shirt": F("2a2a30"), "pants": F("1e1e24"), "boots": F("1a1410")}, hood=F("8a1a1a"), weapon="sword"),
        "zombie": humanoid2({"skin": F("7fae6a"), "hair": F("2f4a2a"), "shirt": F("6a5a44"), "pants": F("3b3b4a"), "boots": F("2a2a2a")}, glow_eyes=F("e02020")),
        "skeleton": humanoid2({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("d8d2c0"), "pants": F("c8c2b0"), "boots": F("b8b2a0")}, skel=True, weapon="sword"),
        "skeleton_archer": humanoid2({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("d8d2c0"), "pants": F("c8c2b0"), "boots": F("b8b2a0")}, skel=True, weapon="bow"),
        "troll": humanoid2({"skin": F("7a8a6a"), "hair": F("4a5a3a"), "shirt": F("7a8a6a"), "pants": F("6a4a2a"), "boots": F("5a6a4a")}, tusks=True, weapon="club", fur=True),
        "cyclops": humanoid2({"skin": F("d8a070"), "hair": F("5a3a1e"), "shirt": F("d8a070"), "pants": F("8a6a3a"), "boots": F("b88050")}, one_eye=True, weapon="club"),
        "knight_bastion": humanoid2({"skin": F("f1c27d"), "hair": F("5a3a1e"), "shirt": F("a8aeb8"), "pants": F("6a7080"), "boots": F("4a4e58")},
                                    helmet=F("b8bec8"), visor=F("1d1d24"), tabard=F("2f5fbf"), emblem=F("f0d060"), pauldrons=F("c8ced8"), plume=F("2f5fbf")),
        "knight_blood": humanoid2({"skin": F("e0b090"), "hair": F("2a1015"), "shirt": F("3a1a22"), "pants": F("2a1218"), "boots": F("1a0a0e")},
                                  helmet=F("3a1c24"), visor=F("1a0a0e"), spikes=True, eyes=F("ff2a2a"), tabard=F("8a1422"), pauldrons=F("4a2028")),
        "knight_constellation": humanoid2({"skin": F("f1c27d"), "hair": F("1a1e40"), "shirt": F("1c2350"), "pants": F("161c42"), "boots": F("10142e")},
                                          helmet=F("232b60"), visor=F("10142e"), eyes=F("8ad0ff"), pauldrons=F("2c3670"), starry=True),
        "werewolf": humanoid2({"skin": F("6a5a4a"), "hair": F("4a3e32"), "shirt": F("6a5a4a"), "pants": F("5a4a3a"), "boots": F("3a3028")}, ears=True, snout=F("8a7a6a"), fur=True),
    }


# ================================================================= item icons
# Small 16px designs, upscaled x2 for a chunky readable icon.
METALS = {
    "copper": (hexc("d27d46"), hexc("9a5428"), hexc("f0a872")),
    "iron": (hexc("b8b8c0"), hexc("7c7c86"), hexc("e8e8ee")),
    "wooden": (hexc("b07a45"), hexc("7a5230"), hexc("d09a62")),
}
HANDLE, HANDLE_D = hexc("7a4f2a"), hexc("4f3219")


def i_sword(metal):
    m, md, ml = METALS[metal]
    img = new(16)
    put(img, 0, 15, HANDLE_D)
    for i in (1, 2, 3):
        put(img, i, 15 - i, HANDLE)
    for gx, gy in ((2, 10), (3, 11), (4, 12), (5, 13), (3, 10), (5, 12)):
        put(img, gx, gy, md)
    for t in range(10):
        x, y = 4 + t, 11 - t
        put(img, x, y, m); put(img, x, y - 1, ml); put(img, x + 1, y, md)
    put(img, 14, 1, ml); put(img, 15, 0, ml)
    return img


def i_pickaxe(metal):
    m, md, ml = METALS[metal]
    img = new(16)
    for i in range(10):
        put(img, 2 + i, 13 - i, HANDLE if i % 3 else HANDLE_D)
    put(img, 1, 14, HANDLE_D)
    half = [(3, 4), (4, 3), (5, 2), (6, 2), (7, 1), (8, 1), (9, 1), (10, 2), (11, 2), (12, 3)]
    for i, (x, y) in enumerate(half):
        tip = i < 2
        for (px, py), (ix, iy) in (((x, y), (x, y + 1)), ((15 - y, 15 - x), (14 - y, 15 - x))):
            put(img, px, py, md if tip else ml)
            if not tip:
                put(img, ix, iy, m)
    return img


def i_axe(metal):
    m, md, ml = METALS[metal]
    img = new(16)
    for i in range(13):
        put(img, 2 + i, 14 - i, HANDLE if i % 3 else HANDLE_D)
    for y in range(16):
        for x in range(16):
            q = 16 - (x + y)
            if 1 <= q <= 7 and abs((x - y) - 7) <= 1.2 + q * 0.5:
                put(img, x, y, ml if q >= 6 else (m if q >= 2 else md))
    return img


def i_bar(metal):
    m, md, ml = METALS[metal]
    img = new(16)
    rect(img, 5, 6, 11, 7, ml)
    rect(img, 3, 8, 13, 11, m)
    rect(img, 3, 12, 13, 12, md)
    put(img, 4, 7, m); put(img, 12, 7, m)
    return img


def i_armor(metal):
    if metal == "leather":
        m, md, ml = hexc("9a6a3a"), hexc("6a4422"), hexc("c08a52")
    else:
        m, md, ml = METALS[metal]
    img = new(16)
    rect(img, 4, 3, 11, 13, m)
    rect(img, 1, 3, 3, 8, m); rect(img, 12, 3, 14, 8, m)
    rect(img, 6, 2, 9, 4, (0, 0, 0, 0))
    rect(img, 4, 3, 4, 13, ml); rect(img, 11, 3, 11, 13, md)
    rect(img, 4, 9, 11, 9, md)
    rect(img, 1, 8, 3, 8, md); rect(img, 12, 8, 14, 8, md)
    return img


def i_wood():
    img = new(16)
    for y in range(5, 12):
        for x in range(1, 12):
            put(img, x, y, mul(BARK, rnd.uniform(0.85, 1.1)))
    for y in range(5, 12):
        for x in range(11, 15):
            dx, dy = x - 12, y - 8
            if dx * dx + dy * dy <= 10:
                r = (dx * dx + dy * dy) ** 0.5
                put(img, x, y, hexc("d9b27a") if r < 1.5 else (hexc("b8874d") if r < 2.5 else hexc("5c3a1e")))
    return img


def i_chunk(base, spots=None):
    img = new(16)
    blob(img, 8, 9, 6, 5, base, light=0.5)
    if spots:
        for (x, y) in ((6, 8), (9, 10), (10, 7), (7, 11)):
            put(img, x, y, spots[0]); put(img, x + 1, y, spots[1])
    return img


def i_gel():
    img = new(16)
    blob(img, 8, 10.5, 6, 4.5, hexc("4aa3ff", 225), light=0.3)
    put(img, 5, 9, hexc("ffffff")); put(img, 6, 8, hexc("ffffff"))
    return img


def i_potion():
    img = new(16)
    glass = hexc("c8d6e0", 210)
    rect(img, 7, 1, 8, 1, hexc("8a5a3b")); rect(img, 7, 2, 8, 4, glass)
    blob(img, 8, 10, 5, 5, hexc("e8304a"), light=0.4)
    put(img, 5, 8, hexc("ffffff")); put(img, 5, 9, hexc("ffffff"))
    return img


def i_berries():
    img = new(16)
    rect(img, 7, 2, 8, 5, hexc("3c8a2e")); rect(img, 9, 3, 11, 4, hexc("4c9e3a"))
    for (x, y) in ((5, 8), (9, 7), (7, 11), (11, 11), (3, 12)):
        blob(img, x + 1, y + 1, 2.2, 2.2, hexc("c8203a"), light=0.5)
        put(img, x, y, hexc("ff8090"))
    return img


def i_meat(cooked):
    img = new(16)
    base = hexc("9a5a2a") if cooked else hexc("d0505a")
    blob(img, 7, 8, 6, 5, base, light=0.4)
    rect(img, 11, 10, 14, 11, hexc("eee6d6")); rect(img, 14, 9, 15, 12, hexc("eee6d6"))
    if not cooked:
        for (x, y) in ((5, 7), (8, 9), (6, 10)):
            put(img, x, y, hexc("f0d0d0"))
    return img


def i_bone():
    img = new(16)
    for t in range(9):
        put(img, 3 + t, 12 - t, hexc("eee6d6")); put(img, 4 + t, 12 - t, hexc("d0c8b6"))
    for (x, y) in ((2, 12), (3, 13), (12, 3), (13, 2)):
        blob(img, x + 0.5, y + 0.5, 1.6, 1.6, hexc("eee6d6"), light=0.3)
    return img


def i_hide():
    img = new(16)
    for y in range(3, 14):
        for x in range(2, 14):
            if abs(x - 7.5) + abs(y - 8) * 0.8 < 7.5:
                put(img, x, y, mul(hexc("a07850"), rnd.uniform(0.9, 1.08)))
    return img


def tint_icon(img, f):
    out = img.copy()
    for y in range(out.height):
        for x in range(out.width):
            c = out.getpixel((x, y))
            if c[3]:
                out.putpixel((x, y), mul(c, f))
    return out


def i_gem():
    img = new(16)
    pts = {(7, 3), (8, 3)}
    for y in range(3, 14):
        w = y - 3 if y < 7 else 13 - y
        for x in range(8 - w - 1, 8 + w + 1):
            put(img, x, y, hexc("c060ff") if x < 8 else hexc("8030c0"))
    put(img, 6, 6, hexc("ffffff")); put(img, 7, 5, hexc("ffffff"))
    return img


def tint(img, col):
    out = img.copy()
    for y in range(out.height):
        for x in range(out.width):
            c = out.getpixel((x, y))
            if c[3]:
                l = (c[0] + c[1] + c[2]) / 765
                out.putpixel((x, y), (int(col[0] * (0.5 + l)), int(col[1] * (0.5 + l)), int(col[2] * (0.5 + l)), c[3]))
    return out


def i_leg(col):
    img = new(16)
    blob(img, 6, 7, 3.5, 3, col, light=0.4)
    for t in range(7):
        put(img, 8 + t, 9 + t // 2, mul(col, 0.85)); put(img, 8 + t, 10 + t // 2, mul(col, 0.7))
    rect(img, 14, 12, 15, 14, mul(col, 0.6))
    return img


def i_pelt(col):
    img = new(16)
    for y in range(2, 15):
        for x in range(1, 15):
            if abs(x - 7.5) * 1.1 + abs(y - 8) * 0.7 < 7 or (y in (3, 13) and x in (2, 13)):
                put(img, x, y, mul(col, rnd.uniform(0.85, 1.1)))
    return img


def i_feather(col):
    img = new(16)
    for t in range(13):
        x, y = 3 + t * 0.8, 14 - t
        put(img, int(x), int(y), hexc("e8e0d0"))
        for k in range(1, 4 - abs(t - 6) // 3):
            put(img, int(x) - k, int(y) + 1, col); put(img, int(x) + k, int(y) + 1, mul(col, 0.8))
    return img


def i_fang(col, big=False):
    img = new(16)
    n = 13 if big else 10
    for t in range(n):
        w = max(1, (n - t) // 3)
        x = 4 + t * 0.6 + (t * t) / 30.0
        y = 2 + t
        rect(img, int(x), int(y), int(x) + w, int(y), mul(col, 1.05 - t * 0.02))
    return img


def i_quill():
    img = new(16)
    for k in range(4):
        for t in range(12):
            put(img, 2 + k * 3 + t // 4, 14 - t, hexc("3a302a") if t < 7 else hexc("f0e8d8"))
    return img


def i_claw(col):
    img = new(16)
    for k in range(3):
        for t in range(9):
            x = 3 + k * 4 + int((t / 8) ** 2 * 3)
            put(img, x, 3 + t, col); put(img, x + 1, 3 + t, mul(col, 0.7))
    return img


def i_horn(col):
    img = new(16)
    for t in range(13):
        w = max(1, 3 - t // 4)
        rect(img, 7 - w // 2 + t // 6, 14 - t, 7 + w // 2 + t // 6, 14 - t, col if t % 3 else mul(col, 0.75))
    return img


def i_scale(col):
    img = new(16)
    for row in range(3):
        for k in range(3):
            blob(img, 4 + k * 4 + (row % 2) * 2, 5 + row * 4, 2.6, 2.4, col, light=0.5)
    return img


def i_tail(col, stripe):
    img = new(16)
    for t in range(14):
        a = t / 13 * 3.6
        x, y = 8 + math.cos(a) * (6 - t * 0.3), 8 + math.sin(a) * (6 - t * 0.3)
        rect(img, int(x), int(y), int(x) + 1, int(y) + 1, stripe if t % 3 == 0 else col)
    return img


def i_brain():
    img = new(16)
    blob(img, 8, 9, 6, 4.5, hexc("e898a8"), light=0.4)
    for x in range(3, 14, 3):
        for y in range(6, 13):
            if (x + y) % 4 == 0:
                put(img, x, y, hexc("b06070"))
    return img


def i_pouch(col, dust=None):
    img = new(16)
    blob(img, 8, 10, 5, 4.5, col, light=0.4)
    rect(img, 6, 4, 10, 5, mul(col, 0.7))
    if dust:
        for _ in range(6):
            put(img, rnd.randint(2, 13), rnd.randint(1, 6), dust)
    return img


def i_coins():
    img = new(16)
    for (x, y) in ((5, 11), (10, 12), (8, 8), (4, 7), (11, 7)):
        blob(img, x, y, 2.8, 2, hexc("f0c840"), light=0.5)
        put(img, x, y, hexc("b08820"))
    return img


def i_skull():
    img = new(16)
    blob(img, 8, 7, 5, 4.5, hexc("ece4d2"), light=0.3)
    rect(img, 6, 10, 10, 13, hexc("ece4d2"))
    rect(img, 5, 6, 6, 8, BLACK); rect(img, 10, 6, 11, 8, BLACK)
    for x in (6, 8, 10):
        put(img, x, 12, BLACK)
    return img


def i_arrows():
    img = new(16)
    for k in range(3):
        for t in range(12):
            put(img, 2 + t + k, 13 - t + k, hexc("8a6a3a"))
        put(img, 13 + k, 2 + k, hexc("c8c8d0")); put(img, 2 + k, 13 + k, hexc("e8e0d0"))
    return img


def i_dust(col):
    img = new(16)
    for _ in range(14):
        x, y = rnd.randint(2, 13), rnd.randint(2, 13)
        put(img, x, y, col)
        if rnd.random() < 0.3:
            put(img, x + 1, y, (255, 255, 255, 255)); put(img, x, y + 1, (255, 255, 255, 255))
    return img


def i_wing():
    img = new(16)
    for y in range(2, 14):
        for x in range(2, 14):
            if ((x - 5) / 4) ** 2 + ((y - 6) / 5) ** 2 < 1 or ((x - 10) / 4) ** 2 + ((y - 9) / 4) ** 2 < 1:
                put(img, x, y, (190, 230, 255, 170))
    return img


def i_silk():
    img = new(16)
    blob(img, 8, 8, 5, 5, hexc("f4f4f8"), light=0.3)
    for t in range(16):
        put(img, int(8 + math.cos(t) * 4), int(8 + math.sin(t * 1.3) * 4), hexc("c8c8d8"))
    return img


def i_sac(col):
    img = new(16)
    blob(img, 8, 9, 5, 5, col, light=0.5)
    put(img, 6, 7, hexc("ffffff"))
    return img


def i_drop(col):
    img = new(16)
    for y in range(3, 14):
        w = int((y - 3) * 0.6) if y < 10 else int((14 - y) * 1.3)
        for x in range(8 - w, 9 + w):
            put(img, x, y, col)
    put(img, 7, 9, hexc("ffffff"))
    return img


def i_bark(col):
    img = new(16)
    rect(img, 3, 2, 12, 14, col)
    for x in range(4, 12, 3):
        rect(img, x, 2, x, 14, mul(col, 0.7))
    return img


def i_eye(iris):
    img = new(16)
    blob(img, 8, 8, 6, 5, hexc("f4f0e8"), light=0.2)
    blob(img, 8, 8, 3, 3, iris, light=0.3)
    put(img, 8, 8, BLACK)
    return img


def i_vial(col):
    img = new(16)
    rect(img, 7, 1, 8, 2, hexc("8a5a3b")); rect(img, 7, 3, 8, 5, hexc("c8d6e0"))
    blob(img, 8, 10, 4.5, 4.5, col, light=0.4)
    put(img, 6, 8, hexc("ffffff"))
    return img


def i_charm():
    img = new(16)
    for t in range(12):
        put(img, 3 + t, 3 + t, hexc("ece4d2"))
    for (x, y, c) in ((5, 9, hexc("d03020")), (8, 12, hexc("3a7ad0")), (11, 6, hexc("e0c040"))):
        rect(img, x, y, x + 1, y + 2, c)
    return img


def i_club(col, spikes=False, size=1.0):
    img = new(16)
    for t in range(13):
        w = 1 + int(t / 12 * 3 * size)
        rect(img, 2 + t - w // 2, 14 - t - w // 2, 2 + t + w // 2, 14 - t + w // 2, mul(col, 1.1 if t % 2 else 0.9))
    if spikes:
        for (x, y) in ((10, 3), (14, 6), (12, 1), (15, 2), (9, 6)):
            put(img, x, y, hexc("e8e0d0"))
    return img


def i_spear():
    img = new(16)
    for t in range(12):
        put(img, 1 + t, 14 - t, hexc("8a5a30"))
    for t in range(4):
        rect(img, 12 + t // 2, 3 - t // 2, 13 + t // 2, 4 - t // 2, hexc("f0e8d8"))
    return img


def i_boots(col):
    img = new(16)
    for x0 in (2, 9):
        rect(img, x0, 4, x0 + 3, 12, col); rect(img, x0, 11, x0 + 5, 13, mul(col, 0.75))
    return img


def i_bow(col):
    img = new(16)
    for t in range(15):
        put(img, 4 + int(math.sin(t / 14 * math.pi) * 5), t, col)
    rect(img, 4, 0, 4, 14, hexc("e8e8e8"))
    return img


def i_bomb():
    img = new(16)
    blob(img, 8, 10, 5, 5, hexc("4a4a52"), light=0.5)
    rect(img, 8, 3, 9, 5, hexc("8a6a3a"))
    put(img, 10, 2, hexc("ffd040")); put(img, 11, 1, hexc("ff8020"))
    return img


def i_shield(col, rim, spikes=False):
    img = new(16)
    for y in range(2, 15):
        w = 6 if y < 9 else max(1, 6 - (y - 9))
        for x in range(8 - w, 8 + w):
            edge = x in (8 - w, 7 + w) or y == 2
            put(img, x, y, rim if edge else mul(col, 1.1 if x < 8 else 0.9))
    if spikes:
        for (x, y) in ((1, 3), (14, 3), (8, 0), (3, 10), (12, 10)):
            put(img, x, y, hexc("e8e0d0"))
    return img


def skill_icon(cls_col, glyph):
    img = new(32)
    bg = mul(cls_col, 0.28)
    rect(img, 0, 0, 31, 31, bg)
    for i in range(32):
        for (x, y) in ((i, 0), (i, 31), (0, i), (31, i)):
            img.putpixel((x, y), mul(cls_col, 0.9))
    c, h = cls_col, mul(cls_col, 1.3)
    if glyph == "arc":
        for t in range(40):
            a = math.radians(-60 + t * 3)
            for r in (11, 12, 13):
                put(img, int(12 + math.cos(a) * r), int(16 + math.sin(a) * r), h if r == 12 else c)
    elif glyph == "line":
        rect(img, 4, 15, 27, 16, h); rect(img, 24, 12, 27, 19, c)
    elif glyph == "around":
        for t in range(60):
            a = t / 60 * math.tau
            put(img, int(16 + math.cos(a) * 11), int(16 + math.sin(a) * 11), h)
            put(img, int(16 + math.cos(a) * 7), int(16 + math.sin(a) * 7), c)
    elif glyph == "dash":
        for k in range(3):
            rect(img, 4 + k * 7, 14, 8 + k * 7, 17, mul(c, 0.6 + 0.2 * k))
        rect(img, 24, 11, 27, 20, h)
    elif glyph == "blink":
        blob(img, 11, 16, 5, 7, mul(c, 0.5), light=0.1); blob(img, 21, 16, 5, 7, h, light=0.2)
    elif glyph == "throw":
        for t in range(18):
            put(img, 5 + t, 25 - t, c)
        rect(img, 22, 5, 26, 9, h)
    elif glyph == "vault":
        for t in range(24):
            put(img, 4 + t, int(24 - math.sin(t / 23 * math.pi) * 16), h)
    elif glyph == "stance":
        img2 = x2(i_shield(c, h))
        img.alpha_composite(img2, (0, 0))
    elif glyph == "multi":
        for k in range(3):
            for t in range(12):
                put(img, 6 + k * 7 + t // 3, int(24 - t * 1.4), h)
    elif glyph == "launch":
        for t in range(20):
            put(img, 6 + t, 24 - t, c)
        blob(img, 25, 7, 3, 3, h, light=0.3)
    else:  # passive: a star
        for t in range(10):
            a = t / 10 * math.tau - math.pi / 2
            r = 11 if t % 2 == 0 else 5
            x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r
            for k in range(8):
                put(img, int(16 + (x - 16) * k / 7), int(16 + (y - 16) * k / 7), h)
    return img


def x2(img):
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


def fit32(img):
    """Crop to content and fit inside 32x32 (used for placeable icons)."""
    box = img.getbbox()
    if not box:
        return new(32)
    c = img.crop(box)
    s = min(30 / c.width, 30 / c.height, 1.0)
    if s < 1.0:
        c = c.resize((max(1, int(c.width * s)), max(1, int(c.height * s))), Image.NEAREST)
    out = new(32)
    out.alpha_composite(c, ((32 - c.width) // 2, (32 - c.height) // 2))
    return out


def ui_marks():
    target = new(32)
    for i in range(32):
        for (x, y) in ((i, 0), (i, 1), (i, 30), (i, 31), (0, i), (1, i), (30, i), (31, i)):
            target.putpixel((x, y), (230, 40, 40, 255))
    hover = new(32)
    for i in range(32):
        for (x, y) in ((i, 0), (i, 31), (0, i), (31, i)):
            hover.putpixel((x, y), (255, 255, 255, 200))
    return target, hover


# ================================================================= ability icons (32x32)
def ab_icon(kind):
    img = new(32)
    bgc = {"bolt": hexc("1c2a4a"), "whirl": hexc("3a2a1a"), "dash": hexc("1e3a2a"), "meteor": hexc("4a1c14")}[kind]
    rect(img, 0, 0, 31, 31, bgc)
    for i in range(32):
        for (x, y) in ((i, 0), (i, 31), (0, i), (31, i)):
            img.putpixel((x, y), mul(bgc, 1.8))
    if kind == "bolt":
        blob(img, 18, 14, 7, 7, hexc("7fc8ff"), light=0.5)
        blob(img, 18, 14, 3.5, 3.5, hexc("ffffff"), light=0.1)
        for t in range(10):
            put(img, 11 - t, 20 + t // 2, hexc("4a90e0")); put(img, 10 - t, 19 + t // 2, hexc("7fc8ff"))
    elif kind == "whirl":
        for t in range(140):
            a = t / 140 * math.tau * 1.6
            r = 3 + t / 140 * 11
            x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r
            rect(img, int(x), int(y), int(x) + 1, int(y) + 1, hexc("e8e8f0") if t % 20 < 14 else hexc("a0a0b0"))
    elif kind == "dash":
        for k, x0 in enumerate((4, 12)):
            for y in range(8, 25):
                w = 8 - abs(y - 16)
                for x in range(x0, x0 + w + 4):
                    put(img, x, y, mul(hexc("70e0a0"), 0.6 + 0.4 * k))
        rect(img, 20, 14, 28, 18, hexc("d0ffe0"))
    else:
        for t in range(14):
            put(img, 4 + t, 4 + t, hexc("ff9a30")); put(img, 5 + t, 4 + t, hexc("ffd060")); put(img, 4 + t, 5 + t, hexc("ff6020"))
        blob(img, 21, 21, 7, 7, hexc("8a3a20"), light=0.5)
        blob(img, 20, 20, 3, 3, hexc("ffb040"), light=0.2)
    return img


# ================================================================= main
# ================================================================= dungeons
def dungeon_floor_tile(moss=False):
    img = new(32)
    for y in range(32):
        for x in range(32):
            off = 8 if (y // 16) % 2 else 0
            edge = (x + off) % 16 == 0 or y % 16 == 0
            base = rnd.choice([hexc("5c5a66"), hexc("57555f"), hexc("625f6b")])
            put(img, x, y, hexc("33313a") if edge else base)
    for _ in range(3):
        x, y = rnd.randrange(32), rnd.randrange(32)
        for t in range(rnd.randint(3, 6)):
            put(img, x, y, hexc("403e48")); x += rnd.choice((0, 1)); y += rnd.choice((0, 1))
    if moss:
        for _ in range(70):
            x, y = rnd.randrange(32), rnd.randrange(32)
            put(img, x, y, rnd.choice([hexc("4a6a38"), hexc("3e5e30"), hexc("5a7a40")]))
    return img


def dungeon_wall_tile():
    img = new(32)
    for y in range(32):
        for x in range(32):
            row = y // 8
            off = 6 if row % 2 else 0
            mortar = y % 8 == 7 or (x + off) % 12 == 11
            put(img, x, y, hexc("17161c") if mortar else mul(hexc("2c2a34"), rnd.uniform(0.9, 1.1)))
        if y % 8 == 0:
            for x in range(32):
                put(img, x, y, hexc("3a3844"))
    return img


def chasm_tile():
    img = new(32)
    for y in range(32):
        for x in range(32):
            put(img, x, y, rnd.choice([hexc("050508"), hexc("07070b"), hexc("040406")]))
    for _ in range(4):
        put(img, rnd.randrange(32), rnd.randrange(32), hexc("1c1c2c"))
    return img


def bog_tile():
    img = g_noise([hexc("3e4428"), hexc("3a4024"), hexc("42482c")])
    for _ in range(5):
        cx, cy = rnd.randrange(4, 28), rnd.randrange(4, 28)
        blob(img, cx, cy, 2.2, 1.6, hexc("566a34"), light=0.6)
        put(img, cx - 1, cy - 1, hexc("9ab070"))
    return img


GROUND.extend([
    ("dungeon_floor", lambda: dungeon_floor_tile()),
    ("dungeon_wall", dungeon_wall_tile),
    ("chasm", chasm_tile),
    ("bog", bog_tile),
    ("moss_floor", lambda: dungeon_floor_tile(True)),
])


# ================================================================= sci-fi world ground
def plating_tile():
    img = new(32)
    for y in range(32):
        for x in range(32):
            seam = x % 16 == 0 or y % 16 == 0
            put(img, x, y, hexc("4e5258") if seam else rnd.choice([hexc("737880"), hexc("6e737b"), hexc("787d85")]))
    for cx, cy in ((3, 3), (19, 3), (3, 19), (19, 19)):
        put(img, cx, cy, hexc("a0a6ae"))
    for _ in range(3):                      # cracks and rust
        x, y = rnd.randrange(32), rnd.randrange(32)
        for i in range(rnd.randint(3, 7)):
            put(img, (x + i) % 32, (y + i // 2) % 32, hexc("3a3c40"))
        put(img, x, y, hexc("8a5a3a"))
    return img


def toxic_tile():
    img = g_noise([hexc("6a8a20"), hexc("648420"), hexc("709028")])
    for _ in range(6):
        blob(img, rnd.randrange(32), rnd.randrange(32), 1.6, 1.2, hexc("b0e040"), light=0.6)
    return img


def xeno_pool_tile():
    img = g_noise([hexc("1e6a7a"), hexc("1a6474"), hexc("227080")])
    for _ in range(8):
        put(img, rnd.randrange(32), rnd.randrange(32), rnd.choice([hexc("70f0e0"), hexc("a0fff0")]))
    return img


def xeno_glow_tile():
    img = g_noise([hexc("2a7a78"), hexc("267270"), hexc("2e8280")])
    for _ in range(10):
        cx, cy = rnd.randrange(32), rnd.randrange(32)
        put(img, cx, cy, hexc("80ffe8"))
        put(img, (cx + 1) % 32, cy, hexc("40c8b8"))
    return img


GROUND.extend([
    ("rust_dirt", speckle([hexc("7a6050"), hexc("745a4a"), hexc("806656")], [hexc("9a5a30"), hexc("5a4a40"), hexc("8a8a8a")], 22)),
    ("plating", plating_tile),
    ("toxic_pool", toxic_tile),
    ("xeno_moss", speckle([hexc("5a3478"), hexc("543070"), hexc("603a80")], [hexc("8a50b0"), hexc("3a2050"), hexc("40c0b0")], 26)),
    ("xeno_glow", xeno_glow_tile),
    ("xeno_pool", xeno_pool_tile),
    ("grey_sand", speckle([hexc("9a9690"), hexc("94908a"), hexc("a09c96")], [hexc("7a7670"), hexc("b8b4ae")], 18)),
])


def d_block(img, x0, y0, x1, y1, top, front):
    """A 3/4-view stone block: lighter top face, darker front."""
    rect(img, x0, y0, x1, y0 + (y1 - y0) // 3, top)
    rect(img, x0, y0 + (y1 - y0) // 3 + 1, x1, y1, front)
    rect(img, x0, y0, x1, y0, mul(top, 1.25))


def o_dungeon_entrance():
    img = new(64)
    shadow(img, 32, 61, 28, 4)
    d_block(img, 6, 18, 57, 62, hexc("6a6874"), hexc("4a4852"))
    for y in range(34, 62):           # brick lines on the front
        for x in range(6, 58):
            if (y - 34) % 7 == 6 or (x + (6 if ((y - 34) // 7) % 2 else 0)) % 12 == 0:
                put(img, x, y, hexc("34323a"))
    for y in range(30, 63):           # dark archway with steps going down
        for x in range(20, 45):
            if ((x - 32) / 12.5) ** 2 + ((y - 63) / 31) ** 2 <= 1:
                put(img, x, y, hexc("0a0a0e"))
    for k, y in enumerate(range(50, 63, 4)):
        rect(img, 22 + k, y, 42 - k, y + 1, hexc("2a2a32"))
    blob(img, 32, 24, 4, 3.5, hexc("e8e2d0"), light=0.3)           # skull keystone
    put(img, 30, 24, BLACK); put(img, 34, 24, BLACK); rect(img, 31, 26, 33, 26, hexc("5a5a5a"))
    for _ in range(40):
        put(img, rnd.randint(6, 57), rnd.randint(18, 62), hexc("3e5a30"))   # moss
    return img


def o_dungeon_exit():
    img = new(64)
    for y in range(30, 63):
        for x in range(18, 47):
            d = ((x - 32) / 15) ** 2 + ((y - 46) / 17) ** 2
            if d <= 1:
                put(img, x, y, (255, 230, 180, int(70 * (1 - d))))
    for k in range(6):
        y = 58 - k * 5
        rect(img, 20 + k, y, 44 - k, y + 3, hexc("8a8794") if k % 2 else hexc("7a7884"))
        rect(img, 20 + k, y, 44 - k, y, hexc("a8a5b2"))
    return img


def o_dchest(kind):
    img = o_chest(False)
    if kind == "normal":
        img = tint(img, hexc("8a6a4a"))
    elif kind == "rich":
        img = tint(img, hexc("e8b830"))
        for _ in range(6):
            put(img, rnd.randint(20, 44), rnd.randint(38, 58), hexc("ffffff"))
    else:
        img = tint(img, hexc("b060e0"))
        for y in range(20, 64):
            for x in range(10, 54):
                d = ((x - 32) / 22) ** 2 + ((y - 48) / 16) ** 2
                if d < 1 and img.getpixel((x, y))[3] == 0:
                    put(img, x, y, (230, 160, 255, int(60 * (1 - d))))
        rect(img, 30, 43, 34, 50, hexc("ffe060"))
    return img


def o_iron_door(open_):
    img = wall(stone_front, hexc("5a5866"))
    img = tint(img, hexc("5a5866"))
    if open_:
        rect(img, 22, 38, 41, 63, hexc("0c0c10"))
        rect(img, 18, 38, 21, 63, hexc("4a4a52"))
    else:
        rect(img, 21, 38, 42, 63, hexc("4e5058"))
        for x in range(23, 42, 4):
            rect(img, x, 39, x, 62, hexc("6a6c76"))
        rect(img, 21, 46, 42, 47, hexc("2e2e36")); rect(img, 21, 56, 42, 57, hexc("2e2e36"))
        blob(img, 37, 51, 2.2, 2.2, hexc("c0a040"), light=0.4); put(img, 37, 52, BLACK)
    return img


def o_cracked_wall():
    img = tint(wall(stone_front, hexc("3a3844")), hexc("4a4852"))
    for start in ((24, 38), (38, 44), (30, 50)):
        x, y = start
        for t in range(12):
            put(img, x, y, hexc("0e0e12")); put(img, x + 1, y, hexc("1a1a20"))
            x += rnd.choice((-1, 0, 1)); y += 1
    return img


def o_rotten_barricade():
    img = new(64)
    shadow(img, 32, 61, 18, 3)
    for (x0, y0, x1, y1) in ((14, 40, 50, 58), (14, 58, 50, 40)):
        for t in range(40):
            x = int(x0 + (x1 - x0) * t / 39); y = int(y0 + (y1 - y0) * t / 39)
            rect(img, x, y - 2, x + 1, y + 2, mul(hexc("5a4a32"), rnd.uniform(0.8, 1.05)))
    for y in (42, 50, 57):
        rect(img, 16, y, 48, y + 2, mul(hexc("6a5638"), rnd.uniform(0.85, 1.0)))
    for _ in range(30):
        put(img, rnd.randint(16, 48), rnd.randint(38, 60), hexc("4a6a32"))
    return img


def o_pit(roped):
    img = new(64)
    blob(img, 32, 50, 15, 10, hexc("3a3842"), light=0.3, jitter=0.1)
    for y in range(38, 62):
        for x in range(16, 49):
            if ((x - 32) / 12.5) ** 2 + ((y - 50) / 8) ** 2 <= 1:
                put(img, x, y, hexc("020203") if y > 46 else hexc("0c0c10"))
    if roped:
        rect(img, 20, 36, 21, 44, hexc("7a5a30"))
        for t in range(14):
            put(img, 21 + t // 2, 40 + t, hexc("c8a060")); put(img, 22 + t // 2, 40 + t, hexc("a08048"))
    return img


def o_rope_up():
    img = new(64)
    for y in range(20, 64):
        for x in range(20, 45):
            d = ((x - 32) / 12) ** 2 + ((y - 44) / 22) ** 2
            if d <= 1:
                put(img, x, y, (255, 240, 200, int(60 * (1 - d))))
    for y in range(0, 58):
        put(img, 31 + (y // 4) % 2, y, hexc("c8a060")); put(img, 32 + (y // 4) % 2, y, hexc("a08048"))
    blob(img, 32, 58, 4, 2, hexc("a08048"), light=0.3)
    return img


def o_spike_plate(up):
    img = new(64)
    rect(img, 18, 36, 45, 61, hexc("5e5c68"))
    rect(img, 18, 36, 45, 36, hexc("74727e")); rect(img, 18, 61, 45, 61, hexc("3a3842"))
    for x in range(21, 44, 5):
        for y in range(40, 60, 6):
            if up:
                for t in range(6):
                    put(img, x, y - t, hexc("d8d8e0") if t > 2 else hexc("9a9aa4"))
            else:
                put(img, x, y, hexc("2a2830"))
    return img


def o_arrow_trap():
    img = tint(wall(stone_front, hexc("3a3844")), hexc("4a4852"))
    rect(img, 30, 42, 45, 45, hexc("08080a"))
    rect(img, 44, 43, 47, 44, hexc("c8c8d0"))
    return img


def o_vent():
    img = new(64)
    rect(img, 22, 42, 41, 57, hexc("2a2a30"))
    for x in range(23, 41, 3):
        rect(img, x, 43, x, 56, hexc("5a5a64"))
    for _ in range(14):
        put(img, rnd.randint(22, 42), rnd.randint(34, 50), (140, 220, 90, 120))
    return img


def o_brazier():
    img = new(64)
    shadow(img, 32, 61, 10, 3)
    for x0 in (25, 32, 39):
        rect(img, x0, 46, x0, 60, hexc("3a3a40"))
    blob(img, 32, 44, 10, 4, hexc("4a4a52"), light=0.5)
    for _ in range(50):
        x = rnd.gauss(32, 4); y = 42 - abs(rnd.gauss(0, 7))
        put(img, int(x), int(y), rnd.choice([hexc("ffd040"), hexc("ff8a20"), hexc("ff5a10"), hexc("fff0a0")]))
    return img


def o_pillar():
    img = new(64)
    shadow(img, 32, 61, 11, 3)
    rect(img, 22, 56, 42, 61, hexc("5a5866")); rect(img, 22, 56, 42, 56, hexc("7a7886"))
    for y in range(12, 56):
        for x in range(25, 40):
            put(img, x, y, mul(hexc("7a7886"), 1.15 if x < 28 else (0.8 if x > 36 else 1.0)))
    rect(img, 22, 8, 42, 12, hexc("6a6876")); rect(img, 22, 8, 42, 8, hexc("8a8896"))
    for _ in range(10):
        put(img, rnd.randint(25, 39), rnd.randint(14, 55), hexc("54525e"))
    return img


def o_coffin(open_):
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    d_block(img, 16, 30, 47, 61, hexc("7a7884"), hexc("55535e"))
    if open_:
        rect(img, 19, 32, 44, 39, hexc("15141a"))
        rect(img, 30, 22, 46, 28, hexc("6a6874"))
    else:
        rect(img, 30, 31, 33, 40, hexc("9a98a6")); rect(img, 26, 34, 37, 36, hexc("9a98a6"))   # cross on the lid
    return img


def o_bookshelf():
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    rect(img, 16, 22, 47, 61, hexc("5a3a1e"))
    for y in (24, 36, 48):
        x = 18
        while x < 45:
            w = rnd.randint(2, 3)
            rect(img, x, y, x + w - 1, y + 9, rnd.choice([hexc("8a2a2a"), hexc("2a4a8a"), hexc("3a6a2a"), hexc("8a6a2a"), hexc("5a2a6a")]))
            x += w + rnd.choice((0, 0, 1))
        rect(img, 16, y + 10, 47, y + 11, hexc("3a2412"))
    return img


def o_shrine(lit):
    img = new(64)
    shadow(img, 32, 61, 14, 3)
    d_block(img, 18, 44, 45, 61, hexc("8a8896"), hexc("62606e"))
    col = hexc("70d8ff") if lit else hexc("50606a")
    for y in range(16, 44):
        w = (44 - y) // 4
        rect(img, 32 - w, y, 32 + w, y, mul(col, 1.1 if y < 28 else 0.95))
    if lit:
        for y in range(4, 50):
            for x in range(16, 49):
                d = ((x - 32) / 16) ** 2 + ((y - 28) / 22) ** 2
                if d < 1 and img.getpixel((x, y))[3] == 0:
                    put(img, x, y, (140, 220, 255, int(55 * (1 - d))))
    return img


def o_portal():
    img = new(64)
    for y in range(8, 64):
        for x in range(8, 57):
            d = ((x - 32) / 18) ** 2 + ((y - 40) / 22) ** 2
            if d <= 1:
                a = math.atan2(y - 40, x - 32)
                swirl = 0.5 + 0.5 * math.sin(a * 3 + d * 9)
                put(img, x, y, (int(120 + 100 * swirl), int(60 + 60 * swirl), 255, int(230 * (1 - d * 0.6))))
    return img


def o_urn():
    img = new(64)
    shadow(img, 32, 61, 8, 2)
    blob(img, 32, 52, 8, 8, hexc("a06a3a"), light=0.5)
    rect(img, 28, 40, 36, 44, hexc("8a5a30")); rect(img, 27, 39, 37, 40, hexc("b07a45"))
    rect(img, 25, 51, 39, 52, hexc("6a4422"))
    return img


def o_skull_pile():
    img = new(64)
    for (x, y) in ((27, 56), (36, 57), (32, 51), (40, 52), (24, 50)):
        blob(img, x, y, 3.5, 3, hexc("e8e2d0"), light=0.4)
        put(img, x - 1, y, BLACK); put(img, x + 1, y, BLACK)
    return img


OBJECTS.extend([
    ("dungeon_entrance", o_dungeon_entrance), ("dungeon_exit", o_dungeon_exit),
    ("dchest", lambda: o_dchest("normal")), ("dchest_rich", lambda: o_dchest("rich")), ("boss_chest", lambda: o_dchest("boss")),
    ("locked_door", lambda: o_iron_door(False)), ("door_unlocked", lambda: o_iron_door(True)),
    ("cracked_wall", o_cracked_wall), ("rotten_barricade", o_rotten_barricade),
    ("pit", lambda: o_pit(False)), ("pit_roped", lambda: o_pit(True)), ("rope_up", o_rope_up),
    ("spike_plate", lambda: o_spike_plate(False)), ("spike_plate_up", lambda: o_spike_plate(True)),
    ("arrow_trap", o_arrow_trap), ("vent", o_vent), ("brazier", o_brazier), ("pillar", o_pillar),
    ("coffin", lambda: o_coffin(False)), ("coffin_open", lambda: o_coffin(True)), ("bookshelf", o_bookshelf),
    ("shrine", lambda: o_shrine(True)), ("shrine_used", lambda: o_shrine(False)), ("portal", o_portal),
    ("urn", o_urn), ("skull_pile", o_skull_pile),
])


def bat():
    def draw(img, d, f):
        shadow(img, 16, 29, 5, 1.5)
        flap = {0: 0, 1: -4, 2: 3}[f]
        B = hexc("3a3040")
        for sx in (-1, 1):
            for t in range(9):
                y = 13 + flap * (t / 8) + abs(t - 4) * 0.4
                rect(img, 16 + sx * (3 + t), int(y), 16 + sx * (3 + t), int(y) + 3 - t // 4, mul(B, 0.85))
        blob(img, 16, 15, 3.5, 4, B, light=0.4)
        rect(img, 13, 9, 14, 11, B); rect(img, 18, 9, 19, 11, B)
        if d != "up":
            put(img, 15, 14, hexc("ff4040")); put(img, 17, 14, hexc("ff4040"))
    return build_sheet(draw)


def wisp():
    def draw(img, d, f):
        r0 = {0: 0, 1: 1, 2: -1}[f]
        for y in range(32):
            for x in range(32):
                dd = ((x - 16) ** 2 + (y - 15 - r0) ** 2) ** 0.5
                if dd < 12:
                    put(img, x, y, (150, 220, 255, int(110 * (1 - dd / 12) ** 1.5)))
        blob(img, 16, 15 + r0, 4, 4.5, hexc("d8f4ff"), light=0.2)
        for t in range(6):
            put(img, 16 + int(math.sin(t + f) * 2), 20 + r0 + t, (180, 230, 255, 200 - t * 30))
        if d != "up":
            put(img, 15, 14 + r0, hexc("2a5a8a")); put(img, 17, 14 + r0, hexc("2a5a8a"))
    return build_sheet(draw)


def gel_cube():
    sheet = new(96, 128)
    for row in range(4):
        for col in range(3):
            img = new(32)
            sq = {0: 0, 1: 1, 2: -1}[col]
            shadow(img, 16, 29, 11, 2.5)
            for y in range(8 + sq, 29):
                for x in range(5 - sq, 28 + sq):
                    edge = x in (5 - sq, 27 + sq) or y == 8 + sq
                    put(img, x, y, (120, 220, 200, 200 if edge else 120))
            blob(img, 13, 20, 2.5, 2.5, hexc("e8e2d0"), light=0.3)   # something swallowed
            rect(img, 20, 22, 23, 23, hexc("8a8a92"))
            rect(img, 7, 10 + sq, 10, 11 + sq, (230, 255, 250, 230))
            sheet.paste(img, (col * 32, row * 32))
    return sheet


def mimic():
    chest = o_dchest("normal")
    def draw(img, d, f):
        shadow(img, 16, 29, 10, 2.5)
        bob = {0: 0, 1: -1, 2: 1}[f]
        for k, x0 in enumerate((8, 13, 18, 23)):   # little legs
            rect(img, x0, 25, x0 + 1, 29 - ((k + f) % 2), hexc("5a3a2a"))
        rect(img, 5, 16 + bob, 27, 26 + bob, hexc("7a5a3a"))
        rect(img, 5, 16 + bob, 27, 16 + bob, hexc("9a7a52"))
        for x in (5, 16, 27):
            rect(img, x, 16 + bob, x, 26 + bob, hexc("c09a50"))
        rect(img, 5, 6 + bob, 27, 12 + bob, hexc("8a6a42"))   # open lid
        rect(img, 6, 12 + bob, 26, 15 + bob, hexc("5a1018"))  # mouth
        for x in range(6, 27, 3):
            put(img, x, 13 + bob, hexc("f4f0e0")); put(img, x + 1, 15 + bob, hexc("f4f0e0"))
        if d != "up":
            rect(img, 14, 14 + bob, 18, 18 + bob, hexc("d04a5a"))   # tongue
            put(img, 10, 9 + bob, hexc("ffe040")); put(img, 22, 9 + bob, hexc("ffe040"))
    return build_sheet(draw)


def disguise_sheet(obj_img, crop, w):
    """A creature sheet that just shows an object (a mimic as a chest, a gargoyle as a statue)."""
    part = obj_img.crop(crop)
    h = int(part.height * w / part.width)
    small = part.resize((w, h), Image.NEAREST)
    sheet = new(96, 128)
    for row in range(4):
        for col in range(3):
            sheet.paste(small, (col * 32 + (32 - w) // 2, row * 32 + 32 - h), small)
    return sheet


def snow_bestiary():
    ## Snow biome (levels 25-50).
    F = hexc
    raider = {"skin": F("e8c8a8"), "hair": F("d8c070"), "shirt": F("7a7a84"), "pants": F("5a4a3a"), "boots": F("3a2e24")}
    return {
        "snow_hare": quad(F("f4f6fa"), F("c8d0dc"), F("ffffff"), blen=6, bh=4, leg=4, head=4, snout=2, tail="stub", ears="pointy", eye=BLACK),
        "caribou": quad(F("8a7a68"), F("5e5244"), F("e8e0d4"), blen=10, bh=5, leg=10, head=4, snout=4, tail="stub", ears="pointy", antlers=True,
                        belly=F("e8e0d4"), eye=BLACK),
        "musk_ox": quad(F("4a3a2e"), F("2e241c"), F("7a6a58"), blen=11, bh=7, leg=5, head=6, snout=3, tail="stub", ears="round", tusks=True,
                        muzzle=F("8a7a68"), eye=BLACK),
        "polar_bear": quad(F("f0f0ea"), F("c4c6c0"), F("ffffff"), blen=12, bh=7, leg=6, head=6, snout=4, tail="stub", ears="round",
                           muzzle=F("e0dcd0"), eye=BLACK),
        "mammoth": quad(F("6a4a32"), F("4a3222"), F("8a6a4a"), blen=13, bh=8, leg=7, head=7, snout=5, tail="thin", ears="round", tusks=True,
                        muzzle=F("7a5a40"), eye=BLACK),
        "snow_wolf": quad(F("e8ecf2"), F("aab4c6"), F("ffffff"), blen=10, bh=5, leg=7, head=5, snout=4, tail="bushy", ears="pointy",
                          belly=F("ffffff"), muzzle=F("d8dce8"), eye=F("60c0ff")),
        "frost_imp": humanoid2({"skin": F("7ab0e0"), "hair": F("4a7ab0"), "shirt": F("5a8ac0"), "pants": F("4a7ab0"), "boots": F("3a5a90")},
                               horns=F("e0f0ff"), wings=F("a0d0ff"), glow_eyes=F("e0f8ff"), weapon="staff", orb=F("a0e0ff")),
        "frost_raider": humanoid2(raider, helmet=F("9aa0aa"), horns=F("e8e2d0"), pauldrons=F("e8ecf2"), weapon="sword"),
        "frost_raider_archer": humanoid2(dict(raider, shirt=F("5a6a7a")), hood=F("e8ecf2"), weapon="bow"),
        "ice_wraith": humanoid2({"skin": F("a8d0f0"), "hair": F("d8f0ff"), "shirt": F("8ab8e0"), "pants": F("6a98c8"), "boots": F("4a78a8")},
                                hood=F("c8e4ff"), mask=True, glow_eyes=F("e0f8ff")),
        "yeti": humanoid2({"skin": F("e8ecf2"), "hair": F("ffffff"), "shirt": F("e8ecf2"), "pants": F("d8dce4"), "boots": F("b8c0cc")},
                          fur=True, horns=F("8a9ab0"), glow_eyes=F("60c0ff")),
        "frost_giant": humanoid2({"skin": F("7aa0c8"), "hair": F("e8f4ff"), "shirt": F("5a7aa0"), "pants": F("3a5a80"), "boots": F("2a4060")},
                                 crown=F("c8e8ff"), pauldrons=F("d8f0ff"), weapon="club", glow_eyes=F("e0f8ff")),
    }


def desert_bestiary():
    ## Desert biome (levels 25-50).
    F = hexc
    raider = {"skin": F("c08a5a"), "hair": F("2a1e14"), "shirt": F("d8c8a0"), "pants": F("a08a60"), "boots": F("6a5030")}
    return {
        "sand_lizard": quad(F("c8a868"), F("8a7040"), F("e8d8a8"), blen=7, bh=3, leg=3, head=3, snout=3, tail="thin", ears="round", eye=BLACK),
        "camel": quad(F("c89a60"), F("8a6a40"), F("e0c090"), blen=11, bh=7, leg=11, head=4, snout=4, tail="thin", ears="round", eye=BLACK),
        "sand_rhino": quad(F("9a9088"), F("6a625a"), F("c0b8b0"), blen=12, bh=7, leg=6, head=6, snout=4, tail="thin", ears="round", horn=True, eye=BLACK),
        "jackal": quad(F("c8a060"), F("8a6a3a"), F("e8d8b0"), blen=9, bh=4, leg=7, head=4, snout=5, tail="bushy", ears="pointy",
                       muzzle=F("e8d8b0"), belly=F("e8d8b0"), eye=F("e0a020")),
        "vulture": bird(F("4a3a30"), F("2e2620"), "owl"),
        "giant_scarab": spider(F("2a5a4a"), F("e0c040")),
        "giant_scorpion": spider(F("b08040"), F("5a3a1a")),
        "sand_raider": humanoid2(raider, hood=F("d8c8a0"), mask=True, weapon="sword"),
        "sand_raider_archer": humanoid2(dict(raider, shirt=F("b8a070")), hood=F("b8a070"), mask=True, weapon="bow"),
        "djinn": humanoid2({"skin": F("4a8ad8"), "hair": F("1a1a2a"), "shirt": F("e0a030"), "pants": F("7a3aa0"), "boots": F("4a8ad8")},
                           hat=F("e0a030"), glow_eyes=F("ffe080"), weapon="staff", orb=F("ff8030")),
        "mummy": humanoid2({"skin": F("d8c8a0"), "hair": F("d8c8a0"), "shirt": F("d0c098"), "pants": F("c0b088"), "boots": F("a89870")},
                           glow_eyes=F("60ff80"), fur=True),
        "basilisk": quad(F("5a8a3a"), F("3a5a24"), F("a0c070"), blen=12, bh=5, leg=4, head=6, snout=5, tail="thin", ears="round",
                         spikes=True, eye=F("ffe040")),
        "sphinx": quad(F("d8b070"), F("a07a40"), F("f0d8a0"), blen=12, bh=6, leg=8, head=6, snout=3, tail="thin", ears="round",
                       mane=[F("2a3a8a"), F("e0c040"), F("2a3a8a"), F("e0c040")], eye=F("40c0ff")),
    }


def jungle_bestiary():
    ## Jungle biome (levels 25-50).
    F = hexc
    tribe = {"skin": F("8a5a3a"), "hair": F("1a1a1a"), "shirt": F("6a8a3a"), "pants": F("5a4a2a"), "boots": F("8a5a3a")}
    ape = {"skin": F("3a3a3a"), "hair": F("1e1e1e"), "shirt": F("2a2a2a"), "pants": F("2a2a2a"), "boots": F("1a1a1a")}
    return {
        "toucan": bird(F("1a1a1a"), F("0a0a0a"), "owl"),
        "tapir": quad(F("3a3a42"), F("24242a"), F("e0e0e0"), blen=10, bh=6, leg=6, head=5, snout=5, tail="stub", ears="round", eye=BLACK),
        "crocodile": quad(F("4a6a3a"), F("2e4424"), F("a0b070"), blen=14, bh=3, leg=3, head=4, snout=7, tail="thin", ears="round", spikes=True,
                          eye=F("e0d040")),
        "jaguar": quad(F("d8a040"), F("8a6020"), F("f0e0b0"), blen=10, bh=5, leg=7, head=5, snout=3, tail="thin", ears="round",
                       belly=F("f0e0b0"), eye=F("80e040")),
        "dart_frog": frog(F("2a7ae0"), F("80c0ff"), F("101018")),
        "jungle_widow": spider(F("1a1a24"), F("ff3060")),
        "man_eater": humanoid2({"skin": F("4a8a3a"), "hair": F("2a5a20"), "shirt": F("3a7a2a"), "pants": F("2a5a20"), "boots": F("1a3a14")},
                               cap=F("d03060"), glow_eyes=F("ffe040")),
        "headhunter": humanoid2(tribe, mask=True, plume=F("e04020"), weapon="spear"),
        "blowgunner": humanoid2(dict(tribe, shirt=F("8a6a3a")), mask=True, plume=F("40a0e0"), weapon="staff"),
        "shadow_panther": quad(F("1e1e28"), F("0a0a10"), F("3a3a4a"), blen=10, bh=5, leg=7, head=5, snout=3, tail="thin", ears="round", eye=F("c040ff")),
        "gorilla": humanoid2(ape, fur=True),
        "silverback": humanoid2(dict(ape, shirt=F("8a8a90")), fur=True, glow_eyes=F("ff5030")),
        "temple_golem": humanoid2({"skin": F("6a7a6a"), "hair": F("4a6a3a"), "shirt": F("6a7a6a"), "pants": F("5a6a5a"), "boots": F("4a5a4a")},
                                  glow_eyes=F("40ff90"), crown=F("40c070"), pauldrons=F("4a8a4a")),
    }


# ================================================================= sci-fi creatures
def drone(body, eye, kind="scuttle"):
    ## Hovering machines: a disc body with thrusters (scuttle / medic / bomb) or a little tracked bot (maint).
    def draw(img, d, f):
        bob = {0: 0, 1: -1, 2: 1}[f]
        if kind == "maint":
            shadow(img, 16, 29, 9, 2)
            rect(img, 8, 24, 24, 28, hexc("2a2a2e"))                      # treads
            for x in range(9, 24, 3):
                put(img, x + (f % 2), 26, hexc("5a5a60"))
            rect(img, 10, 14, 22, 24, body)
            rect(img, 10, 14, 22, 15, mul(body, 1.25))
            rect(img, 13, 17, 19, 20, hexc("1a2024"))
            if d != "up":
                put(img, 14, 18, eye); put(img, 18, 18, eye)
            rect(img, 21, 10, 22, 14, hexc("8a8e96"))                     # antenna
            put(img, 21, 9, hexc("ff4030") if f == 1 else hexc("802018"))
            return
        shadow(img, 16, 29, 7, 1.6)
        for y in range(10, 22):
            for x in range(6, 27):
                dd = ((x - 16) / 10.5) ** 2 + ((y - 15 - bob) / 5.5) ** 2
                if dd < 1:
                    put(img, x, y, mul(body, 1.2 if y < 14 + bob else 0.9))
        for sx in (-1, 1):                                              # thrusters
            rect(img, 16 + sx * 9 - 1, 19 + bob, 16 + sx * 9 + 1, 21 + bob, hexc("4a4e56"))
            put(img, 16 + sx * 9, 22 + bob + (f % 2), hexc("70c8ff"))
        if kind == "medic":
            rect(img, 15, 11 + bob, 17, 17 + bob, hexc("f0f0f0")); rect(img, 13, 13 + bob, 19, 15 + bob, hexc("f0f0f0"))
            rect(img, 15, 12 + bob, 17, 16 + bob, hexc("40d060")); rect(img, 14, 14 + bob, 18, 14 + bob, hexc("40d060"))
        elif kind == "bomb":
            blob(img, 16, 13 + bob, 4, 3.5, hexc("2a2a2e"), light=0.4)
            put(img, 16, 9 + bob, hexc("ff3020") if f != 1 else hexc("ffd040"))
            rect(img, 16, 9 + bob, 16, 10 + bob, hexc("8a8a8a"))
        if d != "up" and kind != "medic":
            rect(img, 14, 15 + bob, 18, 16 + bob, hexc("10141a"))
            put(img, 15 if d == "down" else 17, 15 + bob, eye); put(img, 17 if d == "down" else 18, 15 + bob, eye)
    return build_sheet(draw)


def turret(body):
    def draw(img, d, f):
        shadow(img, 16, 29, 10, 2.5)
        rect(img, 9, 22, 23, 29, mul(body, 0.8))                         # base
        rect(img, 9, 22, 23, 22, mul(body, 1.1))
        blob(img, 16, 17, 7, 6, body, light=0.5)                        # head
        recoil = 1 if f == 1 else 0
        if d == "down":
            rect(img, 14, 19, 15, 26 - recoil, hexc("2a2a2e")); rect(img, 17, 19, 18, 26 - recoil, hexc("2a2a2e"))
        elif d == "up":
            rect(img, 15, 8 + recoil, 17, 14, hexc("2a2a2e"))
        else:
            rect(img, 20, 15, 28 - recoil, 16, hexc("2a2a2e")); rect(img, 20, 18, 28 - recoil, 19, hexc("2a2a2e"))
        if d != "up":
            put(img, 16 if d == "down" else 19, 16, hexc("ff3020"))
    return build_sheet(draw)


def bug(C, wing=None, sac=None, crown=None):
    ## Hive bugs: segmented body, six legs, optional wings / acid sac / crown (queen). Flat, rotated per direction.
    def draw(img, f):
        shadow(img, 16, 17, 12, 4)
        for k in range(3):
            s = (2 if (k + f) % 2 else -2) if f else 0
            for sy in (-1, 1):
                x0 = 12 + k * 4
                for t in range(7):
                    put(img, x0 + (s * t) // 6, 16 + sy * (3 + t), mul(C, 0.7))
        blob(img, 9, 16, 6, 5, C, light=0.45)                          # abdomen
        for x in (6, 9, 12):
            rect(img, x, 12, x, 20, mul(C, 0.75))
        if sac:
            blob(img, 6, 16, 3.5, 3.5, sac, light=0.6)
        blob(img, 17, 16, 3.5, 3.5, mul(C, 1.1), light=0.45)           # thorax
        blob(img, 23, 16, 3, 3, mul(C, 1.2), light=0.45)               # head
        put(img, 25, 14, hexc("f0f070")); put(img, 25, 18, hexc("f0f070"))
        for sy in (-1, 1):                                             # mandibles
            put(img, 27, 16 + sy, mul(C, 0.6)); put(img, 28, 16 + sy * 2, mul(C, 0.6))
        if wing:
            flap = {0: 0, 1: 2, 2: -1}[f]
            for sy in (-1, 1):
                blob(img, 14, 16 + sy * (6 + flap), 5, 2.5, wing, light=0.2)
        if crown:
            for y in (13, 15, 17, 19):
                put(img, 21, y, crown)
    return build_rotated(draw)


def puffer(C, spot):
    def draw(img, d, f):
        shadow(img, 16, 29, 9, 2.5)
        swell = {0: 0, 1: 1, 2: -1}[f]
        blob(img, 16, 18, 9 + swell, 8 + swell, C, light=0.5)
        for (x, y) in ((11, 14), (20, 13), (16, 21), (22, 19), (10, 20)):
            blob(img, x, y, 1.6, 1.6, spot, light=0.6)
        for x in (10, 14, 18, 22):                                    # stubby feet
            rect(img, x, 26, x + 1, 28, mul(C, 0.7))
        if d != "up":
            put(img, 14, 17, BLACK); put(img, 18, 17, BLACK)
        for _ in range(3):
            put(img, rnd.randint(8, 24), rnd.randint(4, 9), (spot[0], spot[1], spot[2], 160))
    return build_sheet(draw)


def lurker(C, eye):
    ## A low blob with a big eye and tentacles that sway.
    def draw(img, d, f):
        shadow(img, 16, 28, 12, 3)
        sway = {0: 0, 1: 2, 2: -2}[f]
        for k, ang in enumerate((-2.4, -1.9, -1.2, -0.6, 0.0, 0.6)):
            for t in range(10):
                a = ang + math.sin(t * 0.5 + k) * 0.25 + sway * 0.05
                x = int(16 + math.cos(a) * (6 + t))
                y = int(22 + math.sin(a) * (4 + t * 0.6))
                if 0 <= x < 32 and 0 <= y < 32:
                    put(img, x, y, mul(C, 0.85 + 0.2 * (t % 2)))
        blob(img, 16, 20, 8, 6, C, light=0.45)
        if d != "up":
            blob(img, 16, 18, 3, 3, hexc("f0f0e0"), light=0.2)
            put(img, 16, 18, eye); put(img, 17, 18, eye)
    return build_sheet(draw)


def jelly(C):
    def draw(img, d, f):
        bob = {0: 0, 1: -1, 2: 1}[f]
        shadow(img, 16, 30, 6, 1.5)
        for y in range(4, 16):
            for x in range(6, 27):
                dd = ((x - 16) / 10) ** 2 + ((y - 12 - bob) / 7) ** 2
                if dd < 1 and y <= 13 + bob:
                    put(img, x, y, (C[0], C[1], C[2], 200 if dd > 0.7 else 150))
        for k, x0 in enumerate(range(9, 25, 3)):                        # trailing tendrils
            for t in range(10):
                x = x0 + int(math.sin(t * 0.6 + k + f) * 1.5)
                put(img, x, 14 + bob + t, (C[0], C[1], C[2], 200 - t * 15))
        blob(img, 16, 9 + bob, 3, 2.5, hexc("ffffff"), light=0.1)
    return build_sheet(draw)


def moth(C, glow):
    def draw(img, d, f):
        shadow(img, 16, 29, 5, 1.5)
        flap = {0: 0, 1: -3, 2: 2}[f]
        for sx in (-1, 1):
            blob(img, 16 + sx * 6, 13 + flap * 0.4, 5, 4 + flap * 0.3, C, light=0.3)
            blob(img, 16 + sx * 6, 13 + flap * 0.4, 2, 1.6, glow, light=0.4)
        rect(img, 15, 10, 17, 20, mul(C, 0.6))
        put(img, 14, 8, mul(C, 0.6)); put(img, 18, 8, mul(C, 0.6))
    return build_sheet(draw)


def scifi_bestiary():
    ## Sci-fi world: Ruined Colony (levels 1-16) and Xeno Wilds (levels 14-30).
    F = hexc
    scav = {"skin": F("c89878"), "hair": F("3a2a20"), "shirt": F("6a5a40"), "pants": F("4a4a3a"), "boots": F("2a2a24")}
    synth = {"skin": F("c8ccd4"), "hair": F("8a8e96"), "shirt": F("5a6270"), "pants": F("4a505c"), "boots": F("2a2e36")}
    marine = {"skin": F("d8a888"), "hair": F("3a2a1e"), "shirt": F("4a5a4a"), "pants": F("3a4438"), "boots": F("1e221e")}
    grey = {"skin": F("9aa8a0"), "hair": F("9aa8a0"), "shirt": F("3a4a5a"), "pants": F("2e3a48"), "boots": F("1e2630")}
    return {
        "colony_marine": humanoid2(marine, helmet=F("5a6a4a"), visor=F("1a1a1a"), weapon="staff", orb=F("ffb030")),
        "marine_heavy": humanoid2(dict(marine, shirt=F("5a5a4a")), helmet=F("4a4a3a"), visor=F("1a1a1a"), pauldrons=F("6a6a5a"), weapon="club"),
        "marine_medic": humanoid2(dict(marine, shirt=F("e0e0e0")), helmet=F("e0e0e0"), visor=F("1a1a1a"), emblem=F("e03030"), tabard=F("e0e0e0")),
        "base_commander": humanoid2(dict(marine, shirt=F("3a4a3a")), hat=F("2a3a2a"), pauldrons=F("c8a040"), tabard=F("3a4a3a"), emblem=F("e0c040"), weapon="sword"),
        "alien_soldier": humanoid2(grey, big_eyes=F("0a1010"), pauldrons=F("50a080"), weapon="staff", orb=F("60ff90")),
        "alien_brute": humanoid2(dict(grey, skin=F("6a7a5a"), shirt=F("4a5a3a")), big_eyes=F("ff3020"), fur=True, pauldrons=F("50a080")),
        "ufo_overseer": humanoid2(dict(grey, shirt=F("5a3a7a"), pants=F("4a2a6a")), big_eyes=F("1a0a2a"), crown=F("a070ff"), pauldrons=F("a070ff"),
                                  weapon="staff", orb=F("c090ff")),
        "scrap_rat": quad(F("7a6a5a"), F("5a4a3e"), F("b09080"), blen=7, bh=4, leg=3, head=4, snout=4, tail="thin", ears="round",
                          muzzle=F("c09080"), eye=F("80ff40")),
        "maint_bot": drone(F("d0a040"), F("40d0ff"), "maint"),
        "scuttle_drone": drone(F("8a8e96"), F("ff3020"), "scuttle"),
        "medic_drone": drone(F("e0e4ea"), F("40d060"), "medic"),
        "bomb_bot": drone(F("c06030"), F("ffd040"), "bomb"),
        "junk_crawler": spider(F("6a6e76"), F("e08030")),
        "rad_hound": quad(F("8a7a5a"), F("5a4a34"), F("b0a080"), blen=9, bh=5, leg=6, head=5, snout=4, tail="thin", ears="pointy",
                          eye=F("a0ff40"), spikes=True),
        "scavenger": humanoid2(scav, mask=True, hood=F("5a4a34"), weapon="club"),
        "scav_gunner": humanoid2(dict(scav, shirt=F("4a5a4a")), helmet=F("6a6a5a"), visor=F("30c0ff"), weapon="staff", orb=F("ffb030")),
        "sentry_turret": turret(F("7a7e86")),
        "security_android": humanoid2(synth, helmet=F("e0e4ea"), visor=F("1a2a3a"), eyes=F("40c0ff"), pauldrons=F("3a6aa0"),
                                      shield=F("3a6aa0"), weapon="club"),
        "glitched_synth": humanoid2(dict(synth, shirt=F("3a3a44")), glow_eyes=F("40f0ff"), weapon="staff", orb=F("40f0ff")),
        "irradiated_husk": humanoid2({"skin": F("8aa070"), "hair": F("4a5a3a"), "shirt": F("6a6a3a"), "pants": F("3a3a2a"), "boots": F("2a2a1e")},
                                     glow_eyes=F("b0ff40"), fur=True),
        "warden_mech": humanoid2({"skin": F("5a5e66"), "hair": F("5a5e66"), "shirt": F("6a707a"), "pants": F("4a4e56"), "boots": F("3a3e46")},
                                 helmet=F("7a8088"), visor=F("1a1a1e"), eyes=F("ff3020"), pauldrons=F("c08030"), tabard=F("c08030"),
                                 emblem=F("1a1a1e"), weapon="club"),
        "lumen_moth": moth(F("3a5a6a"), F("80fff0")),
        "grazer": quad(F("7a5aa0"), F("4a3470"), F("c0a0e0"), blen=12, bh=6, leg=7, head=5, snout=4, tail="stub", ears="round",
                       eye=F("f0e040"), spikes=True),
        "spore_puffer": puffer(F("8a5ab0"), F("e0a0ff")),
        "hive_drone": bug(F("5a7a3a"), wing=(200, 240, 200, 150)),
        "acid_spitter": bug(F("6a8a2a"), sac=F("c0ff40")),
        "crystal_crawler": spider(F("6a4aa0"), F("e0c0ff")),
        "tendril_lurker": lurker(F("5a3a6a"), F("ff3060")),
        "xeno_stalker": quad(F("3a2a4a"), F("1e1428"), F("8a60c0"), blen=11, bh=4, leg=7, head=5, snout=4, tail="thin", ears="pointy",
                             eye=F("40ffd0"), spikes=True),
        "hive_warrior": bug(F("7a5a2a"), crown=F("c09040")),
        "psi_floater": jelly(F("b080ff")),
        "spore_behemoth": quad(F("5a3a7a"), F("3a2050"), F("a080c0"), blen=14, bh=8, leg=8, head=6, snout=4, tail="stub", ears="round",
                               eye=F("ff9040"), spikes=True),
        "void_skitter": spider(F("14101e"), F("a040ff")),
        "hive_queen": bug(F("8a6a2a"), wing=(240, 220, 160, 150), sac=F("e0ff60"), crown=F("ffd040")),
    }


def dungeon_bestiary():
    F = hexc
    kob = {"skin": F("b0503a"), "hair": F("7a3022"), "shirt": F("6a4a2a"), "pants": F("4a3a22"), "boots": F("3a2a1a")}
    sheets = {
        "kobold": humanoid2(kob, snout=F("c0604a"), tail=F("a04a34"), weapon="spear"),
        "kobold_trapper": humanoid2(dict(kob, shirt=F("3a5a2a")), snout=F("c0604a"), tail=F("a04a34"), hood=F("3a5a2a"), weapon="dagger"),
        "kobold_sapper": humanoid2(dict(kob, shirt=F("5a4a3a")), snout=F("c0604a"), tail=F("a04a34"), weapon="staff", orb=F("ff7020")),
        "kobold_chieftain": humanoid2(dict(kob, shirt=F("8a2a1a")), snout=F("c0604a"), tail=F("a04a34"), crown=F("e8e2d0"),
                                      pauldrons=F("e8e2d0"), weapon="spear"),
        "giant_rat": quad(F("6a5a50"), F("4a3e36"), F("a08a7a"), blen=8, bh=4, leg=3, head=4, snout=4, tail="thin", ears="round",
                          muzzle=F("c09080"), eye=F("ff3030")),
        "cave_bat": bat(),
        "skeleton_warrior": humanoid2({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("d8d2c0"), "pants": F("c8c2b0"), "boots": F("b8b2a0")},
                                      skel=True, helmet=F("8a6a4a"), visor=F("1d1d1d"), shield=F("6a5a4a"), weapon="sword"),
        "ghoul": humanoid2({"skin": F("8a9a80"), "hair": F("4a5a44"), "shirt": F("5a5a4a"), "pants": F("3a3a34"), "boots": F("2a2a24")},
                           glow_eyes=F("f0e040"), fur=True),
        "cultist": humanoid2({"skin": F("d8b090"), "hair": F("2a1a2a"), "shirt": F("4a1a5a"), "pants": F("3a1248"), "boots": F("1a0a20")},
                             hood=F("4a1a5a"), mask=True, weapon="staff", orb=F("b060ff")),
        "wisp": wisp(),
        "mimic": mimic(),
        "animated_armor": humanoid2({"skin": F("1a1a20"), "hair": F("1a1a20"), "shirt": F("8a8c96"), "pants": F("6a6c76"), "boots": F("4a4c56")},
                                    helmet=F("9a9ca6"), visor=F("0a0a10"), eyes=F("70b0ff"), pauldrons=F("aaacb6"), shield=F("7a7c86"), weapon="sword"),
        "gel_cube": gel_cube(),
        "myconid": humanoid2({"skin": F("e8dcc0"), "hair": F("e8dcc0"), "shirt": F("d8ccb0"), "pants": F("c8bca0"), "boots": F("a89c80")}, cap=F("c04a3a")),
        "myconid_elder": humanoid2({"skin": F("e0d4b4"), "hair": F("e0d4b4"), "shirt": F("6a8a4a"), "pants": F("5a7a3a"), "boots": F("4a6a2a")},
                                   cap=F("8a4ac0"), weapon="staff", orb=F("a0ff60")),
        "gargoyle": humanoid2({"skin": F("7a7884"), "hair": F("5a5866"), "shirt": F("7a7884"), "pants": F("6a6874"), "boots": F("5a5866")},
                              wings=F("5a5866"), horns=F("4a4852"), glow_eyes=F("ff6030")),
        "grave_warden": humanoid2({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("2a3a2a"), "pants": F("2a2a24"), "boots": F("1a1a14")},
                                  skel=True, helmet=F("5a6a5a"), visor=F("0a0a0a"), spikes=True, tabard=F("2a4a2a"), shield=F("4a5a4a"),
                                  eyes=F("80ff80"), weapon="sword"),
        "ogre_warlord": humanoid2({"skin": F("9a8a5a"), "hair": F("3a2a1a"), "shirt": F("6a4a2a"), "pants": F("4a3a22"), "boots": F("2a1e14")},
                                  tusks=True, pauldrons=F("8a8a92"), helmet=F("7a7a82"), visor=F("2a2a2a"), weapon="club"),
        "bone_lord": humanoid2({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("3a1a4a"), "pants": F("2a1238"), "boots": F("1a0a20")},
                               skel=True, crown=F("e0c040"), eyes=F("a060ff"), weapon="staff", orb=F("70ff90")),
        "broodmother": spider(F("3a2440"), F("a0e040")),
        "hollow_king": humanoid2({"skin": F("1a1a24"), "hair": F("1a1a24"), "shirt": F("2a2f3a"), "pants": F("20242e"), "boots": F("14161e")},
                                 helmet=F("3a3f4c"), visor=F("0a0a12"), crown=F("e8c040"), eyes=F("60a0ff"), pauldrons=F("4a5060"),
                                 tabard=F("3a4a8a"), emblem=F("e8c040"), weapon="sword"),
    }
    sheets["mimic_closed"] = disguise_sheet(o_dchest("normal"), (16, 34, 48, 62), 26)
    sheets["gargoyle_statue"] = tint(sheets["gargoyle"], F("8a8a92"))
    return sheets


def i_ring(gem, band=None):
    img = new(16)
    band = band or hexc("e0b040")
    for a in range(24):
        t = a / 24 * math.tau
        put(img, int(8 + math.cos(t) * 4.5), int(10 + math.sin(t) * 3.5), band)
        put(img, int(8 + math.cos(t) * 3.5), int(10 + math.sin(t) * 2.5), mul(band, 0.75))
    blob(img, 8, 5, 2.4, 2.2, gem, light=0.5)
    put(img, 7, 4, hexc("ffffff"))
    return img


def i_amulet(gem, chain=None):
    img = new(16)
    chain = chain or hexc("c8c8d0")
    for t in range(9):
        put(img, 3 + t // 2, 1 + t, chain); put(img, 12 - t // 2, 1 + t, chain)
    blob(img, 8, 11, 3, 3.2, gem, light=0.5)
    put(img, 7, 10, hexc("ffffff"))
    return img


def i_rope():
    img = new(16)
    for k in range(3):
        for a in range(20):
            t = a / 20 * math.tau
            put(img, int(8 + math.cos(t) * (5 - k)), int(9 + math.sin(t) * (4 - k)), hexc("c8a060") if a % 2 else hexc("a08048"))
    return img


def i_key():
    img = new(16)
    blob(img, 5, 5, 3, 3, hexc("a08050"), light=0.4)
    put(img, 5, 5, (0, 0, 0, 0))
    rect(img, 7, 6, 14, 7, hexc("a08050"))
    rect(img, 12, 8, 12, 10, hexc("a08050")); rect(img, 14, 8, 14, 9, hexc("a08050"))
    return img


def i_page(ribbon=None):
    img = new(16)
    rect(img, 3, 2, 12, 14, hexc("e8dcb8"))
    for y in range(4, 13, 2):
        rect(img, 5, y, 10, y, hexc("8a7a5a"))
    if ribbon:
        rect(img, 2, 7, 13, 8, ribbon)
    return img


def dungeon_icons(obj_imgs):
    F = hexc
    def sword(col): return x2(tint(i_sword("iron"), col))
    icons = {
        "rope": x2(i_rope()), "dungeon_key": x2(i_key()), "old_page": x2(i_page()), "escape_scroll": x2(i_page(F("8a4ad0"))),
        "bat_wing": x2(tint(i_wing(), F("4a3a50"))), "rat_tail": x2(i_tail(F("a08a7a"), F("c09080"))),
        "kobold_scale": x2(i_scale(F("b0503a"))), "ectoplasm": x2(i_drop(F("90e0ff"))), "spore_cap": fit32(obj_imgs["mushroom"]),
        "chitin": x2(i_scale(F("4a3a5a"))), "greater_heal_potion": x2(tint(i_potion(), F("ff4060"))), "holy_water": x2(i_vial(F("b0e8ff"))),
        "knights_longsword": sword(F("e0e4f0")), "kobold_pike": x2(tint(i_spear(), F("b07050"))), "war_hammer": x2(i_club(F("8a8c96"), False, 1.2)),
        "bearded_axe": x2(tint(i_axe("iron"), F("c8ccd8"))), "rat_shiv": x2(tint(i_sword("wooden"), F("8a9a70"))),
        "shadow_fang": x2(tint(i_sword("wooden"), F("4a3a6a"))), "executioners_axe": x2(tint(i_axe("iron"), F("8a2a2a"))),
        "crypt_blade": sword(F("a8d8c0")), "chieftain_pike": x2(tint(i_spear(), F("e8e2d0"))), "ogre_knuckle": x2(i_club(F("6a5a3a"), True, 1.8)),
        "gravewarden_blade": sword(F("80e080")), "bone_scepter": x2(i_club(F("ece4d2"), True, 1.3)), "broodfang_spear": x2(tint(i_spear(), F("a0e040"))),
        "sporecap_maul": x2(i_club(F("c04a3a"), True, 1.4)), "hollow_kings_edge": sword(F("70a8ff")),
        "barrow_sabre": sword(F("b8c0a8")), "kobold_cleaver": x2(tint(i_axe("iron"), F("b07050"))),
        "grave_stiletto": x2(tint(i_sword("wooden"), F("a0c8b0"))), "bone_flail": x2(i_club(F("ece4d2"), True, 1.2)),
        "crypt_glaive": x2(tint(i_spear(), F("90c0a8"))), "soul_reaper": x2(tint(i_spear(), F("6a3a9a"))),
        "gargoyle_maul": x2(i_club(F("6a6874"), True, 1.6)),
        "tower_shield": x2(i_shield(F("8a8c96"), F("5a5c66"))), "gargoyle_aegis": x2(i_shield(F("7a7884"), F("4a4852"), True)),
        "warden_bulwark": x2(i_shield(F("3a5a3a"), F("c8c8a0"))),
        "chainmail": x2(tint(i_armor("iron"), F("a8aab4"))), "kobold_scale_armor": x2(tint(i_armor("copper"), F("b0503a"))),
        "cultist_robes": x2(tint(i_armor("leather"), F("5a2a7a"))), "bone_plate": x2(tint(i_armor("iron"), F("ece4d2"))),
        "warlord_plate": x2(tint(i_armor("iron"), F("8a6a3a"))), "spore_mantle": x2(tint(i_armor("leather"), F("6a8a4a"))),
        "hollow_plate": x2(tint(i_armor("iron"), F("3a4a8a"))),
        "ratskin_boots": x2(i_boots(F("6a5a50"))), "ironshod_boots": x2(i_boots(F("8a8c96"))), "shadowstep_boots": x2(i_boots(F("3a2a4a"))),
        "mossy_boots": x2(i_boots(F("4a6a32"))),
        "ring_vigor": x2(i_ring(F("e03040"))), "ring_might": x2(i_ring(F("ff8020"))), "ring_warding": x2(i_ring(F("6080c0"), F("c8c8d0"))),
        "ring_swiftness": x2(i_ring(F("60e0a0"))), "ring_endurance": x2(i_ring(F("4060ff"))), "ring_haste": x2(i_ring(F("f0e040"), F("c8c8d0"))),
        "ring_leech": x2(i_ring(F("8a1020"), F("4a4a52"))), "ring_focus": x2(i_ring(F("60e0ff"), F("c8c8d0"))), "ring_thorns": x2(i_ring(F("3a8a3a"), F("6a5a3a"))),
        "ring_of_the_pack": x2(i_ring(F("b0503a"), F("ece4d2"))),
        "wisp_lantern": x2(i_amulet(F("b0e8ff"))), "bone_charm": x2(i_amulet(F("ece4d2"), F("8a7a5a"))), "amulet_of_bones": x2(i_amulet(F("a060ff"), F("ece4d2"))),
        "heart_of_the_brood": x2(i_amulet(F("a0e040"), F("3a2440"))), "crown_of_the_hollow": x2(i_amulet(F("60a0ff"), F("e8c040"))),
    }
    return icons


# ================================================================= defenses
def o_arrow_tower():
    img = new(64)
    shadow(img, 32, 61, 15, 3)
    for x0 in (18, 43):                       # legs
        rect(img, x0, 26, x0 + 2, 61, hexc("6b4423"))
    for t in range(30):                       # cross braces
        put(img, 20 + int(t * 23 / 29), 32 + t, hexc("5a3a1e")); put(img, 43 - int(t * 23 / 29), 32 + t, hexc("5a3a1e"))
    rect(img, 14, 14, 49, 27, hexc("8a5a30"))     # platform
    for x in range(14, 50, 5):
        rect(img, x, 9, x + 2, 14, hexc("9a6a3a"))   # crenels
    rect(img, 14, 27, 49, 28, hexc("4a2f18"))
    rect(img, 30, 17, 33, 22, hexc("1a1a1a"))      # arrow slit
    return img


def o_ballista():
    img = new(64)
    shadow(img, 32, 61, 18, 3)
    rect(img, 22, 48, 42, 58, hexc("6b4423"))       # base
    for x0 in (20, 40):
        blob(img, x0 + 2, 58, 4, 4, hexc("4a2f18"), light=0.3)   # wheels
    rect(img, 30, 26, 33, 50, hexc("8a5a30"))       # stock
    for t in range(20):                             # bow arms
        put(img, 31 - t, 32 + t // 3, hexc("a07040")); put(img, 32 + t, 32 + t // 3, hexc("a07040"))
        put(img, 31 - t, 33 + t // 3, hexc("7a5030")); put(img, 32 + t, 33 + t // 3, hexc("7a5030"))
    for t in range(20):
        put(img, 12 + t, 38 + int(t * 0.3), hexc("e0d8c0")); put(img, 51 - t, 38 + int(t * 0.3), hexc("e0d8c0"))
    rect(img, 31, 14, 32, 30, hexc("c8c8d0"))       # the bolt
    rect(img, 30, 12, 33, 14, hexc("e8e8f0"))
    return img


def o_stone_thrower():
    img = new(64)
    shadow(img, 32, 61, 18, 3)
    rect(img, 14, 50, 50, 56, hexc("6b4423"))
    for x0 in (16, 44):
        blob(img, x0, 57, 4, 4, hexc("4a2f18"), light=0.3)
    rect(img, 22, 34, 25, 50, hexc("7a5030")); rect(img, 39, 34, 42, 50, hexc("7a5030"))
    rect(img, 22, 33, 42, 35, hexc("8a5a30"))
    for t in range(26):                             # throwing arm
        put(img, 30 + t // 3, 46 - t, hexc("a07040")); put(img, 31 + t // 3, 46 - t, hexc("a07040"))
    blob(img, 39, 18, 5, 4, hexc("6a4a2a"), light=0.3)     # sling cup
    blob(img, 39, 16, 3.5, 3.5, hexc("8d8a85"), light=0.5)  # the rock
    return img


def o_flame_brazier():
    img = new(64)
    shadow(img, 32, 61, 12, 3)
    rect(img, 24, 46, 40, 61, hexc("6a6a72"))
    rect(img, 24, 46, 40, 47, hexc("8a8a92"))
    blob(img, 32, 44, 13, 5, hexc("4a4a52"), light=0.5)
    for _ in range(90):
        x = rnd.gauss(32, 5); y = 42 - abs(rnd.gauss(0, 10))
        put(img, int(x), int(y), rnd.choice([hexc("ffd040"), hexc("ff8a20"), hexc("ff5a10"), hexc("fff0a0")]))
    return img


def o_tar_pit():
    img = new(64)
    blob(img, 32, 50, 14, 9, hexc("1e1a18"), light=0.25, jitter=0.05)
    for _ in range(6):
        cx, cy = rnd.randint(22, 42), rnd.randint(45, 56)
        blob(img, cx, cy, 2, 1.4, hexc("3a3430"), light=0.6)
        put(img, cx - 1, cy - 1, hexc("6a6460"))
    return img


def o_watch_bell():
    img = new(64)
    shadow(img, 32, 61, 13, 3)
    for x0 in (19, 43):
        rect(img, x0, 16, x0 + 2, 61, hexc("6b4423"))
    rect(img, 16, 14, 48, 17, hexc("8a5a30"))
    for y in range(22, 42):                         # bell
        w = 4 + (y - 22) // 3
        rect(img, 32 - w, y, 32 + w, y, mul(hexc("d8a840"), 1.15 if y < 28 else 1.0))
    rect(img, 24, 41, 40, 42, hexc("a07820"))
    rect(img, 31, 17, 32, 22, hexc("3a3a3a"))
    blob(img, 32, 44, 2, 2, hexc("8a6a20"), light=0.3)
    return img


def o_palisade():
    img = new(64)
    shadow(img, 32, 62, 17, 3)
    for k, x0 in enumerate(range(16, 48, 6)):
        top = 18 + (k % 2) * 3
        rect(img, x0, top + 4, x0 + 4, 62, mul(hexc("8a5a30"), 0.92 + 0.08 * (k % 2)))
        rect(img, x0, top + 4, x0, 62, hexc("a87444"))
        for t in range(4):                          # sharpened tip
            rect(img, x0 + t // 2, top + 4 - t, x0 + 4 - t // 2, top + 4 - t, hexc("c8a070"))
    rect(img, 16, 40, 47, 42, hexc("5a3a1e"))       # binding rope
    return img


OBJECTS.extend([
    ("arrow_tower", o_arrow_tower), ("ballista", o_ballista), ("stone_thrower", o_stone_thrower),
    ("flame_brazier", o_flame_brazier), ("tar_pit", o_tar_pit), ("watch_bell", o_watch_bell), ("palisade", o_palisade),
])


# ================================================================= archer
def o_trick_chest():
    return o_chest(False)


OBJECTS.extend([("trick_chest", o_trick_chest)])


def add_wings(sheet, col, big=False):
    """Draw wings above the body on every frame of a creature sheet."""
    out = sheet.copy()
    for row in range(4):
        for f in range(3):
            img = out.crop((f * 32, row * 32, f * 32 + 32, row * 32 + 32))
            flap = {0: 0, 1: -3, 2: 2}[f]
            span = 12 if big else 8
            for sx in (-1, 1):
                for t in range(span):
                    y0 = 8 + flap + t // 2
                    for yy in range(y0, y0 + max(1, 5 - t // 3)):
                        put(img, 16 + sx * (3 + t), yy, col)
            out.paste(img, (f * 32, row * 32))
    return out


def archer_sheets():
    F = hexc
    base = {"skin": F("f1c27d"), "hair": F("6a4a2a"), "shirt": F("4a6a3a"), "pants": F("5a4a32"), "boots": F("3a2a1a")}
    sheets = {
        "archer": humanoid2(base, hood=F("3a5a2a"), weapon="bow"),
        "archer_sylph": add_wings(humanoid2({"skin": F("f4d8b8"), "hair": F("f0e8a0"), "shirt": F("e8f4f0"), "pants": F("9ad8b0"), "boots": F("6ab890")},
                                            eyes=F("60e0b0"), weapon="bow"), (200, 240, 255, 150)),
        "archer_outrider": humanoid2({"skin": F("e0b080"), "hair": F("3a2a1a"), "shirt": F("8a5a30"), "pants": F("5a3a22"), "boots": F("2a1a10")},
                                     hat=F("6a4422"), pauldrons=F("a07848"), weapon="bow"),
        "archer_trickster": humanoid2({"skin": F("d8b090"), "hair": F("2a1a2a"), "shirt": F("4a2a5a"), "pants": F("2a3a2a"), "boots": F("1a1a14")},
                                      hood=F("3a1a4a"), mask=True, eyes=F("90ff60"), weapon="dagger"),
        "horse": quad(F("8a5a30"), F("5a3a1e"), F("c8a070"), blen=11, bh=5, leg=9, head=5, snout=4, tail="bushy", ears="pointy",
                      mane=[F("3a2412"), F("4a3018")], eye=BLACK),
        "nightmare_horse": quad(F("2a2830"), F("16141a"), F("6a6a74"), blen=11, bh=5, leg=9, head=5, snout=4, tail="bushy", ears="pointy",
                                mane=[F("50ff90"), F("30c070")], belly=F("8a8c96"), eye=F("60ff90")),
        "dragon": add_wings(quad(F("b0302a"), F("6a1a16"), F("f0a040"), blen=12, bh=6, leg=6, head=6, snout=5, tail="thin", ears="pointy",
                                 spikes=True, horn=True, belly=F("f0c060"), eye=F("ffe040")), F("8a2420"), big=True),
        "phantom_titan": humanoid2({"skin": (170, 130, 255, 210), "hair": (120, 90, 220, 210), "shirt": (140, 100, 240, 200),
                                    "pants": (110, 80, 210, 200), "boots": (90, 60, 180, 200)},
                                   glow_eyes=F("ffffff"), horns=(200, 170, 255, 220), pauldrons=(190, 160, 255, 220), weapon="club"),
    }
    return sheets


# ================================================================= mage
def mage_sheets():
    F = hexc
    return {
        "mage": humanoid2({"skin": F("f1c27d"), "hair": F("8a8a9a"), "shirt": F("3a4a9a"), "pants": F("2e3a7a"), "boots": F("2a2a3a")},
                          hat=F("34428a"), weapon="staff", orb=F("80a0ff")),
        "mage_necromancer": humanoid2({"skin": F("c8d0c0"), "hair": F("1a1a1a"), "shirt": F("2a2a30"), "pants": F("1e1e24"), "boots": F("141418")},
                                      hood=F("1a1a20"), glow_eyes=F("60ff80"), weapon="staff", orb=F("50ff70")),
        "mage_elemental": humanoid2({"skin": F("f1c27d"), "hair": F("c04020"), "shirt": F("a83a20"), "pants": F("6a2a1a"), "boots": F("3a1a10")},
                                    pauldrons=F("e08030"), eyes=F("ffb040"), weapon="staff", orb=F("ff8030")),
        "mage_chronomancer": humanoid2({"skin": F("f1c27d"), "hair": F("e8e0c0"), "shirt": F("2a5a6a"), "pants": F("1e4450"), "boots": F("1a2a30")},
                                       hat=F("c8a040"), starry=True, eyes=F("ffe080"), weapon="staff", orb=F("ffd860")),
    }


def alien_sheets():
    F = hexc
    return {
        "alien": humanoid2({"skin": F("8aa890"), "hair": F("8aa890"), "shirt": F("3a4a5a"), "pants": F("2e3a48"), "boots": F("1e2630")},
                           big_eyes=F("101418")),
        "alien_reptilian": humanoid2({"skin": F("5a8a3a"), "hair": F("3a6a24"), "shirt": F("4a7a30"), "pants": F("3a5a24"), "boots": F("2a3a18")},
                                     snout=F("6a9a44"), tail=F("4a7a30"), glow_eyes=F("ffd030"), fur=True),
        "alien_grey": humanoid2({"skin": F("b0b8c0"), "hair": F("b0b8c0"), "shirt": F("6a7a8a"), "pants": F("5a6a7a"), "boots": F("3a4450")},
                                big_eyes=F("080a10"), weapon="staff", orb=F("c0a0ff")),
        "alien_cephalid": humanoid2({"skin": F("b05a9a"), "hair": F("8a3a7a"), "shirt": F("5a2a5a"), "pants": F("4a2048"), "boots": F("2a1028")},
                                    tentacles=F("c06aa8"), glow_eyes=F("f0e040")),
    }


def android_sheets():
    F = hexc
    chrome = {"skin": F("c8ccd4"), "hair": F("8a8e96"), "shirt": F("5a6270"), "pants": F("4a505c"), "boots": F("2a2e36")}
    return {
        "android": humanoid2(chrome, helmet=F("d8dce4"), visor=F("1a2a3a"), eyes=F("40d0ff")),
        "android_juggernaut": humanoid2(dict(chrome, shirt=F("8a5a2a"), pants=F("5a4a3a")), helmet=F("7a7e86"), visor=F("1a1a1e"),
                                        eyes=F("ff9030"), pauldrons=F("c08030"), tabard=F("c08030"), emblem=F("1a1a1e")),
        "android_infiltrator": humanoid2(dict(chrome, skin=F("3a3a48"), shirt=F("2a2a38"), pants=F("1e1e2a"), boots=F("14141e")),
                                         hood=F("2a2a3a"), mask=True, glow_eyes=F("a080ff")),
        "android_exterminator": humanoid2({"skin": F("7a7e86"), "hair": F("5a5e66"), "shirt": F("3a3e46"), "pants": F("2a2e36"), "boots": F("1a1e26")},
                                          skel=True, glow_eyes=F("ff2020"), pauldrons=F("4a4e56")),
    }


def gunship():
    ## The engineer's aircraft: a small top-down gunship (flat, rotated per direction).
    def draw(img, f):
        shadow(img, 16, 24, 9, 2)
        B = hexc("8aa070")
        rect(img, 6, 15, 26, 17, B)                     # fuselage
        rect(img, 6, 15, 26, 15, mul(B, 1.25))
        rect(img, 13, 6, 17, 26, mul(B, 0.9))           # wings
        rect(img, 6, 12, 8, 20, mul(B, 0.85))           # tail
        put(img, 24, 16, hexc("a0e0ff")); put(img, 23, 16, hexc("a0e0ff"))
        blade = [(27, 12, 27, 20), (23, 16, 31, 16), (25, 13, 29, 19)][f]
        for t in range(9):
            put(img, int(blade[0] + (blade[2] - blade[0]) * t / 8), int(blade[1] + (blade[3] - blade[1]) * t / 8), hexc("d0d0d8"))
    return build_rotated(draw)


def human_sheets():
    F = hexc
    skin = F("e0b090")
    trooper = humanoid2({"skin": F("f0f0f4"), "hair": F("f0f0f4"), "shirt": F("e8e8ee"), "pants": F("d8d8e0"), "boots": F("2a2a30")},
                        helmet=F("f4f4f8"), visor=F("101014"), pauldrons=F("d8d8e0"))
    return {
        "human": humanoid2({"skin": skin, "hair": F("5a3a22"), "shirt": F("4a5a6a"), "pants": F("3a4450"), "boots": F("2a2a2e")}),
        "human_engineer": humanoid2({"skin": skin, "hair": F("8a4a22"), "shirt": F("d8a030"), "pants": F("4a4a52"), "boots": F("3a2a1e")},
                                    helmet=F("e0b030"), visor=F("70d0ff")),
        "human_trooper": trooper,
        "trooper": trooper,
        "gunship": gunship(),
        "human_soldier": humanoid2({"skin": skin, "hair": F("3a2a1a"), "shirt": F("5a6a3a"), "pants": F("4a5430"), "boots": F("2a2a1e")},
                                   helmet=F("5a6a3a"), visor=F("2a2a1e"), fur=True),
    }


def human_icons():
    F = hexc
    def gun(col, n=12, h=2, drum=False, tube=False):
        img = new(16)
        rect(img, 1, 6, n, 6 + h, col); rect(img, 1, 6, n, 6, mul(col, 1.25))
        rect(img, 3, 7 + h, 5, 12, F("3a3a42"))
        if drum:
            blob(img, 8, 10, 2.5, 2.5, F("4a4a52"), light=0.4)
        if tube:
            for k in range(3):
                rect(img, n - 3, 5 + k * 2, n + 2, 5 + k * 2, F("5a5a62"))
        return img
    def flamer(col):
        img = new(16)
        rect(img, 2, 6, 11, 9, col); rect(img, 2, 6, 11, 6, mul(col, 1.25))
        blob(img, 4, 11, 2.5, 3, F("c04020"), light=0.4)
        put(img, 12, 7, F("ffb030")); put(img, 13, 6, F("ff7020")); put(img, 13, 8, F("ffd040"))
        return img
    def drone_i(col):
        img = new(16)
        for y in range(5, 11):
            for x in range(2, 14):
                if ((x - 7.5) / 6) ** 2 + ((y - 8) / 3) ** 2 < 1:
                    put(img, x, y, mul(col, 1.15 if y < 8 else 0.9))
        rect(img, 1, 4, 4, 4, F("8a8e96")); rect(img, 11, 4, 14, 4, F("8a8e96"))
        put(img, 7, 8, F("ff4030")); put(img, 8, 8, F("ff4030"))
        return img
    def robot_i(col):
        img = new(16)
        rect(img, 5, 2, 10, 6, col); put(img, 6, 4, F("40d0ff")); put(img, 9, 4, F("40d0ff"))
        rect(img, 4, 7, 11, 11, mul(col, 0.9)); rect(img, 2, 7, 3, 10, mul(col, 0.8)); rect(img, 12, 7, 13, 10, mul(col, 0.8))
        rect(img, 5, 12, 6, 14, F("3a3a42")); rect(img, 9, 12, 10, 14, F("3a3a42"))
        return img
    def plane_i(col):
        img = new(16)
        rect(img, 7, 1, 8, 14, col)
        rect(img, 1, 6, 14, 8, mul(col, 0.9))
        rect(img, 5, 12, 10, 13, mul(col, 0.85))
        put(img, 7, 2, F("a0e0ff")); put(img, 8, 2, F("a0e0ff"))
        return img
    out = {
        "apprentice_carbine": x2(gun(F("e0e0e8"))),
        "apprentice_shotgun": x2(gun(F("8a6a4a"), 13, 2)),
        "apprentice_minigun": x2(gun(F("6a6e76"), 12, 3, tube=True)),
        "apprentice_flamethrower": x2(flamer(F("7a7e86"))),
        "apprentice_drone": x2(drone_i(F("8ab8d0"))),
        "apprentice_robot": x2(robot_i(F("d0b040"))),
        "apprentice_aircraft": x2(plane_i(F("8aa070"))),
        "apprentice_riot_shield": x2(i_shield(F("4a5a70"), F("a0b0c0"))),
    }
    T = lambda base, col: tint(out[base], F(col))
    for base, ids in (("apprentice_carbine", (("scrap_carbine", "a09080"), ("legion_carbine", "ffffff"), ("heavy_blaster", "e06050"))),
                      ("apprentice_shotgun", (("scrap_shotgun", "9a8a7a"), ("combat_shotgun", "5a5a62"), ("acid_scattergun", "a0e040"))),
                      ("apprentice_minigun", (("scrap_minigun", "9a8a7a"), ("assault_minigun", "8a96a8"), ("plasma_gatling", "ff70a0"), ("warden_gatling", "e06a30"))),
                      ("apprentice_flamethrower", (("scrap_flamer", "9a8a7a"), ("napalm_projector", "e08030"), ("spore_torch", "b070e0"), ("queens_breath", "ffd040"))),
                      ("apprentice_drone", (("scrap_drone", "9a9a9a"), ("assault_drone", "60c0ff"), ("hive_drone_rig", "a0e040"))),
                      ("apprentice_robot", (("scrap_walker", "9a8a7a"), ("combat_mech_bot", "f0c040"), ("chitin_golem", "b09040"))),
                      ("apprentice_aircraft", (("scrap_copter", "9a8a7a"), ("strike_gunship", "80a060"), ("xeno_bomber", "c090ff"))),
                      ("apprentice_riot_shield", (("scrap_riot_shield", "9a9a9a"), ("legion_shield", "f0f0f4"), ("chitin_bulwark", "b09040")))):
        for iid, col in ids:
            out[iid] = T(base, col)
    out["trooper_armor"] = x2(tint(i_armor("iron"), F("f0f0f4")))
    out["combat_fatigues"] = x2(tint(i_armor("leather"), F("5a6a3a")))
    out["engineer_rig"] = x2(tint(i_armor("leather"), F("d8a030")))
    out["combat_boots"] = x2(i_boots(F("3a3a2e")))
    out["dog_tags"] = x2(i_ring(F("c8ccd4"), F("8a8e96")))
    out["medal_of_valor"] = x2(i_ring(F("e0b030"), F("c03030")))
    out["frag_grenade"] = x2(i_chunk(F("4a5a3a"), (F("8a9a5a"), F("2a2a1e"))))
    out["field_medkit"] = tint(x2(i_potion()), F("ff6060"))
    out["combat_stim"] = tint(x2(i_potion()), F("ffe040"))
    return out


def android_icons():
    F = hexc
    def rifle(col, long=True):
        img = new(16)
        n = 14 if long else 10
        rect(img, 1, 7, n, 8, col); rect(img, 1, 7, n, 7, mul(col, 1.25))
        rect(img, 3, 9, 5, 12, F("3a3a42"))
        rect(img, 1, 6, 3, 9, F("4a4a52"))
        put(img, n, 7, F("70d0ff"))
        return img
    def smg(col):
        img = new(16)
        rect(img, 3, 6, 12, 9, col); rect(img, 3, 6, 12, 6, mul(col, 1.25))
        rect(img, 6, 10, 7, 14, F("3a3a42")); rect(img, 9, 10, 10, 12, F("3a3a42"))
        put(img, 12, 7, F("ffe070"))
        return img
    def launcher(col):
        img = new(16)
        rect(img, 1, 5, 14, 9, col); rect(img, 1, 5, 14, 5, mul(col, 1.25))
        rect(img, 14, 5, 15, 9, F("2a2a2e"))
        rect(img, 5, 10, 7, 13, F("3a3a42"))
        put(img, 3, 7, F("ff6040"))
        return img
    def fist(col):
        img = new(16)
        rect(img, 4, 4, 11, 11, col); rect(img, 4, 4, 11, 4, mul(col, 1.25))
        for x in (5, 7, 9):
            rect(img, x, 3, x + 1, 4, mul(col, 0.8))
        rect(img, 5, 12, 10, 14, F("3a3a42"))
        put(img, 10, 6, F("ffb040"))
        return img
    def emitter(col):
        img = new(16)
        for y in range(16):
            for x in range(16):
                dd = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
                if dd < 7 and dd > 5:
                    put(img, x, y, col)
                elif dd <= 2.5:
                    put(img, x, y, F("e0f8ff"))
        return img
    blade = x2(tint(i_sword("iron"), F("80e8ff")))
    out = {
        "apprentice_mono_blade": blade,
        "apprentice_power_fist": x2(fist(F("8a8e96"))),
        "apprentice_rail_rifle": x2(rifle(F("8a8e96"))),
        "apprentice_pulse_smg": x2(smg(F("8a8e96"))),
        "apprentice_rocket_launcher": x2(launcher(F("6a7a5a"))),
        "apprentice_shield_gen": x2(emitter(F("60c8ff"))),
    }
    T = lambda base, col: tint(out[base], F(col))
    for base, ids in (("apprentice_mono_blade", (("scrap_katana", "a09080"), ("servo_saber", "c0e8ff"), ("crystal_edge", "c090ff"))),
                      ("apprentice_power_fist", (("scrap_knuckles", "9a8a7a"), ("hydraulic_fist", "e0a040"), ("chitin_crusher", "a08a3a"), ("warden_fist", "e06a30"))),
                      ("apprentice_rail_rifle", (("scrap_rifle", "8a7a6a"), ("rail_carbine", "6a8ab0"), ("xeno_railgun", "c090ff"), ("queens_railgun", "ffd040"))),
                      ("apprentice_pulse_smg", (("scrap_smg", "8a7a6a"), ("pulse_smg", "e0d060"), ("acid_smg", "a0e040"))),
                      ("apprentice_rocket_launcher", (("scrap_launcher", "8a7a6a"), ("rocket_pod", "6a7a90"), ("hive_launcher", "a08a3a"))),
                      ("apprentice_shield_gen", (("scrap_projector", "a0a0a0"), ("shield_emitter", "60e0ff"), ("crystal_aegis", "c090ff")))):
        for iid, col in ids:
            out[iid] = T(base, col)
    out["combat_chassis"] = x2(tint(i_armor("iron"), F("c08040")))
    out["stealth_suit"] = x2(tint(i_armor("leather"), F("3a3a5a")))
    out["thruster_boots"] = x2(i_boots(F("c06a30")))
    out["targeting_chip"] = x2(i_ring(F("ff4040"), F("8a8e96")))
    out["power_core_ring"] = x2(i_ring(F("40e0ff"), F("8a8e96")))
    out["android_heart"] = x2(i_chunk(F("2a2e36"), (F("40c0ff"), F("ffffff"))))
    out["repair_kit"] = tint(x2(i_potion()), F("ffb040"))
    out["emp_grenade"] = x2(emitter(F("80d0ff")))
    out["overclock_chip"] = x2(i_chunk(F("1e3a2a"), (F("60ff90"), F("e0ffe0"))))
    return out


def alien_icons():
    F = hexc
    def blaster(col):
        img = new(16)
        rect(img, 3, 6, 13, 9, mul(col, 0.8)); rect(img, 3, 6, 13, 6, col)
        rect(img, 5, 10, 7, 14, F("3a3a42"))
        rect(img, 13, 7, 14, 8, F("ff8aa8"))
        put(img, 9, 7, F("ffffff"))
        return img
    def lash(col):
        img = new(16)
        rect(img, 2, 12, 4, 14, F("4a2a4a"))
        for t in range(14):
            put(img, 4 + t // 2 + int(math.sin(t * 0.7) * 2), int(12 - t * 0.8), col)
        return img
    def focus(col):
        img = new(16)
        rect(img, 7, 9, 8, 14, F("6a6a7a"))
        for y in range(2, 10):
            w = 3 - abs(y - 6) // 2
            rect(img, 8 - w, y, 7 + w, y, col)
        put(img, 7, 4, F("ffffff"))
        return img
    return {
        "apprentice_claws": tint_icon(x2(i_claw(F("6aa040"))), 1.1),
        "apprentice_glaive": x2(tint(i_spear(), F("50c8ff"))),
        "apprentice_blaster": x2(blaster(F("8a8e9a"))),
        "apprentice_psi_focus": x2(focus(F("b090ff"))),
        "apprentice_lash": x2(lash(F("d060b0"))),
        "apprentice_carapace": x2(i_shield(F("6a8a4a"), F("a0b870"), True)),
    }


def scifi_gear_icons(items, obj_imgs):
    ## Tinted variants of the apprentice alien weapons plus armor / boots / rings / gadgets.
    F = hexc
    T = lambda base, col: tint(items[base], F(col))
    out = {}
    for base, ids in (("apprentice_claws", (("scrap_talons", "9a8a7a"), ("servo_claws", "c0c8d0"), ("chitin_rippers", "a08a3a"))),
                      ("apprentice_glaive", (("scrap_glaive", "9a8a7a"), ("arc_glaive", "80d8ff"), ("crystal_glaive", "c090ff"))),
                      ("apprentice_blaster", (("scrap_blaster", "8a7a6a"), ("pulse_rifle", "6a8ab0"), ("acid_blaster", "a0e040"), ("warden_cannon", "e07030"))),
                      ("apprentice_psi_focus", (("circuit_focus", "40c080"), ("charged_focus", "40d0ff"), ("psi_crystal", "e0a0ff"))),
                      ("apprentice_lash", (("fiber_whip", "8a96a8"), ("shock_lash", "f0e060"), ("acid_tendril", "a0e040"), ("queens_sting", "ffd040"))),
                      ("apprentice_carapace", (("scrap_plate", "8a8a8a"), ("synth_shell", "a0b0c8"), ("chitin_carapace", "b09040")))):
        for iid, col in ids:
            out[iid] = T(base, col)
    out["scavenger_rig"] = x2(tint(i_armor("leather"), F("7a6a50")))
    out["synth_plating"] = x2(tint(i_armor("iron"), F("a0b0c8")))
    out["chitin_suit"] = x2(tint(i_armor("iron"), F("a08a3a")))
    out["mag_boots"] = x2(i_boots(F("8a8e96")))
    out["xeno_striders"] = x2(i_boots(F("7a5aa0")))
    out["circuit_ring"] = x2(i_ring(F("40d080"), F("8a8e96")))
    out["psi_ring"] = x2(i_ring(F("c090ff"), F("b0b8c0")))
    out["wardens_heart"] = x2(i_chunk(F("3a2a1e"), (F("ff4020"), F("ffd040"))))
    out["jelly_charm"] = x2(i_drop(F("ffe060")))
    out["nano_medkit"] = tint(x2(i_potion()), F("40ffd0"))
    out["plasma_grenade"] = tint(items["fire_bomb"], F("ff6090")) if "fire_bomb" in items else x2(i_drop(F("ff6090")))
    out["spore_bomb"] = tint(items["poison_flask"], F("b070e0")) if "poison_flask" in items else x2(i_drop(F("b070e0")))
    return out


def mage_icons():
    F = hexc
    def wand(col, tip):
        img = new(16)
        for t in range(11):
            put(img, 3 + t, 13 - t, col); put(img, 4 + t, 13 - t, mul(col, 0.75))
        blob(img, 13, 2, 1.8, 1.8, tip, light=0.5)
        return x2(img)
    def staff(col, orb):
        img = new(16)
        for t in range(13):
            put(img, 2 + t, 15 - t, col); put(img, 3 + t, 15 - t, mul(col, 0.7))
        blob(img, 13, 2.5, 2.6, 2.6, orb, light=0.5)
        return x2(img)
    def scepter(col, gem):
        img = new(16)
        rect(img, 7, 6, 8, 15, col)
        blob(img, 7.5, 4, 3.2, 3.2, col, light=0.5)
        blob(img, 7.5, 4, 1.5, 1.5, gem, light=0.6)
        rect(img, 5, 7, 10, 7, mul(col, 0.8))
        return x2(img)
    def rdagger(blade, hilt):
        img = new(16)
        for t in range(9):
            put(img, 4 + t, 11 - t, blade); put(img, 5 + t, 11 - t, mul(blade, 0.75))
        rect(img, 2, 11, 5, 12, hilt); rect(img, 1, 13, 3, 14, hilt)
        put(img, 12, 2, F("ff3040"))
        return x2(img)
    def runes(col, glow):
        img = new(16)
        for (cx, cy) in ((5, 6), (11, 7), (8, 12)):
            blob(img, cx, cy, 3, 2.6, col, light=0.4)
            put(img, cx, cy, glow); put(img, cx, cy - 1, glow); put(img, cx + 1, cy, glow)
        return x2(img)
    def tome(cover, trim):
        img = new(16)
        rect(img, 3, 2, 12, 14, cover); rect(img, 3, 2, 4, 14, mul(cover, 0.7))
        rect(img, 5, 3, 12, 3, trim); rect(img, 5, 13, 12, 13, trim)
        blob(img, 8.5, 8, 2, 2, trim, light=0.5)
        rect(img, 12, 3, 12, 13, F("e8dcb8"))
        return x2(img)
    return {
        "apprentice_wand": wand(F("a87444"), F("c090ff")), "bone_wand": wand(F("ece4d2"), F("a0ff90")),
        "fairy_wand": wand(F("d0a0e0"), F("ffa0f0")), "unicorn_wand": wand(F("f8f8ff"), F("a0e0ff")),
        "apprentice_staff": staff(F("8a5a30"), F("80a0ff")), "oak_staff": staff(F("6a4422"), F("90b0ff")),
        "heartwood_staff": staff(F("5a7a3a"), F("80ff80")), "crystal_staff": staff(F("c8c8d8"), F("b0e8ff")),
        "copper_scepter": scepter(F("d27d46"), F("80a0ff")), "iron_scepter": scepter(F("b8b8c4"), F("ff6060")),
        "gold_scepter": scepter(F("e8c040"), F("60ffe0")),
        "bone_ritual_dagger": rdagger(F("ece4d2"), F("5a3a2a")), "venom_ritual_dagger": rdagger(F("a060d0"), F("3a2a3a")),
        "blood_ritual_dagger": rdagger(F("c02030"), F("2a1a1a")),
        "carved_runes": runes(F("8a8a90"), F("70e8f0")), "glowing_runes": runes(F("7a8a80"), F("90ffb0")),
        "ancient_runes": runes(F("9a8a60"), F("ffe070")),
        "worn_tome": tome(F("6a4a2a"), F("c8a060")), "spell_tome": tome(F("3a4a9a"), F("e0c060")),
        "necronomicon": tome(F("2a2a2a"), F("70ff80")), "tome_of_ages": tome(F("2a5a6a"), F("ffd860")),
        "spore_wand": wand(F("6a8a4a"), F("c0e060")), "lich_wand": wand(F("3a3a4a"), F("80ffe0")),
        "gravewood_staff": staff(F("4a4a3a"), F("90ffa0")), "warden_scepter": scepter(F("3a5a3a"), F("e0e0a0")),
        "cultist_ritual_dagger": rdagger(F("8a6ab0"), F("3a1a4a")), "abyssal_kris": rdagger(F("3a2a6a"), F("1a1a2a")),
        "crypt_runes": runes(F("6a6a7a"), F("90a8ff")), "cultist_grimoire": tome(F("4a1a5a"), F("c080ff")),
        "frost_wand": wand(F("c8b090"), F("a0e0ff")), "glacial_staff": staff(F("a8c8e0"), F("d0f0ff")), "yeti_tome": tome(F("e8ecf2"), F("60a8ff")),
        "frost_scepter": scepter(F("c8dcf4"), F("60c0ff")), "frozen_ritual_dagger": rdagger(F("a0d0f0"), F("2a3a4a")),
        "frost_runes": runes(F("8a9aa8"), F("a0e0ff")),
        "djinn_wand": wand(F("4a8ad8"), F("ff9030")), "sun_staff": staff(F("e0c040"), F("fff0a0")),
        "pharaoh_scepter": scepter(F("e0c040"), F("4080e0")), "embalming_dagger": rdagger(F("d8c8a0"), F("5a3a1a")),
        "sand_runes": runes(F("c8a868"), F("ffd060")), "book_of_the_dead": tome(F("3a2a1a"), F("e0c040")),
        "jade_wand": wand(F("6a4a2a"), F("40ff80")), "temple_staff": staff(F("6a7a6a"), F("40ff90")),
        "jade_scepter": scepter(F("40c070"), F("e0f0a0")), "headhunter_dagger": rdagger(F("e8e0d0"), F("6a3a1a")),
        "jade_runes": runes(F("40a060"), F("a0ffc0")), "jungle_codex": tome(F("3a5a2a"), F("40c070")),
    }


def siege_bomb():
    img = i_bomb()
    rect(img, 4, 6, 11, 7, hexc("8a6a3a")); rect(img, 4, 10, 11, 11, hexc("8a6a3a"))
    return x2(img)


def spyglass():
    img = new(16)
    for t in range(12):
        rect(img, 2 + t, 12 - t, 3 + t, 13 - t, hexc("c8a040") if t % 4 else hexc("8a6a2a"))
    blob(img, 13, 3, 2, 2, hexc("90d0ff"), light=0.5)
    return x2(img)


def archer_icons(obj_imgs):
    F = hexc
    def bow(col, big=False):
        img = new(16)
        for t in range(14 if big else 12):
            y = 1 + t
            x = 5 + int(math.sin(t / (13 if big else 11) * math.pi) * (4 if big else 3))
            put(img, x, y, col); put(img, x + 1, y, mul(col, 0.8))
        rect(img, 5, 1, 5, 13 if big else 12, hexc("e8e2d0"))
        return x2(img)
    def crossbow(col):
        img = new(16)
        rect(img, 7, 3, 8, 14, col)
        for t in range(7):
            put(img, 7 - t, 5 + t // 3, hexc("a07040")); put(img, 8 + t, 5 + t // 3, hexc("a07040"))
        rect(img, 2, 7, 13, 7, hexc("e8e2d0"))
        return x2(img)
    def sling(col):
        img = new(16)
        for t in range(10):
            put(img, 3 + t // 3, 2 + t, col); put(img, 12 - t // 3, 2 + t, col)
        blob(img, 8, 12, 2.5, 2, hexc("8d8a85"), light=0.5)
        return x2(img)
    def quiver(col):
        img = new(16)
        rect(img, 5, 5, 10, 14, col); rect(img, 5, 5, 10, 6, mul(col, 1.3))
        for x in (6, 8, 10):
            rect(img, x, 1, x, 5, hexc("c8a070")); put(img, x, 0, hexc("e8e8f0"))
        return x2(img)
    def ammo(col):
        img = new(16)
        for k in range(3):
            for t in range(11):
                put(img, 3 + k * 3 + t // 4, 14 - t, hexc("a07850"))
            blob(img, 3 + k * 3 + 3, 3, 1.6, 1.6, col, light=0.4)
        return x2(img)
    return {
        "wooden_shortbow": bow(F("a87444")), "goblin_shortbow": bow(F("6b4423")), "composite_bow": bow(F("e8e2d0")),
        "longbow": bow(F("8a5a30"), True), "yew_longbow": bow(F("c89040"), True), "elven_longbow": bow(F("80e0b0"), True),
        "crossbow": crossbow(F("8a5a30")), "iron_crossbow": crossbow(F("a8aab4")), "repeating_crossbow": crossbow(F("4a3a6a")),
        "sling": sling(F("8a6a4a")), "leather_sling": sling(F("5a4030")),
        "hunting_knife": x2(tint(i_sword("wooden"), F("c8a070"))), "iron_hunting_knife": x2(tint(i_sword("wooden"), F("c8c8d0"))),
        "leather_quiver": quiver(F("8a5a30")), "hunters_quiver": quiver(F("3a5a2a")),
        "fire_arrows": ammo(F("ff6020")), "poison_arrows": ammo(F("9040d0")), "frost_arrows": ammo(F("90d8ff")),
        "net_arrows": ammo(F("e8e8e0")), "tracer_arrows": ammo(F("ffe040")),
        "trick_chest": x2(tint(i_shield(F("d0a040"), F("8a5a30")), F("d0a040"))) if False else fit32(obj_imgs["trick_chest"]),
        "bone_shortbow": bow(F("ece4d2")), "hunters_bow": bow(F("8a8580")), "venom_bow": bow(F("8a40c0")), "fairy_bow": bow(F("ffa0e0")),
        "owl_longbow": bow(F("8a7050"), True), "heartwood_longbow": bow(F("5a7a3a"), True), "unicorn_bow": bow(F("f8f8ff"), True),
        "bone_crossbow": crossbow(F("ece4d2")), "heavy_crossbow": crossbow(F("4a4a52")), "slime_sling": sling(F("60c060")),
        "antler_longbow": bow(F("c8b090"), True), "frost_crossbow": crossbow(F("a0c8e8")),
        "caribou_bow": bow(F("8a7a68")), "frost_sling": sling(F("a0c8e8")), "frost_quiver": quiver(F("c8dcf4")),
        "nomad_bow": bow(F("c89a60")), "vulture_longbow": bow(F("4a3a30"), True), "scorpion_crossbow": crossbow(F("b08040")),
        "desert_sling": sling(F("c8a868")), "nomad_quiver": quiver(F("c89a60")),
        "vine_bow": bow(F("4a7a2a")), "toucan_longbow": bow(F("1a1a1a"), True), "dart_crossbow": crossbow(F("4a7a2a")),
        "jungle_sling": sling(F("3a3a42")), "feather_quiver": quiver(F("f08020")),
        "batwing_bow": bow(F("4a3a50")), "nightwhisper_bow": bow(F("2a2a4a")), "barrow_longbow": bow(F("7a8a70"), True),
        "kobold_arbalest": crossbow(F("b0503a")), "gargoyle_sling": sling(F("7a7884")),
        "rat_skinner": x2(tint(i_sword("wooden"), F("a08a7a"))),
        "copper_spear": x2(tint(i_spear(), F("d27d46"))), "copper_dagger": x2(tint(i_sword("wooden"), F("d27d46"))),
        "iron_dagger": x2(tint(i_sword("wooden"), F("c8c8d0"))), "iron_mace": x2(i_club(F("8a8c96"), True, 1.1)),
        "bone_axe": x2(tint(i_axe("iron"), F("ece4d2"))),
        "siege_bomb": siege_bomb(), "spyglass": spyglass(),
        "merc_brute_contract": x2(i_page(F("4a7a30"))), "merc_archer_contract": x2(i_page(F("3a5a2a"))), "merc_sapper_contract": x2(i_page(F("d06020"))),
    }


# ================================================================= 1v1 core
def o_core():
    img = new(64)
    shadow(img, 32, 61, 15, 3)
    d_block(img, 18, 48, 45, 61, hexc("8a8896"), hexc("5e5c6a"))
    for y in range(4, 64):
        for x in range(8, 57):
            d = ((x - 32) / 22) ** 2 + ((y - 30) / 26) ** 2
            if d < 1 and img.getpixel((x, y))[3] == 0:
                put(img, x, y, (120, 230, 255, int(55 * (1 - d))))
    for y in range(10, 48):           # the crystal: a tall diamond
        w = int(9 * (1 - abs(y - 26) / 17.0))
        if w > 0:
            rect(img, 32 - w, y, 32 + w, y, hexc("8ae8ff") if y < 26 else hexc("50b8e8"))
            rect(img, 32 - w, y, 32 - w + max(1, w // 3), y, hexc("e8fcff"))
    rect(img, 31, 14, 32, 40, hexc("ffffff"))
    return img


OBJECTS.extend([("core", o_core)])


# ================================================================= stronger defenses
def iron_bands(img):
    for y in (40, 52, 62):
        rect(img, 16, y, 47, y + 1, hexc("5a5c66"))
        for x in range(18, 47, 7):
            put(img, x, y, hexc("c8ccd8"))


def o_iron_wall():
    img = wall(stone_front, hexc("9a9aa3"))
    iron_bands(img)
    return img


def o_iron_door(open_):
    img = wall(stone_front, hexc("9a9aa3"))
    if open_:
        for y in range(22, 64):
            for x in range(21, 43):
                put(img, x, y, (0, 0, 0, 0))
        rect(img, 21, 38, 24, 63, hexc("4a4c56"))
    else:
        rect(img, 21, 38, 42, 63, hexc("6a6c78"))
        for y in (42, 50, 58):
            rect(img, 21, y, 42, y + 1, hexc("3e4048"))
            for x in range(23, 42, 5):
                put(img, x, y, hexc("d0d4e0"))
        rect(img, 38, 49, 39, 52, hexc("e0c050"))
    return img


def tower_base(img, stone, top):
    shadow(img, 32, 61, 15, 3)
    rect(img, 22, 30, 41, 61, stone)
    rect(img, 22, 30, 23, 61, mul(stone, 1.2))
    rect(img, 40, 30, 41, 61, mul(stone, 0.75))
    for y in range(34, 61, 6):
        rect(img, 22, y, 41, y, mul(stone, 0.8))
    rect(img, 19, 26, 44, 30, top)
    for x in range(19, 45, 5):
        rect(img, x, 22, x + 2, 26, top)


def o_frost_tower():
    img = new(64)
    tower_base(img, hexc("8a96a8"), hexc("aab8cc"))
    for y in range(6, 22):                          # ice crystal on top
        w = int(6 * (1 - abs(y - 14) / 9.0))
        if w > 0:
            rect(img, 32 - w, y, 32 + w, y, hexc("bfe8ff") if y < 14 else hexc("80c8f0"))
    rect(img, 31, 8, 32, 19, hexc("ffffff"))
    return img


def o_venom_tower():
    img = new(64)
    tower_base(img, hexc("6a6a5a"), hexc("7a8a5a"))
    blob(img, 32, 16, 9, 7, hexc("5aa030"), light=0.5)      # the bulb
    for x, y in ((28, 14), (35, 18), (31, 11)):
        blob(img, x, y, 1.6, 1.6, hexc("c0f060"), light=0.6)
    rect(img, 30, 22, 33, 24, hexc("3a6a20"))
    return img


def o_storm_spire():
    img = new(64)
    shadow(img, 32, 61, 12, 3)
    for y in range(14, 62):                         # tapered spire
        w = 3 + (y - 14) // 7
        rect(img, 32 - w, y, 32 + w, y, mul(hexc("6a6a8a"), 0.9 + 0.1 * ((y // 4) % 2)))
    for y in (24, 38, 52):
        rect(img, 32 - 3 - (y - 14) // 7, y, 32 + 3 + (y - 14) // 7, y, hexc("d0a040"))
    blob(img, 32, 10, 5, 5, hexc("a0a8ff"), light=0.7)
    for (x0, y0), (x1, y1) in (((32, 10), (24, 3)), ((32, 10), (41, 4)), ((32, 10), (40, 15))):
        for t in range(10):
            put(img, int(x0 + (x1 - x0) * t / 10), int(y0 + (y1 - y0) * t / 10), hexc("f0f4ff"))
    return img


def o_mending_totem():
    img = new(64)
    shadow(img, 32, 61, 11, 3)
    rect(img, 26, 18, 37, 61, hexc("7a5230"))
    rect(img, 26, 18, 27, 61, hexc("a07040"))
    for y0, col in ((22, hexc("5ac070")), (36, hexc("e0d070")), (50, hexc("5ac070"))):
        rect(img, 27, y0, 36, y0 + 8, col)
        put(img, 29, y0 + 3, hexc("1a1a1a")); put(img, 34, y0 + 3, hexc("1a1a1a"))
        rect(img, 30, y0 + 6, 33, y0 + 6, hexc("1a1a1a"))
    for x0 in (20, 39):                             # wings
        rect(img, x0, 26, x0 + 4, 29, hexc("8ae8a0"))
    blob(img, 32, 13, 4, 4, hexc("90ffb0"), light=0.7)
    return img


def o_blast_mine():
    img = new(64)
    blob(img, 32, 54, 9, 5, hexc("4a4844"), light=0.4)
    blob(img, 32, 52, 5, 3, hexc("6a6660"), light=0.5)
    rect(img, 31, 47, 32, 50, hexc("3a3a3a"))
    put(img, 32, 46, hexc("ff4020")); put(img, 31, 46, hexc("ff8040"))
    return img


def o_bear_trap():
    img = new(64)
    for y in range(48, 60):
        for x in range(20, 45):
            d = ((x - 32) / 12) ** 2 + ((y - 54) / 6) ** 2
            if 0.6 < d < 1.0:
                put(img, x, y, hexc("8a8c96"))
    for x in range(22, 43, 3):                      # teeth
        put(img, x, 50, hexc("e0e2ea")); put(img, x + 1, 58, hexc("e0e2ea"))
    rect(img, 30, 53, 34, 55, hexc("6a6c76"))
    return img


def o_fire_grate():
    img = new(64)
    rect(img, 18, 48, 45, 60, hexc("3a3a40"))
    for _ in range(50):
        x, y = rnd.randint(19, 44), rnd.randint(49, 59)
        put(img, x, y, rnd.choice([hexc("ff8a20"), hexc("ff5a10"), hexc("ffd040")]))
    for x in range(18, 46, 4):
        rect(img, x, 48, x, 60, hexc("6a6a72"))
    for y in (48, 54, 60):
        rect(img, 18, y, 45, y, hexc("6a6a72"))
    return img


OBJECTS.extend([
    ("iron_wall", o_iron_wall), ("frost_tower", o_frost_tower), ("venom_tower", o_venom_tower),
    ("storm_spire", o_storm_spire), ("mending_totem", o_mending_totem), ("blast_mine", o_blast_mine),
    ("bear_trap", o_bear_trap), ("fire_grate", o_fire_grate),
    ("iron_door", lambda: o_iron_door(False)), ("iron_door_open", lambda: o_iron_door(True)),
])


# ================================================================= sci-fi world objects
def o_scrap_pile():
    img = new(64)
    shadow(img, 32, 60, 15, 3)
    for _ in range(14):
        cx, cy = rnd.randint(20, 44), rnd.randint(44, 58)
        w, h = rnd.randint(3, 7), rnd.randint(2, 4)
        col = rnd.choice([hexc("7a7e86"), hexc("8a5a3a"), hexc("5a5e66"), hexc("9aa0a8"), hexc("6a4a32")])
        rect(img, cx - w // 2, cy - h, cx + w // 2, cy, col)
        rect(img, cx - w // 2, cy - h, cx + w // 2, cy - h, mul(col, 1.25))
    for t in range(10):                         # a bent pipe sticking out
        put(img, 36 + t // 2, 42 - t, hexc("a0a6ae"))
    return img


def o_concrete():
    img = new(64)
    shadow(img, 32, 60, 14, 3)
    for cx, cy, w, h in ((26, 56, 9, 6), (38, 55, 8, 7), (32, 49, 7, 5)):
        rect(img, cx - w, cy - h, cx + w, cy, hexc("8e8e8a"))
        rect(img, cx - w, cy - h, cx + w, cy - h + 1, hexc("b0b0aa"))
        rect(img, cx - w, cy, cx + w, cy, hexc("5a5a56"))
    for t in range(8):                          # rebar
        put(img, 24 + t, 44 - t // 2, hexc("8a5030"))
    return img


def o_terminal():
    img = new(64)
    shadow(img, 32, 61, 11, 3)
    rect(img, 23, 34, 40, 61, hexc("3e444e"))
    rect(img, 23, 34, 24, 61, hexc("5a626e"))
    rect(img, 26, 37, 37, 46, hexc("12181a"))   # dark screen
    rect(img, 27, 39, 31, 39, hexc("2a6a4a"))
    rect(img, 27, 42, 34, 42, hexc("1e4a36"))
    for x in range(26, 38, 3):
        rect(img, x, 50, x + 1, 51, hexc("6a727e"))
    put(img, 38, 56, hexc("c03020"))
    return img


def o_wreck():
    img = new(64)
    shadow(img, 32, 61, 20, 3)
    rect(img, 12, 44, 52, 56, hexc("7a6252"))
    rect(img, 12, 44, 52, 45, hexc("9a8270"))
    rect(img, 18, 36, 42, 44, hexc("6a5446"))
    rect(img, 21, 38, 39, 43, hexc("2a3a44"))   # cracked window
    put(img, 25, 40, hexc("8ab0c8")); put(img, 34, 39, hexc("8ab0c8"))
    for x0 in (16, 46):
        blob(img, x0, 57, 4.5, 4, hexc("2a2a2e"), light=0.3)
    for _ in range(10):
        put(img, rnd.randint(13, 51), rnd.randint(45, 55), hexc("8a4a2a"))
    return img


def o_dome_wall():
    img = new(64)
    shadow(img, 32, 62, 17, 3)
    for y in range(26, 63):
        for x in range(16, 48):
            put(img, x, y, mul(hexc("b4b8be"), rnd.uniform(0.94, 1.04)))
    for y in (34, 46, 58):
        rect(img, 16, y, 47, y, hexc("7a7e86"))
    for x in (24, 40):
        rect(img, x, 26, x, 62, hexc("7a7e86"))
    for x in range(16, 48):                     # broken top edge
        top = 26 + int(abs(math.sin(x * 0.7)) * 5 + rnd.random() * 2)
        for y in range(24, top):
            put(img, x, y, (0, 0, 0, 0))
    rect(img, 28, 40, 34, 44, hexc("2a3a44"))   # a porthole
    return img


def o_lamp_post():
    img = new(64)
    shadow(img, 32, 61, 6, 2)
    rect(img, 31, 18, 32, 61, hexc("6a6e76"))
    rect(img, 29, 58, 34, 61, hexc("4a4e56"))
    rect(img, 32, 18, 40, 19, hexc("6a6e76"))
    blob(img, 40, 22, 3, 2.5, hexc("f0e8a0"), light=0.8)
    return img


def o_debris():
    img = new(64)
    for _ in range(5):
        x, y = rnd.randint(22, 42), rnd.randint(50, 58)
        rect(img, x, y, x + rnd.randint(1, 3), y + 1, rnd.choice([hexc("7a7e86"), hexc("8a5a3a"), hexc("9a9690")]))
    return img


def o_glowcap():
    img = new(64)
    shadow(img, 33, 59, 14, 4)
    rect(img, 29, 32, 35, 59, hexc("c8d8d0"))
    rect(img, 29, 32, 30, 59, hexc("e8f4f0"))
    blob(img, 32, 26, 17, 10, hexc("2aa8b0"), jitter=0.06, light=0.5)
    for _ in range(12):
        put(img, rnd.randint(18, 46), rnd.randint(20, 32), rnd.choice([hexc("a0fff0"), hexc("e0fff8")]))
    for x in range(17, 48, 3):                  # gills under the cap
        put(img, x, 33, hexc("1a6a70"))
    return img


def o_spine_tree():
    img = new(64)
    shadow(img, 33, 59, 12, 4)
    for y in range(14, 60):
        w = 2 + (y - 14) // 14
        rect(img, 32 - w, y, 32 + w, y, mul(hexc("6a3a78"), 0.9 + 0.15 * ((y // 3) % 2)))
    for y0 in range(16, 52, 6):                 # spines
        for side in (-1, 1):
            for t in range(6 + (y0 % 4)):
                put(img, 32 + side * (3 + t), y0 - t // 2, hexc("d0a0e0") if t > 3 else hexc("8a5a9a"))
    blob(img, 32, 12, 4, 4, hexc("f070c0"), light=0.6)
    return img


def o_xeno_crystal():
    img = new(64)
    shadow(img, 32, 60, 13, 3)
    for cx, h, w in ((26, 22, 4), (34, 30, 5), (40, 18, 3)):
        for y in range(60 - h, 60):
            ww = max(1, int(w * (y - (60 - h)) / h) + 1)
            rect(img, cx - ww, y, cx + ww, y, hexc("b070f0") if y < 60 - h // 2 else hexc("7a40c0"))
        rect(img, cx - 1, 60 - h + 2, cx - 1, 58, hexc("f0d8ff"))
    return img


def o_pod_plant():
    img = new(64)
    shadow(img, 32, 60, 11, 3)
    for side in (-1, 1):
        for t in range(16):
            put(img, 32 + side * (t // 3), 60 - t, hexc("3a8a4a"))
    for cx, cy in ((26, 44), (38, 42), (32, 38)):
        blob(img, cx, cy, 4.5, 5.5, hexc("80d070"), light=0.55)
        put(img, cx - 1, cy - 2, hexc("e0ffd0"))
    return img


def o_xeno_tuft():
    img = new(64)
    for _ in range(7):
        x = rnd.randint(22, 42)
        for t in range(rnd.randint(3, 6)):
            put(img, x + (t % 2), 60 - t, rnd.choice([hexc("8a50b0"), hexc("40c0b0")]))
    return img


OBJECTS.extend([
    ("scrap_pile", o_scrap_pile), ("concrete", o_concrete), ("terminal", o_terminal), ("wreck", o_wreck),
    ("dome_wall", o_dome_wall), ("lamp_post", o_lamp_post), ("debris", o_debris),
    ("glowcap", o_glowcap), ("spine_tree", o_spine_tree), ("xeno_crystal", o_xeno_crystal),
    ("pod_plant", o_pod_plant), ("xeno_tuft", o_xeno_tuft),
])


def o_supply_crate(opened):
    img = new(64)
    shadow(img, 32, 61, 14, 3)
    rect(img, 19, 42, 44, 60, hexc("3a5a6a") if not opened else hexc("2a3a44"))
    rect(img, 19, 42, 44, 43, hexc("5a8aa0") if not opened else hexc("3a4a54"))
    for x in (19, 31, 44):
        rect(img, x, 42, x, 60, hexc("8a9aa8"))
    rect(img, 19, 50, 44, 51, hexc("e0a030"))           # hazard stripe
    for x in range(20, 44, 4):
        rect(img, x, 50, x + 1, 51, hexc("1a1a1a"))
    if not opened:
        put(img, 41, 45, hexc("40ff80"))
    else:
        rect(img, 19, 36, 44, 39, hexc("3a4a54"))        # lid pushed up
    return img


def o_hive_mound():
    img = new(64)
    shadow(img, 32, 61, 18, 4)
    for y in range(24, 62):
        w = int(17 * min(1.0, (y - 22) / 26.0))
        for x in range(32 - w, 32 + w + 1):
            put(img, x, y, mul(hexc("8a7a3a"), 0.85 + 0.25 * (((x + y) // 4) % 2)))
    for cx, cy in ((26, 40), (38, 46), (31, 54), (36, 33)):
        blob(img, cx, cy, 2.5, 2, hexc("2a2010"), light=0.2)
        put(img, cx, cy, hexc("e0ff60"))
    return img


def o_drone_hub():
    img = new(64)
    shadow(img, 32, 61, 15, 3)
    rect(img, 20, 44, 43, 60, hexc("5a5e66"))
    rect(img, 20, 44, 43, 45, hexc("8a8e96"))
    blob(img, 32, 40, 10, 5, hexc("6a707a"), light=0.5)
    for x0 in (22, 41):
        rect(img, x0, 28, x0 + 1, 40, hexc("8a8e96"))
        put(img, x0, 27, hexc("ff4030"))
    rect(img, 27, 50, 37, 55, hexc("1a2024"))
    rect(img, 28, 52, 33, 52, hexc("40d0ff"))
    return img


def o_escape_pod():
    img = new(64)
    shadow(img, 32, 61, 18, 4)
    for y in range(32, 60):
        for x in range(14, 50):
            dd = ((x - 32) / 18) ** 2 + ((y - 47) / 12) ** 2
            if dd < 1:
                put(img, x, y, mul(hexc("c8ccd4"), 1.15 if y < 42 else 0.9))
    blob(img, 36, 44, 5, 4, hexc("2a4a5a"), light=0.5)   # window
    put(img, 35, 42, hexc("a0d0f0"))
    rect(img, 14, 50, 20, 52, hexc("e06a30"))            # scorch / stripe
    for _ in range(6):
        put(img, rnd.randint(16, 48), rnd.randint(52, 59), hexc("3a3a3a"))
    return img


OBJECTS.extend([
    ("supply_crate", lambda: o_supply_crate(False)), ("supply_crate_open", lambda: o_supply_crate(True)),
    ("hive_mound", o_hive_mound), ("drone_hub", o_drone_hub), ("escape_pod", o_escape_pod),
])


def o_bunker_wall():
    img = new(64)
    shadow(img, 32, 62, 17, 3)
    for y in range(26, 63):
        for x in range(16, 48):
            put(img, x, y, mul(hexc("8a8c84"), rnd.uniform(0.93, 1.04)))
    rect(img, 16, 26, 47, 28, hexc("a8aaa2"))
    for x in range(16, 48, 6):                      # hazard stripe
        rect(img, x, 44, x + 2, 47, hexc("e0b030")); rect(img, x + 3, 44, x + 5, 47, hexc("2a2a2a"))
    rect(img, 28, 33, 35, 35, hexc("2a2a2e"))       # firing slit
    return img


def o_sandbags():
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    for row, y in enumerate((56, 50, 44)):
        for k in range(4 - (row == 2)):
            x = 18 + k * 8 + (4 if row % 2 else 0)
            blob(img, x, y, 4.5, 3, hexc("a8946a"), light=0.4)
    return img


def o_command_console(on):
    img = new(64)
    shadow(img, 32, 61, 14, 3)
    rect(img, 18, 40, 45, 61, hexc("3a404a"))
    rect(img, 18, 40, 45, 41, hexc("5a626e"))
    rect(img, 20, 28, 43, 40, hexc("2a3038"))
    scr = hexc("40c0ff") if on else hexc("1a2024")
    rect(img, 22, 30, 31, 37, scr); rect(img, 33, 30, 41, 37, hexc("60ff90") if on else hexc("1a2024"))
    for x in range(21, 43, 3):
        put(img, x, 46, hexc("ff4030") if on and x % 2 else hexc("8a8e96"))
    return img


def o_rich_crate():
    img = o_supply_crate(False)
    for y in range(64):
        for x in range(64):
            px = img.getpixel((x, y))
            if px[3] and px[2] > px[0] and y > 40:
                img.putpixel((x, y), (min(255, px[2] + 60), int(px[1] * 0.95), int(px[0] * 0.5), px[3]))
    return img


def o_ufo(alive):
    img = new(64)
    shadow(img, 32, 58, 30, 5)
    hull = hexc("b8c0c8") if alive else hexc("7a8088")
    for y in range(30, 58):
        for x in range(1, 63):
            dd = ((x - 32) / 31) ** 2 + ((y - 47) / 10) ** 2
            if dd < 1:
                put(img, x, y, mul(hull, 1.15 if y < 46 else 0.85))
    for x in range(2, 62, 6):                       # lights round the rim
        put(img, x, 47, hexc("60ff90") if alive and x % 12 else (hexc("ff5040") if alive else hexc("3a3a3a")))
    for y in range(18, 44):                         # glass dome
        for x in range(18, 47):
            dd = ((x - 32) / 13) ** 2 + ((y - 38) / 18) ** 2
            if dd < 1 and y < 40:
                c = hexc("80e0d0") if alive else hexc("405a58")
                put(img, x, y, (c[0], c[1], c[2], 200))
    if alive:
        blob(img, 32, 30, 4, 4, hexc("70ff90"), light=0.4)   # something inside
    for x in range(40, 60):                          # it's tilted and half buried
        put(img, x, 55 + (x - 40) // 6, hexc("3a3028"))
    return img


def o_ufo_hull():
    img = new(64)
    shadow(img, 32, 60, 13, 3)
    for cx, cy, w, h in ((26, 54, 9, 5), (38, 50, 8, 6)):
        for y in range(cy - h, cy + 1):
            for x in range(cx - w, cx + w):
                if abs(x - cx) + (cy - y) < w + 2:
                    put(img, x, y, mul(hexc("a8b0b8"), rnd.uniform(0.9, 1.1)))
    put(img, 30, 50, hexc("60ff90"))
    return img


OBJECTS.extend([
    ("bunker_wall", o_bunker_wall), ("sandbags", o_sandbags), ("command_console", lambda: o_command_console(True)),
    ("console_off", lambda: o_command_console(False)), ("supply_crate_rich", o_rich_crate),
    ("ufo", lambda: o_ufo(True)), ("ufo_dead", lambda: o_ufo(False)), ("ufo_hull", o_ufo_hull),
])


# ================================================================= sci-fi rework (objects 161+)
def _isolated(fn):
    """New art must not touch the shared random stream (every later sprite would change)."""
    def run():
        state = rnd.getstate()
        rnd.seed(hash(fn.__name__) & 0xffff)
        try:
            return fn()
        finally:
            rnd.setstate(state)
    return run


def o_pallets():
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    wood, dark = hexc("a07848"), hexc("6a4a2a")
    for k, y0 in enumerate((56, 50, 44)):          # three pallets stacked, a bit crooked
        dx = (k % 2) * 2 - 1
        rect(img, 16 + dx, y0 - 3, 47 + dx, y0, wood)
        rect(img, 16 + dx, y0 - 3, 47 + dx, y0 - 3, mul(wood, 1.2))
        for x in (17, 30, 44):
            rect(img, x + dx, y0 - 1, x + dx + 2, y0 + 1, dark)
        for x in range(18, 46, 5):
            put(img, x + dx, y0 - 2, dark)
    return img


def o_mutant_tree():
    img = new(64)
    shadow(img, 32, 61, 13, 3)
    trunk = hexc("5a4a3a")
    for y in range(36, 61):                          # twisted trunk
        x = 31 + int(math.sin(y * 0.35) * 2)
        rect(img, x, y, x + 3, y, trunk)
    for cx, cy, r in ((24, 30, 9), (40, 28, 10), (32, 20, 9), (30, 33, 7)):
        blob(img, cx, cy, r, r * 0.8, hexc("6a8a2a"), light=0.4, speck=0.12, speck_col=hexc("b0e040"))
    for cx, cy in ((22, 26), (41, 22), (34, 31)):   # glowing pustules
        put(img, cx, cy, hexc("e0ff70")); put(img, cx + 1, cy, hexc("a0d040"))
    return img


def o_cargo():
    img = new(64)
    shadow(img, 32, 61, 22, 3)
    body = hexc("b05a32")
    rect(img, 8, 36, 56, 60, body)
    rect(img, 8, 36, 56, 37, mul(body, 1.3))
    rect(img, 8, 59, 56, 60, mul(body, 0.6))
    for x in range(10, 56, 4):                       # corrugated sides
        rect(img, x, 39, x, 58, mul(body, 0.78))
    rect(img, 44, 38, 54, 58, mul(body, 0.9))        # doors
    rect(img, 49, 38, 49, 58, mul(body, 0.55))
    rect(img, 46, 46, 47, 50, hexc("c0c4c8")); rect(img, 51, 46, 52, 50, hexc("c0c4c8"))
    for _ in range(14):
        put(img, rnd.randint(9, 55), rnd.randint(37, 59), hexc("6a3a22"))
    rect(img, 14, 42, 30, 47, hexc("e8e4d8"))        # faded logo
    rect(img, 15, 43, 29, 46, mul(body, 1.1))
    return img


def o_broken_mech():
    img = new(64)
    shadow(img, 32, 61, 17, 3)
    yel, dark, metal = hexc("d0a030"), hexc("3a3a40"), hexc("8a9098")
    rect(img, 14, 54, 26, 60, dark); rect(img, 38, 54, 50, 60, dark)       # feet
    rect(img, 18, 44, 22, 54, metal); rect(img, 42, 44, 46, 54, metal)     # legs
    rect(img, 16, 30, 48, 45, yel)                                          # body, slumped
    rect(img, 16, 30, 48, 31, mul(yel, 1.25))
    for x in range(17, 48, 6):
        rect(img, x, 40, x + 2, 41, dark)                                   # hazard stripes
    rect(img, 26, 33, 38, 38, hexc("1a2228")); put(img, 29, 35, hexc("ff4020"))  # dead cockpit
    rect(img, 48, 36, 58, 39, metal); rect(img, 56, 39, 59, 50, metal)     # one arm hanging
    rect(img, 6, 42, 16, 45, metal)
    for _ in range(10):
        put(img, rnd.randint(16, 48), rnd.randint(31, 45), hexc("7a5a28"))
    return img


def o_generator():
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    body = hexc("5a6a52")
    rect(img, 16, 38, 48, 60, body)
    rect(img, 16, 38, 48, 39, mul(body, 1.3))
    for y in range(42, 58, 3):                        # vents
        rect(img, 19, y, 32, y, mul(body, 0.6))
    rect(img, 36, 42, 45, 50, hexc("2a2e30"))
    blob(img, 40, 46, 2.5, 2.5, hexc("ffd040"), light=0.6)   # still a little charge left
    rect(img, 22, 30, 25, 38, hexc("4a4e52")); rect(img, 21, 28, 26, 30, hexc("6a6e72"))   # exhaust
    rect(img, 47, 52, 56, 53, hexc("2a2a2a")); rect(img, 56, 53, 57, 60, hexc("2a2a2a"))   # cable
    return img


def o_planter():
    img = new(64)
    shadow(img, 32, 61, 16, 3)
    box = hexc("8a8e92")
    rect(img, 15, 48, 49, 60, box)
    rect(img, 15, 48, 49, 49, mul(box, 1.25))
    rect(img, 17, 46, 47, 48, hexc("4a3a2a"))        # soil
    for x in range(18, 47, 3):                        # overgrown greens
        h = rnd.randint(6, 16)
        for t in range(h):
            put(img, x + (t % 3 == 0), 46 - t, rnd.choice([hexc("4a9a3a"), hexc("6ab84a"), hexc("3a7a2a")]))
    for cx, cy in ((22, 36), (34, 33), (43, 37)):
        blob(img, cx, cy, 2.5, 2.5, hexc("90e070"), light=0.5)
    return img


def o_carcass():
    img = new(64)
    shadow(img, 32, 61, 22, 3)
    bone = hexc("d8d0bc")
    for k in range(6):                                # a ribcage arching out of the moss
        x0 = 12 + k * 8
        for t in range(18):
            a = t / 17.0 * math.pi
            x = x0 + int(math.cos(a) * 3)
            y = 60 - int(math.sin(a) * (14 + (k % 3) * 3))
            put(img, x, y, bone); put(img, x + 1, y, mul(bone, 0.8))
    rect(img, 10, 57, 56, 59, mul(bone, 0.85))        # spine
    blob(img, 54, 52, 6, 5, hexc("c8bfa8"), light=0.4)   # skull
    put(img, 55, 51, hexc("3a2a4a")); put(img, 52, 51, hexc("3a2a4a"))
    for _ in range(12):
        put(img, rnd.randint(12, 54), rnd.randint(44, 59), hexc("8a50b0"))
    return img


def o_psi_bloom():
    img = new(64)
    shadow(img, 32, 61, 10, 3)
    for t in range(18):                               # stalk
        put(img, 32 + int(math.sin(t * 0.4)), 60 - t, hexc("5a3a7a"))
    for k in range(7):                                # petals
        a = k / 7.0 * math.tau
        blob(img, 32 + int(math.cos(a) * 8), 36 + int(math.sin(a) * 5), 4, 3, hexc("d070f0"), light=0.55)
    blob(img, 32, 36, 4, 4, hexc("ffe0ff"), light=0.7)
    for cx, cy in ((20, 50), (44, 52)):
        blob(img, cx, cy, 3, 2, hexc("9a50c0"), light=0.4)
    return img


def o_armory(state):
    img = new(64)
    shadow(img, 32, 61, 18, 3)
    steel = hexc("5a6066") if state != "open" else hexc("3a3e42")
    rect(img, 12, 30, 52, 60, steel)
    rect(img, 12, 30, 52, 31, mul(steel, 1.35))
    rect(img, 31, 31, 32, 60, mul(steel, 0.6))        # two doors
    for y in (36, 44, 52):
        rect(img, 15, y, 28, y, mul(steel, 0.75)); rect(img, 35, y, 49, y, mul(steel, 0.75))
    if state == "sealed":
        rect(img, 24, 40, 39, 47, hexc("2a1414"))
        rect(img, 26, 42, 37, 45, hexc("e03028"))     # red seal light
        for x in range(13, 52, 6):
            rect(img, x, 56, x + 2, 57, hexc("e0b020"))
    elif state == "ready":
        rect(img, 24, 40, 39, 47, hexc("142a1a"))
        rect(img, 26, 42, 37, 45, hexc("40ff80"))
    else:
        rect(img, 13, 31, 30, 59, hexc("1a1c1e"))    # door hanging open, empty inside
    return img


def o_chitin_wall():
    img = new(64)
    shadow(img, 32, 62, 17, 3)
    base = hexc("7a6a34")
    for y in range(24, 63):
        for x in range(15, 49):
            put(img, x, y, mul(base, rnd.uniform(0.85, 1.08)))
    for k in range(4):                                # overlapping plates
        y0 = 26 + k * 9
        for x in range(15, 49):
            put(img, x, y0 + int(abs(math.sin(x * 0.4)) * 2), mul(base, 1.35))
    for cx in (20, 32, 44):                           # spikes on top
        for t in range(8):
            put(img, cx, 24 - t, hexc("cfc08a")); put(img, cx + 1, 24 - t + 1, hexc("9a8a52"))
    return img


OBJECTS.extend([(n, _isolated(f)) for n, f in [
    ("pallets", o_pallets), ("mutant_tree", o_mutant_tree), ("cargo", o_cargo), ("broken_mech", o_broken_mech),
    ("generator", o_generator), ("planter", o_planter), ("carcass", o_carcass), ("psi_bloom", o_psi_bloom),
    ("armory_sealed", lambda: o_armory("sealed")), ("armory", lambda: o_armory("ready")), ("armory_open", lambda: o_armory("open")),
    ("chitin_wall", o_chitin_wall),
]])


def main():
    for d in (ASSETS, ITEMS, CREATURES):
        os.makedirs(d, exist_ok=True)

    ground = new(32 * 4, 32 * len(GROUND))
    ground_imgs = {}
    for row, (name, fn) in enumerate(GROUND):
        for v in range(4):
            img = fn()
            if v == 0:
                ground_imgs[name] = img
            ground.paste(img, (v * 32, row * 32))
    ground.save(os.path.join(ASSETS, "ground.png"))

    # blended edges: for each ground, 8 masks (N S E W NE NW SE SW) cut from its texture
    edges = new(32 * 8, 32 * len(GROUND))
    er = random.Random(99)
    wob = [6 + int(3 * math.sin(i * 0.55) + er.uniform(-1.5, 1.5)) for i in range(32)]
    def mask(kind, x, y):
        if kind == "N": return y < wob[x]
        if kind == "S": return 31 - y < wob[x]
        if kind == "W": return x < wob[y]
        if kind == "E": return 31 - x < wob[y]
        cx = 0 if "W" in kind else 31
        cy = 0 if "N" in kind else 31
        return ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 < wob[(x + y) % 32] + 1
    for row, (name, fn) in enumerate(GROUND):
        tex = ground_imgs[name]
        for col, kind in enumerate(("N", "S", "E", "W", "NE", "NW", "SE", "SW")):
            for y in range(32):
                for x in range(32):
                    if mask(kind, x, y):
                        edges.putpixel((col * 32 + x, row * 32 + y), tex.getpixel((x, y)))
    edges.save(os.path.join(ASSETS, "ground_edges.png"))

    objects = new(64 * len(OBJECTS), 64)
    obj_imgs = {}
    for i, (name, fn) in enumerate(OBJECTS):
        img = fn()
        obj_imgs[name] = img
        objects.paste(img, (i * 64, 0))
    objects.save(os.path.join(ASSETS, "objects.png"))

    sheets = {
        "player": humanoid({"skin": hexc("f1c27d"), "hair": hexc("5a3a1e"), "shirt": hexc("3b6fd1"),
                            "pants": hexc("4a3a2a"), "boots": hexc("2a1e14")}),
        "skeleton": humanoid({"skin": hexc("e8e2d0"), "hair": hexc("e8e2d0"), "shirt": hexc("d8d2c0"),
                              "pants": hexc("c8c2b0"), "boots": hexc("b8b2a0")}, skeleton=True),
        "wolf": wolf(),
        "slime": slime(),
    }
    sheets.update(bestiary())
    sheets.update(dungeon_bestiary())
    sheets.update(snow_bestiary())
    sheets.update(desert_bestiary())
    sheets.update(jungle_bestiary())
    sheets.update(scifi_bestiary())
    sheets.update(archer_sheets())
    sheets.update(mage_sheets())
    sheets.update(alien_sheets())
    sheets.update(android_sheets())
    sheets.update(human_sheets())
    for name, img in sheets.items():
        img.save(os.path.join(CREATURES, name + ".png"))

    items = {
        "wood": x2(i_wood()), "stone": x2(i_chunk(hexc("8d8a85"))),
        "copper_ore": x2(i_chunk(hexc("7d7a75"), (hexc("c86e38"), hexc("f0a060")))),
        "iron_ore": x2(i_chunk(hexc("7d7a75"), (hexc("b0907a"), hexc("ecd6c0")))),
        "copper_bar": x2(i_bar("copper")), "iron_bar": x2(i_bar("iron")),
        "gel": x2(i_gel()), "berries": x2(i_berries()), "raw_meat": x2(i_meat(False)),
        "cooked_meat": x2(i_meat(True)), "bone": x2(i_bone()), "hide": x2(i_hide()),
        "lesser_heal_potion": x2(i_potion()),
        "wooden_sword": x2(i_sword("wooden")), "copper_sword": x2(i_sword("copper")), "iron_sword": x2(i_sword("iron")),
        "copper_axe": x2(i_axe("copper")), "iron_axe": x2(i_axe("iron")),
        "copper_pickaxe": x2(i_pickaxe("copper")), "iron_pickaxe": x2(i_pickaxe("iron")),
        "leather_armor": x2(i_armor("leather")), "copper_armor": x2(i_armor("copper")), "iron_armor": x2(i_armor("iron")),
        "wood_floor": ground_imgs["wood_floor"], "stone_floor": ground_imgs["stone_floor"],
    }
    def ore_icon(col, hi):
        return x2(i_chunk(hexc("7d7a75"), (col, hi)))
    items.update({
        "hardwood": x2(tint_icon(i_wood(), 0.65)), "vine": fit32(obj_imgs["fern"]),
        "sandstone": x2(i_chunk(hexc("d4aa70"))), "silver_ore": ore_icon(hexc("c8ccd8"), hexc("ffffff")),
        "gold_ore": ore_icon(hexc("e0b020"), hexc("fff080")), "coal": x2(i_chunk(hexc("2a2a2a"))),
        "gem": x2(i_gem()), "obsidian": x2(i_chunk(hexc("2a2234"), (hexc("6a4a8a"), hexc("b090e0")))),
        "fire_crystal": fit32(obj_imgs["fire_crystal"]), "shell": fit32(obj_imgs["shell"]),
        "mushroom": fit32(obj_imgs["mushroom"]),
    })
    F = hexc
    drops = {
        "frog_leg": i_leg(F("6ab048")), "squirrel_pelt": i_pelt(F("a0622e")), "turkey_feather": i_feather(F("6a4a2a")),
        "turkey_drumstick": i_meat(False), "roast_turkey": i_meat(True), "boar_tusk": i_fang(F("f4f0e0"), True),
        "boar_hide": i_pelt(F("5a4030")), "porcupine_quill": i_quill(), "bear_hide": i_pelt(F("2e2a28")),
        "bear_claw": i_claw(F("3a3430")), "unicorn_horn": i_horn(F("f0d060")), "unicorn_hair": i_tail(F("f8f8ff"), F("ff80c0")),
        "slime_core": i_sac(F("60e080")), "fox_pelt": i_pelt(F("d8702a")), "fox_tail": i_tail(F("d8702a"), F("f4f0e8")),
        "owl_feather": i_feather(F("8a7050")), "owl_eye": i_eye(F("f8d040")), "salamander_scale": i_scale(F("e05a20")),
        "fire_gland": i_sac(F("ff6020")), "wolf_pelt": i_pelt(F("8a8580")), "wolf_fang": i_fang(F("eee8d8")),
        "monkey_tail": i_tail(F("6a4426"), F("8a6446")), "monkey_hide": i_pelt(F("7a4e2a")), "rotten_flesh": i_meat(False),
        "zombie_brain": i_brain(), "ant_powder": i_pouch(F("8a2a1a"), F("e05030")), "blast_powder": i_pouch(F("2a2a2e"), F("6a6a72")), "goblin_dagger": i_sword("iron"),
        "goblin_shortbow": i_bow(F("6b4423")), "goblin_charm": i_charm(), "brute_club": i_club(F("6b4423"), True),
        "coins": i_coins(), "chief_saber": i_sword("iron"), "skull": i_skull(), "old_arrows": i_arrows(),
        "fairy_dust": i_dust(F("ffa0e0")), "fairy_wing": i_wing(), "spider_silk": i_silk(), "venom_sac": i_sac(F("8a40c0")),
        "dire_wolf_pelt": i_pelt(F("3e3a40")), "dire_fang": i_fang(F("d8d0c0"), True), "troll_club": i_club(F("5a4030"), False, 1.4),
        "troll_blood": i_vial(F("4a8a3a")), "heartwood": i_bark(F("c89040")), "ent_sap": i_drop(F("e0a030")),
        "living_bark": i_bark(F("5a7a3a")), "werewolf_hide": i_pelt(F("6a5a4a")), "werewolf_fang": i_fang(F("f0e8d0"), True),
        "werewolf_claw": i_claw(F("2a2420")), "huge_club": i_club(F("8a6a3a"), True, 1.8), "cyclops_eye": i_eye(F("3a6ad0")),
        # crafted gear + utilities
        "wolf_fang_knife": i_sword("wooden"), "tusk_spear": i_spear(), "bone_club": i_club(F("ece4d2")),
        "spiked_club": i_club(F("8a6a4a"), True), "bear_claws": i_claw(F("6a5a4a")),
        "wolf_pelt_armor": i_armor("iron"), "boar_hide_armor": i_armor("leather"), "bear_hide_armor": i_armor("leather"),
        "scale_armor": i_armor("copper"), "monkey_vest": i_armor("leather"), "werewolf_armor": i_armor("iron"),
        "bark_armor": i_armor("leather"), "squirrel_boots": i_boots(F("a0622e")), "wolf_boots": i_boots(F("8a8580")),
        "smoke_bomb": i_bomb(), "poison_coating": i_vial(F("8a40c0")), "slime_coating": i_vial(F("60e080")),
        "troll_tonic": i_vial(F("50c050")), "roast_frog_leg": i_leg(F("a06a30")),
        # snow biome drops + gear
        "snow_hare_fur": i_pelt(F("f4f6fa")), "caribou_hide": i_pelt(F("8a7a68")), "antler": i_horn(F("c8b090")),
        "thick_wool": i_pelt(F("7a6a58")), "ox_horn": i_horn(F("3a3028")), "polar_pelt": i_pelt(F("f0f0ea")),
        "frost_pelt": i_pelt(F("c8dcf4")), "frost_gel": i_sac(F("a0d8ff")), "ice_crystal": i_gem(), "frost_essence": i_dust(F("a0d8ff")),
        "yeti_fur": i_pelt(F("ffffff")), "mammoth_tusk": i_fang(F("f4ecd8"), True), "frost_giant_heart": i_sac(F("60a8ff")),
        "frost_pelt_armor": i_armor("leather"), "polar_bear_armor": i_armor("iron"), "yeti_hide_armor": i_armor("leather"),
        "snowshoes": i_boots(F("8a7a68")), "mammoth_shield": i_shield(F("6a4a32"), F("f4ecd8")), "ice_crystal_ring": i_ring(F("a0e0ff")),
        "heart_of_winter": i_amulet(F("60a8ff"), F("c8e8ff")), "frostbite_sword": i_sword("iron"), "glacier_spear": i_spear(),
        "mammoth_maul": i_club(F("f4ecd8"), True, 1.5), "frostbrand": i_sword("iron"),
        "frost_axe": i_axe("iron"), "icicle_dagger": i_sword("wooden"), "horn_knife": i_sword("wooden"),
        # desert biome drops + gear
        "lizard_skin": i_scale(F("c8a868")), "camel_hide": i_pelt(F("c89a60")), "rhino_hide": i_pelt(F("9a9088")),
        "rhino_horn": i_horn(F("d8d0c0")), "jackal_pelt": i_pelt(F("c8a060")), "vulture_feather": i_feather(F("4a3a30")),
        "scarab_shell": i_scale(F("2a5a4a")), "scorpion_stinger": i_fang(F("b08040"), True), "scorpion_carapace": i_scale(F("b08040")),
        "djinn_essence": i_dust(F("ff9030")), "basilisk_scale": i_scale(F("5a8a3a")), "linen_wraps": i_rope(), "sphinx_heart": i_sac(F("e0b040")),
        "scarab_armor": i_armor("iron"), "rhino_hide_armor": i_armor("leather"), "nomad_robes": i_armor("leather"),
        "lizard_boots": i_boots(F("c8a868")), "scorpion_ring": i_ring(F("b08040")), "eye_of_the_sphinx": i_amulet(F("40c0ff"), F("e0c040")),
        "scimitar": i_sword("iron"), "scorpion_pike": i_spear(), "rhino_maul": i_club(F("d8d0c0"), True, 1.5),
        "desert_cleaver": i_axe("iron"), "stinger_dagger": i_sword("wooden"), "scarab_shield": i_shield(F("2a5a4a"), F("e0c040")),
        "sunblade": i_sword("iron"), "jackal_knife": i_sword("wooden"),
        # jungle biome drops + gear
        "toucan_feather": i_feather(F("f08020")), "tapir_hide": i_pelt(F("3a3a42")), "gorilla_fur": i_pelt(F("2a2a2a")),
        "croc_scale": i_scale(F("4a6a3a")), "jaguar_pelt": i_pelt(F("d8a040")), "panther_fang": i_fang(F("e8e0d0"), True),
        "frog_venom": i_drop(F("60e040")), "widow_silk": i_silk(), "jungle_vine": i_rope(), "silverback_pelt": i_pelt(F("8a8a90")),
        "jade": i_gem(), "golem_core": i_sac(F("40ff90")),
        "croc_scale_armor": i_armor("iron"), "jaguar_hide_armor": i_armor("leather"), "silverback_armor": i_armor("leather"),
        "vine_sandals": i_boots(F("4a7a2a")), "jade_ring": i_ring(F("40c070")), "heart_of_the_temple": i_amulet(F("40ff90"), F("6a7a6a")),
        "jungle_machete": i_sword("iron"), "croc_tooth_spear": i_spear(), "jade_club": i_club(F("40a060"), True, 1.5),
        "tribal_axe": i_axe("iron"), "panther_claw": i_claw(F("1e1e28")), "croc_shield": i_shield(F("4a6a3a"), F("a0b070")),
        "jade_blade": i_sword("iron"), "fang_knife": i_sword("wooden"),
    }
    tints = {"wolf_pelt_armor": F("9a9590"), "boar_hide_armor": F("6a4a34"), "bear_hide_armor": F("3a3430"),
             "scale_armor": F("e05a20"), "monkey_vest": F("8a5e3a"), "werewolf_armor": F("6a5a4a"), "bark_armor": F("5a7a3a"),
             "rotten_flesh": F("7a9a5a"), "wolf_fang_knife": F("e8e0d0"), "chief_saber": F("c8c8d8"),
             "ice_crystal": F("a0e0ff"), "frost_pelt_armor": F("c8dcf4"), "polar_bear_armor": F("f0f0ea"), "yeti_hide_armor": F("b8cce0"),
             "frostbite_sword": F("a8d8ff"), "glacier_spear": F("a0d0f0"), "frostbrand": F("70b0ff"),
             "frost_axe": F("a8d0f0"), "icicle_dagger": F("c8ecff"), "horn_knife": F("6a5a48"),
             "linen_wraps": F("e0d4b0"), "scarab_armor": F("3a7a6a"), "rhino_hide_armor": F("9a9088"), "nomad_robes": F("d8c8a0"),
             "scimitar": F("e8e0c8"), "scorpion_pike": F("c09050"), "desert_cleaver": F("d8c8a0"), "stinger_dagger": F("c09050"),
             "sunblade": F("ffd860"), "jackal_knife": F("e8d8b0"),
             "widow_silk": F("ff6080"), "jungle_vine": F("4a8a3a"), "jade": F("40c070"), "croc_scale_armor": F("4a6a3a"),
             "jaguar_hide_armor": F("d8a040"), "silverback_armor": F("8a8a90"), "jungle_machete": F("c8d0c0"), "croc_tooth_spear": F("a0b070"),
             "tribal_axe": F("8a6a3a"), "jade_blade": F("50e090"), "fang_knife": F("e8e0d0")}
    for name, img in drops.items():
        if name in tints:
            img = tint(img, tints[name])
        items[name] = x2(img)
    items.update({
        "wooden_shield": x2(i_shield(hexc("a87444"), hexc("6b4423"))), "hide_shield": x2(i_shield(hexc("6a4a34"), hexc("3a2a1e"))),
        "copper_shield": x2(i_shield(hexc("d27d46"), hexc("9a5428"))), "iron_shield": x2(i_shield(hexc("b8b8c0"), hexc("7c7c86"))),
        "spiked_shield": x2(i_shield(hexc("a87444"), hexc("6b4423"), True)), "battle_axe": x2(i_axe("iron")),
        "iron_spear": x2(tint(i_spear(), hexc("c8c8d0"))),
    })
    SK = {"sword": hexc("bfccf2"), "spear": hexc("f2d880"), "club": hexc("bf8c59"), "axe": hexc("e67359"), "dagger": hexc("99e699"), "shield": hexc("8cb3ff")}
    skills = {
        "cleave": ("sword", "arc"), "lunge": ("sword", "dash"), "parry": ("sword", "stance"), "whirlwind": ("sword", "around"), "finishing_blow": ("sword", "arc"),
        "thrust": ("spear", "line"), "vault": ("spear", "vault"), "sweep": ("spear", "around"), "brace": ("spear", "stance"), "javelin": ("spear", "throw"),
        "smash": ("club", "arc"), "shockwave": ("club", "line"), "wall_breaker": ("club", "arc"), "earthquake": ("club", "around"), "launch": ("club", "launch"),
        "chop": ("axe", "arc"), "hurl_axe": ("axe", "throw"), "berserk": ("axe", "stance"), "rend": ("axe", "arc"), "timber": ("axe", "arc"),
        "flurry": ("dagger", "multi"), "shadow_step": ("dagger", "blink"), "throwing_knife": ("dagger", "throw"), "evasion": ("dagger", "stance"), "backstab": ("dagger", "arc"),
        "block": ("shield", "stance"), "shield_bash": ("shield", "dash"), "shield_wall": ("shield", "stance"), "reflect": ("shield", "stance"), "charge": ("shield", "dash"),
    }
    SK.update({"shortbow": hexc("99e680"), "longbow": hexc("f2cc73"), "crossbow": hexc("bfbfd9"), "sling": hexc("bfa680"),
               "knife": hexc("e68c80"), "quiver": hexc("ff8c4d")})
    skills.update({
        "quickdraw": ("shortbow", "multi"), "rolling_shot": ("shortbow", "dash"), "scatter_shot": ("shortbow", "throw"), "crippling_shot": ("shortbow", "line"), "barrage": ("shortbow", "stance"),
        "power_shot": ("longbow", "line"), "arrow_rain": ("longbow", "around"), "pinning_shot": ("longbow", "throw"), "eagle_eye": ("longbow", "stance"), "heartseeker": ("longbow", "line"),
        "heavy_bolt": ("crossbow", "throw"), "explosive_bolt": ("crossbow", "around"), "bolt_volley": ("crossbow", "multi"), "armor_breaker": ("crossbow", "line"), "grapple_bolt": ("crossbow", "dash"),
        "skipping_stone": ("sling", "multi"), "concussion_stone": ("sling", "throw"), "pebble_spray": ("sling", "arc"), "boulder_toss": ("sling", "launch"), "hailstorm": ("sling", "around"),
        "slash": ("knife", "arc"), "kick_back": ("knife", "dash"), "gut": ("knife", "arc"), "hamstring": ("knife", "arc"), "flip_strike": ("knife", "blink"),
        "fire_arrow": ("quiver", "around"), "poison_arrow": ("quiver", "throw"), "frost_arrow": ("quiver", "around"), "net_arrow": ("quiver", "stance"), "tracer_arrow": ("quiver", "line"),
    })
    SK.update({"staff": hexc("8ca6ff"), "wand": hexc("d999ff"), "scepter": hexc("ffd973"),
               "ritual": hexc("d94066"), "runes": hexc("73e6f2"), "tome": hexc("99ffa6")})
    skills.update({
        "arcane_burst": ("staff", "around"), "force_wave": ("staff", "arc"), "frost_nova": ("staff", "around"), "arcane_orb": ("staff", "throw"), "arcane_comet": ("staff", "launch"),
        "magic_missiles": ("wand", "multi"), "chain_spark": ("wand", "throw"), "blink": ("wand", "blink"), "disintegrate": ("wand", "line"), "spellstorm": ("wand", "stance"),
        "arcane_slash": ("scepter", "arc"), "power_strike": ("scepter", "arc"), "spell_shield": ("scepter", "stance"), "blink_strike": ("scepter", "blink"), "arcane_shockwave": ("scepter", "around"),
        "siphon": ("ritual", "arc"), "hex": ("ritual", "throw"), "blood_pact": ("ritual", "stance"), "soul_rend": ("ritual", "arc"), "sacrifice": ("ritual", "around"),
        "explosive_rune": ("runes", "around"), "frost_rune": ("runes", "around"), "rune_trap": ("runes", "stance"), "rune_ward": ("runes", "stance"), "rune_storm": ("runes", "multi"),
        "mana_shield": ("tome", "stance"), "mend": ("tome", "passive"), "bind": ("tome", "throw"), "arcane_surge": ("tome", "stance"), "mass_bind": ("tome", "around"),
    })
    SK.update({"claws": hexc("8ce659"), "glaive": hexc("66d9ff"), "blaster": hexc("ff7399"),
               "psi": hexc("bf99ff"), "lash": hexc("f266cc"), "carapace": hexc("99bf73")})
    skills.update({
        "lacerate": ("claws", "multi"), "pounce": ("claws", "dash"), "gut_rip": ("claws", "arc"), "feral_frenzy": ("claws", "around"),
        "plasma_sweep": ("glaive", "arc"), "glaive_throw": ("glaive", "throw"), "impale": ("glaive", "line"), "plasma_cyclone": ("glaive", "around"),
        "charged_shot": ("blaster", "throw"), "scatter_blast": ("blaster", "multi"), "overcharge_beam": ("blaster", "line"), "plasma_grenade": ("blaster", "launch"),
        "mind_spike": ("psi", "throw"), "psi_wave": ("psi", "around"), "psychic_crush": ("psi", "launch"), "phase_step": ("psi", "blink"),
        "tendril_whip": ("lash", "line"), "ink_spit": ("lash", "throw"), "constrict": ("lash", "arc"), "thousand_lashes": ("lash", "multi"),
        "harden": ("carapace", "stance"), "spike_burst": ("carapace", "around"), "shell_charge": ("carapace", "dash"), "chitin_fortress": ("carapace", "stance"),
    })
    SK.update({"blade": hexc("8cf2ff"), "fist": hexc("ffa64d"), "rifle": hexc("99bfff"),
               "smg": hexc("ffe666"), "launcher": hexc("ff7359"), "shield_gen": hexc("73d9ff")})
    skills.update({
        "mono_slash": ("blade", "arc"), "dash_cut": ("blade", "dash"), "precision_strike": ("blade", "arc"), "blade_storm": ("blade", "multi"),
        "piston_punch": ("fist", "arc"), "ground_pound": ("fist", "around"), "rocket_dash": ("fist", "dash"), "seismic_slam": ("fist", "line"),
        "rail_shot": ("rifle", "line"), "suppressing_fire": ("rifle", "multi"), "concussive_round": ("rifle", "throw"), "overcharged_rail": ("rifle", "launch"),
        "burst_fire": ("smg", "multi"), "pulse_spray": ("smg", "arc"), "rolling_burst": ("smg", "dash"), "suppression_field": ("smg", "around"),
        "rocket": ("launcher", "throw"), "cluster_rocket": ("launcher", "multi"), "napalm_strike": ("launcher", "launch"), "micro_missiles": ("launcher", "around"),
        "energy_barrier": ("shield_gen", "stance"), "pulse_wave": ("shield_gen", "around"), "overshield": ("shield_gen", "stance"), "deflector_dome": ("shield_gen", "stance"),
    })
    SK.update({"carbine": hexc("f25a4d"), "shotgun": hexc("e6b373"), "minigun": hexc("cccfd9"),
               "flamer": hexc("ff8c26"), "riot_shield": hexc("8099bf"),
               "drone": hexc("80e6ff"), "robot": hexc("f2cc4d"), "aircraft": hexc("b3e680")})
    skills.update({
        "blaster_burst": ("carbine", "multi"), "stun_round": ("carbine", "throw"), "piercing_bolt": ("carbine", "line"), "carbine_barrage": ("carbine", "around"),
        "buckshot": ("shotgun", "arc"), "slug": ("shotgun", "throw"), "dragon_breath": ("shotgun", "arc"), "double_barrel": ("shotgun", "multi"),
        "spin_up": ("minigun", "stance"), "bullet_hose": ("minigun", "multi"), "suppress": ("minigun", "arc"), "lead_wall": ("minigun", "around"),
        "flame_burst": ("flamer", "arc"), "fire_wall": ("flamer", "line"), "napalm_lob": ("flamer", "launch"), "inferno": ("flamer", "around"),
        "drone_laser": ("drone", "line"), "drone_shield": ("drone", "stance"), "missile_pods": ("drone", "multi"), "drone_overload": ("drone", "around"),
        "robot_smash": ("robot", "around"), "robot_taunt": ("robot", "stance"), "rocket_fists": ("robot", "throw"), "robot_overdrive": ("robot", "passive"),
        "strafing_run": ("aircraft", "line"), "carpet_bomb": ("aircraft", "multi"), "napalm_drop": ("aircraft", "launch"), "airstrike": ("aircraft", "around"),
        "riot_block": ("riot_shield", "stance"), "riot_bash": ("riot_shield", "arc"), "riot_charge": ("riot_shield", "dash"), "phalanx": ("riot_shield", "stance"),
    })
    for cls in SK:
        skills["passive_" + cls] = (cls, "passive")
    OC = {"bastion": hexc("8cb8ff"), "blood": hexc("ff4d59"), "constellation": hexc("b3bfff"),
          "sylph": hexc("8cf2bf"), "outrider": hexc("f2b366"), "trickster": hexc("b373f2"),
          "necromancer": hexc("8ce68c"), "fire": hexc("ff8033"), "water": hexc("59a6ff"), "air": hexc("bfffe6"), "chronomancer": hexc("ffd966"),
          "reptilian": hexc("73d959"), "grey": hexc("b3d9f2"), "cephalid": hexc("d959bf"),
          "juggernaut": hexc("f29940"), "infiltrator": hexc("8c73f2"), "exterminator": hexc("f23333"),
          "engineer": hexc("f2cc4d"), "trooper": hexc("e6e6f2"), "soldier": hexc("8cbf59")}
    ults = {"rampart": ("bastion", "stance"), "retribution": ("bastion", "around"), "citadel": ("bastion", "stance"),
            "bloodletting": ("blood", "multi"), "exsanguinate": ("blood", "around"), "crimson_avatar": ("blood", "passive"),
            "call_the_hunt": ("constellation", "throw"), "starbound_blade": ("constellation", "arc"), "supernova": ("constellation", "passive"),
            "cyclone": ("sylph", "around"), "fairy_court": ("sylph", "stance"), "wrath_sky_god": ("sylph", "passive"),
            "trample": ("outrider", "dash"), "nightmare_steed": ("outrider", "blink"), "dragon_rider": ("outrider", "passive"),
            "puppet_show": ("trickster", "multi"), "mirage_snare": ("trickster", "throw"), "phantom_titan": ("trickster", "passive"),
            "raise_dead": ("necromancer", "multi"), "greater_raise_dead": ("necromancer", "multi"), "lord_of_bones": ("necromancer", "around"), "army_of_the_dead": ("necromancer", "passive"),
            "element_1": ("fire", "passive"), "element_2": ("water", "passive"), "element_3": ("air", "passive"),
            "fireball": ("fire", "throw"), "meteor": ("fire", "launch"), "phoenix_form": ("fire", "passive"),
            "tidal_wave": ("water", "line"), "maelstrom": ("water", "around"), "deluge": ("water", "passive"),
            "wind_blades": ("air", "multi"), "thunderstorm": ("air", "around"), "hurricane": ("air", "passive"),
            "rewind": ("chronomancer", "blink"), "time_bubble": ("chronomancer", "around"), "time_stop": ("chronomancer", "passive"),
            "primal_roar": ("reptilian", "around"), "savage_pounce": ("reptilian", "dash"), "titan_form": ("reptilian", "passive"),
            "paralysis_shot": ("grey", "throw"), "psychic_storm": ("grey", "around"), "mothership": ("grey", "passive"),
            "ink_storm": ("cephalid", "around"), "kraken_grasp": ("cephalid", "launch"), "leviathan": ("cephalid", "passive"),
            "missile_barrage": ("juggernaut", "launch"), "siege_mode": ("juggernaut", "stance"), "titan_mech": ("juggernaut", "passive"),
            "cloak": ("infiltrator", "blink"), "system_hack": ("infiltrator", "around"), "assassination_protocol": ("infiltrator", "passive"),
            "turret_mode": ("exterminator", "multi"), "overkill": ("exterminator", "multi"), "total_annihilation": ("exterminator", "passive"),
            "deploy_sentry": ("engineer", "stance"), "titan_bot": ("engineer", "launch"), "robot_army": ("engineer", "passive"),
            "suppressive_volley": ("trooper", "around"), "drop_pod": ("trooper", "launch"), "legion_assault": ("trooper", "passive"),
            "lead_storm": ("soldier", "multi"), "grenade_spam": ("soldier", "throw"), "doomsday_cannon": ("soldier", "passive")}
    for uid, (o, glyph) in ults.items():
        img = skill_icon(OC[o], glyph)
        for i in range(32):  # golden frame marks an ultimate
            for (x, y) in ((i, 0), (i, 1), (i, 30), (i, 31), (0, i), (1, i), (30, i), (31, i)):
                img.putpixel((x, y), hexc("ffd24d"))
        os.makedirs(os.path.join(ASSETS, "skills"), exist_ok=True)
        img.save(os.path.join(ASSETS, "skills", uid + ".png"))
    os.makedirs(os.path.join(ASSETS, "skills"), exist_ok=True)
    for sid, (cls, glyph) in skills.items():
        skill_icon(SK[cls], glyph).save(os.path.join(ASSETS, "skills", sid + ".png"))
    def flask(col):
        return x2(i_vial(col))

    def bomb(col):
        img = i_bomb()
        blob(img, 8, 10, 3, 3, col, light=0.4)
        return x2(img)

    def glider():
        img = new(16)
        for y in range(4, 10):
            w = (y - 3) * 2
            rect(img, 8 - w // 2 - 2, y, 8 + w // 2 + 1, y, hexc("a0622e"))
        rect(img, 7, 3, 8, 14, hexc("6b4423"))
        return x2(img)

    def hook():
        img = new(16)
        for t in range(10):
            put(img, 2 + t // 2, 14 - t, hexc("a07850"))
        for t in range(6):
            put(img, 7 + t // 2, 4 + t // 3, hexc("f0e8d8")); put(img, 10 - t // 3, 4 + t // 2, hexc("f0e8d8"))
        return x2(img)

    items.update({
        "alchemy_table": fit32(obj_imgs["alchemy_table"]),
        "swiftness_potion": flask(hexc("60e0a0")), "strength_potion": flask(hexc("e06030")), "stoneskin_potion": flask(hexc("9a9aa2")),
        "night_eye_potion": flask(hexc("f0d040")), "unicorn_elixir": flask(hexc("ffb0e0")), "brain_tonic": flask(hexc("e898a8")),
        "fire_bomb": bomb(hexc("ff6020")), "poison_flask": bomb(hexc("8a40c0")),
        "glider": glider(), "grappling_hook": hook(), "climbing_claws": x2(i_claw(hexc("8a7a6a"))),
        "digging_claws": x2(i_claw(hexc("6a5a4a"))), "darts": x2(i_quill()), "lucky_charm": x2(i_tail(hexc("d8702a"), hexc("f0c840"))),
        "bone_armor": x2(tint(i_armor("iron"), hexc("ece4d2"))), "spiked_armor": x2(tint(i_armor("leather"), hexc("8a7a6a"))),
        "unicorn_lance": x2(tint(i_spear(), hexc("f0d060"))), "werewolf_claws": x2(i_claw(hexc("2a2420"))),
        "dire_fang_blade": x2(tint(i_sword("iron"), hexc("b0a8c0"))), "heartwood_maul": x2(i_club(hexc("c89040"), True, 1.5)),
        "heartwood_shield": x2(i_shield(hexc("5a7a3a"), hexc("c89040"))),
    })
    items.update(dungeon_icons(obj_imgs))
    items.update(archer_icons(obj_imgs))
    items.update(mage_icons())
    items.update(alien_icons())
    items.update(scifi_gear_icons(items, obj_imgs))
    items.update(android_icons())
    items.update(human_icons())
    items["core"] = fit32(obj_imgs["core"])
    items["scrap_metal"] = fit32(obj_imgs["scrap_pile"])
    items["circuit_board"] = x2(i_page(hexc("30a060")))
    items["glow_spore"] = x2(i_drop(hexc("70f0e0")))
    items["bio_gel"] = x2(i_drop(hexc("80d070")))
    items["xeno_crystal"] = fit32(obj_imgs["xeno_crystal"])
    items["alien_alloy"] = fit32(obj_imgs["ufo_hull"])
    items["ufo_core"] = x2(i_chunk(hexc("2a3a34"), (hexc("60ff90"), hexc("e0fff0"))))
    items["alloy_plate"] = x2(tint(i_armor("iron"), hexc("b8c8d0")))
    items["saucer_core"] = x2(i_ring(hexc("60ff90"), hexc("b8c0c8")))
    items["power_cell"] = x2(i_chunk(hexc("3a3e46"), (hexc("40e0ff"), hexc("a0f8ff"))))
    items["servo_motor"] = x2(i_chunk(hexc("8a8e96"), (hexc("c08030"), hexc("e0e4ea"))))
    items["synth_fiber"] = x2(i_pelt(hexc("8a96a8")))
    items["android_core"] = x2(i_chunk(hexc("2a2e36"), (hexc("40c0ff"), hexc("ffffff"))))
    items["warden_core"] = x2(i_chunk(hexc("3a2a1e"), (hexc("ff4020"), hexc("ffd040"))))
    items["stim_pack"] = tint(x2(i_potion()), hexc("60ff90"))
    items["chitin_plate"] = x2(i_scale(hexc("7a6a2a")))
    items["acid_gland"] = x2(i_drop(hexc("c0ff40")))
    items["xeno_hide"] = x2(i_pelt(hexc("7a5aa0")))
    items["psi_membrane"] = x2(i_scale(hexc("c090ff")))
    items["spore_sac"] = x2(i_drop(hexc("b070e0")))
    items["queen_jelly"] = x2(i_drop(hexc("ffe060")))
    for name in ("arrow_tower", "ballista", "stone_thrower", "flame_brazier", "tar_pit", "watch_bell", "palisade",
                 "iron_wall", "iron_door", "frost_tower", "venom_tower", "storm_spire", "mending_totem",
                 "blast_mine", "bear_trap", "fire_grate"):
        items[name] = fit32(obj_imgs[name])
    for name in ("slime_trap", "spike_trap", "tripwire", "web_trap", "barricade", "bone_lure", "coin_lure", "meat_bait"):
        items[name] = fit32(obj_imgs[name])
    for name in ("wood_wall", "stone_wall", "door", "workbench", "furnace", "anvil", "campfire", "torch"):
        items[name] = fit32(obj_imgs[name])
    for app, base in [("apprentice_sword", "wooden_sword"), ("apprentice_spear", "copper_spear"), ("apprentice_club", "bone_club"), ("apprentice_axe", "copper_axe"), ("apprentice_dagger", "copper_dagger"), ("apprentice_shield", "wooden_shield"), ("apprentice_shortbow", "wooden_shortbow"), ("apprentice_longbow", "longbow"), ("apprentice_crossbow", "bone_crossbow"), ("apprentice_sling", "sling"), ("apprentice_knife", "hunting_knife"), ("apprentice_quiver", "leather_quiver"), ("apprentice_scepter", "copper_scepter"), ("apprentice_ritual_dagger", "bone_ritual_dagger"), ("apprentice_runes", "carved_runes"), ("apprentice_tome", "worn_tome")]:
        items[app] = tint_icon(items[base], 1.18)   # starting weapons: a lighter copy of the basic one
    for name, img in items.items():
        img.save(os.path.join(ITEMS, name + ".png"))

    os.makedirs(os.path.join(ASSETS, "abilities"), exist_ok=True)
    for k in ("bolt", "whirl", "dash", "meteor"):
        ab_icon(k).save(os.path.join(ASSETS, "abilities", k + ".png"))

    target, hover = ui_marks()
    target.save(os.path.join(ASSETS, "target.png"))
    hover.save(os.path.join(ASSETS, "hover.png"))

    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        parts = [ground, objects] + list(sheets.values()) + list(items.values())
        S = 2
        W = 1400
        x = y = row_h = 0
        placed = []
        for im in parts:
            w, h = im.width * S, im.height * S
            if x + w > W:
                x = 0; y += row_h + 6; row_h = 0
            placed.append((im, x, y)); x += w + 6; row_h = max(row_h, h)
        prev = Image.new("RGBA", (W, y + row_h + 6), (70, 100, 70, 255))
        for im, px, py in placed:
            prev.alpha_composite(im.resize((im.width * S, im.height * S), Image.NEAREST), (px, py))
        prev.save(out)
    print("art generated: %d ground, %d objects, %d creatures, %d items" % (len(GROUND), len(OBJECTS), len(sheets), len(items)))


if __name__ == "__main__":
    main()
