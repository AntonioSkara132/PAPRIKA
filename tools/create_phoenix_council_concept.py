#!/usr/bin/python3
"""Concept sheet: the council in Gregorio's palace the day after his death (Breecia chapter).

The room is a new council room upstairs from the great hall, replacing the plain council corner
(maps/phoenix.tmj, marker "council_table" near (864, 1472)): a long red-stone table with
thirteen places so the Lastans can sit at the foot. The room is drawn in game
pixels (HW x HH) and shown at 3x, with small bays round the main chamber: the map bay (west),
the armour niche, the balcony bay with the window on the volcano (north), the stair landing
(south) and a candle shelf bay (east).

Seats are numbered on the plan and in the cast strip. Olgra stands at the head beside
Gregorio's empty chair. The player's seat is at the foot, facing the empty chair; sitting
there starts the scene.

Writes art/concepts/phoenix_council_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas, load_sprite
from create_skamp_concept import marker, dashed, shade, person
from create_phoenix_concept import (REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, WHITE, WHITE_D, FLAG, FLAG_D, GLOW,
                                    WOOD, WOOD_DARK, STEEL, STEEL_DARK, LAVA, LAVA_HOT, GOLD, CREAM, DOOR,
                                    banner, figure, citizen)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/phoenix_council_concept.png"
FONT = ImageFont.load_default()

HW, HH = 300, 196          # room canvas in game pixels
S = 3
SHEET_W, SHEET_H = 1980, 1150
BG = (40, 34, 58)
FLOOR_A = (112, 66, 60)
FLOOR_B = (98, 56, 52)
TABLE = (150, 56, 46)
TABLE_D = (110, 38, 34)
MOURN = (16, 14, 20)       # black mourning cloth
NAVY = (36, 52, 110)       # the Republic: navy and gold
RGOLD = (222, 184, 70)
SHUTTER = (92, 60, 42)
SKY = (120, 104, 110)
CANDLE = (255, 222, 120)


def spr(path):
    s = load_sprite(ROOT / "assets/art" / path)
    return s.crop(s.getbbox())


def cast_sprites():
    return {
        "OLGRA": spr("phoenix/olgra.png"),
        "MALKO": spr("phoenix/malko.png"),
        "BOJKO": spr("phoenix/bojko.png"),
        "STIPKI": spr("phoenix/stipki.png"),
        "TREASURY": spr("phoenix/minister_treasury.png"),
        "INTERIOR": spr("phoenix/minister_interior.png"),
        "GENERAL": spr("phoenix/general.png"),
        "GUARD_HEAD": guard_head(),
        "HARBOUR_HEAD": harbour_head(),
        "ZUCKROV": zuckrov(),
        "MC": spr("player_blue.png"),
        "DONAT": spr("smokva/donat.png"),
        "OPTO": spr("skamp/opto.png"),
    }


# ---------------------------------------------------------------- new people (ordinary officials, no Admin powers)

def guard_head():
    """Head of the palace guard: black coat over a red shirt, red cap, a sword at the hip."""
    img = person((40, 32, 30), OBSIDIAN, FLAG_D)
    d = ImageDraw.Draw(img)
    d.rectangle((4, 0, 11, 2), fill=FLAG)                  # plain red cap
    d.line((6, 11, 9, 11), fill=FLAG)                      # red collar
    d.line((5, 13, 10, 13), fill=FLAG)                     # red belt
    d.line((11, 13, 13, 19), fill=STEEL)                   # sword in its scabbard
    d.point((11, 13), fill=WOOD_DARK)
    return img.crop(img.getbbox())


def harbour_head():
    """Head of the harbour: red coat, black waistcoat, black cap with a white band, a ledger."""
    img = person((150, 140, 130), FLAG, OBSIDIAN)
    d = ImageDraw.Draw(img)
    d.rectangle((4, 0, 11, 2), fill=OBSIDIAN)
    d.line((4, 2, 11, 2), fill=WHITE)
    d.rectangle((6, 11, 9, 16), fill=OBSIDIAN)             # waistcoat
    d.rectangle((11, 14, 14, 18), fill=WOOD, outline=INK)  # harbour ledger
    return img.crop(img.getbbox())


def zuckrov():
    """Zuckrov, an old officer straight from Gregorio's prison: grey hair and stubble,
    a faded, torn old uniform, thin (the coat hangs loose)."""
    faded, faded_d = (132, 78, 72), (96, 60, 58)
    img = person((196, 192, 186), faded, (78, 70, 66))
    d = ImageDraw.Draw(img)
    px = img.load()
    for y in range(img.height):                            # make him thinner: drop the outer shirt columns
        for x in (4, 11):
            if px[x, y][3] and px[x, y][:3] in (faded, (78, 70, 66)):
                px[x, y] = INK + (255,)
    for x, y in ((6, 8), (7, 9), (8, 9), (9, 8)):           # grey stubble
        if px[x, y][3]:
            px[x, y] = (150, 146, 140, 255)
    d.point((6, 12), fill=faded_d)                         # torn patches, missing buttons
    d.point((8, 15), fill=(196, 184, 160))
    d.point((9, 13), fill=faded_d)
    d.line((5, 11, 6, 11), fill=(170, 160, 140))           # one tarnished epaulette left
    return img.crop(img.getbbox())


# ---------------------------------------------------------------- props

def candle_stub(d, x, y, lit=True):
    """A candle burned down to a stub, wax run down the holder."""
    d.rectangle((x - 2, y + 1, x + 2, y + 2), fill=STEEL_DARK)
    d.rectangle((x - 1, y - 1, x, y + 1), fill=WHITE)
    d.point((x + 1, y + 1), fill=WHITE_D)
    if lit:
        d.point((x, y - 2), fill=CANDLE)
        d.point((x, y - 3), fill=GLOW)


def kizaru_armour():
    """Gregorio's Kizaru armour prototype on a wooden stand: obsidian plates, red seams, steel visor."""
    img, d = canvas(22, 34)
    d.rectangle((10, 26, 11, 31), fill=WOOD)
    d.rectangle((4, 31, 17, 33), fill=WOOD_DARK, outline=INK)
    d.rectangle((7, 0, 14, 7), fill=OBSIDIAN, outline=INK)          # helmet
    d.rectangle((8, 3, 13, 4), fill=STEEL)                          # visor slit
    d.rectangle((3, 8, 18, 11), fill=OBS_MID, outline=INK)          # pauldrons
    d.rectangle((6, 9, 15, 22), fill=OBSIDIAN, outline=INK)         # breastplate
    d.line((10, 10, 10, 21), fill=FLAG)
    d.line((7, 15, 14, 15), fill=FLAG)
    d.line((7, 11, 8, 11), fill=OBS_SHEEN)
    d.rectangle((2, 12, 4, 21), fill=OBSIDIAN, outline=INK)         # arms
    d.rectangle((17, 12, 19, 21), fill=OBSIDIAN, outline=INK)
    d.rectangle((6, 22, 15, 26), fill=OBS_MID, outline=INK)         # skirt plates
    d.line((6, 24, 15, 24), fill=FLAG_D)
    d.rectangle((5, 6, 16, 7), fill=MOURN)                          # black sash over the helmet
    return img


