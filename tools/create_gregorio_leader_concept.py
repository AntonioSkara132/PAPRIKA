#!/usr/bin/python3
"""Concept sheet: three designs that make Gregorio look like Breecia's President rather than
one of his soldiers, next to his current sprite.

The current sprite (create_breecia_admins_concept.gregorio) reads as a soldier because of the
narrow hussar dolman with white braid across the chest and the fur kalpak. Every design drops
the kalpak for bare, swept-back grey hair, keeps the grey moustache and the halberd, and
changes the coat:

1. Inaugural sash: a fitted oxblood coat with two short tails and one broad ivory sash from the
   right shoulder to the left hip. The Kizaru plate edges show under the coat hem.
2. Phoenix mantle: a dark red coat with a short white half-cape on the left shoulder that ends
   in two stepped feather points, with red lining showing at its inner edge. The Kizaru plates
   sit on the uncovered right side.
3. Seal of office: a formal red coat hanging open in an inverted V over charcoal armour, a broad
   ivory collar and one square seal high on the chest (ivory with a red phoenix dot, because
   gold is the Republic's colour). The Kizaru plate edges sit below the waist.

Each figure is shown large, then at game size (1x) and 2x, so the reading at play size can be
judged. The user picked design 2 with the bare hair (2026-12-11); president() draws the game
sprite and tools/build_phoenix_world.py uses it. Writes art/concepts/gregorio_leader_concept.png.
Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_skamp_cast_concept import body, boots, Fig, OUTLINE
import create_breecia_admins_concept as admins

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/gregorio_leader_concept.png"

RED = admins.RED
RED_D = admins.RED_D
RED_L = admins.RED_L
WHITE = admins.WHITE
WHITE_D = admins.WHITE_D
BLACK = admins.BLACK
FUR = admins.FUR
FUR_L = admins.FUR_L
GREY = admins.GREY
GREY_L = (196, 192, 186)
GREY_D = (110, 106, 104)
SKIN = admins.SKIN
STEEL = admins.STEEL
STEEL_D = admins.STEEL_D
OXBLOOD = (118, 26, 36)
OXBLOOD_L = (150, 40, 48)
IVORY = (240, 230, 206)
IVORY_D = (204, 190, 160)
CHARCOAL = (58, 56, 66)
CHARCOAL_L = (88, 86, 98)
PLATE = (232, 194, 84)        # the Kizaru plates (gold, from the approved summit kit)
PLATE_D = (172, 132, 48)
SHAFT = (96, 66, 44)

BG = (34, 26, 30)
PANEL = (52, 36, 40)
TEXT = (238, 228, 214)
TEXT_D = (176, 160, 150)


def head(f):
    """No hat: swept-back grey hair with a high forehead, and the curled moustache."""
    for y in range(1, 6):                        # the hair, darker at the back of the head
        for x in range(5, 11):
            if (x, y) in ((5, 1), (10, 1)):
                continue
            if y >= 4 and x > 6:
                continue
            f.pt(x, y, GREY_D if x <= 6 else GREY)
    f.line(7, 1, 9, 1, GREY_L)                   # swept back from the brow
    f.line(8, 2, 10, 2, GREY_L)
    f.line(7, 4, 10, 4, SKIN)                    # the high forehead
    f.line(7, 5, 10, 5, SKIN)
    f.pt(10, 3, GREY)
    f.line(6, 8, 9, 8, GREY)
    f.pt(5, 7, GREY)
    f.pt(10, 7, GREY)


def halberd(f, x=14):
    """Upright at his right hand: a wooden shaft with a steel axe blade and spike."""
    f.line(x, -6, x, 22, SHAFT)
    f.pt(x, -7, STEEL)
    f.pt(x, -8, STEEL)
    f.box(x + 1, -5, x + 3, -1, STEEL, OUTLINE)
    f.line(x + 3, -4, x + 3, -2, admins.STEEL_L)
    f.pt(x - 1, -3, STEEL_D)
    f.pt(x - 2, -3, STEEL_D)
    f.pt(12, 12, SKIN)            # the hand on the shaft
    f.pt(13, 12, SKIN)


def current():
    f = Fig(admins.gregorio(), 4, 12)
    halberd(f)
    return f.img


def sash():
    f = body(skin=SKIN, hair=GREY, shirt=OXBLOOD, trousers=BLACK)
    for y in range(9, 16):                       # fitted oxblood sleeves
        for x in (3, 4, 11, 12):
            f.pt(x, y, OXBLOOD)
    f.line(3, 15, 4, 15, IVORY_D)                # cuffs
    f.line(11, 15, 12, 15, IVORY_D)
    for y in range(10, 16):                      # buttons down the front, light seam
        f.pt(10, y, OXBLOOD_L)
    for y in range(16, 20):                      # two short tails behind the legs
        f.pt(3, y, OXBLOOD)
        f.pt(12, y, OXBLOOD)
    f.pt(3, 20, OUTLINE)
    f.pt(12, 20, OUTLINE)
    # the broad ivory sash, right shoulder (x 11) to left hip (x 4), two pixels wide
    for i in range(7):
        x, y = 11 - i, 9 + i
        f.pt(x, y, IVORY)
        f.pt(x - 1, y, IVORY)
        f.pt(x - 2, y, IVORY_D)
    f.pt(4, 16, RED)                             # the knot and its red fringe at the hip
    f.pt(3, 16, IVORY)
    f.pt(3, 17, RED)
    for x in (5, 7, 9):                          # Kizaru plate edges under the hem
        f.pt(x, 16, PLATE)
        f.pt(x + 1, 16, PLATE_D)
    head(f)
    boots(f, BLACK, y=18)
    f.line(4, 18, 11, 18, WHITE_D)
    halberd(f)
    return f.img


def mantle(with_halberd=True):
    f = body(skin=SKIN, hair=GREY, shirt=RED_D, trousers=BLACK)
    for y in range(9, 16):
        for x in (11, 12):
            f.pt(x, y, RED_D)                    # the fitted right sleeve
    f.line(11, 15, 12, 15, BLACK)
    # Kizaru plates on the uncovered right side: a pauldron, a vambrace and a rib plate
    f.box(11, 9, 13, 10, PLATE, OUTLINE)
    f.line(11, 13, 12, 13, PLATE)
    f.line(11, 14, 12, 14, PLATE_D)
    f.line(9, 12, 10, 12, PLATE)
    f.line(9, 13, 10, 13, PLATE_D)
    # the white half-cape over the left shoulder and arm, ending in two stepped feather points
    cells = [(x, y) for y in range(9, 17) for x in range(2, 6)]
    cells += [(2, 17), (2, 18), (4, 17)]
    cells = [c for c in cells if c not in ((5, 16),)]
    f.blob(cells, lambda x, y: WHITE_D if x == 3 and y % 3 == 0 else WHITE)
    for y in range(10, 16):                      # red lining at its inner edge
        f.pt(6, y, RED_L)
    f.line(3, 9, 7, 9, FUR)                      # fur collar
    head(f)
    boots(f, BLACK, y=18)
    f.line(8, 18, 11, 18, WHITE_D)
    if with_halberd:
        halberd(f)
    return f.img


def president():
    """The game sprite (assets/art/phoenix/gregorio.png), the design the user picked on
    2026-12-11: the phoenix mantle with bare grey hair. The halberd is left out because
    GregorioFighter draws it when he takes it out of his Bottomless Pocket; the sabre stays
    at his hip as on the old sprite."""
    f = Fig(mantle(with_halberd=False), 4, 12)
    f.line(12, 15, 14, 21, STEEL)
    f.pt(12, 14, BLACK)
    return f.img


def seal():
    f = body(skin=SKIN, hair=GREY, shirt=RED, trousers=BLACK)
    for y in range(9, 16):
        for x in (3, 4, 11, 12):
            f.pt(x, y, RED)
    f.line(3, 15, 4, 15, RED_D)
    f.line(11, 15, 12, 15, RED_D)
    # charcoal armour showing in an inverted V where the coat hangs open
    for y in range(11, 18):
        half = (y - 11) // 2
        for x in range(7 - half, 9 + half):
            f.pt(x, y, CHARCOAL_L if x in (7, 8) and y % 2 else CHARCOAL)
        f.pt(6 - half, y, RED_L)                 # the coat's lit edges
        f.pt(9 + half, y, RED_D)
    for y in range(17, 19):                      # the coat's long skirts
        f.pt(3, y, RED)
        f.pt(12, y, RED)
    # a broad ivory collar
    f.line(4, 9, 11, 9, IVORY)
    f.line(5, 10, 10, 10, IVORY_D)
    # the seal: one ivory square with a red phoenix dot, high on the chest
    f.box(7, 11, 8, 12, IVORY, None)
    f.pt(7, 11, RED)
    f.pt(6, 11, OUTLINE)
    f.pt(9, 11, OUTLINE)
    f.line(7, 13, 8, 13, OUTLINE)
    # Kizaru plate edges below the waist
    for x in (5, 7, 9):
        f.pt(x, 17, PLATE)
        f.pt(x + 1, 17, PLATE_D)
    head(f)
    boots(f, BLACK, y=18)
    f.line(4, 18, 11, 18, WHITE_D)
    halberd(f)
    return f.img


DESIGNS = [
    ("Now", "Hussar dolman, white braid", ["Reads as one of his soldiers:", "the braid is a uniform."], current),
    ("1  Inaugural sash", "Recommended", ["Oxblood coat with short tails,", "one ivory sash shoulder to hip.",
                                          "Kizaru plate edges at the hem."], sash),
    ("2  Phoenix mantle", "", ["White half-cape on the left shoulder,", "two feather points, red lining.",
                               "Kizaru plates on the right side."], mantle),
    ("3  Seal of office", "", ["Red coat open over charcoal armour,", "ivory collar, one seal on the chest.",
                               "Plate edges below the waist."], seal),
]


def font(size):
    for name in ("DejaVuSans-Bold.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    big = 9
    col = 24 * big + 110
    width = col * len(DESIGNS) + 20
    height = 36 * big + 280
    sheet = Image.new("RGBA", (width, height), BG + (255,))
    d = ImageDraw.Draw(sheet)
    title, small, tiny = font(26), font(17), font(15)
    d.text((20, 14), "Gregorio as President: three coats", font=title, fill=TEXT)
    for i, (name, tag, lines, make) in enumerate(DESIGNS):
        x0 = 10 + i * col
        d.rectangle((x0, 56, x0 + col - 12, height - 12), fill=PANEL)
        img = make()
        sheet.alpha_composite(img.resize((24 * big, 36 * big), Image.NEAREST), (x0 + 18, 70))
        y = 70 + 36 * big + 10
        sheet.alpha_composite(img, (x0 + 24, y + 10))
        sheet.alpha_composite(img.resize((48, 72), Image.NEAREST), (x0 + 64, y))
        d.text((x0 + 22, y + 46), "1x", font=tiny, fill=TEXT_D)
        d.text((x0 + 126, y + 30), "2x", font=tiny, fill=TEXT_D)
        y += 84
        d.text((x0 + 18, y), name, font=small, fill=TEXT)
        if tag:
            d.text((x0 + 18, y + 22), tag, font=tiny, fill=(240, 190, 110))
        for k, line in enumerate(lines):
            d.text((x0 + 18, y + 46 + k * 19), line, font=tiny, fill=TEXT_D)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(OUT.relative_to(ROOT), sheet.size)


if __name__ == "__main__":
    main()
