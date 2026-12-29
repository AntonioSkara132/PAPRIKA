#!/usr/bin/python3
"""Concept sheets: the inside of the Republic escort the Lastans steal from Greblo's cruiser.

The author's design (2026-12-28): smaller than the Lasta, and only one floor.
The room is drawn at the game's own pixel size, 480 by 224, the nose to the east. The Lasta's
control floor is 576 by 288, and she has stairs to other floors.

Two ways lead from the hold to the cockpit, the cabin and the gun passage, so the deck is a loop.

tools/build_dijkhaven_world.py takes room(), props() and floor_mask() for the map's "escort" area.
Writes art/concepts/escort_interior_concept.png (the deck at 3x, labelled) and
art/concepts/escort_interior_concept_levels.png (numbered doors, a cut from the side, the size
beside the Lasta's).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import create_armoury_gpt_concept as ar
import create_cruiser_deck as deck
from create_armoury_gpt_concept import (INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIGHT, WHITE, SHADE, SEAM, IRON, STEEL,
                                         TIN, SILVER, RED, GREEN, IVORY, BROWN, WOOD, TAN, SAND)

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'art/concepts/escort_interior_concept.png'
OUT_LEVELS = ROOT / 'art/concepts/escort_interior_concept_levels.png'
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans"
FONT = ImageFont.truetype(SANS + ".ttf", 13)
BOLD = ImageFont.truetype(SANS + "-Bold.ttf", 13)
HEAD = ImageFont.truetype(SANS + "-Bold.ttf", 20)
BG = (36, 34, 52)
CREAM = (238, 230, 214)
YELLOW = (246, 200, 64)
GLASS = (150, 210, 236)
W, H = 480, 224
FACE = deck.FACE

ROOMS = {
    "engine": (34, 62, 100, 168),
    "hold": (114, 40, 232, 188),
    "cabin": (246, 40, 352, 122),
    "guns": (246, 136, 352, 188),
    "cockpit": (366, 60, 446, 166),
}
# Gaps in the bulkheads, all walkable; the numbers are the levels sheet's.
DOORS = {
    1: (100, 118, 114, 146),
    2: (232, 84, 246, 112),
    3: (232, 156, 246, 184),
    4: (352, 86, 366, 114),
    5: (352, 138, 366, 162),
    6: (148, 188, 188, 206),
}
DOOR_TEXT = {
    1: "Engine room - hold",
    2: "Hold - cabin",
    3: "Hold - gun passage",
    4: "Cabin - cockpit",
    5: "Gun passage - cockpit",
    6: "Ramp: the way in and out",
}


def shell(img):
    """The hull from above, the engines to the west, the nose to the east."""
    b = ar.box
    for y in (84, 146):
        b(2, y - 13, 20, y + 13, IRON, INK)
        b(0, y - 8, 3, y + 8, (250, 180, 80))
    ar.poly(DEEP, (120, 34), (60, 6), (34, 6), (56, 46), edge=INK)                  # the wings' roots
    ar.poly(DEEP, (120, 194), (60, 220), (34, 220), (56, 182), edge=INK)
    ar.line(GOLD, (108, 32), (60, 9), (40, 9))
    ar.line(GOLD, (108, 196), (60, 217), (40, 217))
    outline = [(14, 58), (60, 38), (106, 26), (356, 26), (420, 44), (462, 82), (476, 114), (462, 146),
               (420, 184), (356, 202), (106, 202), (60, 190), (14, 172)]
    ar.poly(NAVY, *outline, edge=INK)
    ar.line(GOLD, *outline, outline[0])
    ar.poly(GLASS, (449, 76), (459, 86), (471, 114), (459, 142), (449, 152), edge=INK)   # the nose glass
    ar.line(WHITE, (453, 86), (462, 104))
    for y in (96, 132):
        ar.line(INK, (449, y), (468, y))


def rooms():
    for l, t, r, b in ROOMS.values():
        ar.box(l - 4, t - 4, r + 4, b + 4, NAVY, INK)
        ar.box(l - 2, t - 2, r + 2, b + 2, None, BRASS)
        deck.plates(l, t, r, b)
    for l, t, r, b in DOORS.values():
        deck.plates(l, t, r, b)
        ar.line(BRASS, (l, t), (r, t)) if r - l < 30 else None
        ar.line(BRASS, (l, b), (r, b)) if r - l < 30 else None
    for name, lamps, ports in (("engine", (67,), ()), ("hold", (132, 216), (174,)), ("cabin", (256, 342), (300,)),
                               ("guns", (), ()), ("cockpit", (376, 436), ())):
        l, t, r, b = ROOMS[name]
        if name == "guns":
            ar.block(l, t, r, t + 9, 3, BLUE, NAVY)                                 # a low inner wall
        else:
            deck.wall_face(l, t, r, lamps, ports)
    # Doors 4 and 2 open beside the wall faces; door 3's sill is striped, as on the cruiser.
    ar.stripes(148, 184, 188)


# ---------- what is painted on the floor and the walls ----------

def fittings():
    ar.disc(88, 74, 5, WHITE, INK)                                                  # the pressure gauge
    ar.line(RED, (88, 74), (91, 71))
    ar.oval(84, 112, 6, 2, SHADE)
    # The Republic's star painted on the hold's floor, scuffed.
    ar.disc(172, 132, 17, None, BRASS)
    ar.poly(BRASS, (172, 119), (176, 128), (185, 132), (176, 136), (172, 145), (168, 136), (159, 132), (168, 128))
    for y in range(190, 206, 4):                                                    # the ramp outside door 6
        ar.line(STEEL, (149, y), (187, y))
    ar.box(251, 48, 312, 58, TIN, INK)                                              # the upper bunk, folded up
    ar.line(IVORY, (254, 51), (309, 51))
    for x in (262, 300):
        ar.line(BRASS, (x, 58), (x, 63))
    for x in (276, 326):                                                            # stools
        ar.disc(x, 112, 4, (150, 34, 40), INK)
    for x in range(318, 328, 4):                                                    # the gun's chain
        ar.disc(x, 176, 2, None, SILVER)
    ar.box(392, 64, 420, 77, SAND, INK)                                             # the star map
    ar.line(RED, (395, 73), (402, 68), (410, 72), (417, 67))


# ---------- what stands on the floor ----------

def engine(y):
    ar.box(38, y + 3, 74, y + 32, SHADE)
    ar.block(36, y, 72, y + 28, 12, TIN, IRON)
    ar.box(42, y + 16, 66, y + 23, (250, 150, 50), INK)
    for x in range(46, 66, 5):
        ar.line(INK, (x, y + 16), (x, y + 23))
    ar.line(BRASS, (37, y + 13), (71, y + 13))


def toolbox():
    ar.box(84, 154, 96, 164, RED, INK)
    ar.line(SILVER, (87, 153), (93, 153))


def rack():
    """Spears and a sword; there are no guns to carry in this world."""
    ar.box(120, 60, 150, 78, WOOD, INK)
    for x in (125, 132, 139):
        ar.line(TAN, (x, 48), (x, 77), width=2)
        ar.poly(SILVER, (x - 2, 50), (x + 1, 43), (x + 3, 50), edge=INK)
    ar.line(SILVER, (146, 58), (146, 72), width=2)
    ar.line(GOLD, (143, 72), (149, 72))


def crates():
    for x, y in ((206, 48), (190, 64), (206, 64)):
        ar.block(x, y + 4, x + 17, y + 21, 6, SAND, WOOD)
        ar.line(BROWN, (x + 2, y + 13), (x + 15, y + 20))


def chest(opened=False):
    """The crew's food chest (EscortFlight puts it in the hold, by the back wall): 24 by 22."""
    img = Image.new("RGBA", (24, 22), (0, 0, 0, 0))
    ar.d = ImageDraw.Draw(img)
    ar.box(1, 9, 22, 21, BROWN, INK)
    ar.line(WOOD, (2, 15), (21, 15))
    if opened:
        ar.box(1, 0, 22, 6, WOOD, INK)                                              # the lid, leaning on the wall
        ar.line(BRASS, (2, 3), (21, 3))
        ar.box(1, 7, 22, 11, INK, INK)
    else:
        ar.box(1, 4, 22, 11, WOOD, INK)
        ar.line(TAN, (2, 5), (21, 5))
        ar.box(10, 9, 13, 14, BRASS, INK)
    for x in (4, 19):
        ar.line(BRASS, (x, 12 if opened else 5), (x, 20))
    return img


