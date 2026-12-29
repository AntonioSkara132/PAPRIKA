#!/usr/bin/python3
"""Concept sheet: the Krizmani, the Republic's assassins, and Greblo who leads them
(docs/story/after_the_flagship.md).

- Greblo: the only Republic soldier who is not an Admin and wears Kizaru armour, given for
  his achievements; a proud soldier. Dvornik's Kizaru armour (assets/art/dvornik/dvornik.png)
  recoloured from parade gold to dull khaki and stone, the cape dark olive charcoal, so he
  can hide; his crossbow keeps its violet Banishing bolt.
- The Krizmani: soldiers in Tvrdium armour (assets/art/bavarin/tvrdium_guard.png, the
  soldiers' 16 x 24) dulled to slate, a dark hood and an eye-slit mask, each with a violet
  Banishing weapon: a blade, a crossbow, throwing knives.
- Under the invisibility potion: each see-through, with only the weapon's violet glint.

Writes art/concepts/krizmani_concept.png and the sprites in art/concepts/krizmani/.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/krizmani_concept.png"
SPRITES = ROOT / "art/concepts/krizmani"
GAME = ROOT / "assets/art/krizmani"          # the same sprites, for the game (KrizmaniRockWorld)

O = (28, 23, 48)
VIOLET = (196, 168, 255)
VIOLET_CORE = (240, 232, 255)
HOOD = (46, 46, 52)
HOOD_D = (32, 32, 38)
MASK = (70, 70, 76)
SKIN = (234, 190, 156)

GREBLO = {
    (246, 200, 64): (150, 146, 124),    # gold -> khaki
    (178, 128, 34): (104, 100, 86),
    (255, 226, 120): (184, 180, 158),
    (255, 250, 222): (214, 210, 190),
    (44, 52, 92): (58, 62, 58),         # navy cape -> olive charcoal
    (30, 34, 64): (40, 42, 40),
    (70, 82, 132): (82, 86, 80),
}


def recolour(img, table):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in table:
                px[x, y] = table[(r, g, b)] + (a,)
    return img


def greblo():
    img = recolour(Image.open(ROOT / "assets/art/dvornik/dvornik.png").convert("RGBA"), GREBLO)
    # Dvornik's goatee off: Greblo is clean-shaven, a scar across one cheek.
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) == (58, 38, 30):
                px[x, y] = SKIN + (255,)
    return img


def guard_palette():
    img = Image.open(ROOT / "assets/art/bavarin/tvrdium_guard.png").convert("RGBA")
    out = {}
    for p in img.get_flattened_data():
        if p[3]:
            out[p[:3]] = out.get(p[:3], 0) + 1
    return img, out


def dull(rgb):
    """Tvrdium's blue steel dulled to slate."""
    r, g, b = rgb
    lum = int(0.3 * r + 0.59 * g + 0.11 * b)
    return (int(lum * 0.78), int(lum * 0.8), int(lum * 0.84))


def krizman(weapon):
    img, colours = guard_palette()
    skin = {c for c in colours if c[0] > 180 and c[1] > 130 and c[2] < 150}
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if not a or (r, g, b) == O or (r, g, b) in skin and y > 9:
                continue
            if (r, g, b) in skin:
                continue
            px[x, y] = dull((r, g, b)) + (a,)
    # No gold on an assassin: the buckle dulled too.
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and r > 200 and g > 150 and b < 120:
                px[x, y] = (96, 92, 80, a)
    d = ImageDraw.Draw(img)
    # A small hood in place of the helmet (the author asked for smaller heads), and a
    # mask with an eye slit.
    for y in range(0, 10):
        for x in range(img.width):
            px[x, y] = (0, 0, 0, 0)
    d.rectangle((5, 3, 10, 9), fill=HOOD, outline=O)
    d.line((6, 3, 9, 3), fill=HOOD_D)
    d.rectangle((6, 6, 9, 8), fill=MASK)
    d.line((6, 6, 9, 6), fill=O)
    d.point((6, 7), fill=VIOLET)
    d.point((9, 7), fill=VIOLET)
    d.line((4, 9, 11, 9), fill=O)
    if weapon == "blade":
        d.line((14, 10, 14, 17), fill=VIOLET)
        d.point((14, 10), fill=VIOLET_CORE)
        d.line((13, 17, 15, 17), fill=O)
    elif weapon == "crossbow":
        d.line((11, 14, 15, 14), fill=(84, 54, 34))
        d.line((13, 12, 13, 16), fill=(84, 54, 34))
        d.point((15, 14), fill=VIOLET_CORE)
        d.point((14, 14), fill=VIOLET)
    else:
        for y in (11, 13, 15):
            d.point((1, y), fill=VIOLET)
            d.point((2, y), fill=O)
    return img


