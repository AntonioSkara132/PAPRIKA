#!/usr/bin/python3
"""The memorial on the Krizmani's rock (KrizmaniRockWorld): the Old Republic's monument to the
Senate's last stand at the Fall, in year 75, taken over by the New Republic.

- the stele: a tall stone tablet. The Old Republic's star is carved at the top, scraped and
  painted over with the New Republic's gold triangle; the new tablet's letters run under it;
- the Senators, in stone, on plinths: Kristof (Opto's father, drawn from Opto's own sprite: the
  same hair and face) in a Senator's robe, his round shield raised with the old star on it;
  Mira with a scroll; old Ivo with a staff and a beard;
- the Krizmani in stone that the New Republic put up over the fallen (from the Krizmani's own
  sprites, create_krizmani_concept.stone); two of them on the rock are living Krizmani.

Writes the game sprites to assets/art/krizmani_rock/monument/ and the sheet to
art/concepts/rock_monument_concept.png.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
from create_krizmani_concept import stone, STONE  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "assets/art/krizmani_rock/monument"
OUT = ROOT / "art/concepts/rock_monument_concept.png"
INK = (28, 23, 48)
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
GAIN = 1.25                  # the Senators' stone: softer than the Krizmani's, so faces keep their shade
ROBE = (150, 140, 170)       # any mid colour: stone() greys it by brightness
ROBE_DARK = (96, 88, 120)
LIGHT = (230, 226, 214)


def sprite(path):
    return Image.open(ROOT / path).convert("RGBA")


def robe(d, x0=3, x1=12, top=14, bottom=22):
    """A long Senator's robe over the legs, to the feet, with a fold down the front."""
    d.rectangle((x0, top, x1, bottom), fill=ROBE, outline=INK)
    d.line((x0 + 1, bottom, x1 - 1, bottom), fill=ROBE_DARK)
    d.line(((x0 + x1) // 2, top + 1, (x0 + x1) // 2, bottom - 1), fill=ROBE_DARK)


def kristof():
    """Senator Kristof: Opto's hair and face, a robe, a round shield with the Old Republic's star
    raised on his left arm, as if to cover someone behind him."""
    img = sprite("assets/art/skamp/opto.png")
    d = ImageDraw.Draw(img)
    # the robe over the shirt and trousers, a sash across, no bag
    d.rectangle((3, 9, 12, 14), fill=ROBE, outline=INK)
    robe(d, 3, 12, 14, 22)
    d.line((4, 10, 11, 15), fill=LIGHT)
    d.rectangle((13, 10, 14, 13), fill=(0, 0, 0, 0))
    # the shield: a disc on his left (the picture's right), the star in it
    d.ellipse((8, 8, 16, 16), fill=ROBE_DARK, outline=INK)
    d.ellipse((9, 9, 15, 15), fill=LIGHT)
    for p in ((12, 10), (10, 11), (11, 11), (12, 11), (13, 11), (14, 11), (11, 12), (12, 12), (13, 12), (11, 13), (13, 13)):
        d.point(p, fill=ROBE_DARK)
    d.rectangle((3, 23, 12, 23), fill=INK)
    return img


def mira():
    """Senator Mira: long hair to the shoulders, a robe, a scroll held to her chest."""
    img = sprite("assets/art/player_plain.png")
    d = ImageDraw.Draw(img)
    d.rectangle((3, 9, 12, 14), fill=ROBE, outline=INK)
    robe(d, 3, 12, 14, 22)
    for x in (3, 12):                         # hair down to the shoulders
        d.line((x, 3, x, 10), fill=INK)
    d.line((4, 4, 4, 9), fill=(120, 90, 70))
    d.line((11, 4, 11, 9), fill=(120, 90, 70))
    d.rectangle((5, 11, 10, 13), fill=LIGHT, outline=INK)     # the scroll
    d.rectangle((3, 23, 12, 23), fill=INK)
    return img


def ivo():
    """Old Senator Ivo: bald on top, a long beard, a robe, a staff."""
    img = sprite("assets/art/player_plain.png")
    d = ImageDraw.Draw(img)
    d.rectangle((3, 9, 12, 14), fill=ROBE, outline=INK)
    robe(d, 3, 12, 14, 22)
    px = img.load()
    for y in range(0, 4):                     # the hair: only a fringe at the sides
        for x in range(5, 11):
            if px[x, y][3]:
                px[x, y] = (226, 196, 160, 255)
    d.rectangle((6, 7, 9, 11), fill=LIGHT, outline=INK)       # the beard
    d.line((1, 4, 1, 22), fill=INK)                           # the staff
    d.point((1, 3), fill=LIGHT)
    d.rectangle((2, 11, 3, 12), fill=(226, 196, 160))
    d.rectangle((3, 23, 12, 23), fill=INK)
    return img


def stele():
    """The tall stone tablet: a rounded top, the old star carved in it, scraped, a gold triangle
    painted over it, and rows of letters."""
    img = Image.new("RGBA", (30, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    d.rectangle((1, 36, 28, 43), fill=s1, outline=INK)           # the step
    d.line((2, 37, 27, 37), fill=s3)
    d.rectangle((4, 10, 25, 37), fill=s2, outline=INK)
    d.pieslice((4, 0, 25, 20), 180, 360, fill=s2, outline=INK)
    d.line((5, 10, 24, 10), fill=s2)
    d.line((5, 6, 5, 36), fill=s3)
    # the old star, scraped (a few lines of it left) and the triangle painted over it
    cx, cy = 14, 9
    for dx, dy in ((0, -5), (-4, -1), (4, -1), (-3, 4), (3, 4)):
        d.line((cx, cy, cx + dx, cy + dy), fill=s1)
    d.polygon([(cx - 4, cy + 3), (cx, cy - 4), (cx + 4, cy + 3)], fill=GOLD, outline=GOLD_DARK)
    # the letters
    for y in range(17, 34, 3):
        for x in range(7, 23, 2):
            if (x * 7 + y * 3) % 5:
                d.point((x, y), fill=s0)
    return img


def sheet(figures):
    w, h = 960, 520
    img = Image.new("RGB", (w, h), (36, 40, 54))
    d = ImageDraw.Draw(img)
    try:
        f, fs = ImageFont.load_default(size=16), ImageFont.load_default(size=12)
    except TypeError:
        f = fs = ImageFont.load_default()
    d.text((20, 14), "THE MEMORIAL ON THE ROCK", fill=GOLD, font=f)
    d.text((20, 38), "the Old Republic's monument to the Senate's last stand (year 75), taken over by the New Republic", fill=(160, 164, 180), font=fs)
    d.rectangle((0, 330, w, 350), fill=(58, 64, 84))
    scale = 6
    col = w // len(figures)
    for i, (name, note, im) in enumerate(figures):
        big = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
        x = i * col + (col - big.width) // 2
        img.paste(big, (x, 334 - big.height), big)
        cx = i * col + col // 2
        for j, (txt, colr, fnt) in enumerate(((name, (236, 232, 222), f), (note, (160, 164, 180), fs))):
            tw = d.textlength(txt, font=fnt)
            d.text((cx - tw / 2, 362 + j * 22), txt, fill=colr, font=fnt)
    return img


def build():
    figures = [
        ("The stele", "the old star under the gold triangle", stele()),
        ("Senator Kristof", "Opto's father, his shield raised", stone(kristof(), GAIN)),
        ("Senator Mira", "a scroll", stone(mira(), GAIN)),
        ("Senator Ivo", "a staff", stone(ivo(), GAIN)),
        ("A Krizman", "put up over the fallen", sprite("assets/art/krizmani/crossbow_stone.png")),
    ]
    return figures


def main():
    figures = build()
    GAME.mkdir(parents=True, exist_ok=True)
    for key, (_name, _note, im) in zip(("stele", "kristof", "mira", "ivo"), figures):
        im.save(GAME / f"{key}.png")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet(figures).save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
