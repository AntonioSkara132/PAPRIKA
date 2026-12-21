#!/usr/bin/python3
"""Concept sheet: the Dust Coyotes, the outlaw gang that rides down the Lasta
(docs/story/after_the_flagship.md, beat 2 of the journey home).

Wild West train robbers on one-man skiffs. Four named Coyotes and a plain rider,
on 24 x 36 like the other hacker sprites (Luster, Shelly), and their skiffs for
the ship battle, seen from above facing right like the other ship_battle sprites.

- Sundown, the leader: flat black hat, sand duster, red neckerchief, moustache,
  a light revolver in each hand.
- Lasso: brown hat, red bandana over the face, leather vest, chaps, a rope loop.
- Dolly, the dynamiter: wide hat with a feather, red braid, a bandolier of
  dynamite across the chest, a lit stick in her hand.
- Deadeye, the sharpshooter: hat tipped over one eye, striped poncho, a long
  rifle taller than he is.
- A plain rider: dust duster, grey bandana, one revolver.

Writes art/concepts/coyotes_concept.png and the sprites in art/concepts/coyotes/.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/coyotes_concept.png"
SPRITES = ROOT / "art/concepts/coyotes"

O = (28, 23, 48)
SKIN = (234, 190, 156)
SKIN_D = (196, 146, 114)
WHITE = (246, 244, 236)
GOLD = (246, 200, 64)
GOLD_D = (178, 128, 34)
JEANS = (70, 82, 132)
JEANS_D = (44, 52, 92)
BOOT = (74, 48, 36)
BOOT_D = (52, 34, 28)
STEEL = (150, 156, 170)
STEEL_D = (96, 100, 116)
BOLT = (200, 240, 255)
ROPE = (214, 186, 120)
ROPE_D = (166, 136, 82)
RED = (198, 62, 52)
RED_D = (140, 40, 40)
SPARK = (255, 226, 120)

W, H = 24, 36


def outline(img):
    """Dark outline round every opaque shape, as the game's sprites have."""
    px = img.load()
    add = []
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < img.width and 0 <= ny < img.height and px[nx, ny][3] and px[nx, ny][:3] != O:
                    add.append((x, y))
                    break
    for p in add:
        px[p] = O + (255,)
    return img


class Fig:
    def __init__(self):
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def r(self, x0, y0, x1, y1, c):
        self.d.rectangle((x0, y0, x1, y1), fill=c)

    def p(self, x, y, c):
        self.d.point((x, y), fill=c)

    def l(self, a, b, c):
        self.d.line(a + b, fill=c)


def body(f, coat, coat_d, coat_l, shirt, legs=(JEANS, JEANS_D), tails=True):
    """Head, torso, arms, legs, boots; the coat over all of it."""
    # legs and boots
    f.r(9, 27, 11, 32, legs[0])
    f.r(12, 27, 14, 32, legs[0])
    f.p(11, 27, legs[1]); f.l((11, 28), (11, 32), legs[1]); f.l((14, 28), (14, 32), legs[1])
    f.r(8, 33, 11, 35, BOOT); f.r(12, 33, 15, 35, BOOT)
    f.l((8, 35), (11, 35), BOOT_D); f.l((12, 35), (15, 35), BOOT_D)
    f.p(8, 34, STEEL)  # spur
    f.p(15, 34, STEEL)
    # torso
    f.r(7, 17, 16, 26, coat)
    f.r(10, 17, 13, 24, shirt)
    f.l((7, 17), (16, 17), coat_l)
    if tails:
        f.r(6, 24, 9, 31, coat); f.r(14, 24, 17, 31, coat)
        f.l((6, 31), (9, 31), coat_d); f.l((14, 31), (17, 31), coat_d)
        f.l((9, 25), (9, 31), coat_d); f.l((14, 25), (14, 31), coat_d)
    # belt and buckle
    f.r(7, 24, 16, 25, BOOT_D)
    f.r(11, 24, 12, 25, GOLD)
    # arms
    f.r(5, 18, 6, 25, coat); f.r(17, 18, 18, 25, coat)
    f.l((5, 18), (5, 25), coat_d); f.l((18, 18), (18, 25), coat_d)
    f.r(5, 26, 6, 27, SKIN); f.r(17, 26, 18, 27, SKIN)
    # head
    f.r(8, 9, 15, 16, SKIN)
    f.l((8, 16), (15, 16), SKIN_D)
    f.p(10, 12, O); f.p(13, 12, O)