def unseen(img):
    """Under the potion: see-through, only the violet glints left whole."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) not in (VIOLET, VIOLET_CORE):
                px[x, y] = (r, g, b, int(a * 0.22))
    return out


STONE = [(46, 42, 50), (92, 88, 92), (134, 128, 124), (172, 166, 156), (206, 200, 188)]


def stone(img, gain=1.7):
    """As a weathered stone statue: every colour, the violet too, turned to grey stone by how
    bright it is (the rock's own greys), so a Krizman standing still passes for one of the old
    memorial statues on the rock (KrizmaniRockWorld)."""
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if not a:
                continue
            lum = (r * 3 + g * 6 + b) / 10
            k = min(len(STONE) - 1, int(lum / 256 * len(STONE) * gain))
            px[x, y] = STONE[k] + (255,)
    return out


FIGURES = [
    ("greblo", "Greblo", "dulled Kizaru armour", greblo),
    ("blade", "Krizman", "Banishing blade", lambda: krizman("blade")),
    ("crossbow", "Krizman", "Banishing crossbow", lambda: krizman("crossbow")),
    ("knives", "Krizman", "Banishing knives", lambda: krizman("knives")),
]
BG = (36, 40, 54)
FLOOR = (58, 64, 84)
TEXT = (236, 232, 222)
TEXT_D = (160, 164, 180)
GOLD = (246, 200, 64)
SCALE = 6


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main():
    col = 24 * SCALE + 40
    w = 40 + col * len(FIGURES)
    img = Image.new("RGB", (w, 600), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "THE KRIZMANI AND GREBLO", fill=TEXT, font=font(18))
    d.text((20, 38), "the Republic's assassins: Banishing weapons, Tvrdium armour, invisibility potions", fill=TEXT_D, font=font(13))
    SPRITES.mkdir(parents=True, exist_ok=True)
    d.rectangle((0, 350, w, 540), fill=(46, 50, 66))           # the dim room they vanish in
    for row, (label, y_floor) in enumerate((("seen", 290), ("under the potion", 520))):
        d.rectangle((0, y_floor, w, y_floor + 10), fill=FLOOR)
        d.text((20, 64 if row == 0 else 356), label.upper(), fill=GOLD, font=font(13))
        for i, (key, name, note, build) in enumerate(FIGURES):
            sprite = build()
            if row == 1:
                sprite = unseen(sprite)
            sprite.save(SPRITES / f"{key}{'_unseen' if row else ''}.png")
            GAME.mkdir(parents=True, exist_ok=True)
            sprite.save(GAME / f"{key}{'_unseen' if row else ''}.png")
            if row == 0:
                stone(sprite).save(GAME / f"{key}_stone.png")
            big = sprite.resize((sprite.width * SCALE, sprite.height * SCALE), Image.NEAREST)
            x = 20 + i * col + (col - big.width) // 2
            img.paste(big, (x, y_floor + 4 - big.height), big)
            if row == 0:
                cx = 20 + i * col + col // 2
                for j, (txt, colr, size) in enumerate(((name, TEXT, 14), (note, TEXT_D, 12))):
                    fnt = font(size)
                    d.text((cx - d.textlength(txt, font=fnt) / 2, y_floor + 16 + j * 18), txt, fill=colr, font=fnt)
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
