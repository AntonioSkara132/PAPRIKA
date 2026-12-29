#!/usr/bin/python3
"""Game sprites for Gregorio's fight with the MC on the volcano top
(GregorioSummitFighter, OathSeal), from the kit concept
tools/create_gregorio_summit_kit_concept.py (user picks of 2026-11-29). Each is a
small picture the scripts show while an item is in use:

- oath_seal.png: the Oath Seal, a gold seal with Gregorio's head and shoulders (bare
  grey hair, moustache, the dark red coat with the white mantle on his left shoulder),
  16 x 16;
- kizaru_plate.png: one plate of his Istrator armor prototype, cracked off and
  lying on the floor, 7 x 5;
- fireball_rod.png: the fireball rod, a short dark rod with an ember at the tip, 5 x 18;
- glitching_rod.png: the Glitching Rod, a black rod with gold bands and a red
  ball on top, 6 x 26 (he drives it into the pulpit);
- banishing_sword.png: the Banishing sword, a long lavender blade, 7 x 32.

The Brine Cutter is ks_brine_cutter.png, drawn by
tools/create_phoenix_ky_summit_scene_sprites.py for the scenes.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas
from create_phoenix_concept import WHITE

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "assets/art/phoenix"

SEAL = (226, 182, 64)
SEAL_D = (168, 124, 38)
SEAL_L = (250, 226, 132)
BUSBY = (48, 38, 40)
HAIR = (150, 146, 142)
HAIR_L = (196, 192, 186)
SKIN = (224, 180, 140)
SKIN_D = (170, 118, 92)
COAT_RED = (128, 24, 32)
PLATE = (232, 194, 84)
PLATE_D = (172, 132, 48)
PLATE_L = (255, 240, 170)
ROD = (58, 40, 34)
ROD_L = (96, 70, 52)
EMBER = (255, 120, 40)
EMBER_L = (255, 214, 96)
BLACK_ROD = (30, 26, 34)
BAND = (226, 182, 64)
BALL = (226, 40, 40)
BALL_L = (255, 150, 140)
LAVENDER = (196, 168, 255)
LAVENDER_D = (120, 88, 190)
LAVENDER_L = (238, 228, 255)
GUARD = (226, 182, 64)


def oath_seal():
    """The seal seen from above, lying where it was stamped: a gold disc with a
    raised rim and Gregorio's head and shoulders in the middle."""
    img, d = canvas(16, 16)
    d.ellipse((0, 0, 15, 15), fill=SEAL_D, outline=INK)
    d.ellipse((1, 1, 14, 14), fill=SEAL)
    d.arc((1, 1, 14, 14), 200, 290, fill=SEAL_L)
    d.ellipse((3, 3, 12, 12), outline=SEAL_D)
    # Swept-back grey hair over a high forehead.
    d.rectangle((5, 3, 10, 5), fill=HAIR)
    d.line((7, 3, 9, 3), fill=HAIR_L)
    # The face, with his eyes, the moustache and the stern mouth.
    d.rectangle((6, 5, 10, 9), fill=SKIN)
    d.point((5, 6), fill=HAIR)
    d.point((7, 7), fill=INK)
    d.point((9, 7), fill=INK)
    d.line((7, 9, 9, 9), fill=HAIR)
    # The coat: dark red, with the white mantle on his left shoulder.
    d.rectangle((4, 10, 11, 12), fill=COAT_RED)
    d.rectangle((4, 10, 6, 12), fill=WHITE)
    return img


def kizaru_plate():
    """A curved plate, gold like the Istrator armor, with a cracked edge."""
    img, d = canvas(7, 5)
    d.polygon([(0, 1), (5, 0), (6, 3), (3, 4), (0, 4)], fill=PLATE, outline=INK)
    d.line((1, 2, 4, 1), fill=PLATE_L)
    d.point((4, 3), fill=PLATE_D)
    d.point((5, 2), fill=PLATE_D)
    return img


def fireball_rod():
    img, d = canvas(5, 18)
    d.rectangle((1, 5, 3, 17), fill=ROD, outline=INK)
    d.line((2, 6, 2, 16), fill=ROD_L)
    d.rectangle((0, 4, 4, 5), fill=BAND, outline=INK)
    d.ellipse((0, 0, 4, 4), fill=EMBER, outline=INK)
    d.point((2, 1), fill=EMBER_L)
    return img


def glitching_rod():
    img, d = canvas(6, 26)
    d.rectangle((2, 6, 3, 25), fill=BLACK_ROD)
    for y in (8, 15, 22):
        d.rectangle((1, y, 4, y + 1), fill=BAND, outline=INK)
    d.ellipse((0, 0, 5, 5), fill=BALL, outline=INK)
    d.point((2, 1), fill=BALL_L)
    d.point((1, 2), fill=BALL_L)
    return img


def banishing_sword():
    """Point up: a long straight lavender blade, a gold guard and a dark grip."""
    img, d = canvas(7, 32)
    d.polygon([(3, 0), (5, 3), (5, 23), (1, 23), (1, 3)], fill=LAVENDER, outline=LAVENDER_D)
    d.line((3, 2, 3, 22), fill=LAVENDER_L)
    d.rectangle((0, 24, 6, 25), fill=GUARD, outline=INK)
    d.rectangle((2, 26, 4, 30), fill=BUSBY)
    d.point((3, 31), fill=GUARD)
    return img


SPRITES = {
    "oath_seal.png": oath_seal, "kizaru_plate.png": kizaru_plate, "fireball_rod.png": fireball_rod,
    "glitching_rod.png": glitching_rod, "banishing_sword.png": banishing_sword,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in SPRITES.items():
        img = make()
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)


if __name__ == "__main__":
    main()
