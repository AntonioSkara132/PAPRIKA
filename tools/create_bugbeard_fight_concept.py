#!/usr/bin/env python3
"""Concept sheets for the BugBeard fight on Touch.

Writes art/concepts/bugbeard_fight_tunnels.png (steps 1 and 2: the way through the grain
tunnels, and Donat on the silo at the same time) and art/concepts/bugbeard_fight_ship.png
(step 3: the mechanical locust and the big locusts) and art/concepts/bugbeard_fight_roof.png
(steps 2 and 4: BugBeard himself, his moves, Donat's duel and the last fight).
Numbers 1 to 10 are the ones on touch_concept_levels.png; 11 to 13 are new.
Run with: /usr/bin/python3 tools/create_bugbeard_fight_concept.py
"""
import math
import random

from PIL import Image, ImageDraw

import create_touch_concept as tc
from create_touch_concept import (BRICK, BRICK_D, DARK, FONT, GOLD, INK, OUT, SOIL, SOIL_D, WATER, WATER_L, WOOD, WOOD_D, WOOD_L,
                                  blob, canvas, dashed, folk, grain, label, ladder_v, marker, put, shade, shadow, sprite, swarm, text, wobble)

PALE = (236, 230, 214)
FLOOR, FLOOR_D = (166, 126, 94), (142, 104, 78)
STONE, STONE_D = (172, 160, 152), (140, 130, 128)
BLUE, YELLOW = (74, 140, 255), (255, 210, 60)   # the MC's ground glitch
SHIELD, SHIELD_L = (255, 218, 70), (255, 248, 186)
GLOW = (120, 226, 96)
HULL, HULL_L = (54, 42, 48), (84, 64, 62)
PLATE, PLATE_D, PLATE_L = (96, 108, 52), (66, 76, 40), (136, 150, 74)
BRASS, BRASS_L = (176, 128, 56), (232, 190, 96)
SAIL, SAIL_D = (150, 146, 104), (104, 100, 66)
SKY = (192, 190, 182)


def mc():
    return sprite("player_blue.png")


def opto():
    return sprite("skamp/opto.png")


def donat():
    return sprite("smokva/donat.png")


def beard(state="full_1"):
    """BugBeard with his beard of locusts: full_1, full_2, thin or bare (create_bugbeard_beard.py)."""
    return Image.open(OUT / f"bubobrad/bugbeard_{state}.png").convert("RGBA")


# ---------- powers ----------

def bubble(img, x, y, rx, ry):
    layer, d = canvas(*img.size)
    d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=SHIELD + (54,), outline=SHIELD + (255,), width=2)
    d.arc((x - rx + 4, y - ry + 3, x + rx - 4, y + ry - 3), 200, 265, fill=SHIELD_L + (255,), width=2)
    img.alpha_composite(layer)


