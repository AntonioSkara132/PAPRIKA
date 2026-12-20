#!/usr/bin/python3
"""Concept sheet: Gregorio wearing the Kizaru armour prototype, four options for the user to
pick from before a game sprite is made. Nothing here is built into the game.

Every option keeps his face, his grey moustache and his bare, swept-back grey hair (head() from
create_gregorio_leader_concept), so he reads as Gregorio. Options A to C use the gold plates of
the approved summit kit (PLATE, the same colour as on the current sprite) over Breecian red and
black; option D is the same full plate as A in the council sheet's obsidian with red seams, so the
two colours can be compared. No navy goes on him: navy and gold together are the Republic's.

A  Full plate with the half visor down: the visor covers the eyes, the moustache shows under
   it, a red and white crest on top, grey hair at the nape below the helmet.
B  Cuirass and pauldrons over his red coat, helmet off and carried at his hip, sabre.
C  The approved phoenix mantle worn over full plate.
D  Obsidian alternative: the cut of A in obsidian with red seams, steel visor raised.
E  C in obsidian: the approved mantle over full obsidian plate with red seams (the user's
   pick to look at, 2026-12-13).

Each option is shown front and back, at game size (24x36, 1x) and at 5x, with a one-line
caption and its colour swatches. The current sprite is shown for reference.
Writes art/concepts/gregorio_armour_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_skamp_cast_concept import body, boots, OUTLINE
import create_gregorio_leader_concept as leader

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/gregorio_armour_concept.png"
CURRENT = ROOT / "assets/art/phoenix/gregorio.png"

RED = leader.RED
RED_D = leader.RED_D
RED_L = leader.RED_L
WHITE = leader.WHITE
WHITE_D = leader.WHITE_D
BLACK = leader.BLACK
FUR = leader.FUR
GREY = leader.GREY
GREY_L = leader.GREY_L
GREY_D = leader.GREY_D
SKIN = leader.SKIN
STEEL = leader.STEEL
STEEL_D = leader.STEEL_D
PLATE = leader.PLATE            # gold plates from the approved summit kit
PLATE_D = leader.PLATE_D
PLATE_L = (252, 228, 150)
OBSIDIAN = (34, 28, 40)         # the council sheet's armour (create_phoenix_concept)
OBS_MID = (54, 46, 64)
OBS_SHEEN = (96, 86, 132)
SEAM = (196, 40, 44)

BG = (34, 26, 30)
PANEL = (52, 36, 40)
TEXT = (238, 228, 214)
TEXT_D = (176, 160, 150)
TITLE = (255, 214, 120)

BIG = 5


class Side:
    """Draws in body coordinates; for the back view every x is mirrored, so whatever sits on
    his right in the front view sits on the viewer's right... of his back, as it should."""

    def __init__(self, f, back):
        self.f, self.back = f, back
        self.img = f.img

    def X(self, x):
        return 15 - x if self.back else x

    def pt(self, x, y, c):
        self.f.pt(self.X(x), y, c)

    def line(self, x0, y0, x1, y1, c):
        self.f.line(self.X(x0), y0, self.X(x1), y1, c)

    def box(self, x0, y0, x1, y1, fill, outline=None):
        a, b = sorted((self.X(x0), self.X(x1)))
        self.f.box(a, y0, b, y1, fill, outline)

    def blob(self, cells, fill, outline=OUTLINE):
        cells = [(self.X(x), y) for x, y in cells]
        if callable(fill):
            g = fill
            fill = lambda x, y: g(self.X(x), y)
        self.f.blob(cells, fill, outline)


def back_head(s):
    """The back of his head: the swept-back grey hair down to the nape."""
    for y in range(1, 8):
        for x in range(5, 11):
            if (x, y) in ((5, 1), (10, 1)):
                continue
            s.pt(x, y, GREY_L if y <= 2 else GREY_D if y >= 6 else GREY)
    s.line(6, 8, 9, 8, SKIN)


def head(s):
    if s.back:
        back_head(s)
    else:
        leader.head(s)


# ---------------------------------------------------------------- plate pieces

def pauldrons(s, p, pd):
    for x0 in (2, 10):
        cells = [(x, y) for y in range(9, 12) for x in range(x0, x0 + 4)]
        s.blob(cells, lambda x, y: pd if y == 11 else p)


