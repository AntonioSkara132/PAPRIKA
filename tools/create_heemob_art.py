#!/usr/bin/python3
"""Game art of the HeeMob chapter (HeemobChapter, HeemobBattle, HeemobBoss), from the approved
sheet (create_heemob_concept.py): HeeMob and her poses, the wreck beside the escort, her ship for
the ship battle, her hat, the letter, and the stage of her ship for the map (area "stage",
build_dijkhaven_world.py). Writes assets/art/dijkhaven/heemob/ and assets/art/ship_battle/.
"""
import random

from PIL import Image, ImageDraw

import create_heemob_concept as c
from create_hacker_designs import OUTLINE, GOLD, WHITE, RED, box, line, pt

OUT = c.ROOT / "assets/art/dijkhaven/heemob"
# the stage: the record's middle and half axes in the area's pixels; HeemobStage has the same numbers
W, H = 640, 360
CX, CY, RX, RY = 292, 184, 196, 126
INNER = 0.62                                   # where the inner slices end
LABEL = 0.27                                   # the red label in the middle, always safe


def bare_head(img):
    """Without the hat: what is above the hairline goes, and her hair closes over the top."""
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 23, 15), fill=(0, 0, 0, 0))
    box(d, 5, 1, 10, 3, c.HAIR, OUTLINE)
    line(d, 4, 3, 11, 3, c.HAIR)
    pt(d, 7, 1, c.HAIR_L)
    pt(d, 8, 2, c.HAIR_L)
    return img


def lean(her):
    """Bent back from the ankles, the shoes flat on the floor."""
    big = Image.new("RGBA", (60, 40), (0, 0, 0, 0))
    feet = her.crop((0, 33, 24, 36))
    top = her.crop((0, 0, 24, 33))
    layer = Image.new("RGBA", (90, 90), (0, 0, 0, 0))
    layer.alpha_composite(top, (33, 12))
    layer = layer.rotate(-48, Image.NEAREST, center=(45, 45))
    big.alpha_composite(layer.crop((27, 8, 87, 45)), (0, 0))
    big.alpha_composite(feet, (6, 37))
    return big