def barrel():
    ar.oval(124, 176, 8, 4, SHADE)
    ar.box(117, 158, 131, 176, BROWN, INK)
    ar.oval(124, 158, 7, 3, WOOD, INK)
    ar.line(BRASS, (117, 164), (131, 164))
    ar.line(BRASS, (117, 171), (131, 171))


def stove():
    ar.block(330, 58, 349, 80, 9, STEEL, IRON)
    ar.box(334, 71, 345, 77, (250, 130, 50), INK)
    ar.disc(339, 58, 4, SILVER, INK)
    ar.line(INK, (343, 57), (346, 54))


def table():
    """The fold-down table, with a card game left on it."""
    ar.box(286, 104, 320, 118, SHADE)
    ar.block(284, 100, 318, 116, 11, TAN, WOOD)
    for x, y, c in ((289, 103, WHITE), (295, 105, WHITE), (304, 103, WHITE), (309, 106, RED)):
        ar.box(x, y, x + 3, y + 4, c, INK)


def washroom():
    ar.box(250, 142, 253, 160, BRASS, INK)
    ar.box(253, 142, 270, 146, (150, 34, 40), INK)
    ar.box(256, 149, 266, 159, SILVER, INK)
    ar.oval(261, 149, 5, 2, GLASS, INK)


