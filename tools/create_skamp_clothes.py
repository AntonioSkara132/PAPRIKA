#!/usr/bin/python3
"""Writes assets/art/player_russet.png and assets/art/player_pine.png: the player
in the two tunics sold by the tailor on Skamp's upper street, in the colours of
the village (the rust of its roofs and autumn leaves, and the dark green of the
pines on the headland). Each is the orange Pomidor tunic sprite with the two
tunic colours swapped, as in tools/create_bavarin_clothes.py."""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ORANGE, ORANGE_DARK = (236, 128, 44, 255), (186, 88, 30, 255)
OUTFITS = {
    "russet": ((160, 54, 16, 255), (118, 37, 0, 255)),
    "pine": ((49, 93, 68, 255), (24, 74, 46, 255)),
}


def main():
    source = Image.open(ROOT / "assets/art/player_orange.png").convert("RGBA")
    for name, (main_colour, shade) in OUTFITS.items():
        swap = {ORANGE: main_colour, ORANGE_DARK: shade}
        image = source.copy()
        image.putdata([swap.get(pixel, pixel) for pixel in image.getdata()])
        image.save(ROOT / f"assets/art/player_{name}.png")
        print(f"wrote assets/art/player_{name}.png")


if __name__ == "__main__":
    main()