def empty_stand():
    """The armour stand once Bojko has taken the armour: the bare post and cross-bar, the black
    sash dropped at its foot."""
    img, d = canvas(22, 34)
    d.rectangle((10, 4, 11, 31), fill=WOOD)
    d.rectangle((4, 9, 17, 10), fill=WOOD, outline=INK)             # shoulder bar
    d.rectangle((4, 31, 17, 33), fill=WOOD_DARK, outline=INK)
    d.line((13, 30, 18, 31), fill=MOURN)                            # the sash, on the floor
    d.line((12, 31, 17, 32), fill=MOURN)
    return img


ARMOUR_AT = (55, 16)     # top-left of the armour stand in the room


def chair(empty_head=False):
    w = 16 if empty_head else 12
    img, d = canvas(w, 14)
    d.rectangle((0, 0, w - 1, 6), fill=OBSIDIAN, outline=INK)
    d.line((2, 1, 2, 5), fill=OBS_SHEEN)
    d.rectangle((0, 6, w - 1, 12), fill=FLAG, outline=INK)
    if empty_head:
        d.rectangle((3, 1, w - 4, 3), fill=FLAG_D)                  # phoenix crest, red on black
        d.line((0, 0, w - 1, 6), fill=MOURN)                        # black cloth across the back
        d.line((0, 1, w - 1, 7), fill=MOURN)
    return img


