#!/usr/bin/python3
"""Concept sheets for the KinderYouth school rebuilt round a wide crater (user, 2026-11-28):

"the volcano seems to be as wide as one room, that is just silly, there should be rooms
around the volcano crater".

Each floor is a ring: a crater three to four rooms wide in the middle, a narrow gallery
along its edge, and many small rooms of odd shapes round the outside. The bridges cross
the crater on the teachers' floor and the dormitory floor. The stairs sit on opposite
sides, so going down means going round.

Sheet 1 (art/concepts/ky_crater_rooms_concept.png): the teachers' floor, large, with
Štipki on the bridge, Opto's way and the squad's way, and numbered connections.
Sheet 2 (art/concepts/ky_crater_rooms_levels.png): every floor's plan, a cut through the
volcano, and the numbered list of connections.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "art" / "concepts"

BG = (38, 34, 52)
PANEL = (52, 46, 70)
INK = (20, 16, 24)
TEXT = (226, 222, 236)
DIM = (170, 164, 190)
GOLD = (236, 196, 72)
LABEL_BG = (236, 196, 72)
ROCK = (58, 44, 44)
ROCK_D = (40, 30, 32)
ROCK_L = (84, 62, 58)
BRICK = (150, 62, 46)
BRICK_D = (118, 46, 36)
FLOOR = (176, 120, 84)
FLOOR_D = (150, 100, 70)
WOOD = (120, 78, 48)
WOOD_D = (86, 54, 34)
GALLERY = (104, 92, 92)
GALLERY_D = (78, 68, 70)
LAVA = (236, 96, 28)
LAVA_HOT = (255, 186, 80)
LAVA_DEEP = (170, 50, 24)
SHAFT = (28, 20, 24)
SQUAD = (90, 160, 255)
OPTO = (110, 230, 200)
STIPKI = (230, 70, 60)
STAIR = (210, 200, 190)


def font(size):
    """DejaVu, because the default font has no Š."""
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", size)


def tag(d, xy, text, size=13, anchor="mm"):
    f = font(size)
    box = d.textbbox(xy, text, font=f, anchor=anchor)
    pad = 3
    d.rectangle((box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad), fill=LABEL_BG, outline=INK)
    d.text(xy, text, font=f, fill=INK, anchor=anchor)


def number(d, xy, n, size=12):
    x, y = xy
    r = size * 0.8
    d.ellipse((x - r, y - r, x + r, y + r), fill=(250, 250, 250), outline=INK, width=2)
    d.text((x, y), str(n), font=font(size), fill=INK, anchor="mm")


def text_block(d, xy, lines, size=13, fill=TEXT, gap=5, width=None):
    x, y = xy
    f = font(size)
    for line in lines:
        colour = fill
        if isinstance(line, tuple):
            line, colour = line
        d.text((x, y), line, font=f, fill=colour)
        y += size + gap
    return y


def blob(cx, cy, rx, ry, rnd, n=22, wobble=0.10):
    """An organic closed outline round (cx, cy)."""
    pts = []
    phase = rnd.random() * 6.28
    for k in range(n):
        a = 2 * math.pi * k / n
        w = 1.0 + wobble * math.sin(3 * a + phase) + rnd.uniform(-wobble, wobble) * 0.5
        pts.append((cx + math.cos(a) * rx * w, cy + math.sin(a) * ry * w))
    return pts


# A floor: the rooms round the ring, each at an angle (degrees, 0 = east, 90 = south),
# its size (w, h) in plan units, its shape, and whether it is stairs.
FLOORS = {
    "hall": {
        "title": "Great hall floor (top)",
        "bridge": False,
        "rooms": [
            ("Great hall", -90, (2.3, 1.15), "oct"),
            ("Opto's room", -40, (0.95, 0.8), "round"),
            ("Far stairs", 5, (0.7, 0.7), "stair"),
            ("Dining hall", 45, (1.5, 0.95), "long"),
            ("Kitchen", 90, (1.0, 0.8), "round"),
            ("Phoenix chapel", 135, (1.1, 1.0), "oct"),
            ("Headmaster", 180, (1.0, 0.85), "round"),
            ("Trophy room", -135, (1.2, 0.85), "long"),
        ],
    },
    "classes": {
        "title": "Teachers' floor",
        "bridge": True,
        "rooms": [
            ("Classroom 1", -95, (1.5, 0.9), "long"),
            ("Teachers' study", -50, (1.15, 0.9), "oct"),
            ("Far stairs", 0, (0.7, 0.7), "stair"),
            ("Map room", 40, (1.1, 0.95), "round"),
            ("Store", 80, (0.85, 0.7), "round"),
            ("Classroom 2", 120, (1.5, 0.9), "long"),
            ("Near stairs", 180, (0.7, 0.7), "stair"),
            ("Library nook", -140, (1.05, 0.85), "oct"),
        ],
    },
    "dorms": {
        "title": "Dormitory floor",
        "bridge": True,
        "rooms": [
            ("Dorm A", -90, (1.45, 0.9), "long"),
            ("Dorm B", -45, (1.25, 0.85), "long"),
            ("Far stairs", 0, (0.7, 0.7), "stair"),
            ("Dorm C", 45, (1.25, 0.9), "long"),
            ("Washroom", 90, (1.0, 0.75), "round"),
            ("Matron", 135, (0.9, 0.8), "round"),
            ("Near stairs", 180, (0.7, 0.7), "stair"),
            ("Linen store", -135, (0.9, 0.75), "oct"),
        ],
    },
    "yard": {
        "title": "Drill yard (bottom, round the lava lake)",
        "bridge": False,
        "rooms": [
            ("Drill yard", -90, (2.4, 1.1), "oct"),
            ("Armory", -35, (1.0, 0.8), "oct"),
            ("Guardroom", 20, (1.1, 0.85), "round"),
            ("Boiler vents", 80, (1.1, 0.75), "round"),
            ("Lava tube", 150, (1.2, 0.6), "tube"),
            ("Near stairs", 180, (0.7, 0.7), "stair"),
            ("Kennels", -145, (0.95, 0.75), "round"),
        ],
    },
}


def room_shape(kind, cx, cy, w, h, rnd):
    if kind == "oct":
        c = min(w, h) * 0.28
        return [(cx - w / 2 + c, cy - h / 2), (cx + w / 2 - c, cy - h / 2), (cx + w / 2, cy - h / 2 + c),
                (cx + w / 2, cy + h / 2 - c), (cx + w / 2 - c, cy + h / 2), (cx - w / 2 + c, cy + h / 2),
                (cx - w / 2, cy + h / 2 - c), (cx - w / 2, cy - h / 2 + c)]
    if kind == "long":
        return blob(cx, cy, w / 2, h / 2, rnd, n=16, wobble=0.05)
    if kind == "tube":
        return blob(cx, cy, w / 2, h / 2, rnd, n=18, wobble=0.18)
    return blob(cx, cy, w / 2, h / 2, rnd, n=20, wobble=0.08)


def draw_floor(img, box, key, unit, seed, labels=True, numbers=None, people=None, routes=None):
    """Draws one floor's ring into `box` (x0, y0, x1, y1). `unit` is pixels per plan unit."""
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    spec = FLOORS[key]
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    # The rock the school is cut into.
    d.rectangle(box, fill=ROCK_D)
    for _ in range(int((x1 - x0) * (y1 - y0) / 900)):
        px, py = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        d.rectangle((px, py, px + 2, py + 2), fill=ROCK if rnd.random() < 0.7 else ROCK_L)
    # Crater: rx, ry in plan units; it is 3.6 rooms across.
    crx, cry = 2.0 * unit, 1.35 * unit
    ring_out = 1.0 + 0.30
    # An outer passage behind the rooms joins each room to its neighbours.
    d.polygon(blob(cx, cy, crx * 1.62, cry * 1.70, rnd, n=48, wobble=0.02), outline=FLOOR_D, width=max(6, int(unit * 0.12)))
    # Gallery round the edge.
    d.polygon(blob(cx, cy, crx * ring_out, cry * ring_out, rnd, n=48, wobble=0.03), fill=GALLERY, outline=GALLERY_D)
    # The rooms, joined to the gallery by short passages.
    centres = {}
    for name, ang, (w, h), kind in spec["rooms"]:
        a = math.radians(ang)
        dist_x, dist_y = crx * 1.55, cry * 1.62
        rx, ry = cx + math.cos(a) * dist_x, cy + math.sin(a) * dist_y
        gx, gy = cx + math.cos(a) * crx * 1.18, cy + math.sin(a) * cry * 1.18
        d.line((gx, gy, rx, ry), fill=FLOOR_D, width=max(6, int(unit * 0.16)))
        centres[name] = (rx, ry)
    for name, ang, (w, h), kind in spec["rooms"]:
        rx, ry = centres[name]
        pw, ph = w * unit * 0.92, h * unit * 0.92
        if kind == "stair":
            d.rectangle((rx - pw / 2, ry - ph / 2, rx + pw / 2, ry + ph / 2), fill=BRICK_D, outline=INK, width=2)
            steps = 6
            for k in range(steps):
                yy = ry - ph / 2 + (k + 0.5) * ph / steps
                d.line((rx - pw / 2 + 3, yy, rx + pw / 2 - 3, yy), fill=STAIR, width=2)
            continue
        shape = room_shape(kind, rx, ry, pw, ph, rnd)
        d.polygon(shape, fill=BRICK, outline=INK)
        inner = room_shape(kind, rx, ry, pw * 0.82, ph * 0.78, rnd)
        d.polygon(inner, fill=FLOOR)
        # A little furniture so each room reads as a room.
        for _ in range(3):
            fx, fy = rx + rnd.uniform(-pw * 0.25, pw * 0.25), ry + rnd.uniform(-ph * 0.2, ph * 0.2)
            s = max(3, unit * 0.06)
            d.rectangle((fx - s, fy - s * 0.6, fx + s, fy + s * 0.6), fill=WOOD, outline=WOOD_D)
    # The crater: dark walls going down, lava glowing far below.
    d.polygon(blob(cx, cy, crx, cry, rnd, n=48, wobble=0.04), fill=SHAFT, outline=INK)
    for k, colour in enumerate([LAVA_DEEP, LAVA, LAVA_HOT]):
        f = 0.62 - 0.17 * k
        d.ellipse((cx - crx * f, cy - cry * f + cry * 0.12, cx + crx * f, cy + cry * f + cry * 0.12), fill=colour)
    for _ in range(26):
        a = rnd.uniform(0, 6.28)
        r = rnd.uniform(0.66, 0.95)
        px, py = cx + math.cos(a) * crx * r, cy + math.sin(a) * cry * r
        d.rectangle((px, py, px + 3, py + 2), fill=(70, 50, 48))
    if spec["bridge"]:
        bh = max(10, unit * 0.30)
        d.rectangle((cx - crx * 1.2, cy - bh / 2, cx + crx * 1.2, cy + bh / 2), fill=WOOD, outline=INK, width=2)
        for k in range(int(crx * 2.4 / 8)):
            xx = cx - crx * 1.2 + k * 8
            d.line((xx, cy - bh / 2 + 2, xx, cy + bh / 2 - 2), fill=WOOD_D)
    if routes:
        for colour, pts in routes:
            d.line([(cx + px * unit, cy + py * unit) for px, py in pts], fill=colour, width=4, joint="curve")
    if people:
        for colour, (px, py), name in people:
            x, y = cx + px * unit, cy + py * unit
            d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=colour, outline=INK, width=2)
            if name:
                tag(d, (x, y - 18), name, size=12)
    if labels:
        for name, ang, size, kind in spec["rooms"]:
            rx, ry = centres[name]
            tag(d, (rx, ry + (0 if kind != "stair" else -unit * 0.42)), name, size=12 if unit > 70 else 10)
    if numbers:
        for n, (px, py) in numbers:
            number(d, (cx + px * unit, cy + py * unit), n, size=12 if unit > 70 else 10)
    return centres