def gun():
    """The chain-shot gun looks out through the south hull."""
    ar.block(282, 168, 316, 187, 8, TIN, IRON)
    ar.box(293, 180, 305, 206, STEEL, INK)
    ar.box(291, 203, 307, 208, BRASS, INK)
    ar.disc(299, 172, 3, GOLD, INK)


def shot_box():
    ar.block(326, 170, 348, 187, 8, STEEL, DEEP)
    for x in (332, 341):
        ar.disc(x, 174, 3, INK)
        ar.dot(x - 1, 173, SILVER)


def helm():
    ar.block(426, 84, 446, 164, 5, STEEL, DEEP)
    for i, c in enumerate((RED, GOLD, GREEN, GLASS, GOLD, RED, GREEN, GLASS, GOLD)):
        ar.box(430 + i % 2 * 7, 93 + i * 7, 434 + i % 2 * 7, 96 + i * 7, c, INK)
    ar.disc(424, 108, 6, None, BRASS)                                               # the wheel
    ar.line(BRASS, (418, 108), (430, 108))


def seat(y):
    ar.box(402, y + 3, 420, y + 23, SHADE)
    ar.box(400, y, 418, y + 20, NAVY, INK)
    ar.box(399, y - 2, 404, y + 20, BLUE, INK)
    ar.line(GOLD, (406, y + 3), (415, y + 3))


def radio():
    ar.box(386, 148, 397, 164, BROWN, INK)
    ar.disc(391, 153, 3, BRASS, INK)
    ar.line(SILVER, (395, 148), (397, 136))


