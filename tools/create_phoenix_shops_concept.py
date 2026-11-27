#!/usr/bin/python3
"""Concept sheet for the shops of Phoenix (for approval; no game code yet).

Phoenix's shops are spread over the city, one in each part of it:
- the obsidian forge (new building) on the quarry street, between the quarry and the main
  lava channel in the north-east. A runnel of lava from the channel feeds its trough;
- the army arsenal (new building) on the north side of the spaceport apron, in the
  south-west, beside the control tower;
- the food stall, on the Bazaar's ground floor (the food keeper starts selling);
- the clothier, on the Bazaar's gallery (the cloth keeper moves upstairs);
- the soup kitchen in the ghetto (already on the map), cheap soup for a few coins.

Also on the sheet: the pilots' hostel in the south-west corner of the spaceport, by the Lasta's
pad, where Veki turns down the palace rooms and takes a bunk among the Breecian navy pilots;
and the old hangar on the apron, marked as the courier hangar with a Breecian courier ship
outside it, for a later part of the story (outside only, no room).

The sheet has the city map with the five places numbered, both new buildings in their
street with their room inside, the four keepers, and the icons of the new items: the
obsidian weapons, the Breecian lamellar armour, the clothes and the Breecian dishes.

Writes art/concepts/phoenix_shops_concept.png.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont

import create_phoenix_concept as c
from create_phoenix_concept import (INK, REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, OBS_LIGHT, WHITE, WHITE_D, FLAG, FLAG_D,
                                    GLOW, LAVA, LAVA_HOT, LAVA_DEEP, CRUST, WOOD, WOOD_LIGHT, WOOD_DARK, STEEL,
                                    STEEL_DARK, GOLD, CREAM, LENOV, ASH_DARK, canvas, shade)
from create_skamp_cast_concept import body, boots, OUTLINE
import create_breecia_admins_concept as admins

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/phoenix_shops_concept.png"
BG = (40, 34, 58)
TEXT = (236, 230, 214)
DIM = (190, 182, 196)

# The new buildings: left edge and bottom on the city map (1x).
FORGE_AT = (1150, 428)
ARSENAL_AT = (278, 1030)
HOSTEL_AT = (32, 1270)
COURIER_AT = (64, 1036)
# Houses on the quarry street that the forge replaces (x, bottom).
FORGE_REPLACES = {(1168, 452), (1200, 430), (1230, 398), (1172, 390)}
# The lava runnel from the main channel to the forge's trough.
RUNNEL = [(1282, 430), (1252, 436), (1236, 434)]
# The five shop places on the city map, and their labels.
PLACES = {1: ((1196, 440), "OBSIDIAN FORGE (new)"), 2: ((348, 1040), "ARSENAL (new)"),
          3: ((690, 764), "FOOD STALL: Bazaar ground floor"), 4: ((640, 700), "CLOTHIER: Bazaar gallery, upstairs"),
          5: ((1486, 1210), "SOUP KITCHEN (ghetto)"), 6: ((156, 1238), "PILOTS' HOSTEL (new): Veki's bunk"),
          7: ((115, 946), "courier hangar (later story)")}


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


F_TITLE, F_HEAD, F_BODY, F_SMALL = font(20), font(15), font(13), font(11)


# ---------- the two new buildings ----------

def forge():
    """The obsidian forge: obsidian walls, a red stone upper storey, the forge mouth glowing
    under a wide arch, a tall chimney, an anvil sign, finished obsidian blocks by the wall and
    the lava trough in front."""
    rng = random.Random(7)
    img, d = canvas(104, 96)
    base = 92
    c.obsidian_wall(d, (8, 50, 96, base), rng)                     # ground floor
    c.red_wall(d, (12, 30, 92, 50), REDS[2], rng)                   # upper storey
    c.folk_band(d, 12, 92, 48)
    c.obsidian_roof(d, 12, 92, 30, 12, rng)
    d.rectangle((70, 2, 82, 24), fill=REDS[4], outline=INK)         # chimney
    d.rectangle((68, 0, 84, 3), fill=OBSIDIAN, outline=INK)
    # the forge mouth: a wide arch with the fire inside
    d.ellipse((26, 58, 62, 76), fill=OBSIDIAN, outline=INK)
    d.rectangle((26, 67, 62, base), fill=OBSIDIAN, outline=INK)
    d.line((27, 67, 61, 67), fill=OBSIDIAN)
    d.ellipse((30, 62, 58, 76), fill=LAVA_DEEP)
    d.rectangle((30, 69, 58, base - 1), fill=LAVA_DEEP)
    d.ellipse((36, 72, 52, 86), fill=LAVA)
    d.ellipse((40, 76, 48, 84), fill=LAVA_HOT)
    d.rectangle((30, base - 3, 58, base - 1), fill=CRUST)
    # the door beside it and two lit windows above
    c.arched_door(d, 72, base, 10, 16)
    for x in (24, 46, 68):
        c.window(d, x, 36, lit=True)
    # the hanging sign: an anvil on a red board
    d.line((66, 54, 72, 54), fill=INK)
    d.rectangle((62, 54, 72, 62), fill=FLAG, outline=INK)
    d.polygon([(64, 57), (70, 57), (69, 59), (66, 59), (66, 60), (65, 60)], fill=OBSIDIAN)
    # obsidian blocks stacked by the east wall
    for bx, by in ((88, 84), (96, 84), (92, 76)):
        d.rectangle((bx - 4, by, bx + 4, by + 8), fill=OBSIDIAN, outline=INK)
        d.line((bx - 2, by + 6, bx + 1, by + 2), fill=OBS_SHEEN)
    return img


def arsenal():
    """The army arsenal: a low fortress of red stone with corner towers, a crenellated roof,
    the State seal over a barred gate, banners, and a rack of spears by the door."""
    rng = random.Random(11)
    img, d = canvas(140, 84)
    base = 80
    c.red_wall(d, (14, 34, 126, base), REDS[1], rng)
    for x0 in (4, 116):                                             # corner towers
        c.red_wall(d, (x0, 22, x0 + 20, base), REDS[4], rng)
        for x in range(x0, x0 + 20, 5):
            d.rectangle((x, 18, x + 2, 22), fill=REDS[4], outline=INK)
        d.rectangle((x0 + 7, 34, x0 + 12, 42), fill=c.GLASS, outline=INK)
    for x in range(24, 116, 6):                                     # crenellations
        d.rectangle((x, 30, x + 3, 34), fill=REDS[1], outline=INK)
    c.folk_band(d, 24, 116, 44)
    d.rectangle((14, 72, 126, base), fill=OBSIDIAN, outline=INK)    # obsidian plinth
    # the gate, barred, under the seal
    d.ellipse((56, 50, 84, 64), fill=c.DOOR, outline=INK)
    d.rectangle((56, 57, 84, base), fill=c.DOOR, outline=INK)
    for x in range(59, 84, 4):
        d.line((x, 55, x, base - 1), fill=STEEL_DARK)
    d.line((57, 66, 83, 66), fill=STEEL_DARK)
    d.ellipse((63, 34, 77, 46), fill=WHITE, outline=INK)            # the seal: phoenix over the volcano
    d.polygon([(66, 44), (70, 38), (74, 44)], fill=OBSIDIAN)
    d.polygon([(67, 40), (70, 36), (73, 40), (70, 39)], fill=FLAG)
    for x in (36, 98):
        c.banner(d, x, 46, 16)
        c.window(d, x - 10, 52)
    for x in (40, 44, 48):                                           # spear rack by the gate
        d.line((x, 58, x, base), fill=WOOD_DARK)
        d.polygon([(x - 1, 58), (x, 54), (x + 1, 58)], fill=OBSIDIAN)
    d.line((38, 70, 50, 70), fill=WOOD)
    return img


def hostel():
    """The pilots' hostel: a long two-storey house of red stone with a flat roof, a windsock on a
    pole, a white wooden balcony, lit windows, a bench by the door and a sign with a winged bed."""
    rng = random.Random(23)
    img, d = canvas(104, 76)
    base = 72
    c.red_wall(d, (6, 22, 98, base), REDS[3], rng)
    c.folk_band(d, 6, 98, 44)
    d.rectangle((4, 18, 100, 22), fill=OBSIDIAN, outline=INK)                # flat roof edge
    d.line((88, 2, 88, 18), fill=STEEL_DARK)                                  # windsock
    d.polygon([(89, 3), (99, 5), (98, 8), (89, 8)], fill=FLAG, outline=INK)
    d.line((93, 4, 93, 7), fill=WHITE)
    for x in (14, 30, 46, 62, 78):
        c.window(d, x, 28, lit=x in (14, 46, 78))
    c.balcony(d, 26, 70, 46)
    c.arched_door(d, 46, base, 10, 16)
    for x in (16, 30, 70, 84):
        c.window(d, x, 54, lit=x != 30)
    d.rectangle((60, 50, 74, 58), fill=WOOD, outline=INK)                    # the sign
    d.rectangle((63, 53, 71, 56), fill=WHITE)
    d.polygon([(62, 53), (59, 50), (63, 52)], fill=WHITE)
    d.polygon([(72, 53), (75, 50), (71, 52)], fill=WHITE)
    d.rectangle((22, 66, 38, 68), fill=WOOD_DARK, outline=INK)               # bench
    return img


def courier():
    """A Breecian courier ship: a long narrow black hull with a red stripe, swept wings and a
    small glass cockpit. Fast and lightly armed: nothing like the warship."""
    img, d = canvas(84, 28)
    d.polygon([(2, 14), (14, 8), (70, 9), (82, 14), (70, 19), (14, 20)], fill=OBSIDIAN, outline=INK)
    d.line((12, 14, 76, 14), fill=FLAG, width=2)
    d.polygon([(30, 9), (44, 1), (52, 1), (48, 9)], fill=FLAG_D, outline=INK)   # wings
    d.polygon([(30, 19), (44, 27), (52, 27), (48, 19)], fill=FLAG_D, outline=INK)
    d.line((46, 2, 50, 2), fill=WHITE)
    d.polygon([(60, 10), (70, 11), (74, 14), (60, 14)], fill=c.GLASS, outline=INK)
    d.line((62, 11, 68, 12), fill=OBS_LIGHT)
    d.rectangle((0, 11, 3, 17), fill=LAVA)
    d.point((1, 14), fill=LAVA_HOT)
    return img


def runnel(d):
    """The lava runnel from the main channel to the forge, under a grate where it crosses
    the street."""
    d.line(RUNNEL, fill=CRUST, width=7)
    d.line(RUNNEL, fill=LAVA, width=4)
    d.line(RUNNEL, fill=LAVA_HOT, width=1)
    gx, gy = 1258, 435
    d.rectangle((gx - 7, gy - 5, gx + 7, gy + 5), fill=ASH_DARK, outline=INK)
    for x in range(gx - 5, gx + 6, 3):
        d.line((x, gy - 4, x, gy + 4), fill=INK)


def city():
    """The whole city map with the forge in place of the houses it replaces and the arsenal on
    the spaceport apron."""
    houses = c.city_houses
    c.city_houses = lambda: [h for h in houses() if (h["x"], h["bottom"]) not in FORGE_REPLACES]
    try:
        img = c.exterior()
    finally:
        c.city_houses = houses
    d = ImageDraw.Draw(img)
    runnel(d)
    f = forge()
    img.alpha_composite(f, (FORGE_AT[0], FORGE_AT[1] - f.height))
    a = arsenal()
    img.alpha_composite(a, (ARSENAL_AT[0], ARSENAL_AT[1] - a.height))
    h = hostel()
    img.alpha_composite(h, (HOSTEL_AT[0], HOSTEL_AT[1] - h.height))
    s = courier()
    img.alpha_composite(s, (COURIER_AT[0], COURIER_AT[1] - s.height))
    pilot = c.person((40, 30, 30), admins.BLACK, (60, 50, 56), lambda dd: dd.line((5, 10, 10, 10), fill=WHITE))
    img.alpha_composite(pilot, (HOSTEL_AT[0] + 40, HOSTEL_AT[1] - 30))
    for k, x in enumerate((ARSENAL_AT[0] + 46, ARSENAL_AT[0] + 82)):  # gate guards
        g = c.figure(admins.cossack if k == 0 else admins.chokha)
        img.alpha_composite(g, (x, ARSENAL_AT[1] + 4 - g.height))
    return img


# ---------- the two rooms (1x; shown at 2x) ----------

def forge_room():
    img, d = c.room(150, 90, "obsidian")
    # the lava trough along the north wall, fed through the wall from the runnel
    d.rectangle((8, 9, 142, 18), fill=CRUST, outline=INK)
    d.rectangle((10, 11, 140, 16), fill=LAVA)
    d.line((10, 13, 140, 13), fill=LAVA_HOT)
    for x in range(14, 140, 8):
        d.point((x, 12), fill=CRUST)
    # two anvils on stumps, a quench tub, bellows
    for ax in (46, 92):
        d.ellipse((ax - 6, 34, ax + 6, 46), fill=WOOD_DARK, outline=INK)
        d.polygon([(ax - 9, 36), (ax + 7, 36), (ax + 9, 38), (ax + 5, 41), (ax - 5, 41), (ax - 7, 38)], fill=STEEL_DARK, outline=INK)
        d.line((ax - 7, 37, ax + 6, 37), fill=STEEL)
    d.ellipse((60, 52, 76, 64), fill=WOOD, outline=INK)
    d.ellipse((63, 55, 73, 61), fill=(60, 80, 110))
    d.polygon([(112, 22), (130, 22), (126, 34), (116, 34)], fill=(120, 70, 46), outline=INK)
    d.line((121, 22, 121, 19), fill=INK)
    # obsidian blocks waiting by the west wall
    for bx, by in ((8, 30), (18, 30), (8, 42), (18, 42), (13, 54)):
        d.rectangle((bx, by, bx + 9, by + 9), fill=OBSIDIAN, outline=INK)
        d.line((bx + 2, by + 7, bx + 6, by + 2), fill=OBS_SHEEN)
        d.point((bx + 6, by + 2), fill=OBS_LIGHT)
    # racks of finished blades on the east wall
    d.rectangle((134, 26, 143, 76), fill=WOOD_DARK, outline=INK)
    for y in range(29, 74, 4):
        d.line((136, y, 141, y - 1), fill=OBSIDIAN)
        d.point((141, y - 1), fill=OBS_LIGHT)
    # the counter by the door, the smith behind it
    d.rectangle((90, 66, 128, 74), fill=WOOD, outline=INK)
    for x, col in ((96, OBSIDIAN), (104, OBSIDIAN), (114, STEEL)):
        d.line((x, 68, x + 6, 70), fill=col)
    c.place(img, c.figure(smith), 102, 66)
    c.door_gap(d, 66, 89, 18)
    return img


def arsenal_room():
    img, d = c.room(150, 90, "red")
    # armour stands along the north wall, wearing the lamellar armour
    for x in range(20, 132, 22):
        d.line((x + 5, 12, x + 5, 32), fill=WOOD_DARK, width=2)
        d.rectangle((x, 30, x + 10, 33), fill=WOOD_DARK, outline=INK)
        lamellar(d, x - 1, 12, 12, 14)
    # spear racks on the west wall, shield rack on the east wall
    d.rectangle((5, 24, 12, 70), fill=WOOD_DARK, outline=INK)
    for y in range(27, 68, 5):
        d.line((6, y, 12, y), fill=WOOD_LIGHT)
        d.polygon([(12, y - 1), (15, y), (12, y + 1)], fill=OBSIDIAN)
    d.rectangle((138, 24, 145, 70), fill=WOOD_DARK, outline=INK)
    for y in range(28, 68, 10):
        d.ellipse((135, y, 145, y + 8), fill=FLAG, outline=INK)
        d.line((140, y + 1, 140, y + 7), fill=WHITE)
    # the counter across the room, the quartermaster behind it with the book
    d.rectangle((40, 50, 110, 58), fill=WOOD, outline=INK)
    d.rectangle((80, 51, 90, 55), fill=CREAM, outline=INK)
    d.line((85, 51, 85, 55), fill=WOOD_DARK)
    c.place(img, c.figure(quartermaster), 58, 50)
    # crates with the State seal
    for bx, by in ((112, 68), (124, 68), (118, 58)):
        d.rectangle((bx, by, bx + 10, by + 9), fill=WOOD_LIGHT, outline=INK)
        d.ellipse((bx + 3, by + 2, bx + 7, by + 6), fill=FLAG)
    c.rug(d, (64, 62, 86, 86))
    c.place(img, c.figure(admins.cossack), 38, 86)                   # the guard by the door
    c.door_gap(d, 66, 89, 18)
    return img


def pilot_seated(d, x, y, shirt):
    """A pilot at the table, seen from above: head, shoulders and a white scarf."""
    d.rectangle((x - 3, y, x + 3, y + 4), fill=shirt, outline=INK)
    d.line((x - 2, y + 1, x + 2, y + 1), fill=WHITE)
    d.ellipse((x - 2, y - 4, x + 2, y), fill=(60, 40, 30), outline=INK)


def hostel_room():
    img, d = c.room(150, 90, "wood")
    # the bunk room (west): double bunks along the walls
    d.rectangle((60, 8, 62, 60), fill=REDS[1], outline=INK)                  # partition
    for x, y in ((6, 10), (24, 10), (42, 10), (6, 36), (24, 36)):
        d.rectangle((x, y, x + 14, y + 20), fill=WOOD_DARK, outline=INK)
        d.rectangle((x + 1, y + 1, x + 13, y + 9), fill=WHITE_D)
        d.rectangle((x + 1, y + 11, x + 13, y + 19), fill=WHITE_D)
        d.rectangle((x + 1, y + 1, x + 4, y + 4), fill=WHITE)
        d.rectangle((x + 4, y + 4, x + 13, y + 9), fill=FLAG_D)               # blankets
        d.rectangle((x + 4, y + 14, x + 13, y + 19), fill=FLAG_D)
    # Veki's bunk in the south-west corner: her own blanket, tools and engine parts round it
    vx, vy = 6, 64
    d.rectangle((vx, vy, vx + 14, vy + 20), fill=WOOD_DARK, outline=INK)
    d.rectangle((vx + 1, vy + 1, vx + 13, vy + 19), fill=(80, 96, 120))
    d.rectangle((vx + 1, vy + 1, vx + 4, vy + 4), fill=WHITE)
    d.rectangle((24, 70, 34, 76), fill=FLAG, outline=INK)                    # toolbox
    d.line((26, 70, 32, 70), fill=STEEL)
    for gx, gy in ((40, 66), (46, 76), (28, 82)):                             # gears
        d.ellipse((gx - 3, gy - 3, gx + 3, gy + 3), fill=STEEL_DARK, outline=INK)
        d.point((gx, gy), fill=INK)
    d.line((38, 80, 54, 74), fill=STEEL, width=2)                            # a length of pipe
    d.rectangle((48, 62, 56, 68), fill=(70, 74, 84), outline=INK)            # an engine part
    d.line((50, 64, 54, 64), fill=LAVA)
    d.ellipse((22, 60, 26, 64), fill=GLOW, outline=INK)                      # her lamp
    c.place(img, Image.open(ROOT / "assets/art/iskra/npcs/veki.png").convert("RGBA"), 30, 64)
    # the canteen (east): two long tables with benches, pilots eating and drinking
    for ty in (22, 50):
        d.rectangle((72, ty, 128, ty + 8), fill=WOOD, outline=INK)
        d.rectangle((72, ty - 4, 128, ty - 2), fill=WOOD_DARK)
        d.rectangle((72, ty + 10, 128, ty + 12), fill=WOOD_DARK)
        for k, x in enumerate(range(78, 126, 10)):
            if (k + ty) % 3:
                pilot_seated(d, x, ty - 7, admins.BLACK if k % 2 else FLAG_D)
            d.ellipse((x - 1, ty + 2, x + 2, ty + 5), fill=CREAM if k % 2 else (150, 86, 52))
    # the serving hatch with a kvass barrel
    d.rectangle((134, 10, 144, 60), fill=WOOD_DARK, outline=INK)
    d.ellipse((135, 14, 143, 24), fill=(150, 86, 52), outline=INK)
    d.line((135, 19, 143, 19), fill=STEEL_DARK)
    c.door_gap(d, 90, 89, 18)
    return img


def lamellar(d, x, y, w, h):
    """Breecian lamellar: rows of small plates, red and black in turn, laced in white."""
    d.rectangle((x, y, x + w, y + h), fill=OBSIDIAN, outline=INK)
    for row, yy in enumerate(range(y + 1, y + h, 3)):
        for col, xx in enumerate(range(x + 1, x + w, 2)):
            d.rectangle((xx, yy, xx + 1, yy + 1), fill=FLAG if (row + col) % 2 else OBSIDIAN)
        d.line((x + 1, yy + 2, x + w - 1, yy + 2), fill=WHITE_D)


# ---------- the keepers (24x36 figures, like the Admins' sheet) ----------

BROWN = (92, 60, 40)
LEATHER = (118, 74, 44)
LEATHER_D = (84, 52, 32)


def cook():
    """The cook at the food stall: white shirt with an embroidered collar, a long white apron
    with a red folk hem, a small white felt cap, a skewer of lamb in his hand."""
    f = body(skin=admins.SKIN, hair=(40, 30, 28), shirt=WHITE, trousers=(60, 50, 56))
    admins.sleeves(f, WHITE)
    for x in (6, 7, 8, 9):
        f.pt(x, 10, FLAG)
    f.box(5, 12, 10, 19, WHITE_D)                                    # apron
    f.line(5, 19, 10, 19, FLAG)
    f.line(5, 18, 10, 18, WHITE)
    f.box(5, 0, 10, 2, WHITE)                                        # felt cap
    f.line(5, 2, 10, 2, WHITE_D)
    f.line(6, 8, 9, 8, (40, 30, 28))                                 # moustache
    boots(f, admins.BLACK, y=20)
    f.line(13, 9, 13, 16, STEEL)                                     # skewer
    for y in (10, 12, 14):
        f.pt(13, y, BROWN)
        f.pt(14, y, (150, 90, 60))
    f.pt(13, 11, FLAG)
    return f.img


def clothier():
    """The clothier: hair up under a red headscarf, an embroidered white blouse, a black
    laced bodice, a long red skirt, a necklace of old coins and a tape measure round her neck."""
    f = body(skin=admins.SKIN, hair=(50, 34, 30), shirt=WHITE, trousers=FLAG)
    admins.sleeves(f, WHITE)
    for y in (11, 13):                                               # embroidery on the sleeves
        for x in (3, 12):
            f.pt(x, y, FLAG)
    f.box(5, 12, 10, 16, admins.BLACK)                               # bodice
    for y in (13, 15):
        f.pt(7, y, WHITE)
        f.pt(8, y, WHITE)
    for x in range(4, 12):                                           # headscarf, knot at the back
        f.pt(x, 0, FLAG)
        f.pt(x, 1, FLAG_D if x % 3 == 0 else FLAG)
    f.pt(12, 2, FLAG)
    f.pt(13, 3, FLAG)
    for x in (6, 8, 10):                                             # coin necklace
        f.pt(x, 11, GOLD)
    f.pt(5, 10, (230, 210, 120))                                     # tape measure
    f.pt(4, 11, (230, 210, 120))
    f.pt(4, 12, (230, 210, 120))
    for y in range(17, 23):                                          # skirt to the ankles
        w = 1 if y < 20 else 2
        for x in range(5 - w, 11 + w):
            f.pt(x, y, FLAG)
        f.pt(5 - w - 1, y, OUTLINE)
        f.pt(11 + w, y, OUTLINE)
    f.line(3, 21, 12, 21, WHITE)
    f.line(5, 23, 10, 23, admins.BLACK)
    return f.img


def smith():
    """The smith: shaved head, a full black beard, a red neckerchief, a dark shirt with the
    sleeves rolled up, a long leather apron, and a hammer with an obsidian head."""
    f = body(skin=admins.SKIN_TAN, hair=admins.SKIN_TAN, shirt=(56, 50, 56), trousers=(50, 44, 48))
    for y in range(2, 5):
        f.pt(5, y, admins.SKIN_TAN)
        f.pt(10, y, admins.SKIN_TAN)
    f.line(5, 1, 10, 1, OUTLINE)
    for x in range(5, 11):                                           # beard
        f.pt(x, 7, admins.BLACK)
        f.pt(x, 8, admins.BLACK)
    f.line(6, 9, 9, 9, admins.BLACK)
    for y in range(11, 15):                                          # rolled sleeves: bare arms
        for x in (3, 4, 11, 12):
            f.pt(x, y, admins.SKIN_TAN)
    for x in (3, 4, 11, 12):
        f.pt(x, 10, (56, 50, 56))
    f.line(6, 10, 9, 10, FLAG)                                       # neckerchief
    f.box(5, 11, 10, 20, LEATHER)                                    # apron
    f.line(5, 11, 10, 11, LEATHER_D)
    f.pt(7, 15, LEATHER_D)
    f.pt(8, 15, LEATHER_D)
    boots(f, admins.BLACK, y=20)
    f.line(13, 10, 13, 18, WOOD)                                     # hammer
    f.box(12, 7, 15, 10, OBSIDIAN, OUTLINE)
    f.pt(14, 8, OBS_SHEEN)
    return f.img


def quartermaster():
    """The quartermaster: a black coat with red trim to the knee, a white kalpak, a red belt
    with a ring of keys, round spectacles, a grey moustache and the stock book under his arm."""
    f = body(skin=admins.SKIN, hair=admins.GREY, shirt=admins.BLACK, trousers=admins.BLACK)
    admins.sleeves(f, admins.BLACK)
    for y in range(10, 20):                                          # red trim down the front
        f.pt(7, y, FLAG)
    f.line(4, 16, 11, 16, FLAG)                                      # belt
    f.pt(10, 17, STEEL)                                              # keys
    f.pt(11, 18, STEEL)
    f.pt(10, 18, STEEL)
    for y in (17, 18, 19):                                           # coat skirt to the knee
        f.pt(4, y, admins.BLACK)
        f.pt(11, y, admins.BLACK)
    f.box(5, -1, 10, 2, WHITE)                                       # kalpak
    f.line(5, 2, 10, 2, WHITE_D)
    for x in (6, 9):                                                 # spectacles
        f.pt(x, 5, WHITE)
    f.pt(7, 5, OUTLINE)
    f.pt(8, 5, OUTLINE)
    f.line(6, 8, 9, 8, admins.GREY)
    boots(f, admins.BLACK, y=20)
    f.box(12, 12, 14, 16, CREAM, OUTLINE)                            # the stock book
    return f.img


KEEPERS = ((cook, "COOK", "food stall, Bazaar"), (clothier, "CLOTHIER", "Bazaar gallery"),
           (smith, "SMITH", "obsidian forge"), (quartermaster, "QUARTERMASTER", "arsenal"))


# ---------- item icons (16x16, shown at 4x) ----------

def icon():
    return canvas(16, 16)


def i_sword():
    img, d = icon()
    d.line((4, 11, 13, 2), fill=OBSIDIAN, width=2)
    d.line((5, 11, 13, 3), fill=OBS_SHEEN)
    d.point((13, 2), fill=OBS_LIGHT)
    d.line((2, 10, 6, 14), fill=STEEL_DARK, width=2)
    d.line((1, 14, 4, 11), fill=FLAG, width=2)
    d.point((2, 13), fill=WHITE)
    return img


def i_spear():
    img, d = icon()
    d.line((1, 15, 11, 5), fill=WOOD, width=1)
    d.polygon([(10, 4), (14, 1), (12, 6)], fill=OBSIDIAN, outline=INK)
    d.point((12, 3), fill=OBS_LIGHT)
    d.line((9, 7, 10, 6), fill=FLAG)
    return img


def i_bow():
    img, d = icon()
    d.arc((-6, 1, 12, 15), 300, 60, fill=OBSIDIAN, width=2)
    d.line((8, 2, 8, 14), fill=WHITE)
    d.rectangle((10, 7, 11, 9), fill=FLAG)
    d.point((11, 2), fill=OBS_LIGHT)
    d.point((11, 13), fill=OBS_LIGHT)
    return img


def i_arrows():
    img, d = icon()
    for k in range(3):
        x = 3 + k * 4
        d.line((x, 14, x + 2, 4), fill=WOOD_LIGHT)
        d.polygon([(x + 1, 4), (x + 3, 1), (x + 3, 5)], fill=OBSIDIAN)
        d.line((x - 1, 14, x, 12), fill=FLAG)
        d.line((x + 1, 15, x + 1, 13), fill=WHITE)
    return img


def i_lamellar():
    img, d = icon()
    d.polygon([(3, 2), (6, 1), (10, 1), (13, 2), (13, 14), (3, 14)], fill=OBSIDIAN, outline=INK)
    lamellar(d, 4, 3, 8, 10)
    d.rectangle((1, 2, 3, 6), fill=FLAG, outline=INK)
    d.rectangle((13, 2, 15, 6), fill=FLAG, outline=INK)
    d.line((6, 1, 10, 1), fill=WHITE)
    return img


def shirt(base, trim, pattern):
    img, d = icon()
    d.polygon([(4, 2), (6, 1), (10, 1), (12, 2), (15, 6), (13, 7), (12, 5), (12, 14), (4, 14), (4, 5), (3, 7), (1, 6)],
              fill=base, outline=INK)
    if pattern == "cross":
        for x, y in ((7, 4), (9, 4), (8, 5), (7, 6), (9, 6), (8, 8), (7, 10), (9, 10), (8, 11)):
            d.point((x, y), fill=trim)
    else:
        for y in (4, 7, 10):
            d.line((5, y, 11, y), fill=trim)
            d.point((8, y + 1), fill=admins.BLACK)
    d.line((13, 6, 14, 5), fill=trim)
    d.line((2, 5, 3, 6), fill=trim)
    return img


def i_coat():
    img, d = icon()
    grey = (120, 120, 116)
    d.polygon([(4, 1), (12, 1), (14, 5), (13, 15), (3, 15), (2, 5)], fill=grey, outline=INK)
    d.line((8, 2, 8, 15), fill=shade(grey, -30))
    d.rectangle((3, 9, 6, 11), fill=LENOV)                           # the faded green patch
    for y in (5, 8, 11):
        d.point((9, y), fill=WHITE_D)
    return img


def i_skewers():
    img, d = icon()
    for k in range(2):
        y = 5 + k * 5
        d.line((1, y + 3, 15, y - 3), fill=STEEL)
        for j, col in enumerate((BROWN, FLAG, BROWN, (150, 90, 60), BROWN)):
            x = 3 + j * 2
            d.rectangle((x, y + 1 - j, x + 1, y + 2 - j), fill=col)
    return img


def i_bread():
    img, d = icon()
    d.ellipse((1, 4, 15, 13), fill=(214, 160, 90), outline=INK)
    d.ellipse((4, 6, 12, 11), fill=(250, 220, 110))
    d.ellipse((6, 7, 10, 10), fill=WHITE)
    d.point((8, 8), fill=(250, 170, 40))
    return img


def i_soup():
    img, d = icon()
    d.ellipse((1, 4, 15, 14), fill=WHITE_D, outline=INK)
    d.ellipse((3, 5, 13, 11), fill=(150, 20, 50))
    d.ellipse((7, 7, 9, 8), fill=WHITE)
    d.point((5, 8), fill=(110, 150, 70))
    return img


def i_dumplings():
    img, d = icon()
    d.ellipse((0, 6, 16, 15), fill=WHITE, outline=INK)
    for x, y in ((3, 7), (8, 6), (5, 10), (10, 10)):
        d.ellipse((x, y, x + 4, y + 3), fill=CREAM, outline=shade(CREAM, -60))
    d.point((7, 9), fill=(250, 240, 200))
    return img


def i_kvass():
    img, d = icon()
    clay = (150, 86, 52)
    d.ellipse((3, 5, 13, 15), fill=clay, outline=INK)
    d.rectangle((6, 2, 10, 6), fill=clay, outline=INK)
    d.arc((10, 5, 15, 11), 270, 90, fill=INK)
    d.ellipse((5, 1, 11, 3), fill=CREAM)
    d.line((4, 10, 12, 10), fill=WHITE)
    d.point((6, 10), fill=FLAG)
    d.point((10, 10), fill=FLAG)
    return img


ICONS = (
    (i_sword, "Obsidian Sword", "700 gold"), (i_spear, "Obsidian Spear", "800 gold"), (i_bow, "Obsidian Bow", "850 gold"),
    (i_arrows, "Obsidian Arrows", "10 per bundle"), (i_lamellar, "Lamellar Armour", "900 gold"),
    (lambda: shirt(WHITE, FLAG, "cross"), "Folk Shirt (white)", "clothing"),
    (lambda: shirt(FLAG, WHITE, "bands"), "Folk Shirt (red)", "clothing"), (i_coat, "Lenovijan Coat", "clothing"),
    (i_skewers, "Lamb Skewers", "food"), (i_bread, "Cheese Bread", "food"), (i_soup, "Beetroot Soup", "food"),
    (i_dumplings, "Dumplings", "food"), (i_kvass, "Kvass", "food"),
)


# ---------- the sheet ----------

def scaled(img, k):
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def head(d, x, y, text):
    w = d.textlength(text, font=F_HEAD)
    d.rectangle((x - 3, y - 2, x + w + 4, y + 17), fill=GOLD)
    d.text((x, y), text, font=F_HEAD, fill=INK)


def marker(d, x, y, n, r=11):
    d.ellipse((x - r, y - r, x + r, y + r), fill=GOLD, outline=INK, width=2)
    t = str(n)
    d.text((x - d.textlength(t, font=F_HEAD) / 2, y - 9), t, font=F_HEAD, fill=INK)


def note(d, x, y, text, width_chars=46, fill=TEXT, fnt=F_BODY):
    import textwrap
    lines = []
    for para in text.split("\n"):
        lines += textwrap.wrap(para, width_chars) or [""]
    d.multiline_text((x, y), "\n".join(lines), font=fnt, fill=fill, spacing=4)
    return y + len(lines) * (fnt.size + 4 if hasattr(fnt, "size") else 17)


def close_up(img, at, size, sprite_h, outline_box):
    """A 1x crop around a new building, shown at 2x with gold dashes round the building."""
    x0, y0 = at[0] - size[0] // 2, at[1] - size[1] // 2
    crop = img.crop((x0, y0, x0 + size[0], y0 + size[1]))
    big = scaled(crop, 2)
    d = ImageDraw.Draw(big)
    bx0, by0, bx1, by1 = [(v - o) * 2 for v, o in zip(outline_box, (x0, y0, x0, y0))]
    c.dashed(d, [(bx0, by0), (bx1, by0), (bx1, by1), (bx0, by1), (bx0, by0)], GOLD, 8, 5, 3)
    return big


def main():
    plain = city()
    W = 1500
    sheet = Image.new("RGBA", (W, 4000), BG + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((24, 16), "PHOENIX: THE SHOPS (concept for approval, no game code)", font=F_TITLE, fill=GOLD)
    d.text((24, 44), "Five places to buy things, one in each part of the city. Two buildings are new: the obsidian forge "
                     "and the arsenal. Gold dashes mark what is new.", font=F_BODY, fill=TEXT)

    # A: the city map at half size, the five places numbered
    head(d, 24, 76, "A  THE CITY (1/2 size): where each shop is")
    m = plain.resize((plain.width // 2, plain.height // 2), Image.LANCZOS)
    sheet.alpha_composite(m, (24, 102))
    for n, ((x, y), label) in PLACES.items():
        px, py = 24 + x // 2, 102 + y // 2
        marker(d, px, py, n)
    ny = 102
    for n, (_, label) in PLACES.items():
        marker(d, 24 + m.width + 34, ny + 12, n)
        d.text((24 + m.width + 54, ny + 4), label, font=F_BODY, fill=TEXT)
        ny += 30
    note(d, 24 + m.width + 22, ny + 10,
         "1 north-east, 2 south-west, 3 and 4 in the middle, 5 south-east: no two shops stand next to each other.\n\n"
         "The forge takes the place of four small houses on the quarry street, between the quarry and the main "
         "lava channel. A runnel of lava leaves the channel, runs under a grate across the street and feeds the "
         "forge's trough.\n\n"
         "The arsenal stands on the north side of the spaceport apron, east of the control tower, off the parade "
         "route. Two soldiers guard the gate.\n\n"
         "The food keeper and the cloth keeper are already in the Bazaar; the cloth keeper moves up to the gallery "
         "so the two shops are on different floors.\n\n"
         "The soup kitchen is already on the map in the ghetto: the woman at the hatch sells soup for a few coins.",
         width_chars=52)

    # B: the forge
    y = 102 + m.height + 24
    head(d, 24, y, "B  THE OBSIDIAN FORGE (1): in its street at 2x, and inside at 2x")
    f = forge()
    box = (FORGE_AT[0], FORGE_AT[1] - f.height, FORGE_AT[0] + f.width, FORGE_AT[1])
    cu = close_up(plain, (FORGE_AT[0] + 52, FORGE_AT[1] - 30), (240, 150), f.height, box)
    sheet.alpha_composite(cu, (24, y + 28))
    room = scaled(forge_room(), 2)
    sheet.alpha_composite(room, (24 + cu.width + 24, y + 28))
    marker(d, 24 + cu.width + 24 + 75 * 2, y + 28 + 90 * 2 + 4, 1, r=9)
    note(d, 24 + cu.width + room.width + 48, y + 28,
         "Outside: obsidian walls below, red stone above, the forge mouth glowing under a wide arch, a tall "
         "chimney, an anvil on the sign, finished obsidian blocks by the east wall. The door is the arched one "
         "right of the fire.\n\n"
         "Inside: the lava trough along the north wall, two anvils, a quench tub, bellows, raw blocks by the "
         "west wall, a rack of finished blades on the east wall. The smith stands behind the counter by the door.\n\n"
         "Sells iron and the obsidian weapons and arrows.", width_chars=40)

    # C: the arsenal
    y += 28 + cu.height + 24
    head(d, 24, y, "C  THE ARSENAL (2): on the spaceport apron at 2x, and inside at 2x")
    a = arsenal()
    box = (ARSENAL_AT[0], ARSENAL_AT[1] - a.height, ARSENAL_AT[0] + a.width, ARSENAL_AT[1])
    cu = close_up(plain, (ARSENAL_AT[0] + 70, ARSENAL_AT[1] - 26), (240, 150), a.height, box)
    sheet.alpha_composite(cu, (24, y + 28))
    room = scaled(arsenal_room(), 2)
    sheet.alpha_composite(room, (24 + cu.width + 24, y + 28))
    marker(d, 24 + cu.width + 24 + 75 * 2, y + 28 + 90 * 2 + 4, 2, r=9)
    note(d, 24 + cu.width + room.width + 48, y + 28,
         "Outside: a low red stone fortress with two corner towers and a crenellated roof, the State seal (a "
         "phoenix over the volcano) above a barred gate, banners, a rack of spears by the gate and two soldiers "
         "on guard.\n\n"
         "Inside: armour stands with the lamellar armour along the north wall, spear racks west, red shields "
         "east, crates with the seal, the counter with the stock book. The quartermaster stands behind the "
         "counter, a guard by the door.\n\n"
         "Sells iron armour and the Breecian lamellar armour.", width_chars=40)

    # D: the pilots' hostel and the courier hangar
    y += 28 + cu.height + 24
    head(d, 24, y, "D  THE PILOTS' HOSTEL (6) at 2x, inside at 2x; the courier hangar (7), outside only")
    h = hostel()
    s = courier()
    box = (HOSTEL_AT[0], HOSTEL_AT[1] - h.height, HOSTEL_AT[0] + h.width, HOSTEL_AT[1])
    centre, size = (120, 1126), (200, 300)
    cu = close_up(plain, centre, size, h.height, box)
    dd = ImageDraw.Draw(cu)
    ox, oy = centre[0] - size[0] // 2, centre[1] - size[1] // 2
    sx0, sy0 = (COURIER_AT[0] - ox) * 2, (COURIER_AT[1] - s.height - oy) * 2
    c.dashed(dd, [(sx0, sy0), (sx0 + s.width * 2, sy0), (sx0 + s.width * 2, sy0 + s.height * 2), (sx0, sy0 + s.height * 2), (sx0, sy0)], GOLD, 8, 5, 3)
    sheet.alpha_composite(cu, (24, y + 28))
    marker(d, 24 + sx0 + s.width * 2 + 14, y + 28 + sy0 + s.height, 7, r=9)
    marker(d, 24 + (HOSTEL_AT[0] + h.width - ox) * 2 + 16, y + 28 + (HOSTEL_AT[1] - h.height - oy) * 2 + 12, 6, r=9)
    room = scaled(hostel_room(), 2)
    sheet.alpha_composite(room, (24 + cu.width + 24, y + 28))
    marker(d, 24 + cu.width + 24 + 99 * 2, y + 28 + 90 * 2 + 4, 6, r=9)
    note(d, 24 + cu.width + room.width + 48, y + 28,
         "6 Pilots' hostel, in the south-west corner of the spaceport beside the Lasta's pad, away from the "
         "arsenal. Outside: a long red stone house, a windsock on the roof, a white balcony, a bench by the "
         "door and a sign with a winged bed.\n\n"
         "Inside: bunks in the west room; in the east room the canteen, two long tables where Breecian navy "
         "pilots eat and drink, and a serving hatch with a kvass barrel.\n\n"
         "Veki turns down the palace rooms and takes the bunk in the south-west corner, close to the Lasta. "
         "Her toolbox, gears, a length of pipe and an engine part lie round it. She is found here or by the Lasta.\n\n"
         "7 The old hangar on the apron becomes the courier hangar: a red-and-black Breecian courier ship stands "
         "outside it. For a later part of the story; no room for now.", width_chars=40)

    # E: the keepers
    y += 28 + cu.height + 30
    head(d, 24, y, "E  THE KEEPERS (4x)")
    for i, (fn, name, where) in enumerate(KEEPERS):
        x = 24 + i * 150
        spr = scaled(fn(), 4)
        d.rectangle((x, y + 30 + spr.height - 10, x + 130, y + 30 + spr.height + 2), fill=REDS[1])
        sheet.alpha_composite(spr, (x + 65 - spr.width // 2, y + 30))
        for j, (txt, col) in enumerate(((name, GOLD), (where, DIM))):
            tw = d.textlength(txt, font=F_BODY)
            d.text((x + 65 - tw / 2, y + 36 + spr.height + j * 17), txt, font=F_BODY, fill=col)
    note(d, 24 + 4 * 150 + 10, y + 34,
         "Regular heads; each is told apart by clothes and what they carry.\n"
         "Cook: white felt cap, embroidered collar, long apron with a red folk hem, a skewer of lamb.\n"
         "Clothier: red headscarf, embroidered blouse, black laced bodice, long red skirt, a necklace of old "
         "coins and a tape measure.\n"
         "Smith: shaved head, full black beard, red neckerchief, bare arms, leather apron, obsidian hammer.\n"
         "Quartermaster: white kalpak, round spectacles, grey moustache, black coat with red trim, keys on his "
         "belt, the stock book under his arm.", width_chars=84)

    # E: the icons
    y += 30 + 36 * 4 + 50
    head(d, 24, y, "F  NEW ITEMS (4x)")
    for i, (fn, name, sub) in enumerate(ICONS):
        x = 24 + i * 112
        d.rectangle((x, y + 28, x + 100, y + 28 + 76), fill=(56, 48, 74), outline=(90, 80, 110))
        sheet.alpha_composite(scaled(fn(), 4), (x + 18, y + 34))
        for j, (txt, col, fnt) in enumerate(((name, TEXT, F_SMALL), (sub, DIM, F_SMALL))):
            tw = d.textlength(txt, font=fnt)
            d.text((x + 50 - tw / 2, y + 110 + j * 14), txt, font=fnt, fill=col)

    # F: notes
    y += 160
    head(d, 24, y, "G  THE SHOPS AND WHAT THEY SELL")
    end = note(d, 24, y + 28,
         "1 Obsidian forge (smith): Iron Sword 250, Iron Spear 300, Iron Bow 340, Iron Arrows; Obsidian Sword 700 "
         "(power 4, damage 18), Obsidian Spear 800, Obsidian Bow 850, Obsidian Arrows (damage 18, 10 per bundle). "
         "Stronger than iron, weaker than Tvrdium.\n"
         "2 Arsenal (quartermaster): Iron Armour 360; Breecian Lamellar Armour 900 (protection 4, between iron and "
         "Tvrdium).\n"
         "3 Food stall (cook): lamb skewers, cheese bread, beetroot soup, dumplings, kvass. Heals a little more "
         "than Skamp's food and costs a little more.\n"
         "4 Clothier: the white and the red folk shirt, and a grey Lenovijan coat; she does not say where she got "
         "the coat.\n"
         "5 Soup kitchen: watery soup for a few coins, little health; buying a bowl gets a short Lenovijan line.\n"
         "6 Pilots' hostel: no shop. Veki sleeps here instead of the palace; the pilots in the canteen talk about the "
         "war and the navy. 7 Courier hangar: outside only, for later.\n"
         "Map: the city map gets the forge, the runnel, the arsenal, the hostel and the courier ship; the three new "
         "rooms need two more rows of slots below the city, since slot (1,4) went to the library.", width_chars=170)
    # Measure the drawn text so the crop never cuts section G or runs past the canvas.
    bottom = max(end, d.multiline_textbbox((0, 0), "x", font=F_BODY)[3] + end) + 24
    bottom = min(bottom, sheet.height)
    sheet = sheet.crop((0, 0, W, bottom))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT), sheet.size)


if __name__ == "__main__":
    main()
