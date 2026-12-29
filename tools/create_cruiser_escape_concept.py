#!/usr/bin/python3
"""Concept sheets: the escape from Greblo's cruiser, after BugBeard's ship hits it.

The author's design (2026-12-27):
- MC presses C again and again until his glitch meter breaks and grows; a long Evade takes him
  out of the Anti-Hacker Handcuffs and through the cell's bars. Opto and Donat stay cuffed.
- Locusts, BugBeard's swarm, are everywhere on the ship.
- BugBeard, Hank and Zeravica fight Sevina, Misko and two or three of the Admins from the
  Phoenix flagship. The Lastans only watch. Who wins is not decided.
- They find Veki in the sick bay, unconscious, and carry her out.
- Raja, the tiger man, fights them; the fight ends when the sprinklers come on.
- Greblo waits at the escort with the keys to the cuffs. MC beats him and takes them.
- If Opto said yes to Sevina, he goes with them as far as the escort and tells them to leave
  without him.

The cruiser is navy and gold like the flagship (create_armoury_gpt_concept.py), and its brig is
the room already in the game (assets/art/dijkhaven/area_brig.png).

Sheet 1 (overview): the cruiser's deck from above, half size; the people at 1x, so they look
large for the rooms. Sheet 2 (levels): a plan with the route coloured, the hall cut through
from the side, the galley closer, the sick bay and the hangar, and the numbered connections.
Writes art/concepts/cruiser_escape_concept.png and art/concepts/cruiser_escape_concept_levels.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from create_armoury_gpt_concept import (INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIGHT, WHITE, IRON, STEEL, TIN,
                                         SILVER, RED, WOOD, TAN, SAND)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/cruiser_escape_concept.png"
OUT_LEVELS = ROOT / "art/concepts/cruiser_escape_concept_levels.png"
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
FONT_B = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 11)

BG = (36, 34, 52)
CREAM = (238, 230, 214)
YELLOW = (246, 200, 64)
FLOOR = (118, 124, 138)
FLOOR_D = (100, 106, 120)
BULK = (44, 52, 92)          # the bulkheads between rooms: navy
TRIM = BRASS
ROUTE = (228, 52, 44)
ENEMY = (120, 210, 80)       # BugBeard's green
LOCUST = [(122, 140, 58), (92, 104, 40), (150, 160, 70)]
WATER = (110, 180, 236)
FIRE = [(250, 150, 40), (252, 222, 90), (222, 80, 40)]

PEOPLE = {
    "mc": "assets/art/player_plain.png",
    "opto": "assets/art/skamp/opto.png",
    "donat": "assets/art/smokva/donat.png",
    "veki": "assets/art/iskra/npcs/veki.png",
    "sevina": "assets/art/republic/sevina.png",
    "greblo": "assets/art/krizmani/greblo.png",
    "misko": "assets/art/republic/clerk_admin.png",
    "samurai": "assets/art/flagship/admins/samurai.png",
    "shieldmaiden": "assets/art/flagship/admins/shieldmaiden.png",
    "warden": "assets/art/flagship/admins/warden.png",
    "bugbeard": "art/concepts/bubobrad/bubobrad_b.png",
    "hank": "art/concepts/bugbeard_crew/hank.png",
    "zeravica": "art/concepts/bugbeard_crew/zeravica.png",
    "raja": "art/concepts/raja_tiger/stage_2.png",
    "raja_wet": "art/concepts/raja_tiger/stage_3.png",
}


def sprite(name, flip=False, lying=False):
    img = Image.open(ROOT / PEOPLE[name]).convert("RGBA")
    if flip:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    if lying:
        img = img.rotate(90, expand=True)
    return img


def put(sheet, name, x, y, flip=False, lying=False, scale=1):
    """A person with their feet at (x, y)."""
    img = sprite(name, flip, lying)
    if scale != 1:
        img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    sheet.alpha_composite(img, (int(x - img.width / 2), int(y - img.height)))


def tag(d, x, y, text, fill=YELLOW, ink=INK):
    w = int(d.textlength(text, font=FONT)) + 8
    d.rectangle((x, y, x + w, y + 13), fill=fill, outline=ink)
    d.text((x + 4, y + 1), text, font=FONT, fill=ink)


def place(d, x, y, text):
    """A place label: dark box, cream letters, as on the Skamp sheet."""
    w = int(d.textlength(text, font=FONT)) + 8
    d.rectangle((x, y, x + w, y + 13), fill=(28, 24, 44), outline=CREAM)
    d.text((x + 4, y + 1), text, font=FONT, fill=CREAM)


def number(d, x, y, n, r=7):
    d.ellipse((x - r, y - r, x + r, y + r), fill=YELLOW, outline=INK)
    t = str(n)
    d.text((x - d.textlength(t, font=FONT_B) / 2, y - 7), t, font=FONT_B, fill=INK)


def dashed(d, points, fill, width=3, dash=8, gap=5):
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        length = max(1.0, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5)
        t = 0.0
        while t < length:
            a = t / length
            b = min(1.0, (t + dash) / length)
            d.line((x0 + (x1 - x0) * a, y0 + (y1 - y0) * a, x0 + (x1 - x0) * b, y0 + (y1 - y0) * b),
                   fill=fill, width=width)
            t += dash + gap


def arrow(d, points, fill, width=4):
    d.line(points, fill=fill, width=width, joint="curve")
    (x0, y0), (x1, y1) = points[-2], points[-1]
    length = max(1.0, ((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5)
    ux, uy = (x1 - x0) / length, (y1 - y0) / length
    d.polygon([(x1 + ux * 8, y1 + uy * 8), (x1 - uy * 7, y1 + ux * 7), (x1 + uy * 7, y1 - ux * 7)], fill=fill)


def plates(d, l, t, r, b, base=FLOOR, seam=FLOOR_D, step=12):
    d.rectangle((l, t, r, b), fill=base)
    for y in range(t, b, step):
        d.line((l, y, r, y), fill=seam)
        off = (y // step % 2) * step
        for x in range(l + off, r, step * 2):
            d.line((x, y, x, min(b, y + step)), fill=seam)


def room(d, l, t, r, b, base=FLOOR, seam=FLOOR_D):
    """A room: plated floor inside a navy bulkhead with a brass line."""
    d.rectangle((l - 4, t - 4, r + 4, b + 4), fill=BULK)
    d.rectangle((l - 2, t - 2, r + 2, b + 2), outline=TRIM)
    plates(d, l, t, r, b, base, seam)


def door(d, x0, y0, x1, y1):
    d.rectangle((x0, y0, x1, y1), fill=FLOOR)
    d.rectangle((x0, y0, x1, y1), outline=GOLD)


def locusts(d, l, t, r, b, count, seed):
    """BugBeard's locusts, scattered."""
    v = seed * 7919 + 13
    for i in range(count):
        v = (v * 1103515245 + 12345) & 0x7FFFFFFF
        x = l + v % max(1, r - l)
        v = (v * 1103515245 + 12345) & 0x7FFFFFFF
        y = t + v % max(1, b - t)
        c = LOCUST[i % 3]
        d.line((x, y, x + 2, y + (i % 2)), fill=c)
        d.point((x + 1, y - 1), fill=(60, 70, 30))


