#!/usr/bin/python3
"""The memorial on the Krizmani's rock (KrizmaniRockWorld): the Old Republic's monument to the
Senate's last stand at the Fall, in year 75. The New Republic cherishes the Old Republic and keeps
it (the old star whole, the gold triangle under it, its own stone Krizmani as an honour guard);
the Senators are honoured by some as the great leaders of a great nation, while many now know
of their crimes and their totalitarian rule, and have answered in red paint and with a rope.

- the stele: a tall stone tablet, the Old Republic's star at the top and the New Republic's
  gold triangle under it; red letters across its foot;
- the Old Republic's star in stone on a tall pedestal over the Senate's Flame;
- the Senators, in stone, on plinths (Kristof only one among them): Kristof (Opto's father, drawn from Opto's own sprite: the
  same hair and face) in a Senator's robe, his round shield raised with the old star on it;
  Mira with a scroll; old Ivo with a staff and a beard; Lada with the book of the laws;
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


def lada():
    """Senator Lada: her hair up in a bun, a robe, a book of the laws open in her hands."""
    img = sprite("assets/art/player_plain.png")
    d = ImageDraw.Draw(img)
    d.rectangle((3, 9, 12, 14), fill=ROBE, outline=INK)
    robe(d, 3, 12, 14, 22)
    d.rectangle((6, -1, 9, 1), fill=(120, 90, 70), outline=INK)         # the bun
    d.rectangle((3, 11, 12, 15), fill=(60, 50, 70), outline=INK)        # the open book: its cover
    d.rectangle((4, 11, 6, 13), fill=(250, 248, 240))                  # and its pages
    d.rectangle((8, 11, 11, 13), fill=(250, 248, 240))
    d.rectangle((3, 23, 12, 23), fill=INK)
    return img


def star():
    """The Old Republic's star in stone, whole and kept clean, on the tall pedestal over the
    Senate's Flame (the builder puts the New Republic's triangle on the pedestal under it)."""
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    cx, cy, r, ri = 12, 12.5, 11.5, 5.0
    import math
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        rr = r if k % 2 == 0 else ri
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=s2, outline=INK)
    d.line((cx, cy - r + 2, cx - 2, cy - 3), fill=s4)
    d.line((cx - r + 3, cy - 3, cx - 4, cy - 1), fill=s3)
    d.line((cx, cy - 1, cx, cy + 3), fill=s3)
    return img


PAINT = (164, 44, 40)        # the red paint of those who remember the Old Republic's crimes


def star_points(cx, cy, r, ri):
    import math
    pts = []
    for k in range(10):
        a = -math.pi / 2 + k * math.pi / 5
        rr = r if k % 2 == 0 else ri
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return pts


def stele():
    """The tall stone tablet, kept clean by the New Republic: a rounded top, the Old Republic's
    star carved whole in it with the New Republic's gold triangle under it (the heir under the
    old flag), rows of letters, and red letters scrawled across its foot."""
    img = Image.new("RGBA", (30, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    d.rectangle((1, 36, 28, 43), fill=s1, outline=INK)           # the step
    d.line((2, 37, 27, 37), fill=s3)
    d.rectangle((4, 10, 25, 37), fill=s2, outline=INK)
    d.pieslice((4, 0, 25, 20), 180, 360, fill=s2, outline=INK)
    d.line((5, 10, 24, 10), fill=s2)
    d.line((5, 6, 5, 36), fill=s3)
    # the old star whole, and the triangle under it
    d.polygon(star_points(14.5, 8, 5.5, 2.4), fill=s3, outline=s0)
    d.polygon([(11, 17), (14.5, 12), (18, 17)], fill=GOLD, outline=GOLD_DARK)
    # the letters
    for y in range(20, 34, 3):
        for x in range(7, 23, 2):
            if (x * 7 + y * 3) % 5:
                d.point((x, y), fill=s0)
    # ASK BREECIA HOW GREAT, in red across the foot, half scrubbed off
    for x in range(4, 26):
        if x % 4 != 3:
            d.point((x, 39 + (x // 3) % 2), fill=PAINT if x < 19 else (120, 70, 66))
    return img


WOOD = (122, 86, 56)
WOOD_LIGHT = (164, 122, 78)
WOOD_DARK = (78, 54, 40)


def brazier():
    """The Senate's Flame: a great stone bowl on a pedestal over three steps, the Old Republic's
    star in relief on its front. Cold for years; fresh dry wood is stacked in it (the trap).
    The world draws the flames over the bowl (rock_fire_at, FLAME_RISE above)."""
    img = Image.new("RGBA", (48, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    # the dry wood first, sticking up out of the bowl
    for x0, y0, x1, y1 in ((12, 12, 22, 3), (18, 13, 30, 4), (26, 12, 36, 5), (15, 11, 33, 8)):
        d.line((x0, y0, x1, y1), fill=WOOD_DARK, width=3)
        d.line((x0, y0 - 1, x1, y1 - 1), fill=WOOD_LIGHT)
    # the bowl: a wide rim, the belly, the star
    d.ellipse((6, 8, 41, 15), fill=s1, outline=INK)
    d.ellipse((9, 9, 38, 13), fill=WOOD)
    d.polygon([(6, 12), (41, 12), (36, 22), (11, 22)], fill=s2, outline=INK)
    d.line((8, 13, 39, 13), fill=s3)
    d.line((12, 21, 35, 21), fill=s1)
    cx, cy = 23, 17
    for p in ((cx, cy - 2), (cx - 2, cy - 1), (cx - 1, cy - 1), (cx, cy - 1), (cx + 1, cy - 1), (cx + 2, cy - 1),
              (cx - 1, cy), (cx, cy), (cx + 1, cy), (cx - 1, cy + 1), (cx + 1, cy + 1)):
        d.point(p, fill=s4)
    # the pedestal and the three steps
    d.rectangle((18, 22, 29, 27), fill=s2, outline=INK)
    d.line((19, 23, 19, 26), fill=s3)
    for k, (x0, x1) in enumerate(((12, 35), (6, 41), (0, 47))):
        y0 = 27 + k * 4
        d.rectangle((x0, y0, x1, y0 + 4), fill=(s2, s1, s2)[k], outline=INK)
        d.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=s3)
    return img


def column(broken=False):
    """A fluted stone column on a square base; broken, it ends in a jagged stump."""
    h = 26 if broken else 50
    img = Image.new("RGBA", (14, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    d.rectangle((0, h - 5, 13, h - 1), fill=s1, outline=INK)
    top = 6 if broken else 5
    d.rectangle((3, top, 10, h - 5), fill=s2, outline=INK)
    for x in (5, 8):
        d.line((x, top + 1, x, h - 6), fill=s1)
    d.line((4, top + 1, 4, h - 6), fill=s3)
    if broken:
        d.polygon([(3, top), (5, 2), (7, 5), (9, 1), (10, top)], fill=s2, outline=INK)
        d.point((6, top + 3), fill=s0)
    else:
        d.rectangle((0, 0, 13, 4), fill=s3, outline=INK)
        d.line((1, 1, 12, 1), fill=s4)
    return img


def column_fallen():
    """A column that came down long ago: its drums lying in a row, one rolled aside."""
    img = Image.new("RGBA", (58, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    for x, y in ((2, 6), (16, 5), (30, 6), (46, 3)):
        d.rectangle((x, y, x + 12, y + 8), fill=s2, outline=INK)
        d.line((x + 1, y + 1, x + 11, y + 1), fill=s3)
        d.line((x + 1, y + 5, x + 11, y + 5), fill=s1)
        d.ellipse((x + 10, y, x + 14, y + 8), fill=s3, outline=INK)
    return img


def ivo_fallen():
    """Senator Ivo, toppled: on his back beside his plinth, his head broken off a step away."""
    upright = stone(ivo(), GAIN)
    upright = upright.crop(upright.getbbox())
    lying = upright.rotate(90, expand=True)                  # head to the left
    out = Image.new("RGBA", (lying.width + 4, lying.height + 1), (0, 0, 0, 0))
    out.alpha_composite(lying.crop((8, 0, lying.width, lying.height)), (12, 1))
    out.alpha_composite(lying.crop((0, 0, 8, lying.height)), (0, 0))
    return out


def plinth_broken():
    """Ivo's plinth, empty but for his two stone feet, snapped off at the ankle where he was pulled
    down: the rope still round them, NEVER AGAIN in red paint on its front."""
    img = Image.new("RGBA", (18, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s0, s1, s2, s3, s4 = STONE
    d.rectangle((0, 6, 17, 13), fill=s1, outline=INK)
    d.rectangle((0, 3, 17, 7), fill=s3, outline=INK)
    for x in (5, 10):
        d.rectangle((x, 0, x + 2, 4), fill=s2, outline=INK)
    d.line((4, 2, 13, 2), fill=WOOD_LIGHT)          # the rope
    d.line((13, 2, 17, 5), fill=WOOD_LIGHT)
    for x in range(2, 16):
        if x % 3:
            d.point((x, 9 + x % 2), fill=PAINT)
    return img


def sheet(figures):
    w, h = 1100, 520
    img = Image.new("RGB", (w, h), (36, 40, 54))
    d = ImageDraw.Draw(img)
    try:
        f, fs = ImageFont.load_default(size=16), ImageFont.load_default(size=12)
    except TypeError:
        f = fs = ImageFont.load_default()
    d.text((20, 14), "THE MEMORIAL ON THE ROCK", fill=GOLD, font=f)
    d.text((20, 38), "the Old Republic's monument to the Senate's last stand (year 75), kept by the New Republic; contested", fill=(160, 164, 180), font=fs)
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
        ("The stele", "the old star, the gold triangle under it", stele()),
        ("Senator Kristof", "Opto's father, his shield raised", stone(kristof(), GAIN)),
        ("Senator Mira", "a scroll", stone(mira(), GAIN)),
        ("Senator Ivo", "a staff", stone(ivo(), GAIN)),
        ("Senator Lada", "the book of the laws", stone(lada(), GAIN)),
        ("A Krizman", "the Republic's honour guard", sprite("assets/art/krizmani/crossbow_stone.png")),
    ]
    return figures


PIECES = {"brazier": brazier, "star": star, "column": column, "column_broken": lambda: column(True),
          "column_fallen": column_fallen, "ivo_fallen": ivo_fallen, "plinth_broken": plinth_broken}


def main():
    figures = build()
    GAME.mkdir(parents=True, exist_ok=True)
    for key, (_name, _note, im) in zip(("stele", "kristof", "mira", "ivo", "lada"), figures):
        im.save(GAME / f"{key}.png")
    for key, make in PIECES.items():
        make().save(GAME / f"{key}.png")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet(figures).save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
