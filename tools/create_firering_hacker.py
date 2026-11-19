#!/usr/bin/python3
"""In-game sprite for the Fire Ring hacker, one of Julius's people, who fights the player alone in
the yard inside the palace gate of Pajser on Ambar.

This is option C ("Chimney Hat") from art/concepts/firering_concept.png, drawn pixel for pixel as
on that sheet: a brick chimney stovepipe hat with smoke and an ember at the top, a khaki tracksuit
with orange ember dots, flame tattoos on both forearms, oven mitts, a gold rope chain with a lump
of glowing coal, and white sneakers with flame decals.

Like the other single-image hackers (smokva/hackers/parrot_luster.png) it is the 16x24 player
body recoloured on a 24x36 transparent canvas, the body at (4, 12), so the hat can stick out above.

Deterministic, no randomness. Run with /usr/bin/python3.
Writes assets/art/ambar/firering_hacker.png.
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar/firering_hacker.png"

W, H = 24, 36
OX, OY = 4, 12  # where the 16x24 body sits on the canvas
PLAIN = {"hair": (91, 57, 44), "outline": (28, 23, 48), "skin": (220, 167, 120), "shirt": (78, 131, 207),
         "trousers": (65, 57, 71)}
OUTLINE = PLAIN["outline"]
WHITE = (246, 244, 236)
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
FIRE_RED = (214, 52, 34)
FIRE_ORANGE = (246, 128, 36)

KHAKI = (138, 128, 82)
SKIN = (150, 98, 66)
HAIR = (30, 24, 26)
MITT = (214, 70, 60)
SOLE = (70, 60, 60)
COAL = (60, 40, 40)
BRICK = (176, 74, 52)
MORTAR = (214, 196, 170)
BRIM = (120, 64, 48)
CAP = (110, 104, 100)
SMOKE_LIGHT = (190, 186, 190)
SMOKE_DARK = (150, 146, 150)


class Fig:
    """A 24x36 canvas; drawing calls take body coordinates (the 16x24 sprite)."""

    def __init__(self, skin, hair, shirt, trousers, dots=None, dot_every=3):
        src = Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")
        px = src.load()
        swap = {PLAIN["skin"]: skin, PLAIN["hair"]: hair, PLAIN["shirt"]: shirt, PLAIN["trousers"]: trousers}
        for y in range(src.height):
            for x in range(src.width):
                c = px[x, y]
                if not c[3]:
                    continue
                new = swap.get(c[:3])
                if c[:3] == PLAIN["shirt"] and dots and y % 2 == 0 and (x + y // 2) % dot_every == 0:
                    new = dots
                if new:
                    px[x, y] = new + (255,)
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.img.alpha_composite(src, (OX, OY))
        self.d = ImageDraw.Draw(self.img)

    def pt(self, x, y, c):
        self.d.point((x + OX, y + OY), fill=c)

    def box(self, x0, y0, x1, y1, fill, outline=None):
        self.d.rectangle((x0 + OX, y0 + OY, x1 + OX, y1 + OY), fill=fill, outline=outline)

    def line(self, x0, y0, x1, y1, c):
        self.d.line((x0 + OX, y0 + OY, x1 + OX, y1 + OY), fill=c)

    def sneakers(self, color, sole, wide=1):
        self.box(4 - wide, 21, 7, 23, color, OUTLINE)
        self.box(8, 21, 11 + wide, 23, color, OUTLINE)
        self.line(4 - wide, 23, 7, 23, sole)
        self.line(8, 23, 11 + wide, 23, sole)

    def chain(self, y, x0=5, x1=10, drop=2):
        """A gold chain hanging from the shoulders in a V; returns where the pendant hangs."""
        mid = (x0 + x1) / 2
        for x in range(x0, x1 + 1):
            dy = round(drop * (1 - abs(x - mid) / (mid - x0 + 0.01)))
            self.pt(x, y + dy, GOLD if x % 2 else GOLD_DARK)
        return round(mid), y + drop + 1


def draw():
    f = Fig(skin=SKIN, hair=HAIR, shirt=KHAKI, dots=FIRE_ORANGE, dot_every=3, trousers=KHAKI)
    # tracksuit trousers with ember dots
    f.box(4, 16, 11, 21, KHAKI, OUTLINE)
    f.line(8, 17, 8, 21, OUTLINE)
    for x, y in ((5, 17), (10, 19), (6, 20)):
        f.pt(x, y, FIRE_ORANGE)
    # white sneakers with flame decals
    f.sneakers(WHITE, SOLE, wide=1)
    f.pt(4, 22, FIRE_RED)
    f.pt(5, 22, FIRE_ORANGE)
    f.pt(10, 22, FIRE_RED)
    f.pt(11, 22, FIRE_ORANGE)
    # flame tattoos on both forearms, oven mitts on the hands
    for x in (3, 12):
        f.pt(x, 12, FIRE_ORANGE)
        f.pt(x, 13, FIRE_RED)
    f.box(3, 14, 4, 15, MITT, OUTLINE)
    f.box(11, 14, 12, 15, MITT, OUTLINE)
    # half-closed sleepy eyes
    f.line(7, 6, 9, 6, OUTLINE)
    # thick gold rope chain (two strands) with a glowing coal
    x, y = f.chain(10, drop=3)
    f.chain(11, drop=3)
    f.box(x - 1, y + 1, x + 1, y + 2, COAL, OUTLINE)
    f.pt(x, y + 1, FIRE_ORANGE)
    # the chimney hat: brim, brick courses, a stone cap on top
    f.box(4, 1, 11, 3, BRIM, OUTLINE)
    f.box(5, -8, 10, 0, BRICK, OUTLINE)
    for j, row in enumerate(range(-7, 0, 2)):
        f.line(6, row, 9, row, MORTAR)
        f.pt(7 + (j % 2), row + 1, MORTAR)
    f.box(4, -10, 11, -9, CAP, OUTLINE)
    # smoke out of the top (the canvas cuts it off above body row -12) and an ember in it
    smoke = [(7, -11), (8, -12), (8, -13), (9, -14), (10, -14), (10, -15), (11, -16), (6, -12)]
    for i, (sx, sy) in enumerate(smoke):
        f.pt(sx, sy, SMOKE_DARK if i % 2 else SMOKE_LIGHT)
    f.pt(6, -11, FIRE_ORANGE)
    return f.img


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    draw().save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
