#!/usr/bin/python3
"""Concept sheet for two optional clues in Julius's palace on Ambar.

1. A ledger on the desk of a new office. The office door is new: it goes into the back wall of the
   portrait gallery, between the two niches. The ledger is Julius's account book for his dealings with
   Breecia over the KinderYouth. It is plain bookkeeping (dates, counts, sums, "Phoenix: paid / owed").
   The player only understands it later, in Breecia.
2. An empty cell: a small room behind a new low door in the south wall of the basement kitchen's
   pantry nook. Children's things were left behind.

Both are found after the Sokoli fights and before the ballroom. Neither has a fight.

The gallery and the kitchen are drawn by calling palace_gallery(office_door=False) and
palace_kitchen(low_door=False) from build_ambar_world.py, then the new doors are painted over.
The builder uses the same functions for the game map: office_door() and add_low_door() for the
doors, office() and cell() (without the people) for the two rooms, and ledger_book() for the
pages the player reads.
The office, the ledger and the cell are new. Rooms are seen from above, drawn at 1x and shown at 2x
(the cell and the pantry close-up at 4x, the ledger at 3x), as on ambar_concept_levels.png.

Writes art/concepts/ambar_ledger_concept.png. Deterministic.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw, ImageFont

import create_ambar_concept as c
import build_ambar_world as bw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/ambar_ledger_concept.png"
FONT = c.FONT
INK, GOLD, CREAM = c.INK, c.GOLD, c.CREAM
BG = (40, 34, 58, 255)
SW, SH = 1360, 1460

MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
MONO_B = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
INK_PEN = (38, 36, 66)           # ink in the ledger
PENCIL = (110, 110, 120)
CHALK = [(250, 248, 240), (250, 214, 120), (244, 160, 186), (140, 190, 240), (160, 220, 150)]


def mono(size, bold=False):
    try:
        return ImageFont.truetype(MONO_B if bold else MONO, size)
    except OSError:
        return FONT.font_variant(size=size)


# ---------- the gallery with the new office door ----------

DOOR_X0, DOOR_X1 = 143, 157          # the new door in the gallery's back wall (centre 150)
NEW_PORTRAITS = (126, 162)           # the two portraits that moved off the door (were 134 and 154)
OLD_PORTRAITS = (134, 154)
OLD_SCONCE = 146                     # the back-wall sconce that sat where the door goes
NEW_SCONCES = (137, 163)
GILT, GILT_D = (222, 186, 96), (160, 124, 52)


def gallery_portrait(d, x, y, k, w=12, h=10):
    """Same frame as the portraits in palace_gallery() (that function keeps its own copy inside)."""
    d.rectangle((x, y, x + w, y + h), fill=GILT, outline=INK)
    d.rectangle((x + 1, y + 1, x + w - 1, y + h - 1), outline=GILT_D)
    d.rectangle((x + 2, y + 2, x + w - 2, y + h - 2), fill=((60, 50, 64), (40, 60, 52), (70, 40, 50))[k % 3])
    mx = x + w // 2
    suit = (c.CREAM_ST, c.WINE_L, c.BOTTLE_L, c.SILVER)[k % 4]
    d.rectangle((mx - 1, y + 3, mx + 1, y + 4), fill=(222, 170, 130))
    d.rectangle((mx - 2, y + 5, mx + 2, y + h - 2), fill=suit)
    if k % 4 == 0:
        d.rectangle((mx - 2, y + 2, mx + 2, y + 2), fill=c.CREAM_ST)
        d.point((mx, y + 6), fill=c.WINE)


def gallery_with_door():
    orig_glow = c.glow

    def glow_without_door_sconce(img, x, y, r, color=c.AMBER_L, a=70):
        if (x, y) != (OLD_SCONCE, 17):
            orig_glow(img, x, y, r, color, a)

    c.glow = glow_without_door_sconce
    try:
        img = bw.palace_gallery(office_door=False)[0].copy()
    finally:
        c.glow = orig_glow
    d = ImageDraw.Draw(img)
    for x in OLD_PORTRAITS:                                              # take the two portraits off the wall
        img.paste((0, 0, 0, 0), (x, 3, x + 13, 14))
    img.paste(img.getpixel((140, 17)), (OLD_SCONCE - 1, 15, OLD_SCONCE + 2, 18))   # and the sconce
    d.rectangle((OLD_SCONCE - 1, 15, OLD_SCONCE + 1, 16), fill=c.CREAM_STS)
    d = ImageDraw.Draw(img)
    for k, x in zip((4, 5), NEW_PORTRAITS):
        gallery_portrait(d, x, 3, k)
    for x in NEW_SCONCES:
        c.glow(img, x, 17, 6, a=55)
        d = ImageDraw.Draw(img)
        d.rectangle((x - 1, 15, x + 1, 17), fill=c.AMBER, outline=INK)
    office_door(d)
    return img


def office_door(d):
    """The office door in the gallery's back wall: cream frame, bottle-green leaf, silver
    handle, like the door from the hall. build_ambar_world.palace_gallery() draws it too."""
    d.rectangle((DOOR_X0 - 1, 3, DOOR_X1 + 1, 16), fill=c.CREAM_STL, outline=INK)
    d.rectangle((DOOR_X0 + 1, 5, DOOR_X1 - 1, 16), fill=c.BOTTLE, outline=INK)
    d.rectangle((DOOR_X0 + 3, 7, DOOR_X1 - 3, 14), outline=c.BOTTLE_L)
    d.line((150, 7, 150, 14), fill=c.BOTTLE_D)
    d.rectangle((152, 11, 153, 12), fill=c.SILVER_L)


# ---------- the office ----------

OW, OH = 160, 126


LEDGER_ON_DESK = (79, 29)            # top left of the open ledger on the office desk
LEDGER_SIZE = (19, 12)


def ledger_on_desk(d, x=LEDGER_ON_DESK[0], y=LEDGER_ON_DESK[1]):
    """The open ledger as it lies on the desk, its top left at (x, y)."""
    d.rectangle((x, y, x + 18, y + 11), fill=c.WINE, outline=INK)
    d.rectangle((x + 1, y + 1, x + 9, y + 10), fill=(246, 240, 222))
    d.rectangle((x + 10, y + 1, x + 17, y + 10), fill=(246, 240, 222))
    d.line((x + 9, y + 1, x + 9, y + 10), fill=c.CREAM_STD)
    for dy in (3, 5, 7, 9):
        d.line((x + 2, y + dy, x + 8, y + dy), fill=(150, 160, 190))
        d.line((x + 11, y + dy, x + 16, y + dy), fill=(150, 160, 190))


def office(people=True, ledger=True):
    """A study for Julius: a desk with a ledger on it, a shelf of old ledgers, two visitor chairs.
    The door is in the south wall, so the party comes in facing the desk. The game draws it
    without the party, and without the ledger, which the world script places as its own
    sprite so that it can be taken."""
    random.seed(31)
    img = Image.new("RGBA", (OW, OH), (0, 0, 0, 0))
    poly = [(6, 14), (154, 14), (154, 120), (6, 120)]
    img.alpha_composite(c.shaped_floor(OW, OH, poly, (150, 108, 76), "boards", seed=31))
    d = ImageDraw.Draw(img)
    # north wall face: two tall windows with wine curtains, Julius in the middle
    for x in (26, 118):
        d.rectangle((x, 3, x + 16, 13), fill=c.GLASS_AMBER, outline=INK)
        d.line((x + 8, 3, x + 8, 13), fill=c.AMBER_D)
        d.rectangle((x - 3, 2, x, 13), fill=c.WINE, outline=INK)
        d.rectangle((x + 17, 2, x + 20, 13), fill=c.WINE, outline=INK)
    c.portrait(d, 76, 2)
    d.rectangle((74, 12, 85, 13), fill=c.SILVER)
    # wine carpet
    d.rectangle((38, 48, 122, 108), fill=c.WINE, outline=c.WINE_D)
    d.rectangle((42, 52, 118, 104), outline=c.WINE_L)
    # shelves of ledgers: west wall, and a cabinet on the east wall
    d.rectangle((8, 36, 20, 112), fill=c.WOOD_D, outline=INK)
    for y in range(40, 110, 7):
        d.line((9, y + 5, 19, y + 5), fill=c.WOOD_L)
        for x, col in ((10, c.BOTTLE), (13, c.WINE), (16, c.SILVER_D)):
            d.rectangle((x, y, x + 2, y + 4), fill=col)
    d.rectangle((140, 60, 152, 96), fill=c.WOOD, outline=INK)
    for y in (64, 76, 88):
        d.rectangle((142, y, 150, y + 9), fill=c.WOOD_L, outline=c.WOOD_D)
        d.point((146, y + 4), fill=c.SILVER_L)
    # plants in the north corners, a globe in the north-east
    img.alpha_composite(c.box_hedge(), (8, 16))
    img.alpha_composite(c.box_hedge(), (136, 16))
    d = ImageDraw.Draw(img)
    d.ellipse((124, 28, 134, 38), fill=(90, 150, 200), outline=INK)
    d.arc((125, 29, 133, 37), 200, 300, fill=c.KIWI_G)
    d.rectangle((127, 38, 131, 41), fill=c.SILVER, outline=INK)
    # the chair behind the desk
    d.rectangle((68, 16, 88, 25), fill=c.WINE_L, outline=INK)
    d.rectangle((70, 16, 86, 18), fill=c.WINE_D)
    # the desk: dark wood, green leather top, silver edge
    d.rectangle((46, 26, 114, 44), fill=c.WOOD_D, outline=INK)
    d.rectangle((48, 28, 112, 40), fill=c.BOTTLE_D)
    d.rectangle((49, 29, 111, 39), fill=c.BOTTLE)
    d.line((46, 44, 114, 44), fill=c.SILVER)
    d.rectangle((54, 30, 64, 37), fill=c.WHITE, outline=INK)                 # papers
    d.line((56, 32, 62, 32), fill=PENCIL)
    d.line((56, 34, 62, 34), fill=PENCIL)
    d.ellipse((68, 33, 72, 37), fill=c.SILVER, outline=INK)                  # inkwell
    d.point((70, 35), fill=INK_PEN)
    d.ellipse((101, 30, 107, 36), fill=c.BOTTLE_L, outline=INK)              # green desk lamp
    c.glow(img, 104, 33, 7, a=60)
    d = ImageDraw.Draw(img)
    d.rectangle((103, 32, 105, 34), fill=c.AMBER_L)
    # the ledger, open, in the middle of the desk
    if ledger:
        ledger_on_desk(d)
    # visitor chairs, a rug-edge cabinet-free floor, a waste bin
    for x in (62, 90):
        d.rectangle((x, 56, x + 10, 66), fill=c.CREAM_ST, outline=INK)
        d.rectangle((x + 1, 64, x + 9, 66), fill=c.CREAM_STD)
    d.ellipse((30, 94, 38, 102), fill=c.SILVER_D, outline=INK)
    d.ellipse((32, 96, 36, 100), fill=(60, 56, 64))
    # the door in the south wall, same green door as in the gallery
    d.rectangle((70, 114, 84, 122), fill=c.CREAM_STL, outline=INK)
    d.rectangle((72, 114, 82, 121), fill=c.BOTTLE, outline=INK)
    d.rectangle((80, 117, 81, 118), fill=c.SILVER_L)
    if people:
        c.party(img, 77, 112)
    return img


# ---------- the ledger ----------

LEFT_ROWS = [
    ("head", "BREECIA / KinderYouth", None, None),
    ("cols", "date", "no.", "sum"),
    ("row", "97-03-03", "KY x12", "480,000"),
    ("row", "97-03-17", "KY x9", "360,000"),
    ("row", "97-04-02", "KY x15", "600,000"),
    ("total", "Phoenix: paid", None, "1,440,000"),
]
RIGHT_ROWS = [
    ("row", "97-04-21", "KY x7", "280,000"),
    ("total", "Phoenix: owed", None, "280,000"),
    ("note", "Carried to p. 16", None, None),
]
LEDGER_TEXT = [r[1] if r[2] is None else "  ".join(x for x in r[1:] if x) for r in LEFT_ROWS + RIGHT_ROWS]


def ledger_book():
    """The open ledger: shapes drawn at 1x, scaled 3x, then the page text drawn at 3x."""
    S, w, h = 3, 340, 172
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(base)
    d.ellipse((4, 150, 336, 170), fill=(0, 0, 0, 80))
    d.rectangle((0, 4, w - 1, 158), fill=c.WINE, outline=INK)               # leather cover
    d.rectangle((2, 6, w - 3, 156), outline=c.WINE_L)
    for x, y in ((0, 4), (w - 1, 4), (0, 158), (w - 1, 158)):               # silver corners
        sx, sy = (1 if x == 0 else -1), (1 if y == 4 else -1)
        d.polygon([(x, y), (x + 14 * sx, y), (x, y + 14 * sy)], fill=c.SILVER, outline=INK)
    paper = (246, 240, 222)
    for x0, x1 in ((8, 170), (170, 332)):
        d.rectangle((x0, 10, x1, 152), fill=paper, outline=INK)
        d.rectangle((x0, 153, x1, 155), fill=c.CREAM_STS, outline=INK)       # page edges
        d.line((x0 + 2, 154, x1 - 2, 154), fill=c.CREAM_STD)
    for k in range(10):                                                      # shade towards the spine
        shade = 8 * (10 - k)
        d.line((169 - k, 11, 169 - k, 151), fill=tuple(max(0, v - shade // 2) for v in paper))
        d.line((171 + k, 11, 171 + k, 151), fill=tuple(max(0, v - shade // 2) for v in paper))
    d.line((170, 10, 170, 152), fill=c.CREAM_STD)
    rows_y = [24 + 18 * i for i in range(7)]                                 # ruled lines under each text row
    for ry in rows_y:
        for x0, x1 in ((14, 160), (180, 326)):
            d.line((x0, ry + 15, x1, ry + 15), fill=(176, 190, 204))
    for x0 in (14, 180):                                                     # red margin and column rules
        d.line((x0 + 50 - 2, 12, x0 + 50 - 2, 150), fill=(214, 140, 140))
        d.line((x0 + 82, 12, x0 + 82, 150), fill=(214, 140, 140))
    d.polygon([(165, 152), (170, 152), (170, 168), (167, 165), (165, 168)], fill=c.BOTTLE, outline=INK)   # ribbon
    # a few pencil ticks in the margin
    for ry in (rows_y[2], rows_y[3], rows_y[4]):
        d.line((9, ry + 8, 11, ry + 10), fill=PENCIL)
        d.line((11, ry + 10, 14, ry + 3), fill=PENCIL)
    img = base.resize((w * S, h * S), Image.NEAREST)
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    f, fb, fs = mono(22), mono(22, True), mono(16)

    def put_page(rows, x0, first_row):
        for i, (kind, a, b, cc) in enumerate(rows):
            ry = rows_y[first_row + i] + 15
            jit = rng.randint(-1, 1)
            y = ry * S - 5 + jit
            xa = (x0 + 4) * S
            if kind == "head":
                d.text((xa, y), a, font=fb, fill=INK_PEN, anchor="ls")
                d.line((xa, y + 6, xa + int(d.textlength(a, font=fb)), y + 6), fill=INK_PEN, width=2)
            elif kind == "cols":
                for txt, xx, anc in ((a, xa, "ls"), (b, (x0 + 84) * S, "ls"), (cc, (x0 + 146) * S, "rs")):
                    d.text((xx, y), txt, font=fs, fill=PENCIL, anchor=anc)
            else:
                d.text((xa, y), a, font=f, fill=INK_PEN, anchor="ls")
                if b:
                    d.text(((x0 + 84) * S, y), b, font=f, fill=INK_PEN, anchor="ls")
                if cc:
                    d.text(((x0 + 148) * S, y), cc, font=f, fill=INK_PEN, anchor="rs")
                if kind == "total":
                    ex = (x0 + 148) * S
                    d.line((ex - 100, y + 8, ex, y + 8), fill=INK_PEN, width=2)
                    d.line((ex - 100, y + 13, ex, y + 13), fill=INK_PEN, width=2)

    put_page(LEFT_ROWS, 14, 0)
    put_page(RIGHT_ROWS, 180, 0)
    d.text((14 * S + 40, 146 * S), "14", font=fs, fill=PENCIL, anchor="ls")
    d.text((326 * S, 146 * S), "15", font=fs, fill=PENCIL, anchor="rs")
    d.ellipse((290 * S, 120 * S, 296 * S, 125 * S), fill=(70, 68, 100))     # an ink blot
    return img


# ---------- the kitchen with the low door ----------

KITCHEN_POLY = [(4, 4), (196, 4), (196, 124), (54, 124), (54, 136), (4, 136)]
GAP_X0, GAP_X1 = 29, 41             # the shelf is cut here; the low door is in the wall behind the gap


def kitchen_with_low_door():
    return add_low_door(bw.palace_kitchen(low_door=False)[0].copy())


def add_low_door(img):
    """Cuts the pantry shelf at GAP_X0..GAP_X1 and paints the low door into the wall behind
    the gap. build_ambar_world.palace_kitchen() calls it too."""
    clean = c.shaped_floor(200, 140, KITCHEN_POLY, (206, 202, 192), "tiles", seed=23)
    img.paste(clean.crop((GAP_X0, 118, GAP_X1 + 1, 137)), (GAP_X0, 118))    # clear the shelf and bowls in the gap
    d = ImageDraw.Draw(img)
    for x in (GAP_X0 - 1, GAP_X1 + 1):                                       # cut ends of the shelf
        d.rectangle((x, 128, x, 135), fill=c.WOOD_D, outline=INK)
    # the door: low, wood, an iron band and a padlock
    d.rectangle((GAP_X0 + 1, 131, GAP_X1 - 1, 139), fill=c.CREAM_STS, outline=INK)
    d.rectangle((GAP_X0 + 3, 133, GAP_X1 - 3, 139), fill=c.WOOD_D, outline=INK)
    for x in (GAP_X0 + 5, GAP_X0 + 7):
        d.line((x, 134, x, 139), fill=c.WOOD)
    d.line((GAP_X0 + 3, 136, GAP_X1 - 3, 136), fill=c.IRON, width=1)
    d.rectangle((34, 136, 36, 138), fill=c.COPPER, outline=INK)
    return img


# ---------- the cell ----------

CW, CH = 84, 68


def cell(people=True):
    """A small stone room. Walls are drawn folded out so the chalk drawings on three of them show.
    The door is in the north wall (the party comes in from the kitchen above)."""
    img = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    wall, wall_d = (104, 100, 116), (82, 78, 94)
    d.rectangle((0, 0, CW - 1, CH - 1), fill=wall, outline=INK)
    for y in range(4, CH, 8):                                                # stone courses on the walls
        d.line((1, y, CW - 2, y), fill=wall_d)
    fx0, fy0, fx1, fy1 = 10, 10, 73, 56
    img.alpha_composite(c.floor_pattern(CW, CH, (138, 120, 98), "boards", seed=9).crop((fx0, fy0, fx1 + 1, fy1 + 1)), (fx0, fy0))
    d = ImageDraw.Draw(img)
    d.rectangle((fx0 - 1, fy0 - 1, fx1 + 1, fy1 + 1), outline=INK)
    # chalk drawings: south wall (sun, house, two stick figures, tally marks), west and east walls
    ch = lambda i: CHALK[i % len(CHALK)]
    d.ellipse((14, 59, 19, 64), outline=ch(1))                              # sun
    for dx, dy in ((-2, 0), (6, 0), (2, -2), (2, 6)):
        d.point((16 + dx, 61 + dy), fill=ch(1))
    d.rectangle((26, 60, 33, 64), outline=ch(0))                            # house
    d.polygon([(25, 60), (29, 57), (34, 60)], outline=ch(2))
    for x0, col in ((40, ch(3)), (47, ch(2))):                              # stick figures
        d.ellipse((x0, 58, x0 + 2, 60), outline=col)
        d.line((x0 + 1, 61, x0 + 1, 63), fill=col)
        d.line((x0 - 1, 61, x0 + 3, 61), fill=col)
    for x in range(56, 70, 2):                                              # tally marks, a day each
        d.line((x, 58, x, 63), fill=ch(0))
    d.line((55, 63, 70, 58), fill=ch(0))
    d.ellipse((2, 20, 6, 24), outline=ch(4))                                # west wall: flower, a cat
    d.line((4, 25, 4, 30), fill=ch(4))
    d.polygon([(2, 38), (4, 35), (5, 38), (7, 35), (8, 40), (2, 40)], outline=ch(2))
    d.rectangle((76, 22, 81, 27), outline=ch(3))                            # east wall: a window drawn in chalk
    d.line((78, 22, 78, 27), fill=ch(3))
    d.line((76, 24, 81, 24), fill=ch(3))
    d.rectangle((76, 38, 81, 42), fill=c.IRON, outline=INK)                  # a barred vent
    for x in (77, 79):
        d.line((x, 38, x, 42), fill=c.SILVER_D)
    # the door in the north wall, low, open padlock on the hasp
    d.rectangle((34, 0, 46, 9), fill=c.CREAM_STS, outline=INK)
    d.rectangle((36, 1, 44, 9), fill=c.WOOD_D, outline=INK)
    d.line((40, 2, 40, 9), fill=c.WOOD)
    d.line((36, 4, 44, 4), fill=c.IRON)
    d.rectangle((43, 6, 45, 8), outline=c.COPPER)
    # the blanket: a small patchwork square in the south-west corner, with a straw bed beside it
    for x in range(13, 30, 3):
        d.line((x, 47, x + 2, 55), fill=(196, 170, 96))
    d.rectangle((14, 42, 29, 52), fill=c.CREAM_ST, outline=INK)
    for k, (bx, by) in enumerate(((15, 43), (19, 43), (23, 43), (15, 47), (19, 47), (23, 47))):
        col = (c.WINE_L, c.BOTTLE_L, c.CREAM_STD, c.AMBER)[(k * 3 + k // 3) % 4]
        d.rectangle((bx, by, bx + 3, by + 3), fill=col)
    d.rectangle((26, 50, 29, 52), fill=c.WHITE, outline=INK)                  # a pillow
    # the toy: a wooden horse on wheels, tipped over on its side
    d.rectangle((36, 48, 44, 51), fill=(200, 140, 80), outline=INK)
    d.rectangle((43, 45, 46, 49), fill=(200, 140, 80), outline=INK)
    d.point((45, 46), fill=INK)
    for x in (37, 42):
        d.ellipse((x, 51, x + 2, 53), fill=c.WOOD_D, outline=INK)
    # a hopscotch in chalk on the floor
    for k in range(3):
        d.rectangle((54, 38 - k * 5, 59, 42 - k * 5), outline=ch(0))
    d.rectangle((60, 33, 65, 37), outline=ch(0))
    # bowls: three tin bowls and a cup by the door side, one tipped over, a water bucket in the corner
    for bx, by in ((52, 14), (59, 15), (56, 21)):
        d.ellipse((bx, by, bx + 5, by + 4), fill=c.SILVER, outline=INK)
        d.point((bx + 2, by + 2), fill=(120, 104, 86))
    d.ellipse((63, 20, 68, 24), fill=c.SILVER_D, outline=INK)
    d.ellipse((65, 17, 68, 20), fill=c.COPPER, outline=INK)
    d.ellipse((64, 46, 72, 54), fill=c.WOOD, outline=INK)
    d.ellipse((66, 48, 70, 52), fill=(60, 86, 110))
    # scale: one party member at the door
    if people:
        c.fig(img, c.sprite("assets/art/player_blue.png"), 24, 38)
    return img


# ---------- the sheet ----------

def main():
    sheet = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def note(x, y, text):
        d.text((x, y), text, font=FONT, fill=CREAM, spacing=3)

    def show(img, x, y, scale, title):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        label(x, y, title)
        sheet.alpha_composite(big, (x, y + 18))
        return big

    def mark(x, y, scale, px, py, n):
        c.marker(d, x + px * scale, y + 18 + py * scale, n, 8)

    def ring(x, y, scale, box):
        x0, y0, x1, y1 = box
        c.dashed(d, [(x + x0 * scale, y + 18 + y0 * scale), (x + x1 * scale, y + 18 + y0 * scale),
                     (x + x1 * scale, y + 18 + y1 * scale), (x + x0 * scale, y + 18 + y1 * scale),
                     (x + x0 * scale, y + 18 + y0 * scale)], GOLD, dash=6, gap=4, width=2)

    label(20, 10, "AMBAR, JULIUS'S PALACE: TWO OPTIONAL CLUES (concept for approval, no game code)")
    note(20, 32, "The party can find both after the Sokoli fights and before the ballroom. Neither room has a fight.\n"
                 "Rooms are seen from above, drawn at 1x and shown at 2x unless a title says otherwise. Gold dashes mark what is new.")

    # (a) gallery
    ax, ay = 20, 76
    gal = show(gallery_with_door(), ax, ay, 2, "A  PORTRAIT GALLERY: new door in the back wall (1)")
    ring(ax, ay, 2, (DOOR_X0 - 3, 1, DOOR_X1 + 3, 18))
    mark(ax, ay, 2, 150, 24, 1)
    note(ax, ay + 24 + gal.height,
         "The door sits between the two niches, in the middle of the back wall. It is a green door like the one from the hall.\n"
         "To make room, the two portraits that hung there move out to x=126 and x=162, and the sconce that was at x=146\n"
         "is replaced by one lamp either side of the door (x=137 and x=163).")

    # (b) office
    bx, by = 660, 76
    off = show(office(), bx, by, 2, "B  OFFICE (new room, entered from the gallery)")
    ring(bx, by, 2, (77, 27, 99, 42))
    mark(bx, by, 2, 77, 128, 1)
    c.sign(sheet, bx + 88 * 2, by + 18 + 2 * 46, "LEDGER")
    note(bx + OW * 2 + 24, by + 22,
         "On the desk: the open ledger, a\n"
         "stack of papers, an inkwell, a\n"
         "green lamp. Julius's portrait\n"
         "hangs behind the chair.\n\n"
         "Along the walls: shelves of old\n"
         "ledgers (west), a cabinet (east),\n"
         "a globe, two plants.\n\n"
         "Julius is not here. The room is\n"
         "tidy and quiet: a place where\n"
         "business is written down.\n\n"
         "The party stands at the door.\n"
         "The desk is four steps away.")

    # (c) ledger
    cx, cy = 20, 436
    book = ledger_book()
    sheet.alpha_composite(book, (cx, cy + 18))
    label(cx, cy, "C  THE LEDGER, open on the desk (3x): sample page")
    note(cx + book.width + 24, cy + 24,
         "What the player reads\n"
         "(placeholder text):\n\n"
         "Dates, a count marked KY, a\n"
         "sum. A heading naming Breecia\n"
         "and KinderYouth. Two lines\n"
         "that say Phoenix: paid, owed.\n\n"
         "Nothing here is dramatic and\n"
         "nothing explains what KY\n"
         "stands for. It looks like any\n"
         "merchant's accounts.\n\n"
         "The player only understands\n"
         "it later, in Breecia.\n\n"
         "Sums are 40,000 per KY:\n"
         "12+9+15 = 36 -> 1,440,000 paid;\n"
         "7 more -> 280,000 owed.")

    # (d) kitchen
    dx, dy = 20, 1000
    kit = show(kitchen_with_low_door(), dx, dy, 2, "D  BASEMENT KITCHEN: pantry nook with the new low door (2)")
    ring(dx, dy, 2, (GAP_X0 - 2, 123, GAP_X1 + 2, 140))
    mark(dx, dy, 2, 35, 144, 2)
    zoom = kitchen_with_low_door().crop((0, 98, 72, 140))
    zx = dx + kit.width + 30
    show(zoom, zx, dy, 4, "the nook, 4x")
    mark(zx, dy, 4, 35, 124 - 98, 2)
    note(zx, dy + 24 + zoom.height * 4,
         "The low door is in the south wall of the nook,\n"
         "behind the shelf. The shelf is cut in two to\n"
         "leave a gap one step wide (x=29 to 41), so the\n"
         "player can walk up to the door. The jars on the\n"
         "west wall, the sack and the herbs stay.")

    # (e) cell
    ex = zx + 72 * 4 + 40
    cel = show(cell(), ex, dy, 4, "E  THE EMPTY CELL (4x, walls folded out)")
    mark(ex, dy, 4, 40, 13, 2)
    note(ex + cel.width + 20, dy + 24,
         "Locked room,\n"
         "padlock open.\n"
         "About four\n"
         "steps wide.\n\n"
         "Left behind:\n"
         "- small patchwork\n"
         "  blanket, straw\n"
         "- wooden toy horse\n"
         "- chalk drawings\n"
         "  (sun, house,\n"
         "  people, tally)\n"
         "- chalk hopscotch\n"
         "- tin bowls, cup,\n"
         "  water bucket\n\n"
         "Little is left:\n"
         "children were\n"
         "kept here, then\n"
         "moved.")

    # (f) connections
    fy = 1340
    label(20, fy, "F  CONNECTIONS (numbers are local to this sheet; the palace sheet already uses 1 to 6)")
    note(20, fy + 22,
         "1  Office door: portrait gallery (back wall, between the niches, x=143 to 157) -> office. The office has this one door.\n"
         "2  Low door: basement kitchen, pantry nook (south wall, gap in the shelf at x=29 to 41) -> cell. The cell has this one door.\n"
         "Both are optional dead ends. They appear after the Sokoli fights and are shut off with the rest of the palace once the ballroom is entered.")

    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
