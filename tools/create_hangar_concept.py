"""Concept of the flagship's hangar, the first room of the boarding battle (step 2,
"hangar_won": three waves, everyone together).

In the game's 3/4 view and palette, built round the game's own sprites: the Republic's
soldiers (artichoke/objects/republic_soldier*.png, republic_guardsman.png), its battery
crews as the hangar crew, guardsmen as its officers (Misko is an Admin, not an officer), the Republic escort
ship (republic_warship_escort.png) for the hangar's 4 spare escorts (the wiki: "Its
hangar holds 4 spare escorts"), munitions crates, explosives and banners.

The room: the launch bay with its force field in the back wall, a crane rail over it,
four landing pads with the escorts on them, an open aisle down the middle for the fight,
the Republic's soldiers formed up and its crews at work. The boarders come in at the
bottom, where the two boarding ships' hooks have torn the hull open: the Lasta's
breach on the left (the Lastans), the Breecian warship's on the right (Malko, Stipki,
Bojko and the Breecian soldiers).

Writes art/concepts/hangar_concept.png (game size) and hangar_concept_x2.png.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "concepts"
OBJ = ROOT / "assets" / "art" / "artichoke" / "objects"

W, H = 600, 340
WALL_H = 74                       # the back wall's face, seen in 3/4

OUTLINE = (28, 23, 48)
NAVY = (44, 52, 92)
NAVY_L = (70, 82, 132)
NAVY_D = (30, 34, 64)
GOLD = (246, 200, 64)
GOLD_D = (178, 128, 34)
GOLD_L = (255, 226, 120)
WHITE = (246, 244, 236)
ICE = (150, 206, 236)
RED = (190, 60, 56)
RED_D = (122, 36, 34)
ORANGE = (232, 128, 52)
STEEL = (126, 134, 160)
STEEL_D = (90, 96, 124)
PLATE = (66, 74, 108)
PLATE_D = (58, 65, 96)
SEAM = (46, 52, 82)
SPACE = (14, 12, 26)


def load(name):
    return Image.open(OBJ / name).convert("RGBA")


SOLDIERS = [load("republic_soldier.png" if i == 1 else f"republic_soldier_{i}.png") for i in range(1, 8)]
CREW = [load("republic_battery_soldier.png" if i == 1 else f"republic_battery_soldier_{i}.png") for i in range(1, 8)]
GUARD = load("republic_guardsman.png")
ESCORT = load("republic_warship_escort.png")
CRATE = load("republic_munitions_crate.png")
TNT = load("republic_tnt_pile.png")
BANNER = load("republic_banner.png")


PADS = [(24, 92, 230, 182), (370, 92, 576, 182), (24, 204, 230, 294), (370, 204, 576, 294)]
# The two breaches the boarders come in by, at the bottom edge: (centre x, who).
BREACHES = {"lasta": 150, "breecia": 450}


def back_wall(img, d):
    d.rectangle((0, 0, W, WALL_H), fill=NAVY_D)
    for x in range(0, W, 40):                                        # ribs
        d.rectangle((x, 0, x + 3, WALL_H - 6), fill=NAVY)
        d.line((x, 0, x, WALL_H - 6), fill=NAVY_L)
    for x in range(20, W, 40):                                       # rivet rows
        for y in (14, 40):
            d.point((x, y), fill=NAVY_L)
    d.rectangle((0, WALL_H - 8, W, WALL_H - 5), fill=GOLD_D)          # gold trim
    d.line((0, WALL_H - 8, W, WALL_H - 8), fill=GOLD)
    d.rectangle((0, WALL_H - 4, W, WALL_H), fill=OUTLINE)
    # The launch bay: open to space behind a force field, hazard-striped frame.
    bx0, bx1, by0, by1 = 210, 390, 8, WALL_H - 9
    d.rectangle((bx0 - 6, by0 - 4, bx1 + 6, by1), fill=OUTLINE)
    for x in range(bx0 - 6, bx1 + 6, 8):
        d.polygon([(x, by0 - 4), (x + 4, by0 - 4), (x, by0)], fill=GOLD)
    d.rectangle((bx0 - 5, by0 - 3, bx0 - 1, by1), fill=GOLD)
    d.rectangle((bx1 + 1, by0 - 3, bx1 + 5, by1), fill=GOLD)
    for y in range(by0, by1, 6):
        d.line((bx0 - 5, y, bx0 - 1, y + 3), fill=OUTLINE)
        d.line((bx1 + 1, y, bx1 + 5, y + 3), fill=OUTLINE)
    d.rectangle((bx0, by0, bx1, by1), fill=SPACE)
    rnd = random.Random(3)
    for _ in range(40):
        d.point((rnd.randint(bx0, bx1), rnd.randint(by0, by1)), fill=rnd.choice((WHITE, ICE, NAVY_L)))
    d.ellipse((bx1 - 46, by0 + 10, bx1 - 22, by0 + 34), fill=(60, 96, 160))           # Phoenix
    d.arc((bx1 - 46, by0 + 10, bx1 - 22, by0 + 34), 200, 320, fill=ICE)
    d.ellipse((bx0 + 30, by0 + 20, bx0 + 38, by0 + 28), fill=ORANGE)                   # the battle
    d.point((bx0 + 34, by0 + 24), fill=GOLD_L)
    for y in range(by0 + 4, by1, 9):                                                    # force field
        d.line((bx0, y, bx1, y), fill=(52, 90, 120))
    # Banners and lamps on the wall either side.
    for x in (120, 160, 440, 480):
        img.alpha_composite(BANNER, (x, 14))
    for x in (40, 80, 520, 560):
        d.ellipse((x - 3, 24, x + 3, 30), fill=GOLD, outline=OUTLINE)
        d.point((x - 1, 26), fill=WHITE)
    # The crane rail along the top, a trolley and its hook over the first pad.
    d.rectangle((0, 2, W, 5), fill=STEEL_D, outline=OUTLINE)
    d.rectangle((96, 0, 112, 8), fill=GOLD_D, outline=OUTLINE)


def floor(d):
    for y in range(WALL_H, H, 16):
        for x in range(0, W, 16):
            d.rectangle((x, y, x + 15, y + 15), fill=PLATE if (x // 16 + y // 16) % 2 else PLATE_D, outline=SEAM)
            d.point((x + 2, y + 2), fill=STEEL_D)
            d.point((x + 13, y + 2), fill=STEEL_D)


def pad(d, x0, y0, x1, y1):
    """A landing pad: hazard-dashed edge and a big gold ring with a cross."""
    for x in range(x0, x1, 8):
        d.rectangle((x, y0, x + 3, y0 + 2), fill=GOLD)
        d.rectangle((x, y1 - 2, x + 3, y1), fill=GOLD)
    for y in range(y0, y1, 8):
        d.rectangle((x0, y, x0 + 2, y + 3), fill=GOLD)
        d.rectangle((x1 - 2, y, x1, y + 3), fill=GOLD)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    d.ellipse((cx - 30, cy - 18, cx + 30, cy + 18), outline=GOLD_D, width=2)
    d.line((cx - 8, cy, cx + 8, cy), fill=GOLD_D, width=2)
    d.line((cx, cy - 6, cx, cy + 6), fill=GOLD_D, width=2)


def aisle(d):
    """Gold chevrons down the middle, pointing to the launch bay."""
    for y in range(120, 300, 30):
        d.line((290, y + 8, 300, y), fill=GOLD_D, width=3)
        d.line((300, y, 310, y + 8), fill=GOLD_D, width=3)


def breach_hole(cx):
    """The outline of the hole a boarding ship's hooks tore in the bottom edge."""
    y = H - 1
    return [(cx - 54, y), (cx - 46, y - 18), (cx - 36, y - 13), (cx - 26, y - 30), (cx - 10, y - 22),
            (cx + 2, y - 36), (cx + 16, y - 21), (cx + 30, y - 29), (cx + 42, y - 12), (cx + 54, y)]


