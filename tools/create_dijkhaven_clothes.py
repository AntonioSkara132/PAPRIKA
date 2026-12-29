#!/usr/bin/python3
"""Writes assets/art/player_navy_gold.png and player_tulip.png: the player in the two tunics of
Dijkhaven's clothes shop, the Republic's navy and gold and the city's own tulip yellow. Each is
the orange Pomidor tunic sprite recoloured, as in tools/create_skamp_clothes.py, with its trim."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ORANGE, ORANGE_DARK = (236, 128, 44, 255), (186, 88, 30, 255)
OUTFITS = {"navy_gold": ((44, 58, 112, 255), (30, 40, 82, 255), (236, 190, 64, 255)),
           "tulip": ((255, 208, 60, 255), (222, 160, 38, 255), (226, 70, 56, 255))}


def main():
    source = Image.open(ROOT / "assets/art/player_orange.png").convert("RGBA")
    for name, (main_colour, shade, trim) in OUTFITS.items():
        swap = {ORANGE: main_colour, ORANGE_DARK: shade}
        image = source.copy()
        image.putdata([swap.get(pixel, pixel) for pixel in image.getdata()])
        for x, y in ((6, 12), (9, 12), (7, 13), (8, 13), (7, 14), (7, 15), (7, 16)):
            if source.getpixel((x, y)) in swap:
                image.putpixel((x, y), trim)
        image.save(ROOT / f"assets/art/player_{name}.png")


if __name__ == "__main__":
    main()
