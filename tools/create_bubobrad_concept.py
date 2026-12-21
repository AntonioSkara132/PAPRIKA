#!/usr/bin/python3
"""Concept sheet: BuboBrad, the Third Hacker Lord (docs/story/after_the_flagship.md).

A real pirate, inspired by Blackbeard ("Bug-beard": buba, bug + brada, beard): the huge
black beard, the pistols across his chest, a captain who fears nobody, not even the
Republic. He commands a swarm of locusts and is a Glitching Master. Three variants on the
game's 24 x 36 body (Dvornik's plain coat, recoloured from Republic navy to a pirate's
burgundy, with brass for gold), drawn as pixel grids like the approved Admins
(tools/create_sevina_admins_concept.py):

A. Captain: a black tricorn with brass trim, the beard spilling down his chest with
   locusts crawling in it, a bandolier of three pistols.
B. The Swarm: the captain with locusts lifting out of his beard like Blackbeard's smoke,
   and his glitch: a sickly green flicker along one side.
C. The Brute: a red bandana, a braided beard with brass beads, a gold hoop, a big locust
   riding on his shoulder, a boarding hook.

Writes art/concepts/bubobrad_concept.png and the sprites in art/concepts/bubobrad/.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import create_sevina_admins_concept as ad

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/bubobrad_concept.png"
SPRITES = ROOT / "art/concepts/bubobrad"

PAL = ad.PAL
PAL.update({
    "L": (112, 150, 58),    # locust
    "M": (70, 96, 38),      # locust shadow
    "Q": (176, 200, 92),    # locust highlight / wing
    "Z": (150, 236, 96),    # his glitch
    "F": (46, 20, 26),      # burgundy shadow
})
# The Republic coat becomes a pirate's: navy to burgundy, gold to brass.
RECOLOUR = {
    (44, 52, 92): (92, 34, 40),
    (30, 34, 64): (60, 22, 28),
    (70, 82, 132): (128, 52, 56),
    (246, 200, 64): (200, 150, 70),
    (178, 128, 34): (140, 98, 40),
    (255, 250, 222): (236, 206, 140),
}


def body():
    img = ad.coat(hands="sS")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a and (r, g, b) in RECOLOUR:
                px[x, y] = RECOLOUR[(r, g, b)] + (a,)
    return img


def rows(*lines):
    width = len(lines[0])
    assert all(len(r) == width for r in lines), lines
    return list(lines)


BEARD = rows(                    # x 6, y 11: brows, eyes, then the beard down the chest
    "..oxxxxxxo..",
    "..osesseso..",
    "..oxsSSsxo..",
    ".oxxxppxxxo.",
    ".oxxLxxxxxo.",
    ".oxxxxxQxxo.",
    "..oxxLxxxo..",
    "..oxxxxxxo..",
    "...oxxLxo...",
    "....oxxo....",
)


def bandolier(img):
    """A strap from the right shoulder to the left hip, three pistol butts on it."""
    d = ImageDraw.Draw(img)
    for i in range(10):
        d.point((16 - i, 21 + i), fill=PAL["D"] + (255,))
        d.point((15 - i, 21 + i), fill=PAL["d"] + (255,))
    for x, y in ((14, 23), (11, 26), (8, 29)):
        ad.put(img, x - 1, y - 1, ["oio", "oIo"])


def captain():
    img = body()
    ad.put(img, 6, 6, rows(
        "....oooo....",
        "..ooxxxxoo..",
        ".oxxxxxxxxo.",
        "oGxxxxxxxxGo",
        ".oooooooooo.",
    ))
    bandolier(img)
    ad.put(img, 6, 11, BEARD)
    return img


def swarm():
    img = captain()
    px = img.load()
    rnd = random.Random(7)
    # Locusts lift out of the beard like smoke.
    for x, y in ((5, 9), (4, 12), (17, 8), (18, 11), (6, 4), (16, 3), (3, 15), (19, 14), (11, 2), (20, 7)):
        px[x, y] = PAL[rnd.choice("LQM")] + (255,)
    for x, y in ((4, 9), (18, 8), (17, 4), (10, 1)):
        px[x, y] = PAL["M"] + (255,)
    # His glitch: a green flicker offset along his left side.
    for y in range(8, 34, 3):
        for x in range(img.width):
            if px[x, y][3]:
                if x - 1 >= 0 and not px[x - 1, y][3]:
                    px[x - 1, y] = PAL["Z"] + (255,)
                break
    return img


def brute():
    img = body()
    ad.put(img, 6, 7, rows(
        "...rrrrrr...",
        "..rrrrrrrrr.",
        "..oRRRRRRo.r",
        "..oxxxxxxo.R",
    ))
    ad.put(img, 6, 11, rows(
        "..osesseso..",
        ".goxsSSsxo..",
        ".oxxxppxxxo.",
        ".oxxLxxxxxo.",
        ".oxxxxxxxxo.",
        "..oxo..oxo..",
        "..oxo..oxo..",
        "..ogo..ogo..",
        "..........L.",
        "............",
    ))
    # A big locust on the right shoulder.
    ad.put(img, 15, 17, rows(
        ".QQ..",
        "oLLMo",
        ".oMo.",
    ))
    # A boarding hook in the left hand.
    ad.put(img, 3, 22, rows(
        ".ot.",
        "o..t",
        "...t",
        "..tT",
        "..oT",
        "...d",
        "...d",
    ))
    return img


FIGURES = (
    (captain, "A", "Captain", "tricorn, beard, pistols"),
    (swarm, "B", "The Swarm", "locusts from the beard, glitch"),
    (brute, "C", "The Brute", "bandana, braids, a locust friend"),
)

BG = (36, 40, 54)
FLOOR = (58, 64, 84)
TEXT = (236, 232, 222)
TEXT_D = (160, 164, 180)
GOLD = (246, 200, 64)
SCALE = 7
COL = 24 * SCALE + 30


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def in_the_fight(scale=4):
    """BuboBrad (A) in his locust cloud, as he would stand in a fight."""
    w, h = 90, 64
    scene = Image.new("RGBA", (w, h), FLOOR + (255,))
    d = ImageDraw.Draw(scene)
    for x in range(0, w, 8):
        d.line((x, 0, x, h), fill=(50, 56, 76, 255))
    rnd = random.Random(3)
    cloud = []
    for _ in range(140):
        cloud.append((rnd.gauss(45, 18), rnd.gauss(32, 11)))
    for x, y in cloud[:80]:
        d.point((x, y), fill=PAL[rnd.choice("LMQ")] + (255,))
    scene.alpha_composite(captain(), (33, 24))
    for x, y in cloud[80:]:
        if not (36 < x < 54 and 26 < y < 60):
            d.point((x, y), fill=PAL[rnd.choice("LQ")] + (255,))
    return scene.resize((w * scale, h * scale), Image.NEAREST)


def main():
    fight = in_the_fight()
    w = 40 + COL * len(FIGURES) + fight.width + 30
    h = 420
    img = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "BUBOBRAD, THE THIRD HACKER LORD", fill=TEXT, font=font(18))
    d.text((20, 38), "a pirate after Blackbeard; master of a locust swarm and of Glitching", fill=TEXT_D, font=font(13))
    floor = 330
    d.rectangle((0, floor, 40 + COL * len(FIGURES), floor + 12), fill=FLOOR)
    SPRITES.mkdir(parents=True, exist_ok=True)
    for i, (build, key, name, note) in enumerate(FIGURES):
        sprite = build()
        sprite.save(SPRITES / f"bubobrad_{key.lower()}.png")
        big = sprite.resize((24 * SCALE, 36 * SCALE), Image.NEAREST)
        x = 20 + i * COL + (COL - big.width) // 2
        img.paste(big, (x, floor + 6 - big.height), big)
        cx = 20 + i * COL + COL // 2
        for j, (txt, col, size) in enumerate(((key, GOLD, 15), (name, TEXT, 14), (note, TEXT_D, 12))):
            fnt = font(size)
            d.text((cx - d.textlength(txt, font=fnt) / 2, 350 + j * 20), txt, fill=col, font=fnt)
    fx = 40 + COL * len(FIGURES)
    img.paste(fight, (fx, 90), fight)
    d.text((fx, 70), "in a fight: the locust cloud", fill=TEXT_D, font=font(13))
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