def flames(d, x, y, s=1):
    for i, (dx, h) in enumerate(((0, 9), (4, 13), (8, 8), (11, 11))):
        c = FIRE[i % 3]
        d.polygon([(x + dx * s, y), (x + (dx + 2) * s, y - h * s), (x + (dx + 4) * s, y)], fill=c)


def sprinkler_heads(d, l, t, r, b, step=26, wet=False):
    for y in range(t + 10, b, step):
        for x in range(l + 12, r, step):
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=SILVER, outline=INK)
            if wet:
                for k in range(-1, 2):
                    d.line((x + k * 4, y + 4, x + k * 6, y + 12), fill=WATER)


def bunk(d, x, y, w=36, h=12):
    d.rectangle((x, y, x + w, y + h), fill=IRON, outline=INK)
    d.rectangle((x + 2, y + 2, x + w - 2, y + h - 2), fill=(170, 176, 196))
    d.rectangle((x + 2, y + 2, x + 9, y + h - 2), fill=WHITE)


def crate(d, x, y, s=14):
    d.rectangle((x, y, x + s, y + s), fill=WOOD, outline=INK)
    d.line((x, y, x + s, y + s), fill=TAN)
    d.line((x + s, y, x, y + s), fill=TAN)


def escort_top(sheet, cx, cy, scale=1):
    """A Republic escort from above, nose to the south, navy and gold."""
    img = Image.new("RGBA", (60, 110), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(30, 106), (44, 80), (46, 26), (40, 6), (20, 6), (14, 26), (16, 80)], fill=NAVY, outline=INK)
    d.polygon([(14, 40), (2, 66), (4, 76), (16, 70)], fill=DEEP, outline=INK)                # wings
    d.polygon([(46, 40), (58, 66), (56, 76), (44, 70)], fill=DEEP, outline=INK)
    d.line((30, 10, 30, 100), fill=GOLD)
    d.line((18, 30, 18, 78), fill=BRASS)
    d.line((42, 30, 42, 78), fill=BRASS)
    d.polygon([(30, 98), (37, 84), (23, 84)], fill=(150, 210, 236), outline=INK)            # the canopy
    for ex in (22, 38):                                                                    # engines
        d.rectangle((ex - 4, 2, ex + 4, 8), fill=IRON, outline=INK)
        d.rectangle((ex - 2, 0, ex + 2, 2), fill=(250, 180, 80))
    d.ellipse((26, 46, 34, 54), fill=GOLD, outline=INK)                                    # the star
    if scale != 1:
        img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    sheet.alpha_composite(img, (int(cx - img.width / 2), int(cy - img.height / 2)))


