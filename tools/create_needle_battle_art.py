"""The Needle seen from above, for the space battle (scripts/ship_battle/needle_escape.gd).

It is the Needle of the landing pads (assets/art/phoenix/needle.png) turned to a top view, in
that sprite's colours: a long black hull with a red stripe down its spine, the white canopy,
the two swept tail fins, which the side view shows above and below, here to either side, and
the orange engine at the tail. The two short barrels at the front are its nose cannons. The
nose points right, as every ship in a ship battle does. Run with /usr/bin/python3.
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ship_battle/needle.png"
W, H = 60, 28
MID = 14

HULL = (28, 23, 48, 255)
EDGE = (34, 28, 40, 255)
LIGHT = (54, 46, 64, 255)
FIN = (44, 38, 58, 255)
RED = (196, 40, 44, 255)
CREAM = (238, 230, 218, 255)
ENGINE = (255, 124, 28, 255)
ENGINE_CORE = (255, 214, 140, 255)
BARREL = (96, 90, 110, 255)


def half_width(x: int) -> float:
    """How far the hull reaches either side of the spine at column x."""
    if x < 6 or x > 58:
        return -1
    if x < 12:
        return 3
    if x <= 42:
        return 4
    return 4 * (58 - x) / 16


def main() -> None:
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    # Swept tail fins, drawn first so the hull covers their roots.
    for side in (-1, 1):
        draw.polygon([(12, MID + side * 3), (22, MID + side * 3), (11, MID + side * 13), (7, MID + side * 13)], fill=FIN, outline=EDGE)
        draw.line([(13, MID + side * 4), (9, MID + side * 12)], fill=LIGHT)
    # The hull.
    for x in range(W):
        hw = half_width(x)
        if hw < 0:
            continue
        top = round(MID - hw)
        bottom = round(MID + hw)
        draw.line([(x, top), (x, bottom)], fill=HULL)
        image.putpixel((x, top), LIGHT)
        image.putpixel((x, bottom), EDGE)
    # Plate seams across the hull.
    for x in range(16, 44, 5):
        draw.line([(x, MID - 3), (x, MID - 2)], fill=EDGE)
        draw.line([(x, MID + 2), (x, MID + 3)], fill=EDGE)
    # The red stripe down the spine, broken by the canopy, with its pale highlight.
    draw.line([(9, MID), (28, MID)], fill=RED)
    draw.line([(42, MID), (52, MID)], fill=RED)
    for x0, x1 in ((13, 15), (23, 25), (45, 47)):
        draw.line([(x0, MID), (x1, MID)], fill=CREAM)
    # The canopy, with its dark window toward the nose.
    draw.ellipse([29, MID - 3, 41, MID + 3], fill=CREAM)
    draw.rectangle([35, MID - 1, 39, MID + 1], fill=LIGHT)
    # Nose cannons either side of the hull's front.
    for side in (-1, 1):
        y = MID + side * 5
        draw.rectangle([40, y - 1 if side < 0 else y, 44, y if side < 0 else y + 1], fill=LIGHT)
        draw.line([(44, y), (51, y)], fill=BARREL)
        image.putpixel((51, y), EDGE)
    # The engine at the tail.
    draw.rectangle([2, MID - 2, 5, MID + 2], fill=ENGINE)
    draw.rectangle([4, MID - 1, 5, MID + 1], fill=ENGINE_CORE)
    image.save(OUT)
    print(f"wrote {OUT.relative_to(ROOT)} {W}x{H}")


if __name__ == "__main__":
    main()
