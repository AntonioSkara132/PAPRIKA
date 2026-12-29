#!/usr/bin/python3
"""Gregorio's armoured look for the fight on the volcano top (GregorioSummitFighter) only,
option E of art/concepts/gregorio_armour_concept.png (user's pick, 2026-12-13): the approved
phoenix mantle (white half-cape over his left shoulder, fur collar, red lining) over full
obsidian Istrator plate with red seams, no helmet, bare grey hair and grey moustache.

- gregorio_summit.png: his body sprite at the summit, drawn by option_e() of
  tools/create_gregorio_armour_concept.py. Same size (24 x 36) and the same feet row as
  assets/art/phoenix/gregorio.png, which stays his sprite everywhere else, so the sprite
  offset, the halberd and the held items sit where they did.
- gregorio_summit_plate.png: one plate of that armour, cracked off and lying on the floor,
  7 x 5 like kizaru_plate.png (which showed a gold plate).

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_gregorio_armour_concept as armour
from create_otpornik_concept import INK, canvas

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/phoenix"
UNARMOURED = OUT / "gregorio.png"


def summit_body():
    img = armour.option_e(False).convert("RGBA")
    plain = Image.open(UNARMOURED).convert("RGBA")
    assert img.size == plain.size, (img.size, plain.size)
    # The feet must end on the same row so he stands where he stood.
    assert img.getbbox()[3] == plain.getbbox()[3], (img.getbbox(), plain.getbbox())
    return img


def summit_plate():
    """A curved obsidian plate with a red seam and a cracked edge."""
    img, d = canvas(7, 5)
    d.polygon([(0, 1), (5, 0), (6, 3), (3, 4), (0, 4)], fill=armour.OBS_MID, outline=INK)
    d.line((1, 2, 4, 1), fill=armour.OBS_SHEEN)
    d.point((2, 3), fill=armour.SEAM)
    d.point((3, 3), fill=armour.SEAM)
    d.point((4, 3), fill=armour.OBSIDIAN)
    d.point((5, 2), fill=armour.OBSIDIAN)
    return img


SPRITES = {"gregorio_summit.png": summit_body, "gregorio_summit_plate.png": summit_plate}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in SPRITES.items():
        img = make()
        img.save(OUT / name)
        print((OUT / name).relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
