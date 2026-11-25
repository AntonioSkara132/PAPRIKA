"""In-game sprites for the Bjelko flashback (scripts/world/flashback_world.gd), cut from the
approved concept (tools/create_bjelko_flashback_concept.py, art/concepts/bjelko_flashback_concept.png).

Writes into assets/art/flashback/:
- bjelko.png, davor40.png, man.png: 16x24 bodies, the size of every other person sprite;
- man_caught.png: the man with his cap knocked off, so the velvet half of his face shows;
- skiff.png: his rust-orange ship, 64x34;
- poster.png: the beer poster that hangs where the TV hangs today (24x16, drawn at 2x in the bar).

Run with /usr/bin/python3 (it needs PIL).
"""

from pathlib import Path

from PIL import Image, ImageDraw

import create_bjelko_flashback_concept as concept
from create_davor_photo_concept import INK, CREAM, SKIN

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/flashback"


def cut(img):
    """The 16x24 body out of the concept's 24x36 canvas."""
    return img.crop((4, 12, 20, 36))


def man_caught():
    """The man after the catch: cap gone, hair pushed back, the left half of his face
    velvet from the brow to the chin, with the pale spots the experiments left."""
    img = cut(concept.velvet_man())
    px = img.load()
    hair = (72, 58, 46)
    for x in range(4, 12):
        for y in (2, 3, 4):
            if px[x, y][3]:
                px[x, y] = hair + (255,)
    for y in range(5, 9):
        for x in range(5, 8):
            if px[x, y][3]:
                px[x, y] = concept.VELVET + (255,)
        px[8, y] = SKIN + (255,) if y != 6 else px[8, y]
    px[6, 6] = concept.VELVET_EYE + (255,)
    px[5, 7] = concept.VELVET_SPOT + (255,)
    px[8, 6] = (60, 56, 52, 255)
    return img


def poster():
    """A beer poster: a foaming glass on a red ground, a name across the top."""
    img = Image.new("RGBA", (24, 16), INK + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, 22, 14), fill=(176, 58, 48))
    d.rectangle((2, 2, 21, 4), fill=CREAM)
    for x in range(3, 21, 3):
        d.point((x, 3), fill=(176, 58, 48))
    d.rectangle((9, 6, 14, 13), fill=(226, 168, 60))
    d.rectangle((9, 5, 14, 6), fill=(250, 246, 236))
    d.line((15, 8, 16, 8), fill=(226, 168, 60))
    d.line((16, 8, 16, 11), fill=(226, 168, 60))
    d.line((15, 11, 16, 11), fill=(226, 168, 60))
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    cut(concept.bjelko()).save(OUT / "bjelko.png")
    cut(concept.davor40()).save(OUT / "davor40.png")
    cut(concept.velvet_man()).save(OUT / "man.png")
    man_caught().save(OUT / "man_caught.png")
    concept.ship().save(OUT / "skiff.png")
    poster().save(OUT / "poster.png")
    print("wrote", sorted(p.name for p in OUT.iterdir() if p.suffix == ".png"))


if __name__ == "__main__":
    main()