def cuirass(s, p, pd, pl, seam):
    s.box(5, 10, 10, 15, p)
    if s.back:
        s.line(7, 10, 7, 14, pd)                 # the backplate's spine
        s.line(8, 10, 8, 14, pd)
    else:
        s.line(7, 11, 7, 14, pl)                 # the lit ridge down the chest
        s.line(8, 11, 8, 14, pd)
        s.line(5, 10, 10, 10, pd)                # the gorget's edge
    s.line(5, 15, 10, 15, seam)                  # the belt seam


def faulds(s, p, pd, seam):
    for x in range(4, 12):
        s.pt(x, 16, p if x % 2 else pd)
    s.line(5, 17, 10, 17, pd)
    s.pt(4, 17, OUTLINE)
    s.pt(11, 17, OUTLINE)
    s.pt(7, 17, seam)
    s.pt(8, 17, seam)


def arms(s, p, pd):
    for x in (3, 4, 11, 12):
        s.line(x, 12, x, 14, p)
        s.pt(x, 15, pd)                          # gauntlets
    s.pt(3, 13, pd)
    s.pt(12, 13, pd)


def legs(s, p, pd, pl):
    for x0 in (5, 9):
        s.line(x0, 18, x0 + 2, 18, pl)           # knee cops
        for y in (19, 20):
            s.line(x0, y, x0 + 2, y, p)
    boots(s.f, pd, y=21)


def helmet(s, p, pd, visor_down):
    """A round helmet over the hair. Visor down: a steel band over the eyes, the moustache
    shows under it. Visor up: the steel band sits on the brow and the whole face shows."""
    dome = [(x, y) for y in range(1, 5) for x in range(5, 11) if (x, y) not in ((5, 1), (10, 1))]
    s.blob(dome, lambda x, y: pd if y == 4 else p)
    if s.back:
        for y in (5, 6, 7):                      # grey hair at the nape below the rim
            s.line(6, y, 9, y, GREY if y < 7 else GREY_D)
        return
    if visor_down:
        s.box(5, 5, 10, 6, STEEL, None)
        s.line(6, 6, 9, 6, OUTLINE)              # the eye slit
        s.pt(5, 7, p)                            # cheek guards
        s.pt(10, 7, p)
    else:
        s.line(5, 3, 10, 3, STEEL)               # the visor raised onto the brow
        s.line(6, 4, 9, 4, STEEL_D)


def crest(s, a, b):
    """A short crest on top of the helmet, red with a white tip."""
    s.line(7, 0, 8, 0, a)
    s.line(7, -1, 8, -1, a)
    s.pt(8, -2, a)
    s.pt(9, -2, b)
    s.pt(9, -3, b)


def sabre(s):
    s.line(12, 15, 14, 21, STEEL)
    s.pt(12, 14, BLACK)


# ---------------------------------------------------------------- the options

def option_a(back):
    s = Side(body(skin=SKIN, hair=GREY, shirt=RED_D, trousers=BLACK), back)
    head(s)
    arms(s, PLATE, PLATE_D)
    cuirass(s, PLATE, PLATE_D, PLATE_L, RED)
    faulds(s, PLATE, PLATE_D, RED)
    legs(s, PLATE, PLATE_D, PLATE_L)
    pauldrons(s, PLATE, PLATE_D)
    helmet(s, PLATE, PLATE_D, visor_down=True)
    crest(s, RED, WHITE)
    return s.img


def option_b(back):
    s = Side(body(skin=SKIN, hair=GREY, shirt=RED_D, trousers=BLACK), back)
    head(s)
    for x in (3, 4, 11, 12):                     # red coat sleeves, black cuffs
        s.line(x, 10, x, 15, RED_D)
        s.pt(x, 15, BLACK)
    for y in (16, 17, 18):                       # the coat's skirts under the plate
        s.pt(4, y, RED_D)
        s.pt(11, y, RED_D)
    s.pt(4, 19, OUTLINE)
    s.pt(11, 19, OUTLINE)
    cuirass(s, PLATE, PLATE_D, PLATE_L, RED)
    faulds(s, PLATE, PLATE_D, RED)
    pauldrons(s, PLATE, PLATE_D)
    boots(s.f, BLACK, y=19)
    s.f.line(4, 19, 11, 19, WHITE_D)
    sabre(s)
    # the helmet carried at his other hip
    cells = [(x, y) for y in range(13, 17) for x in range(-2, 1)]
    s.blob(cells, lambda x, y: PLATE_D if y == 16 else PLATE)
    if not back:
        s.line(-2, 14, 0, 14, STEEL)
    s.pt(-1, 12, RED)
    s.pt(-1, 11, WHITE)
    return s.img