def bugbeard_ship_nose(d, cx, top):
    """The bow of BugBeard's ship, rammed into the hull from above: a green boarding claw."""
    d.polygon([(cx - 90, top), (cx + 90, top), (cx + 60, top + 44), (cx + 20, top + 62), (cx - 20, top + 62),
               (cx - 60, top + 44)], fill=(52, 72, 44), outline=INK)
    d.polygon([(cx - 60, top + 44), (cx - 20, top + 62), (cx + 20, top + 62), (cx + 60, top + 44),
               (cx + 40, top + 38), (cx - 40, top + 38)], fill=(78, 104, 58), outline=INK)
    for x in range(cx - 70, cx + 71, 20):
        d.ellipse((x - 3, top + 12, x + 3, top + 18), fill=ENEMY, outline=INK)
    for dx in (-30, -10, 10, 30):                                                          # the claw's teeth
        d.polygon([(cx + dx - 5, top + 58), (cx + dx + 5, top + 58), (cx + dx, top + 74)], fill=SILVER, outline=INK)


# ---------- the deck, shared by both sheets ----------

# Rooms on the overview map, in its own coordinates (half of the game's pixels).
ROOMS = {
    "engines": (40, 120, 168, 460),
    "brig": (190, 110, 470, 260),
    "bunks": (484, 96, 566, 158),
    "passage": (484, 170, 566, 250),
    "south": (484, 270, 566, 452),
    "wardroom": (190, 290, 330, 444),
    "laundry": (342, 290, 466, 360),
    "pumps": (342, 372, 466, 452),
    "hall": (584, 112, 828, 452),
    "sickbay": (844, 96, 980, 196),
    "chart": (994, 104, 1088, 196),
    "forward": (844, 206, 1090, 220),
    "galley": (844, 232, 996, 342),
    "stores": (844, 354, 996, 458),
    "hangar": (1012, 232, 1172, 452),
    "bridge": (1104, 104, 1178, 196),
}
CATWALK = (584, 112, 828, 150)

# The Lastans' way out, and the numbered doors.
ROUTE_POINTS = [(300, 200), (440, 230), (474, 232), (526, 210), (526, 160), (578, 132), (700, 132), (836, 132),
                (900, 150), (910, 200), (910, 213), (900, 226), (920, 290), (1004, 290), (1060, 300), (1092, 340)]
DOORS = {
    1: ((474, 232), "Brig door: brig -> crew passage"),
    2: ((706, 104), "Hull breach: BugBeard's ship -> the hall (his way in, not the Lastans')"),
    3: ((578, 132), "Catwalk door: crew bunks -> catwalk over the hall"),
    4: ((838, 132), "Sick bay door: catwalk -> sick bay"),
    5: ((910, 226), "Galley door: forward passage -> galley (down from the sick bay's back door)"),
    6: ((1004, 290), "Hangar door: galley -> hangar"),
    7: ((1098, 213), "Bridge stairs: forward passage -> bridge (Sevina's way down to the hall)"),
    8: ((1092, 458), "Hangar doors: hangar -> space (the escort's way out)"),
    9: ((520, 262), "Lower passage: crew passage -> wardroom, laundry, pump room"),
    10: ((830, 380), "Hall's east door: hall floor -> stores -> galley (the way Zeravica's fire spreads)"),
}


