"""Game sprites for the two Istrator Admins on the bridge of Dvornik's ship, and Krešo chained to the wheel.

The figures are the approved ones from the Dvornik concept sheet (tools/create_dvornik_concept.py):
zvonko(), mladen() and kreso_bound(). This script only exports them at game size:

  assets/art/kizaru/zvonko.png         24x36, like the Snow Turtles (the hat and feather need the room)
  assets/art/kizaru/mladen.png         24x36
  assets/art/kizaru/kreso_chained.png  16x24, like assets/art/smokva/kreso.png, with a short chain
                                       from his tied hands down to the wheel pedestal

Deterministic. Run with /usr/bin/python3 from the project root.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_dvornik_concept import zvonko, mladen, kreso_bound, IRON, IRON_DARK  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/kizaru"


def kreso_chained():
    """Krešo with his hands tied, and a chain from the rope down to the floor by his feet."""
    k = kreso_bound()
    px = k.load()
    for i, (x, y) in enumerate(((8, 16), (8, 17), (9, 18), (9, 19), (10, 20), (10, 21), (11, 22), (11, 23))):
        if px[x, y][3] == 0 or i < 2:
            px[x, y] = (IRON if i % 2 else IRON_DARK) + (255,)
    return k


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, img in (("zvonko", zvonko()), ("mladen", mladen()), ("kreso_chained", kreso_chained())):
        path = OUT / f"{name}.png"
        img.save(path)
        print(path.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