def hat(f, c, c_d, c_l, brim=(5, 18), crown=(8, 15), top=4, band=None):
    f.r(crown[0], top, crown[1], 8, c)
    f.l((crown[0], top), (crown[1], top), c_l)
    f.p(crown[0] + 3, top, c); f.p(crown[0] + 4, top, c)  # the crease
    f.r(brim[0], 8, brim[1], 9, c)
    f.l((brim[0], 9), (brim[1], 9), c_d)
    if band:
        f.l((crown[0], 7), (crown[1], 7), band)


def revolver(f, x, y, flip=False):
    s = -1 if flip else 1
    f.l((x, y), (x + 3 * s, y), STEEL)
    f.p(x, y + 1, BOOT)
    f.p(x + 4 * s, y, BOLT)


def sundown():
    f = Fig()
    body(f, (186, 160, 120), (140, 116, 82), (214, 192, 150), WHITE)
    f.r(10, 17, 13, 18, RED)  # neckerchief
    f.p(11, 19, RED_D); f.p(12, 19, RED)
    hat(f, (52, 46, 58), (34, 30, 40), (78, 70, 84), brim=(4, 19), top=5, band=(150, 146, 124))
    f.l((10, 14), (13, 14), (70, 44, 34))  # moustache
    f.p(9, 15, (70, 44, 34)); f.p(14, 15, (70, 44, 34))
    f.p(13, 11, (196, 146, 114))  # scar
    revolver(f, 4, 26, flip=True)
    revolver(f, 19, 26)
    return outline(f.img)


def lasso():
    f = Fig()
    vest = (122, 78, 48)
    body(f, (176, 128, 82), (122, 78, 48), (206, 160, 110), (96, 130, 170), legs=((140, 96, 60), (100, 66, 42)), tails=False)
    f.r(7, 18, 9, 23, vest); f.r(14, 18, 16, 23, vest)
    hat(f, (130, 88, 56), (96, 62, 40), (160, 116, 76), band=RED_D)
    f.r(8, 13, 15, 16, RED)  # bandana over the face
    f.l((8, 16), (15, 16), RED_D)
    f.p(11, 15, WHITE); f.p(13, 14, WHITE)
    # rope: coil in the left hand, a loop up by his right
    f.d.ellipse((1, 24, 6, 29), outline=ROPE)
    f.d.ellipse((17, 6, 23, 12), outline=ROPE)
    f.l((19, 12), (18, 25), ROPE_D)
    return outline(f.img)


def dolly():
    f = Fig()
    coat = (110, 120, 96)
    body(f, coat, (78, 86, 68), (140, 150, 120), (226, 214, 190), legs=((140, 96, 60), (100, 66, 42)))
    # bandolier of dynamite, shoulder to hip
    for i in range(6):
        x, y = 8 + i, 18 + i
        f.p(x, y, RED); f.p(x + 1, y, RED_D)
    hat(f, (150, 104, 70), (110, 74, 48), (182, 136, 96), brim=(3, 20), top=5)
    f.l((16, 3), (19, 6), WHITE)  # feather
    f.p(17, 3, (220, 210, 200))
    # red braid over the shoulder
    f.r(15, 10, 16, 20, (176, 70, 40))
    f.p(16, 21, (132, 50, 30))
    f.p(9, 11, (176, 70, 40)); f.r(8, 10, 9, 10, (176, 70, 40))
    f.p(11, 14, (196, 110, 100)); f.p(12, 14, (196, 110, 100))  # grin
    # a lit stick
    f.r(19, 22, 20, 27, RED)
    f.l((20, 22), (20, 27), RED_D)
    f.l((20, 21), (21, 19), ROPE_D)
    f.p(22, 18, SPARK); f.p(21, 17, (255, 250, 222)); f.p(23, 18, GOLD)
    return outline(f.img)


def deadeye():
    f = Fig()
    poncho = (180, 150, 96)
    body(f, (70, 66, 64), (48, 44, 44), (96, 92, 88), (70, 66, 64), legs=((88, 84, 80), (60, 56, 54)))
    # striped poncho over the shoulders
    f.r(5, 17, 18, 23, poncho)
    for y, c in ((19, (170, 66, 48)), (21, (60, 110, 120))):
        f.l((5, y), (18, y), c)
    f.l((5, 23), (18, 23), (140, 112, 66))
    # hat tipped over his left eye, one eye squinting
    hat(f, (96, 84, 70), (70, 60, 50), (124, 110, 92), brim=(4, 18), top=5)
    f.r(8, 10, 11, 10, (70, 60, 50))
    f.p(10, 12, SKIN)
    f.l((12, 12), (14, 12), O)  # the squint
    f.r(9, 14, 14, 16, (88, 66, 50))  # stubble
    # the long rifle, taller than him
    f.l((20, 2), (20, 33), (122, 84, 56))
    f.l((21, 2), (21, 18), STEEL)
    f.p(21, 1, BOLT); f.p(20, 1, STEEL)
    f.r(20, 30, 21, 34, (96, 62, 40))
    return outline(f.img)