def breach(d, cx, label_colour):
    """The hull torn open at the bottom edge by a boarding ship's hooks, a gangway in."""
    y = H - 1
    pts = breach_hole(cx)
    d.polygon([(x, yy - 3) for x, yy in pts], fill=RED_D)                         # scorched rim
    d.polygon([(x, yy - 1) for x, yy in pts], fill=ORANGE)                        # hot torn edge
    d.polygon([(x, yy + 2) for x, yy in pts], fill=SPACE, outline=OUTLINE)
    rnd = random.Random(cx)
    for _ in range(10):                                                            # sparks
        i = rnd.randrange(1, len(pts) - 1)
        x, yy = pts[i]
        d.point((x + rnd.randint(-4, 4), yy - rnd.randint(4, 9)), fill=rnd.choice((GOLD_L, ORANGE, WHITE)))
    # The gangway up through it, and the two hook claws gripping the edge.
    d.rectangle((cx - 10, y - 18, cx + 10, y), fill=STEEL_D, outline=OUTLINE)
    for yy in range(y - 16, y, 4):
        d.line((cx - 9, yy, cx + 9, yy), fill=STEEL)
    for side in (-1, 1):
        hx = cx + side * 40
        d.line((hx, y, hx - side * 2, y - 26), fill=OUTLINE, width=4)
        d.line((hx, y, hx - side * 2, y - 26), fill=STEEL_D, width=2)
        d.arc((hx - 8, y - 34, hx + 8, y - 18), 180 if side < 0 else 0, 360 if side < 0 else 180, fill=OUTLINE, width=4)
        d.arc((hx - 7, y - 33, hx + 7, y - 19), 180 if side < 0 else 0, 360 if side < 0 else 180, fill=STEEL, width=2)
    d.rectangle((cx - 4, y - 6, cx + 4, y - 3), fill=label_colour, outline=OUTLINE)