def glove_out(her):
    """The arm with the glove straight out to the right."""
    img = Image.new("RGBA", (36, 36), (0, 0, 0, 0))
    img.alpha_composite(her, (6, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((20, 24, 25, 28), fill=(0, 0, 0, 0))
    d.rectangle((20, 21, 27, 23), fill=c.BLACK, outline=OUTLINE)
    for x in (21, 23, 25):
        d.point((x, 22), fill=c.SILVER)
    d.rectangle((27, 19, 32, 25), fill=c.SILVER, outline=OUTLINE)
    d.rectangle((30, 21, 31, 23), fill=c.CYAN)
    return img


def pose(her):
    """On her toes, one arm up, a hand on the hat."""
    img = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
    img.alpha_composite(her.crop((0, 1, 24, 33)), (0, 0))
    d = ImageDraw.Draw(img)
    for x in (9, 13):                          # on the points of her shoes
        d.rectangle((x, 32, x + 1, 35), fill=c.BLACK, outline=OUTLINE)
        d.point((x, 35), fill=c.CYAN)
    d.rectangle((16, 21, 18, 27), fill=(0, 0, 0, 0))
    d.line((16, 20, 20, 9), fill=OUTLINE, width=3)
    d.line((16, 20, 20, 9), fill=c.BLACK_L)
    d.rectangle((19, 5, 22, 9), fill=c.SILVER, outline=OUTLINE)
    d.point((20, 7), fill=c.CYAN)
    return img


def kick(her):
    """Dancing: one leg straight out to the right, the other on the point of its shoe."""
    img = Image.new("RGBA", (36, 36), (0, 0, 0, 0))
    img.alpha_composite(her.crop((0, 1, 24, 30)), (6, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((14, 28, 17, 31), fill=c.BLACK, outline=OUTLINE)
    d.rectangle((14, 31, 17, 33), fill=WHITE, outline=OUTLINE)
    d.rectangle((15, 33, 16, 35), fill=OUTLINE)
    d.point((15, 35), fill=c.CYAN)
    d.rectangle((18, 26, 26, 29), fill=c.BLACK, outline=OUTLINE)
    d.rectangle((26, 25, 29, 28), fill=WHITE, outline=OUTLINE)
    d.rectangle((29, 22, 32, 28), fill=c.BLACK, outline=OUTLINE)
    d.point((32, 23), fill=c.CYAN)
    return img


def hat():
    img = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c.fedora(d, c.BLACK, WHITE)
    c.goggles(d, -1)
    return img.crop(img.getbbox())


def letter():
    img = Image.new("RGBA", (9, 7), (0, 0, 0, 0))
    c.letter(ImageDraw.Draw(img), 1, 1)
    return img


def wreck_alongside():
    """The wreck at the people's scale, lying along the escort's ramp: old patched plates, her door,
    and at the back a hole with a dead engine."""
    rng = random.Random(11)
    img = Image.new("RGBA", (250, 86), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    hull = [(26, 6), (186, 6), (238, 34), (244, 46), (238, 58), (186, 80), (26, 80), (18, 66), (18, 20)]
    d.polygon(hull, fill=(120, 104, 92), outline=OUTLINE)
    d.line((27, 7, 186, 7), fill=(158, 140, 122))
    d.line((27, 78, 186, 78), fill=(88, 74, 68))
    for x in range(40, 186, 24):
        d.line((x, 8, x, 78), fill=(96, 82, 74))
        for y in range(12, 78, 8):
            d.point((x + 2, y), fill=(158, 140, 122))
    for x0, y0, x1, y1, col in ((44, 50, 66, 70, (96, 116, 96)), (134, 14, 160, 34, (136, 118, 78)), (150, 54, 178, 70, (104, 100, 124))):
        d.rectangle((x0, y0, x1, y1), fill=col, outline=(74, 62, 58))
        for x, y in ((x0 + 2, y0 + 2), (x1 - 2, y0 + 2), (x0 + 2, y1 - 2), (x1 - 2, y1 - 2)):
            d.point((x, y), fill=WHITE)
    for _ in range(90):                        # rust
        x, y = rng.randrange(28, 184), rng.randrange(10, 78)
        d.point((x, y), fill=rng.choice(((150, 92, 60), (100, 84, 76))))
    d.polygon([(52, 22), (62, 14), (74, 20), (88, 12), (98, 26), (92, 42), (72, 46), (58, 38)], fill=(18, 14, 24), outline=(170, 92, 56))
    d.line((62, 24, 80, 38), fill=(84, 88, 100), width=2)
    d.line((70, 16, 74, 30), fill=(196, 120, 62))
    d.polygon([(200, 24), (228, 40), (230, 46), (228, 52), (200, 68)], fill=(48, 58, 74), outline=OUTLINE)
    d.line((205, 32, 218, 41), fill=(110, 128, 150))
    d.line((208, 58, 216, 44), fill=(150, 168, 186))                # a crack
    d.rectangle((0, 26, 18, 60), fill=(84, 88, 100), outline=OUTLINE)
    for y in range(30, 58, 5):
        d.line((3, y, 15, y), fill=(54, 56, 68))
    d.rectangle((104, 0, 142, 12), fill=(66, 64, 78), outline=OUTLINE)      # the door against the ramp
    d.rectangle((108, 2, 138, 11), fill=(24, 20, 34))
    return img


def stage():
    """The top of her ship round the record. The slices' lights, the lamps' glow and the people are the
    world's (HeemobStage)."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for tip, base, s in ((0, 36, 1), (H - 1, H - 37, -1)):          # the roots of the wings
        d.polygon([(150, base), (330, base), (290, tip), (170, tip)], fill=c.BLACK, outline=OUTLINE)
        d.line((174, tip + 4 * s, 286, tip + 4 * s), fill=c.SILVER)
    d.polygon([(46, 30), (516, 30), (606, 130), (624, 184), (606, 238), (516, 338), (46, 338), (26, 290), (26, 78)], fill=c.BLACK, outline=OUTLINE)
    for x in range(36, 508, 6):
        for y in range(38, 334, 6):
            if (x * 3 + y * 7) % 35 < 9:
                d.point((x, y), fill=c.SILVER)
            elif (x + y * 2) % 11 == 0:
                d.point((x, y), fill=c.BLACK_L)
    d.rectangle((512, 32, 522, 336), fill=WHITE)
    d.line((523, 34, 523, 334), fill=c.SILVER_D)
    d.polygon([(540, 122), (590, 164), (594, 184), (590, 204), (540, 246)], fill=c.CYAN, outline=OUTLINE)
    d.line((547, 138, 578, 164), fill=WHITE, width=2)
    d.line((540, 184, 593, 184), fill=(70, 160, 180))
    for y in (76, 262):                                             # the engines behind
        d.rectangle((2, y, 28, y + 30), fill=c.SILVER_D, outline=OUTLINE)
        for k in range(6, 26, 5):
            d.line((6, y + k, 24, y + k), fill=(90, 96, 116))
        d.rectangle((0, y + 5, 2, y + 25), fill=c.VIOLET)
    def ring(k, **kw):
        d.ellipse((CX - RX * k, CY - RY * k, CX + RX * k, CY + RY * k), **kw)
    ring(1.03, fill=(16, 13, 24), outline=GOLD)
    for k, inner in ((1.0, False), (INNER, True)):
        for i in range(8):
            d.pieslice((CX - RX * k, CY - RY * k, CX + RX * k, CY + RY * k), i * 45, i * 45 + 45,
                       fill=(40, 35, 56) if (i + inner) % 2 else (31, 27, 45), outline=(20, 16, 30))
    for k in (0.34, 0.41, 0.48, 0.55, 0.69, 0.76, 0.83, 0.90, 0.96):
        ring(k, outline=(58, 52, 78))
    ring(INNER, outline=(20, 16, 30))
    ring(LABEL, fill=RED, outline=GOLD)
    ring(LABEL * 0.8, outline=(250, 120, 110))
    ring(0.03, fill=WHITE, outline=OUTLINE)
    return img


def loudspeaker():
    img = Image.new("RGBA", (34, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 33, 43), fill=(60, 54, 80), outline=OUTLINE)
    d.line((1, 1, 32, 1), fill=(96, 88, 122))
    d.ellipse((11, 3, 22, 14), fill=OUTLINE, outline=c.SILVER_D)
    d.ellipse((5, 17, 28, 40), fill=OUTLINE, outline=c.SILVER_D)
    d.ellipse((12, 24, 21, 33), fill=(74, 70, 96))
    return img


def stage_floor():
    """Where people walk: the record."""
    walk = Image.new("L", (W, H), 0)
    ImageDraw.Draw(walk).ellipse((CX - RX, CY - RY, CX + RX, CY + RY), fill=255)
    return walk


def stage_props():
    return [(48, 60, loudspeaker()), (48, 456, loudspeaker())]          # (foot, x, picture)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    her = c.heemob()
    for name, img in {"heemob": her, "heemob_lean": lean(her), "heemob_glove": glove_out(her), "heemob_pose": pose(her), "heemob_kick": kick(her),
                      "heemob_bare": bare_head(c.heemob()), "hat": hat(), "letter": letter(), "wreck": wreck_alongside()}.items():
        img.save(OUT / (name + ".png"))
    c.real_ship().save(c.ROOT / "assets/art/ship_battle/heemob_ship.png")