def option_c(back):
    s = Side(body(skin=SKIN, hair=GREY, shirt=RED_D, trousers=BLACK), back)
    head(s)
    arms(s, PLATE, PLATE_D)
    cuirass(s, PLATE, PLATE_D, PLATE_L, RED)
    faulds(s, PLATE, PLATE_D, RED)
    legs(s, PLATE, PLATE_D, PLATE_L)
    cells = [(x, y) for y in range(9, 12) for x in range(10, 14)]
    s.blob(cells, lambda x, y: PLATE_D if y == 11 else PLATE)   # the uncovered pauldron
    # the approved white half-cape over the other shoulder, two stepped feather points;
    # from behind it hangs lower
    low = 19 if back else 17
    cape = [(x, y) for y in range(9, low) for x in range(2, 6) if (x, y) != (5, low - 1)]
    cape += [(2, low), (2, low + 1), (4, low)]
    s.blob(cape, lambda x, y: WHITE_D if x == 3 and y % 3 == 0 else WHITE)
    if not back:
        for y in range(10, 16):                  # red lining at its inner edge
            s.pt(6, y, RED_L)
    s.line(3, 9, 7, 9, FUR)                      # fur collar
    if back:
        s.line(8, 9, 10, 9, FUR)
    sabre(s)
    return s.img


def option_d(back):
    s = Side(body(skin=SKIN, hair=GREY, shirt=BLACK, trousers=BLACK), back)
    head(s)
    arms(s, OBS_MID, OBSIDIAN)
    cuirass(s, OBSIDIAN, OBS_MID, OBS_SHEEN, SEAM)
    s.line(8, 10, 8, 14, SEAM)                   # the red seams: down the middle...
    s.line(5, 12, 10, 12, SEAM)                  # ...and across the chest
    faulds(s, OBS_MID, OBSIDIAN, SEAM)
    legs(s, OBSIDIAN, OBS_MID, OBS_SHEEN)
    for x in (6, 10):
        s.pt(x, 19, SEAM)
    pauldrons(s, OBS_MID, OBSIDIAN)
    s.pt(3, 10, SEAM)
    s.pt(12, 10, SEAM)
    helmet(s, OBSIDIAN, OBS_MID, visor_down=False)
    crest(s, SEAM, WHITE)
    return s.img


def option_e(back):
    s = Side(body(skin=SKIN, hair=GREY, shirt=BLACK, trousers=BLACK), back)
    head(s)
    arms(s, OBS_MID, OBSIDIAN)
    cuirass(s, OBSIDIAN, OBS_MID, OBS_SHEEN, SEAM)
    s.line(8, 10, 8, 14, SEAM)                   # red seams down the middle and across
    s.line(7, 12, 10, 12, SEAM)
    faulds(s, OBS_MID, OBSIDIAN, SEAM)
    legs(s, OBSIDIAN, OBS_MID, OBS_SHEEN)
    for x in (6, 10):
        s.pt(x, 19, SEAM)
    cells = [(x, y) for y in range(9, 12) for x in range(10, 14)]
    s.blob(cells, lambda x, y: OBSIDIAN if y == 11 else OBS_MID)   # the uncovered pauldron
    s.pt(12, 10, SEAM)
    low = 19 if back else 17
    cape = [(x, y) for y in range(9, low) for x in range(2, 6) if (x, y) != (5, low - 1)]
    cape += [(2, low), (2, low + 1), (4, low)]
    s.blob(cape, lambda x, y: WHITE_D if x == 3 and y % 3 == 0 else WHITE)
    if not back:
        for y in range(10, 16):
            s.pt(6, y, RED_L)
    s.line(3, 9, 7, 9, FUR)
    if back:
        s.line(8, 9, 10, 9, FUR)
    sabre(s)
    return s.img


