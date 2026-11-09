#!/usr/bin/python3
"""Writes assets/art/player_beige.png: the player in the beige desert tunic sold
at the Bavarin clothier. It is the orange Pomidor tunic sprite with the two
tunic colors swapped for beige."""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BEIGE, BEIGE_DARK = (214, 192, 148, 255), (158, 132, 94, 255)
SWAP = {(236, 128, 44, 255): BEIGE, (186, 88, 30, 255): BEIGE_DARK}


def main():
    image = Image.open(ROOT / "assets/art/player_orange.png").convert("RGBA")
    image.putdata([SWAP.get(pixel, pixel) for pixel in image.getdata()])
    image.save(ROOT / "assets/art/player_beige.png")
    print("wrote assets/art/player_beige.png")


if __name__ == "__main__":
    main()