CONNECTIONS = [
    (1, "Lava tube", "the way in: Lenovija's tunnel -> drill yard (west)"),
    (2, "Near stairs, yard", "drill yard -> dormitory floor, near (west) side"),
    (3, "Near stairs, dorms", "dormitory floor -> teachers' floor, near side; the MC, Donat and Olgra wait at its head"),
    (4, "Teachers' bridge", "across the crater, west <-> east; Opto fights Štipki here"),
    (5, "Far stairs, teachers'", "teachers' floor <-> great hall floor, far (east) side; Opto's way down"),
    (6, "Opto's door", "Opto's room -> great hall gallery"),
    (7, "Far stairs, dorms", "teachers' floor -> dormitory floor, far side; Opto goes down after Štipki leaps away"),
    (8, "Dormitory bridge", "across the crater; Opto waits here, the two groups meet"),
    (9, "Dorm doors A, B, C", "the children's rooms; Luka is behind C"),
    (10, "Gallery edge", "a hit near the edge knocks you to the floor below (not in the Štipki fight)"),
]


def sheet_overview():
    W, H = 1700, 1040
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 16), "PHOENIX: THE KINDERYOUTH SCHOOL, ROOMS ROUND A WIDE CRATER", font=font(22), fill=TEXT)
    d.text((24, 48), "Redrawn (user, 2026-11-28): the crater is three to four rooms wide, and every floor is a ring of "
                     "small rooms round it, joined by a gallery on its edge.", font=font(13), fill=DIM)
    box = (24, 80, 1120, 900)
    unit = 150
    routes = [
        (OPTO, [(3.35, -0.25), (2.55, -0.25), (2.55, 0.0), (1.3, 0.0), (0.6, 0.0)]),
        (SQUAD, [(-3.25, 0.25), (-2.55, 0.25), (-2.45, 0.0), (-2.4, 0.0)]),
    ]
    people = [
        (STIPKI, (0.25, 0.0), "Štipki"),
        (OPTO, (0.75, 0.0), "Opto"),
        (SQUAD, (-2.35, -0.12), "MC, Donat, Olgra"),
    ]
    numbers = [(3, (-3.3, -0.5)), (4, (0.0, 0.32)), (5, (3.3, -0.5)), (7, (3.3, 0.45)), (10, (-1.05, -1.75))]
    draw_floor(img, box, "classes", unit, seed=7, numbers=numbers, people=people, routes=routes)
    tag(d, (572, 98), "THE TEACHERS' FLOOR (where Opto meets Štipki)", size=14)
    # The side panel.
    d.rectangle((1140, 80, 1676, 900), fill=PANEL)
    y = text_block(d, (1160, 96), [("EVERY FLOOR IS A RING", GOLD)], size=16)
    y = text_block(d, (1160, y + 4), [
        "The crater fills the middle: about 3.6 rooms",
        "across, with rough rock walls dropping to the",
        "lava lake at the bottom. From any gallery you",
        "see the other side and the floors below.",
        "",
        "A narrow gallery runs round its edge. Every",
        "room opens onto the gallery by a short passage,",
        "and a passage behind the rooms joins each room",
        "to its neighbours. Either way you go round.",
        "",
        "7 to 8 small rooms per floor, each its own",
        "shape: octagons, round pods, long halls. No",
        "big empty rectangles.",
        "",
        "Stairs sit on opposite sides: the near stairs",
        "in the west for the squad coming up, the far",
        "stairs in the east for Opto coming down.",
        "",
        "Bridges cross the crater on the teachers' floor",
        "(Štipki) and the dormitory floor (the meeting).",
    ], size=13)
    y = text_block(d, (1160, y + 10), [("THE FIGHT ON THE BRIDGE", GOLD)], size=16)
    y = text_block(d, (1160, y + 4), [
        "Opto comes down the far stairs (5) and finds",
        "Štipki in the middle of the bridge (4). The",
        "bridge is wide enough to move; nobody falls",
        "during this fight. Štipki can raise ground",
        "or leap, but only on his own floor and never",
        "over the crater. At 10% health he leaps down",
        "the crater wall like a goat and is gone.",
    ], size=13)
    # Legend.
    d.line((24, 930, 70, 930), fill=SQUAD, width=5)
    d.text((80, 922), "The squad: MC, Donat, Olgra, up the near (west) side", font=font(13), fill=TEXT)
    d.line((24, 958, 70, 958), fill=OPTO, width=5)
    d.text((80, 950), "Opto: from his room on the great hall floor, down the far stairs to the bridge", font=font(13), fill=TEXT)
    number(d, (46, 990), 1)
    d.text((80, 982), "Numbers are the connections listed on the levels sheet.", font=font(13), fill=TEXT)
    img.save(OUT / "ky_crater_rooms_concept.png")


