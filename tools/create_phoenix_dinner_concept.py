#!/usr/bin/python3
"""Concept sheet: the dinner in Gregorio's palace in Phoenix (scene 1 of the Rock 77 chapter).

The banquet hall is a new room of the palace, east of the great hall (create_phoenix_concept.py,
great_hall(); build_phoenix_world.py marks its doors as hall_*). A new door in the great hall's
east wall, above the braziers (suggested point hall_dinner at (143, 22), hall_dinner_at at
(128, 22)), opens on a portrait corridor that runs east and then south to the hall's door in
the south-west corner.

The hall (drawn in game pixels, shown at 3x): a U-shaped table open to the south, with the head
table in the north. Gregorio sits in the middle of the head table with the Lastans' MC and Opto
on his left and General the dog (medals, his own chair) on his right, then Stipki. Donat and
Veki sit on the west arm with the Treasury minister and Bojko across from them; Malko and Olgra
sit on the east arm with the Interior minister. Six folk dancers dance a kolo on the checked
dance floor between the arms; the musicians play in a round bay in the south-east corner. Guards
(Cossack, Chokha) stand at the hall door and the kitchen door. Green arrow: the soldier with the
news, from the hall door through the middle of the dance ring to Gregorio. Red dashed line: the
servants' way from the kitchen door round the outside of the table.

Numbered connections are the same on the plan and in the list:
1 great hall door, 2 hall door, 3 kitchen door, 4 pantry door, 5 service yard door.

Writes art/concepts/phoenix_dinner_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas, load_sprite, wobble
from create_skamp_concept import marker, dashed, shade, person
from create_phoenix_concept import (REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, WHITE, WHITE_D, FLAG, FLAG_D, GLOW,
                                    GLASS, WOOD, WOOD_LIGHT, WOOD_DARK, STEEL, STEEL_DARK, LAVA, LAVA_HOT,
                                    GOLD, CREAM, DOOR, brazier, banner, folk_band, window, figure, citizen)
from create_breecia_admins_concept import gregorio, lika, highlander, kokoshnik, sukmana, cossack, chokha
from create_phoenix_dinner_cast_concept import (minister_treasury, minister_interior, dancer_woman,
                                                dancer_man, musician)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/phoenix_dinner_concept.png"
FONT = ImageFont.load_default()

HW, HH = 320, 204          # hall canvas in game pixels
S = 3                      # scale of the hall on the sheet
SHEET_W, SHEET_H = 1700, 1180
BG = (40, 34, 58)
WALL_BG = (30, 24, 32)
CLOTH = (240, 234, 222)
RUNNER = (196, 40, 44)
PLAN_BG = (58, 50, 72)
GREEN = (60, 220, 90)
ROUTE = (226, 56, 48)
CANDLE = (255, 222, 120)
LEAFG = (70, 120, 80)

DANCE_C = (150, 128)       # centre of the dance floor
DANCE_R = (50, 40)


# ---------------------------------------------------------------- small props

def dog():
    """General: a big brown dog in front view with rows of medals on a red ribbon (steel and white, no gold)."""
    img, d = canvas(22, 24)
    fur, dark, light = (150, 104, 62), (98, 68, 42), (206, 166, 116)
    d.rectangle((5, 12, 16, 22), fill=fur)                 # body
    d.rectangle((9, 13, 12, 22), fill=light)               # chest
    d.rectangle((6, 3, 15, 11), fill=fur)                  # head
    d.rectangle((4, 4, 6, 11), fill=dark)                  # floppy ears
    d.rectangle((15, 4, 17, 11), fill=dark)
    d.rectangle((8, 7, 13, 11), fill=light)                # muzzle
    d.rectangle((9, 8, 12, 9), fill=(40, 30, 30))          # nose
    for x in (8, 13):
        d.point((x, 6), fill=(30, 24, 24))                 # eyes
    d.line((10, 11, 11, 11), fill=(190, 70, 70))           # tongue
    d.rectangle((6, 21, 8, 23), fill=light)                # front paws
    d.rectangle((13, 21, 15, 23), fill=light)
    d.line((5, 13, 16, 13), fill=FLAG)                     # ribbon collar
    d.line((6, 14, 8, 17), fill=FLAG_D)
    d.line((15, 14, 13, 17), fill=FLAG_D)
    for i, (x, y) in enumerate(((6, 15), (8, 16), (10, 17), (12, 16), (14, 15), (7, 18), (13, 18))):
        d.rectangle((x, y, x + 1, y + 1), fill=STEEL if i % 2 else WHITE)
        d.point((x, y - 1), fill=FLAG)
    d.rectangle((9, 18, 12, 20), fill=(220, 224, 232), outline=(120, 126, 140))   # big star medal
    d.point((10, 19), fill=FLAG)
    return outline(img)


def outline(img):
    out = img.copy()
    px, o = img.load(), out.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3] == 0:
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < img.width and 0 <= ny < img.height and px[nx, ny][3]:
                        o[x, y] = INK + (255,)
                        break
    return out


def high_chair(big=False):
    """An obsidian chair with a red cushion; General's is wider."""
    w = 26 if big else 18
    img, d = canvas(w, 24 if big else 20)
    h = img.height
    d.rectangle((1, 0, w - 2, h // 2), fill=OBSIDIAN, outline=INK)
    d.line((3, 2, 3, h // 2 - 2), fill=OBS_SHEEN)
    d.rectangle((0, h // 2, w - 1, h - 4), fill=FLAG, outline=INK)
    d.rectangle((2, h // 2 + 2, w - 3, h // 2 + 3), fill=WHITE)
    d.rectangle((1, h - 4, 3, h - 1), fill=OBSIDIAN)
    d.rectangle((w - 4, h - 4, w - 2, h - 1), fill=OBSIDIAN)
    return img


def servant(tray=True, jug=False):
    """A kitchen servant: white shirt, red apron, a tray or a jug."""
    img = person((70, 50, 40), WHITE, (50, 44, 52))
    d = ImageDraw.Draw(img)
    d.rectangle((5, 14, 10, 20), fill=FLAG)
    d.rectangle((5, 3, 10, 4), fill=WHITE)                 # white cap
    if tray:
        d.ellipse((9, 10, 16, 13), fill=STEEL, outline=INK)
        d.rectangle((11, 8, 13, 10), fill=(176, 110, 70))
        d.point((10, 9), fill=FLAG)
    if jug:
        d.rectangle((12, 12, 15, 17), fill=(120, 90, 70), outline=INK)
    return img


def soldier():
    """The courier: a red coat with white braid and a black shako."""
    img = person((50, 36, 30), FLAG, (40, 36, 44))
    d = ImageDraw.Draw(img)
    d.rectangle((4, 0, 11, 3), fill=(40, 32, 38))
    d.line((4, 3, 11, 3), fill=WHITE)
    d.line((7, 10, 8, 10), fill=WHITE)
    for y in (12, 14, 16):
        d.line((6, y, 9, y), fill=WHITE)
    return img


def cook():
    """The head cook: a tall white hat, a white apron, a ladle."""
    img = person((80, 60, 50), WHITE, (60, 54, 56))
    d = ImageDraw.Draw(img)
    d.rectangle((5, -3 + 3, 10, 1 + 3), fill=WHITE, outline=WHITE_D)
    d.rectangle((5, 12, 10, 21), fill=WHITE)
    d.line((13, 10, 15, 16), fill=STEEL)
    return img


def crop(img):
    return img.crop(img.getbbox())


def spr(path):
    s = load_sprite(ROOT / "assets/art" / path)
    return crop(s)


def candle(d, x, y):
    d.rectangle((x, y, x + 1, y + 3), fill=WHITE)
    d.point((x, y - 1), fill=CANDLE)
    d.point((x + 1, y - 1), fill=GLOW)


def table_top(d, b, vertical=False, runner=True):
    """A cloth-covered table with a red runner and the folk border along the cloth edge."""
    x0, y0, x1, y1 = b
    d.rectangle(b, fill=CLOTH, outline=INK)
    d.rectangle((x0 + 1, y1 - 2, x1 - 1, y1 - 1), fill=WHITE_D)
    if runner:
        if vertical:
            d.rectangle(((x0 + x1) // 2 - 1, y0 + 2, (x0 + x1) // 2 + 1, y1 - 3), fill=RUNNER)
        else:
            d.rectangle((x0 + 2, (y0 + y1) // 2 - 1, x1 - 2, (y0 + y1) // 2 + 1), fill=RUNNER)


def dress_table(d, b, vertical, seed, centrepiece=False):
    """Plates, goblets, bread, fruit and candles along a table."""
    r = random.Random(seed)
    x0, y0, x1, y1 = b
    if vertical:
        for y in range(y0 + 5, y1 - 4, 8):
            for x in (x0 + 2, x1 - 3):
                d.ellipse((x, y, x + 2, y + 2), fill=WHITE, outline=WHITE_D)
            if r.random() < .6:
                d.point((x0 + 1 + r.choice((0, 8)), y + 4), fill=STEEL)
        for y in range(y0 + 10, y1 - 6, 24):
            candle(d, (x0 + x1) // 2 - 1, y)
        for y in range(y0 + 18, y1 - 6, 26):
            d.ellipse(((x0 + x1) // 2 - 2, y, (x0 + x1) // 2 + 2, y + 3), fill=(176, 110, 70), outline=INK)
    else:
        for x in range(x0 + 6, x1 - 4, 8):
            for y in (y0 + 2, y1 - 4):
                d.ellipse((x, y, x + 2, y + 2), fill=WHITE, outline=WHITE_D)
            if r.random() < .6:
                d.point((x + 4, y0 + 1 + r.choice((0, 6))), fill=STEEL)
        for x in range(x0 + 14, x1 - 8, 28):
            candle(d, x, (y0 + y1) // 2 - 3)
        for x in range(x0 + 24, x1 - 8, 28):
            d.ellipse((x, (y0 + y1) // 2 - 2, x + 5, (y0 + y1) // 2 + 2), fill=(176, 110, 70), outline=INK)
            d.point((x + 2, (y0 + y1) // 2), fill=FLAG)
        if centrepiece:                                   # a roast on a long platter in front of Gregorio
            cx = (x0 + x1) // 2
            d.ellipse((cx - 9, y0 + 2, cx + 9, y1 - 2), fill=STEEL, outline=INK)
            d.ellipse((cx - 6, y0 + 3, cx + 6, y1 - 3), fill=(176, 110, 70), outline=(110, 70, 44))
            d.point((cx - 4, y0 + 5), fill=LEAFG)
            d.point((cx + 4, y0 + 5), fill=LEAFG)


def plant(d, x, y):
    d.rectangle((x - 3, y - 4, x + 3, y), fill=(130, 70, 56), outline=INK)
    for dx, dy in ((-4, -9), (0, -12), (4, -9), (-2, -7), (2, -7), (0, -8)):
        d.ellipse((x + dx - 2, y + dy - 2, x + dx + 2, y + dy + 2), fill=LEAFG, outline=INK)


def pedestal(d, x, y, vase=True):
    d.rectangle((x - 4, y - 8, x + 4, y), fill=OBSIDIAN, outline=INK)
    d.line((x - 3, y - 7, x - 3, y - 2), fill=OBS_SHEEN)
    if vase:
        d.ellipse((x - 3, y - 17, x + 3, y - 8), fill=WHITE, outline=INK)
        d.rectangle((x - 1, y - 20, x + 1, y - 16), fill=WHITE, outline=INK)
        d.point((x, y - 12), fill=FLAG)


# ---------------------------------------------------------------- the hall

def hall_mask():
    m = Image.new("L", (HW, HH), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((14, 24, 286, 188), radius=10, fill=255)
    d.ellipse((246, 120, 312, 186), fill=255)               # round bay for the musicians
    d.rectangle((4, 146, 20, 174), fill=255)                # the vestibule at the hall door
    d.rectangle((14, 24, 286, 40), fill=255)
    return m


def floor_layer(mask):
    img = Image.new("RGBA", (HW, HH), WALL_BG + (255,))
    d = ImageDraw.Draw(img)
    r = random.Random(11)
    floor = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    fd = ImageDraw.Draw(floor)
    for y in range(0, HH, 8):                               # red stone flags
        for x in range(-(y % 16) // 2, HW, 16):
            fd.rectangle((x, y, x + 14, y + 6), fill=shade(REDS[3], r.choice((-30, -22, -16, -10))))
    border = ImageChops_sub(mask, mask.filter(ImageFilter.MinFilter(15)))
    chk = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    cd = ImageDraw.Draw(chk)
    for y in range(0, HH, 5):                               # black and white inlay along the walls
        for x in range(0, HW, 5):
            cd.rectangle((x, y, x + 4, y + 4), fill=OBSIDIAN if (x // 5 + y // 5) % 2 else WHITE_D)
    floor.paste(chk, (0, 0), border)
    img.paste(floor, (0, 0), mask)
    return img


def ImageChops_sub(a, b):
    from PIL import ImageChops
    return ImageChops.subtract(a, b)


def walls(img, mask):
    """The north wall (red stone with windows, banners, the kitchen door), outlines round the floor."""
    d = ImageDraw.Draw(img)
    r = random.Random(3)
    d.rectangle((8, 8, 292, 24), fill=REDS[1])
    for row, y in enumerate(range(9, 24, 4)):
        for x in range(8 - (row % 2) * 4, 292, 8):
            d.rectangle((max(8, x), y, min(292, x + 6), y + 2), fill=shade(REDS[1], r.choice((-18, -8, 0, 8))))
    folk_band(d, 9, 291, 21)
    d.rectangle((8, 8, 292, 24), outline=INK)
    for x in (30, 66, 110, 190):                            # tall windows with the glow of the volcano
        window(d, x, 11, lit=True, tall=False)
    for x in (134, 160):                                    # banners either side of the head
        banner(d, x, 9, 11)
    d.rectangle((140, 8, 160, 23), fill=FLAG, outline=INK)  # the big tapestry behind Gregorio
    d.rectangle((142, 10, 158, 21), outline=WHITE)
    d.polygon([(150, 11), (154, 17), (150, 20), (146, 17)], fill=WHITE)    # a flame / drop in white
    d.polygon([(150, 14), (152, 17), (150, 19), (148, 17)], fill=LAVA)
    d.rectangle((230, 9, 246, 24), fill=DOOR, outline=INK)  # the kitchen door
    d.rectangle((232, 11, 244, 24), fill=(96, 56, 44), outline=INK)
    d.line((238, 11, 238, 24), fill=INK)
    d.point((236, 18), fill=WHITE)
    d.point((240, 18), fill=WHITE)
    d.rectangle((228, 7, 248, 9), fill=WHITE)               # lintel
    d.rectangle((0, 150, 8, 170), fill=DOOR, outline=INK)   # the hall door (west)
    d.rectangle((1, 152, 7, 169), fill=(96, 56, 44), outline=INK)
    d.line((1, 160, 7, 160), fill=INK)
    d.point((6, 164), fill=WHITE)
    for pt in mask_edge(mask):
        d.point(pt, fill=INK)


def mask_edge(mask):
    from PIL import ImageChops
    edge = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), mask)
    px = edge.load()
    return [(x, y) for y in range(edge.height) for x in range(edge.width) if px[x, y]]


def dance_floor(img):
    d = ImageDraw.Draw(img)
    cx, cy = DANCE_C
    rx, ry = DANCE_R
    d.ellipse((cx - rx - 3, cy - ry - 3, cx + rx + 3, cy + ry + 3), fill=FLAG, outline=INK)
    tiles = Image.new("RGBA", (HW, HH), (0, 0, 0, 0))
    td = ImageDraw.Draw(tiles)
    for y in range(cy - ry, cy + ry + 6, 6):
        for x in range(cx - rx, cx + rx + 6, 6):
            td.rectangle((x, y, x + 5, y + 5), fill=OBSIDIAN if ((x - cx + rx) // 6 + (y - cy + ry) // 6) % 2 else WHITE)
    m = Image.new("L", (HW, HH), 0)
    ImageDraw.Draw(m).ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=255)
    img.paste(tiles, (0, 0), m)
    d.ellipse((cx - 9, cy - 6, cx + 9, cy + 6), fill=FLAG, outline=WHITE)   # medallion in the middle
    d.ellipse((cx - 3, cy - 2, cx + 3, cy + 2), fill=WHITE)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=INK)


SEATS = {   # name: (feet x, feet y)
    "OPTO": (106, 54), "MC": (128, 54), "GREGORIO": (150, 54), "GENERAL": (174, 54), "STIPKI": (198, 54),
    "DONAT": (88, 88), "VEKI": (88, 114),
    "TREASURY": (46, 88), "BOJKO": (46, 114),
    "MALKO": (212, 88), "OLGRA": (212, 114), "INTERIOR": (254, 88),
}
HEAD = (66, 42, 234, 54)
WEST_ARM = (60, 54, 72, 158)
EAST_ARM = (228, 54, 240, 158)


def draw_furniture(img):
    d = ImageDraw.Draw(img)
    # the U-shaped table
    for b, vert, seed in ((HEAD, False, 1), (WEST_ARM, True, 2), (EAST_ARM, True, 3)):
        table_top(d, b, vertical=vert)
        dress_table(d, b, vert, seed, centrepiece=(b == HEAD))
    # braziers, plants, pedestals, the sideboard, the stage
    d.rectangle((16, 58, 28, 104), fill=WOOD, outline=INK)                  # sideboard on the west wall
    d.rectangle((17, 59, 27, 62), fill=WOOD_LIGHT)
    d.ellipse((18, 66, 26, 74), fill=STEEL, outline=INK)                    # the roast pig on its platter
    d.ellipse((19, 68, 25, 73), fill=(176, 110, 70))
    for y in (80, 88, 96):
        d.rectangle((19, y, 25, y + 4), fill=WHITE, outline=INK)            # stacked plates
        d.point((22, y + 2), fill=FLAG)
    pedestal(d, 272, 58)
    pedestal(d, 272, 98, vase=False)
    d.ellipse((266, 88, 278, 94), fill=WHITE, outline=INK)                  # a white bust
    d.rectangle((270, 82, 274, 90), fill=WHITE, outline=INK)
    plant(d, 20, 140)
    plant(d, 300, 40)
    plant(d, 20, 186)
    plant(d, 40, 36)
    plant(d, 236, 186)
    # the musicians' stage in the bay
    d.ellipse((252, 126, 306, 182), fill=WOOD, outline=INK)
    d.ellipse((256, 130, 302, 178), fill=WOOD_LIGHT)
    d.ellipse((260, 134, 298, 174), outline=WOOD)
    d.ellipse((252, 126, 306, 182), outline=INK)
    # a drum and a bass tamburica on the stage
    d.ellipse((288, 156, 298, 164), fill=FLAG, outline=INK)
    d.rectangle((288, 160, 298, 166), fill=FLAG, outline=INK)
    d.ellipse((288, 164, 298, 168), fill=FLAG, outline=INK)
    d.line((290, 160, 296, 160), fill=WHITE)
    d.line((262, 164, 262, 176), fill=WOOD_DARK, width=2)
    d.ellipse((259, 172, 266, 180), fill=WOOD, outline=INK)
    # chandelier glow rings over the table corners are drawn later as light


def wall_features(img, sprites):
    for x, y in ((24, 34), (276, 38), (28, 176), (254, 114)):
        sprites.append((y + 14, brazier(), x - 6, y - 6))


def light_layer(img, spots):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for x, y, r, a in spots:
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 190, 110, a))
    lay = lay.filter(ImageFilter.GaussianBlur(6))
    img.alpha_composite(lay)


def build_hall():
    mask = hall_mask()
    img = floor_layer(mask)
    walls(img, mask)
    dance_floor(img)
    draw_furniture(img)
    sprites = []      # (sort y, image, x, top)

    def put(sprite, x, feet, flip=False, note=None):
        s = sprite.transpose(Image.FLIP_LEFT_RIGHT) if flip else sprite
        sprites.append((feet, s, int(x - s.width / 2), int(feet - s.height + 1)))

    # seated diners; chairs go behind them
    chair_sprites = []
    for name, (x, y) in SEATS.items():
        if name == "GENERAL":
            continue
        chair_sprites.append((y - 2, high_chair(), x - 9, y - 18))
    sprites.extend(chair_sprites)
    sprites.append((52, high_chair(True), 174 - 13, 54 - 22))
    put(crop(dog()), 174, 53)
    put(spr("player_blue.png"), *SEATS["MC"])
    put(spr("skamp/opto.png"), *SEATS["OPTO"])
    put(spr("smokva/donat.png"), *SEATS["DONAT"])
    put(spr("iskra/npcs/veki.png"), *SEATS["VEKI"])
    put(figure(gregorio), *SEATS["GREGORIO"])
    put(figure(lika), *SEATS["STIPKI"])
    put(figure(highlander), *SEATS["MALKO"])
    put(figure(kokoshnik), *SEATS["OLGRA"])
    put(figure(sukmana), *SEATS["BOJKO"])
    put(figure(minister_treasury), *SEATS["TREASURY"])
    put(figure(minister_interior), *SEATS["INTERIOR"])
    # inner-side diners face the dance floor, so mirror those on the east arm outside
    # dancers in a ring (kolo); the south gap stays open for the soldier
    cx, cy = DANCE_C
    for k in range(6):
        a = math.radians(k * 60)
        x, y = cx + math.cos(a) * 30, cy + 4 + math.sin(a) * 18
        put(crop(dancer_woman() if k % 2 == 0 else dancer_man()), x, y, flip=(k % 4 == 3))
    # musicians in the bay
    put(crop(musician()), 268, 150)
    put(crop(musician()), 282, 172, flip=True)
    put(crop(person((60, 44, 40), WHITE, (40, 36, 44))), 296, 146, flip=True)
    # guards at the doors
    put(figure(cossack), 28, 150)
    put(figure(chokha), 28, 184)
    put(figure(chokha), 254, 36)
    put(figure(cossack), 222, 34)
    # servants, the cook at the kitchen door
    put(crop(servant()), 252, 62)
    put(crop(servant(tray=False, jug=True)), 262, 120, flip=True)
    put(crop(servant()), 240, 38)
    # the soldier with the news, next to Gregorio's chair in front of the table
    put(crop(soldier()), 146, 76)
    sprites.sort(key=lambda s: s[0])
    for feet, s, x, top in sprites:
        if s.width < 60 and s.height > 18:
            shade_lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
            ImageDraw.Draw(shade_lay).ellipse((x + 2, feet - 2, x + s.width - 2, feet + 2), fill=(20, 10, 20, 70))
            img.alpha_composite(shade_lay)
        img.alpha_composite(s, (x, top))
    # lights
    glow = [(x + 0, y, 22, 50) for x, y in ((24, 34), (276, 38), (28, 176), (254, 114))]
    glow += [(120, 48, 40, 34), (150, 48, 40, 34), (180, 48, 40, 34), (66, 110, 30, 28), (234, 110, 30, 28)]
    glow += [(x, 14, 14, 50) for x in (33, 69, 113, 193)]
    light_layer(img, glow)
    return img


# ---------------------------------------------------------------- the kitchen and the pantry

def tile_floor(w, h, c1, c2, step=6):
    img, d = canvas(w, h)
    for y in range(0, h, step):
        for x in range(0, w, step):
            d.rectangle((x, y, x + step - 1, y + step - 1), fill=c1 if (x // step + y // step) % 2 else c2)
    return img, d


def kitchen():
    """The palace kitchen: a hearth, a range, a long prep table, barrels, pots. Door 3 south, door 4 west, door 5 east."""
    img, d = tile_floor(130, 100, (150, 100, 90), (128, 84, 76))
    d.rectangle((0, 0, 129, 22), fill=REDS[2])
    for y in range(2, 22, 4):
        d.line((0, y, 129, y), fill=shade(REDS[2], -14))
    d.rectangle((8, 2, 40, 22), fill=OBSIDIAN, outline=INK)                  # the hearth
    d.rectangle((12, 8, 36, 22), fill=(20, 14, 18))
    d.ellipse((16, 12, 32, 22), fill=LAVA)
    d.ellipse((20, 15, 28, 22), fill=LAVA_HOT)
    d.line((12, 10, 36, 10), fill=STEEL_DARK)                                 # spit
    d.ellipse((18, 6, 30, 11), fill=(176, 110, 70), outline=INK)
    d.rectangle((52, 4, 84, 22), fill=STEEL_DARK, outline=INK)                # the range with pots
    for x in (56, 66, 76):
        d.ellipse((x, 8, x + 8, 16), fill=OBSIDIAN, outline=INK)
        d.ellipse((x + 1, 9, x + 7, 13), fill=(210, 190, 150))
    for x in (96, 106, 116):                                                   # pots hanging on the wall
        d.line((x, 0, x, 6), fill=INK)
        d.ellipse((x - 4, 6, x + 4, 14), fill=STEEL, outline=INK)
    d.rectangle((30, 40, 100, 54), fill=WOOD_LIGHT, outline=INK)               # long prep table
    d.line((30, 52, 100, 52), fill=WOOD)
    d.ellipse((40, 42, 62, 50), fill=STEEL, outline=INK)
    d.ellipse((43, 43, 59, 49), fill=(176, 110, 70))                           # a roast
    for x in (70, 78, 86, 94):
        d.rectangle((x, 43, x + 4, 47), fill=WHITE, outline=INK)               # plates ready
    for x in (6, 16):                                                           # barrels
        d.ellipse((x, 62, x + 9, 66), fill=WOOD_LIGHT, outline=INK)
        d.rectangle((x, 64, x + 9, 76), fill=WOOD, outline=INK)
        d.ellipse((x, 72, x + 9, 78), fill=WOOD, outline=INK)
    for x, y in ((108, 66), (116, 72), (110, 78)):                              # sacks
        d.ellipse((x, y, x + 10, y + 9), fill=(196, 176, 130), outline=INK)
    d.rectangle((56, 70, 84, 80), fill=WOOD, outline=INK)                       # trays stacked for the servers
    for x in (58, 66, 74):
        d.ellipse((x, 72, x + 8, 78), fill=STEEL, outline=INK)
    d.rectangle((0, 0, 129, 99), outline=INK, width=2)
    d.rectangle((54, 97, 74, 99), fill=DOOR)                                    # door 3, to the hall
    d.rectangle((0, 40, 2, 54), fill=DOOR)                                      # door 4, to the pantry
    d.rectangle((127, 36, 129, 52), fill=DOOR)                                  # door 5, to the service yard
    img.alpha_composite(crop(cook()), (14, 24))
    img.alpha_composite(crop(servant()), (66, 58))
    img.alpha_composite(crop(servant(tray=False, jug=True)), (96, 24))
    return img, [(64, 95, 3), (4, 47, 4), (126, 44, 5)]


def pantry():
    """The pantry: shelves of jars, hanging hams, a wine rack."""
    img, d = tile_floor(56, 50, (140, 96, 88), (122, 82, 76))
    d.rectangle((0, 0, 55, 10), fill=REDS[2])
    for x in range(4, 52, 12):
        d.rectangle((x, 2, x + 8, 9), fill=WOOD, outline=INK)
        for jx in (x + 1, x + 4):
            d.rectangle((jx, 3, jx + 2, 6), fill=(190, 80, 70), outline=INK)
    for x in (10, 22, 34):                                                      # hams on hooks
        d.line((x, 10, x, 16), fill=INK)
        d.ellipse((x - 4, 16, x + 4, 26), fill=(190, 100, 90), outline=INK)
    d.rectangle((38, 22, 54, 46), fill=WOOD_DARK, outline=INK)                  # wine rack
    for y in range(25, 45, 5):
        for x in (41, 47):
            d.ellipse((x, y, x + 4, y + 3), fill=(90, 30, 40), outline=INK)
    d.rectangle((6, 34, 24, 44), fill=WOOD, outline=INK)                         # cheese and bread table
    d.ellipse((9, 36, 15, 41), fill=(236, 210, 130), outline=INK)
    d.rectangle((17, 37, 22, 41), fill=(190, 140, 90), outline=INK)
    d.rectangle((0, 0, 55, 49), outline=INK, width=2)
    d.rectangle((53, 22, 55, 36), fill=DOOR)
    return img, [(52, 30, 4)]


# ---------------------------------------------------------------- the plan

PLAN_W, PLAN_H = 330, 215
GH_AT = (4, 80)        # the great hall on the plan
HALL_AT = (110, 76)    # the banquet hall image origin on the plan
KIT_AT = (197, 30)
PANTRY_AT = (169, 38)
YARD_AT = (262, 34)


def half(im):
    return im.resize((im.width // 2, im.height // 2), Image.NEAREST)


def plan_sheet(hall, kit, pan):
    """Great hall, portrait corridor, banquet hall, kitchen, pantry and yard at half size (the sheet shows it 2x)."""
    from create_phoenix_concept import great_hall
    img, d = canvas(PLAN_W, PLAN_H)
    d.rectangle((0, 0, PLAN_W - 1, PLAN_H - 1), fill=PLAN_BG)
    gh, _, _ = great_hall()
    img.alpha_composite(half(gh), GH_AT)
    # portrait corridor: east from door 1, south beside the hall, in at door 2
    cor = (118, 76, 70)
    d.rectangle((79, 86, 106, 96), fill=cor, outline=INK)
    d.rectangle((96, 86, 106, 160), fill=cor, outline=INK)
    d.rectangle((96, 150, 112, 160), fill=cor, outline=INK)
    d.rectangle((97, 88, 105, 158), fill=cor)
    d.line((101, 96, 101, 148), fill=RUNNER)
    for y in range(100, 150, 12):                                    # portraits on the west wall
        d.rectangle((97, y, 99, y + 5), fill=WOOD, outline=INK)
        d.point((98, y + 2), fill=WHITE)
    for y in (106, 130):
        d.rectangle((103, y, 105, y + 5), fill=WOOD, outline=INK)
        d.point((104, y + 2), fill=WHITE)
    img.alpha_composite(half(hall), HALL_AT)
    img.alpha_composite(half(kit), KIT_AT)
    img.alpha_composite(half(pan), PANTRY_AT)
    d.rectangle((YARD_AT[0], YARD_AT[1], YARD_AT[0] + 58, YARD_AT[1] + 46), fill=(96, 92, 100), outline=INK, width=2)
    for x in range(YARD_AT[0] + 6, YARD_AT[0] + 56, 8):
        d.line((x, YARD_AT[1] + 2, x, YARD_AT[1] + 44), fill=(82, 78, 88))
    d.ellipse((YARD_AT[0] + 16, YARD_AT[1] + 12, YARD_AT[0] + 40, YARD_AT[1] + 28), fill=WOOD, outline=INK)   # a cart
    d.ellipse((YARD_AT[0] + 14, YARD_AT[1] + 26, YARD_AT[0] + 22, YARD_AT[1] + 34), fill=INK)
    d.rectangle((YARD_AT[0] + 44, YARD_AT[1] + 30, YARD_AT[0] + 54, YARD_AT[1] + 42), fill=WOOD_LIGHT, outline=INK)   # crates
    d.rectangle((231, 80, 245, 82), fill=DOOR)

    tags = [(42, 128, "GREAT HALL"), (190, 181, "BANQUET HALL"), (232, 16, "KITCHEN"), (183, 22, "PANTRY"),
            (292, 22, "SERVICE YARD"), (52, 146, "PORTRAIT"), (52, 156, "CORRIDOR")]
    marks = {1: (79, 91), 2: (111, 155), 3: (238, 80), 4: (198, 53), 5: (263, 52)}
    return img, marks, tags


# ---------------------------------------------------------------- assemble

def main():
    sheet = Image.new("RGBA", (SHEET_W, SHEET_H), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=GOLD, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def tag(x, y, text, fg=WHITE, bg=INK):
        w = int(d.textlength(text, font=FONT))
        d.rectangle((x - w // 2 - 3, y, x + w // 2 + 3, y + 12), fill=bg + (255,), outline=(90, 80, 110))
        d.text((x - w // 2, y + 1), text, font=FONT, fill=fg)

    def ylabel(x, y, text):
        w = int(d.textlength(text, font=FONT))
        d.rectangle((x - w // 2 - 4, y, x + w // 2 + 3, y + 13), fill=GOLD, outline=INK)
        d.text((x - w // 2, y + 2), text, font=FONT, fill=INK)

    d.text((14, 10), "PHOENIX: THE DINNER IN GREGORIO'S PALACE", font=FONT, fill=CREAM)
    hall = build_hall()
    kit, kmarks = kitchen()
    pan, pmarks = pantry()
    OX, OY = 14, 44
    sheet.alpha_composite(hall.resize((HW * S, HH * S), Image.NEAREST), (OX, OY))
    label(OX, OY - 16, "THE BANQUET HALL (3x, game-size sprites)")

    def at(x, y):
        return OX + x * S, OY + y * S

    # the soldier's way (green) and the servants' way (red dashed)
    dashed(d, [at(*p) for p in [(6, 160), (30, 168), (100, 172), (150, 172), (150, 110), (150, 84)]], GREEN, dash=8, gap=5, width=3)
    ax, ay = at(150, 82)
    d.polygon([(ax, ay - 2), (ax - 8, ay + 12), (ax + 8, ay + 12)], fill=GREEN, outline=INK)
    dashed(d, [at(*p) for p in [(239, 26), (248, 36), (258, 56), (258, 160), (252, 182), (150, 184), (40, 180), (36, 160), (30, 130)]],
           ROUTE, dash=6, gap=4, width=3)

    names = {"OPTO": "OPTO", "MC": "MC", "GREGORIO": "GREGORIO", "GENERAL": "GENERAL (dog)", "STIPKI": "STIPKI",
             "DONAT": "DONAT", "VEKI": "VEKI", "TREASURY": "TREASURY", "BOJKO": "BOJKO",
             "MALKO": "MALKO", "OLGRA": "OLGRA", "INTERIOR": "INTERIOR"}
    for key, (x, y) in SEATS.items():
        px, py = at(x, y)
        col = (255, 190, 190) if key in ("GREGORIO", "GENERAL") else WHITE
        tag(px, py + (20 if y == 54 else 3), names[key], fg=col)
    ylabel(OX + 278 * S, OY + 192 * S - 14, "MUSICIANS' CORNER")
    ylabel(OX + 150 * S, OY + 197 * S, "OPEN END OF THE U (the soldier comes in here)")
    ylabel(OX + 40 * S, OY + 190 * S, "HALL DOOR (2)")
    ylabel(*at(122, 91), "DANCE FLOOR (kolo)")
    tag(OX + 118 * S, OY + 70 * S, "SOLDIER: news", fg=(150, 255, 170))
    marker(d, OX + 20 * S, OY + 160 * S, 2, 9)
    marker(d, OX + 238 * S, OY + 6 * S, 3, 9)

    # the plan
    plan, marks, ptags = plan_sheet(hall, kit, pan)
    px0, py0 = 1000, 44
    big_plan = plan.resize((plan.width * 2, plan.height * 2), Image.NEAREST)
    sheet.alpha_composite(big_plan, (px0, py0))
    label(px0, py0 - 16, "PLAN: great hall, corridor, banquet hall, kitchen (half size, shown 2x)")
    for x, y, t in ptags:
        ylabel(px0 + x * 2, py0 + y * 2, t)
    for n, (x, y) in marks.items():
        marker(d, px0 + x * 2, py0 + y * 2, n, 8)
    ty = py0 + big_plan.height + 8
    d.text((px0, ty),
           "The great hall (left) gets one new door in its east wall; it opens on a portrait corridor that runs east, then south\n"
           "along the banquet hall, to the hall door in the south-west corner (guards). The kitchen is north of the hall, with\n"
           "a pantry on its west side and a service yard on its east side.",
           font=FONT, fill=CREAM, spacing=3)
    ly = ty + 56
    label(px0, ly, "CONNECTIONS (numbers on both sheets)")
    legend = [
        "1 Great hall east door (new, above the braziers): great hall -> portrait corridor",
        "2 Hall door, south-west corner: portrait corridor -> banquet hall (two guards)",
        "3 Kitchen door, north wall by the head table: banquet hall <-> kitchen (guard)",
        "4 Pantry door: kitchen <-> pantry",
        "5 Service yard door: kitchen <-> service yard (cart, supplies)",
    ]
    d.text((px0, ly + 20), "\n".join(legend), font=FONT, fill=CREAM, spacing=4)
    ly2 = ly + 112
    label(px0, ly2, "WHO SITS WHERE")
    d.text((px0, ly2 + 20),
           "Head table, west to east: Opto, MC, Gregorio, General (own chair, medals), Stipki.\n"
           "West arm: Donat and Veki inside, the Treasury minister and Bojko outside.\n"
           "East arm: Malko and Olgra inside, the Interior minister outside.\n"
           "Kolo: three women and three men dance on the checked floor; the south gap stays open.\n"
           "Green arrow: the soldier. Red dashed line: the servants' way from the kitchen.",
           font=FONT, fill=CREAM, spacing=4)

    # lower row
    LY = 770
    label(14, LY, "THE HEAD TABLE, CLOSER (5x)")
    cr = hall.crop((90, 24, 210, 82)).resize((120 * 5, 58 * 5), Image.NEAREST)
    sheet.alpha_composite(cr, (14, LY + 18))
    d.text((14, LY + 22 + cr.height),
           "Gregorio in the middle, General on his own wide chair with a medal ribbon, Stipki beyond; MC and Opto on his left.",
           font=FONT, fill=CREAM)
    kx = 14 + 600 + 30
    label(kx, LY, "KITCHEN (3x)")
    kbig = kit.resize((kit.width * 3, kit.height * 3), Image.NEAREST)
    sheet.alpha_composite(kbig, (kx, LY + 18))
    for x, y, n in kmarks:
        marker(d, kx + x * 3, LY + 18 + y * 3, n, 8)
    d.text((kx, LY + 22 + kbig.height), "Hearth with a spit and a range on the north wall, the long prep table,\nbarrels and sacks. Door 3 south, 4 west, 5 east.",
           font=FONT, fill=CREAM, spacing=3)
    pxx = kx + kbig.width + 26
    label(pxx, LY, "PANTRY (3x)")
    pbig = pan.resize((pan.width * 3, pan.height * 3), Image.NEAREST)
    sheet.alpha_composite(pbig, (pxx, LY + 18))
    for x, y, n in pmarks:
        marker(d, pxx + x * 3, LY + 18 + y * 3, n, 8)
    d.text((pxx, LY + 22 + pbig.height), "Jars, hams, a wine rack.", font=FONT, fill=CREAM)

    d.text((14, SHEET_H - 36),
           "The banquet hall is east of the great hall: a U-shaped table open to the south, Gregorio at the head with the Lastans on his left and General on his right, the kolo on the checked floor,\n"
           "the musicians in the round bay in the south-east corner, guards at the hall door (south-west) and the kitchen door (north-east). A soldier comes in by the hall door and whispers to Gregorio.",
           font=FONT, fill=CREAM, spacing=4)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
