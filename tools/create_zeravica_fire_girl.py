#!/usr/bin/python3
"""Makes Žeravica's Fire Girl art (assets/art/bugbeard/zeravica_fire_girl.png) from zeravica.png:
her hair turns to green flame that spills out under the hat and rises above it, the fire in her
hand turns green, and the rest of her is lit a little green."""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/art/bugbeard/zeravica.png"
OUT = ROOT / "assets/art/bugbeard/zeravica_fire_girl.png"

OUTLINE = (28, 23, 48)
DEEP = (24, 120, 52)
MID = (60, 210, 80)
BRIGHT = (140, 255, 110)
CORE = (236, 255, 190)
HAIR = (200, 70, 30)
# Orange and yellow of the fire in her hand (right of x 15, above row 26; the belt is the same yellow).
HAND_FIRE = {(250, 150, 40): MID, (252, 222, 90): BRIGHT}
# Face and body pixels that keep their colour, only lit green.
LIGHT = (90, 255, 110)

# Flame hair painted over the sprite: x, y, colour. Under the hat brim on both sides of the
# face, down to the shoulders, and tongues of flame above the hat.
FLAMES = [
    # left side of the face
    (6, 17, MID), (7, 17, BRIGHT), (6, 18, BRIGHT), (7, 18, MID), (6, 19, MID), (7, 19, CORE),
    (6, 20, BRIGHT), (7, 20, MID), (7, 21, BRIGHT), (6, 21, DEEP),
    # right side of the face
    (14, 18, MID), (15, 18, BRIGHT), (16, 18, MID), (14, 19, CORE), (15, 19, BRIGHT), (16, 19, DEEP),
    (14, 20, BRIGHT), (15, 20, MID), (15, 21, BRIGHT), (16, 20, DEEP), (16, 17, DEEP),
    # above the hat
    (8, 11, DEEP), (9, 11, MID), (10, 11, BRIGHT), (11, 11, CORE), (12, 11, BRIGHT), (13, 11, MID), (14, 11, DEEP),
    (9, 10, DEEP), (10, 10, MID), (11, 10, BRIGHT), (12, 10, MID), (14, 10, MID),
    (10, 9, MID), (11, 9, BRIGHT), (14, 9, DEEP), (8, 10, MID),
    (11, 8, MID), (10, 7, DEEP), (15, 8, DEEP), (7, 9, DEEP),
    # licking up past the brim
    (5, 15, DEEP), (6, 15, MID), (6, 16, BRIGHT), (17, 16, MID), (16, 15, DEEP), (17, 15, DEEP),
]


def lit(color: tuple, share: float) -> tuple:
    return tuple(round(c * (1 - share) + l * share) for c, l in zip(color, LIGHT))


def main() -> None:
    image = Image.open(SOURCE).convert("RGBA")
    pixels = image.load()
    width, height = image.size
    for y in range(height):
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            rgb = (r, g, b)
            if rgb == HAIR:
                pixels[x, y] = BRIGHT + (255,)
            elif rgb in HAND_FIRE and x >= 15 and y < 26:
                pixels[x, y] = HAND_FIRE[rgb] + (255,)
            elif rgb != OUTLINE:
                pixels[x, y] = lit(rgb, 0.1) + (a,)
    for x, y, color in FLAMES:
        pixels[x, y] = color + (255,)
    image.save(OUT)


if __name__ == "__main__":
    main()
