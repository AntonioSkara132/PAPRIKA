"""Game art for the duel with Dvornik in the yard of Krešo's bar on Smokva.

Dvornik is the approved variant A from the concept sheet (tools/create_dvornik_concept.py,
dvornik_a()): full mirror-polished gold plate, open-faced helmet with a navy and white crest, long
navy cape, white gloves, a crossbow. This script exports him at game size and draws the rest:

  assets/art/dvornik/dvornik.png            24x36, the parade armor, whole
  assets/art/dvornik/dvornik_cracked_N.png  24x36, N = 1, 2, 3: after each quarter of his health
                                            more gold plates are gone and the navy shows through
  assets/art/dvornik/dvornik_under.png      24x36, at the end: navy underclothes, white gloves,
                                            no armor, no crossbow
  assets/art/dvornik/barrel.png             12x14, a beer barrel he throws
  assets/art/dvornik/table.png              18x12, one of Krešo's yard tables he throws
  assets/art/dvornik/launch.png             56x30, the small Republic launch he leaves in
  assets/art/items/elite_armor.png          16x16, the inventory icon of his Elite Armor

The Republic soldiers round the yard reuse assets/art/artichoke/objects/republic_soldier*.png.

Deterministic: the only randomness is seeded random.Random. Run with /usr/bin/python3 from the
project root.
"""

from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image, ImageDraw  # noqa: E402

from create_dvornik_concept import (dvornik_a, dvornik_face, neat_hair, gloves, is_gold,  # noqa: E402
                                    SKIN, HAIR, NAVY_DARK, NAVY_LIGHT, GOLD_LIGHT, GOLD_HI, WOOD,
                                    WOOD_DARK, IRON, IRON_DARK)
from create_skamp_cast_concept import body, OUTLINE, NAVY, GOLD, GOLD_DARK, WHITE  # noqa: E402
from create_otpornik_ship_art import INK  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/dvornik"
ICON = ROOT / "assets/art/items/elite_armor.png"

# Share of the gold pixels gone after each quarter of his health.
CRACK_SHARES = (0.14, 0.28, 0.42)
CRACK_LINES = (
    ((10, 22), (11, 23), (11, 24), (12, 25)),
    ((15, 23), (16, 24), (8, 32), (9, 33), (6, 26), (7, 27)),
    ((12, 26), (13, 27), (13, 28), (5, 21), (6, 22), (17, 30)),
)


def cracked(spr, stage):
    """Stage 1-3: plates gone (navy shows) and dark cracks across what is left. Each stage keeps
    what the stage before lost, so the armor only ever loses plates."""
    out = spr.copy()
    px = out.load()
    golds = [(x, y) for y in range(out.height) for x in range(out.width) if is_gold(px[x, y])]
    rng = random.Random(11)
    order = golds[:]
    rng.shuffle(order)
    for x, y in order[:int(len(golds) * CRACK_SHARES[stage - 1])]:
        px[x, y] = (NAVY if (x + y) % 3 else NAVY_DARK) + (255,)
    for lines in CRACK_LINES[:stage]:
        for x, y in lines:
            if px[x, y][3]:
                px[x, y] = INK + (255,)
    return out


def under():
    """Dvornik without his armor: navy shirt and trousers, his neat hair, his white gloves.
    He keeps his chin up."""
    f = body(skin=SKIN, hair=HAIR, shirt=NAVY, trousers=NAVY_DARK)
    neat_hair(f)
    dvornik_face(f)
    f.line(5, 10, 10, 10, NAVY_LIGHT)  # the collar of the undershirt
    f.pt(7, 11, GOLD)  # one gold button left
    gloves(f)
    return f.img


def barrel():
    img = Image.new("RGBA", (12, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((1, 0, 10, 13), radius=3, fill=WOOD + (255,), outline=OUTLINE + (255,))
    for y in (3, 10):
        d.line((1, y, 10, y), fill=IRON_DARK + (255,))
    d.line((3, 1, 3, 12), fill=(150, 100, 60, 255))
    d.line((8, 1, 8, 12), fill=WOOD_DARK + (255,))
    d.point((5, 6), fill=(214, 150, 40, 255))  # the tap
    d.point((6, 6), fill=(214, 150, 40, 255))
    return img


def table():
    img = Image.new("RGBA", (18, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 17, 7), fill=(196, 168, 120, 255), outline=OUTLINE + (255,))
    d.line((3, 2, 12, 2), fill=(226, 204, 160, 255))
    d.line((8, 7, 8, 11), fill=IRON_DARK + (255,))
    d.line((5, 11, 12, 11), fill=IRON_DARK + (255,))
    return img


def launch():
    """A small side-view Republic launch: navy hull with a gold stripe, a gold nose, a round window
    and three short legs."""
    img = Image.new("RGBA", (56, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in (12, 28, 42):
        d.line((x, 21, x - 2, 28), fill=NAVY_DARK + (255,), width=2)
        d.line((x - 4, 28, x, 28), fill=OUTLINE + (255,))
    d.polygon([(4, 8), (40, 6), (54, 14), (40, 22), (4, 21), (1, 14)], fill=NAVY + (255,), outline=OUTLINE + (255,))
    d.polygon([(40, 6), (54, 14), (40, 22)], fill=GOLD + (255,), outline=OUTLINE + (255,))
    d.line((5, 15, 40, 15), fill=GOLD + (255,))
    d.line((5, 16, 40, 16), fill=GOLD_DARK + (255,))
    d.ellipse((30, 9, 35, 13), fill=(150, 200, 230, 255), outline=GOLD_DARK + (255,))
    d.rectangle((14, 9, 20, 14), fill=NAVY_DARK + (255,), outline=GOLD_DARK + (255,))  # the hatch
    d.point((44, 10), fill=GOLD_HI + (255,))
    d.polygon([(4, 8), (0, 2), (8, 7)], fill=NAVY_LIGHT + (255,), outline=OUTLINE + (255,))  # tail fin
    d.rectangle((0, 12, 2, 17), fill=IRON + (255,))
    return img


def elite_icon():
    """A gold breastplate with navy straps, like the other armor icons."""
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(2, 2), (5, 1), (10, 1), (13, 2), (13, 6), (12, 13), (8, 15), (7, 15), (3, 13), (2, 6)],
              fill=GOLD + (255,), outline=OUTLINE + (255,))
    d.line((7, 3, 7, 13), fill=GOLD_LIGHT + (255,))
    d.line((12, 4, 11, 12), fill=GOLD_DARK + (255,))
    d.point((4, 4), fill=GOLD_HI + (255,))
    d.point((5, 5), fill=GOLD_HI + (255,))
    d.line((3, 2, 5, 1), fill=NAVY + (255,))
    d.line((10, 1, 12, 2), fill=NAVY + (255,))
    d.line((4, 11, 11, 11), fill=NAVY + (255,))
    d.point((7, 11), fill=WHITE + (255,))
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    whole = dvornik_a()
    images = [("dvornik", whole)]
    images += [(f"dvornik_cracked_{n}", cracked(whole, n)) for n in (1, 2, 3)]
    images += [("dvornik_under", under()), ("barrel", barrel()), ("table", table()), ("launch", launch())]
    for name, img in images:
        path = OUT / f"{name}.png"
        img.save(path)
        print(path.relative_to(ROOT), img.size)
    elite_icon().save(ICON)
    print(ICON.relative_to(ROOT), (16, 16))


if __name__ == "__main__":
    main()
