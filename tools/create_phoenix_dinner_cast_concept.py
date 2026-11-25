#!/usr/bin/python3
"""Cast sheet for the Phoenix dinner: two state ministers, two folk dancers and a musician.

They are minor characters in the Breecian style of create_breecia_admins_concept.py: red, white
and black (fur, belts, boots), no gold, regular head shape. Each is told apart by clothes: a hat
or headdress, a chain of office or a sash, and the embroidery on the vest.

- minister_treasury(): older, grey beard, long red coat with a white fur collar, round black fur
  hat, a chain of white beads with a red medallion;
- minister_interior(): younger, thin moustache, black high-collared tunic, a white sash across
  the chest, a tall white peaked cap with a red band, a steel chain with a medallion;
- dancer_woman(): a flower wreath with long ribbons, white blouse with wide sleeves, an
  embroidered red vest, a red-and-white striped apron over a red skirt;
- dancer_man(): a flat black hat with a red ribbon and a feather, white shirt, black waistcoat
  with red embroidery, a red sash, wide white trousers, black boots;
- musician(): a black cap with a red band, a grey moustache, a red-and-white accordion on the
  chest, black vest, a ribbon pinned to the shoulder.

Each figure comes from its own function and returns a 24x36 RGBA sprite (the Admin sprite size),
so it can be reused as a game sprite later.
Writes art/concepts/phoenix_dinner_cast_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_skamp_cast_concept import body, boots, OUTLINE
from create_breecia_admins_concept import (RED, RED_D, RED_L, WHITE, WHITE_D, BLACK, FUR, FUR_L,
                                           STEEL, STEEL_D, STEEL_L, SKIN, SKIN_TAN, GREY, sleeves,
                                           BG, STONE, STONE_D)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/phoenix_dinner_cast_concept.png"

HAIR_DARK = (50, 36, 30)
HAIR_BROWN = (110, 74, 48)
HAIR_FAIR = (206, 168, 100)
PINK = (236, 138, 130)
LEAF = (82, 128, 78)


def minister_treasury():
    f = body(skin=SKIN, hair=GREY, shirt=RED_D, trousers=BLACK)
    f.box(4, -1, 11, 2, FUR)                     # round black fur hat
    f.line(5, -2, 10, -2, FUR)
    for x in (5, 7, 9, 11):
        f.pt(x, -1, FUR_L)
    f.line(4, 3, 4, 5, GREY)                     # grey hair at the sides
    f.line(11, 3, 11, 5, GREY)
    f.line(5, 8, 10, 8, WHITE)                   # white beard
    f.line(6, 9, 9, 9, WHITE)
    f.line(7, 10, 8, 10, WHITE_D)
    sleeves(f, RED_D, rows=range(10, 15))
    for y in range(11, 20):                      # long red coat with a white front stripe
        for x in range(5, 11):
            f.pt(x, y, RED if (x, y) != (7, y) and (x, y) != (8, y) else WHITE_D)
    for y in range(16, 20):
        f.pt(4, y, OUTLINE)
        f.pt(11, y, OUTLINE)
        f.pt(4, y, RED_D)
        f.pt(11, y, RED_D)
    f.line(4, 10, 11, 10, WHITE)                 # white fur collar
    f.line(4, 11, 5, 11, WHITE_D)
    f.line(10, 11, 11, 11, WHITE_D)
    for i, (x, y) in enumerate(((5, 12), (5, 13), (6, 14), (7, 14), (8, 14), (9, 14), (10, 13), (10, 12))):
        f.pt(x, y, WHITE)                        # chain of white beads
    f.box(7, 15, 8, 16, RED_L)                   # red medallion
    f.pt(7, 15, WHITE)
    f.line(4, 17, 11, 17, BLACK)                 # belt
    boots(f, BLACK, y=20)
    return f.img


def minister_interior():
    f = body(skin=SKIN_TAN, hair=HAIR_DARK, shirt=BLACK, trousers=BLACK)
    f.box(4, -3, 11, 1, WHITE)                   # tall peaked cap
    f.line(4, 1, 11, 1, RED)
    f.line(4, 0, 11, 0, RED)
    f.line(3, 2, 8, 2, BLACK)                    # the peak
    f.pt(8, -2, RED_L)                           # cap badge
    f.line(6, 7, 9, 7, HAIR_DARK)                # thin moustache
    f.pt(5, 8, HAIR_DARK)
    f.pt(10, 8, HAIR_DARK)
    sleeves(f, BLACK, rows=range(10, 15))
    for x in (3, 4, 11, 12):
        f.pt(x, 14, WHITE_D)                     # white cuffs
    f.line(5, 9, 10, 9, BLACK)                   # high collar
    f.pt(5, 9, RED)
    f.pt(10, 9, RED)
    for i, y in enumerate(range(11, 17)):        # white sash from the right shoulder to the left hip
        f.pt(10 - i, y, WHITE)
        f.pt(11 - i, y, WHITE_D)
    for y in range(16, 20):                      # tunic skirt
        for x in range(4, 12):
            f.pt(x, y, BLACK)
        f.pt(3, y, OUTLINE)
        f.pt(12, y, OUTLINE)
    f.line(4, 16, 11, 16, RED_D)                 # red belt
    for x, y in ((5, 10), (5, 11), (6, 12), (8, 12), (9, 11)):   # steel chain round the neck
        f.pt(x, y, STEEL if x % 2 else STEEL_D)
    f.pt(7, 12, STEEL_L)                         # medallion
    f.pt(7, 13, STEEL)
    boots(f, BLACK, y=20)
    return f.img


def dancer_woman():
    f = body(skin=SKIN, hair=HAIR_FAIR, shirt=WHITE, trousers=RED)
    for x in range(4, 12):                       # wreath of red flowers
        f.pt(x, 1, LEAF if x % 2 else RED_L)
    for x in (5, 7, 9, 11):
        f.pt(x, 0, RED_L)
        f.pt(x - 1, 2, RED)
    f.pt(6, -1, WHITE)
    f.pt(9, -1, RED_L)
    for y in range(3, 17):                       # long braid down the back
        f.pt(11, y, HAIR_FAIR if y % 2 else (170, 134, 76))
    for i, y in enumerate(range(3, 14)):         # two ribbons from the wreath
        f.pt(12, y, RED if i % 3 else WHITE)
        f.pt(4, y, WHITE if i % 3 else RED)
    f.pt(6, 5, PINK)                             # rosy cheeks
    f.pt(9, 5, PINK)
    for y in range(10, 14):                      # wide embroidered sleeves
        for x in (2, 3, 4, 11, 12, 13):
            f.pt(x, y, WHITE)
        f.pt(2 if y % 2 else 3, y, RED_L)
        f.pt(13 if y % 2 else 12, y, RED_L)
    for y in range(10, 15):                      # red vest with white lacing
        f.pt(5, y, RED)
        f.pt(10, y, RED)
        f.pt(6 if y % 2 else 9, y, RED_D)
        f.pt(7 if y % 2 else 8, y, WHITE)
    f.line(5, 15, 10, 15, BLACK)                 # belt
    for y in range(16, 22):                      # red skirt, white hem, striped apron
        w = 1 if y < 19 else 2
        for x in range(5 - w, 11 + w):
            f.pt(x, y, RED)
        f.pt(5 - w - 1, y, OUTLINE)
        f.pt(11 + w, y, OUTLINE)
        for x in (6, 7, 8, 9):
            f.pt(x, y, WHITE if (x + y) % 2 else RED_L)
    f.line(3, 21, 12, 21, WHITE)
    f.line(5, 22, 10, 22, BLACK)
    return f.img


def dancer_man():
    f = body(skin=SKIN, hair=HAIR_BROWN, shirt=WHITE, trousers=WHITE_D)
    f.box(4, 1, 11, 2, BLACK)                    # flat black hat
    f.line(4, 1, 11, 1, FUR)
    f.line(4, 2, 11, 2, RED)                     # red ribbon
    f.pt(11, 3, RED)
    f.pt(11, 4, RED)
    for y in range(-4, 1):                       # feather
        f.pt(10, y, WHITE if y % 2 else WHITE_D)
    f.pt(11, -3, WHITE_D)
    f.line(6, 8, 9, 8, HAIR_BROWN)
    sleeves(f, WHITE, rows=range(10, 15))
    for x in (3, 12):
        f.pt(x, 11, RED)
    for x in (4, 11):
        f.pt(x, 14, RED)                         # embroidered cuffs
    for y in range(10, 15):                      # black waistcoat with red embroidery
        for x in (5, 6, 9, 10):
            f.pt(x, y, BLACK)
        f.pt(6 if y % 2 else 9, y, RED)
        f.pt(5 if y % 2 else 10, y, RED_D)
    f.pt(7, 10, WHITE_D)
    f.pt(8, 10, WHITE_D)
    f.box(4, 15, 11, 16, RED)                    # wide red sash with a tail
    f.line(4, 15, 11, 15, RED_L)
    f.pt(11, 17, RED_D)
    f.pt(11, 18, RED_D)
    for y in range(17, 20):                      # wide white trousers
        f.pt(4, y, WHITE)
        f.pt(11, y, WHITE)
    boots(f, BLACK, y=20)
    f.line(4, 20, 7, 20, RED_D)
    f.line(8, 20, 11, 20, RED_D)
    return f.img


def musician():
    f = body(skin=SKIN_TAN, hair=GREY, shirt=BLACK, trousers=BLACK)
    f.box(4, 0, 11, 2, BLACK)                    # soft cap with a red band
    f.line(4, 2, 11, 2, RED)
    f.line(5, -1, 10, -1, BLACK)
    f.line(5, 7, 10, 7, GREY)                    # big grey moustache
    f.pt(4, 8, GREY)
    f.pt(11, 8, GREY)
    sleeves(f, WHITE, rows=range(10, 14))
    f.line(7, 10, 8, 10, WHITE)                  # shirt collar
    for y in range(11, 19):                      # ribbon hanging from the shoulder
        f.pt(3, y, RED if y % 2 else WHITE)
    f.box(3, 12, 4, 16, BLACK)                   # accordion: black end plates, red bellows
    f.box(11, 12, 12, 16, BLACK)
    for x in range(5, 11):
        for y in range(12, 17):
            f.pt(x, y, RED if x % 2 else RED_D)  # vertical folds
        f.pt(x, 12, WHITE)
        f.pt(x, 16, WHITE)
    for y in (13, 15):
        f.pt(12, y, WHITE)                       # keys
    f.pt(3, 17, SKIN_TAN)                        # hands on the ends
    f.pt(12, 17, SKIN_TAN)
    f.pt(4, 17, SKIN_TAN)
    f.pt(11, 17, SKIN_TAN)
    boots(f, BLACK, y=20)
    return f.img


FIGURES = (
    (minister_treasury, "MINISTER OF THE TREASURY", "grey beard, black fur hat, bead chain"),
    (minister_interior, "MINISTER OF THE INTERIOR", "white peaked cap, sash, steel chain"),
    (dancer_woman, "DANCER (woman)", "flower wreath, ribbons, striped apron"),
    (dancer_man, "DANCER (man)", "feathered hat, black waistcoat, red sash"),
    (musician, "MUSICIAN", "accordion, soft cap, shoulder ribbon"),
)

COL = 230
SCALE = 4


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main():
    w = 20 + COL * len(FIGURES)
    h = 330
    img = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "PHOENIX DINNER: ministers, dancers and musician (sprite size and 4x)", fill=WHITE, font=font(18))
    d.text((20, 38), "red + white, black for boots, belts and fur; no gold. Minor characters, told apart by hats, chains and sashes.",
           fill=WHITE_D, font=font(13))
    floor = 240
    d.rectangle((0, floor, w, floor + 12), fill=STONE)
    for x in range(0, w, 30):
        d.line((x, floor, x, floor + 12), fill=STONE_D)
    for i, (build, name, note) in enumerate(FIGURES):
        x0 = 20 + i * COL
        spr = build()
        big = spr.resize((24 * SCALE, 36 * SCALE), Image.NEAREST)
        img.paste(big, (x0 + 20, floor + 4 - big.height), big)
        img.paste(spr, (x0 + 20 + big.width + 14, floor + 4 - spr.height), spr)
        d.text((x0 + 20 + big.width + 8, floor + 8), "1x", fill=WHITE_D, font=font(11))
        for j, (txt, col, size) in enumerate(((name, RED_L, 13), (note, WHITE_D, 11))):
            d.text((x0 + 4, 268 + j * 20), txt, fill=col, font=font(size))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
