#!/usr/bin/env python3
"""The roof of the great silo after BugBeard's ship has fallen into it, for the last battle
(LastBattle, area "top" of tools/build_touch_world.py), and the pictures that belong to it: the
grain of wheat as big as a house, the hole it comes up through, and what BugBeard throws. The shapes
are those of the approved concept, art/concepts/bugbeard_fight_roof.png.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import create_touch_concept as tc  # noqa: E402
import create_touch_map as tm  # noqa: E402
import create_touch_quay as tq  # noqa: E402
from create_otpornik_concept import INK, canvas  # noqa: E402
from create_skamp_concept import shade  # noqa: E402

CX, CY = tm.ROOF_MIDDLE
WRECK = (642, 226)                          # the ship's middle; its head is at the left end
TILT = -12                                  # degrees; the tail lies lower than the head
POINTS = {
    "middle": (360, 300), "mc": (486, 312), "opto": (508, 296), "donat": (300, 306), "bugbeard": (258, 236),
    "crate_1": (262, 176), "crate_2": (430, 346), "crate_3": (244, 318), "crate_4": (446, 150), "wreck": (500, 262),
    "last_bugbeard": (222, 270), "last_donat": (272, 300), "last_mc": (486, 326), "last_opto": (508, 312), "grain": (360, 262),
}
WHEAT, WHEAT_L, WHEAT_D = (226, 178, 78), (250, 220, 134), (164, 116, 44)


def on_roof(angle, share):
    a = math.radians(angle)
    return CX + tm.ROOF_RIM[0] * share * math.cos(a), CY + tm.ROOF_RIM[1] * share * math.sin(a)


def brick(d, x, y, rng, size=1.0):
    c = rng.choice((tc.BRICK, tc.BRICK_D, shade(tc.BRICK, 14), (150, 146, 152)))
    w, h = 5 * size + rng.random() * 3, 3 * size + rng.random() * 2
    a = rng.random() * math.tau
    corner = lambda u, v: (x + u * w * math.cos(a) - v * h * math.sin(a), y + (u * w * math.sin(a) + v * h * math.cos(a)) * .8)
    d.polygon([corner(-1, -1), corner(1, -1), corner(1, 1), corner(-1, 1)], fill=c, outline=INK)


def broken_roof(below):
    rng = random.Random(21)
    img, walk, pieces = tm.silo_roof(below, broken=True)
    d = ImageDraw.Draw(img)
    w = ImageDraw.Draw(walk)
    # The gap in the east side: the floor's broken edge, and the dark of the silo under it.
    inner = [on_roof(a, .80 + rng.uniform(-.05, .05) + abs(a - 0) * .0022) for a in range(-34, 41, 5)]
    outer = [on_roof(a, 1.16) for a in range(40, -36, -5)]
    d.polygon(inner + outer, fill=(40, 28, 34), outline=INK)
    d.line(inner, fill=(120, 112, 116), width=4)
    d.line([(x + 4, y + 4) for x, y in inner], fill=(70, 56, 60), width=5)
    d.line(inner, fill=INK, width=1)
    w.polygon([(x - 8, y) for x, y in inner] + outer, fill=0)
    for a in (-30, -12, 8, 26, 36):                                  # cracks that run on into the floor
        x, y = on_roof(a, .8)
        points = [(x, y)]
        for _ in range(4):
            points.append((points[-1][0] - rng.randint(6, 16), points[-1][1] + rng.randint(-9, 9)))
        d.line(points, fill=(96, 86, 88), width=1)
    # The ship, up to its middle on the roof, with one broken leg over the wall.
    ship = Image.new("RGBA", (380, 200), (0, 0, 0, 0))
    ship.alpha_composite(tq.hull(), (25, 45))
    ship = ship.rotate(TILT, Image.NEAREST)
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    solid = Image.new("RGBA", ship.size, (24, 18, 34, 130))
    shadow.paste(solid, (WRECK[0] - 190 + 3, WRECK[1] - 100 + 13), ship.getchannel("A"))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(3)))
    layer, ld = canvas(*img.size)
    for hip, knee, foot in (((566, 176), (556, 118), (520, 122)), ((590, 286), (560, 346), (520, 352))):
        ld.line([hip, knee, foot], fill=INK, width=9)
        ld.line([hip, knee, foot], fill=tq.PLATE, width=5)
        ld.line([(x, y - 1) for x, y in (hip, knee, foot)], fill=tq.PLATE_L, width=1)
        ld.ellipse((knee[0] - 7, knee[1] - 7, knee[0] + 7, knee[1] + 7), fill=tq.BRASS, outline=INK, width=2)
        ld.polygon([(foot[0] - 12, foot[1] + 6), (foot[0] - 4, foot[1] - 7), (foot[0] + 8, foot[1] - 5), (foot[0] + 10, foot[1] + 6)], fill=tq.IRON, outline=INK)
        w.ellipse((foot[0] - 15, foot[1] - 8, foot[0] + 14, foot[1] + 10), fill=0)
        w.line([knee, foot], fill=0, width=12)
    img.alpha_composite(layer)
    img.paste(ship, (WRECK[0] - 190, WRECK[1] - 100), ship)
    block = Image.new("L", img.size, 0)
    block.paste(255, (WRECK[0] - 190, WRECK[1] - 100), ship.getchannel("A").filter(ImageFilter.MaxFilter(9)))
    walk.paste(0, (0, 0), block)
    d = ImageDraw.Draw(img)
    for _ in range(46):                                              # what was a wall lies about on the floor
        a = rng.uniform(-42, 48)
        x, y = on_roof(a, rng.uniform(.62, .92))
        if img.getpixel((int(x), int(y)))[:3] != INK and not block.getpixel((int(x), int(y))):
            brick(d, x, y, rng, rng.choice((.7, 1.0, 1.3)))
    for _ in range(500):                                             # flour and grain thrown about by the fall
        a, r = rng.uniform(-60, 60), .45 + rng.random() * .4
        x, y = on_roof(a, r)
        if not block.getpixel((int(x), int(y))):
            d.point((x, y), fill=rng.choice((WHEAT_L, WHEAT, WHEAT_D, (236, 230, 220))))
    return img, walk, pieces


def great_grain():
    """One grain of wheat as big as a house, standing on its end. 132 x 196; its foot is in the hole."""
    w, h = 132, 196
    img, d = canvas(w, h)
    edge = lambda y: 62 * (math.sin(math.pi * min(1, max(0, (y + 2) / (h + 3)))) ** .62)
    for y in range(1, h - 1):
        half = edge(y)
        for x in range(int(66 - half), int(66 + half) + 1):
            u = (x - 66) / max(1, half)
            light = -u * .6 - (y / h - .45) * .5
            c = WHEAT_L if light > .42 else shade(WHEAT, 10) if light > .12 else WHEAT if light > -.22 else shade(WHEAT, -26) if light > -.5 else WHEAT_D
            d.point((x, y), fill=c)
    outline = [(66 - edge(y), y) for y in range(0, h)] + [(66 + edge(y), y) for y in range(h - 1, -1, -1)]
    d.line(outline + outline[:1], fill=INK, width=3)
    crease = [(66 + 3 * math.sin(y / 24), y) for y in range(16, h - 6)]
    d.line([(x + 4, y) for x, y in crease], fill=WHEAT_L, width=2)
    d.line(crease, fill=(112, 74, 30), width=5)
    d.line([(x - 1, y) for x, y in crease], fill=INK, width=1)
    rng = random.Random(3)
    for _ in range(60):                                              # fine lines along the skin
        x, y = rng.randint(14, 118), rng.randint(20, h - 30)
        if abs(x - 66) < edge(y) - 8 and abs(x - 66) > 9:
            d.line((x, y, x + (1 if x > 66 else -1), y + rng.randint(5, 14)), fill=shade(WHEAT, rng.choice((-30, -18, 22))))
    for i in range(15):                                              # the tuft of hair a grain has at the top
        x = 52 + i * 2
        d.line((x, 8, x + rng.randint(-3, 3) + (i - 7) // 2, rng.randint(0, 3)), fill=WHEAT_D)
    return img


def grain_hole():
    """The hole round the shaft and the pieces of roof it throws up. `back` lies under the grain and
    `front` over its foot. Both 236 x 150."""
    rng = random.Random(14)
    back, d = canvas(236, 150)
    ring = []
    for i in range(26):
        a = i / 26 * math.tau
        r = 1 + rng.uniform(-.1, .12)
        ring.append((118 + 92 * r * math.cos(a), 72 + 54 * r * math.sin(a)))
    d.polygon(ring, fill=(34, 24, 32), outline=INK)
    d.polygon([(118 + (x - 118) * .86, 72 + (y - 72) * .82 + 7) for x, y in ring], fill=(22, 16, 26))
    front, f = canvas(236, 150)
    for i, (x, y) in enumerate(ring):
        for layer in (d, f) if y > 78 else (d,):
            size = rng.randint(7, 13)
            tip = (x + (x - 118) * .1 + rng.randint(-4, 4), y - rng.randint(8, 20))
            layer.polygon([(x - size, y + 5), tip, (x + size, y + 4), (x + size - 4, y + 9), (x - size + 3, y + 9)],
                          fill=rng.choice(((178, 170, 164), (160, 152, 148), tc.BRICK)), outline=INK)
        for _ in range(2):
            brick(f if y > 78 else d, x + rng.randint(-14, 14), y + rng.randint(-2, 12), rng)
    return back, front


def nail():
    img, d = canvas(48, 48)
    d.polygon([(10, 12), (14, 8), (42, 37), (44, 44), (37, 42)], fill=(120, 118, 130), outline=INK)
    d.line((14, 11, 39, 37), fill=(196, 196, 206), width=2)
    d.polygon([(3, 14), (15, 2), (20, 6), (8, 19)], fill=(150, 146, 156), outline=INK)
    d.line((6, 14, 15, 5), fill=(214, 214, 222), width=2)
    return img


def coin():
    img, d = canvas(48, 48)
    d.ellipse((3, 2, 45, 46), fill=(150, 108, 40), outline=INK, width=2)
    d.ellipse((3, 2, 42, 44), fill=tc.GOLD, outline=INK, width=2)
    d.ellipse((9, 8, 36, 38), outline=(166, 122, 44), width=2)
    d.arc((6, 5, 39, 41), 150, 260, fill=(255, 240, 170), width=2)
    d.rectangle((20, 14, 25, 32), fill=(166, 122, 44))
    d.line((20, 14, 20, 32), fill=INK)
    return img


def mug():
    """Donat's old mug. It has no handle."""
    img, d = canvas(48, 48)
    d.polygon([(8, 10), (40, 10), (37, 42), (32, 46), (16, 46), (11, 42)], fill=(176, 192, 206), outline=INK)
    d.polygon([(11, 14), (17, 14), (18, 43), (14, 41)], fill=(222, 232, 240))
    d.polygon([(32, 14), (38, 14), (35, 41), (31, 44)], fill=(126, 142, 160))
    d.ellipse((8, 4, 40, 16), fill=(206, 218, 228), outline=INK, width=2)
    d.ellipse((13, 7, 35, 14), fill=(74, 52, 44))
    d.ellipse((20, 24, 29, 30), fill=(96, 140, 60), outline=INK)
    for y in (22, 34):                                               # where the handle was
        d.rectangle((37, y, 40, y + 4), fill=(236, 232, 224), outline=INK)
    return img