def wall(img, x, y, w, h):
    """The MC's Ground Wall: broken blocks of floor pushed up, blue and yellow."""
    d = ImageDraw.Draw(img)
    rng = random.Random(int(x + y))
    n = max(3, int(max(w, h) // 7))
    for i in range(n):
        t = i / (n - 1) - .5
        px, py = x + w * t, y + h * t
        k = rng.randint(10, 15)
        d.rectangle((px - 4, py - k, px + 4, py + 3), fill=FLOOR_D, outline=INK)
        d.line((px - 3, py - k + 1, px + 3, py - k + 1), fill=YELLOW if i % 2 else BLUE, width=2)
        d.point((px + rng.randint(-6, 6), py - k - 4), fill=BLUE)


def trap(img, x, y, r):
    layer, d = canvas(*img.size)
    d.ellipse((x - r, y - r * .6, x + r, y + r * .6), fill=BLUE + (90,), outline=BLUE + (255,), width=2)
    d.ellipse((x - r * .65, y - r * .4, x + r * .65, y + r * .4), fill=YELLOW + (70,))
    rng = random.Random(int(x))
    for _ in range(int(r * 1.4)):
        a, k = rng.random() * 6.28, rng.random()
        px, py = x + math.cos(a) * r * k, y + math.sin(a) * r * .6 * k
        d.rectangle((px, py, px + rng.randint(1, 4), py + 1), fill=rng.choice((BLUE, YELLOW)) + (255,))
    img.alpha_composite(layer)


def hammer(d, x, y, tx, ty):
    """Opto's shield as a hammer, from the hand to the head."""
    d.line((x, y, tx, ty), fill=INK, width=5)
    d.line((x, y, tx, ty), fill=SHIELD, width=3)
    d.rectangle((tx - 11, ty - 8, tx + 11, ty + 7), fill=SHIELD, outline=INK)
    d.rectangle((tx - 9, ty - 6, tx + 9, ty - 4), fill=SHIELD_L)


def arrow(d, pts, c):
    dashed(d, pts, c, 7, 5, 2)
    (x0, y0), (x1, y1) = pts[-2:]
    a = math.atan2(y1 - y0, x1 - x0)
    d.polygon([(x1, y1)] + [(x1 - 9 * math.cos(a + k), y1 - 9 * math.sin(a + k)) for k in (-.45, .45)], fill=c, outline=INK)


def lamp(img, x, y):
    layer, d = canvas(*img.size)
    for r, a in ((22, 26), (15, 40), (9, 60)):
        d.ellipse((x - r, y - r * .7, x + r, y + r * .7), fill=(255, 214, 110, a))
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    d.rectangle((x - 3, y - 6, x + 3, y + 3), fill=(255, 214, 110), outline=INK)
    d.arc((x - 3, y - 11, x + 3, y - 4), 180, 360, fill=INK)


def barge(d, x, y, w=74, h=24):
    d.polygon([(x, y + 4), (x + 8, y), (x + w - 14, y), (x + w, y + h / 2), (x + w - 14, y + h), (x + 8, y + h), (x, y + h - 4)], fill=WOOD, outline=INK)
    d.polygon([(x + 5, y + 6), (x + 10, y + 4), (x + w - 16, y + 4), (x + w - 7, y + h / 2), (x + w - 16, y + h - 4), (x + 10, y + h - 4), (x + 5, y + h - 6)], fill=WOOD_L, outline=WOOD_D)
    for k in range(18, w - 16, 14):
        d.line((x + k, y + 4, x + k, y + h - 4), fill=WOOD_D)


FIRE = ((31, 138, 58), (93, 255, 106), (230, 255, 176))   # Žeravica's green


def flame(d, x, y, k, rng):
    """One tongue of green fire standing on (x, y), k pixels high."""
    for c, t in zip(FIRE, (1, .66, .34)):
        a, b = k * t, k * t * .42
        lean = rng.uniform(-.15, .35) * a
        d.polygon([(x - b, y), (x - b * .7, y - a * .45), (x + lean, y - a), (x + b * .7, y - a * .4), (x + b, y)], fill=c)


def fire(img, pts, n, spread, size, seed):
    rng = random.Random(seed)
    glow, g = canvas(*img.size)
    spots = []
    for _ in range(n):
        i = rng.randrange(len(pts) - 1)
        t = rng.random()
        x = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t + rng.uniform(-spread, spread)
        y = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t + rng.uniform(-spread, spread)
        spots.append((y, x))
        g.ellipse((x - 20, y - 16, x + 20, y + 12), fill=FIRE[1] + (22,))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    for y, x in sorted(spots):
        flame(d, x, y, rng.uniform(.6, 1.2) * size, rng)
    for _ in range(n):
        y, x = rng.choice(spots)
        d.point((x + rng.randint(-14, 20), y - rng.randint(8, 26)), fill=FIRE[2])


# ---------- sheet 1 ----------

def tunnel_plan(burning=False):
    w, h = 1420, 440
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=SOIL_D)
    rng = random.Random(6)
    for _ in range(4600):
        d.point((rng.randint(0, w), rng.randint(0, h)), fill=rng.choice((SOIL, (72, 52, 44))))
    rooms = [(150, 226, 92, 62), (330, 118, 66, 42), (322, 344, 62, 40), (500, 228, 62, 46), (676, 116, 68, 44), (690, 342, 60, 40),
             (872, 226, 86, 54), (1066, 122, 74, 50), (1070, 346, 58, 38), (1270, 226, 112, 88)]
    ways = [(0, 1), (0, 2), (1, 3), (2, 3), (3, 4), (3, 5), (4, 6), (5, 6), (6, 7), (6, 8), (7, 9), (8, 9)]
    lines = [wobble([rooms[a][:2], rooms[b][:2]], 5, 18, a * 10 + b) for a, b in ways]
    # Short blind passages the locusts gnaw through: north and south of the crossing, and so on.
    holes = [[(330, 118), (352, 40), (398, 10)], [(500, 228), (502, 130), (478, 40), (500, 0)], [(500, 228), (520, 330), (506, 440)],
             [(872, 226), (866, 110), (884, 0)], [(872, 226), (900, 330), (880, 440)], [(150, 226), (60, 214), (0, 222)]]
    lines += [wobble(p, 4, 18, 90 + i) for i, p in enumerate(holes)]
    for k, c in ((36, INK), (30, (146, 110, 84))):
        for pts in lines:
            d.line(pts, fill=c, width=k, joint="curve")
    for i, (x, y, rx, ry) in enumerate(rooms):
        p = blob(x, y, rx, ry, i + 3, .08, 18)
        d.polygon(p, fill=FLOOR)
        d.line(p + p[:1], fill=INK, width=5)
    for pts in lines:
        d.line(pts, fill=FLOOR, width=27, joint="curve")
    for x, y, rx, ry in rooms:
        for _ in range(26):
            a, r = rng.random() * 6.28, rng.random() * .8
            px, py = x + math.cos(a) * rx * r, y + math.sin(a) * ry * r
            d.line((px, py, px + 6, py), fill=FLOOR_D)

    # Barge dock: a brick vault under the quay with the water gate at its east side.
    water = [(1290, 142), (1420, 142), (1420, 316), (1290, 316), (1280, 270), (1284, 200)]
    d.polygon(water, fill=WATER, outline=INK)
    for _ in range(46):
        x, y = rng.randint(1292, 1410), rng.randint(146, 312)
        d.line((x, y, x + 6, y), fill=WATER_L)
    d.line((1280, 142, 1420, 142), fill=BRICK, width=8)
    d.line((1280, 317, 1420, 317), fill=BRICK, width=8)
    for y in (160, 214, 268):
        barge(d, 1300, y)
    for y in (172, 226, 280):
        d.rectangle((1276, y - 5, 1302, y + 5), fill=WOOD_L, outline=INK)
    for x, y, s in ((1326, 172, 0), (1344, 174, 1), (1330, 226, 3)):
        put(img, folk()[s], x, y + 8, False)

    # Furniture.
    d = ImageDraw.Draw(img)
    grain(d, 66, 118, 204, 24, 1)
    grain(d, 278, 330, 356, 24, 2)
    grain(d, 326, 366, 376, 18, 3)
    grain(d, 1022, 1096, 112, 32, 4)
    d.line((1060, 72, 1060, 86), fill=(240, 200, 100), width=4)
    grain(d, 818, 862, 206, 18, 5)
    for x, y in ((300, 100), (313, 108), (296, 116), (1046, 340), (1060, 334)):
        d.ellipse((x - 7, y - 9, x + 7, y + 3), fill=(206, 184, 138), outline=INK)
    for x, y in ((362, 108), (374, 120), (664, 344), (678, 350), (1086, 356), (1212, 184), (1224, 194)):
        d.rectangle((x, y - 9, x + 12, y), fill=WOOD, outline=INK)
        d.line((x, y - 9, x + 12, y), fill=WOOD_D)
    for x in (650, 668, 686):   # flour sacks
        d.ellipse((x - 8, 88, x + 8, 104), fill=(238, 232, 216), outline=INK)
    for _ in range(90):
        x, y = rng.gauss(690, 24), rng.gauss(126, 9)
        d.point((x, y), fill=(246, 242, 230))
    for x in (690, 712):        # an old sieve in the sieve room
        d.polygon([(x - 12, 330), (x + 12, 324), (x + 12, 332), (x - 12, 338)], fill=WOOD_L, outline=INK)
    for x, y in ((150, 176), (676, 80), (1090, 82), (1218, 158)):
        ladder_v(d, x - 2, y - 8, y + 12)

    if burning:
        return fire_race(img)

    # Swarms, walls and the shield.
    for pts, n in (([(398, 10), (350, 50), (338, 90)], 150), ([(500, 0), (482, 60), (500, 150)], 190), ([(508, 436), (518, 340)], 130),
                   ([(882, 0), (868, 100), (872, 150)], 200), ([(882, 436), (896, 350)], 130)):
        swarm(img, pts, n, 7, n)
    wall(img, 510, 176, 42, 0)
    wall(img, 518, 306, 42, 0)
    wall(img, 872, 164, 44, 0)
    wall(img, 894, 306, 44, 0)
    d = ImageDraw.Draw(img)
    route = [(206, 196), (270, 148), (330, 134), (400, 162), (460, 204), (500, 240), (556, 206), (620, 146), (690, 134), (760, 158), (820, 206), (880, 240),
             (950, 210), (1010, 152), (1070, 140), (1140, 152), (1200, 196), (1268, 226)]
    arrow(d, route, (120, 240, 150))
    for x, y in ((206, 254), (556, 246), (744, 108), (930, 240), (1130, 100)):
        lamp(img, x, y)
    people = folk()
    for i, (x, y) in enumerate(((112, 238), (130, 252), (150, 262), (172, 254), (186, 238), (128, 224), (166, 226))):
        put(img, people[i % 5], x, y, False)
    put(img, sprite("player_beige.png"), 194, 222, False)
    for i, (x, y) in enumerate(((620, 154), (634, 148), (648, 158))):
        put(img, people[(i + 1) % 5], x, y, False)
    put(img, opto(), 662, 154, False)
    bubble(img, 640, 142, 34, 22)
    put(img, mc(), 522, 212, False)
    for i, (x, y) in enumerate(((1236, 212), (1250, 236), (1238, 256))):
        put(img, people[(i + 2) % 5], x, y, False)
    d = ImageDraw.Draw(img)
    for x, y, n in ((168, 176, 4), (696, 78, 5), (1108, 80, 7), (1404, 228, 11), (1236, 156, 12), (14, 206, 3)):
        marker(d, x, y, n)
    for x, y, t in ((150, 294, "THRESHING ROOM: the town"), (330, 164, "STORES"), (322, 388, "OLD BINS"), (440, 268, "THE CROSSING"), (676, 164, "FLOUR ROOM"),
                    (690, 386, "SIEVE ROOM"), (800, 270, "THE LONG BIN"), (1066, 176, "UNDER THE SILO"), (1070, 388, "ROPE STORE"), (1212, 318, "BARGE DOCK"),
                    (50, 238, "to the school")):
        label(img, x, y, t)
    for x, y, t in ((150, 312, "START"), (560, 268, "GROUP 1"), (960, 270, "GROUP 2"), (1212, 336, "GROUP 3: OUT")):
        label(img, x, y, t, GOLD, INK)
    return img


def fire_race(img):
    """The last stretch: Žeravica lights the flour room and the fire runs after group 3."""
    people = folk()
    swarm(img, [(960, 206), (1070, 140), (1200, 190)], 130, 9, 3)
    fire(img, [(620, 140), (680, 120), (738, 120)], 46, 17, 24, 1)
    fire(img, [(738, 124), (780, 158), (820, 200)], 30, 9, 20, 2)
    fire(img, [(816, 226), (876, 226), (916, 226)], 50, 26, 24, 3)
    fire(img, [(690, 330), (720, 340)], 12, 14, 18, 4)
    fire(img, [(720, 330), (780, 290), (826, 250)], 18, 8, 18, 5)
    put(img, sprite("bugbeard/zeravica.png"), 656, 116, False)
    wall(img, 962, 200, 0, 34)
    d = ImageDraw.Draw(img)
    # The ceiling comes down on the short way, so the group has to go round by the rope store.
    rng = random.Random(9)
    for _ in range(30):
        x, y = 1150 + rng.gauss(0, 13), 160 + rng.gauss(0, 10)
        d.polygon([(x - 7, y), (x - 1, y - 8), (x + 8, y - 3), (x + 5, y + 4)], fill=rng.choice((BRICK, BRICK_D, SOIL)), outline=INK)
    arrow(d, [(990, 252), (1000, 290), (1030, 326), (1070, 344), (1120, 326), (1180, 284), (1260, 236)], (120, 240, 150))
    for i, (x, y) in enumerate(((1024, 332), (1040, 346), (1056, 338))):
        put(img, people[(i + 2) % 5], x, y, False)
    put(img, mc(), 1008, 304, False)
    put(img, opto(), 984, 258, False)
    lamp(img, 846, 262)
    for i, x in enumerate((1236, 1252)):
        put(img, people[i], x, 222 + i * 20, False)
    d = ImageDraw.Draw(img)
    for x, y, n in ((696, 78, 5), (1108, 80, 7), (1404, 228, 11), (1236, 156, 12)):
        marker(d, x, y, n)
    label(img, 670, 164, "FLOUR ROOM: ŽERAVICA")
    label(img, 860, 284, "THE LONG BIN: the race starts here")
    label(img, 1066, 176, "WHEAT: burns fast")
    label(img, 1180, 134, "ceiling falls in")
    label(img, 1070, 388, "ROPE STORE: the way round")
    label(img, 1212, 318, "BARGE DOCK")
    label(img, 1010, 212, "a wall slows it")
    return img.crop((590, 40, 1420, 440))


def quay_section():
    """Side cut: Donat on the roof while the others walk below him."""
    w, h = 760, 500
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=SKY)
    swarm(img, [(0, 90), (120, 40), (330, 30), (470, 90)], 620, 22, 9)
    d = ImageDraw.Draw(img)
    top, q = 74, 318
    d.rectangle((0, q, 704, h), fill=SOIL)
    d.rectangle((704, 426, w, h), fill=WATER)
    for i in range(50):
        r = random.Random(i)
        x, y = r.randint(706, w - 8), r.randint(430, h - 4)
        d.line((x, y, x + 7, y), fill=WATER_L)
    d.rectangle((60, q, 708, q + 12), fill=STONE, outline=INK)
    d.rectangle((696, q + 12, 708, h), fill=STONE_D, outline=INK)
    for x in range(72, 700, 22):
        d.line((x, q + 1, x, q + 11), fill=STONE_D)
    # The ship asleep at the quay.
    ship = mech_ship()
    ship = ship.resize((int(ship.width * .8), int(ship.height * .8)), Image.NEAREST)
    img.alpha_composite(ship, (384, q - ship.height + 6))
    d = ImageDraw.Draw(img)
    # Silo.
    d.rectangle((130, top + 8, 330, q), fill=BRICK, outline=INK, width=3)
    d.rectangle((142, top + 12, 318, q - 4), fill=(150, 92, 68))
    for y in range(top + 14, q - 6, 6):
        for x in range(144 + y % 12, 316, 14):
            d.point((x, y), fill=(128, 76, 58))
    d.rectangle((122, top, 338, top + 10), fill=(150, 146, 152), outline=INK)
    for x in range(124, 336, 16):
        d.rectangle((x, top - 8, x + 8, top + 1), fill=(150, 146, 152), outline=INK)
    for y in (156, 236):
        d.rectangle((142, y, 318, y + 6), fill=WOOD, outline=INK)
    grain(d, 176, 290, q - 4, 48, 1)
    d.line((232, 242, 232, 268), fill=(240, 200, 100), width=5)
    for x in (166, 208):
        d.polygon([(x, 202), (x + 34, 196), (x + 34, 204), (x, 210)], fill=WOOD_L, outline=INK)
        d.line((x + 4, 210, x + 4, 235), fill=WOOD_D, width=2)
        d.line((x + 30, 204, x + 30, 235), fill=WOOD_D, width=2)
    d.ellipse((170, 100, 214, 144), outline=INK, width=6)
    d.ellipse((172, 102, 212, 142), outline=WOOD_L, width=2)
    for i in range(12):
        d.rectangle((250 + i * 4, q - 10 - i * 6, 260 + i * 4, q - 7 - i * 6), fill=WOOD_L, outline=INK)
    for i in range(13):
        d.rectangle((298 - i * 4, 230 - i * 6, 308 - i * 4, 233 - i * 6), fill=WOOD_L, outline=INK)
    ladder_v(d, 290, top + 2, 155)
    tc.door(d, 134, q - 1, 14, 28, tc.NAVY_L)
    # Below: three bins, and the vault with a barge.
    for b in ((20, 372, 150, 440), (190, 366, 330, 440), (420, 356, 700, 446)):
        d.rectangle(b, fill=(74, 58, 54), outline=INK, width=3)
        d.rectangle((b[0] + 3, b[3] - 8, b[2] - 3, b[3] - 3), fill=FLOOR)
    for b in ((148, 404, 192, 438), (328, 404, 422, 438)):
        d.rectangle(b, fill=(74, 58, 54))
        d.line((b[0], b[1], b[2], b[1]), fill=INK, width=3)
        d.rectangle((b[0], 432, b[2], 437), fill=FLOOR)
        d.line((b[0], 439, b[2], 439), fill=INK, width=3)
    d.rectangle((560, 426, 760, 446), fill=WATER)
    d.line((560, 426, 760, 426), fill=INK)
    d.rectangle((694, 386, 709, 425), fill=(74, 58, 54))
    d.line((694, 385, 709, 385), fill=INK, width=2)
    d.polygon([(572, 416), (668, 416), (658, 432), (580, 432)], fill=WOOD, outline=INK)
    d.line((574, 419, 666, 419), fill=WOOD_L)
    ladder_v(d, 226, q + 4, 430)
    ladder_v(d, 450, q + 4, 430)
    d.line((290, 369, 290, 430), fill=(240, 200, 100), width=3)
    grain(d, 268, 314, 433, 16, 7)
    people = folk()
    for i, x in enumerate((44, 62, 80)):
        put(img, people[i], x, 434, False)
    put(img, opto(), 100, 434, False)
    bubble(img, 72, 422, 44, 22)
    for i, x in enumerate((348, 366)):
        put(img, people[i + 3], x, 434, False)
    put(img, mc(), 398, 434, False)
    for i, x in enumerate((590, 608, 626)):
        put(img, people[(i + 2) % 5], x, 419, False)
    put(img, beard(), 262, top, False)
    put(img, donat(), 172, top, False)
    d = ImageDraw.Draw(img)
    for x, y, n in ((116, q - 16, 6), (212, 346, 7), (296, 282, 8), (252, 190, 8), (306, 126, 10), (732, 410, 11), (470, 346, 12)):
        marker(d, x, y, n)
    label(img, 80, 30, "2  DONAT ALONE", GOLD, INK)
    label(img, 84, 460, "1  OPTO AND THE MC", GOLD, INK)
    label(img, 232, 460, "wheat falls when they fight above")
    label(img, 590, 460, "BARGE DOCK, under the quay")
    label(img, 620, 100, "HIS SHIP, asleep")
    return img


