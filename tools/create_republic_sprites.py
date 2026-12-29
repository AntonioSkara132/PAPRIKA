"""Game sprites for the Republic group on Rock 77, taken from the approved concept sheet
(art/concepts/rock77_republic_concept.png): Sevina, the new Istrator (variant B, the Duellist
Captain), the new Admin (variant A, the Clerk-Officer) and Dvornik in his plain Admin uniform
after losing his Elite Armor (variant 1). Also Sevina's spear (5x27, tip up), the one her power
makes come out of the ground and the air, drawn by the sheet's spear() like the one she carries.

Each sprite is 24x36, drawn by the same functions as the sheet, so the game matches what was
approved. Run with /usr/bin/python3 from the project root, then run Godot with --import.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image  # noqa: E402

import create_rock77_republic_concept as sheet  # noqa: E402
from create_skamp_cast_concept import body  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent

SPRITES = {
    "assets/art/republic/sevina.png": sheet.kizaru_b,
    "assets/art/republic/clerk_admin.png": sheet.admin_a,
    "assets/art/dvornik/dvornik_plain.png": sheet.dvornik_plain,
}


def power_spear():
    """One of Sevina's spears, upright: the butt at the bottom, the gold head at the top."""
    img = Image.new("RGBA", (5, 27), (0, 0, 0, 0))
    f = type(body())(img, 0, 0)
    sheet.spear(f, 2, 26, 2, 2)
    return img


SPRITES["assets/art/republic/spear.png"] = power_spear


def main():
    for rel, draw in SPRITES.items():
        out = ROOT / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        img = draw()
        img.save(out)
        print(out.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