def sheet_levels():
    W, H = 1700, 1240
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 16), "KINDERYOUTH SCHOOL: THE FOUR FLOORS AND HOW THEY CONNECT", font=font(22), fill=TEXT)
    d.text((24, 48), "Every floor drawn the same way: north up, the near side (squad) west, the far side (Opto) east.",
           font=font(13), fill=DIM)
    plans = [
        ("hall", (24, 80, 560, 440), [(6, (2.0, -1.15)), (5, (1.72, -0.25))]),
        ("classes", (580, 80, 1116, 440), [(3, (-1.75, -0.25)), (4, (0.0, 0.18)), (5, (1.72, -0.25)), (7, (1.72, 0.25))]),
        ("dorms", (1136, 80, 1676, 440), [(2, (-1.75, 0.25)), (3, (-1.75, -0.25)), (7, (1.72, -0.25)), (8, (0.0, 0.18)), (9, (1.9, 1.25))]),
        ("yard", (24, 470, 560, 830), [(1, (-1.5, 0.75)), (2, (-1.75, -0.25))]),
    ]
    for i, (key, box, nums) in enumerate(plans):
        draw_floor(img, box, key, 72, seed=11 + i, numbers=nums)
        tag(d, (box[0] + 8, box[1] + 14), FLOORS[key]["title"], size=13, anchor="lm")
    # The cut through the volcano.
    cut = (580, 470, 1676, 830)
    d.rectangle(cut, fill=(60, 40, 40))
    cx = (cut[0] + cut[2]) / 2
    floors_y = [520, 600, 680, 760]
    names = ["Great hall floor", "Teachers' floor", "Dormitory floor", "Drill yard"]
    # The cone.
    d.polygon([(cut[0] + 40, cut[3]), (cx - 120, cut[1] + 10), (cx + 120, cut[1] + 10), (cut[2] - 40, cut[3])], fill=ROCK)
    # The shaft, wide: 3.6 rooms.
    d.polygon([(cx - 150, cut[1] + 10), (cx + 150, cut[1] + 10), (cx + 170, cut[3] - 30), (cx - 170, cut[3] - 30)], fill=SHAFT)
    d.rectangle((cx - 170, cut[3] - 30, cx + 170, cut[3] - 4), fill=LAVA)
    d.rectangle((cx - 120, cut[3] - 24, cx + 120, cut[3] - 12), fill=LAVA_HOT)
    room_w = 84
    for k, y in enumerate(floors_y):
        half = 150 + k * 7
        span = 3 if k < 3 else 2
        for side in (-1, 1):
            for r in range(span):
                x_in = cx + side * (half + 6 + r * (room_w + 6))
                x_out = x_in + side * room_w
                d.rectangle((min(x_in, x_out), y - 30, max(x_in, x_out), y + 6), fill=BRICK, outline=INK)
                d.rectangle((min(x_in, x_out) + 4, y - 24, max(x_in, x_out) - 4, y + 2), fill=FLOOR)
            # The gallery lip.
            d.rectangle((min(cx + side * half, cx + side * (half + 6)), y + 2, max(cx + side * half, cx + side * (half + 6)), y + 8), fill=GALLERY)
        if k in (1, 2):
            d.rectangle((cx - half, y, cx + half, y + 7), fill=WOOD, outline=INK)
        tag(d, (cut[0] + 100, y - 12), names[k], size=11)
    # Stairs between floors: near (west) and far (east).
    stairs = [(2, -1, 3, 2), (3, -1, 2, 1), (5, 1, 1, 0), (7, 1, 1, 2)]
    for n, side, a, b in stairs:
        x = cx + side * (150 + 3 * (room_w + 6) + 30)
        ya, yb = floors_y[a], floors_y[b]
        d.line((x, ya - 10, x + side * 14, yb - 10), fill=STAIR, width=3)
        number(d, (x + side * 7, (ya + yb) / 2 - 10), n, size=10)
    number(d, (cx - 45, floors_y[1] + 20), 4, size=10)
    number(d, (cx - 45, floors_y[2] + 20), 8, size=10)
    tag(d, ((cut[0] + cut[2]) / 2, cut[1] + 14), "Cut through the volcano, west to east", size=13)
    # The connections.
    y = 860
    d.text((24, y), "CONNECTIONS", font=font(16), fill=GOLD)
    y += 28
    col_x = [24, 860]
    for i, (n, name, what) in enumerate(CONNECTIONS):
        x = col_x[0] if i < 5 else col_x[1]
        yy = y + (i % 5) * 34
        number(d, (x + 10, yy + 8), n, size=11)
        d.text((x + 28, yy), name, font=font(13), fill=GOLD)
        d.text((x + 28, yy + 16), what, font=font(12), fill=TEXT)
    img.save(OUT / "ky_crater_rooms_levels.png")


if __name__ == "__main__":
    sheet_overview()
    sheet_levels()
    print("wrote", OUT / "ky_crater_rooms_concept.png", "and", OUT / "ky_crater_rooms_levels.png")
