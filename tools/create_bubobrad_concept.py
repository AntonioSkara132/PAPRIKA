#!/usr/bin/python3
"""Concept sheet: BuboBrad, the Third Hacker Lord (docs/story/after_the_flagship.md).

A real pirate after Blackbeard ("Bug-beard": buba, bug + brada, beard), a hacker who lives
to raid and fight and fears nobody; he commands a swarm of locusts and is a Glitching
Master. Version 2, after the author's reference for the look (a cartoon pirate captain):
a big bulky man on a bigger boss body (26 x 38, over the usual 24 x 36), a huge battered
tricorn with a notched brim, an eyepatch and one wild eye, a shouting mouth with a gold
tooth, a massive black beard in three braids with gold rings, a cutlass; where a pirate
would have a parrot, a giant locust rides on his shoulder. His own colours: black beard,
charcoal hat, burgundy coat with brass.

A. The Captain: the locust on his shoulder. His usual look (the author).
B. The Swarm: locusts pouring off the beard and the hat like smoke, and his glitch, a
   sickly green flicker down one side. What he looks like while he makes a move (the
   author): the warning that a power is coming, as Sevina's casting pose is hers.

Writes art/concepts/bubobrad_concept.png and the sprites in art/concepts/bubobrad/.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/bubobrad_concept.png"
SPRITES = ROOT / "art/concepts/bubobrad"
W, H = 28, 40          # the canvas the grids are drawn on
## The author asked for him a little smaller: one column out on each side and two
## rows out of the middle, where nothing is lost, leaves him 26 x 38.
DROP_COLS = (2, 25)
DROP_ROWS = (3, 19)
SW, SH = W - len(DROP_COLS), H - len(DROP_ROWS)

PAL = {
    "o": (28, 23, 48),       # outline
    "H": (62, 62, 74),       # hat
    "J": (40, 40, 52),       # hat shadow
    "j": (96, 96, 110),      # hat highlight
    "x": (24, 20, 26),       # beard
    "X": (62, 56, 72),       # beard highlight
    "s": (234, 190, 156),    # skin
    "S": (206, 156, 122),    # skin shade
    "w": (246, 244, 236),    # white
    "e": (28, 23, 48),       # pupil
    "p": (150, 50, 48),      # mouth
    "g": (246, 200, 64),     # gold
    "G": (178, 128, 34),     # gold shadow
    "U": (92, 34, 40),       # coat
    "u": (128, 52, 56),      # coat light
    "F": (60, 22, 28),       # coat shadow
    "d": (110, 70, 42),      # leather
    "t": (214, 220, 230),    # steel
    "T": (130, 138, 152),    # steel shadow
    "L": (112, 150, 58),     # locust
    "M": (70, 96, 38),       # locust shadow
    "Q": (176, 200, 92),     # locust wing
    "Z": (150, 236, 96),     # his glitch
}


def put(img, x, y, rows):
    px = img.load()
    width = len(rows[0])
    for j, row in enumerate(rows):
        assert len(row) == width, (y + j, row)
        for i, ch in enumerate(row):
            if ch in ". ":
                continue
            X, Y = x + i, y + j
            if 0 <= X < img.width and 0 <= Y < img.height:
                px[X, Y] = PAL[ch] + (255,)


HAT = [                                   # y 0: the battered tricorn, notched brim
    "......oo....oooo....oo......",
    ".....oHHo..oHHHHo..oHHo.....",
    "....oHHjHooHHjjHHooHjHHo....",
    "...oHHjjHHHHHHHHHHHHHjjHHo..",
    "..oHHHHHHHHHHHHHHHHHHHHHHHo.",
    ".oHHHHHHHHHHHLLHHHHHHHHHHHHo",
    "oJHHHHHHHHHHMQQMHHHHHHHHHHJo",
    "oJJHHHHHHHHHHHHHHHHHHHHHHJJo",
    ".oJJJJooooooooooooooooJJJJo.",
    "..oo...oxxxxxxxxxxxxo...oo..",
]
FACE = [                                  # y 10: eyepatch, wild eye, shouting gold tooth
    ".......oxooosssssssxxo......",
    ".......oxoooswwesSsxxo......",
    ".......oxxssSSSSSssxxo......",
    "......oxxxxpwgwwpxxxxxo.....",
    ".....oxxxxxpppppppxxxxxo....",
]
BEARD = [                                 # y 15: the beard over the chest, three braids
    "....oxxxxxxxxxxxxxxxxxxxo...",
    "...oxxXxxxLxxxxxxxxQxxxxxo..",
    "...oxxxxxxxxxxxXxxxxxxxxxo..",
    "...oxxxxxLxxxxxxxxxxxXxxxo..",
    "....oxxxxxxxxxxxxxxxxxxxo...",
    ".....oxxxxxxxxxxxxxxxxxo....",
    "......oxxo...oxxo...oxxo....",
    "......oggo...oggo...oggo....",
    "......oxxo...oxxo...oxxo....",
    ".......oo.....oo.....oo.....",
]
LOCUST = [                                # the giant locust on his shoulder
    "..QQ..",
    ".QQoL.",
    "oLLLLo",
    "oMLMMo",
    ".o.o..",
]


def body(img):
    d = ImageDraw.Draw(img)
    c = lambda k: PAL[k] + (255,)
    d.polygon([(4, 14), (23, 14), (26, 30), (23, 36), (4, 36), (1, 30)], fill=c("U"), outline=c("o"))
    d.line((3, 18, 3, 33), fill=c("u"))
    d.line((24, 18, 24, 33), fill=c("F"))
    d.rectangle((3, 30, 24, 31), fill=c("d"), outline=c("o"))
    d.rectangle((12, 30, 15, 31), fill=c("g"))
    for y in (26, 33):
        d.point((13, y), fill=c("g"))
        d.point((14, y), fill=c("G"))
    d.rectangle((0, 17, 3, 29), fill=c("U"), outline=c("o"))       # left arm
    d.rectangle((0, 29, 3, 31), fill=c("s"), outline=c("o"))
    d.rectangle((24, 17, 27, 27), fill=c("U"), outline=c("o"))     # right arm
    d.rectangle((24, 27, 27, 29), fill=c("s"), outline=c("o"))
    # The cutlass, raised in the right hand.
    for i, (x, y) in enumerate(((26, 26), (26, 25), (27, 24), (27, 23), (27, 22), (27, 21), (26, 20), (26, 19))):
        d.point((x, y), fill=c("t") if i % 3 else c("T"))
    d.rectangle((24, 26, 27, 26), fill=c("g"))
    for x0 in (6, 16):                                              # boots
        d.rectangle((x0, 36, x0 + 5, 39), fill=c("J"), outline=c("o"))
        d.line((x0 + 1, 37, x0 + 4, 37), fill=c("H"))


def shrink(img):
    """Drops DROP_COLS and DROP_ROWS: the sprite at SW x SH."""
    out = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    src, dst = img.load(), out.load()
    xs = [x for x in range(W) if x not in DROP_COLS]
    ys = [y for y in range(H) if y not in DROP_ROWS]
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            dst[i, j] = src[x, y]
    return out


def captain():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    body(img)
    put(img, 0, 15, BEARD)
    put(img, 0, 10, FACE)
    put(img, 0, 0, HAT)
    put(img, 0, 11, LOCUST)
    return shrink(img)


def swarm():
    img = captain()
    px = img.load()
    rnd = random.Random(5)
    for x, y in ((3, 22), (1, 25), (26, 15), (25, 12), (2, 9), (26, 6), (14, 0), (9, 1), (19, 1), (1, 14), (27, 11), (0, 20)):
        if x < SW and y < SH and not px[x, y][3]:
            px[x, y] = PAL[rnd.choice("LQM")] + (255,)
    for y in range(4, SH - 2, 3):                                   # his glitch
        for x in range(SW):
            if px[x, y][3]:
                if x > 0 and not px[x - 1, y][3]:
                    px[x - 1, y] = PAL["Z"] + (255,)
                break
    return img


FIGURES = (
    (captain, "A", "The Captain", "his usual look"),
    (swarm, "B", "The Swarm", "while he makes a move"),
)
BG = (36, 40, 54)
FLOOR = (58, 64, 84)
TEXT = (236, 232, 222)
TEXT_D = (160, 164, 180)
GOLD = (246, 200, 64)
SCALE = 7
COL = SW * SCALE + 50


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def with_scale_ref():
    """BuboBrad beside the MC and Sevina at game size, so his bulk shows."""
    w, h = 90, 46
    scene = Image.new("RGBA", (w, h), FLOOR + (255,))
    for art, x in (("assets/art/player_plain.png", 8), ("assets/art/republic/sevina.png", 30)):
        sprite = Image.open(ROOT / art).convert("RGBA")
        scene.alpha_composite(sprite, (x, h - 3 - sprite.height))
    scene.alpha_composite(captain(), (58, h - 3 - SH))
    return scene.resize((w * 4, h * 4), Image.NEAREST)


def main():
    ref = with_scale_ref()
    width = 40 + COL * len(FIGURES) + ref.width + 20
    img = Image.new("RGB", (width, 440), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "BUBOBRAD, THE THIRD HACKER LORD  (v3)", fill=TEXT, font=font(18))
    d.text((20, 38), "a bulky pirate captain: battered tricorn, eyepatch, gold tooth, braided beard, cutlass, a locust for a parrot",
           fill=TEXT_D, font=font(13))
    floor = 350
    d.rectangle((0, floor, 40 + COL * len(FIGURES), floor + 12), fill=FLOOR)
    SPRITES.mkdir(parents=True, exist_ok=True)
    for old in SPRITES.glob("*.png"):
        old.unlink()
    for i, (build, key, name, note) in enumerate(FIGURES):
        sprite = build()
        sprite.save(SPRITES / f"bubobrad_{key.lower()}.png")
        big = sprite.resize((SW * SCALE, SH * SCALE), Image.NEAREST)
        x = 20 + i * COL + (COL - big.width) // 2
        img.paste(big, (x, floor + 6 - big.height), big)
        cx = 20 + i * COL + COL // 2
        for j, (txt, col, size) in enumerate(((key, GOLD, 15), (name, TEXT, 14), (note, TEXT_D, 12))):
            fnt = font(size)
            d.text((cx - d.textlength(txt, font=fnt) / 2, 368 + j * 20), txt, fill=col, font=fnt)
    fx = 40 + COL * len(FIGURES)
    d.text((fx, 120), "at game size, beside the MC and Sevina", fill=TEXT_D, font=font(13))
    img.paste(ref, (fx, 140), ref)
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