def deck(sheet, ox, oy, detail=True):
    """The whole deck at (ox, oy). With detail: props, people, locusts and the route."""
    d = ImageDraw.Draw(sheet)

    def o(points):
        return [(x + ox, y + oy) for x, y in points]

    # The hull: the stern to the west with its engines, the bow to the east.
    hull = o([(20, 86), (1000, 58), (1124, 80), (1212, 196), (1238, 290), (1212, 384), (1124, 500), (1000, 522),
              (20, 494)])
    d.polygon(hull, fill=(30, 36, 66), outline=INK)
    d.line(hull + [hull[0]], fill=GOLD, width=2)
    for y in (150, 270, 400):                                                              # engine nozzles
        d.rectangle((ox - 6, oy + y - 24, ox + 20, oy + y + 24), fill=IRON, outline=INK)
        d.rectangle((ox - 12, oy + y - 16, ox - 6, oy + y + 16), fill=(250, 170, 70))
    for name, (l, t, r, b) in ROOMS.items():
        room(d, l + ox, t + oy, r + ox, b + oy)
    # The brig: the room that is already in the game, at half size.
    l, t, r, b = ROOMS["brig"]
    brig = Image.open(ROOT / "assets/art/dijkhaven/area_brig.png").convert("RGBA")
    sheet.alpha_composite(brig.resize((r - l, b - t), Image.NEAREST), (l + ox, t + oy))
    # Doors: gaps in the bulkheads.
    for x0, y0, x1, y1 in ((466, 222, 488, 242), (520, 154, 532, 174), (520, 246, 532, 274), (568, 122, 588, 142),
                           (826, 122, 848, 142), (900, 192, 920, 210), (900, 216, 920, 236), (992, 280, 1016, 300),
                           (1086, 206, 1108, 220), (826, 372, 848, 388), (468, 300, 488, 316), (468, 400, 488, 416),
                           (328, 360, 346, 376), (1060, 448, 1124, 470), (900, 338, 920, 358)):
        door(d, x0 + ox, y0 + oy, x1 + ox, y1 + oy)
    if not detail:
        return
    # The hall: the catwalk along its north wall, with a railing, over the fight on the floor.
    l, t, r, b = CATWALK
    plates(d, l + ox, t + oy, r + ox, b + oy, (150, 156, 172), (128, 134, 150), 8)
    d.line((l + ox, b + oy, r + ox, b + oy), fill=GOLD, width=2)
    for x in range(l, r, 10):
        d.line((x + ox, b + oy - 6, x + ox, b + oy), fill=BRASS)
    for sx in (600, 812):                                                                   # stairs down
        for k in range(6):
            d.line((sx + ox - 6, 156 + k * 5 + oy, sx + ox + 6, 156 + k * 5 + oy), fill=IRON)
    # The breach in the hull above the hall, and BugBeard's ship rammed into it.
    bugbeard_ship_nose(d, 706 + ox, oy - 4)
    d.polygon(o([(670, 86), (690, 70), (712, 92), (736, 72), (746, 96), (730, 116), (684, 112)]), fill=INK)
    # The fight on the hall floor: fire, Zeravica's; locusts thick round BugBeard.
    flames(d, 620 + ox, 438 + oy, 2)
    flames(d, 700 + ox, 446 + oy)
    flames(d, 600 + ox, 300 + oy)
    d.ellipse((618 + ox, 236 + oy, 686 + ox, 306 + oy), fill=(70, 82, 40))                  # the swarm round him
    locusts(d, 600 + ox, 220 + oy, 720 + ox, 330 + oy, 160, 3)
    # Engines: cylinders.
    l, t, r, b = ROOMS["engines"]
    for y in (150, 270, 400):
        d.rounded_rectangle((l + 10 + ox, y - 28 + oy, r - 10 + ox, y + 28 + oy), 10, fill=IRON, outline=INK)
        d.rectangle((l + 20 + ox, y - 6 + oy, r - 20 + ox, y + 6 + oy), fill=(250, 170, 70))
    # Crew bunks, wardroom, laundry, pumps, stores, chart room, sick bay, galley: their props.
    for i in range(2):
        bunk(d, 490 + ox, 104 + i * 26 + oy, 30, 10)
        bunk(d, 530 + ox, 104 + i * 26 + oy, 30, 10)
    d.rectangle((210 + ox, 340 + oy, 310 + ox, 380 + oy), fill=WOOD, outline=INK)          # the wardroom table
    for x in range(214, 310, 16):
        d.rectangle((x + ox, 330 + oy, x + 8 + ox, 336 + oy), fill=TAN, outline=INK)
        d.rectangle((x + ox, 384 + oy, x + 8 + ox, 390 + oy), fill=TAN, outline=INK)
    d.ellipse((240 + ox, 352 + oy, 252 + ox, 364 + oy), fill=GOLD, outline=INK)
    for x in (356, 392, 428):                                                               # laundry tubs
        d.ellipse((x + ox, 304 + oy, x + 26 + ox, 330 + oy), fill=SILVER, outline=INK)
        d.ellipse((x + 4 + ox, 308 + oy, x + 22 + ox, 326 + oy), fill=WATER)
    for x in (352, 396):                                                                    # pump room tanks
        d.rounded_rectangle((x + ox, 380 + oy, x + 36 + ox, 444 + oy), 8, fill=(70, 120, 170), outline=INK)
        d.line((x + 18 + ox, 380 + oy, x + 18 + ox, 372 + oy), fill=SILVER, width=3)
    d.line((440 + ox, 384 + oy, 440 + ox, 444 + oy), fill=SILVER, width=3)
    for y in range(362, 452, 22):
        for x in range(852, 990, 22):
            crate(d, x + ox, y + oy, 14)
    d.rectangle((1004 + ox, 120 + oy, 1078 + ox, 160 + oy), fill=SAND, outline=INK)        # the chart table
    d.line((1010 + ox, 130 + oy, 1070 + ox, 150 + oy), fill=RED)
    d.polygon(o([(1110, 110), (1150, 110), (1170, 180), (1110, 190)]), fill=(70, 80, 120), outline=INK)
    d.rectangle((1120 + ox, 120 + oy, 1150 + ox, 130 + oy), fill=(150, 210, 236), outline=INK)  # bridge glass
    for x in (856, 900, 944):                                                               # sick bay beds
        d.rectangle((x + ox, 104 + oy, x + 26 + ox, 146 + oy), fill=WHITE, outline=INK)
        d.rectangle((x + 4 + ox, 106 + oy, x + 22 + ox, 114 + oy), fill=(200, 210, 230))
    d.rectangle((952 + ox, 160 + oy, 976 + ox, 190 + oy), fill=(200, 210, 230), outline=INK)  # cabinet
    d.line((960 + ox, 170 + oy, 968 + ox, 170 + oy), fill=RED, width=2)
    d.line((964 + ox, 166 + oy, 964 + ox, 174 + oy), fill=RED, width=2)
    # The galley: stoves, a rack of ducks, sprinkler heads in the ceiling.
    for x in (852, 886):
        d.rectangle((x + ox, 238 + oy, x + 28 + ox, 258 + oy), fill=IRON, outline=INK)
        d.ellipse((x + 6 + ox, 242 + oy, x + 14 + ox, 250 + oy), fill=(250, 120, 60))
    d.line((930 + ox, 240 + oy, 990 + ox, 240 + oy), fill=WOOD, width=2)
    for x in range(934, 990, 12):
        d.ellipse((x + ox, 242 + oy, x + 8 + ox, 252 + oy), fill=(230, 180, 110), outline=INK)
    d.rectangle((870 + ox, 290 + oy, 960 + ox, 304 + oy), fill=WOOD, outline=INK)          # the long table
    sprinkler_heads(d, 846 + ox, 236 + oy, 994 + ox, 340 + oy, 30)
    # The hangar: the escort, the doors to space.
    escort_top(sheet, 1092 + ox, 360 + oy)
    for x in range(1060, 1124, 8):
        d.line((x + ox, 458 + oy, x + 4 + ox, 466 + oy), fill=YELLOW, width=2)
    # Locusts everywhere, thickest by the breach.
    for i, (l, t, r, b) in enumerate(ROOMS.values()):
        locusts(d, l + ox, t + oy, r + ox, b + oy, 70, i + 10)
    locusts(d, 584 + ox, 112 + oy, 828 + ox, 452 + oy, 220, 1)
    locusts(d, 640 + ox, 40 + oy, 780 + ox, 120 + oy, 80, 2)
    # BugBeard's way in: the green arrow, through the breach to the hall floor.
    arrow(d, o([(706, 30), (706, 120), (660, 210)]), ENEMY)
    # The Lastans' way out: the red line.
    dashed(d, o(ROUTE_POINTS), ROUTE, 3)
    # People.
    put(sheet, "mc", 300 + ox, 214 + oy)
    put(sheet, "opto", 272 + ox, 212 + oy)
    put(sheet, "donat", 330 + ox, 212 + oy)
    for name, x, y, flip in (("bugbeard", 652, 300, False), ("hank", 620, 360, False), ("zeravica", 684, 396, False),
                             ("sevina", 790, 250, True), ("misko", 800, 320, True), ("samurai", 750, 300, True),
                             ("shieldmaiden", 746, 380, True), ("warden", 790, 410, True)):
        put(sheet, name, x + ox, y + oy, flip)
    for x in (650, 690, 730):                                                               # the Lastans, watching
        d.ellipse((x - 4 + ox, 128 + oy, x + 4 + ox, 136 + oy), fill=ROUTE, outline=INK)
    put(sheet, "veki", 916 + ox, 140 + oy, lying=True)
    put(sheet, "raja", 930 + ox, 336 + oy)
    put(sheet, "greblo", 1050 + ox, 420 + oy)


