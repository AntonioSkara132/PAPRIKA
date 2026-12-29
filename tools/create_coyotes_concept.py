#!/usr/bin/python3
"""Concept sheet: the Dust Coyotes, the outlaw gang that rides down the Lasta
(docs/story/after_the_flagship.md, beat 2 of the journey home).

Wild West train robbers on one-man skiffs. Four named Coyotes and a plain rider,
each the player's 16 x 24 figure re-dressed (on a 24 x 32 canvas), and their skiffs for
the ship battle, seen from above facing right like the other ship_battle sprites.

- Sundown, the leader: flat black hat, sand duster, red neckerchief, moustache,
  a bolt wand in each hand (a short stick that fires light bolts).
- Lasso: brown hat, red bandana over the face, leather vest, chaps, a rope loop.
- Dolly, the dynamiter: wide hat with a feather, red braid, a bandolier of
  dynamite across the chest, a lit stick in her hand.
- Deadeye, the sharpshooter: hat tipped over one eye, striped poncho, a long
  rifle taller than he is.
- A plain rider: dust duster, grey bandana, a sabre.

No guns: the game's weapons are pre-modern (swords, spears, bows, crossbows,
TNT) with hacker magic (light bolts, fireballs).

Writes art/concepts/coyotes_concept.png and the sprites in art/concepts/coyotes/, and the
game's: assets/art/coyotes/<key>.png (24 x 36) and assets/art/ship_battle/coyote_skiff_<key>.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/coyotes_concept.png"
SPRITES = ROOT / "art/concepts/coyotes"
GAME_SPRITES = ROOT / "assets/art/coyotes"
SHIP_ART = ROOT / "assets/art/ship_battle"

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
# Every Coyote is the player's own 16 x 24 figure (assets/art/player_plain.png)
# re-dressed, so the head, face and body match the rest of the game: a 6 px head,
# three rows of hair, a four-row face with one eye pixel, a 10 px torso with the
# arms at its sides. The figure sits at FX, FY on a 24 x 36 canvas (the size of
# the other fighters, feet on the bottom row) so hats, bows and ropes can stick out.
FX, FY = 4, 12
EYE = (60, 40, 40)


class Fig:
    def __init__(self):
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.img.alpha_composite(Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA"), (FX, FY))
        self.px = self.img.load()
        self.p(8, 6, EYE)

    def p(self, x, y, c):
        """A pixel in the figure's own 16 x 24 frame."""
        self.px[FX + x, FY + y] = c + (255,)

    def r(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.p(x, y, c)


def dress(f, shirt, sleeves=None, legs=None, boots=BOOT, belt=True, tails=None):
    f.r(5, 10, 10, 16, shirt)
    if sleeves:
        f.r(3, 10, 4, 14, sleeves); f.r(11, 10, 12, 14, sleeves)
    if legs:
        for x in (5, 6, 7, 9, 10, 11):
            for y in range(17, 21):
                f.p(x, y, legs)
    for x in (5, 6, 7, 9, 10, 11):
        f.p(x, 20, boots)
    f.p(4, 21, STEEL); f.p(12, 21, STEEL)  # spurs
    if tails:  # the duster's tails beside the legs
        f.r(3, 15, 4, 19, tails); f.r(11, 15, 12, 19, tails)
    if belt:
        f.r(5, 15, 10, 15, BOOT_D)
        f.p(7, 15, GOLD); f.p(8, 15, GOLD)


def hat(f, c, c_d, brim=(3, 12), band=None):
    f.r(5, 1, 10, 3, c)                 # crown, as wide as the head
    f.p(7, 1, c_d); f.p(8, 1, c_d)      # the crease
    f.px[FX + 5, FY + 1] = (0, 0, 0, 0); f.px[FX + 10, FY + 1] = (0, 0, 0, 0)  # rounded top
    if band:
        f.r(5, 3, 10, 3, band)
    f.r(brim[0], 4, brim[1], 4, c_d)    # the brim
    f.p(brim[0], 3, c); f.p(brim[1], 3, c)


def sundown():
    f = Fig()
    coat = (186, 160, 120)
    dress(f, WHITE, sleeves=coat, legs=JEANS, tails=coat)
    f.r(5, 10, 5, 14, coat); f.r(10, 10, 10, 14, coat)
    f.p(7, 10, RED); f.p(8, 10, RED); f.p(8, 11, RED_D)  # neckerchief
    hat(f, (52, 46, 58), (34, 30, 40), band=(150, 146, 124))
    f.p(7, 8, (70, 44, 34)); f.p(8, 8, (70, 44, 34)); f.p(9, 8, (70, 44, 34))  # moustache
    wood = (122, 84, 56)
    # a bolt wand in each hand, pointing out and down, the tip lit
    for (x, y), c in (((2, 15), wood), ((1, 16), wood), ((0, 17), BOLT)):
        f.p(x, y, c); f.p(15 - x, y, c)
    f.p(0, 18, (255, 250, 222)); f.p(15, 18, (255, 250, 222))
    return f.img


def lasso():
    f = Fig()
    leather = (122, 78, 48)
    dress(f, (96, 130, 170), sleeves=(96, 130, 170), legs=(140, 96, 60))
    f.r(5, 10, 6, 14, leather); f.r(9, 10, 10, 14, leather)  # vest
    hat(f, (130, 88, 56), (96, 62, 40), band=RED_D)
    f.r(6, 7, 9, 8, RED)  # bandana up over the face
    f.p(7, 8, WHITE)
    d = ImageDraw.Draw(f.img)
    d.ellipse((FX + 12, FY - 6, FX + 18, FY + 0), outline=ROPE)  # the loop
    d.line((FX + 13, FY + 0, FX + 12, FY + 14), fill=ROPE_D)
    return f.img


def dolly():
    f = Fig()
    coat = (110, 120, 96)
    hair = (176, 70, 40)
    dress(f, (226, 214, 190), sleeves=coat, legs=(140, 96, 60), tails=coat)
    for i in range(6):  # bandolier of dynamite, shoulder to hip
        f.p(5 + i, 10 + i if i < 5 else 14, RED)
    hat(f, (150, 104, 70), (110, 74, 48), brim=(2, 13))
    f.p(11, 2, WHITE); f.p(12, 1, WHITE); f.p(13, 0, (220, 210, 200))  # feather
    f.r(10, 5, 10, 11, hair); f.p(11, 9, hair); f.p(11, 10, hair)  # red braid
    f.r(5, 5, 5, 6, hair)
    f.p(13, 12, RED); f.p(13, 13, RED); f.p(13, 14, RED)  # a lit stick
    f.p(14, 11, ROPE_D); f.p(15, 10, SPARK); f.p(15, 9, (255, 250, 222))
    return f.img


def deadeye():
    f = Fig()
    poncho = (180, 150, 96)
    dress(f, poncho, legs=(88, 84, 80), belt=False)
    f.r(3, 10, 12, 14, poncho)  # the poncho over the arms
    f.r(3, 11, 12, 11, (170, 66, 48)); f.r(3, 13, 12, 13, (60, 110, 120))
    f.r(3, 14, 3, 14, O); f.r(12, 14, 12, 14, O)
    hat(f, (96, 84, 70), (70, 60, 50))
    f.r(7, 5, 11, 5, (70, 60, 50))  # tipped over the eye
    f.p(8, 6, O)  # squinting
    f.r(6, 8, 9, 8, (88, 66, 50))  # stubble
    # a longbow, as tall as he is, held at his side
    bow = (122, 84, 56)
    for y in range(-3, 20):
        bend = 0 if y in (-3, -2, 18, 19) else (1 if y in (-1, 0, 16, 17) else 2)
        f.p(13 + bend, y, bow)
    for y in range(-2, 19):
        f.p(13, y, (226, 214, 190))  # the string
    f.p(12, 13, bow)
    return f.img


def rider():
    f = Fig()
    coat = (160, 140, 110)
    dress(f, (130, 120, 110), sleeves=coat, legs=JEANS, tails=coat)
    hat(f, (110, 90, 70), (80, 64, 50))
    f.r(6, 7, 9, 8, (120, 120, 124))  # grey bandana
    for y in range(8, 15):  # a sabre
        f.p(13, y, STEEL)
    f.p(14, 9, STEEL); f.p(12, 15, GOLD_D); f.p(13, 15, BOOT_D); f.p(14, 15, GOLD_D)
    return f.img


def outline(img):
    """Dark outline round every opaque shape (the skiffs, as the ship sprites have)."""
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
    S = 7
    col = 30 * S
    sheet = Image.new("RGBA", (col * len(CREW) + 20, 430), (64, 58, 54, 255))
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
        GAME_SPRITES.mkdir(parents=True, exist_ok=True)
        fig.save(GAME_SPRITES / f"{key}.png")
        sk = skiff(paint, paint_d, hat_c, coat)
        sk.save(SPRITES / f"{key}_skiff.png")
        sk.save(SHIP_ART / f"coyote_skiff_{key}.png")
        x = 10 + i * col
        sheet.alpha_composite(fig.resize((W * S, H * S), Image.NEAREST), (x + (col - W * S) // 2, 10))
        sheet.alpha_composite(sk.resize((34 * 4, 18 * 4), Image.NEAREST), (x + (col - 34 * 4) // 2, 336))
        d.text((x + 12, 284), name, fill=GOLD, font=font)
        d.text((x + 12, 304), role, fill=(214, 210, 190), font=small)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
