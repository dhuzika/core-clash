#!/usr/bin/env python3
"""Art pass 2: nicer ground and redrawn sprites, painted INTO the committed atlases.

    python3 tools/art_v2.py
    godot --headless --path . --import

Unlike gen_art.py (one shared random stream: adding anything reshuffles every image), each
sprite here gets its own random seed from its name, so re-running only changes what you edit.
Only the images listed below are replaced; everything else in the atlases is left untouched.

  ground.png        natural grounds get new textures (4 variants that tile with each other)
  ground_edges.png  12 columns per ground: N S E W, inner corners NE NW SE SW, then rounded
                    OUTER corners NE NW SE SW (world.gd draws those when both sides are the
                    same higher ground), each with a dark lip and a soft shadow
"""
import colorsys
import math
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art as G  # noqa: E402  (names / atlas order only: nothing is regenerated)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets")
GROUND_NAMES = [n for n, _ in G.GROUND]
OBJECT_NAMES = [n for n, _ in G.OBJECTS]


def rng(name):
    return random.Random(sum((i + 1) * ord(ch) for i, ch in enumerate(name)) * 7919 + len(name))


# ================================================================= colour
def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def ramp(base, n=6, spread=0.5, hue_shift=0.06):
    """Pixel-art colour ramp around `base`: darks lean cool, lights lean warm."""
    r, g, b = [c / 255 for c in base[:3]]
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    out = []
    for i in range(n):
        t = i / (n - 1) - 0.5                       # -0.5 .. 0.5
        hh = (h - t * hue_shift) % 1.0               # dark -> towards blue, light -> towards yellow
        ll = min(0.95, max(0.04, l * (1 + t * spread * 1.6)))
        ss = min(1.0, max(0.0, s * (1.0 - abs(t) * 0.25)))
        rr, gg, bb = colorsys.hls_to_rgb(hh, ll, ss)
        out.append((int(rr * 255), int(gg * 255), int(bb * 255), 255))
    return out


def mean_color(img):
    px = [img.getpixel((x, y)) for y in range(img.height) for x in range(img.width) if img.getpixel((x, y))[3] > 0]
    n = max(1, len(px))
    return (sum(p[0] for p in px) // n, sum(p[1] for p in px) // n, sum(p[2] for p in px) // n, 255)


def shade(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))), max(0, min(255, int(c[2] * f))), c[3])


def blend(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(4))


# ================================================================= tileable noise (period 32)
def value_noise(seed, cells):
    """Smooth noise on a 32x32 torus with `cells` lattice cells per side."""
    r = random.Random(seed)
    lat = [[r.random() for _ in range(cells)] for _ in range(cells)]

    def f(x, y):
        gx, gy = x / 32 * cells, y / 32 * cells
        x0, y0 = int(gx) % cells, int(gy) % cells
        x1, y1 = (x0 + 1) % cells, (y0 + 1) % cells
        tx, ty = gx - int(gx), gy - int(gy)
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = lat[y0][x0] * (1 - tx) + lat[y0][x1] * tx
        b = lat[y1][x0] * (1 - tx) + lat[y1][x1] * tx
        return a * (1 - ty) + b * ty
    return f




def field(seed):
    """Shared by all 4 variants of a ground, so neighbouring tiles always line up."""
    a, b = value_noise(seed, 4), value_noise(seed + 1, 8)
    return lambda x, y: a(x, y) * 0.65 + b(x, y) * 0.35