def overview():
    width, height = 1290, 760
    sheet = Image.new("RGBA", (width, height), BG + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((20, 12), "THE ESCAPE FROM GREBLO'S CRUISER - after BugBeard's ship hits it. The deck from above, half "
                     "size; people at 1x.", font=FONT, fill=CREAM)
    ox, oy = 26, 60
    deck(sheet, ox, oy)
    d = ImageDraw.Draw(sheet)
    labels = {"engines": "ENGINES", "brig": "BRIG", "bunks": "CREW BUNKS", "passage": "CREW PASSAGE",
              "wardroom": "WARDROOM", "laundry": "LAUNDRY", "pumps": "PUMP ROOM", "sickbay": "SICK BAY",
              "chart": "CHART ROOM", "galley": "GALLEY", "stores": "STORES", "hangar": "HANGAR", "bridge": "BRIDGE"}
    for key, text in labels.items():
        l, t, r, b = ROOMS[key]
        if key == "brig":
            place(d, l + ox + 6, b + oy - 18, text)
        elif key == "forward":
            continue
        else:
            place(d, l + ox + 4, (b + oy - 18) if key not in ("galley", "hangar") else (t + oy + 32), text)
    place(d, 590 + ox, 456 + oy - 30, "THE HALL (floor)")
    place(d, 590 + ox, 152 + oy, "CATWALK")
    place(d, 846 + ox, 196 + oy + 6, "FORWARD PASSAGE")
    place(d, 812 + ox, oy + 2, "BUGBEARD'S SHIP")
    place(d, 488 + ox, 434 + oy, "LOWER PASSAGE")
    for n, ((x, y), _) in DOORS.items():
        number(d, x + ox, y + oy, n)
    # Who is who.
    for text, x, y in (("MC, Opto, Donat (cuffed)", 220, 118), ("BugBeard", 600, 236), ("Hank", 600, 368),
                       ("Zeravica", 648, 404), ("Sevina", 770, 206), ("Misko", 790, 326),
                       ("Admins", 720, 420), ("Veki", 940, 112), ("Raja", 952, 290), ("Greblo + keys", 1016, 426),
                       ("the Lastans watch", 636, 92 + 50)):
        tag(d, x + ox, y + oy, text)
    tag(d, 1104 + ox, 302 + oy, "Opto stays (if he joined)", (230, 230, 240))
    tag(d, 846 + ox, 344 + oy - 20, "sprinklers", WATER)
    y = oy + 540
    notes = [
        "Red: the Lastans' way out. 1 MC breaks the cuffs (C, again and again) and phases through the bars. 3 the "
        "catwalk: they watch BugBeard,",
        "Hank and Zeravica fight Sevina, Misko and the Admins on the floor below. 4 the sick bay: Donat carries "
        "Veki. 5 the galley: Raja, tiger form,",
        "among the ducks; Zeravica's fire reaches the galley and the sprinklers come on. 6 the hangar: MC beats "
        "Greblo for the keys; 8 off in the escort.",
        "Green: BugBeard's way in, through the breach (2). Locusts on every deck. Numbers are doors and stairs; "
        "the same numbers are on the levels sheet.",
    ]
    for i, line_text in enumerate(notes):
        d.text((20, y + i * 15), line_text, font=FONT, fill=CREAM)
    return sheet.crop((0, 0, width, y + len(notes) * 15 + 14))


# ---------- sheet 2 ----------

def plan(sheet, x0, y0):
    """The deck at half the overview's size, the route's rooms coloured."""
    big = Image.new("RGBA", (1260, 560), BG + (255,))
    deck(big, 10, 10, detail=False)
    d = ImageDraw.Draw(big)
    colours = {"brig": (230, 190, 80), "passage": (220, 150, 120), "hall": (220, 120, 100), "sickbay": (240, 240, 250),
               "galley": (230, 170, 90), "hangar": (120, 160, 220), "forward": (220, 150, 120)}
    for key, (l, t, r, b) in ROOMS.items():
        if key in colours:
            d.rectangle((l + 10, t + 10, r + 10, b + 10), fill=colours[key])
    l, t, r, b = CATWALK
    d.rectangle((l + 10, t + 10, r + 10, b + 10), fill=(250, 210, 170))
    dashed(d, [(x + 10, y + 10) for x, y in ROUTE_POINTS], ROUTE, 5, 12, 6)
    small = big.resize((630, 280), Image.NEAREST)
    sheet.alpha_composite(small, (x0, y0))
    d = ImageDraw.Draw(sheet)
    for n, ((x, y), _) in DOORS.items():
        number(d, x0 + (x + 10) // 2, y0 + (y + 10) // 2, n, 6)


def hall_cut(sheet, x0, y0, w=600, h=300):
    """The hall cut through from the south: the catwalk high on the north wall, the fight below."""
    d = ImageDraw.Draw(sheet)
    d.rectangle((x0, y0, x0 + w, y0 + h), fill=(26, 28, 46))
    # The ceiling, with the breach and the sprinkler pipe; the floor.
    d.rectangle((x0, y0, x0 + w, y0 + 26), fill=BULK)
    d.line((x0, y0 + 26, x0 + w, y0 + 26), fill=GOLD, width=2)
    d.polygon([(x0 + 250, y0), (x0 + 268, y0 + 30), (x0 + 296, y0 + 18), (x0 + 330, y0 + 34), (x0 + 350, y0)],
              fill=INK)
    for dx in (-24, -8, 8, 24):
        d.polygon([(x0 + 300 + dx - 6, y0), (x0 + 300 + dx + 6, y0), (x0 + 300 + dx, y0 + 30)], fill=SILVER,
                  outline=INK)
    d.line((x0, y0 + 36, x0 + w, y0 + 36), fill=SILVER, width=3)                           # sprinkler pipe
    for x in range(x0 + 20, x0 + w, 50):
        d.rectangle((x - 2, y0 + 36, x + 2, y0 + 42), fill=SILVER, outline=INK)
    plates(d, x0, y0 + h - 30, x0 + w, y0 + h, FLOOR, FLOOR_D, 10)
    # The north wall behind, plated; the catwalk across it with a railing.
    plates(d, x0, y0 + 28, x0 + w, y0 + h - 30, (60, 66, 96), (50, 56, 84), 20)
    d.rectangle((x0, y0 + 108, x0 + w, y0 + 116), fill=IRON, outline=INK)
    for x in range(x0, x0 + w, 12):
        d.line((x, y0 + 92, x, y0 + 108), fill=BRASS)
    d.line((x0, y0 + 92, x0 + w, y0 + 92), fill=GOLD, width=2)
    for x in (x0 + 30, x0 + w - 60):                                                       # stairs to the floor
        for k in range(10):
            d.rectangle((x + k * 3, y0 + 116 + k * 15, x + k * 3 + 30, y0 + 120 + k * 15), fill=IRON, outline=INK)
    # The Lastans, crouched behind the railing.
    for i, name in enumerate(("opto", "mc", "donat")):
        put(sheet, name, x0 + 150 + i * 40, y0 + 108, scale=2)
    d.rectangle((x0 + 124, y0 + 94, x0 + 276, y0 + 107), fill=(60, 66, 96))               # the railing's plate
    d.line((x0 + 124, y0 + 93, x0 + 276, y0 + 93), fill=GOLD, width=2)
    # The fight below.
    d.ellipse((x0 + 60, y0 + 160, x0 + 170, y0 + 268), fill=(70, 82, 40))
    locusts(d, x0 + 40, y0 + 30, x0 + 260, y0 + h - 30, 260, 5)
    locusts(d, x0, y0 + 30, x0 + w, y0 + h - 30, 140, 6)
    put(sheet, "bugbeard", x0 + 110, y0 + h - 30, scale=2)
    put(sheet, "hank", x0 + 190, y0 + h - 30, scale=2)
    put(sheet, "zeravica", x0 + 250, y0 + h - 30, scale=2)
    flames(d, x0 + 276, y0 + h - 30, 2)
    flames(d, x0 + 20, y0 + h - 30, 2)
    for name, x in (("samurai", 350), ("shieldmaiden", 404), ("sevina", 470), ("misko", 520), ("warden", 568)):
        put(sheet, name, x0 + x, y0 + h - 30, flip=True, scale=2)
    arrow(d, [(x0 + 300, y0 + 6), (x0 + 300, y0 + 50), (x0 + 180, y0 + 150)], ENEMY, 3)


def galley_close(sheet, x0, y0):
    """The galley at 2x: Raja among the ducks, fire coming in, the sprinklers on."""
    w, h = 330, 170
    img = Image.new("RGBA", (w, h), BG + (255,))
    d = ImageDraw.Draw(img)
    room(d, 6, 6, w - 7, h - 7)
    for x in (16, 60):
        d.rectangle((x, 12, x + 36, 36), fill=IRON, outline=INK)
        d.ellipse((x + 8, 16, x + 18, 26), fill=(250, 120, 60))
        d.ellipse((x + 20, 16, x + 30, 26), fill=(60, 60, 70))
    d.line((130, 14, 316, 14), fill=WOOD, width=3)
    for x in range(136, 316, 16):
        d.line((x + 5, 14, x + 5, 20), fill=INK)
        d.ellipse((x, 20, x + 11, 34), fill=(230, 180, 110), outline=INK)
        d.line((x + 3, 20, x + 2, 17), fill=(230, 180, 110))                               # the legs, tied
        d.line((x + 8, 20, x + 9, 17), fill=(230, 180, 110))
    d.rectangle((60, 100, 230, 116), fill=WOOD, outline=INK)
    for x in range(66, 230, 22):
        d.ellipse((x, 102, x + 10, 112), fill=WHITE, outline=INK)
    d.ellipse((150, 96, 166, 108), fill=(230, 180, 110), outline=INK)                      # a duck, half eaten
    d.line((156, 96, 162, 104), fill=WHITE)
    flames(d, w - 60, h - 10)
    flames(d, w - 40, h - 14)
    locusts(d, 8, 8, w - 8, h - 8, 120, 9)
    sprinkler_heads(d, 8, 8, w - 8, h - 8, 58, wet=True)
    big = img.resize((w * 2, h * 2), Image.NEAREST)
    sheet.alpha_composite(big, (x0, y0))
    put(sheet, "raja_wet", x0 + 420, y0 + 300, scale=2)
    put(sheet, "mc", x0 + 200, y0 + 300, scale=2)
    put(sheet, "donat", x0 + 120, y0 + 330, scale=2)
    put(sheet, "veki", x0 + 120, y0 + 290, lying=True, scale=2)
    d = ImageDraw.Draw(sheet)
    number(d, x0 + 4 * 2 + 160, y0 + 8, 5)
    number(d, x0 + w * 2 - 8, y0 + 220, 6)


def sick_bay(sheet, x0, y0):
    w, h = 150, 110
    img = Image.new("RGBA", (w, h), BG + (255,))
    d = ImageDraw.Draw(img)
    room(d, 6, 6, w - 7, h - 7, (196, 200, 214), (176, 180, 196))
    for x in (14, 54, 94):
        d.rectangle((x, 14, x + 30, 60), fill=WHITE, outline=INK)
        d.rectangle((x + 4, 16, x + 26, 26), fill=(200, 210, 230))
    d.rectangle((112, 72, 138, 98), fill=(200, 210, 230), outline=INK)
    d.line((120, 85, 130, 85), fill=RED, width=2)
    d.line((125, 80, 125, 90), fill=RED, width=2)
    d.rectangle((20, 78, 60, 96), fill=SILVER, outline=INK)                               # the medics' trolley
    locusts(d, 8, 8, w - 8, h - 8, 40, 11)
    big = img.resize((w * 2, h * 2), Image.NEAREST)
    sheet.alpha_composite(big, (x0, y0))
    put(sheet, "veki", x0 + 138, y0 + 100, lying=True, scale=2)
    d = ImageDraw.Draw(sheet)
    number(d, x0 + 6, y0 + 60, 4)
    number(d, x0 + 150, y0 + h * 2 - 6, 5)


def hangar(sheet, x0, y0):
    w, h = 170, 140
    img = Image.new("RGBA", (w, h), BG + (255,))
    d = ImageDraw.Draw(img)
    room(d, 6, 6, w - 7, h - 7)
    for x in range(40, 130, 8):
        d.line((x, h - 9, x + 4, h - 4), fill=YELLOW, width=2)
    crate(d, 14, 14, 16)
    crate(d, 14, 34, 16)
    d.rectangle((140, 14, 160, 40), fill=IRON, outline=INK)                               # fuel lines
    d.line((150, 40, 120, 70), fill=SILVER, width=2)
    locusts(d, 8, 8, w - 8, h - 8, 50, 12)
    big = img.resize((w * 2, h * 2), Image.NEAREST)
    sheet.alpha_composite(big, (x0, y0))
    escort_top(sheet, x0 + 170, y0 + 140, 2)
    put(sheet, "greblo", x0 + 70, y0 + 230, scale=2)
    put(sheet, "opto", x0 + 290, y0 + 200, flip=True, scale=2)
    d = ImageDraw.Draw(sheet)
    number(d, x0 + 8, y0 + 60, 6)
    number(d, x0 + 170, y0 + h * 2 - 6, 8)


def levels():
    width, height = 1420, 1180
    sheet = Image.new("RGBA", (width, height), BG + (255,))
    d = ImageDraw.Draw(sheet)
    tag(d, 20, 12, "THE DECK (plan, half the overview): the route's rooms coloured")
    plan(sheet, 20, 34)
    d.text((20, 322), "Gold: the brig. Pale orange: the catwalk, high on the hall's north wall. Red: the hall's "
                      "floor, where they fight.", font=FONT, fill=CREAM)
    d.text((20, 337), "White: the sick bay. Orange: the galley. Blue: the hangar.", font=FONT, fill=CREAM)

    tag(d, 680, 12, "THE HALL, CUT THROUGH (looking north), people at 2x")
    hall_cut(sheet, 680, 34, 720, 300)
    d.text((680, 342), "BugBeard's ship has rammed the ceiling; his crew dropped in through the breach (2). "
                       "The Lastans crouch on the catwalk", font=FONT, fill=CREAM)
    d.text((680, 357), "and watch BugBeard, Hank and Zeravica against Sevina, Misko and the Admins. Who wins is "
                       "not decided.", font=FONT, fill=CREAM)

    tag(d, 20, 392, "THE GALLEY, CLOSER (2x)")
    galley_close(sheet, 20, 414)
    d.text((20, 760), "Raja, the tiger man, was eating the officers' ducks. He fights MC; Zeravica's fire comes "
                      "in from the hall and", font=FONT, fill=CREAM)
    d.text((20, 775), "sets off the sprinklers, and Raja runs off soaked (as drawn). Donat carries Veki, "
                      "his hands still cuffed.", font=FONT, fill=CREAM)

    tag(d, 720, 392, "SICK BAY (2x)")
    sick_bay(sheet, 720, 414)
    d.text((720, 640), "Veki on the middle bed, unconscious.", font=FONT, fill=CREAM)
    d.text((720, 655), "Locusts on the sheets.", font=FONT, fill=CREAM)

    tag(d, 1060, 392, "HANGAR (2x)")
    hangar(sheet, 1050, 414)
    d.text((1050, 700), "Greblo waits by the escort with the keys.", font=FONT, fill=CREAM)
    d.text((1050, 715), "MC beats him. If Opto joined Sevina, he", font=FONT, fill=CREAM)
    d.text((1050, 730), "stops at the ship and tells them to go.", font=FONT, fill=CREAM)

    tag(d, 20, 806, "CONNECTIONS (numbers on both sheets)")
    for i, (n, (_, text)) in enumerate(DOORS.items()):
        d.text((20, 828 + i * 15), f"{n}  {text}", font=FONT, fill=CREAM)
    return sheet.crop((0, 0, width, 828 + len(DOORS) * 15 + 16))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    overview().convert("RGB").save(OUT)
    levels().convert("RGB").save(OUT_LEVELS)
    print(OUT.relative_to(ROOT))
    print(OUT_LEVELS.relative_to(ROOT))


if __name__ == "__main__":
    main()