def wall_map(w, h):
    """The map of Breecia: the volcano island, Phoenix, the sea, and the Second Fleet's route."""
    img, d = canvas(w, h)
    d.rectangle((0, 0, w - 1, h - 1), fill=(196, 176, 140), outline=WOOD_DARK)
    d.rectangle((1, 1, w - 2, h - 2), outline=(160, 136, 100))
    d.polygon([(6, 10), (14, 5), (24, 7), (28, 16), (22, 24), (10, 22)], fill=(150, 80, 64), outline=INK)
    d.ellipse((15, 11, 19, 15), fill=OBSIDIAN)                      # volcano
    d.point((17, 13), fill=LAVA)
    d.rectangle((11, 17, 13, 19), fill=FLAG)                        # Phoenix
    pts = [(w - 3, 3), (w - 10, 8), (w - 14, 15), (30, 18)]
    for (a, b), (c, e) in zip(pts, pts[1:]):
        d.line((a, b, c, e), fill=NAVY, width=2)
        d.line((a, b - 1, c, e - 1), fill=RGOLD)
    d.polygon([(30, 18), (34, 15), (34, 21)], fill=NAVY, outline=RGOLD)
    for x, y in ((w - 4, 3), (w - 7, 5)):
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=RGOLD, outline=NAVY)   # fleet pins
    return img


# ---------------------------------------------------------------- the room

