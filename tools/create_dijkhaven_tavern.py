#!/usr/bin/python3
"""Inside the tavern De Natte Eend (the Wet Duck) in Dijkhaven: a boat turned over for a roof,
so the back wall is its ribs and planks. The bar with its barrels on the left, the round window
in the middle, a blue-tiled stove on the right, a dart board, the regulars' long table.

room() gives the empty room, props() what stands in it as [foot, sprite, left, solid depth];
build_dijkhaven_world.py uses both. Writes art/concepts/dijkhaven_tavern.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw

from create_otpornik_concept import INK, WHITE, canvas
from create_bavarin_concept import NAVY, GOLD, GOLD_DARK, WINDOW_LIT, WOOD, WOOD_DARK
from create_dijkhaven_map import (BRICK, BROWN, BROWN_DARK, CHEESE, COPPER, COPPER_DARK, PLANK, TILES, TILES_DARK, TULIPS,
                                  barrel, duck, light, table)

ROOT = Path(__file__).resolve().parent.parent
W, H, WALL = 384, 232, 84
FLOOR, FLOOR_2, FLOOR_LINE = (178, 118, 78), (170, 110, 72), (136, 84, 58)
CREAM, DELFT, DELFT_DARK = (255, 226, 166), (246, 248, 250), (70, 112, 186)


def room():
    img = Image.new("RGBA", (W, H), INK + (255,))
    d = ImageDraw.Draw(img)
    for i, y in enumerate(range(WALL, H - 8, 12)):          # floorboards
        d.rectangle((8, y, W - 9, y + 11), fill=FLOOR if i % 2 else FLOOR_2)
        d.line((8, y + 11, W - 9, y + 11), fill=FLOOR_LINE)
        for x in range(40 + i * 37 % 90, W - 12, 90):
            d.line((x, y, x, y + 11), fill=FLOOR_LINE)
    d.rectangle((8, 8, W - 9, WALL), fill=CREAM)
    d.polygon([(8, 8), (W - 9, 8), (W - 9, 30), (300, 22), (192, 16), (84, 22), (8, 30)], fill=COPPER_DARK, outline=INK)
    d.line([(8, 24), (84, 17), (192, 12), (300, 17), (W - 9, 24)], fill=COPPER)
    for x in (8, 72, 136, 242, 306, W - 16):                 # the boat's ribs
        d.rectangle((x, 16, x + 7, WALL), fill=BROWN, outline=INK)
        d.line((x + 2, 18, x + 2, WALL - 1), fill=light(BROWN, .25))
    d.rectangle((8, WALL - 12, W - 9, WALL), fill=BROWN_DARK, outline=INK)
    # the round window
    d.ellipse((168, 22, 216, 70), fill=GOLD_DARK, outline=INK)
    d.ellipse((172, 26, 212, 66), fill=(150, 208, 234), outline=INK)
    d.rectangle((174, 52, 210, 56), fill=(84, 156, 204))
    d.chord((172, 26, 212, 66), 25, 155, fill=(84, 156, 204), outline=INK)
    d.line((192, 26, 192, 66), fill=INK)
    d.line((172, 46, 212, 46), fill=INK)
    # the shelf of mugs and bottles behind the bar
    for y in (36, 54):
        d.rectangle((20, y + 10, 68, y + 12), fill=WOOD_DARK, outline=INK)
        for i, x in enumerate(range(22, 66, 8)):
            if (i + y) % 3:
                d.rectangle((x, y + 3, x + 4, y + 9), fill=(GOLD, TILES, COPPER)[i % 3], outline=INK)
            else:
                d.rectangle((x + 1, y, x + 3, y + 9), fill=COPPER_DARK, outline=INK)
    # the painted duck, over the bar
    d.rectangle((84, 34, 130, 58), fill=NAVY, outline=INK)
    d.rectangle((86, 36, 128, 56), outline=GOLD_DARK)
    duck(d, 104, 45)
    # the dart board
    d.ellipse((262, 34, 290, 62), fill=INK)
    d.ellipse((264, 36, 288, 60), fill=CHEESE, outline=INK)
    d.ellipse((268, 40, 284, 56), fill=TILES, outline=INK)
    d.ellipse((273, 45, 279, 51), fill=WHITE, outline=INK)
    d.line((270, 40, 277, 47), fill=NAVY, width=2)
    # bunting along the ribs
    for i, x in enumerate(list(range(218, 242, 9)) + list(range(148, 168, 9))):
        d.polygon([(x, 24), (x + 7, 24), (x + 3, 31)], fill=TULIPS[i % 6], outline=INK)
    # the rug and the way out
    d.rectangle((150, 176, 234, 212), fill=TILES, outline=INK)
    d.rectangle((154, 180, 230, 208), outline=GOLD)
    d.rectangle((158, 184, 226, 204), fill=TILES_DARK)
    d.rectangle((178, H - 14, 206, H - 1), fill=PLANK, outline=INK)
    d.line((179, H - 8, 205, H - 8), fill=WOOD)
    for x in (8, 206):
        d.rectangle((x, H - 9, x + 170, H - 1), fill=BROWN_DARK, outline=INK)
    return img


def bar():
    img, d = canvas(112, 40)
    d.rectangle((2, 12, 109, 39), fill=WOOD, outline=INK)
    for x in range(14, 108, 14):
        d.line((x, 16, x, 38), fill=WOOD_DARK)
    d.rectangle((0, 8, 111, 15), fill=PLANK, outline=INK)
    d.line((1, 10, 110, 10), fill=light(PLANK, .4))
    for x in (14, 24, 72):
        d.rectangle((x, 2, x + 5, 9), fill=GOLD, outline=INK)
        d.line((x + 1, 2, x + 4, 2), fill=WHITE)
    d.ellipse((44, 1, 58, 11), fill=CHEESE, outline=INK)
    d.rectangle((92, 0, 95, 9), fill=(168, 176, 196), outline=INK)
    return img


def stove():
    """A tiled stove, white and Delft blue."""
    img, d = canvas(44, 74)
    d.rectangle((16, 0, 27, 14), fill=BRICK, outline=INK)
    d.rectangle((4, 14, 39, 73), fill=DELFT, outline=INK)
    d.rectangle((1, 12, 42, 18), fill=DELFT_DARK, outline=INK)
    for y in range(20, 48, 9):
        for x in range(6, 38, 8):
            d.rectangle((x, y, x + 7, y + 8), outline=(200, 212, 226))
            d.rectangle((x + 3, y + 3, x + 4, y + 5), fill=DELFT_DARK)
    d.rectangle((11, 50, 32, 70), fill=INK)
    d.polygon([(13, 69), (16, 58), (20, 63), (23, 54), (27, 64), (30, 69)], fill=(232, 98, 44))
    d.polygon([(18, 69), (22, 61), (26, 69)], fill=CHEESE)
    return img


def long_table():
    img, d = canvas(92, 32)
    for x in (6, 80):
        d.rectangle((x, 16, x + 5, 31), fill=WOOD_DARK, outline=INK)
    d.rectangle((0, 8, 91, 22), fill=PLANK, outline=INK)
    d.line((1, 18, 90, 18), fill=WOOD)
    for x in (12, 34, 60, 76):
        d.rectangle((x, 4, x + 4, 11), fill=GOLD, outline=INK)
        d.line((x + 1, 4, x + 3, 4), fill=WHITE)
    d.rectangle((45, 0, 52, 12), fill=(70, 112, 186), outline=INK)
    d.line((46, 3, 51, 3), fill=WHITE)
    return img


def stool():
    img, d = canvas(12, 12)
    d.rectangle((2, 5, 3, 11), fill=INK)
    d.rectangle((8, 5, 9, 11), fill=INK)
    d.ellipse((0, 1, 11, 7), fill=WOOD, outline=INK)
    return img


def props():
    out = [[132, bar(), 20, 18], [100, stove(), 318, 14], [174, long_table(), 246, 16], [208, table(), 52, 10], [146, table(), 176, 10]]
    out += [[104, barrel(), 140, 8], [106, barrel(), 154, 8], [214, barrel(), 354, 8]]
    out += [[f, stool(), x, 0] for f, x in ((206, 40), (208, 88), (144, 164), (144, 212))]
    return out


def main():
    img = room()
    for foot, s, x, _solid in sorted(props(), key=lambda t: t[0]):
        img.alpha_composite(s, (x, foot - s.height))
    img.resize((W * 3, H * 3), Image.NEAREST).convert("RGB").save(ROOT / "art/concepts/dijkhaven_tavern.png")


if __name__ == "__main__":
    main()
