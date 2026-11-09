"""Game sprites for Hacker Lord Julius, variant B from art/concepts/julius_concept.png: a cream
double-breasted suit, bottle-green shirt, wine tie with one cream dot, magenta pocket square, a
wide-brimmed cream hat with a green band, oxblood shoes and a leather coin purse in his left hand.

Writes:
  assets/art/julius/julius.png           16x24, the standing front sprite (same body scale and
                                         canvas as assets/art/skamp/opto.png).
  assets/art/julius/julius_teleport.png  96x24, four 24x24 frames of his teleport. The body sits
                                         at x 4..19 in each frame, so frame x 4 lines up with x 0 of
                                         julius.png and the feet are on the same row.
                                         Frame 0: cut into bands, shifted a little, glitch lines.
                                         Frame 1: bands shifted further, half faded.
                                         Frame 2: no body, only stacked cyan and magenta bands.
                                         Frame 3: a few glitch dots at his feet.
                                         Vanish: play 0, 1, 2, 3, then hide him.
                                         Arrive: play 3, 2, 1, 0, then show julius.png.

Deterministic (seeded random only). Run with /usr/bin/python3.
"""

from pathlib import Path
import random

from PIL import Image, ImageDraw

from create_skamp_cast_concept import body, OUTLINE
from create_otpornik_ship_art import INK

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets/art/julius"

SKIN = (206, 152, 112)
SKIN_SHADE = (172, 118, 82)
HAIR = (46, 34, 30)
SUIT = (232, 224, 200)
SUIT_DARK = (190, 180, 152)
BOTTLE = (36, 104, 66)
WINE = (128, 26, 52)
OXBLOOD = (88, 16, 36)
DOT = (238, 232, 218)
MAGENTA = (255, 76, 230)
PINK = (255, 200, 245)
SILVER = (206, 212, 220)
SILVER_DARK = (132, 140, 152)
LEATHER = (120, 76, 44)
LEATHER_DARK = (82, 50, 28)
CYAN = (90, 255, 255)

FRAME = 24
FRAMES = 4


def julius():
    """The standing sprite, 16x24."""
    f = body(skin=SKIN, hair=HAIR, shirt=SUIT, trousers=SUIT)
    # hat: crown rows 0-2 with a green band, brim on row 3 wider than the head
    f.line(5, 0, 10, 0, OUTLINE)
    f.line(5, 1, 10, 1, SUIT)
    f.line(5, 2, 10, 2, BOTTLE)
    for y in (1, 2):
        f.pt(4, y, OUTLINE)
        f.pt(11, y, OUTLINE)
    f.line(3, 3, 12, 3, SUIT)
    f.pt(2, 3, OUTLINE)
    f.pt(13, 3, OUTLINE)
    f.pt(9, 1, DOT)  # light catching the crown
    # face: brim shadow on the forehead, an eye, moustache, a smirk
    f.pt(5, 4, HAIR)
    f.pt(10, 4, HAIR)
    f.line(6, 4, 9, 4, SKIN_SHADE)
    f.line(6, 5, 9, 5, SKIN)
    f.line(6, 6, 9, 6, SKIN)
    f.pt(8, 6, INK)  # one eye, as on opto.png
    f.line(6, 7, 9, 7, SKIN)
    f.pt(6, 7, HAIR)  # moustache, kept off the eye so the two do not merge
    f.pt(7, 7, HAIR)
    f.line(6, 8, 9, 8, SKIN)
    f.pt(9, 8, (150, 80, 70))
    # suit
    for y in range(10, 17):
        f.pt(9, y, SUIT_DARK)  # front edge of the double-breasted jacket
    f.line(6, 9, 9, 9, BOTTLE)  # shirt collar
    f.pt(7, 10, BOTTLE)
    f.pt(8, 10, WINE)  # tie with one cream dot
    f.pt(8, 11, WINE)
    f.pt(8, 12, DOT)
    f.pt(8, 13, WINE)
    f.pt(6, 10, SUIT_DARK)  # lapels
    f.pt(6, 11, SUIT_DARK)
    f.pt(9, 10, SUIT_DARK)
    for y in (13, 15):  # two rows of buttons
        f.pt(6, y, SILVER_DARK)
        f.pt(9, y, SILVER_DARK)
    f.pt(5, 10, PINK)  # pocket square
    f.pt(5, 11, MAGENTA)
    for y in range(10, 16):  # sleeves
        f.pt(3, y, SUIT_DARK)
        f.pt(4, y, SUIT)
        f.pt(11, y, SUIT)
        f.pt(12, y, SUIT_DARK)
    f.pt(3, 16, SKIN)
    f.pt(12, 16, SKIN)
    f.line(8, 17, 8, 20, SUIT_DARK)  # crease between the legs
    f.box(4, 21, 7, 23, OXBLOOD, OUTLINE)
    f.box(8, 21, 11, 23, OXBLOOD, OUTLINE)
    # coin purse hanging from his left hand
    f.pt(13, 17, LEATHER_DARK)
    f.pt(13, 18, LEATHER_DARK)
    f.box(12, 19, 15, 22, LEATHER, OUTLINE)
    f.pt(13, 20, SILVER)
    f.pt(14, 20, LEATHER_DARK)
    return f.img.crop((4, 12, 20, 36))


def bands(spr, offsets, alpha=1.0):
    """Cut the sprite into horizontal bands and shift each band sideways, on a 24x24 frame."""
    out = Image.new("RGBA", (FRAME, FRAME))
    band = spr.height // len(offsets)
    for i, dx in enumerate(offsets):
        piece = spr.crop((0, i * band, spr.width, (i + 1) * band))
        if alpha < 1:
            piece.putalpha(piece.getchannel("A").point(lambda v: round(v * alpha)))
        out.alpha_composite(piece, (4 + dx, i * band))
    return out


def glitch_lines(fr, rows, x0, x1, a):
    lay = Image.new("RGBA", fr.size)
    d = ImageDraw.Draw(lay)
    for i, y in enumerate(rows):
        d.line((x0, y, x1, y), fill=(CYAN if i % 2 else MAGENTA) + (a,))
    fr.alpha_composite(lay)


def teleport(spr):
    rng = random.Random(9)
    f0 = bands(spr, [0, 1, -1, 2, -1, 1])
    glitch_lines(f0, (5, 11, 17), 3, 20, 170)

    f1 = bands(spr, [0, 3, -3, 4, -2, 3], alpha=0.55)
    glitch_lines(f1, (2, 6, 10, 14, 18), 1, 22, 200)

    f2 = Image.new("RGBA", (FRAME, FRAME))
    glitch_lines(f2, range(1, 23, 3), 5, 18, 220)
    ImageDraw.Draw(f2).line((7, 23, 16, 23), fill=(255, 255, 255, 140))

    f3 = Image.new("RGBA", (FRAME, FRAME))
    d = ImageDraw.Draw(f3)
    for _ in range(7):
        x, y = rng.randint(4, 19), rng.randint(17, 23)
        d.point((x, y), fill=rng.choice([CYAN, MAGENTA]) + (230,))

    strip = Image.new("RGBA", (FRAME * FRAMES, FRAME))
    for i, fr in enumerate((f0, f1, f2, f3)):
        strip.alpha_composite(fr, (i * FRAME, 0))
    return strip


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    spr = julius()
    spr.save(OUT_DIR / "julius.png")
    teleport(spr).save(OUT_DIR / "julius_teleport.png")
    for name in ("julius.png", "julius_teleport.png"):
        print((OUT_DIR / name).relative_to(ROOT))


if __name__ == "__main__":
    main()