def barrels(d, x, y):
    for i, c in enumerate((RED, NAVY_L, RED)):
        bx = x + i * 9
        d.rounded_rectangle((bx, y - 12, bx + 8, y), 2, fill=c, outline=OUTLINE)
        d.line((bx + 1, y - 7, bx + 7, y - 7), fill=OUTLINE)
        d.line((bx + 2, y - 11, bx + 2, y - 2), fill=tuple(min(255, v + 40) for v in c))


def hose(d, pts):
    d.line(pts, fill=OUTLINE, width=4, joint="curve")
    d.line(pts, fill=(52, 52, 64), width=2, joint="curve")


def ladder(d, x, y):
    d.polygon([(x, y), (x + 14, y), (x + 14, y - 22), (x + 4, y - 22)], fill=GOLD_D, outline=OUTLINE)
    for k in range(4):
        d.line((x + 2 + k, y - 4 - k * 5, x + 13, y - 4 - k * 5), fill=GOLD)


def cart(d, x, y):
    d.rectangle((x, y - 10, x + 22, y - 2), fill=GOLD_D, outline=OUTLINE)
    d.rectangle((x + 2, y - 14, x + 20, y - 10), fill=STEEL, outline=OUTLINE)
    for wx in (x + 4, x + 18):
        d.ellipse((wx - 3, y - 4, wx + 3, y + 2), fill=OUTLINE)


def backdrop():
    """The hangar without anyone or anything standing in it: floor, walls, pads, breaches."""
    img = Image.new("RGBA", (W, H), NAVY)
    d = ImageDraw.Draw(img)
    floor(d)
    back_wall(img, d)
    d = ImageDraw.Draw(img)
    # Side walls, thin in 3/4, gold-trimmed.
    for x0 in (0, W - 6):
        d.rectangle((x0, WALL_H, x0 + 5, H), fill=NAVY_D)
        d.line((x0 + (5 if x0 == 0 else 0), WALL_H, x0 + (5 if x0 == 0 else 0), H), fill=GOLD_D)
    for p in PADS:
        pad(d, *p)
    aisle(d)
    # The crane's cable and hook down to the first escort.
    d.line((104, 8, 104, 96), fill=OUTLINE, width=1)
    d.arc((99, 94, 109, 104), 0, 200, fill=STEEL, width=2)
    breach(d, BREACHES["lasta"], NAVY_L)       # the Lasta's hooks
    breach(d, BREACHES["breecia"], RED)        # the Breecian warship's hooks
    hose(d, [(8, 150), (30, 160), (52, 152), (70, 140)])
    hose(d, [(592, 260), (570, 250), (556, 262), (540, 252)])

    barrels(d, 8, 200)
    barrels(d, 562, 120)
    ladder(d, 196, 168)
    ladder(d, 540, 280)
    cart(d, 236, 172)
    cart(d, 340, 300)
    return img