def roof(broken=False):
    """The silo roof from above: 340 x 300."""
    img, d = canvas(340, 300)
    d.rectangle((0, 0, 339, 299), fill=SKY)
    d.ellipse((14, 12, 326, 288), fill=(134, 128, 138), outline=INK, width=3)
    for i in range(36):
        a = i * math.pi / 18
        x, y = 170 + 149 * math.cos(a), 150 + 131 * math.sin(a)
        d.rectangle((x - 5, y - 4, x + 5, y + 4), fill=(150, 146, 152), outline=INK)
    d.ellipse((32, 28, 308, 272), fill=(178, 170, 164), outline=INK)
    for k in (.82, .6, .4):
        d.ellipse((170 - 138 * k, 150 - 122 * k, 170 + 138 * k, 150 + 122 * k), outline=(152, 144, 140))
    d.ellipse((138, 124, 202, 176), fill=INK, outline=GOLD, width=2)
    d.ellipse((146, 131, 194, 169), fill=(196, 150, 62))
    for x, y in ((74, 108), (252, 206), (96, 214)):
        d.rectangle((x, y - 12, x + 15, y), fill=WOOD, outline=INK)
        d.line((x, y - 12, x + 15, y), fill=WOOD_D)
    d.line((170, 150, 236, 78), fill=WOOD_D, width=5)     # the winch arm over the shaft
    d.line((170, 150, 236, 78), fill=WOOD_L, width=2)
    d.ellipse((228, 68, 246, 86), fill=WOOD, outline=INK)
    if broken:
        bite = [(340, 96), (292, 106), (270, 128), (282, 146), (262, 164), (280, 190), (298, 202), (340, 210)]
        d.polygon(bite, fill=SKY)
        d.line(bite, fill=INK, width=3)
        # Hull of the ship: the way up.
        d.polygon([(340, 118), (296, 126), (284, 150), (298, 180), (340, 190)], fill=PLATE, outline=INK)
        for y in (134, 146, 158, 170):
            d.line((294, y, 340, y), fill=PLATE_D)
        d.line((292, 134, 340, 126), fill=PLATE_L)
        for x, y in ((258, 118), (246, 176), (268, 196), (236, 150)):
            d.polygon([(x - 6, y), (x, y - 6), (x + 7, y - 2), (x + 4, y + 5)], fill=BRICK, outline=INK)
    else:
        d.rectangle((262, 122, 278, 136), fill=INK, outline=WOOD_D)
        marker(d, 270, 146, 10)
    return img