OPTIONS = [
    ("A", "Full plate, visor down", "Gold plate head to foot, half visor down.",
     option_a, [PLATE_L, PLATE, PLATE_D, RED, WHITE, STEEL, GREY, SKIN]),
    ("B", "Cuirass, helmet off", "Gold cuirass on his red coat, helmet at hip.",
     option_b, [PLATE_L, PLATE, PLATE_D, RED_D, RED, BLACK, STEEL, GREY]),
    ("C", "Plate under the mantle", "The approved mantle over full gold plate.",
     option_c, [PLATE_L, PLATE, PLATE_D, WHITE, RED_L, FUR, GREY, SKIN]),
    ("D", "Obsidian alternative", "A's cut in obsidian, red seams, visor up.",
     option_d, [OBS_SHEEN, OBS_MID, OBSIDIAN, SEAM, WHITE, STEEL, GREY, SKIN]),
    ("E", "Mantle over obsidian", "C's mantle over obsidian plate, red seams.",
     option_e, [OBS_SHEEN, OBS_MID, OBSIDIAN, SEAM, WHITE, RED_L, FUR, GREY]),
]


def font(size, bold=False):
    names = ("DejaVuSans-Bold.ttf",) if bold else ("DejaVuSans.ttf",)
    for name in names + ("DejaVuSans.ttf",):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    fw, fh = 24 * BIG, 36 * BIG
    col = 2 * fw + 46
    ref_col = fw + 40
    width = 20 + ref_col + 12 + len(OPTIONS) * (col + 12) + 8
    height = 62 + 36 + fh + 70 + 70 + 34 + 20
    sheet = Image.new("RGBA", (width, height), BG + (255,))
    d = ImageDraw.Draw(sheet)
    f_title, f_head, f_text, f_small = font(22, True), font(16, True), font(13), font(12)
    d.text((20, 14), "Gregorio in the Kizaru armour: five options (concept, for approval)", font=f_title, fill=TITLE)
    d.text((20, 42), "Gold plates as in the approved summit kit (A-C); D and E in the council sheet's obsidian. "
           "Face, moustache and bare grey hair kept in every option. Front and back, 1x and 5x.",
           font=f_small, fill=TEXT_D)
    top = 66
    bottom = height - 12

    # the current sprite for reference
    x0 = 20
    d.rectangle((x0, top, x0 + ref_col, bottom), fill=PANEL)
    d.text((x0 + 12, top + 10), "Now", font=f_head, fill=TEXT)
    cur = Image.open(CURRENT).convert("RGBA")
    sheet.alpha_composite(cur.resize((fw, fh), Image.NEAREST), (x0 + 20, top + 36))
    sheet.alpha_composite(cur, (x0 + 20 + fw // 2 - 12, top + 36 + fh + 14))
    d.text((x0 + 12, top + 36 + fh + 56), "approved sprite,", font=f_small, fill=TEXT_D)
    d.text((x0 + 12, top + 36 + fh + 72), "front only", font=f_small, fill=TEXT_D)

    for i, (letter, name, caption, make, swatches) in enumerate(OPTIONS):
        x0 = 20 + ref_col + 12 + i * (col + 12)
        d.rectangle((x0, top, x0 + col, bottom), fill=PANEL)
        d.text((x0 + 12, top + 10), f"{letter}  {name}", font=f_head, fill=TEXT)
        y = top + 36
        for k, back in enumerate((False, True)):
            img = make(back)
            fx = x0 + 16 + k * (fw + 14)
            sheet.alpha_composite(img.resize((fw, fh), Image.NEAREST), (fx, y))
            sheet.alpha_composite(img, (fx + fw // 2 - 12, y + fh + 14))
            d.text((fx + fw // 2 + 18, y + fh + 32), "back" if back else "front", font=f_small, fill=TEXT_D)
        ty = y + fh + 60
        assert d.textlength(caption, font=f_small) <= col - 24, caption
        d.text((x0 + 12, ty), caption, font=f_small, fill=TEXT)
        sy = ty + 26
        for k, c in enumerate(swatches):
            sx = x0 + 12 + k * 30
            d.rectangle((sx, sy, sx + 24, sy + 24), fill=c, outline=(20, 16, 20))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT), sheet.size)


if __name__ == "__main__":
    main()