# The hangar's flat things that block the way (the walk mask in build_flagship_world.py):
# the barrels, ladders and carts drawn into the backdrop. Boxes are (x0, y0, x1, y1).
FLAT_BLOCKS = [(8, 186, 36, 200), (562, 106, 590, 120), (196, 146, 210, 168), (540, 258, 554, 280),
               (236, 158, 258, 172), (340, 286, 362, 300)]


def props():
    """The upright things standing in the hangar, each (foot_y, x_left, sprite, block): the
    escorts on their pads, the crate stacks and the explosives. `block` is the box of
    floor under it that nobody can walk through."""
    out = []

    def place(sprite, x, foot_y, block_h):
        left = x - sprite.width // 2
        out.append((foot_y, left, sprite, (left + 4, foot_y - block_h, left + sprite.width - 4, foot_y)))

    for (x0, y0, x1, y1) in PADS:
        place(ESCORT, (x0 + x1) // 2, (y0 + y1) // 2 + 30, 22)
    for x, y in ((40, 120), (560, 230)):
        place(CRATE, x, y, 12)
    for x, y in ((250, 108), (350, 108), (250, 198)):
        place(CRATE, x, y, 12)
        place(CRATE, x + 6, y + 10, 12)
    place(TNT, 352, 210, 12)
    return out


def people():
    """The Republic's people as the concept shows them: (foot_y, x_left, sprite)."""
    rnd = random.Random(7)
    out = []

    def place(sprite, x, foot_y):
        out.append((foot_y, x - sprite.width // 2, sprite))

    # Soldiers: two blocks formed up in the aisle facing the breaches, and pickets.
    for row in range(3):
        for col in range(4):
            place(SOLDIERS[(row * 4 + col) % 7], 262 + col * 12 + (row % 2) * 3, 230 + row * 14)
    for row in range(2):
        for col in range(4):
            place(SOLDIERS[(row * 3 + col + 2) % 7], 292 + col * 12 + (row % 2) * 3, 150 + row * 14)
    place(GUARD, 240, 228)                                   # the sergeants
    place(GUARD, 286, 148)
    for x, y in ((120, 312), (178, 314), (420, 312), (482, 314), (84, 206), (520, 198)):
        place(SOLDIERS[rnd.randrange(7)], x, y)
    # Crews at work round the ships, and officers (guardsmen; Misko is an Admin, not an officer).
    for x, y in ((60, 186), (196, 184), (96, 296), (430, 186), (520, 296), (404, 296), (220, 300)):
        place(CREW[rnd.randrange(7)], x, y)
    place(GUARD, 330, 132)
    place(GUARD, 200, 112)
    return out


def build():
    """The concept picture: the backdrop with the props and the people on it."""
    img = backdrop()
    d = ImageDraw.Draw(img)
    things = [(f, x, s) for f, x, s, _ in props()] + people()
    for foot_y, x, sprite in sorted(things, key=lambda t: t[0]):
        d.ellipse((x + 2, foot_y - 2, x + sprite.width - 2, foot_y + 1), fill=SEAM)
        img.alpha_composite(sprite, (x, foot_y - sprite.height))
    return img.convert("RGB")


def main():
    img = build()
    img.save(OUT / "hangar_concept.png")
    img.resize((W * 2, H * 2), Image.NEAREST).save(OUT / "hangar_concept_x2.png")
    print(OUT / "hangar_concept_x2.png")


if __name__ == "__main__":
    main()