def roof_duel():
    img = roof()
    swarm(img, [(50, 60), (170, 34), (290, 60)], 420, 12, 1)
    put(img, beard(), 186, 100)
    put(img, donat(), 112, 176)
    d = ImageDraw.Draw(img)
    # Davor's Cut: a red line that reaches him; an ordinary blow meets the place he left.
    arrow(d, [(120, 162), (170, 102)], (255, 92, 70))
    ghost = beard()
    ghost.putalpha(ghost.getchannel("A").point(lambda a: a // 3))
    img.alpha_composite(ghost, (214, 66))
    return img


def closeup(kind):
    """A 2x corner of a tunnel: 'shield', 'wall' or 'lamp'."""
    img, d = canvas(150, 100)
    d.rectangle((0, 0, 149, 99), fill=SOIL_D)
    d.rectangle((0, 26, 149, 84), fill=FLOOR)
    for y in (25, 85):
        d.line((0, y, 149, y), fill=INK, width=3)
    d.rectangle((0, 10, 149, 24), fill=(120, 88, 66))
    for x in range(4, 150, 12):
        d.line((x, 11, x, 23), fill=SOIL_D)
    rng = random.Random(3)
    for _ in range(30):
        x, y = rng.randint(2, 142), rng.randint(30, 80)
        d.line((x, y, x + 6, y), fill=FLOOR_D)
    p = folk()
    if kind == "shield":
        swarm(img, [(0, 40), (150, 36)], 230, 9, 5)
        swarm(img, [(0, 76), (150, 78)], 130, 5, 6)
        for i, (x, y) in enumerate(((58, 58), (74, 54), (68, 70), (84, 68))):
            put(img, p[i], x, y, False)
        put(img, opto(), 98, 66, False)
        bubble(img, 78, 54, 42, 27)
        loc = sprite("dijkhaven/jobs/locust.png")
        img.alpha_composite(loc, (122, 34))
        img.alpha_composite(loc.transpose(Image.FLIP_LEFT_RIGHT), (8, 62))
    elif kind == "wall":
        d = ImageDraw.Draw(img)
        d.rectangle((52, 0, 96, 30), fill=FLOOR)
        d.line((51, 0, 51, 26), fill=INK, width=3)
        d.line((97, 0, 97, 26), fill=INK, width=3)
        swarm(img, [(74, 0), (74, 16)], 150, 9, 5)
        wall(img, 74, 32, 42, 0)
        put(img, mc(), 78, 62)
        for i, x in enumerate((20, 36)):
            put(img, p[i], x, 74, False)
        d = ImageDraw.Draw(img)
        arrow(d, [(46, 74), (124, 74)], (120, 240, 150))
    elif kind == "race":
        fire(img, [(0, 40), (0, 84)], 30, 16, 30, 2)
        fire(img, [(18, 48), (26, 80)], 16, 7, 22, 3)
        put(img, opto(), 58, 66, False)
        bubble(img, 58, 55, 21, 21)
        for i, (x, y) in enumerate(((92, 56), (106, 72), (120, 58))):
            put(img, p[i + 1], x, y, False)
        put(img, mc(), 138, 74, False)
        swarm(img, [(70, 34), (150, 34)], 60, 5, 7)
    else:
        d = ImageDraw.Draw(img)
        lamp(img, 74, 44)
        for i, (x, y) in enumerate(((40, 60), (56, 66), (92, 66), (108, 58))):
            put(img, p[i], x, y, False)
        put(img, opto(), 28, 76, False)
        put(img, mc(), 122, 76, False)
    return img.resize((300, 200), Image.NEAREST)


CONNECTIONS = ["3   School cellar -> tunnels (how the Fencing Master came down)", "4   Well -> threshing room: Opto and the MC go in here",
               "5   Bakery floor hatch -> flour room: Žeravica comes in here", "6   Quay -> silo, bottom floor: Donat goes in here",
               "7   Trapdoor: tunnels <-> silo (barred while Donat fights)", "8   Winding stairs in the silo", "10  Ladder: winch floor -> silo roof",
               "11  Water gate: barge dock -> open water, behind the ship", "12  Quay steps: barge dock -> quay. Step 3 starts here"]
ORDER = ["1a  The well: Donat isn't back. The smith asks for help. Down the ladder.", "1b  Group 1: threshing room to the crossing. Learn the shield and the wall.",
         "2a  CUT TO DONAT: up the silo. BugBeard is delighted and offers surrender.", "1c  Group 2: flour room and the long bin. The swarm is thicker now.",
         "2b  CUT TO DONAT: the duel, until BugBeard is at 75% or Donat falls.", "1d  Group 3, the last one: as far as the long bin. Almost everyone is out.",
         "1e  Žeravica comes down the bakery hatch and lights the flour. RACE to the last barge.",
         "3   The last barge leaves. Opto and the MC climb the quay steps out of the smoke, and the ship wakes up."]


def big_portrait():
    img, d = canvas(80, 66)
    d.rectangle((0, 0, 79, 65), fill=(74, 58, 54))
    d.rectangle((0, 48, 79, 65), fill=FLOOR)
    fire(img, [(4, 56), (76, 56)], 20, 5, 22, 6)
    put(img, sprite("bugbeard/zeravica.png"), 40, 60, False)
    return img.resize((240, 198), Image.NEAREST)


def sheet(w, h):
    out = Image.new("RGBA", (w, h), DARK + (255,))
    d = ImageDraw.Draw(out)

    def panel(x, y, t, img=None, lines=()):
        label(out, x + int(d.textlength(t.replace('Ž', 'Z'), font=FONT)) // 2 + 4, y, t, GOLD, INK)
        if img:
            out.paste(img, (x, y + 18), img)
        top = y + 24 + (img.height if img else -2)
        for i, line in enumerate(lines):
            text(d, (x, top + i * 14), line, PALE)
    return out, panel


def tunnels_sheet():
    out, panel = sheet(1460, 1770)
    panel(20, 10, "STEP 1: THE GRAIN TUNNELS (plan). Green: the way out", tunnel_plan(), (
        "Small round bins joined by low passages. Black specks: where the locusts gnaw through. Blue and yellow blocks: the side tunnels the MC closes with Ground Wall. Gold: Opto's shield.",
        "Lamps are the restart points: if locusts reach the villagers, that stretch starts again from the last lamp. The southern rooms are a second way round, with people to pick up and things to find."))
    panel(20, 510, "STEPS 1 AND 2 AT THE SAME TIME (cut through the quay)", quay_section(), (
        "The harbour is his, so nobody looks for the town right under his feet. We cut between the roof and the tunnels.",))
    panel(800, 510, "STEP 2: THE SILO ROOF (from above)", roof_duel(), (
        "Donat alone. BugBeard glitches out of ordinary blows;", "Davor's Cut (red) reaches him anyway.", "The open grain shaft is in the middle."))
    panel(1160, 510, "THE ORDER OF SCENES", None, ())
    d = ImageDraw.Draw(out)
    y = 532
    for t in ORDER:
        words, line = t.split(" "), ""
        for word in words:
            if d.textlength((line + word).replace('Ž', 'Z'), font=FONT) > 270:
                text(d, (1160, y), line, PALE)
                y, line = y + 13, "      "
            line += word + " "
        text(d, (1160, y), line, PALE)
        y += 18
    panel(800, 900, "CONNECTIONS (same numbers as the Touch sheets)", None, CONNECTIONS)
    panel(20, 1074, "OPTO: the shield goes over the group (2x)", closeup("shield"))
    panel(340, 1074, "MC: Ground Wall shuts a side tunnel (2x)", closeup("wall"))
    panel(660, 1074, "A LAMP: safe stop and restart point (2x)", closeup("lamp"))
    panel(990, 1074, "HOW A STRETCH PLAYS", None, (
        "The group follows whoever you control (1 or 2) and stops when you stop.",
        "The one you don't control stays with the group and does his own job:",
        "Opto holds the shield, or the MC puts up walls.", "",
        "Cracks in the ceiling drop dust a moment before locusts come through,",
        "so you see where the next hole will be.", "",
        "The shield covers one group but moves slowly. A wall holds for a while,",
        "then they gnaw through it. Stopping to rest costs you walls.", "",
        "No villager dies. Nobody aims for you: you place each wall yourself."))
    panel(20, 1318, "STEP 1, THE END: ŽERAVICA'S FIRE (the eastern half of the plan)", tunnel_plan(True))
    panel(880, 1318, "THE RACE (2x)", closeup("race"))
    panel(1200, 1318, "ŽERAVICA (3x)", big_portrait())
    panel(880, 1552, "HOW THE RACE GOES", None, (
        "Group 3 is in the long bin when somebody laughs behind them. Žeravica: soaked, one torch left.",
        "She throws it into the flour dust. It goes off, and green fire runs down the tunnel.",
        "The fire keeps moving. If it reaches a villager, you start again from the lamp in the long bin.",
        "MC: a Ground Wall across the tunnel holds the fire for a few seconds, then it burns through.",
        "Opto: goes last. His shield takes one burst of flame for the group, then needs a moment.",
        "The locusts are afraid of it too: they fly past you to the harbour and leave people alone.",
        "By the silo the ceiling falls in, so everyone has to turn back and go by the rope store.",
        "The wheat under the silo burns out. That weakens the wall the ship later falls through.",
        "That was the last of her strength: she falls unconscious. The fire runs away from her, not over her."))
    return out


# ---------- the ship ----------

def limb(d, pts, w):
    d.line(pts, fill=INK, width=w + 4, joint="curve")
    d.line(pts, fill=PLATE_D, width=w, joint="curve")
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d.line((x0 - 1, y0, x1 - 1, y1), fill=PLATE_L)


def joint(d, x, y, r=7):
    """A knee: brass drum with the green light the hammer has to reach."""
    d.ellipse((x - r, y - r, x + r, y + r), fill=BRASS, outline=INK, width=2)
    d.ellipse((x - r + 3, y - r + 3, x + r - 3, y + r - 3), fill=GLOW, outline=INK)


def foot(d, x, y):
    d.polygon([(x - 11, y), (x - 5, y - 9), (x + 5, y - 9), (x + 11, y)], fill=BRASS, outline=INK)
    d.line((x - 4, y - 8, x + 3, y - 8), fill=BRASS_L)


def mech_ship(broken=()):
    """BugBeard's ship from the side, head to the left: a pirate hull built as a locust. 420 x 240."""
    img, d = canvas(420, 240)
    g = 234
    # Far legs, darker.
    for hip, knee, toe in (((128, 146), (106, 112), (92, g - 10)), ((186, 150), (172, 110), (160, g - 10))):
        d.line([hip, knee, toe], fill=INK, width=9)
        d.line([hip, knee, toe], fill=(52, 60, 36), width=5)
    # Folded wings: patched sails on ribs.
    for pts in ([(150, 84), (396, 30), (414, 62), (330, 92), (180, 100)], [(140, 86), (356, 6), (396, 34), (300, 84), (170, 98)]):
        d.polygon(pts, fill=SAIL, outline=INK)
        for t in (.2, .45, .7, .9):
            a = (pts[1][0] + (pts[2][0] - pts[1][0]) * t, pts[1][1] + (pts[2][1] - pts[1][1]) * t)
            d.line((pts[0], a), fill=SAIL_D)
    for b in ((262, 52, 280, 64), (316, 34, 330, 46), (216, 74, 230, 84)):
        d.rectangle(b, fill=(176, 140, 96), outline=SAIL_D)
    d.polygon([(330, 30), (338, 26), (342, 40), (334, 42)], fill=INK)
    # Hull: planks below, plated back above, the abdomen in rings.
    body = [(92, 104), (130, 88), (220, 86), (320, 96), (386, 112), (404, 124), (380, 142), (320, 160), (220, 170), (136, 166), (96, 146)]
    d.polygon(body, fill=HULL, outline=INK)
    for y in range(118, 166, 9):
        d.line((104 + max(0, y - 146), y, 390 - max(0, y - 124) * 2.6, y), fill=HULL_L)
    d.polygon([(92, 104), (130, 88), (220, 86), (320, 96), (386, 112), (404, 124), (320, 116), (220, 108), (130, 112), (94, 120)], fill=PLATE, outline=INK)
    d.line([(100, 102), (132, 92), (220, 90), (318, 100), (380, 114)], fill=PLATE_L, width=2)
    for x in (240, 272, 304, 334, 360):
        y0, y1 = 88 + (x - 220) * .15, 169 - (x - 220) * .13
        d.arc((x - 12, y0, x + 12, y1), 270, 90, fill=INK, width=2)
    for x in range(122, 396, 16):
        d.rectangle((x, 104 + max(0, x - 200) * .07, x + 1, 105 + max(0, x - 200) * .07), fill=BRASS_L)
    d.polygon([(384, 112), (418, 104), (412, 124), (418, 140), (384, 138)], fill=BRASS, outline=INK)   # rudder tail
    # Portholes and the brood hatch.
    for x in (124, 146, 262, 286, 310):
        d.ellipse((x - 6, 124, x + 6, 136), fill=BRASS, outline=INK)
        d.ellipse((x - 3, 127, x + 3, 133), fill=GLOW)
    d.rectangle((172, 120, 232, 156), fill=INK, outline=BRASS, width=2)
    for x in range(180, 230, 9):
        d.line((x, 122, x, 154), fill=BRASS)
    for x, y in ((186, 142), (203, 134), (220, 146)):
        d.rectangle((x, y, x + 2, y + 1), fill=GLOW)
    # Deck: rail, mast, flag, lantern.
    d.line((136, 80, 226, 78), fill=WOOD, width=3)
    for x in range(138, 228, 11):
        d.line((x, 80, x, 88), fill=WOOD_D, width=2)
    d.rectangle((178, 14, 183, 88), fill=WOOD, outline=INK)
    d.polygon([(178, 16), (134, 22), (144, 32), (134, 44), (178, 42)], fill=INK)
    d.ellipse((152, 22, 166, 34), fill=(230, 226, 210))
    d.rectangle((155, 33, 163, 37), fill=(230, 226, 210))
    d.point([(156, 27), (157, 27), (161, 27), (162, 27)], fill=INK)
    # Head: a plated face, a round glass eye, brass jaws, a beard of ropes.
    d.polygon([(100, 94), (72, 84), (42, 92), (28, 114), (34, 142), (56, 154), (92, 152), (106, 132)], fill=PLATE, outline=INK)
    d.line([(96, 95), (72, 88), (46, 95), (33, 114)], fill=PLATE_L, width=2)
    d.line([(100, 96), (92, 122), (98, 150)], fill=INK, width=2)
    d.polygon([(40, 86), (62, 66), (92, 70), (104, 88), (74, 82)], fill=(58, 56, 64), outline=INK)      # his hat, in iron
    d.rectangle((66, 73, 78, 79), fill=GLOW, outline=INK)
    d.ellipse((40, 100, 68, 128), fill=BRASS, outline=INK, width=2)
    d.ellipse((44, 104, 64, 124), fill=GLOW, outline=INK)
    d.ellipse((47, 107, 54, 113), fill=(226, 255, 210))
    d.rectangle((50, 112, 55, 120), fill=INK)
    for i, x in enumerate(range(46, 98, 7)):
        y = 176 + (i % 3) * 7
        d.line([(x, 150), (x - 3 + i % 2 * 4, y)], fill=INK, width=5)
        d.rectangle((x - 4 + i % 2 * 4, y - 10, x + i % 2 * 4, y - 7), fill=GOLD)
    d.polygon([(36, 134), (16, 142), (10, 160), (22, 170), (26, 156), (46, 150)], fill=BRASS, outline=INK)
    d.polygon([(48, 146), (34, 156), (32, 172), (42, 178), (44, 164), (60, 154)], fill=BRASS_L, outline=INK)
    d.line([(52, 74), (30, 40), (4, 30)], fill=INK, width=3)
    d.line([(66, 68), (56, 30), (34, 8)], fill=INK, width=3)
    # Near legs. The great hind leg is the one it jumps with.
    for i, (hip, knee, toe) in enumerate((((120, 156), (140, 118), (118, g)), ((204, 162), (226, 122), (208, g)), ((300, 146), (352, 40), (330, g)))):
        if i in broken:
            limb(d, [hip, (hip[0] + 14, hip[1] + 20)], 7)
            joint(d, hip[0] + 14, hip[1] + 20, 6)
            continue
        if i == 2:
            d.polygon([(292, 152), (308, 160), (362, 46), (346, 32), (326, 54)], fill=PLATE, outline=INK)
            d.line((304, 146, 340, 56), fill=PLATE_L, width=2)
            limb(d, [knee, toe], 7)
            for k in range(6):
                y = 72 + k * 24
                d.polygon([(351 - k * 2.5, y), (359 - k * 2.5, y + 3), (350 - k * 2.5, y + 7)], fill=BRASS, outline=INK)
        else:
            limb(d, [hip, knee, toe], 7)
        foot(d, *toe)
        joint(d, *knee, 9 if i == 2 else 7)
    return img


def ship_side():
    w, h = 760, 390
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=SKY)
    d.rectangle((0, 334, w, h), fill=STONE)
    d.line((0, 334, w, 334), fill=INK, width=2)
    for y, o in ((348, 0), (364, 14)):
        d.line((0, y, w, y), fill=STONE_D)
        for x in range(o, w, 30):
            d.line((x, y, x, y + 15), fill=STONE_D)
    ship = mech_ship()
    shadow(img, 170, 326, 610, 350)
    img.alpha_composite(ship, (180, 100))
    swarm(img, [(380, 250), (300, 300), (150, 270)], 200, 13, 4)
    put(img, mc(), 92, 336)
    put(img, opto(), 120, 336)
    put(img, beard(), 644, 336)
    d = ImageDraw.Draw(img)

    def note(x, y, tx, ty, t):
        d.line((x, y + 6, tx, ty), fill=INK, width=1)
        d.ellipse((tx - 2, ty - 2, tx + 2, ty + 2), fill=INK)
        label(img, x, y, t)
    note(116, 88, 214, 134, "FEELERS: swing toward whoever is loudest")
    note(104, 176, 232, 214, "GLASS EYE: goes red before it stamps")
    note(82, 226, 196, 258, "JAWS: bite in front")
    note(150, 26, 330, 126, "HIS FLAG")
    note(470, 26, 480, 124, "SAIL WINGS: gusts push you back")
    note(666, 116, 540, 142, "HIND KNEE: it jumps with this one")
    note(642, 186, 410, 222, "KNEES: green light, hit with the Hammer")
    note(650, 246, 392, 246, "BROOD HATCH: big locusts come out")
    label(img, 106, 356, "MC AND OPTO, TO SCALE", GOLD, INK)
    label(img, 644, 356, "BUGBEARD", GOLD, INK)
    return img


def ship_top():
    """The ship from above, head to the left. 330 x 230."""
    img, d = canvas(330, 230)
    cy = 115
    for sx in (-1, 1):
        for hip, knee, toe in (((104, 24), (92, 62), (62, 88)), ((150, 26), (152, 66), (138, 98)), ((204, 24), (250, 70), (212, 104))):
            p = [(x, cy + sx * y) for x, y in (hip, knee, toe)]
            limb(d, p, 6)
            joint(d, *p[1], 6)
            x, y = p[2]
            d.ellipse((x - 9, y - 7, x + 9, y + 7), fill=BRASS, outline=INK)
        d.polygon([(118, cy + sx * 12), (300, cy + sx * 54), (322, cy + sx * 34), (240, cy + sx * 8)], fill=SAIL, outline=INK)
        for k in (.3, .6):
            d.line((118, cy + sx * 12, 300 + 22 * k, cy + sx * (54 - 20 * k)), fill=SAIL_D)
    d.polygon([(76, 92), (110, 86), (200, 88), (280, 104), (308, cy), (280, 126), (200, 142), (110, 144), (76, 138)], fill=PLATE, outline=INK)
    d.polygon([(98, 98), (190, 98), (236, 108), (246, cy), (236, 122), (190, 132), (98, 132)], fill=WOOD_L, outline=INK)
    for y in range(104, 132, 6):
        d.line((100, y, 232, y), fill=WOOD)
    for x in (252, 268, 284):
        d.line((x, 100 + (x - 252) // 5, x, 130 - (x - 252) // 5), fill=INK, width=2)
    d.ellipse((130, 107, 146, 123), fill=WOOD, outline=INK, width=2)
    d.rectangle((168, 106, 196, 124), fill=INK, outline=BRASS)
    for x in range(173, 196, 6):
        d.line((x, 107, x, 123), fill=BRASS)
    d.polygon([(80, 90), (54, 90), (34, 102), (30, cy), (34, 128), (54, 140), (80, 140)], fill=PLATE, outline=INK)
    d.polygon([(70, 84), (44, 100), (38, cy), (44, 130), (70, 146), (64, cy)], fill=(58, 56, 64), outline=INK)
    for sx in (-1, 1):
        d.ellipse((36, cy + sx * 18 - 6, 48, cy + sx * 18 + 6), fill=GLOW, outline=INK)
        d.polygon([(34, cy + sx * 10), (16, cy + sx * 12), (12, cy + sx * 3), (30, cy + sx * 4)], fill=BRASS, outline=INK)
        d.line([(42, cy + sx * 12), (20, cy + sx * 28), (2, cy + sx * 30)], fill=INK, width=2)
    return img


def quay_arena():
    w, h = 580, 420
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=(124, 108, 90))
    rng = random.Random(8)
    for _ in range(1800):
        x, y = rng.randint(0, 200), rng.randint(0, h)
        d.line((x, y, x + 4, y - 1), fill=(108, 94, 80))
    d.rectangle((440, 0, w, h), fill=WATER)
    for _ in range(80):
        x, y = rng.randint(444, w), rng.randint(0, h)
        d.line((x, y, x + 7, y), fill=WATER_L)
    quay = [(64, 46), (300, 10), (440, 24), (444, 398), (330, 412), (96, 392), (36, 220)]
    d.polygon(quay, fill=STONE, outline=INK)
    for y in range(24, 400, 14):
        for x in range(70 + y % 28, 430, 28):
            if tc.inside(quay, x, y) and tc.inside(quay, x + 14, y):
                d.line((x, y, x + 14, y), fill=STONE_D)
    for y in (70, 340):
        d.rectangle((430, y, 556, y + 20), fill=WOOD_L, outline=INK)
        for x in range(436, 556, 8):
            d.line((x, y, x, y + 20), fill=WOOD_D)
    # Great silo from above, at the west side of the quay.
    shadow(img, 62, 120, 188, 226)
    d = ImageDraw.Draw(img)
    d.ellipse((56, 100, 176, 210), fill=(134, 128, 138), outline=INK, width=3)
    d.ellipse((66, 109, 166, 201), fill=(178, 170, 164), outline=INK)
    d.ellipse((102, 142, 130, 168), fill=(196, 150, 62), outline=INK, width=3)
    for x, y in ((110, 268), (90, 316), (150, 330)):
        d.ellipse((x - 17, y - 15, x + 17, y + 15), fill=BRICK, outline=INK, width=2)
        d.ellipse((x - 12, y - 10, x + 12, y + 10), fill=tc.NAVY, outline=GOLD)
    d.rectangle((396, 286, 420, 306), fill=INK, outline=WOOD_L)
    ladder_v(d, 405, 288, 304)
    for x, y in ((240, 60), (256, 66), (250, 352), (266, 358), (350, 372), (200, 366)):
        d.rectangle((x, y - 12, x + 14, y), fill=WOOD, outline=INK)
        d.line((x, y - 12, x + 14, y), fill=WOOD_D)
    # Ship over the quay.
    shadow(img, 226, 150, 500, 260)
    trap(img, 262, 293, 26)
    img.alpha_composite(ship_top(), (200, 90))
    put(img, mc(), 232, 324)
    put(img, opto(), 316, 314)
    d = ImageDraw.Draw(img)
    hammer(d, 312, 300, 296, 282)
    layer, l = canvas(w, h)
    l.ellipse((222, 92, 278, 126), fill=(200, 40, 40, 70), outline=(230, 60, 50, 255), width=2)
    img.alpha_composite(layer)
    loc = big_locust("jumper")
    img.alpha_composite(loc, (346, 316))
    img.alpha_composite(loc.transpose(Image.FLIP_LEFT_RIGHT), (196, 26))
    d = ImageDraw.Draw(img)
    arrow(d, [(196, 204), (170, 176)], (255, 92, 70))
    marker(d, 384, 296, 12)
    marker(d, 40, 156, 6)
    for x, y, t in ((116, 84, "GREAT SILO"), (244, 340, "GROUND TRAP holds the foot"), (330, 262, "HAMMER"), (250, 74, "red: it will stamp here"),
                    (110, 218, "it falls this way"), (508, 318, "SOUTH PIER"), (508, 48, "NORTH PIER"), (100, 356, "SMALL SILOS")):
        label(img, x, y, t)
    return img


def big_locust(kind):
    img, d = canvas(58, 44)
    if kind == "jumper":
        g, l, dk = (112, 150, 52), (162, 190, 84), (70, 96, 40)
        d.line([(24, 26), (10, 6), (6, 40)], fill=INK, width=5)
        d.line([(24, 26), (10, 6), (6, 40)], fill=l, width=2)
        d.polygon([(4, 24), (16, 17), (38, 17), (44, 24), (38, 32), (14, 31)], fill=g, outline=INK)
        d.polygon([(2, 20), (22, 13), (38, 17), (20, 23)], fill=(186, 148, 84), outline=INK)
        for x in (28, 36):
            d.line([(x, 31), (x + 3, 36), (x + 1, 41)], fill=INK, width=2)
        d.ellipse((38, 13, 54, 30), fill=g, outline=INK)
        d.rectangle((46, 17, 50, 21), fill=(230, 60, 50), outline=INK)
        d.line([(48, 13), (52, 5), (57, 3)], fill=INK)
        d.line([(44, 13), (44, 4), (49, 0)], fill=INK)
        d.line((10, 29, 34, 29), fill=dk)
        d.line((41, 27, 50, 27), fill=dk)
    elif kind == "shell":
        d.line([(18, 30), (10, 18), (6, 42)], fill=INK, width=5)
        for x in (18, 28, 38):
            d.line([(x, 34), (x + 2, 38), (x, 42)], fill=INK, width=3)
        d.ellipse((38, 18, 57, 38), fill=(84, 92, 48), outline=INK)
        d.pieslice((2, 4, 48, 52), 180, 360, fill=(74, 66, 84), outline=INK, width=2)
        d.arc((7, 8, 42, 46), 195, 275, fill=(134, 124, 146), width=2)
        d.line((25, 5, 25, 27), fill=INK, width=2)
        for x, y in ((14, 14), (36, 14), (25, 6)):
            d.polygon([(x - 4, y + 3), (x, y - 5), (x + 4, y + 3)], fill=BRASS_L, outline=INK)
        d.polygon([(48, 22), (57, 10), (55, 24)], fill=BRASS_L, outline=INK)
        d.rectangle((47, 25, 51, 29), fill=(230, 60, 50), outline=INK)
        d.line((46, 34, 55, 34), fill=INK)
    else:
        g = (150, 128, 60)
        for x in (20, 30, 38):
            d.line([(x, 32), (x + 2, 37), (x, 42)], fill=INK, width=2)
        d.ellipse((2, 8, 32, 37), fill=(158, 190, 82), outline=INK)
        d.ellipse((6, 11, 19, 22), fill=(206, 230, 130))
        for x in (13, 21):
            d.arc((x - 6, 8, x + 6, 36), 270, 90, fill=(104, 130, 50), width=2)
        d.ellipse((26, 13, 43, 33), fill=g, outline=INK)
        d.ellipse((38, 13, 53, 28), fill=g, outline=INK)
        d.rectangle((45, 16, 49, 20), fill=(230, 60, 50), outline=INK)
        d.polygon([(50, 22), (57, 20), (57, 28), (50, 27)], fill=INK)
        d.line([(47, 13), (50, 6), (55, 4)], fill=INK)
        d.polygon([(24, 12), (34, 2), (42, 10), (36, 15)], fill=SAIL, outline=INK)
    return img


def locust_card(kind):
    img, d = canvas(104, 70)
    d.rectangle((0, 0, 103, 69), fill=STONE)
    for y in range(12, 70, 14):
        d.line((0, y, 104, y), fill=STONE_D)
    shadow(img, 40, 52, 100, 62)
    img.alpha_composite(big_locust(kind), (42, 14))
    put(img, mc(), 20, 58)
    return img.resize((208, 140), Image.NEAREST)


def leg_step(n):
    """Three pictures of one leg: it stamps, the trap holds it, the hammer breaks the knee."""
    img, d = canvas(120, 100)
    d.rectangle((0, 0, 119, 99), fill=STONE)
    for y in range(8, 100, 14):
        d.line((0, y, 120, y), fill=STONE_D)
        for x in range(y % 28, 120, 28):
            d.line((x, y, x, y + 14), fill=STONE_D)
    if n == 1:
        layer, l = canvas(120, 100)
        l.ellipse((36, 66, 84, 92), fill=(200, 40, 40, 90), outline=(230, 60, 50, 255), width=2)
        img.alpha_composite(layer)
        d = ImageDraw.Draw(img)
        limb(d, [(118, 4), (84, 12), (60, 50)], 7)
        joint(d, 84, 12)
        foot(d, 60, 58)
        for x in (44, 60, 76):
            d.line((x, 60, x, 66), fill=INK)
        put(img, mc(), 22, 88)
        put(img, opto(), 97, 90)
        return img.crop((9, 0, 113, 100)).resize((208, 200), Image.NEAREST)
    trap(img, 60, 78, 27)
    d = ImageDraw.Draw(img)
    if n == 2:
        limb(d, [(118, 14), (88, 22), (60, 72)], 7)
        joint(d, 88, 22)
        foot(d, 60, 80)
        put(img, mc(), 20, 82)
        d = ImageDraw.Draw(img)
        dashed(d, [(28, 74), (40, 76)], YELLOW)
        put(img, opto(), 98, 92)
    else:
        limb(d, [(118, 0), (106, 8)], 7)
        limb(d, [(80, 38), (60, 72)], 7)
        foot(d, 60, 80)
        for a in range(0, 360, 40):
            c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
            d.line((92 + c * 10, 24 + s * 10, 92 + c * 19, 24 + s * 17), fill=GLOW if a % 80 else BRASS_L, width=2)
        put(img, opto(), 100, 78)
        d = ImageDraw.Draw(img)
        hammer(d, 98, 62, 90, 28)
        put(img, mc(), 20, 82)
    return img.crop((9, 0, 113, 100)).resize((208, 200), Image.NEAREST)


def crash():
    """The ship on its broken legs with its head in the silo; its back is the way up."""
    w, h = 580, 420
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=SKY)
    q = 392
    d.rectangle((0, q, w, h), fill=STONE)
    d.line((0, q, w, q), fill=INK, width=2)
    top = 118
    d.rectangle((40, top + 8, 230, q), fill=BRICK, outline=INK, width=3)
    for y in range(top + 14, q - 4, 7):
        for x in range(46 + (y % 14), 226, 14):
            d.line((x, y, x + 7, y), fill=BRICK_D)
    d.rectangle((32, top, 238, top + 10), fill=(150, 146, 152), outline=INK)
    for x in range(34, 200, 16):
        d.rectangle((x, top - 8, x + 8, top + 1), fill=(150, 146, 152), outline=INK)
    hole = [(240, top - 12), (196, top - 12), (190, top + 14), (174, top + 30), (188, top + 56), (170, top + 84), (190, top + 112), (240, top + 126)]
    d.polygon(hole, fill=(74, 48, 44), outline=INK)
    swarm(img, [(20, 60), (140, 36), (260, 70)], 300, 16, 2)
    ship = mech_ship((0, 1)).rotate(-27, expand=True, resample=Image.NEAREST)
    shadow(img, 300, q - 6, 570, q + 14)
    img.alpha_composite(ship, (142, 36))
    d = ImageDraw.Draw(img)
    r = random.Random(4)
    for _ in range(26):
        x, y = r.randint(170, 330), q - r.randint(0, 12)
        d.polygon([(x - 6, y), (x - 1, y - 7), (x + 7, y - 3), (x + 5, y + 3)], fill=r.choice((BRICK, BRICK_D)), outline=INK)
    grain(d, 196, 290, q, 34, 8)
    d.line([(210, top + 118), (222, q - 34)], fill=(240, 200, 100), width=6)
    tc.smoke(img, 214, top + 20, 11, 3, (150, 140, 134))
    put(img, beard(), 92, top, False)
    put(img, donat(), 150, top, False)
    return img


def roof_last():
    img = roof(True)
    swarm(img, [(40, 60), (150, 34), (260, 56)], 420, 13, 3)
    swarm(img, [(50, 230), (160, 262), (240, 240)], 180, 10, 4)
    trap(img, 120, 104, 27)
    put(img, beard(), 120, 112)
    put(img, donat(), 86, 176)
    put(img, mc(), 226, 128)
    put(img, opto(), 190, 226)
    bubble(img, 190, 214, 30, 21)
    d = ImageDraw.Draw(img)
    arrow(d, [(92, 160), (112, 114)], (255, 92, 70))
    dashed(d, [(216, 120), (150, 106)], YELLOW)
    marker(d, 322, 154, 13)
    return img


def ship_sheet():
    out, panel = sheet(1460, 1560)
    panel(20, 10, "STEP 3: HIS SHIP, THE MECHANICAL LOCUST", ship_side(), (
        "A pirate hull built as a locust: iron hat, rope beard with gold rings, sail wings. It slept at the quay all day; now it stands up.",))
    panel(800, 10, "THE BIG LOCUSTS (2x, beside the MC)", None)
    for i, (kind, name, lines) in enumerate((("jumper", "JUMPER", ("Lands on you from far away.", "Its shadow shows where.", "Quick to beat.")),
                                             ("shell", "SHELLBACK", ("Blades slide off the shell.", "Trap it, or crack it with", "the Hammer.")),
                                             ("spitter", "SPITTER", ("Stays back and spits a green", "puddle that eats armor.", "The shield stops the spit.")))):
        panel(800 + i * 218, 30, name, locust_card(kind), lines)
    panel(800, 246, "HOW TO BREAK A LEG (2x)", None)
    for i, line in enumerate(("1  It stamps. Get off the red.", "2  The MC's trap holds the foot.", "3  Opto's Hammer breaks the knee.")):
        out.paste(leg_step(i + 1), (800 + i * 218, 264))
        text(ImageDraw.Draw(out), (800 + i * 218, 468), line, PALE)
    panel(20, 452, "STEP 3: THE QUAY (from above)", quay_arena(), (
        "Same quay as in the game now. Six legs; three have to be broken. After each one it jumps to a new",
        "spot and lets out more big locusts. You switch between the MC (trap) and Opto (Hammer)."))
    panel(640, 500, "WHY BOTH ARE NEEDED", None, ("A foot that isn't trapped lifts away", "before the Hammer comes down."))
    panel(640, 580, "CONNECTIONS", None, ("6   Silo door (blocked by rubble)", "12  Quay steps from the barge dock", "13  Up the ship's back to the roof"))
    panel(900, 500, "THE CRASH: three knees gone, it falls into the silo", crash().crop((0, 0, 540, 420)), (
        "Its back becomes a ramp (13): the MC and Opto run up it to help Donat.",))
    return out.crop((0, 0, 1460, 980))


# ---------- sheet 3: BugBeard ----------

def roof_floor(w=230, h=124):
    img, d = canvas(w, h)
    d.rectangle((0, 0, w, h), fill=(178, 170, 164))
    for k in (110, 190, 270):
        d.ellipse((w / 2 - k, h + 40 - k * .8, w / 2 + k, h + 40 + k * .8), outline=(152, 144, 140))
    d.rectangle((0, 0, w, 12), fill=(134, 128, 138))
    for x in range(4, w, 16):
        d.rectangle((x, 2, x + 8, 10), fill=(150, 146, 152), outline=INK)
    d.line((0, 12, w, 12), fill=INK, width=2)
    return img


def faded(s, a, tint=None):
    s = s.copy()
    if tint:
        s = Image.blend(s, Image.new("RGBA", s.size, tint + (255,)), .55)
        s.putalpha(beard().getchannel("A"))
    s.putalpha(s.getchannel("A").point(lambda v: int(v * a)))
    return s


def move(n):
    img = roof_floor()
    red = (255, 92, 70)
    state = {1: "bare", 2: "thin", 3: "thin", 6: "bare"}.get(n, "full_1")
    him, back = beard(state), beard(state).transpose(Image.FLIP_LEFT_RIGHT)
    if n == 1:      # Beard Smoke
        img.alpha_composite(faded(him, .35), (36, 44))
        swarm(img, [(26, 74), (54, 52), (80, 60)], 420, 13, 1)
        swarm(img, [(76, 40), (120, 26), (176, 44)], 170, 6, 2)
        swarm(img, [(180, 58), (200, 78)], 170, 10, 3)
        put(img, donat(), 160, 92)
        put(img, back, 194, 94)
        arrow(ImageDraw.Draw(img), [(66, 38), (120, 22), (182, 46)], red)
    elif n == 2:    # Thrown Swarm
        put(img, him, 34, 84)
        path = [(52, 66), (92, 40), (134, 46), (156, 76), (182, 94)]
        swarm(img, path, 520, 6, 4)
        put(img, faded(mc(), .4), 140, 58, False)
        put(img, mc(), 204, 104)
        wall(img, 186, 98, 0, 28)
        arrow(ImageDraw.Draw(img), [(148, 58), (166, 88), (194, 112)], (120, 240, 150))
    elif n == 3:    # Strip
        put(img, him, 40, 84)
        swarm(img, [(58, 62), (150, 74)], 90, 7, 5)
        put(img, opto(), 160, 90)
        swarm(img, [(154, 68), (166, 86)], 150, 7, 6)
        d = ImageDraw.Draw(img)
        for x, y in ((180, 66), (186, 82), (140, 60), (176, 50)):
            d.polygon([(x, y), (x + 5, y - 3), (x + 7, y + 3), (x + 2, y + 5)], fill=(196, 200, 210), outline=INK)
        for k in range(3):
            d.line([(192, 56 + k * 5), (196, 60 + k * 5), (200, 56 + k * 5)], fill=red, width=2)
    elif n == 4:    # Broadside: the cutlass grows from stroke to stroke
        put(img, him, 70, 92)
        layer, d = canvas(*img.size)
        for r, a in ((26, 255), (46, 200), (70, 150)):
            d.arc((78 - r, 76 - r * .8, 78 + r, 76 + r * .8), 300, 60, fill=(236, 240, 246, a), width=3)
            d.arc((81 - r, 76 - r * .8, 81 + r, 76 + r * .8), 300, 60, fill=GLOW + (a,), width=1)
        d.line((80, 78, 138, 60), fill=INK + (255,), width=6)
        d.line((82, 77, 137, 60), fill=(214, 220, 230, 255), width=3)
        d.line((82, 79, 137, 62), fill=GLOW + (255,), width=1)
        img.alpha_composite(layer)
        put(img, donat(), 178, 92)
    elif n == 5:    # Something Small
        d = ImageDraw.Draw(img)
        put(img, him, 34, 88)
        dashed(d, [(46, 62), (90, 26), (136, 20), (176, 40)], FIRE[0], 3, 4, 1)
        for x, y, r in ((62, 48, 2), (92, 26, 5), (134, 21, 10)):
            d.ellipse((x - r, y - r, x + r, y + r), fill=(206, 170, 84), outline=INK)
        d.ellipse((146, 88, 206, 108), fill=(110, 102, 100), outline=red)
        d.ellipse((152, 30, 200, 84), fill=(206, 170, 84), outline=INK, width=2)
        d.ellipse((159, 38, 193, 76), outline=(150, 112, 48), width=2)
        d.arc((154, 32, 198, 82), 180, 270, fill=(250, 226, 150), width=2)
        d.rectangle((174, 48, 178, 66), fill=(150, 112, 48))
        put(img, mc(), 214, 106)
    else:           # Plague
        swarm(img, [(0, 34), (230, 34)], 700, 16, 7)
        swarm(img, [(0, 72), (230, 72)], 700, 16, 8)
        swarm(img, [(0, 108), (230, 108)], 600, 10, 9)
        put(img, him, 46, 74, False)
        clear, d = canvas(*img.size)
        d.ellipse((112, 44, 204, 112), fill=(178, 170, 164, 255))
        img.alpha_composite(clear)
        for s, x, y in ((mc(), 140, 86), (donat(), 176, 86), (opto(), 158, 102)):
            put(img, s, x, y)
        bubble(img, 158, 78, 46, 34)
    return img.resize((460, 248), Image.NEAREST)


NODES = ((52, 44), (112, 30), (186, 42), (84, 98), (146, 78), (208, 104))
LINKS = ((0, 1), (1, 2), (0, 3), (1, 4), (3, 4), (2, 4), (4, 5), (2, 5))


def small_locust():
    """One locust of the swarm, glitched: 10 x 7."""
    rows = (".......K.K", "..KKKK.KK.", ".KYYYYKGRK", "KKGGGGGGGK", "K.KGGGGKK.", "K..K.K.K..", "..........")
    img, _ = canvas(10, 7)
    pal = {"K": INK, "Y": (186, 148, 84), "G": (134, 196, 78), "R": (230, 60, 50)}
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in pal:
                img.putpixel((x, y), pal[c] + (255,))
    return img


def glitch_line(img, a, b, seed):
    """A live line: the floor along it broken into shifted green blocks."""
    rng = random.Random(seed)
    layer, d = canvas(*img.size)
    n = int(math.hypot(b[0] - a[0], b[1] - a[1]) // 4)
    d.line((a, b), fill=FIRE[1] + (70,), width=9)
    for i in range(n + 1):
        t = i / n
        x, y = a[0] + (b[0] - a[0]) * t + rng.randint(-2, 2), a[1] + (b[1] - a[1]) * t + rng.randint(-3, 2)
        d.rectangle((x - 2, y - 2, x + 2, y + 1), fill=rng.choice((FIRE[0], FIRE[1], FIRE[1], FIRE[2], INK)) + (255,))
    img.alpha_composite(layer)


def net(n):
    """Locust Net in three pictures: thrown, warning, live with one locust beaten."""
    img = roof_floor()
    bug = small_locust()
    dead = 4 if n == 3 else -1
    d = ImageDraw.Draw(img)
    if n == 2:
        for a, b in LINKS:
            dashed(d, [NODES[a], NODES[b]], FIRE[0], 4, 4, 1)
    if n == 3:
        for i, (a, b) in enumerate(LINKS):
            if dead in (a, b):
                dashed(d, [NODES[a], NODES[b]], (140, 132, 130), 3, 6, 1)
            else:
                glitch_line(img, NODES[a], NODES[b], i)
    if n == 1:
        put(img, beard("full_1" if n == 1 else "thin"), 24, 98)
        d = ImageDraw.Draw(img)
        for x, y in NODES[1:]:
            dashed(d, [(34, 74), ((34 + x) / 2, min(74, y) - 14), (x, y - 6)], FIRE[0], 3, 4, 1)
    for i, (x, y) in enumerate(NODES):
        if i == dead or (n == 1 and i == 0):
            continue
        layer, l = canvas(*img.size)
        l.ellipse((x - 8, y - 4, x + 8, y + 5), fill=FIRE[1] + (60,), outline=FIRE[1] + (255,))
        img.alpha_composite(layer)
        img.alpha_composite(bug if i % 2 else bug.transpose(Image.FLIP_LEFT_RIGHT), (x - 5, y - 4))
    if n == 1:
        put(img, donat(), 132, 62)
        put(img, mc(), 172, 80)
    elif n == 2:
        put(img, beard("full_1" if n == 1 else "thin"), 24, 98)
        put(img, donat(), 116, 72)
        put(img, mc(), 172, 80)
    else:
        put(img, beard("thin"), 208, 96)
        put(img, faded(beard("thin"), .3, FIRE[1]), 40, 116, False)
        put(img, donat(), 126, 82)
        put(img, mc(), 168, 88)
        d = ImageDraw.Draw(img)
        for a in range(0, 360, 45):
            c, k = math.cos(math.radians(a)), math.sin(math.radians(a))
            d.line((146 + c * 5, 76 + k * 4, 146 + c * 11, 76 + k * 9), fill=FIRE[2] if a % 90 else (255, 92, 70), width=2)
    return img.resize((460, 248), Image.NEAREST)


MOVES = (("BEARD SMOKE", "The whole beard flies off and hides him. He comes out behind somebody, bare.", "Watch where the swarm thickens: he comes out there."),
         ("THROWN SWARM", "Part of the beard flies off as a stream that turns after its target.", "Step behind the MC's wall or Opto's shield."),
         ("STRIP", "Locusts chew on armor: that one takes more damage for a while.", "Get into the shield and they drop off."),
         ("BROADSIDE", "Three cutlass strokes. He enlarges the blade as he swings: each reaches further.", "Give more ground every time, then come in after the third."),
         ("SOMETHING SMALL", "A coin, a nail or his mug, enlarged in the air to the size of a cart. Costs no beard.", "Get out of the growing shadow."),
         ("PLAGUE", "Below half health: the whole beard and all the swarm cover the roof.", "Only Opto's shield is safe. Everyone gets under it."))


def portrait():
    row, d = canvas(330, 260)
    d.rectangle((0, 0, 329, 259), fill=(178, 170, 164))
    d.rectangle((0, 178, 329, 259), fill=(152, 144, 140))
    for i, state in enumerate(("full_1", "thin", "bare")):
        s = beard(state)
        put(row, s.resize((s.width * 4, s.height * 4), Image.NEAREST), 56 + i * 109, 196)
    swarm(row, [(120, 60), (215, 40), (320, 60)], 150, 12, 3)
    for i, t in enumerate(("FULL", "THIN", "BARE")):
        label(row, 56 + i * 109, 210, t)
    return row


def big_grain(img, cx, bottom, w, h):
    layer, d = canvas(*img.size)
    box = (cx - w // 2, bottom - h, cx + w // 2, bottom)
    d.ellipse(box, fill=(222, 178, 84), outline=INK, width=2 if w > 12 else 1)
    if w > 12:
        d.arc((box[0] + 4, box[1] + 4, box[2] - 4, box[3] - 4), 150, 270, fill=(252, 226, 150), width=3)
        d.arc((box[0] + 3, box[1] + 3, box[2] - 3, box[3] - 3), 330, 90, fill=(176, 128, 52), width=3)
        d.line((cx, box[1] + 8, cx, box[3] - 8), fill=(146, 100, 40), width=3)
    img.alpha_composite(layer)


def rubble(img, cx, y, reach, seed):
    rng = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(26):
        x, dy, r = cx + rng.randint(-reach, reach), rng.randint(-5, 7), rng.randint(3, 6)
        d.polygon([(x - r, y + dy), (x, y + dy - r), (x + r, y + dy - 1), (x + r - 2, y + dy + r - 1), (x - r + 2, y + dy + r - 1)],
                  fill=rng.choice(((160, 152, 148), (186, 178, 172), (196, 106, 68))), outline=INK)


def grain_end(n):
    """The ending: the grain in his hand, the grain through the roof, the last Cut."""
    img = roof_floor()
    him = beard("bare")
    if n == 1:
        d = ImageDraw.Draw(img)
        put(img, him, 92, 94)
        for k in range(0, 360, 45):
            c, q = math.cos(math.radians(k)), math.sin(math.radians(k))
            d.line((118 + c * 8, 66 + q * 8, 118 + c * 13, 66 + q * 13), fill=FIRE[1])
        big_grain(img, 118, 70, 6, 9)
        for s, x, y in ((donat(), 172, 98), (mc(), 196, 88), (opto(), 214, 104)):
            put(img, s, x, y)
        return img.resize((460, 248), Image.NEAREST)
    d = ImageDraw.Draw(img)
    cx = 118 if n == 2 else 64
    d.ellipse((cx - 54, 84, cx + 54, 114), fill=(40, 34, 44))
    big_grain(img, cx, 106, 74, 98)
    rubble(img, cx, 106, 52, n)
    swarm(img, [(cx - 34, 30), (cx, 12), (cx + 34, 34)], 420 if n == 2 else 260, 13, 5)
    if n == 2:
        put(img, him, 34, 98)
        swarm(img, [(44, 60), (80, 36)], 90, 6, 6)
        for s, x, y in ((donat(), 190, 100), (mc(), 208, 86), (opto(), 218, 108)):
            put(img, s, x, y)
    else:
        put(img, him, 154, 94)
        put(img, donat(), 206, 96)
        layer, d = canvas(*img.size)
        d.line((132, 82, 216, 70), fill=(255, 70, 60, 230), width=3)
        d.line((136, 80, 212, 70), fill=(255, 226, 210, 255), width=1)
        img.alpha_composite(layer)
    return img.resize((460, 248), Image.NEAREST)


def roof_sheet():
    out, panel = sheet(1460, 1770)
    panel(20, 10, "BUGBEARD: HIS BEARD IS THE SWARM (4x)", portrait(), (
        "Every locust move uses up beard. It grows back as they", "return to him; the ones you beat come back later.",
        "Bare: no locust moves until it grows. Time to hit him."))
    panel(370, 10, "STEP 2: DONAT ALONE", roof_duel(), (
        "Ordinary blows meet empty air (the pale copy).", "Davor's Cut (red, K) reaches him anyway.",
        "Ends at 75% of his health, or when Donat goes down."))
    panel(730, 10, "STEP 4: ALL THREE, AFTER THE CRASH", roof_last(), (
        "Switch with 1, 2 and 3. The ship lies in the broken side.", "He keeps the damage from step 2."))
    panel(1090, 10, "WHO DOES WHAT", None, (
        "MC: the Ground Trap holds him. While he is", "held he can't evade, so anybody can hit him.",
        "Donat: Davor's Cut hits him even when he is free.", "Opto: his shield is the only cover from the swarm."))
    panel(1090, 110, "STEP 4 IN THREE PARTS", None, (
        "to 50%   He plays, and laughs when he is hit.", "         Beard Smoke, Broadside, Thrown Swarm.",
        "to 20%   Angry: Locust Net, Plague, Strip, Something Small.", "         Big locusts climb over the edge.",
        "to 0     The locusts have had enough of him.", "         The beard is gone for good. Only the cutlass."))
    panel(1090, 236, "HIS TWO POWERS", None, (
        "He talks with insects, and they do what he says.", "His glitch makes things bigger: locusts, his blade,",
        "a coin, and at the very end a grain of wheat."))
    label(out, 72, 408, "HIS SEVEN MOVES (2x)", GOLD, INK)
    for i, (name, what, answer) in enumerate(MOVES):
        panel(20 + i % 3 * 480, 432 + i // 3 * 340, "%d  %s" % (i + 1, name), move(i + 1), (what, "Answer: " + answer))
    for i, (name, lines) in enumerate((("7  LOCUST NET: he throws", ("Small glitched locusts fly out and land in random places, different every time.", "The faster you hit them, the smaller the net.")),
                                       ("7  LOCUST NET: the warning", ("Thin lines show which locusts will join up.", "Pick the gap you want to stand in.")),
                                       ("7  LOCUST NET: live", ("The lines glitch the floor: crossing one hurts and holds you. He travels along", "them, out of any locust. Answer: beat a locust and all its lines go out.")))):
        panel(20 + i * 480, 1112, name, net(i + 1), lines)
    for i, (name, lines) in enumerate((("THE END 1: one grain", ("Beaten, with no beard, he finds one grain of wheat that was stuck in it.", "He enlarges it.")),
                                       ("THE END 2: too big", ("It grows as big as a house and breaks up through the roof.", "The locusts fly to it and stop listening to him.")),
                                       ("THE END 3: the last Cut", ("He is alone with Donat on what is left of the roof. You give the last Cut (K).", "BugBeard dies. The town has bread for years.")))):
        panel(20 + i * 480, 1452, name, grain_end(i + 1), lines)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    tunnels_sheet().save(OUT / "bugbeard_fight_tunnels.png")
    ship_sheet().save(OUT / "bugbeard_fight_ship.png")
    roof_sheet().save(OUT / "bugbeard_fight_roof.png")


if __name__ == "__main__":
    main()