def room_mask():
    m = Image.new("L", (HW, HH), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((44, 46, 262, 152), 18, fill=255)          # main chamber
    d.ellipse((10, 60, 70, 136), fill=255)                          # map bay (west)
    d.rounded_rectangle((40, 14, 92, 56), 10, fill=255)             # armour niche (north-west)
    d.ellipse((120, 10, 196, 62), fill=255)                         # balcony bay (north)
    d.rounded_rectangle((236, 70, 290, 130), 14, fill=255)          # candle shelf bay (east)
    d.rounded_rectangle((178, 140, 230, 186), 8, fill=255)          # stair landing (south)
    d.ellipse((70, 140, 122, 176), fill=255)                        # side table bay (south-west)
    return m


def build_room(sp, people=True, armour=True):
    """The room at game size. With people=False (the playable room, build_phoenix_world.py)
    only the chairs are drawn: the world places the people and Zuckrov. With armour=False the
    stand in the armour niche is empty (after Bojko takes the armour)."""
    mask = room_mask()
    img = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    # walls: everything just outside the floor
    wall = mask.filter(ImageFilter.MaxFilter(11))
    wall_img = Image.new("RGBA", (HW, HH), OBSIDIAN + (255,))
    img.paste(wall_img, (0, 0), wall)
    d = ImageDraw.Draw(img)
    # floor: red stone slabs, jittered
    r = random.Random(7)
    floor = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    for y in range(0, HH, 8):
        off = 0 if (y // 8) % 2 else 5
        for x in range(-off, HW, 10):
            c = r.choice(REDS)
            fd.rectangle((x, y, x + 9, y + 7), fill=shade(c, -38), outline=shade(c, -60))
    img.paste(floor, (0, 0), mask)
    # inner wall edge with red stone cap
    edge = mask.filter(ImageFilter.MaxFilter(3))
    ring = Image.new("L", (HW, HH), 0)
    ring.paste(edge, (0, 0))
    rd = ring.load(); md = mask.load()
    px = img.load()
    for y in range(HH):
        for x in range(HW):
            if rd[x, y] and not md[x, y]:
                px[x, y] = REDS[2] + (255,)
    # black mourning cloth hung on the walls, in swags
    for x0, y0, x1 in ((52, 41, 118), (198, 41, 256), (60, 155, 70), (126, 155, 174), (238, 64, 286), (240, 134, 286)):
        for x in range(x0, x1, 12):
            d.arc((x, y0 - 4, x + 12, y0 + 4), 0, 180, fill=MOURN, width=2)
            d.line((x, y0 - 2, x, y0 + 4), fill=MOURN)
    # banners with black ribbons
    for x, y in ((100, 40), (206, 40)):
        banner(d, x, y - 14, 12)
        d.line((x, y - 14, x + 5, y - 14), fill=MOURN, width=2)
    # ---- balcony bay: closed shutters, one window cracked open on the volcano
    for x in (128, 186):
        d.rectangle((x - 2, 9, x + 4, 15), fill=SHUTTER, outline=INK)
        for yy in (11, 13):
            d.line((x - 1, yy, x + 3, yy), fill=WOOD_DARK)
    d.rectangle((146, 4, 170, 13), fill=OBSIDIAN, outline=INK)      # balcony door (open crack)
    d.rectangle((150, 5, 166, 12), fill=SKY)
    d.polygon([(151, 12), (158, 7), (165, 12)], fill=OBS_MID)       # volcano summit
    d.point((158, 7), fill=LAVA_HOT)
    for k, (sx, sy) in enumerate(((158, 6), (160, 5), (157, 5), (161, 4))):
        d.point((sx, sy), fill=(70, 66, 72) if k % 2 else (96, 90, 96))
    d.rectangle((148, 13, 168, 15), fill=DOOR, outline=INK)         # threshold
    # ---- armour niche
    img.alpha_composite(kizaru_armour() if armour else empty_stand(), ARMOUR_AT)
    for x in (46, 84):
        candle_stub(d, x, 24)
    # ---- map bay: the map of Breecia on an easel and the side table with papers
    d.rectangle((14, 84, 34, 114), fill=WOOD, outline=INK)          # map table
    img.alpha_composite(wall_map(36, 26), (5, 60))
    d.line((12, 86, 30, 86), fill=NAVY)
    for y in (90, 96, 102, 108):
        d.rectangle((18, y, 28, y + 3), fill=WHITE, outline=WHITE_D)
    d.rectangle((24, 105, 26, 107), fill=FLAG)
    # ---- candle shelf bay (east): low candles, a cold brazier
    d.rectangle((272, 78, 284, 124), fill=WOOD_DARK, outline=INK)
    for y in range(84, 122, 7):
        candle_stub(d, 278, y, lit=(y // 7) % 3 != 0)
    d.ellipse((246, 94, 260, 106), fill=STEEL_DARK, outline=INK)    # brazier gone cold
    d.ellipse((249, 97, 257, 103), fill=(70, 66, 72))
    # ---- south-west side table: a tray of untouched food and wine, a vase
    d.ellipse((80, 150, 112, 168), fill=WOOD, outline=INK)
    for x, y in ((88, 155), (96, 158), (104, 155)):
        d.ellipse((x, y, x + 4, y + 3), fill=WHITE, outline=WHITE_D)
    d.rectangle((94, 152, 96, 156), fill=(90, 30, 40))
    # ---- stair landing: stairs down to the great hall
    for i, y in enumerate(range(150, 186, 5)):
        d.rectangle((186, y, 222, y + 4), fill=shade(REDS[1], -20 - i * 9), outline=INK)
    # pot plants and pedestals for clutter
    for x, y in ((50, 60), (252, 60), (50, 140), (234, 146), (124, 50), (194, 50)):
        d.ellipse((x - 4, y - 3, x + 4, y + 3), fill=(70, 120, 80), outline=INK)
        d.rectangle((x - 2, y + 2, x + 2, y + 5), fill=WOOD_DARK)
    # ---- the long red-stone table
    T = (82, 86, 232, 108)
    d.rounded_rectangle(T, 4, fill=TABLE, outline=INK)
    d.rectangle((T[0] + 2, T[3] - 3, T[2] - 2, T[3] - 1), fill=TABLE_D)
    d.line((T[0] + 6, 97, T[2] - 6, 97), fill=MOURN, width=2)       # black runner
    for x in range(96, 226, 14):
        for y in (89, 101):
            d.rectangle((x, y, x + 4, y + 3), fill=WHITE, outline=WHITE_D)
            d.point((x + 2, y + 1), fill=FLAG)                       # red seal on each stack
    for x in (110, 150, 190, 222):
        candle_stub(d, x, 96)
    # ---- seats
    seats = seat_layout()
    sprites = []
    head = chair(True)
    sprites.append((90, head, 66, 88))
    for name, (x, y, n) in seats.items():
        if name in ("OLGRA",):
            continue
        sprites.append((y - 2, chair(), x - 6, y - 10))
    for name, (x, y, n) in seats.items() if people else ():
        s = sp[name]
        if name == "GENERAL":
            sprites.append((y + 1, s, x - s.width // 2, y - s.height + 4))
        else:
            sprites.append((y + 1, s, x - s.width // 2, y - s.height + 2))
    if people:
        z = sp["ZUCKROV"]
        sprites.append((ZUCK[1] + 1, z, ZUCK[0] - z.width // 2, ZUCK[1] - z.height + 2))
    for _, s, x, y in sorted(sprites, key=lambda t: t[0]):
        img.alpha_composite(s, (x, y))
    # dim the room: candles burned low, shutters closed
    dark = Image.new("RGBA", (HW, HH), (10, 6, 20, 70))
    img = Image.alpha_composite(img, Image.composite(dark, Image.new("RGBA", (HW, HH), (0, 0, 0, 0)), mask))
    return img, seats


ZUCK = (44, 128)           # where Zuckrov stands: by the fleet map


def seat_layout():
    """name -> (x, y, seat number); y is the feet line."""
    north = 84
    south = 122
    return {
        "OLGRA": (70, 78, 1),
        "MALKO": (96, north, 2),
        "STIPKI": (118, north, 3),
        "BOJKO": (140, north, 4),
        "GUARD_HEAD": (162, north, 5),
        "DONAT": (190, north, 11),
        "OPTO": (212, north, 12),
        "GENERAL": (96, south, 6),
        "INTERIOR": (118, south, 7),
        "TREASURY": (140, south, 8),
        "HARBOUR_HEAD": (162, south, 9),
        "MC": (244, 104, 10),
    }


# ---------------------------------------------------------------- sheet helpers

def bubble(d, x, y, text, tail=None, fill=WHITE):
    lines = text.split("\n")
    w = max(int(d.textlength(t, font=FONT)) for t in lines) + 8
    h = 12 * len(lines) + 4
    d.rounded_rectangle((x, y, x + w, y + h), 4, fill=fill, outline=INK)
    for i, t in enumerate(lines):
        d.text((x + 4, y + 2 + 12 * i), t, font=FONT, fill=INK)
    if tail:
        d.polygon([(x + 10, y + h), (x + 18, y + h), tail], fill=fill, outline=INK)


def big(s, k=2):
    return s.resize((s.width * k, s.height * k), Image.NEAREST)


def mirror(s):
    return s.transpose(Image.FLIP_LEFT_RIGHT)


def stood(s):
    """A figure raised a little with a dash under it, to show 'stands up'."""
    return s


def panel_bg(w, h, seed, outdoor=False):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    if outdoor:
        d.rectangle((0, 0, w, 60), fill=(132, 108, 112))
        for x in range(0, w, 40):
            d.rectangle((x, 20, x + 34, 60), fill=r.choice(REDS), outline=INK)
            d.rectangle((x + 12, 40, x + 20, 60), fill=DOOR)
        for y in range(60, h, 10):
            for x in range(-(y % 20), w, 16):
                d.rectangle((x, y, x + 15, y + 9), fill=shade(r.choice(REDS), -30), outline=shade(REDS[0], -70))
    else:
        d.rectangle((0, 0, w, 70), fill=OBSIDIAN)
        for x in range(0, w, 24):
            d.arc((x, 6, x + 24, 22), 0, 180, fill=MOURN, width=3)
        for y in range(70, h, 10):
            for x in range(-(y % 20), w, 18):
                d.rectangle((x, y, x + 17, y + 9), fill=shade(r.choice(REDS), -55), outline=shade(REDS[0], -80))
    return img


def strip_table(img, y, x0, x1):
    d = ImageDraw.Draw(img)
    d.rectangle((x0, y, x1, y + 22), fill=TABLE, outline=INK)
    d.line((x0 + 4, y + 11, x1 - 4, y + 11), fill=MOURN, width=3)
    for x in range(x0 + 14, x1 - 10, 44):
        d.rectangle((x, y + 3, x + 10, y + 8), fill=WHITE, outline=WHITE_D)
        candle_stub(d, x + 26, y + 15)


def storyboard(sp):
    W, H = 268, 236
    panels = []

    # 1. despair
    p = panel_bg(W, H, 1)
    for i, k in enumerate(("STIPKI", "INTERIOR", "TREASURY", "HARBOUR_HEAD")):
        p.alpha_composite(big(sp[k]), (14 + i * 62, 116))
    strip_table(p, 178, 0, W)
    d = ImageDraw.Draw(p)
    bubble(d, 4, 4, "Gregorio was the mountain the storm\nbroke on. The mountain is gone. When\n"
                    "the Republic hears it, the whole\nstorm will come down on us.", (30, 116))
    bubble(d, 4, 70, "We send an envoy.", (86, 116))
    bubble(d, 140, 86, "Engineeria, with\nthe treasury.", (150, 116))
    panels.append((p, "1. THE DAY AFTER", "Stipki first, then surrender and\nflight. Nobody says defence."))

    # 2. Bojko's outburst
    p = panel_bg(W, H, 2)
    p.alpha_composite(big(sp["BOJKO"]), (30, 92))
    for i, k in enumerate(("MC", "DONAT", "OPTO")):
        s = sp[k]
        p.alpha_composite(big(s), (150 + i * 38, 172 - s.height * 2))
    d = ImageDraw.Draw(p)
    d.line((80, 124, 140, 130), fill=FLAG, width=2)
    d.polygon([(140, 126), (146, 131), (138, 134)], fill=FLAG)
    bubble(d, 6, 30, "You came here and broke Breecia.\nYou took our President!", (54, 92))
    strip_table(p, 194, 0, W)
    panels.append((p, "2. BOJKO AT THE LASTANS", "He slams the table and blames the\nguests for everything."))

    # 3. Interior minister, cold
    p = panel_bg(W, H, 3)
    p.alpha_composite(big(sp["INTERIOR"]), (40, 96))
    for i, k in enumerate(("MC", "DONAT", "OPTO")):
        s = sp[k]
        p.alpha_composite(big(s), (160 + i * 34, 176 - s.height * 2))
    d = ImageDraw.Draw(p)
    d.rectangle((96, 132, 112, 142), fill=WHITE, outline=INK)       # his letter, already written
    d.rectangle((102, 136, 105, 139), fill=NAVY)
    bubble(d, 6, 24, "Give the Republic the foreigners,\nand maybe they'll spare us.", (60, 96))
    strip_table(p, 194, 0, W)
    panels.append((p, "3. THE INTERIOR MINISTER", "Quiet and cold, right after Bojko.\nNobody answers him at once."))

    # 4. Zuckrov comes in
    p = panel_bg(W, H, 4)
    d = ImageDraw.Draw(p)
    p.alpha_composite(big(sp["OLGRA"]), (14, 112))
    p.alpha_composite(big(wall_map(36, 26), 3), (150, 76))
    p.alpha_composite(big(sp["ZUCKROV"]), (100, 118))
    for i, y in enumerate(range(196, 236, 8)):                      # stair door behind him
        d.rectangle((70, y, 130, y + 7), fill=shade(REDS[1], -30 - i * 12), outline=INK)
    dashed(d, [(100, 230), (120, 190), (126, 172)], CREAM)
    bubble(d, 4, 76, "I've called\nsomeone.", (40, 112))
    bubble(d, 94, 6, "Their fleet, here. Alone we fall.\nWith the Lastans, we stand\na chance.", (130, 118))
    panels.append((p, "4. OLGRA HAS CALLED SOMEONE", "Zuckrov, just out of Gregorio's prison,\ncomes up the stairs to the fleet map."))

    # 5. Olgra's speech
    p = panel_bg(W, H, 5)
    h = chair(True)
    p.alpha_composite(big(h, 4), (40, 124))
    p.alpha_composite(big(sp["OLGRA"]), (120, 100))
    p.alpha_composite(big(kizaru_armour(), 2), (200, 104))
    d = ImageDraw.Draw(p)
    bubble(d, 4, 6, "On Krpa Sevina shelled a dock with\nchildren on it. She takes no surrender.\n"
                    "He protected Breecia with us, not\nwith his armour. We are still here.\n"
                    "Gregorio wasn't the mountain. We were.", (140, 100))
    panels.append((p, "5. OLGRA SPEAKS", "Standing by the empty chair,\nnot sitting in it."))

    # 6. standing up one by one
    p = panel_bg(W, H, 6)
    order = ("MALKO", "STIPKI", "GUARD_HEAD", "GENERAL", "HARBOUR_HEAD", "TREASURY", "INTERIOR", "BOJKO")
    d = ImageDraw.Draw(p)
    for i, k in enumerate(order):
        s = sp[k]
        x = 6 + i * 32
        if s.height >= 30:
            p.alpha_composite(s.resize((s.width * 3 // 2, s.height * 3 // 2), Image.NEAREST), (x, 170 - s.height * 3 // 2))
        else:
            p.alpha_composite(big(s), (x, 170 - s.height * 2))
        marker(d, x + 16, 194, i + 1, r=6)
    strip_table(p, 206, 0, W)
    bubble(d, 150, 40, "Bojko last.\nBut he stands.", (240, 110), fill=CREAM)
    panels.append((p, "6. ONE BY ONE", "Malko first, then the KUD, then the\nofficials. Bojko is the last."))

    # 7. the city
    p = panel_bg(W, H, 7, outdoor=True)
    d = ImageDraw.Draw(p)
    for x in (8, 70, 132):                                          # empty market stalls
        d.rectangle((x, 70, x + 50, 76), fill=FLAG, outline=INK)
        d.rectangle((x, 76, x + 50, 78), fill=WHITE)
        d.rectangle((x + 2, 90, x + 48, 98), fill=WOOD, outline=INK)
        d.line((x + 2, 78, x + 2, 98), fill=WOOD_DARK)
        d.line((x + 48, 78, x + 48, 98), fill=WOOD_DARK)
    d.rectangle((196, 140, 250, 160), fill=WOOD, outline=INK)       # a packed cart
    for x, y, c in ((198, 126, (150, 120, 90)), (214, 122, (120, 128, 110)), (230, 128, WHITE_D)):
        d.rectangle((x, y, x + 14, y + 14), fill=c, outline=INK)
    for x in (204, 242):
        d.ellipse((x - 6, 154, x + 6, 166), fill=WOOD_DARK, outline=INK)
    for i, (x, y) in enumerate(((20, 120), (60, 140), (110, 126), (168, 140))):
        p.alpha_composite(big(citizen(40 + i)), (x, y))
    believer = person((200, 196, 190), WHITE, (50, 44, 52))        # an old man with white hair, white shirt
    p.alpha_composite(big(believer), (140, 168))
    bubble(d, 4, 104, "They killed the Protector.", (40, 122))
    bubble(d, 96, 4, "Who keeps us now?\nThe Republic is coming.", (126, 126))
    bubble(d, 176, 176, "Olgra will hold.", (164, 186), fill=CREAM)
    panels.append((p, "7. PALACE SQUARE AND BAZAAR", "Packing, empty stalls, anger; one old\nman still believes in Olgra."))
    return panels


CAST = [
    ("OLGRA", "1", "Olgra (KUD)", "stands at the head. Grieving,\nbut the one who will not give up."),
    ("MALKO", "2", "Malko (KUD)", "killed Gregorio to save her.\nQuiet, waits for Olgra."),
    ("STIPKI", "3", "Stipki (KUD)", "scared, hides it with jokes\nthat do not land."),
    ("BOJKO", "4", "Bojko (KUD)", "loyal to the Admin order.\nBlames the Lastans."),
    ("GUARD_HEAD", "5", "Head of the palace guard", "half the guard has deserted;\nhe counts who is left."),
    ("GENERAL", "6", "General (the dog)", "lies under his chair, whines\nat the empty one."),
    ("INTERIOR", "7", "Interior minister", "has a letter to the Republic\nready, just in case. Would\nhand over the foreigners."),
    ("TREASURY", "8", "Treasury minister", "has the treasury packed and\na ship for Engineeria."),
    ("HARBOUR_HEAD", "9", "Head of the harbour", "the docks are full of people\ntrying to leave."),
    ("MC", "10", "MC (player)", "sits at the foot, facing the\nempty chair. SIT HERE TO START."),
    ("DONAT", "11", "Donat", "has seen governments fall\nbefore; keeps his mouth shut."),
    ("OPTO", "12", "Opto", "Gregorio's death feels like\nhis father's; says little."),
    ("ZUCKROV", "Z", "Zuckrov (from Gregorio's prison)", "not at the table at first. Thinks\nthey stand a chance with the\nLastans."),
]


def main():
    sp = cast_sprites()
    room, seats = build_room(sp)
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def ylabel(x, y, text):
        w = int(d.textlength(text, font=FONT))
        d.rectangle((x - w // 2 - 3, y, x + w // 2 + 3, y + 13), fill=CREAM, outline=INK)
        d.text((x - w // 2, y + 2), text, font=FONT, fill=INK)

    d.text((14, 10), "PHOENIX: THE COUNCIL AFTER GREGORIO'S DEATH", font=FONT, fill=CREAM)
    d.text((14, 24), "The day after the summit. The council room upstairs from the great hall (maps/phoenix.tmj, "
                     "council_table / balcony). Playable before the meeting: talk to everyone, then sit at seat 10.",
           font=FONT, fill=CREAM)

    OX, OY = 14, 62
    sheet.alpha_composite(room.resize((HW * S, HH * S), Image.NEAREST), (OX, OY))
    label(OX, OY - 16, "THE COUNCIL ROOM (3x, game-size sprites)")

    def at(x, y):
        return OX + x * S, OY + y * S

    for name, (x, y, n) in seats.items():
        mx, my = at(x, y)
        marker(d, mx + (16 if name != "MC" else 22), my - 8, n, r=8)
    mx, my = at(244, 104)
    d.rounded_rectangle((mx - 60, my + 10, mx + 60, my + 40), 4, fill=(60, 220, 90), outline=INK)
    d.text((mx - 52, my + 13), "YOUR SEAT (10)\nsit here to start", font=FONT, fill=INK)
    ylabel(*at(74, 102), "GREGORIO'S EMPTY CHAIR")
    ylabel(*at(66, 54), "KIZARU ARMOUR ON A STAND")
    ylabel(*at(158, 18), "BALCONY DOOR (2) - volcano smoking")
    ylabel(*at(24, 52), "MAP OF BREECIA")
    ylabel(*at(24, 118), "fleet route: navy+gold")
    ylabel(*at(204, 188), "STAIRS DOWN TO THE GREAT HALL (1)")
    ylabel(*at(264, 134), "CANDLES BURNED LOW")
    ylabel(*at(252, 84), "COLD BRAZIER")
    ylabel(*at(96, 172), "UNTOUCHED FOOD")
    ylabel(*at(128, 26), "SHUTTERS CLOSED")
    ylabel(*at(157, 112), "RED-STONE TABLE, BLACK RUNNER, SEALED PAPERS")
    ylabel(*at(220, 34), "BLACK CLOTH ON EVERY WALL")
    marker(d, *at(204, 180), 1)
    zx, zy = ZUCK
    dashed(d, [at(204, 176), at(170, 140), at(110, 138), at(60, 136), at(zx + 6, zy - 2)], CREAM, width=3)
    ylabel(*at(zx, zy + 6), "Z: ZUCKROV STANDS HERE (by the fleet map)")
    ylabel(*at(150, 136), "Zuckrov's way in (panel 4)")
    marker(d, *at(zx + 8, zy - 14), "Z", r=8)
    marker(d, *at(176, 10), 2)

    # notes under the plan
    ny = OY + HH * S + 10
    d.text((OX, ny),
           "Room: a new room upstairs from the great hall; red-stone table with 13 places so the Lastans sit at the foot.\n"
           "Bays round the chamber: map bay (west), armour niche, balcony bay (north), candle shelf (east),\n"
           "stair landing (south), side table. Shutters shut; only the balcony door is open a crack on the summit smoke.\n"
           "Numbered connections: 1 stairs down to the great hall, 2 balcony door. Z: Zuckrov comes up stair 1 in panel 4.\n"
           "Before the meeting: each person at the table has 2-3 lines of their fear (cast strip). Olgra waits by the\n"
           "empty chair and says to sit when ready. Sitting at seat 10 starts the scene; the camera holds on the table.",
           font=FONT, fill=CREAM, spacing=3)

    # cast strip
    cx0, cy0 = 940, 62
    label(cx0, cy0 - 16, "CAST (number = seat on the plan; mood in a few words)")
    for i, (key, num, name, mood) in enumerate(CAST):
        col, row = i % 2, i // 2
        x = cx0 + col * 376
        y = cy0 + row * 104
        d.rectangle((x, y, x + 368, y + 98), fill=(52, 44, 70), outline=INK)
        s = sp[key]
        k = 2
        bs = big(s, k)
        sheet.alpha_composite(bs, (x + 30 - bs.width // 2, y + 92 - bs.height))
        marker(d, x + 72, y + 14, num, r=9)
        d.text((x + 88, y + 8), name, font=FONT, fill=GOLD)
        d.text((x + 70, y + 30), mood, font=FONT, fill=CREAM, spacing=3)

    # storyboard
    by = 832
    label(14, by - 18, "STORYBOARD: THE COUNCIL (1-6) AND THE CITY AFTERWARDS (7)")
    for i, (p, title, cap) in enumerate(storyboard(sp)):
        x = 14 + i * 280
        sheet.alpha_composite(p, (x, by))
        d.rectangle((x, by, x + p.width - 1, by + p.height - 1), outline=CREAM)
        d.rectangle((x, by + p.height, x + p.width - 1, by + p.height + 52), fill=(52, 44, 70), outline=INK)
        d.text((x + 6, by + p.height + 4), title, font=FONT, fill=GOLD)
        d.text((x + 6, by + p.height + 20), cap, font=FONT, fill=CREAM, spacing=3)

    d.text((14, SHEET_H - 26),
           "No guns: KUD carry swords and spears, the head of the guard a sword, Bojko a sword. Seats 5 and 9 are ordinary officials (no powers). "
           "Breecia is red stone and obsidian; navy and gold appear only on the map, for the Republic's fleet.",
           font=FONT, fill=CREAM)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
