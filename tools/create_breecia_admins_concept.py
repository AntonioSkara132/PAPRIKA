#!/usr/bin/python3
"""Concept sheet: President Gregorio of Breecia and candidates for his four Admins.

The Admins are nationalists, so each wears a mix of a folk costume and a military uniform in
Breecia's colours: red and white, with black for boots, belts and fur. Every figure takes its
costume from a different real tradition so no two look alike. Gold is left out on purpose,
because it is the Republic's colour (navy and gold).

Figures, left to right:
- Gregorio: a hussar's dolman with white braid across the chest, a fur-trimmed pelisse over
  one shoulder, a fur kalpak with a white plume, a sabre (Hungarian / Polish hussars);
- a Cossack: shaved head with a long forelock, drooping moustache, embroidered white shirt,
  wide red trousers and a sash (Ukraine);
- a Lika man: the flat red cap with a black fringe, an embroidered red vest, a wide sash and
  white trousers (Croatia);
- a woman in a kokoshnik and a red sarafan, with white sleeves and white epaulettes (Russia);
- a man in a red chokha with white cartridge rows on the chest, a white papakha and a dagger
  (Georgia);
- a Highlander: a red-and-white tartan kilt, a plaid over the shoulder, a white sporran and a
  feathered bonnet (Scotland);
- a man in a long white sukmana coat with red cords and a square red rogatywka cap with
  feathers (Poland, Kraków).

The user approved all six as base costumes (2026-11-21); the second row adds half-medieval
armour to each. Writes art/concepts/breecia_admins_concept.png.
Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_skamp_cast_concept import body, boots, Fig, OUTLINE

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/breecia_admins_concept.png"

RED = (184, 38, 42)
RED_D = (128, 24, 32)
RED_L = (222, 84, 76)
WHITE = (242, 238, 228)
WHITE_D = (196, 190, 180)
BLACK = (36, 30, 36)
FUR = (52, 42, 40)
FUR_L = (84, 70, 64)
STEEL = (196, 204, 214)
STEEL_D = (118, 126, 140)
STEEL_L = (236, 240, 246)
SKIN = (226, 170, 128)
SKIN_TAN = (198, 142, 102)
GREY = (150, 146, 142)

SCALE = 5
COL = 150
BG = (34, 26, 30)
STONE = (92, 40, 38)
STONE_D = (64, 28, 30)


def sleeves(f, colour, rows=range(10, 15)):
    for y in rows:
        for x in (3, 4, 11, 12):
            f.pt(x, y, colour)


def gregorio():
    f = body(skin=SKIN, hair=GREY, shirt=RED, trousers=RED_D)
    sleeves(f, RED)
    for y in (11, 13, 15):                       # white braid across the dolman
        f.line(6, y, 9, y, WHITE)
        f.pt(5, y, WHITE_D)
        f.pt(10, y, WHITE_D)
    for y in range(10, 17):                      # pelisse over the left shoulder
        for x in (2, 3, 4, 5):
            if not (x == 2 and y > 14):
                f.pt(x, y, WHITE)
        f.pt(2, y, FUR) if y <= 14 else None
    f.line(3, 10, 6, 10, FUR)                    # fur collar
    f.line(3, 16, 5, 16, FUR)
    f.box(5, -2, 10, 2, FUR)                     # kalpak
    for x in (6, 8, 10):
        f.pt(x, -1, FUR_L)
    f.box(10, -1, 11, 1, RED)                    # the hanging red bag of the kalpak
    for y in range(-6, -1):                      # white plume
        f.pt(9, y, WHITE)
    f.pt(8, -5, WHITE_D)
    f.line(6, 8, 9, 8, GREY)                     # moustache, curled
    f.pt(5, 7, GREY)
    f.pt(10, 7, GREY)
    boots(f, BLACK, y=18)
    f.line(4, 18, 11, 18, WHITE_D)               # boot tops
    f.line(12, 15, 14, 21, STEEL)                # sabre
    f.pt(12, 14, BLACK)
    return f.img


def cossack():
    f = body(skin=SKIN_TAN, hair=SKIN_TAN, shirt=WHITE, trousers=RED)
    for y in range(2, 5):                        # shaved head, outline back
        f.pt(5, y, SKIN_TAN)
        f.pt(10, y, SKIN_TAN)
    f.line(5, 1, 10, 1, OUTLINE)
    for x, y in ((7, 1), (7, 0), (8, 0), (9, 1), (10, 2), (11, 3), (11, 4), (11, 5)):
        f.pt(x, y, BLACK)                        # the long forelock
    f.line(6, 8, 9, 8, BLACK)                    # drooping moustache
    f.pt(5, 9, BLACK)
    f.pt(10, 9, BLACK)
    for y in range(10, 13):                      # embroidered shirt front
        f.pt(7, y, RED if y % 2 else RED_D)
        f.pt(8, y, RED_D if y % 2 else RED)
    sleeves(f, WHITE)
    for x in (3, 4, 11, 12):                     # embroidered cuffs
        f.pt(x, 14, RED)
    f.box(4, 15, 11, 16, RED_D)                  # sash
    f.pt(11, 17, RED_D)
    f.pt(11, 18, RED_D)
    for y in range(17, 21):                      # wide sharovary
        f.pt(4, y, RED)
        f.pt(12, y, RED)
        f.pt(8, y, RED_D)
    boots(f, BLACK, y=20)
    return f.img


def lika():
    f = body(skin=SKIN, hair=(70, 48, 36), shirt=WHITE, trousers=WHITE_D)
    f.box(5, 1, 10, 2, RED)                      # flat red cap
    f.line(5, 1, 10, 1, RED_D)
    for y in range(2, 6):                        # black fringe down the back
        f.pt(11, y, BLACK)
    f.pt(10, 3, BLACK)
    f.line(6, 8, 9, 8, (70, 48, 36))
    for y in range(10, 16):                      # red vest with black embroidery
        for x in (5, 6, 9, 10):
            f.pt(x, y, RED)
        f.pt(6 if y % 2 else 9, y, BLACK)
    sleeves(f, WHITE)
    f.box(5, 15, 10, 16, BLACK)                  # sash, striped
    f.line(5, 15, 10, 15, RED_L)
    f.box(4, 21, 7, 23, BLACK)                   # opanci
    f.box(8, 21, 11, 23, BLACK)
    f.pt(6, 21, RED)
    f.pt(10, 21, RED)
    return f.img


def kokoshnik():
    f = body(skin=SKIN, hair=(212, 176, 104), shirt=RED, trousers=RED)
    for x in range(4, 12):                       # the tall rounded headdress
        top = -3 if 6 <= x <= 9 else (-2 if x in (5, 10) else 0)
        for y in range(top, 3):
            f.pt(x, y, RED)
        f.pt(x, top, WHITE)
    for x, y in ((5, 0), (7, -1), (9, 0), (6, 1), (8, 1), (10, 1)):
        f.pt(x, y, WHITE)                        # pearls
    for y in range(6, 16):                       # long braid down the back
        f.pt(11, y, (212, 176, 104) if y % 2 else (176, 140, 76))
    sleeves(f, WHITE)
    f.pt(3, 10, WHITE_D)                         # epaulettes with fringe
    f.pt(4, 10, WHITE)
    f.pt(11, 10, WHITE)
    f.pt(12, 10, WHITE_D)
    f.pt(3, 11, WHITE_D)
    f.pt(12, 11, WHITE_D)
    for y in range(10, 16):                      # sarafan front band
        f.pt(7, y, WHITE if y % 2 else RED_D)
        f.pt(8, y, RED_D if y % 2 else WHITE)
    for y in range(16, 22):                      # dress down to the ankles
        w = 1 if y < 19 else 2
        for x in range(5 - w, 11 + w):
            f.pt(x, y, RED)
        f.pt(5 - w - 1, y, OUTLINE)
        f.pt(11 + w, y, OUTLINE)
    f.line(3, 20, 12, 20, WHITE)                 # white hem
    f.line(5, 22, 10, 22, BLACK)
    return f.img


def chokha():
    f = body(skin=SKIN, hair=BLACK, shirt=RED, trousers=BLACK)
    for y in range(-2, 3):                       # white papakha
        for x in range(4, 12):
            f.pt(x, y, WHITE if (x + y) % 3 else WHITE_D)
    f.line(6, 8, 9, 8, BLACK)                    # short beard
    f.pt(5, 8, BLACK)
    f.pt(10, 8, BLACK)
    f.pt(7, 10, WHITE)                           # white undershirt in the V
    f.pt(8, 10, WHITE)
    f.pt(7, 11, WHITE)
    f.pt(8, 11, WHITE)
    for y in range(11, 15):                      # cartridge rows on the chest
        for x in (5, 10):
            f.pt(x, y, WHITE if y % 2 else WHITE_D)
    sleeves(f, RED)
    f.line(4, 15, 11, 15, BLACK)                 # belt
    for y in range(15, 19):                      # dagger
        f.pt(8, y, STEEL)
    f.pt(8, 15, BLACK)
    for y in range(16, 20):                      # long coat skirt
        for x in range(4, 12):
            if not (y >= 18 and x in (7, 8)):
                f.pt(x, y, RED)
        f.pt(3, y, OUTLINE)
        f.pt(12, y, OUTLINE)
    boots(f, BLACK, y=20)
    return f.img


def highlander():
    hair = (176, 84, 40)
    f = body(skin=SKIN, hair=hair, shirt=WHITE, trousers=SKIN)
    f.box(4, 0, 11, 2, BLACK)                    # bonnet with a red-and-white band
    for x in range(4, 12):
        f.pt(x, 2, RED if x % 2 else WHITE)
    for y in range(-5, 1):                       # feather
        f.pt(11, y, WHITE)
    f.pt(12, -4, WHITE_D)
    f.line(5, 8, 10, 8, hair)                    # red beard
    f.line(6, 9, 9, 9, hair)
    sleeves(f, WHITE)
    for i in range(7):                           # plaid over the shoulder
        f.pt(4 + i, 10 + i, RED)
        f.pt(5 + i, 10 + i, RED_D if i % 2 else RED)
    f.line(5, 16, 10, 16, BLACK)                 # belt
    for y in range(17, 20):                      # tartan kilt
        for x in range(4, 12):
            f.pt(x, y, RED if (x + y) % 2 else (RED_D if x % 3 else WHITE))
    f.box(7, 17, 8, 18, WHITE)                   # sporran
    f.box(5, 20, 7, 21, WHITE)                   # knee socks
    f.box(9, 20, 11, 21, WHITE)
    f.line(4, 22, 7, 22, BLACK)
    f.line(8, 22, 11, 22, BLACK)
    return f.img


def sukmana():
    f = body(skin=SKIN, hair=(120, 86, 52), shirt=WHITE, trousers=RED)
    f.box(4, 0, 11, 2, RED)                      # square rogatywka
    f.line(4, 2, 11, 2, BLACK)                   # fur band
    f.pt(4, -1, RED)
    f.pt(11, -1, RED)
    for y in range(-5, 0):                       # peacock and white feathers
        f.pt(6, y, WHITE)
    f.pt(5, -5, (60, 120, 110))
    f.pt(7, -4, WHITE_D)
    f.line(6, 8, 9, 8, (120, 86, 52))
    sleeves(f, WHITE)
    for x in (3, 4, 11, 12):
        f.pt(x, 14, RED)                         # red cuffs
    for y in range(10, 20):                      # red cords and tassels down the front
        f.pt(6, y, RED if y % 3 else RED_D)
        f.pt(9, y, RED if y % 3 else RED_D)
    for y in range(17, 20):                      # long coat skirt
        for x in range(4, 12):
            if (x, y) not in ((6, y), (9, y)):
                f.pt(x, y, WHITE)
        f.pt(3, y, OUTLINE)
        f.pt(12, y, OUTLINE)
    f.pt(6, 20, RED_L)
    f.pt(9, 20, RED_L)
    boots(f, BLACK, y=21)
    return f.img



# ---------- armour, drawn over each base costume ----------

def mail(f, cells):
    for x, y in cells:
        f.pt(x, y, STEEL if (x + y) % 2 else STEEL_D)


def plate(f, x0, y0, x1, y1, ridge=True):
    f.box(x0, y0, x1, y1, STEEL)
    f.line(x0, y1, x1, y1, STEEL_D)
    if ridge:
        mid = (x0 + x1) // 2
        f.line(mid, y0, mid, y1 - 1, STEEL_L)


def pauldron(f, side, colour=STEEL):
    xs = (2, 3, 4) if side == "l" else (11, 12, 13)
    for x in xs:
        f.pt(x, 10, colour)
        f.pt(x, 11, STEEL_D)


def armoured(build, extra):
    def draw():
        f = Fig(build(), 4, 12)
        extra(f)
        return f.img
    return draw


def a_gregorio(f):
    """Winged hussar: feathered wings rising from the back, a steel gorget, a cuirass
    over the dolman with the white braid still showing, one pauldron."""
    for y in range(-8, 11):                      # the wings behind him
        for x in (13, 14):
            if y > -8 + (14 - x) * 2:
                f.pt(x, y, WHITE if y % 2 else WHITE_D)
        f.pt(12, y, STEEL_D) if y > 4 else None
    f.line(5, 9, 10, 9, STEEL)                   # gorget
    plate(f, 6, 10, 9, 14, ridge=False)
    for y in (11, 13):
        f.line(6, y, 9, y, WHITE)
    pauldron(f, "r")


def a_cossack(f):
    """A mail vest over the embroidered shirt (the red front stays), steel bracers and a
    steel cap with a mail curtain, the forelock pulled out through the top."""
    mail(f, [(x, y) for y in range(10, 15) for x in (5, 6, 9, 10)])
    for x in (3, 4, 11, 12):
        f.pt(x, 13, STEEL)
        f.pt(x, 14, STEEL_D)
    f.box(5, 1, 10, 2, STEEL)
    f.line(5, 1, 10, 1, STEEL_L)
    mail(f, [(x, 3) for x in (5, 10)] + [(x, 4) for x in (5, 10)])
    for x, y in ((7, 0), (8, 0), (9, 0), (10, 1), (11, 2), (11, 3), (11, 4)):
        f.pt(x, y, BLACK)


def a_lika(f):
    """Pauldrons on both shoulders, a mail skirt under the sash and steel greaves over the
    white trousers; the red cap and its fringe stay."""
    pauldron(f, "l")
    pauldron(f, "r")
    mail(f, [(x, 17) for x in range(5, 11)])
    for y in (18, 19, 20):
        f.pt(5, y, STEEL)
        f.pt(6, y, STEEL_D)
        f.pt(9, y, STEEL)
        f.pt(10, y, STEEL_D)


def a_kokoshnik(f):
    """A shaped breastplate with the red-and-white sarafan band painted down its middle,
    a steel band across the kokoshnik and steel bracers."""
    for y in range(10, 14):
        for x in (5, 6, 9, 10):
            f.pt(x, y, STEEL if x in (5, 9) else STEEL_L)
    f.line(5, 14, 10, 14, STEEL_D)
    f.line(4, 2, 11, 2, STEEL)
    for x in (3, 4, 11, 12):
        f.pt(x, 13, STEEL)
        f.pt(x, 14, STEEL_D)


def a_chokha(f):
    """A mail hood under the papakha that frames the face, steel bracers and knee plates;
    the cartridge rows stay on the coat."""
    mail(f, [(x, y) for y in range(3, 10) for x in (4, 11)] + [(x, 9) for x in range(5, 11)])
    for x in (3, 4, 11, 12):
        f.pt(x, 12, STEEL)
        f.pt(x, 13, STEEL)
        f.pt(x, 14, STEEL_D)
    for x in (5, 6, 9, 10):
        f.pt(x, 20, STEEL_L)
        f.pt(x, 21, STEEL)


def a_highlander(f):
    """A round targe on the left arm, red and white quarters around a steel boss, a steel
    gorget and a basket-hilted broadsword on the right."""
    cx, cy = 2, 14
    for y in range(cy - 3, cy + 4):
        for x in range(cx - 3, cx + 4):
            if (x - cx) ** 2 + (y - cy) ** 2 <= 10:
                f.pt(x, y, RED if (x < cx) == (y < cy) else WHITE)
    for x, y in ((cx - 3, cy), (cx + 3, cy), (cx, cy - 3), (cx, cy + 3)):
        f.pt(x, y, BLACK)
    f.pt(cx, cy, STEEL_L)
    f.line(5, 9, 10, 9, STEEL)
    f.box(12, 14, 13, 15, STEEL)                 # basket hilt
    f.line(13, 16, 13, 22, STEEL_L)


def a_sukmana(f):
    """Karacena scale armour over the chest between the red cords, scaled pauldrons, and
    a lance with a red-and-white pennon."""
    for y in range(10, 15):
        for x in (7, 8):
            f.pt(x, y, STEEL_L if (x + y) % 2 else STEEL_D)
    for x in (5, 10):
        for y in range(10, 15):
            f.pt(x, y, STEEL if y % 2 else STEEL_D)
    pauldron(f, "l")
    pauldron(f, "r")
    for y in range(-8, 23):                      # lance
        f.pt(14, y, (120, 84, 52))
    f.pt(14, -9, STEEL_L)
    f.pt(14, -10, STEEL_L)
    for x, y in ((15, -7), (16, -7), (17, -7), (15, -6), (16, -6)):
        f.pt(x, y, RED if y == -7 else WHITE)


FIGURES = (
    (gregorio, "GREGORIO", "President", "hussar"),
    (cossack, "1", "Cossack", "Ukraine"),
    (lika, "2", "Lika man", "Croatia"),
    (kokoshnik, "3", "Kokoshnik", "Russia"),
    (chokha, "4", "Chokha", "Georgia"),
    (highlander, "5", "Highlander", "Scotland"),
    (sukmana, "6", "Sukmana", "Poland"),
)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


ARMOUR = (a_gregorio, a_cossack, a_lika, a_kokoshnik, a_chokha, a_highlander, a_sukmana)


def main():
    w = 40 + COL * len(FIGURES)
    h = 560
    img = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "BREECIA: GREGORIO AND THE ADMINS - base costume, then armoured", fill=WHITE, font=font(18))
    d.text((20, 38), "red + white, black for boots, belts and fur; no gold (the Republic's colour)",
           fill=WHITE_D, font=font(13))
    for floor in (250, 470):                            # strips of red stone floor
        d.rectangle((0, floor, w, floor + 12), fill=STONE)
        for x in range(0, w, 30):
            d.line((x, floor, x, floor + 12), fill=STONE_D)
    for i, (build, top, name, where) in enumerate(FIGURES):
        x = 20 + i * COL + (COL - 24 * SCALE) // 2
        for row, drawer in ((256, build), (476, armoured(build, ARMOUR[i]))):
            spr = drawer().resize((24 * SCALE, 36 * SCALE), Image.NEAREST)
            img.paste(spr, (x, row - spr.height), spr)
        cx = 20 + i * COL + COL // 2
        for j, (txt, col, size) in enumerate(((top, RED_L, 15), (name, WHITE, 14), (where, WHITE_D, 13))):
            fnt = font(size)
            tw = d.textlength(txt, font=fnt)
            d.text((cx - tw / 2, 490 + j * 20), txt, fill=col, font=fnt)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