def small_art():
    back, front = grain_hole()
    return {"great_grain": great_grain(), "grain_hole": back, "grain_hole_front": front, "thrown_nail": nail(), "thrown_coin": coin(), "thrown_mug": mug()}


if __name__ == "__main__":                                          # a look at everything: /tmp/touch_top.png
    roof, open_floor, things = broken_roof(Image.new("RGBA", (tm.ROOF_W, tm.ROOF_H), (120, 140, 110, 255)))
    for foot_y, x, s in sorted(things, key=lambda t: t[0]):
        roof.alpha_composite(s, (max(0, x), foot_y - s.height))
    view = Image.new("RGBA", (tm.ROOF_W * 2, tm.ROOF_H + 220), (90, 84, 100, 255))
    view.alpha_composite(roof)
    tint = Image.new("RGBA", roof.size, (60, 200, 90, 110))
    marked = roof.copy()
    marked.paste(Image.alpha_composite(roof, tint), (0, 0), open_floor)
    md = ImageDraw.Draw(marked)
    for name, (x, y) in POINTS.items():
        md.ellipse((x - 2, y - 2, x + 2, y + 2), fill=(255, 0, 0))
        md.text((x + 4, y - 5), name, fill=(40, 0, 60))
    view.alpha_composite(marked, (tm.ROOF_W, 0))
    x = 8
    for name, s in small_art().items():
        view.alpha_composite(s, (x, tm.ROOF_H + 10))
        x += s.width + 14
    view.convert("RGB").save("/tmp/touch_top.png")