def rider():
    f = Fig()
    body(f, (160, 140, 110), (120, 102, 78), (190, 170, 138), (130, 120, 110))
    hat(f, (110, 90, 70), (80, 64, 50), (136, 114, 90))
    f.r(8, 13, 15, 16, (120, 120, 124))
    f.l((8, 16), (15, 16), (90, 90, 96))
    revolver(f, 19, 26)
    return outline(f.img)


# --- skiffs: one-man hover-bikes, from above, facing right ------------------

def skiff(paint, paint_d, hat_c, rider_coat):
    img = Image.new("RGBA", (34, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle((2, 7, 4, 10), fill=STEEL_D)           # exhaust
    d.point((1, 8), fill=(255, 170, 60)); d.point((1, 9), fill=SPARK)
    d.rectangle((5, 5, 25, 12), fill=paint)            # body
    d.line((5, 12, 25, 12), fill=paint_d)
    d.line((5, 5, 25, 5), fill=tuple(min(255, c + 30) for c in paint))
    d.rectangle((26, 6, 28, 11), fill=paint_d)         # nose
    d.line((22, 4, 22, 13), fill=STEEL)                # handlebar
    # steer horns on the nose
    d.line((27, 6, 31, 3), fill=(236, 226, 196)); d.point((32, 2), fill=(236, 226, 196))
    d.line((27, 11, 31, 14), fill=(236, 226, 196)); d.point((32, 15), fill=(236, 226, 196))
    d.rectangle((8, 6, 12, 11), fill=(122, 78, 48))    # saddle
    d.line((8, 8, 12, 8), fill=ROPE)
    # rider from above: shoulders, then the hat
    d.rectangle((14, 5, 18, 12), fill=rider_coat)
    d.ellipse((13, 4, 21, 13), fill=hat_c)
    d.ellipse((15, 6, 19, 11), fill=tuple(max(0, c - 22) for c in hat_c))
    return outline(img)


CREW = [
    ("sundown", "Sundown", "leader, lv 14", sundown, ((52, 46, 58), (186, 160, 120), (150, 60, 46), (110, 40, 34))),
    ("lasso", "Lasso", "the roper, lv 13", lasso, ((130, 88, 56), (176, 128, 82), (150, 112, 70), (110, 78, 48))),
    ("dolly", "Dolly", "the dynamiter, lv 12", dolly, ((150, 104, 70), (110, 120, 96), (198, 62, 52), (140, 40, 40))),
    ("deadeye", "Deadeye", "sharpshooter, lv 13", deadeye, ((96, 84, 70), (180, 150, 96), (90, 96, 104), (62, 66, 74))),
    ("rider", "Rider", "plain Coyote, lv 11", rider, ((110, 90, 70), (160, 140, 110), (126, 112, 92), (92, 80, 64))),
]


def main():
    SPRITES.mkdir(parents=True, exist_ok=True)
    S = 6
    col = 30 * S
    sheet = Image.new("RGBA", (col * len(CREW) + 20, 380), (64, 58, 54, 255))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("DejaVuSans.ttf", 15)
        small = ImageFont.truetype("DejaVuSans.ttf", 12)
    except OSError:
        font = small = ImageFont.load_default()
    d.text((12, 8), "The Dust Coyotes", fill=WHITE, font=font)
    for i, (key, name, role, fn, (hat_c, coat, paint, paint_d)) in enumerate(CREW):
        fig = fn()
        fig.save(SPRITES / f"{key}.png")
        sk = skiff(paint, paint_d, hat_c, coat)
        sk.save(SPRITES / f"{key}_skiff.png")
        x = 10 + i * col
        sheet.alpha_composite(fig.resize((W * S, H * S), Image.NEAREST), (x + (col - W * S) // 2, 34))
        sheet.alpha_composite(sk.resize((34 * 4, 18 * 4), Image.NEAREST), (x + (col - 34 * 4) // 2, 290))
        d.text((x + 12, 250), name, fill=GOLD, font=font)
        d.text((x + 12, 236 + 34), role, fill=(214, 210, 190), font=small)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