# ================================================================= ground painters
def organic(name, pal, kind, var, density=1.0, accents=None):
    """pal: dark..light ramp. kind: grass / soil / sand / snow / ash."""
    img = Image.new("RGBA", (32, 32))
    seed = rng(name).randrange(1 << 20)
    fld = field(seed)
    hi = value_noise(seed + 7, 16)                      # fine grain, also shared by the variants
    r = rng(name + str(var))
    mid = len(pal) // 2
    for y in range(32):
        for x in range(32):
            v = fld(x, y)                               # 0..1 soft patches
            d = hi(x, y) - 0.5
            lvl = (v - 0.5) * 1.6 + d * 1.1 + r.uniform(-0.18, 0.18)
            i = max(mid - 1, min(mid + 1, mid - 1 + int(round(lvl + 1.0))))
            img.putpixel((x, y), pal[i])
    px = img.load()

    def put(x, y, c):
        if 1 <= x <= 30 and 1 <= y <= 30:           # keep seams clean
            px[x, y] = c

    if kind == "grass":
        for _ in range(int(22 * density)):          # blade tufts: dark stems, light tip
            x, y = r.randrange(2, 30), r.randrange(3, 30)
            h = r.choice((2, 2, 3))
            lean = r.choice((-1, 0, 0, 1))
            for k in range(h):
                put(x + (lean if k == h - 1 else 0), y - k, pal[1] if k < h - 1 else pal[-1])
            if r.random() < 0.5:
                put(x + 1, y, pal[1]); put(x + 1, y - 1, pal[-1])
        for _ in range(int(3 * density)):
            put(r.randrange(2, 30), r.randrange(2, 30), pal[-1])
    elif kind in ("soil", "sand", "ash"):
        n = {"soil": 9, "sand": 6, "ash": 7}[kind]
        for _ in range(int(n * density)):           # pebbles: light top, dark bottom
            x, y = r.randrange(2, 29), r.randrange(2, 29)
            w = r.choice((1, 2, 2, 3))
            for k in range(w):
                put(x + k, y, pal[-1] if kind != "ash" else pal[-2])
                put(x + k, y + 1, pal[0])
        if kind == "soil":
            for _ in range(3):                      # little cracks
                x, y = r.randrange(3, 28), r.randrange(3, 28)
                for k in range(r.randint(2, 4)):
                    put(x + k, y + r.choice((0, 0, 1)), pal[0])
        if kind == "sand":
            for _ in range(2):                      # wind ripples
                x, y = r.randrange(2, 20), r.randrange(4, 28)
                for k in range(r.randint(5, 9)):
                    put(x + k, y + (1 if (k // 3) % 2 else 0), pal[mid - 1])
                    put(x + k, y - 1 + (1 if (k // 3) % 2 else 0), pal[-1])
    elif kind == "snow":
        for _ in range(int(8 * density)):
            x, y = r.randrange(2, 29), r.randrange(2, 29)
            for k in range(r.randint(2, 4)):
                put(x + k, y, pal[mid - 1])
            put(x, y - 1, pal[-1])
    for (col, n) in (accents or []):                # flowers, sparkles, glowing spores ...
        for _ in range(n):
            if r.random() < 0.55:
                continue
            x, y = r.randrange(3, 29), r.randrange(3, 29)
            put(x, y, col); put(x, y + 1, shade(col, 0.6))
    return img


GROUND_STYLE = {
    # name: (kind, base colour, extras)
    "grass": ("grass", hexc("4f9a3c"), {"density": 0.8, "accents": [(hexc("f4e46a"), 1), (hexc("f0f0ff"), 1)]}),
    "jungle_grass": ("grass", hexc("2f7a32"), {"density": 1.3, "accents": [(hexc("ff7a3a"), 1)]}),
    "dry_grass": ("grass", hexc("8a9a4c"), {"density": 0.8}),
    "xeno_moss": ("grass", hexc("5a3578"), {"accents": [(hexc("c070ff"), 2)]}),
    "dirt": ("soil", hexc("8a6142"), {}),
    "mud": ("soil", hexc("5a4a32"), {"density": 0.6}),
    "rust_dirt": ("soil", hexc("7a6050"), {}),
    "rock_ground": ("soil", hexc("8a8478"), {"density": 1.4}),
    "cave_floor": ("soil", hexc("493f37"), {}),
    "sand": ("sand", hexc("dcc58a"), {"accents": [(hexc("f8f0d8"), 1)]}),
    "desert_sand": ("sand", hexc("e6c47c"), {}),
    "grey_sand": ("sand", hexc("99958f"), {}),
    "snow": ("snow", hexc("e8f0f6"), {}),
    "ash": ("ash", hexc("4a4644"), {"accents": [(hexc("ff7a30"), 2)]}),
}


def build_ground():
    path = os.path.join(ASSETS, "ground.png")
    atlas = Image.open(path).convert("RGBA")
    for name, (kind, base, extra) in GROUND_STYLE.items():
        row = GROUND_NAMES.index(name)
        spread = {"snow": 0.14, "sand": 0.2, "grass": 0.36}.get(kind, 0.34)
        pal = ramp(base, 6, spread)
        for v in range(4):
            atlas.paste(organic(name, pal, kind, v, **extra), (v * 32, row * 32))
    atlas.save(path)
    return atlas


# ================================================================= edges
def wob_fn(seed, base=7.0):
    """Edge depth along a side: smooth, and equal to `base` at both ends so tiles join."""
    r = random.Random(seed)
    a1, a2, p = r.uniform(1.2, 2.0), r.uniform(0.5, 1.0), r.uniform(0, math.tau)
    return lambda t: base + a1 * math.sin(math.pi * t / 32) * math.sin(2 * math.pi * t / 32 * 1.5 + p) \
        + a2 * math.sin(4 * math.pi * t / 32)


R_OUT = 15.0   # radius of the rounded outer corner (in pixels)


def edge_cover(kind, x, y, wob):
    """How far inside the spilled shape pixel (x, y) is (> 0 = covered)."""
    px, py = x + 0.5, y + 0.5
    if kind == "N": return wob(px) - py
    if kind == "S": return wob(px) - (32 - py)
    if kind == "W": return wob(py) - px
    if kind == "E": return wob(py) - (32 - px)
    cx = 0.0 if "W" in kind else 32.0
    cy = 0.0 if "N" in kind else 32.0
    if kind.endswith("o"):     # outer corner: both sides covered, the inner corner rounded off
        sx = 1 if cx == 0 else -1
        sy = 1 if cy == 0 else -1
        lx, ly = (px - cx) * sx, (py - cy) * sy   # distance from the corner along each side
        w = wob(0)
        if lx > R_OUT or ly > R_OUT:
            return -9.0
        dist = math.hypot(R_OUT - lx, R_OUT - ly)
        return dist - (R_OUT - w)
    return wob(0) + 1 - math.hypot(px - cx, py - cy)     # inner corner: a small quarter disc


EDGE_KINDS = ("N", "S", "E", "W", "NE", "NW", "SE", "SW", "NEo", "NWo", "SEo", "SWo")


def build_edges(ground):
    path = os.path.join(ASSETS, "ground_edges.png")
    edges = Image.new("RGBA", (32 * len(EDGE_KINDS), ground.height // 32 * 32))
    wob = wob_fn(99)
    for row in range(ground.height // 32):
        tex = ground.crop((0, row * 32, 32, row * 32 + 32))
        if tex.getbbox() is None:
            continue
        lip = ramp(mean_color(tex), 6, 0.5)[0]
        for col, kind in enumerate(EDGE_KINDS):
            tile = Image.new("RGBA", (32, 32))
            for y in range(32):
                for x in range(32):
                    c = edge_cover(kind, x, y, wob)
                    if c > 1.0:
                        tile.putpixel((x, y), tex.getpixel((x, y)))
                    elif c > 0.0:
                        tile.putpixel((x, y), blend(tex.getpixel((x, y)), lip, 0.55))   # the dark lip
                    elif c > -2.0:
                        tile.putpixel((x, y), (0, 0, 0, 46 if c > -1.0 else 22))       # soft shadow below it
            edges.paste(tile, (col * 32, row * 32))
    edges.save(path)



# ================================================================= sprite toolkit
LIGHT = (-0.55, -0.65, 0.52)            # from the top-left, a bit in front
_ll = math.sqrt(sum(c * c for c in LIGHT))
LIGHT = tuple(c / _ll for c in LIGHT)


def new(w=64, h=None):
    return Image.new("RGBA", (w, h or w), (0, 0, 0, 0))


def noise2(seed, cells, size=64):
    """Smooth (non-tiling) noise over a size x size sprite."""
    r = random.Random(seed)
    n = cells + 2
    lat = [[r.random() for _ in range(n)] for _ in range(n)]

    def f(x, y):
        gx, gy = max(0.0, x) / size * cells, max(0.0, y) / size * cells
        x0, y0 = min(int(gx), n - 2), min(int(gy), n - 2)
        tx, ty = gx - x0, gy - y0
        tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
        a = lat[y0][x0] * (1 - tx) + lat[y0][x0 + 1] * tx
        b = lat[y0 + 1][x0] * (1 - tx) + lat[y0 + 1][x0 + 1] * tx
        return a * (1 - ty) + b * ty
    return f


def pick(pal, v):
    """v in 0..1 -> a colour of the ramp."""
    return pal[max(0, min(len(pal) - 1, int(v * len(pal))))]


def sphere_light(nx, ny, nz):
    return max(0.0, nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2])


def canopy(img, clusters, pal, seed, bump=0.16, grain=0.22, holes=0.0):
    """Leafy crown: lumpy spheres painted back (top) to front (bottom), each lit from the top-left,
    with a dark rim where a front clump overlaps the one behind it."""
    r = random.Random(seed)
    nz = noise2(seed, 10)
    fine = noise2(seed + 3, 22)
    px = img.load()
    for (cx, cy, rad) in sorted(clusters, key=lambda c: c[1]):
        ph = r.uniform(0, math.tau)
        lumps = r.choice((5, 6, 7))

        def edge(a):
            return rad * (1 + bump * math.sin(lumps * a + ph) * 0.6 + bump * 0.4 * math.sin(lumps * 2.3 * a + ph * 2))
        for y in range(int(cy - rad * 1.3) - 2, int(cy + rad * 1.3) + 3):
            for x in range(int(cx - rad * 1.3) - 2, int(cx + rad * 1.3) + 3):
                if not (0 <= x < img.width and 0 <= y < img.height):
                    continue
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                d = math.hypot(dx, dy)
                e = edge(math.atan2(dy, dx))
                if d <= e:
                    if holes and fine(x, y) > 1 - holes and d > e * 0.55:
                        continue
                    k = min(0.999, d / e)
                    nx_, ny_ = dx / e, dy / e
                    nzz = math.sqrt(max(0.0, 1 - k * k))
                    lum = sphere_light(nx_, ny_, nzz)
                    lum += (nz(x, y) - 0.5) * grain + (fine(x, y) - 0.5) * grain * 1.2
                    lum = lum * 0.92 + 0.04
                    px[x, y] = pick(pal[1:], lum)
                elif d <= e + 1.4 and px[x, y][3] == 255:       # contact shadow on the clump behind
                    px[x, y] = pal[0]


def cylinder(img, x0, x1, y0, y1, pal, seed, lines=True, flare=0):
    """A trunk / post: shaded round, darker under the crown, roots flaring at the bottom."""
    r = random.Random(seed)
    px = img.load()
    for y in range(y0, y1 + 1):
        fl = int(flare * max(0, y - (y1 - 4)) / 4) if flare else 0
        a, b = x0 - fl, x1 + fl
        for x in range(a, b + 1):
            t = (x + 0.5 - a) / max(1, b - a + 1)        # 0 left .. 1 right
            v = 0.85 - t * 0.75 + (0.08 if 0.2 < t < 0.4 else 0)
            if lines and r.random() < 0.18:
                v -= 0.25
            if y < y0 + 3:
                v -= 0.25                                 # in the crown's shade
            px[x, y] = pick(pal, max(0, min(0.99, v)))


def outline(img, strength=0.45, skip_bottom=False):
    """Selective outline: every empty pixel touching the sprite gets a darker copy of its neighbour."""
    src = img.copy()
    s = src.load()
    d = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if s[x, y][3] != 0:
                continue
            best = None
            for ddx, ddy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                xx, yy = x + ddx, y + ddy
                if 0 <= xx < w and 0 <= yy < h and s[xx, yy][3] == 255:
                    c = s[xx, yy]
                    if best is None or sum(c[:3]) < sum(best[:3]):
                        best = c
            if best is not None:
                if skip_bottom and y >= h - 2:
                    continue
                d[x, y] = (int(best[0] * strength), int(best[1] * strength), int(best[2] * strength * 1.1) if best[2] * strength * 1.1 < 255 else 255, 255)


def ground_shadow(cx, cy, rx, ry, a=80):
    img = new()
    px = img.load()
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            k = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
            if k <= 1 and 0 <= x < 64 and 0 <= y < 64:
                px[x, y] = (10, 20, 10, int(a * (1.0 if k < 0.55 else 0.6)))
    return img


def compose(shadow, *layers):
    out = shadow.copy()
    for l in layers:
        out.alpha_composite(l)
    return out


# ================================================================= palettes
LEAF = [hexc(c) for c in ("16301e", "1f4a26", "2c6a2e", "3d8a36", "58a83e", "86c752", "b6e27a")]
LEAF_DARK = [hexc(c) for c in ("0f2a1e", "163d26", "1f5530", "2a6e38", "3a8a42", "5aa652", "8cc86e")]
LEAF_BIRCH = [hexc(c) for c in ("27401c", "3b6424", "56862e", "74a83a", "96c64a", "bce06a", "e0f4a0")]
LEAF_JUNGLE = [hexc(c) for c in ("0c2618", "123a20", "1a5228", "246c30", "33883a", "4ea648", "7cc864")]
PINE = [hexc(c) for c in ("0e2520", "16382c", "1f4e38", "2b6644", "3a8050", "56a062")]
SNOWPINE = PINE
BARK_P = [hexc(c) for c in ("2e1c12", "4a2e1a", "6b4423", "86592f", "a2733f")]
BARK_OLD = [hexc(c) for c in ("241810", "3c2a1a", "5a3e26", "735236", "8e6a48")]
BIRCH_P = [hexc(c) for c in ("6a6a66", "a8a69e", "d8d4c8", "eeeae0", "fbf8f0")]
STONE = [hexc(c) for c in ("2e2e34", "4a4a50", "66656a", "84827f", "a3a09a", "c4c0b6")]


# ================================================================= nature sprites
def s_tree(seed="tree", pal=LEAF, big=1.0):
    sh = ground_shadow(34, 58, 17 * big, 5)
    img = new()
    cylinder(img, 29, 35, 36, 59, BARK_P, seed, flare=2)
    canopy(img, [(21, 32, 10 * big), (43, 32, 10 * big), (32, 22, 15 * big), (24, 15, 9 * big), (40, 14, 9 * big), (32, 34, 9 * big)],
           pal, rng(seed).randrange(1 << 20))
    outline(img)
    return compose(sh, img)


def s_oak_small(seed="oak_small"):
    sh = ground_shadow(33, 58, 11, 3.5)
    img = new()
    cylinder(img, 30, 34, 44, 59, BARK_P, seed, flare=1)
    canopy(img, [(32, 36, 9), (25, 41, 6), (39, 41, 6), (32, 30, 7)], LEAF, rng(seed).randrange(1 << 20))
    outline(img)
    return compose(sh, img)


def s_birch(seed="birch"):
    sh = ground_shadow(33, 59, 12, 4)
    img = new()
    px = img.load()
    r = rng(seed)
    for y in range(24, 60):                                  # white bark, black marks
        mark = r.random() < 0.16
        for x in range(30, 35):
            v = 0.9 - (x - 30) * 0.17
            c = pick(BIRCH_P, v)
            if mark and x in (30 + y % 3, 31 + y % 3):
                c = hexc("2a2a2a")
            px[x, y] = c
    canopy(img, [(32, 17, 11), (24, 24, 7.5), (40, 23, 7.5), (32, 27, 7)], LEAF_BIRCH, r.randrange(1 << 20), bump=0.2)
    outline(img)
    return compose(sh, img)


def s_old_oak(seed="old_oak"):
    sh = ground_shadow(33, 59, 23, 5.5)
    img = new()
    px = img.load()
    r = rng(seed)
    for y in range(30, 60):                                  # thick, flared, mossy trunk
        w = 6 + max(0, y - 50) // 2
        for x in range(32 - w, 33 + w):
            t = (x - (32 - w)) / (2 * w)
            v = 0.85 - t * 0.75 + (r.random() - 0.5) * 0.25
            if (x * 3 + y) % 7 == 0:
                v -= 0.3
            px[x, y] = pick(BARK_OLD, max(0, min(0.99, v)))
            if t < 0.35 and r.random() < 0.18:
                px[x, y] = LEAF[3]
    canopy(img, [(13, 29, 12), (51, 29, 12), (32, 20, 19), (19, 12, 10), (45, 11, 10), (32, 7, 9), (32, 31, 11)],
           LEAF_DARK, r.randrange(1 << 20))
    outline(img)
    return compose(sh, img)


def s_jungle_tree(seed="jungle_tree"):
    sh = ground_shadow(33, 58, 18, 5)
    img = new()
    cylinder(img, 29, 35, 30, 59, BARK_OLD, seed, flare=3)
    px = img.load()
    for y in range(32, 58, 3):                               # hanging vines
        px[28, y] = LEAF_JUNGLE[3]; px[36, y + 1] = LEAF_JUNGLE[4]
    canopy(img, [(16, 24, 12), (48, 24, 12), (32, 16, 16), (32, 28, 10), (22, 10, 9), (42, 9, 9)],
           LEAF_JUNGLE, rng(seed).randrange(1 << 20), bump=0.22)
    outline(img)
    return compose(sh, img)


def pine_tiers(img, tiers, pal, seed, snow=False):
    """Stacked jagged cones: each tier lit on the left, its zig-zag hem shading the tier below."""
    r = random.Random(seed)
    px = img.load()
    for (top, bot, half) in tiers:
        for y in range(top, bot + 1):
            t = (y - top) / max(1, bot - top)
            w = half * t + 1
            for x in range(int(32 - w) - 1, int(32 + w) + 2):
                dx = (x + 0.5 - 32) / max(1.0, w)
                if abs(dx) > 1:
                    continue
                hem = bot - 2 + int(2 * abs(math.sin(x * 1.1 + top)))     # jagged bottom edge
                if y > hem:
                    continue
                v = 0.62 - dx * 0.38 - (0.2 if y > hem - 2 else 0) + (r.random() - 0.5) * 0.18
                v += (1 - t) * 0.12
                c = pick(pal, max(0, min(0.99, v)))
                if snow and (y < top + 2 + (1 - abs(dx)) * 3 or (y <= hem - 3 and y >= hem - 4 and dx < 0.4)) and r.random() < 0.85:
                    c = hexc("eef4fa") if dx < 0.3 else hexc("c4d4e2")
                px[x, y] = c


def s_pine(seed="pine", snow=False):
    sh = ground_shadow(33, 58, 13, 4.5)
    img = new()
    cylinder(img, 30, 34, 46, 59, BARK_P, seed, flare=1)
    pine_tiers(img, [(3, 20, 8), (12, 32, 12), (22, 44, 15), (32, 52, 17)], SNOWPINE if snow else PINE,
               rng(seed).randrange(1 << 20), snow)
    outline(img)
    return compose(sh, img)


def s_dead_tree(seed="dead_tree"):
    sh = ground_shadow(33, 58, 11, 3.5)
    img = new()
    px = img.load()
    cylinder(img, 30, 34, 24, 59, BARK_OLD, seed, flare=2)
    r = rng(seed)

    def branch(x, y, dx, dy, n, w):
        for i in range(n):
            x += dx; y += dy
            for k in range(w):
                xx, yy = int(x) + k, int(y)
                if 0 <= xx < 64 and 0 <= yy < 64:
                    px[xx, yy] = BARK_OLD[2 if k == 0 else 1]
            if r.random() < 0.25:
                dx += r.uniform(-0.3, 0.3)
    branch(32, 30, -0.9, -0.8, 12, 2); branch(32, 34, 0.9, -0.7, 13, 2); branch(32, 26, 0.1, -1.0, 16, 2)
    branch(24, 22, -0.6, -1.0, 6, 1); branch(42, 25, 0.7, -0.9, 6, 1)
    outline(img)
    return compose(sh, img)


def s_palm(seed="palm"):
    sh = ground_shadow(36, 59, 12, 3.5)
    img = new()
    px = img.load()
    for i in range(36):                                      # leaning, ringed trunk
        y = 59 - i
        x0 = 32 + int(5 * math.sin(i / 36 * 1.6))
        for x in range(x0 - 2, x0 + 2):
            v = 0.8 - (x - x0 + 2) * 0.2 - (0.25 if i % 4 == 0 else 0)
            px[x, y] = pick(BARK_P[1:] + [hexc("c8a070")], max(0, min(0.99, v)))
    tx, ty = 32 + int(5 * math.sin(1.6)), 23
    pal = LEAF
    for ang, ln in ((-2.8, 17), (-2.2, 15), (-1.4, 12), (-0.7, 15), (-0.2, 17), (2.6, 13), (0.5, 13), (1.6, 8)):
        for i in range(ln):                                  # arching fronds with leaflets
            t = i / ln
            x = tx + math.cos(ang) * i
            y = ty + math.sin(ang) * i * 0.6 + (t * t) * 9
            for k in (-1, 0, 1):
                xx, yy = int(x), int(y + k * (1 - t) * 1.5)
                if 0 <= xx < 64 and 0 <= yy < 64:
                    px[xx, yy] = pal[5 if k < 0 else (4 if k == 0 else 2)]
    for (x, y) in ((tx - 1, ty + 1), (tx + 1, ty + 2), (tx, ty + 2)):
        px[x, y] = hexc("6a4a1a")                           # coconuts
    outline(img)
    return compose(sh, img)


def s_bush(seed="bush", berries=False):
    sh = ground_shadow(33, 58, 14, 4)
    img = new()
    canopy(img, [(25, 50, 8), (40, 50, 8), (32, 44, 10), (32, 52, 8)], LEAF, rng(seed).randrange(1 << 20))
    px = img.load()
    if berries:
        r = rng(seed + "b")
        for _ in range(11):
            x, y = r.randint(22, 42), r.randint(39, 55)
            if px[x, y][3] and px[x + 1, y + 1][3]:
                px[x, y] = hexc("ff8090"); px[x + 1, y] = hexc("d0283a")
                px[x, y + 1] = hexc("b01830"); px[x + 1, y + 1] = hexc("7a0c20")
    outline(img)
    return compose(sh, img)


def facet_rock(img, blobs, pal, seed, facets=9):
    """Chunky rock: an ellipse union cut into flat facets, each lit by its own tilted normal."""
    r = random.Random(seed)
    px = img.load()
    pts = []
    for (cx, cy, rx, ry) in blobs:
        for _ in range(max(3, facets // len(blobs))):
            a, k = r.uniform(0, math.tau), math.sqrt(r.random())
            pts.append((cx + math.cos(a) * rx * k * 0.85, cy + math.sin(a) * ry * k * 0.85, cx, cy, rx, ry))
    for y in range(64):
        for x in range(64):
            inside = None
            for (cx, cy, rx, ry) in blobs:
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1:
                    inside = True
            if not inside:
                continue
            best = min(pts, key=lambda p: (p[0] - x) ** 2 + (p[1] - y) ** 2)
            fx, fy, cx, cy, rx, ry = best
            nx, ny = (fx - cx) / rx, (fy - cy) / ry
            nz = math.sqrt(max(0.05, 1 - nx * nx - ny * ny))
            lum = 0.3 + 0.62 * sphere_light(nx, ny, nz) + (hash((int(fx), int(fy))) % 7 - 3) * 0.015
            if y > cy + ry * 0.6:
                lum -= 0.12                                  # the underside
            px[x, y] = pick(pal, lum)
    # crisp light edge between facets facing up
    src = img.copy().load()
    for y in range(1, 63):
        for x in range(1, 63):
            if src[x, y][3] and src[x, y - 1][3] and sum(src[x, y - 1][:3]) < sum(src[x, y][:3]) - 60 and r.random() < 0.6:
                px[x, y] = pal[-1]


def s_rock(seed="rock", ore=None, pal=STONE, blobs=None):
    sh = ground_shadow(33, 58, 15, 4)
    img = new()
    facet_rock(img, blobs or [(32, 49, 14, 10.5), (26, 44, 7, 6), (39, 47, 8, 7)], pal, rng(seed).randrange(1 << 20))
    px = img.load()
    if ore:
        r = rng(seed + "ore")
        for _ in range(8):                                   # nuggets: a lit pixel, a body, a dark base
            x, y = r.randint(21, 42), r.randint(41, 55)
            if all(px[x + dx, y + dy][3] for dx in (0, 1) for dy in (0, 1)):
                px[x, y] = ore[2]; px[x + 1, y] = ore[0]; px[x, y + 1] = ore[0]; px[x + 1, y + 1] = ore[1]
    outline(img)
    return compose(sh, img)


def s_boulder(seed="boulder"):
    sh = ground_shadow(33, 59, 21, 5)
    img = new()
    facet_rock(img, [(32, 46, 20, 14), (24, 38, 10, 8), (41, 41, 11, 9)], STONE, rng(seed).randrange(1 << 20), facets=14)
    outline(img)
    return compose(sh, img)


def s_rock_cluster(seed="rock_cluster"):
    sh = ground_shadow(33, 59, 17, 4)
    img = new()
    facet_rock(img, [(24, 52, 6, 5), (38, 50, 8, 6.5), (31, 56, 5, 4), (45, 56, 4, 3.5)], STONE, rng(seed).randrange(1 << 20), facets=12)
    outline(img)
    return compose(sh, img)


def s_mossy_rock(seed="mossy_rock"):
    sh = ground_shadow(33, 58, 15, 4)
    img = new()
    facet_rock(img, [(32, 49, 14, 10.5), (26, 44, 7, 6), (39, 47, 8, 7)], STONE, rng(seed).randrange(1 << 20))
    px = img.load()
    mz = noise2(rng(seed).randrange(1 << 20), 8)
    for y in range(64):
        for x in range(64):
            if px[x, y][3] and mz(x, y) > 0.58 and y < 50:      # moss on the upper side
                px[x, y] = LEAF[4] if (px[x, y - 1][3] == 0 or mz(x, y) > 0.66) else LEAF[3]
    outline(img)
    return compose(sh, img)


def s_stump(seed="stump"):
    sh = ground_shadow(33, 57, 10, 3)
    img = new()
    cylinder(img, 26, 38, 50, 58, BARK_P, seed, flare=1)
    px = img.load()
    for y in range(46, 53):                                  # cut top with rings
        for x in range(26, 39):
            k = ((x + 0.5 - 32.5) / 6.5) ** 2 + ((y + 0.5 - 49.5) / 3.2) ** 2
            if k <= 1:
                ring = int(math.sqrt(k) * 4)
                px[x, y] = [hexc("e0b880"), hexc("c79a62"), hexc("d8ac72"), hexc("b08050")][ring % 4]
    outline(img)
    return compose(sh, img)


def s_fallen_log(seed="fallen_log"):
    sh = ground_shadow(32, 59, 23, 3)
    img = new()
    px = img.load()
    r = rng(seed)
    for x in range(10, 53):
        for y in range(47, 57):
            t = (y - 47) / 9
            v = 0.9 - t * 0.8 + (r.random() - 0.5) * 0.15
            if (x * 5 + y * 3) % 13 == 0:
                v -= 0.3
            px[x, y] = pick(BARK_P, max(0, min(0.99, v)))
            if y < 49 and r.random() < 0.35:
                px[x, y] = LEAF[r.choice((3, 4))]
    for y in range(47, 57):                                  # cut end
        for x in range(51, 57):
            if ((x + 0.5 - 53.5) / 3) ** 2 + ((y + 0.5 - 52) / 5) ** 2 <= 1:
                px[x, y] = [hexc("e0b880"), hexc("c79a62"), hexc("b08050")][int(math.hypot(x - 53.5, (y - 52) * 0.6)) % 3]
    outline(img)
    return compose(sh, img)


def s_cactus(seed="cactus"):
    sh = ground_shadow(33, 59, 10, 3)
    img = new()
    px = img.load()
    G = [hexc(c) for c in ("1f4a26", "2e6a30", "3f8a3c", "58a848", "84c862")]

    def col(cx, y0, y1, w):
        for y in range(y0, y1 + 1):
            ww = w if y > y0 + 1 else w - 1
            for x in range(cx - ww, cx + ww + 1):
                t = (x - cx) / (ww + 0.5)
                v = 0.6 - t * 0.5 + (0.15 if y < y0 + 3 else 0)
                c = pick(G, max(0, min(0.99, v)))
                if (x - cx) % 3 == 0 and x != cx - ww:
                    c = G[max(0, G.index(c) - 1)]     # ribs
                px[x, y] = c
    col(32, 24, 59, 4)
    col(24, 34, 46, 2); col(40, 30, 42, 2)
    for x in range(25, 29):
        px[x, 46] = G[2]; px[x, 47] = G[1]
    for x in range(36, 40):
        px[x, 42] = G[2]; px[x, 43] = G[1]
    r = rng(seed)
    for _ in range(14):                                      # spines
        x, y = r.randint(27, 37), r.randint(26, 57)
        if px[x, y][3]:
            px[x, y] = hexc("f4f0d0")
    px[32, 23] = hexc("ff7ab0"); px[31, 23] = hexc("ffb0d0"); px[33, 23] = hexc("e04a90")
    outline(img)
    return compose(sh, img)


NATURE = {
    "tree": lambda: s_tree(),
    "oak_small": lambda: s_oak_small(),
    "birch": lambda: s_birch(),
    "old_oak": lambda: s_old_oak(),
    "jungle_tree": lambda: s_jungle_tree(),
    "pine": lambda: s_pine(),
    "snow_pine": lambda: s_pine("snow_pine", snow=True),
    "dead_tree": lambda: s_dead_tree(),
    "palm": lambda: s_palm(),
    "bush": lambda: s_bush("bush", True),
    "bush_empty": lambda: s_bush("bush", False),
    "rock": lambda: s_rock(),
    "copper_rock": lambda: s_rock("copper_rock", (hexc("d07a3a"), hexc("8a4420"), hexc("ffb070"))),
    "iron_rock": lambda: s_rock("iron_rock", (hexc("c09a88"), hexc("7a5a4a"), hexc("f0d8c8"))),
    "silver_rock": lambda: s_rock("silver_rock", (hexc("d8e0ea"), hexc("8a94a2"), hexc("ffffff"))),
    "gold_rock": lambda: s_rock("gold_rock", (hexc("f0c030"), hexc("a07010"), hexc("fff0a0"))),
    "coal_rock": lambda: s_rock("coal_rock", (hexc("26242a"), hexc("101014"), hexc("5a5a66"))),
    "gem_rock": lambda: s_rock("gem_rock", (hexc("b070ff"), hexc("6a30b0"), hexc("f0d0ff"))),
    "boulder": lambda: s_boulder(),
    "rock_cluster": lambda: s_rock_cluster(),
    "mossy_rock": lambda: s_mossy_rock(),
    "stump": lambda: s_stump(),
    "fallen_log": lambda: s_fallen_log(),
    "cactus": lambda: s_cactus(),
}


CREATURE_SRC = os.path.join(ROOT, "tools", "art_src", "creatures")   # the pre-pass sheets (pass reads these)


def sheet_pass(img):
    """Volume for flat sprites, frame by frame: lit top-left edges, shaded bottom-right edges,
    darker seams between different colours, then a selective outline."""
    w, h = img.size
    fw, fh = w // 3, h // 4
    out = img.copy()
    for fy in range(4):
        for fx in range(3):
            fr = img.crop((fx * fw, fy * fh, fx * fw + fw, fy * fh + fh))
            out.paste(frame_pass(fr), (fx * fw, fy * fh))
    return out


def frame_pass(fr):
    w, h = fr.size
    s = fr.load()
    solid = lambda x, y: 0 <= x < w and 0 <= y < h and s[x, y][3] >= 200
    res = fr.copy()
    d = res.load()
    for y in range(h):
        for x in range(w):
            if not solid(x, y):
                continue
            c = s[x, y]
            f = 1.0
            if not solid(x - 1, y) or not solid(x, y - 1):
                f = 1.16                                   # lit rim
            elif not solid(x + 1, y) or not solid(x, y + 1):
                f = 0.78                                   # shaded rim
            else:
                # seam: a much darker neighbour below / right -> this pixel is an edge of a shape
                for (xx, yy) in ((x + 1, y), (x, y + 1)):
                    n = s[xx, yy]
                    if abs(sum(n[:3]) - sum(c[:3])) > 150 and sum(n[:3]) < sum(c[:3]):
                        f = 0.88
            if f > 1:
                d[x, y] = (min(255, int(c[0] * f + 8)), min(255, int(c[1] * f + 8)), min(255, int(c[2] * f + 6)), c[3])
            elif f < 1:
                d[x, y] = (int(c[0] * f), int(c[1] * f), int(c[2] * f * 1.04), c[3])
    # selective outline onto empty / shadow pixels
    src = res.copy().load()
    for y in range(h):
        for x in range(w):
            if solid(x, y):
                continue
            best = None
            for (xx, yy) in ((x, y + 1), (x, y - 1), (x + 1, y), (x - 1, y)):
                if solid(xx, yy):
                    c = src[xx, yy]
                    if best is None or sum(c[:3]) < sum(best[:3]):
                        best = c
            if best is not None:
                d[x, y] = (int(best[0] * 0.38), int(best[1] * 0.38), min(255, int(best[2] * 0.45)), 255)
    return res


# ================================================================= new humanoid body
def _ell(img, cx, cy, rx, ry, col_fn):
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            if nx * nx + ny * ny <= 1.0 and 0 <= x < 32 and 0 <= y < 32:
                c = col_fn(nx, ny)
                if c is not None:
                    img.putpixel((x, y), c)


def _hl(img, x0, x1, y, c):
    for x in range(x0, x1 + 1):
        if 0 <= x < 32 and 0 <= y < 32:
            img.putpixel((x, y), c)


def _lit(c, nx):
    """Left side lit, right side shaded (round forms)."""
    return shade(c, 1.12 if nx < -0.45 else (0.8 if nx > 0.45 else 1.0))


# ---- side view (facing right), hand-drawn: rows of (x, "letters") runs, y = start row + index.
# Same person as the front: short hair (cap to the brow, nape at ear level), ear mid-head at eye level,
# eye set back from a small nose, chin, neck. Walk frames 1 / 2 are opposite strides (the game alternates them).
#   H h L hair (base / shadow / light)      S s skin, e ear inside, M cheek, E eye, W eye white, f far hand
#   T t U shirt (lit back / base / shadow)  A near arm, a far arm      K belt
#   P p pants (near leg), q far leg         B b boots, O sole, c far boot, o far sole
SIDE_HEAD = [   # y = 2 ..
    [(13, "HHHHHH")],
    [(12, "HLLLHHHH")],
    [(11, "HLLHHHHHHH")],
    [(11, "HHHHHHHHHHH")],
    [(10, "HHHHHHHHHHHH")],
    [(10, "HHHHHHHHHhHS")],
    [(10, "HHHhsSHSWESS")],
    [(10, "HHHhSehSSESSS")],
    [(10, "hHHhsssSSMSSs")],
    [(11, "hhhsSSSSSSs")],
    [(12, "hhsSSSSSS")],
    [(15, "sSSSs")],
]
SIDE_SKULL = [
    [(13, "sSSSs")],
    [(12, "sSSSSSSs")],
    [(11, "sSSSSSSSSs")],
    [(11, "SSSSSSSSSSs")],
    [(10, "sSSSSSSSSSSs")],
    [(10, "sSSSSSSSEESs")],
    [(10, "sSSSSSSSEESS")],
    [(10, "sSSSSSSSEESSS")],
    [(11, "sSSSSSSSSES")],
    [(12, "sSSSSSSSS")],
    [(14, "sSEsEsS")],
    [(15, "sSSSs")],
]
SIDE_BODY = {   # y = 14 .. 29
    0: [
        [(14, "TtSStU")],
        [(14, "TtAAtU")],
        [(14, "TtAAttU")],
        [(14, "TUAAUtU")],
        [(14, "TUAAUU")],
        [(14, "TUAAUU")],
        [(14, "TUAAUU")],
        [(14, "KKSSKK")],
        [(14, "PPssPP")],
        [(14, "pPPPPp")],
        [(15, "PPPp")],
        [(15, "PPPp")],
        [(15, "PPPp")],
        [(15, "BBBb")],
        [(15, "BBBBb")],
        [(15, "OOOOOO")],
    ],
    1: [   # near arm forward, near leg back, far leg forward, far arm back
        [(14, "TtSStU")],
        [(14, "TtAAtU")],
        [(14, "TtAAttU")],
        [(14, "TttAAtU")],
        [(14, "TttAAU")],
        [(13, "a"), (14, "TttUAA")],
        [(13, "a"), (14, "TttUAA")],
        [(12, "ff"), (14, "KKKKK"), (19, "SS")],
        [(14, "PPPPP"), (19, "ss")],
        [(14, "PPPp"), (18, "qq")],
        [(13, "PPPp"), (18, "qqq")],
        [(13, "PPPp"), (18, "qqq")],
        [(12, "PPPp"), (19, "qqq")],
        [(12, "BBBb"), (19, "ccc")],
        [(12, "BBBBb"), (19, "cccc")],
        [(12, "OOOOO"), (19, "oooo")],
    ],
    2: [   # near arm back, near leg forward, far leg back, far arm forward
        [(14, "TtSStU")],
        [(14, "TtAAtU")],
        [(14, "TtAAttU")],
        [(14, "TAAUttU")],
        [(14, "TAAUtU")],
        [(14, "AAUttU")],
        [(14, "AAUttU")],
        [(13, "SS"), (15, "KKKKK")],
        [(13, "ss"), (15, "PPPPP")],
        [(14, "qq"), (16, "PPPp")],
        [(13, "qqq"), (17, "PPPp")],
        [(13, "qqq"), (17, "PPPp")],
        [(12, "qqq"), (18, "PPPp")],
        [(12, "ccc"), (18, "BBBb")],
        [(12, "cccc"), (18, "BBBBb")],
        [(12, "oooo"), (18, "OOOOO")],
    ],
}
SIDE_ROLES = {}   # (x, y) -> letter of the last side frame drawn (outfits paint by body part)
OPTS = {}         # the humanoid2 extras of the sheet being drawn (a helmet hides the nose)


def paint_rows(img, rows, y0, colors, roles):
    for j, runs in enumerate(rows):
        for (x0, letters) in runs:
            for i, ch in enumerate(letters):
                c = colors.get(ch)
                if c is not None:
                    img.putpixel((x0 + i, y0 + j), c)
                    roles[(x0 + i, y0 + j)] = ch


def draw_humanoid_v2(img, p, d, frame, skel):
    S, H, T, P, B = p["skin"], p["hair"], p["shirt"], p["pants"], p["boots"]
    EYE = hexc("1d1d1d")
    G.shadow(img, 16, 29, 7, 2.5)
    rib = lambda c, y: shade(c, 0.55) if skel and y % 3 == 0 else c
    if d in ("down", "up"):
        lift = {0: (0, 0), 1: (2, 0), 2: (0, 2)}[frame]
        sw = {0: (0, 0), 1: (1, -1), 2: (-1, 1)}[frame]
        for i, x0 in enumerate((13, 17)):                   # legs (split below the hips) + boots
            y1 = 29 - lift[i]
            for y in range(23, y1 + 1):
                for x in range(x0, x0 + 3):
                    c = P if y < y1 - 2 else B
                    c = shade(c, 1.12 if x == x0 else (0.8 if x == x0 + 2 else 1.0))
                    img.putpixel((x, y), c)
            _hl(img, x0 - (1 if i == 0 else 0), x0 + 2 + (1 if i == 1 else 0), y1, shade(B, 0.78))   # boot sole
            _hl(img, x0 - (1 if i == 0 else 0), x0 + 2 + (1 if i == 1 else 0), y1 - 1, B)
            if d == "down":
                img.putpixel((x0 + 1, y1 - 2), shade(B, 1.35))
        for x in range(13, 20):                             # hips
            img.putpixel((x, 22), shade(P, 1.1 if x == 13 else (0.8 if x == 19 else 1.0)))
        img.putpixel((16, 23), shade(P, 0.6))
        for i, x0 in enumerate((10, 21)):                   # arms hugging the body
            yo = sw[i]
            for y in range(15 + yo, 21 + yo):
                for x in (x0, x0 + 1):
                    img.putpixel((x, y), shade(T, (1.02 if x == x0 else 0.8) if i == 0 else (0.82 if x == x0 else 0.7)))
            _hl(img, x0, x0 + 1, 21 + yo, S); _hl(img, x0, x0 + 1, 22 + yo, shade(S, 0.78))
        rows = {14: (13, 19), 15: (12, 20), 16: (12, 20), 17: (12, 20), 18: (12, 20), 19: (13, 19), 20: (13, 19), 21: (13, 19)}
        for y, (a, b) in rows.items():                      # tapered torso
            for x in range(a, b + 1):
                t = (x - a) / max(1, b - a)
                c = rib(T, y)
                c = shade(c, 1.12 if t < 0.2 else (0.8 if t > 0.82 else 1.0))
                img.putpixel((x, y), c)
        _hl(img, 13, 19, 21, shade(P, 0.7))                 # belt
        if d == "down":
            img.putpixel((16, 21), hexc("c8a040") if not skel else shade(P, 0.6))
            if not skel:
                _hl(img, 15, 17, 14, shade(S, 0.9)); img.putpixel((16, 15), shade(S, 0.85))   # collar
                for y in range(17, 21):
                    img.putpixel((16, y), shade(T, 0.88))  # fold
        else:
            _hl(img, 15, 17, 14, shade(S, 0.75))           # back of the neck
        # head
        if d == "down":
            _ell(img, 16, 8.4, 6.4, 6.0, lambda nx, ny: shade(S, 1.08 if nx < -0.4 else (0.84 if nx > 0.5 or ny > 0.7 else 1.0)))
            if not skel:
                _ell(img, 16, 6.2, 6.8, 4.6, lambda nx, ny: _lit(H, nx) if ny < 0.25 else None)          # hair cap
                for x in range(10, 23):                                                                   # fringe
                    if (x * 7) % 5 < 3:
                        img.putpixel((x, 6 + (x % 2)), _lit(H, (x - 16) / 6))
                for y in range(6, 11):                                                                    # side locks
                    img.putpixel((10, y), shade(H, 1.05)); img.putpixel((22, y), shade(H, 0.8))
                img.putpixel((11, 7), H); img.putpixel((21, 7), shade(H, 0.85))
                for x in (13, 18):
                    img.putpixel((x, 8), EYE); img.putpixel((x, 9), EYE); img.putpixel((x + 1, 8), hexc("f4f4f4"))
                img.putpixel((12, 10), blend(S, hexc("e07070"), 0.35)); img.putpixel((20, 10), blend(S, hexc("e07070"), 0.35))
                _hl(img, 15, 17, 12, shade(S, 0.78))       # mouth / chin shade
            else:
                for (x0, x1) in ((13, 14), (17, 18)):
                    for y in (7, 8, 9):
                        _hl(img, x0, x1, y, EYE)
                _hl(img, 14, 17, 11, hexc("4a4a4a"))
        else:
            _ell(img, 16, 8.4, 6.4, 6.0, lambda nx, ny: None if (not skel and ny > 0.45 and abs(nx) > 0.62 - (ny - 0.45) * 0.9) else shade(S, 0.8 if ny > 0.7 else 0.9))
            if not skel:
                _ell(img, 16, 8.0, 6.6, 6.1, lambda nx, ny: None if ny > 0.74 - 0.41 * nx * nx else _lit(shade(H, 0.82 if ny > 0.5 - 0.3 * nx * nx else 1.0), nx))   # short: sides at the ears, nape in the middle
                for y in (5, 8, 11):
                    img.putpixel((15 + y % 2, y), shade(H, 0.8))   # strands
    else:  # right profile: hand-drawn templates
        T0 = T
        colors = {"H": H, "h": shade(H, 0.72), "L": shade(H, 1.22),
                  "S": S, "s": shade(S, 0.84), "e": shade(S, 0.68), "M": blend(S, hexc("e07070"), 0.3),
                  "E": EYE, "W": hexc("f4f4f4"), "f": shade(S, 0.62),
                  "T": shade(T0, 1.12), "t": T0, "U": shade(T0, 0.78), "A": shade(T0, 1.04), "a": shade(T0, 0.58),
                  "K": shade(P, 0.7), "P": P, "p": shade(P, 0.8), "q": shade(P, 0.6),
                  "B": B, "b": shade(B, 0.78), "O": shade(B, 0.6), "c": shade(B, 0.6), "o": shade(B, 0.45)}
        SIDE_ROLES.clear()
        body = SIDE_BODY[frame]
        if skel:   # ribs on the shirt colours
            for k in ("T", "t", "U", "A"):
                colors[k + "_rib"] = shade(colors[k], 0.55)
        paint_rows(img, body, 14, colors, SIDE_ROLES)
        if skel:
            for (x, y), ch in list(SIDE_ROLES.items()):
                if ch in ("T", "t", "U", "A") and y % 3 == 0:
                    img.putpixel((x, y), colors[ch + "_rib"])
        paint_rows(img, SIDE_SKULL if skel else SIDE_HEAD, 2, colors, SIDE_ROLES)
        if OPTS.get("helmet") and not skel:     # the helmet's front is flat: no nose poking out of it
            for y in (9, 10):
                img.putpixel((22, y), (0, 0, 0, 0))
                SIDE_ROLES.pop((22, y), None)


def build_humanoids():
    """Re-render every sheet that uses the humanoid body with draw_humanoid_v2, into art_src.
    The old body is still drawn off-screen so gen_art's shared random stream stays in step:
    only the humanoid sheets come out different, and those are the ones written."""
    old = G.draw_humanoid
    old_h2 = G.humanoid2

    def h2(pal, **o):                     # remember the extras while this sheet is drawn
        global OPTS
        OPTS = o
        try:
            return old_h2(pal, **o)
        finally:
            OPTS = {}
    G.humanoid2 = h2

    def collect():
        G.rnd.seed(1337)
        F = G.hexc
        sh = {"player": G.humanoid({"skin": F("f1c27d"), "hair": F("5a3a1e"), "shirt": F("3b6fd1"),
                                    "pants": F("4a3a2a"), "boots": F("2a1e14")}),
              "skeleton": G.humanoid({"skin": F("e8e2d0"), "hair": F("e8e2d0"), "shirt": F("d8d2c0"),
                                      "pants": F("c8c2b0"), "boots": F("b8b2a0")}, skeleton=True)}
        for f in (G.bestiary, G.dungeon_bestiary, G.snow_bestiary, G.desert_bestiary, G.jungle_bestiary,
                  G.scifi_bestiary, G.archer_sheets, G.mage_sheets, G.alien_sheets, G.android_sheets, G.human_sheets):
            sh.update(f())
        return sh

    base = collect()

    def patched(img, p, d, frame, skel):
        old(new(32), p, d, frame, skel)       # keep the random stream identical
        draw_humanoid_v2(img, p, d, frame, skel)
    G.draw_humanoid = patched
    try:
        fresh = collect()
    finally:
        G.draw_humanoid = old
        G.humanoid2 = old_h2
    changed = [n for n in fresh if fresh[n].tobytes() != base[n].tobytes() and n not in CUSTOM_HUMANS]
    for n in changed:
        fresh[n].save(os.path.join(CREATURE_SRC, n + ".png"))
    return changed


# ================================================================= custom outfits (plain humans)
SWING = {0: (0, 0), 1: (1, -1), 2: (-1, 1)}
AXS = {0: 0, 1: 2, 2: -2}


def _px(img, x, y, c):
    if 0 <= x < 32 and 0 <= y < 32:
        img.putpixel((x, y), c)


def outfit_adventurer(img, d, f):
    LEATHER, BUCKLE, CAPE, CREAM = hexc("7a4a24"), hexc("e0c050"), hexc("8a2a24"), hexc("e8dcc0")
    T = hexc("3a62b8")
    if d == "down":
        for x in range(13, 20):                              # tunic hem over the hips
            _px(img, x, 22, shade(T, 1.1 if x == 13 else (0.8 if x == 19 else 1.0)))
            _px(img, x, 23, shade(T, 0.7))
        for k in range(7):                                   # satchel strap, shoulder to hip
            _px(img, 13 + k, 15 + k, LEATHER if k % 3 else shade(LEATHER, 1.25))
        _hl(img, 13, 19, 21, LEATHER); _px(img, 16, 21, BUCKLE)
        for (x, y) in ((19, 21), (20, 21), (19, 22), (20, 22)):   # pouch
            _px(img, x, y, shade(LEATHER, 1.15 if y == 21 else 0.85))
        _hl(img, 15, 17, 14, CREAM); _px(img, 16, 15, CREAM)  # undershirt collar
        for i, x0 in enumerate((10, 21)):                     # rolled sleeves
            yo = SWING[f][i]
            _hl(img, x0, x0 + 1, 18 + yo, CREAM); _hl(img, x0, x0 + 1, 19 + yo, shade(CREAM, 0.85))
        for x in (12, 13, 19, 20):                            # cape edges at the shoulders
            _px(img, x, 14, CAPE)
    elif d == "up":
        for y in range(14, 25):                               # short cape
            a, b = (13, 19) if y == 14 else (12, 20)
            for x in range(a, b + 1):
                t = (x - a) / (b - a)
                c = shade(CAPE, 1.12 if t < 0.2 else (0.78 if t > 0.8 else 1.0))
                if y == 24 and x % 2:
                    continue
                _px(img, x, y, shade(c, 0.85) if (x - 16) % 3 == 0 and y > 16 else c)
    else:  # right: paint by body part (SIDE_ROLES from the side template)
        R = SIDE_ROLES
        behind = (None, "a", "f", "q", "c", "o")
        for y in range(15, 26):                               # short cape behind the back (near limbs stay in front)
            for x, k in ((13, 0.82), (12, 0.64)):
                if (x == 12 and y < 16) or (y == 25 and x == 13) or R.get((x, y)) not in behind:
                    continue
                _px(img, x, y, shade(CAPE, k))
        for (x, y), ch in R.items():
            if ch == "K":
                _px(img, x, y, LEATHER)                       # belt
            elif y == 22 and ch in ("P", "p"):
                _px(img, x, y, shade(T, 1.08 if x == 14 else 0.95))   # tunic over the hips
            elif y == 23 and 14 <= x <= 19 and ch in ("P", "p", "q"):
                _px(img, x, y, shade(T, 0.7))                 # tunic hem
        if R.get((18, 21)) == "K":
            _px(img, 18, 21, BUCKLE)
        for (x, y) in ((15, 15), (16, 16), (17, 17), (18, 18), (19, 19), (19, 20)):   # satchel strap
            if R.get((x, y)) in ("T", "t", "U"):
                _px(img, x, y, LEATHER)
        arm = [y for (x, y), ch in R.items() if ch == "A"]
        if arm:                                               # rolled sleeve at the cuff
            cy = max(arm)
            for (x, y), ch in R.items():
                if ch == "A" and y == cy:
                    _px(img, x, y, CREAM)


def outfit_colonist(img, d, f):
    STRIPE, PAD, BELT, LIGHT = hexc("e88a30"), hexc("9aa6b2"), hexc("2a2e34"), hexc("60e0ff")
    MIC = hexc("3a3e46")
    T = hexc("4a5a6a")
    if d == "down":
        _hl(img, 13, 19, 14, shade(T, 0.75)); _px(img, 13, 15, shade(T, 0.7)); _px(img, 19, 15, shade(T, 0.7))   # high collar
        _px(img, 16, 14, shade(T, 0.55))                      # zip
        for y in range(15, 21):
            _px(img, 16, y, shade(T, 0.8))
        _hl(img, 12, 20, 17, STRIPE); _hl(img, 12, 20, 18, shade(STRIPE, 0.75))
        _px(img, 14, 15, LIGHT); _px(img, 15, 15, shade(LIGHT, 0.7))   # badge
        for i, x0 in enumerate((10, 21)):                     # shoulder pads
            yo = SWING[f][i]
            _hl(img, x0, x0 + 1, 15 + yo, PAD); _hl(img, x0, x0 + 1, 16 + yo, shade(PAD, 0.8))
            _hl(img, x0, x0 + 1, 20 + yo, BELT)              # gloves cuff
        _hl(img, 13, 19, 21, BELT); _px(img, 16, 21, shade(PAD, 1.2))
        _px(img, 13, 22, shade(BELT, 1.4)); _px(img, 19, 22, shade(BELT, 1.4))   # pouches
        for x0 in (13, 17):                                   # knee pads
            _hl(img, x0, x0 + 2, 25, PAD)
        _px(img, 10, 9, MIC); _px(img, 10, 10, MIC); _px(img, 10, 11, MIC)   # headset
        _px(img, 22, 9, MIC); _px(img, 22, 10, MIC)
    elif d == "up":
        for y in range(15, 22):                               # back pack
            for x in range(13, 20):
                t = (x - 13) / 6
                _px(img, x, y, shade(PAD, 1.1 if t < 0.2 else (0.72 if t > 0.8 or y == 21 else 0.9)))
        _px(img, 16, 17, LIGHT); _px(img, 16, 18, shade(LIGHT, 0.7))
        _hl(img, 13, 19, 14, shade(T, 0.75))
        for x0 in (13, 17):
            _hl(img, x0, x0 + 2, 25, shade(PAD, 0.8))
        _px(img, 10, 9, MIC); _px(img, 22, 9, MIC)
    else:  # right: paint by body part
        R = SIDE_ROLES
        behind = (None, "a", "f", "q", "c", "o")
        for y in range(15, 22):                               # pack on the back
            for x, k in ((13, 1.0), (12, 0.74)):
                if R.get((x, y)) in behind:
                    _px(img, x, y, shade(PAD, k * (0.8 if y == 21 else 1.0)))
        if R.get((13, 17)) in behind:
            _px(img, 13, 17, LIGHT)
        arm = [y for (x, y), ch in R.items() if ch == "A"]
        cy = max(arm) if arm else -1
        for (x, y), ch in R.items():
            if y == 14 and ch in ("T", "t", "U", "S"):
                _px(img, x, y, shade(T, 0.75))                # high collar over the neck
            elif ch in ("T", "t", "U") and y == 17:
                _px(img, x, y, STRIPE)
            elif ch in ("T", "t", "U") and y == 18:
                _px(img, x, y, shade(STRIPE, 0.75))
            elif ch == "A" and y == 15:
                _px(img, x, y, PAD)                           # shoulder pad
            elif ch == "A" and y == 16:
                _px(img, x, y, shade(PAD, 0.8))
            elif ch == "A" and y == cy:
                _px(img, x, y, BELT)                          # glove cuff
            elif ch == "K":
                _px(img, x, y, BELT)
            elif y == 25 and ch in ("P", "p"):
                _px(img, x, y, PAD)                           # knee pads
            elif y == 25 and ch == "q":
                _px(img, x, y, shade(PAD, 0.62))
        for y in range(3, 8):                                 # headset: band over the hair, cup on the ear
            if R.get((15, y)) in ("H", "L", "h"):
                _px(img, 15, y, MIC)
        for (x, y) in ((15, 8), (14, 9), (15, 9), (15, 10)):
            _px(img, x, y, MIC)
        _px(img, 14, 9, shade(MIC, 1.4))


CUSTOM_HUMANS = {
    # name: (palette, outfit)
    "player": ({"skin": hexc("f1c27d"), "hair": hexc("5a3a1e"), "shirt": hexc("3a62b8"), "pants": hexc("5a4632"), "boots": hexc("3a2616")},
               outfit_adventurer),
    "human": ({"skin": hexc("e0b090"), "hair": hexc("3a2a1e"), "shirt": hexc("4a5a6a"), "pants": hexc("3e4c5a"), "boots": hexc("22262c")},
              outfit_colonist),
}


def build_custom_humans():
    for name, (pal, fit) in CUSTOM_HUMANS.items():
        sheet = new(96, 128)
        for row, d in enumerate(("down", "left", "right", "up")):
            for col in range(3):
                img = new(32)
                dd = "right" if d == "left" else d
                draw_humanoid_v2(img, pal, dd, col, False)
                fit(img, dd, col)
                if d == "left":
                    img = img.transpose(Image.FLIP_LEFT_RIGHT)
                sheet.paste(img, (col * 32, row * 32))
        sheet.save(os.path.join(CREATURE_SRC, name + ".png"))
    return list(CUSTOM_HUMANS)



NEW_HUMANOIDS = {   # sheet: (palette, humanoid2 extras) -- drawn with the v2 body + gen_art's extras
    "castle_guard": ({"skin": "f1c27d", "hair": "5a3a1e", "shirt": "8a8e96", "pants": "4a4a52", "boots": "2a2a30"},
                     {"helmet": "c8ccd4", "visor": "1a1a1e", "tabard": "2a4a9a", "emblem": "f0c040", "weapon": "spear"}),
    "castle_archer": ({"skin": "f1c27d", "hair": "6a4a2a", "shirt": "6a6e76", "pants": "3e3e46", "boots": "2a2a30"},
                      {"hood": "2a4a9a", "tabard": "2a4a9a", "emblem": "f0c040", "weapon": "bow"}),
    "black_knight": ({"skin": "2a2a30", "hair": "26262c", "shirt": "2e2e36", "pants": "1e1e24", "boots": "141418"},
                     {"helmet": "3a3a44", "visor": "0a0a0e", "spikes": True, "plume": "a01a1a", "pauldrons": "4a4a56",
                      "glow_eyes": "ff3020", "weapon": "sword"}),
    "bandit_warlord": ({"skin": "d8a070", "hair": "3a2a1a", "shirt": "6a2a1a", "pants": "3a2a1a", "boots": "1e140c"},
                       {"hat": "4a3018", "pauldrons": "a07848", "weapon": "club"}),
    "goblin_king": ({"skin": "5a9a3a", "hair": "3a6a24", "shirt": "6a3a8a", "pants": "4a2a5a", "boots": "2a1a14"},
                    {"ears": True, "crown": "f0c040", "tusks": "f0ecd8", "weapon": "club"}),
    "bog_witch": ({"skin": "8aa070", "hair": "2a2a2a", "shirt": "3a4a2a", "pants": "2a3a1e", "boots": "1a1a14"},
                  {"hat": "2a3a1e", "glow_eyes": "c0ff60", "weapon": "staff", "orb": "80ff60"}),
    "raider_king": ({"skin": "c89070", "hair": "2a1a14", "shirt": "5a3a2a", "pants": "3a3030", "boots": "1e1a1a"},
                    {"helmet": "6a5a4a", "visor": "ff3020", "pauldrons": "8a8a8a", "fur": True}),
}


def build_new_humanoids():
    global OPTS
    out = []
    for name, (pal, opts) in NEW_HUMANOIDS.items():
        P = {k: hexc(v) for k, v in pal.items()}
        O = {k: (hexc(v) if isinstance(v, str) and k not in ("weapon",) else v) for k, v in opts.items()}
        G.rnd.seed(rng(name).randrange(1 << 30))
        OPTS = O

        def draw(img, d, f, P=P, O=O):
            draw_humanoid_v2(img, P, d, f, O.get("skel", False))
            G.extras(img, d, f, P, O)
        try:
            sheet = G.build_sheet(draw)
        finally:
            OPTS = {}
        sheet.save(os.path.join(CREATURE_SRC, name + ".png"))
        out.append(name)
    return out


def build_creatures(only=None):
    n = 0
    for f in sorted(os.listdir(CREATURE_SRC)):
        if not f.endswith(".png") or (only and f[:-4] not in only):
            continue
        img = Image.open(os.path.join(CREATURE_SRC, f)).convert("RGBA")
        sheet_pass(img).save(os.path.join(ASSETS, "creatures", f))
        n += 1
    return n


ICON_RECOLORS = {   # new item: (icon it's recoloured from, hue shift in degrees, saturation x, brightness x)
    "gorehorn_lance": ("glacier_spear", 180, 1.10, 0.95),
    "tusk_charm": ("amulet_of_bones", 20, 1.00, 1.00),
    "greymane_fang": ("icicle_dagger", 0, 0.20, 1.05),
    "greymane_pelt": ("bear_hide_armor", 0, 0.15, 1.20),
    "black_blade": ("crypt_blade", 0, 0.10, 0.45),
    "black_plate": ("chainmail", 0, 0.10, 0.45),
    "warlord_cleaver": ("frost_axe", 190, 1.00, 0.90),
    "warlords_signet": ("ring_might", 0, 1.00, 1.00),
    "kings_cudgel": ("mammoth_maul", 70, 1.20, 0.90),
    "goblin_crown": ("crown_of_the_hollow", 60, 1.00, 0.90),
    "witchwood_staff": ("oak_staff", 100, 1.20, 0.85),
    "hex_ring": ("ring_warding", 120, 1.20, 1.00),
    "colossus_maul": ("mammoth_maul", 60, 1.10, 1.05),
    "colossus_seed": ("amulet_of_bones", 90, 1.30, 1.00),
    "lunar_fang": ("fang_knife", 200, 0.60, 1.15),
    "moonhide_armor": ("werewolf_armor", 200, 0.50, 1.10),
    "wyvern_longbow": ("antler_longbow", 90, 1.30, 0.95),
    "wyvern_scale_mail": ("scale_armor", 90, 1.30, 0.95),
    "serrated_sword": ("iron_sword", 0, 0.80, 1.00),
    "studded_club": ("spiked_club", 20, 1.00, 0.90),
    "rangers_shortbow": ("caribou_bow", 80, 1.00, 1.00),
    "poachers_longbow": ("antler_longbow", 30, 0.90, 0.90),
    "siege_crossbow": ("frost_crossbow", 180, 0.60, 0.90),
    "pilgrim_staff": ("oak_staff", 30, 0.80, 1.05),
    "glass_wand": ("frost_wand", 0, 0.30, 1.20),
    "bone_runes": ("frost_runes", 160, 0.40, 1.10),
    "brigand_knife": ("fang_knife", 0, 0.60, 0.90),
    "ironbound_shield": ("iron_shield", 30, 1.00, 0.85),
    "scout_ring": ("ring_swiftness", 100, 1.00, 1.00),
    "old_soldiers_mail": ("chainmail", 30, 0.60, 0.85),
    "thorn_scepter": ("frost_scepter", 100, 1.00, 0.85),
    "sacrificial_dagger": ("embalming_dagger", 300, 1.10, 0.90),
    "stone_sling": ("frost_sling", 180, 0.40, 0.90),
    "hunters_spear": ("glacier_spear", 180, 0.60, 0.90),
    "raider_kings_scattergun": ("combat_shotgun", 330, 1.20, 1.00),
    "raider_plate": ("alloy_plate", 30, 0.80, 0.90),
    "titan_fist": ("chitin_crusher", 30, 1.00, 0.95),
    "titan_core": ("circuit_ring", 30, 1.00, 1.00),
    "prime_rippers": ("chitin_rippers", 260, 1.20, 1.00),
    "stalker_shroud": ("stealth_suit", 260, 1.20, 0.90),
    "matriarch_lash": ("acid_tendril", 60, 1.10, 1.00),
    "spore_heart": ("wardens_heart", 90, 1.20, 1.00),
    "leviathan_glaive": ("crystal_glaive", 230, 1.30, 0.90),
    "void_heart": ("wardens_heart", 230, 1.30, 0.80),
    "warmech_gatling": ("plasma_gatling", 160, 1.00, 0.90),
    "warmech_plating": ("alloy_plate", 160, 1.00, 0.80),
    "relay_carbine": ("legion_carbine", 180, 1.00, 1.00),
    "salvaged_railgun": ("xeno_railgun", 0, 0.40, 0.90),
}


def recolor_icon(src, hue, sat, val):
    out = src.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s_, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            h = (h + hue / 360.0) % 1.0
            s_ = min(1.0, s_ * sat)
            v = min(1.0, v * val)
            rr, gg, bb = colorsys.hsv_to_rgb(h, s_, v)
            px[x, y] = (int(rr * 255), int(gg * 255), int(bb * 255), a)
    return out


def build_icons():
    d = os.path.join(ASSETS, "items")
    for k, (base, hue, sat, val) in ICON_RECOLORS.items():
        src = Image.open(os.path.join(d, base + ".png")).convert("RGBA")
        recolor_icon(src, hue, sat, val).save(os.path.join(d, k + ".png"))
    return len(ICON_RECOLORS)



# ================================================================= construction props (new object ids)
IRON = [hexc(c) for c in ("1e1e24", "34343c", "4e4e58", "6e6e7a", "9a9aa6")]
GOLD = [hexc(c) for c in ("5a3a08", "8a6010", "c8961e", "f0c040", "fff0a0")]
WOOD = [hexc(c) for c in ("2e1c10", "4a2e1a", "6b4423", "8a5a30", "a8743f")]
CASTLE = [hexc(c) for c in ("34343c", "4c4c56", "686874", "868692", "a6a6b0", "c8c8d0")]


def _rect(img, x0, y0, x1, y1, c):
    px = img.load()
    for y in range(max(0, y0), min(img.height, y1 + 1)):
        for x in range(max(0, x0), min(img.width, x1 + 1)):
            px[x, y] = c


def _box(img, x0, y0, x1, y1, pal, seed, grain=0.12):
    """A lit box: top face light, front shaded left-to-right."""
    r = random.Random(seed)
    px = img.load()
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, x1 - x0)
            v = 0.75 - t * 0.35 + (r.random() - 0.5) * grain
            px[x, y] = pick(pal, max(0, min(0.99, v)))


def chest_body(img, seed, wood=WOOD, band=IRON):
    _box(img, 18, 42, 45, 58, wood, seed)                    # body
    _box(img, 18, 34, 45, 42, [shade(c, 1.12) for c in wood], seed + "l")   # lid
    _rect(img, 18, 42, 45, 42, wood[0])                      # lid seam
    for x0 in (21, 41):                                      # iron bands
        _rect(img, x0, 34, x0 + 2, 58, band[2]); _rect(img, x0, 34, x0, 58, band[3])
    _rect(img, 18, 57, 45, 58, band[1])


def s_treasure_sealed():
    sh = ground_shadow(32, 59, 16, 3.5)
    img = new()
    chest_body(img, "hoard")
    px = img.load()
    for t in range(30):                                      # two chains crossing
        for (x0, y0, dx) in ((17, 35, 1), (46, 35, -1)):
            x, y = x0 + dx * t, y0 + int(t * 0.75)
            if 16 <= x <= 47 and y <= 58 and t % 3 != 2:
                px[x, y] = IRON[3] if t % 3 == 0 else IRON[2]
                px[x, min(63, y + 1)] = IRON[1]
    _rect(img, 29, 44, 34, 50, GOLD[2]); _rect(img, 29, 44, 34, 44, GOLD[3]); _rect(img, 31, 41, 32, 43, GOLD[1])   # padlock
    px[31, 47] = GOLD[0]; px[32, 47] = GOLD[0]; px[31, 48] = GOLD[0]
    outline(img)
    return compose(sh, img)


def s_lair_chest():
    sh = ground_shadow(32, 59, 17, 3.5)
    img = new()
    chest_body(img, "lairc", band=GOLD)
    px = img.load()
    r = rng("coins")
    for _ in range(26):                                      # coins spilling in front
        x, y = r.randint(14, 49), r.randint(56, 62)
        px[x, y] = GOLD[3]; px[min(63, x + 1), y] = GOLD[2]
    for (x, y) in ((24, 33), (30, 31), (36, 32), (40, 30)):  # glint
        px[x, y] = GOLD[4]; px[x, y - 1] = hexc("ffffff")
    outline(img)
    return compose(sh, img)


def s_castle_tower():
    sh = ground_shadow(32, 60, 17, 4)
    img = new()
    px = img.load()
    r = rng("tower")
    for y in range(6, 62):                                   # round stone tower, brick courses
        for x in range(17, 47):
            t = (x - 17) / 29
            v = 0.82 - abs(t - 0.3) * 0.9 + (r.random() - 0.5) * 0.08
            if y % 6 == 0 or (x + (3 if (y // 6) % 2 else 0)) % 8 == 0:
                v -= 0.22
            px[x, y] = pick(CASTLE, max(0, min(0.99, v)))
    for x0 in range(15, 49, 6):                              # crenellations
        _rect(img, x0, 1, x0 + 3, 6, CASTLE[3]); _rect(img, x0, 1, x0 + 3, 1, CASTLE[4])
    _rect(img, 15, 6, 48, 8, CASTLE[2]); _rect(img, 15, 6, 48, 6, CASTLE[4])
    _rect(img, 31, 18, 32, 26, CASTLE[0])                    # arrow slit
    _rect(img, 27, 48, 36, 61, hexc("1a1410")); _rect(img, 27, 47, 36, 47, CASTLE[1])   # doorway
    outline(img)
    return compose(sh, img)


def s_banner():
    sh = ground_shadow(32, 60, 6, 2)
    img = new()
    cylinder(img, 31, 32, 14, 60, WOOD, "pole", lines=False)
    px = img.load()
    RED = [hexc(c) for c in ("4a0c10", "7a161c", "a8222a", "d03a3a")]
    for y in range(16, 44):                                  # cloth with a swallow-tail
        for x in range(33, 47):
            if y > 38 and abs(x - 40) < (y - 38):
                continue
            wave = math.sin(y * 0.35 + x * 0.2)
            px[x, y] = RED[1 + int((wave + 1) * 1.2) if x > 34 else 0]
    for (x, y) in ((39, 24), (40, 23), (41, 24), (40, 25), (40, 26), (39, 27), (41, 27)):   # gold crest
        px[x, y] = GOLD[3]
    px[31, 13] = GOLD[3]; px[32, 13] = GOLD[2]; px[31, 12] = GOLD[4]
    outline(img)
    return compose(sh, img)


def s_cauldron():
    sh = ground_shadow(32, 60, 14, 3)
    img = new()
    px = img.load()
    for (x, y) in ((22, 58), (23, 59), (41, 58), (40, 59), (31, 59), (32, 59)):   # legs
        px[x, y] = IRON[1]
    for y in range(42, 58):                                  # pot
        for x in range(18, 46):
            k = ((x + 0.5 - 32) / 14) ** 2 + ((y + 0.5 - 48) / 10) ** 2
            if k <= 1:
                px[x, y] = pick(IRON, 0.65 - (x - 18) / 28 * 0.5 - (0.15 if y > 53 else 0))
    for x in range(18, 46):                                  # rim
        px[x, 42] = IRON[4] if x < 30 else IRON[3]
    G = [hexc(c) for c in ("1a5a1a", "2e8a2a", "50c040", "a0ff70")]
    for y in range(43, 47):
        for x in range(20, 44):
            if ((x - 32) / 12) ** 2 + ((y - 44.5) / 2.2) ** 2 <= 1:
                px[x, y] = G[1 + (x * 3 + y) % 3]
    for (x, y, rr) in ((27, 39, 2), (36, 37, 2), (31, 33, 1)):   # bubbles
        for yy in range(y - rr, y + rr + 1):
            for xx in range(x - rr, x + rr + 1):
                if (xx - x) ** 2 + (yy - y) ** 2 <= rr * rr:
                    px[xx, yy] = G[3] if yy < y else G[2]
    for x in (26, 30, 34, 38):                               # fire below
        px[x, 60] = hexc("ff8020"); px[x + 1, 59] = hexc("ffd040")
    outline(img)
    return compose(sh, img)


def s_throne():
    sh = ground_shadow(32, 60, 14, 3.5)
    img = new()
    _box(img, 20, 10, 43, 50, GOLD[:4], "back")               # high back
    _box(img, 23, 14, 40, 44, [hexc(c) for c in ("4a0c10", "7a161c", "a8222a", "c8303a")], "cush")
    _box(img, 17, 44, 46, 60, GOLD[:4], "seat")
    _rect(img, 17, 44, 46, 45, GOLD[4])
    for x0 in (16, 44):                                      # arm rests
        _box(img, x0, 36, x0 + 3, 50, GOLD[:4], "arm%d" % x0)
    for (x, y) in ((31, 6), (32, 6), (31, 7), (32, 7), (27, 8), (36, 8)):
        img.putpixel((x, y), GOLD[3])
    img.putpixel((31, 9), hexc("d03040")); img.putpixel((32, 9), hexc("d03040"))
    outline(img)
    return compose(sh, img)


def s_palisade():
    sh = ground_shadow(32, 61, 17, 3)
    img = new()
    px = img.load()
    for i, x0 in enumerate((16, 24, 32, 40)):                # sharpened logs
        top = 18 + (i * 5) % 7
        for y in range(top, 62):
            for x in range(x0, x0 + 8):
                t = (x - x0) / 7
                if y < top + 5 and abs(x - (x0 + 3.5)) > (y - top) * 0.8:
                    continue
                v = 0.85 - t * 0.7 + (0.08 if (x * 7 + y) % 11 == 0 else 0)
                px[x, y] = pick(WOOD, max(0, min(0.99, v)))
    for x in range(16, 48):                                  # rope band
        px[x, 40] = hexc("c8a060"); px[x, 41] = hexc("8a6a3a")
    outline(img)
    return compose(sh, img)


def s_scrap_wall():
    sh = ground_shadow(32, 61, 17, 3)
    img = new()
    px = img.load()
    r = rng("scrapwall")
    plates = [(16, 26, 30, 61), (28, 22, 40, 61), (38, 28, 47, 61)]
    RUST = [hexc(c) for c in ("2a1e18", "5a3a26", "8a5a3a", "a87850")]
    for k, (x0, y0, x1, y1) in enumerate(plates):            # welded sheets
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                t = (x - x0) / max(1, x1 - x0)
                v = 0.8 - t * 0.45 + (r.random() - 0.5) * 0.1
                c = pick(IRON, max(0, min(0.99, v)))
                if r.random() < 0.08:
                    c = RUST[r.randint(1, 3)]
                px[x, y] = c
        for x in range(x0 + 2, x1, 4):                       # rivets
            px[x, y0 + 2] = IRON[4]
    for x in range(16, 48):                                  # hazard stripe
        for y in (48, 49, 50):
            px[x, y] = hexc("e0b020") if ((x + y) // 3) % 2 else hexc("1a1a1a")
    outline(img)
    return compose(sh, img)


def s_comms_dish():
    sh = ground_shadow(32, 60, 13, 3)
    img = new()
    px = img.load()
    for t in range(18):                                      # tripod
        for (x0, dx) in ((32, -0.5), (32, 0.5), (32, 0.0)):
            px[int(x0 + dx * t), 42 + t] = IRON[2]
    for y in range(12, 44):                                  # tilted dish
        for x in range(14, 50):
            k = ((x + 0.5 - 32) / 17) ** 2 + ((y + 0.5 - 28) / 14) ** 2
            if k <= 1:
                v = 0.85 - k * 0.4 - (x - 14) / 36 * 0.25
                px[x, y] = pick([hexc(c) for c in ("5a5e66", "8a8e96", "b4b8c0", "dcdfe4")], max(0, min(0.99, v)))
    for t in range(9):
        px[32 + t // 3, 28 - t] = IRON[1]
    px[35, 19] = hexc("ff3030"); px[35, 18] = hexc("ffb0b0")
    outline(img)
    return compose(sh, img)


def s_mine_entrance():
    sh = ground_shadow(32, 61, 18, 3)
    img = new()
    facet_rock(img, [(32, 48, 17, 13), (22, 42, 9, 8), (42, 42, 9, 8)], STONE, 4242, facets=10)
    px = img.load()
    for y in range(40, 62):                                  # dark shaft
        for x in range(25, 39):
            if y > 40 + abs(x - 31.5) * 0.4:
                px[x, y] = hexc("100c0a")
    for y in range(36, 62):                                  # timber frame
        for x in (23, 24, 39, 40):
            px[x, y] = WOOD[3] if x in (23, 39) else WOOD[1]
    _rect(img, 21, 35, 42, 37, WOOD[2]); _rect(img, 21, 35, 42, 35, WOOD[4])
    for x in range(27, 37, 1):                               # rails
        if x in (28, 35):
            for y in range(52, 62):
                px[x, y] = IRON[3]
    for y in range(53, 62, 3):
        _rect(img, 27, y, 36, y, WOOD[1])
    outline(img)
    return compose(sh, img)


NEW_OBJECTS = {   # object id -> painter (appended after gen_art's columns)
    173: s_treasure_sealed, 174: s_lair_chest, 175: s_castle_tower, 176: s_banner, 177: s_cauldron,
    178: s_throne, 179: s_palisade, 180: s_scrap_wall, 181: s_comms_dish, 182: s_mine_entrance,
}


def build_objects(only=None):
    path = os.path.join(ASSETS, "objects.png")
    atlas = Image.open(path).convert("RGBA")
    for name, fn in NATURE.items():
        if only and name not in only:
            continue
        i = OBJECT_NAMES.index(name)
        atlas.paste(Image.new("RGBA", (64, 64)), (i * 64, 0))
        atlas.paste(fn(), (i * 64, 0))
    need = max(NEW_OBJECTS) * 64
    if atlas.width < need:                   # grow the atlas for the new ids
        bigger = Image.new("RGBA", (need, 64))
        bigger.paste(atlas, (0, 0))
        atlas = bigger
    for oid, fn in NEW_OBJECTS.items():
        if only and oid not in only:
            continue
        atlas.paste(Image.new("RGBA", (64, 64)), ((oid - 1) * 64, 0))
        atlas.paste(fn(), ((oid - 1) * 64, 0))
    atlas.save(path)
    return atlas


def preview(out, names, before=None):
    """Old (top) vs new (bottom), 3x, on grass."""
    cur = Image.open(os.path.join(ASSETS, "objects.png")).convert("RGBA")
    rows = [before, cur] if before else [cur]
    img = Image.new("RGBA", (64 * len(names), 64 * len(rows)), (79, 140, 62, 255))
    for r_, atlas in enumerate(rows):
        for k, n in enumerate(names):
            i = OBJECT_NAMES.index(n)
            img.alpha_composite(atlas.crop((i * 64, 0, i * 64 + 64, 64)), (k * 64, r_ * 64))
    img.resize((img.width * 3, img.height * 3), Image.NEAREST).save(out)


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--humanoids" in args:     # re-render the humanoid bodies into art_src (then run without flags)
        ch = build_humanoids() + build_custom_humans() + build_new_humanoids()
        print("humanoid sheets:", len(ch), " ".join(sorted(ch)))
        sys.exit(0)
    if "--preview" in args:
        k = args.index("--preview")
        before = Image.open(args[k + 2]).convert("RGBA") if len(args) > k + 2 else None
        preview(args[k + 1], list(NATURE), before)
        sys.exit(0)
    g = build_ground()
    build_edges(g)
    build_objects()
    n = build_creatures()
    ni = build_icons()
    print("art v2: ground, edges, %d objects, %d creature sheets, %d icons" % (len(NATURE), n, ni))