def props():
    """(foot, sprite, left, how much of its foot is solid), as create_cruiser_deck.props."""
    out = []

    def add(l, t, r, b, solid, draw):
        out.append((b, deck.sprite(r - l + 1, b - t, draw, l, t), l, solid))
    add(35, 86, 75, 121, 34, lambda: engine(88))
    add(35, 128, 75, 163, 34, lambda: engine(130))
    add(83, 152, 97, 166, 8, toolbox)
    add(118, 42, 152, 80, 20, rack)
    add(189, 50, 225, 87, 30, crates)
    add(115, 154, 133, 181, 12, barrel)
    out.append((90, deck.bunk_bed(250, 62).crop((0, 0, 68, 28)), 250, 28))
    add(329, 52, 350, 81, 22, stove)
    add(283, 99, 321, 119, 10, table)
    add(249, 141, 271, 161, 6, washroom)
    out.append((153, out.pop()[1], 249, 6))         # against the wall: MC walks between it and the gun
    add(281, 167, 317, 209, 32, gun)
    add(325, 169, 349, 189, 19, shot_box)
    add(417, 83, 447, 166, 82, helm)
    add(398, 95, 421, 121, 10, lambda: seat(98))
    add(398, 135, 421, 161, 10, lambda: seat(138))
    add(385, 135, 399, 166, 8, radio)
    # One of Greblo's cardboard doubles, put away and forgotten, with its price tag.
    g = Image.open(ROOT / "assets/art/krizmani/greblo.png").convert("RGBA")
    s = Image.new("RGBA", (g.width + 8, g.height + 2), (0, 0, 0, 0))
    f = ImageDraw.Draw(s)
    f.rectangle((1, g.height - 1, g.width + 6, g.height + 1), fill=WOOD, outline=INK)
    s.alpha_composite(g, (3, 0))
    f.line((g.width + 1, g.height - 18, g.width + 6, g.height), fill=TAN)
    f.rectangle((g.width + 1, g.height - 14, g.width + 6, g.height - 10), fill=IVORY, outline=INK)
    out.append((148, s, 218 - s.width // 2, 6))
    return out


# ---------- for the map: the deck in the middle of open space ----------

PAD = (80, 68)          # the area is a whole screen, 640 by 360; round the hull it is clear


def base():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ar.d = ImageDraw.Draw(img)
    shell(img)
    rooms()
    fittings()
    return img


def room():
    img = Image.new("RGBA", (W + PAD[0] * 2, H + PAD[1] * 2), (0, 0, 0, 0))
    img.alpha_composite(base(), PAD)
    return img


def floor_mask():
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    for name, (l, t, r, b) in ROOMS.items():
        d.rectangle((l + 3, t + (12 if name == "guns" else FACE + 5), r - 3, b - 2), fill=255)
    for n, (l, t, r, b) in DOORS.items():
        if n != 6:                                                                  # the ramp is shut in flight
            d.rectangle((l - 6, t + 1, r + 6, b - 1), fill=255)
    out = Image.new("L", (W + PAD[0] * 2, H + PAD[1] * 2), 0)
    out.paste(mask, PAD)
    return out


def interior():
    img = base()
    for foot, s, x, _ in sorted(props(), key=lambda p: p[0]):
        img.alpha_composite(s, (x, foot - s.height))
    return img


PEOPLE = (("assets/art/iskra/npcs/veki.png", 411, 122), ("assets/art/player_plain.png", 172, 142),
          ("assets/art/smokva/donat.png", 266, 116), ("assets/art/skamp/opto.png", 202, 172))


def people(img):
    for path, x, y in sorted(PEOPLE, key=lambda p: p[2]):
        s = Image.open(ROOT / path).convert("RGBA")
        img.alpha_composite(s, (x - s.width // 2, y - s.height))


def tag(d, x, y, text, at, to_left=False):
    w = int(d.textlength(text, font=FONT)) + 10
    d.line((x + w / 2, y + 9, *at), fill=INK, width=4)
    d.line((x + w / 2, y + 9, *at), fill=YELLOW, width=2)
    d.ellipse((at[0] - 3, at[1] - 3, at[0] + 3, at[1] + 3), fill=YELLOW, outline=INK)
    d.rectangle((x, y, x + w, y + 18), fill=(28, 24, 44), outline=CREAM)
    d.text((x + 5, y + 1), text, font=FONT, fill=CREAM)


def overview():
    k = 3
    sheet = Image.new("RGBA", (W * k + 80, H * k + 230), BG)
    d = ImageDraw.Draw(sheet)
    ox, oy = 40, 110
    for i in range(170):                                                            # stars
        v = (i * 7919 + 131) * 48271 % 2147483647
        d.point((v % sheet.width, 60 + v // 7 % (sheet.height - 60)), fill=(150, 150, 180))
    d.text((40, 14), "The stolen escort: one deck, smaller than the Lasta", font=HEAD, fill=YELLOW)
    img = interior()
    people(img)
    sheet.alpha_composite(img.resize((W * k, H * k), Image.NEAREST), (ox, oy))

    def p(x, y):
        return ox + x * k, oy + y * k
    top, low = 62, oy + H * k + 14
    tag(d, 60, top, "ENGINE ROOM: two small engines", p(54, 90))
    tag(d, 350, top, "HOLD: arms rack, crates", p(136, 60))
    tag(d, 700, top, "CABIN: one bunk down, one folded up", p(290, 54))
    tag(d, 1090, top, "COCKPIT: pilot's and gunner's seats", p(409, 100))
    tag(d, 380, low, "RAMP", p(168, 200))
    tag(d, 500, low, "A forgotten cardboard Greblo", p(218, 140))
    tag(d, 770, low, "Washroom: a bucket and a curtain", p(261, 158))
    tag(d, 1070, low, "GUN PASSAGE: the chain-shot gun", p(299, 172))
    d.text((40, low + 34), "MC, Donat, Opto and Veki at their real size. If Opto joined Sevina, he is not aboard.",
           font=FONT, fill=CREAM)
    sheet.convert("RGB").save(OUT)


def number(d, x, y, n):
    d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=YELLOW, outline=INK)
    d.text((x - d.textlength(str(n), font=BOLD) / 2, y - 8), str(n), font=BOLD, fill=INK)


def side_cut(k=2):
    """The deck cut lengthwise and seen from the south."""
    img = Image.new("RGBA", (W, 90), (0, 0, 0, 0))
    ar.d = ImageDraw.Draw(img)
    ar.poly(NAVY, (14, 24), (106, 8), (356, 8), (420, 20), (476, 56), (452, 74), (60, 80), (14, 66), edge=INK)
    ar.box(0, 30, 15, 60, IRON, INK)
    for name, top in (("engine", 26), ("hold", 16), ("cabin", 16), ("cockpit", 24)):
        l, _, r, _ = ROOMS[name]
        ar.box(l, top, r, 66, BLUE, INK)
        ar.box(l, 64, r, 67, STEEL)
    ar.poly(GLASS, (430, 27), (446, 36), (472, 56), (446, 58), edge=INK)
    ar.block(40, 42, 74, 64, 5, TIN, IRON)
    ar.box(46, 52, 68, 58, (250, 150, 50), INK)
    for x in (200, 214):
        ar.box(x, 50, x + 13, 63, WOOD, INK)
    ar.box(250, 52, 310, 57, TIN, INK)
    ar.box(251, 24, 310, 28, TIN, INK)
    ar.block(332, 46, 348, 64, 4, STEEL, IRON)
    ar.box(400, 44, 404, 63, NAVY, INK)
    ar.box(400, 56, 416, 60, NAVY, INK)
    ar.poly(STEEL, (148, 67), (188, 67), (176, 86), (170, 86), edge=INK)
    ar.line(GOLD, (106, 11), (356, 11))
    for path, x in (("assets/art/player_plain.png", 160), ("assets/art/smokva/donat.png", 324),
                    ("assets/art/iskra/npcs/veki.png", 388)):
        s = Image.open(ROOT / path).convert("RGBA")
        img.alpha_composite(s, (x - s.width // 2, 66 - s.height))
    return img.resize((W * k, 90 * k), Image.NEAREST)


def levels():
    sheet = Image.new("RGBA", (1360, 960), BG)
    d = ImageDraw.Draw(sheet)
    d.text((30, 14), "The escort: doors, a cut from the side, and its size", font=HEAD, fill=YELLOW)
    ox, oy, k = 30, 56, 2
    sheet.alpha_composite(interior().resize((W * k, H * k), Image.NEAREST), (ox, oy))
    loop = [(173, 120), (173, 98), (300, 94), (359, 100), (386, 100), (386, 150), (359, 150), (300, 156), (239, 170),
            (173, 170), (173, 120)]
    d.line([(ox + x * k, oy + y * k) for x, y in loop], fill=(228, 52, 44), width=4, joint="curve")
    for n, (l, t, r, b) in DOORS.items():
        number(d, ox + (l + r) // 2 * k, oy + (t + b) // 2 * k, n)
    x, y = 1020, 70
    d.text((x, y), "Doors", font=BOLD, fill=YELLOW)
    for n, text in DOOR_TEXT.items():
        number(d, x + 12, y + 8 + n * 32, n)
        d.text((x + 34, y + n * 32), text, font=FONT, fill=CREAM)
    d.line((x, y + 246, x + 30, y + 246), fill=(228, 52, 44), width=4)
    d.text((x + 40, y + 238), "The loop: two ways from the hold", font=FONT, fill=CREAM)
    d.text((x + 40, y + 256), "to the cockpit, so a fight aboard", font=FONT, fill=CREAM)
    d.text((x + 40, y + 274), "has room to circle.", font=FONT, fill=CREAM)
    d.text((30, 520), "Cut from the side: one floor, no stairs", font=BOLD, fill=YELLOW)
    sheet.alpha_composite(side_cut(), (30, 544))
    d.text((30, 742), "Outside (already drawn, 3x)", font=BOLD, fill=YELLOW)
    s = Image.open(ROOT / "assets/art/fleet_battle/republic_escort.png").convert("RGBA")
    sheet.alpha_composite(s.resize((s.width * 3, s.height * 3), Image.NEAREST), (60, 790))
    d.text((330, 742), "Size beside one floor of the Lasta (same scale)", font=BOLD, fill=YELLOW)
    d.rectangle((330, 770, 330 + 288, 770 + 144), fill=(58, 66, 78), outline=CREAM)
    d.text((340, 776), "Lasta, 576 x 288", font=FONT, fill=CREAM)
    small = interior().resize((W // 2, H // 2), Image.LANCZOS)
    sheet.alpha_composite(small, (660, 786))
    d.text((660, 902), "Escort, 480 x 224, and most of that is hull", font=FONT, fill=CREAM)
    sheet.convert("RGB").save(OUT_LEVELS)


if __name__ == "__main__":
    overview()
    levels()
    area = sum((r - l) * (b - t - (9 if n == "guns" else FACE)) for n, (l, t, r, b) in ROOMS.items())
    print("floor area", area)
