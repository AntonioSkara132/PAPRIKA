#!/usr/bin/python3
"""Concept sheet for the second half of the storm of the KinderYouth school (user, 2026-11-27):

- the school is the inside of the volcano: its floors are galleries built round the crater
  shaft, with lava at the bottom and bridges across;
- Opto gets out of his room by himself and fights Štipki on the far side of the shaft, while
  the MC's squad fights its way up the near side; both groups can see each other across the
  lava and meet halfway, at the dormitories;
- the squad fights KY hackers on the galleries: six designs, levels 8-12, former KinderYouth
  pupils now grown up. They are Breecian, so they dress like Olgra, who also came out of the
  school: a folk costume from a country not used yet, mixed with the KY uniform (red tunic,
  white phoenix badge, black belt), and a little wonky where the two do not fit.

art/concepts/ky_crater_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK
from create_phoenix_concept import (BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, OBSIDIAN, OBS_MID,
                                    WHITE, WHITE_D, FLAG, FLAG_D, GLOW, CREAM, GOLD, ASH, ASH_DARK, STEEL)
from create_phoenix_victory_concept import BG, PANEL, sprite, put
import create_phoenix_victory_concept as victory


def font(size):
    """DejaVu, because the default font has no Š or ó."""
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", max(8, size - 2))


victory.font = font          # tag() and text_block() look the font up there
tag, text_block = victory.tag, victory.text_block


def wrap(d, text, size, width):
    lines, line = [], ""
    for word in text.split():
        trial = (line + " " + word).strip()
        if d.textlength(trial, font=font(size)) > width and line:
            lines.append(line)
            line = word
        else:
            line = trial
    return lines + [line] if line else lines

OUT = HERE / "art/concepts/ky_crater_concept.png"

SKIN = (226, 170, 128)
BLACK = (36, 30, 36)
TUNIC = (184, 38, 42)
TUNIC_D = (140, 28, 34)
FUR = (58, 50, 52)
FLEECE = (232, 226, 212)
LINE = (28, 23, 48)       # the outline colour of the Breecian sprites
SILVER = (196, 204, 214)
WOOD = (128, 86, 52)
SQUAD = (90, 170, 255)
OPTO = (120, 230, 200)
HACKER = (255, 90, 80)


# ---------- the KY hackers (24x36, the size of the Breecian sprites) ----------

def body(trousers=BLACK, tunic=TUNIC, sleeves=None, skirt=None, hair=(60, 40, 30)):
    """The KY uniform on a grown-up: a red tunic with the white phoenix badge and a black belt.
    The figure is laid out pixel for pixel like the approved Breecian sprites
    (assets/art/phoenix/olgra.png, soldier_chokha.png): a 6-pixel head on rows 15-20 with two
    rows of hair, a 4-pixel face and one dot for the eye, a collar on row 21, a 10-pixel tunic
    on rows 22-27 whose outer two columns are the sleeves, the coat or trousers on rows 28-31
    and short boots on rows 33-34. Hats go on rows 14 and up.
    `sleeves` = (left, right) colours, so a folk sleeve can stick out of a uniform one."""
    img = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # head
    d.rectangle((9, 15, 14, 16), fill=hair)
    d.rectangle((9, 17, 14, 20), fill=LINE)
    d.rectangle((10, 17, 13, 20), fill=SKIN)
    d.point((12, 18), fill=BLACK)
    d.line((8, 21, 15, 21), fill=LINE)                            # collar
    # tunic, with the sleeves as its outer columns
    left, right = sleeves or (tunic, tunic)
    d.rectangle((7, 22, 16, 26), fill=tunic)
    d.rectangle((7, 22, 8, 26), fill=left)
    d.rectangle((15, 22, 16, 26), fill=right)
    d.line((8, 27, 15, 27), fill=BLACK)                          # black belt
    d.point((7, 27), fill=SKIN)                                  # hands
    d.point((16, 27), fill=SKIN)
    # coat skirt or trousers, then the boots
    d.rectangle((7, 28, 16, 31), fill=LINE)
    d.rectangle((8, 28, 15, 31), fill=skirt or trousers)
    if not skirt:
        d.line((11, 30, 12, 31), fill=LINE)
    d.line((8, 32, 16, 32), fill=LINE)
    d.rectangle((7, 33, 17, 33), fill=LINE)
    d.rectangle((8, 34, 16, 34), fill=LINE)
    d.line((8, 35, 15, 35), fill=LINE)
    for x in (9, 10, 13, 14):
        d.line((x, 33, x, 34), fill=BLACK)
    return img, d


def badge(d, x=12, y=23):
    """The white KinderYouth phoenix on the chest."""
    d.point((x, y), fill=WHITE)
    d.point((x - 1, y - 1), fill=WHITE)
    d.point((x + 1, y - 1), fill=WHITE)
    d.point((x, y + 1), fill=WHITE)


def hutsul():
    """Ukraine, the Carpathians: a tall black sheepskin hat that leans to one side, a white
    fleece vest over the KY tunic, and a bartka, the long-handled shepherd's axe."""
    img, d = body(trousers=(196, 190, 180))
    d.polygon([(8, 14), (8, 5), (13, 3), (15, 5), (15, 14)], fill=FUR, outline=INK)   # leaning hat
    d.line((9, 13, 14, 13), fill=FLAG)                                               # red band
    for y in (22, 24, 26):                                                           # fleece vest
        d.line((9, y, 10, y), fill=FLEECE)
        d.line((13, y, 14, y), fill=FLEECE)
    badge(d, 12, 23)
    d.line((19, 6, 19, 33), fill=WOOD)                                               # the axe
    d.polygon([(19, 6), (22, 5), (22, 9), (19, 8)], fill=SILVER, outline=INK)
    return img


def montenegrin():
    """Montenegro: the flat black cap with the red top, a short red jacket with white braid, and
    one grey uniform sleeve left over from the school. Throws a long knife that splits in three."""
    img, d = body(trousers=(54, 64, 110), sleeves=((150, 146, 142), TUNIC))
    d.rectangle((8, 11, 15, 14), fill=BLACK, outline=INK)                            # the cap
    d.rectangle((9, 11, 14, 12), fill=FLAG)
    for y in (22, 24, 26):                                                           # white braid
        d.point((9, y), fill=WHITE)
        d.point((14, y), fill=WHITE)
    badge(d, 13, 24)                                                                 # pinned crooked
    d.line((17, 24, 21, 20), fill=SILVER)                                            # the knife
    d.point((17, 25), fill=WOOD)
    return img


def romanian():
    """Romania: a white embroidered blouse (ie) under a black sheepskin vest, a red headscarf
    tied too big, a black apron skirt. Hooks people with a shepherd's crook."""
    img, d = body(tunic=WHITE, sleeves=(WHITE, WHITE), skirt=BLACK, hair=(30, 26, 30))
    for x in (7, 16):                                                                # red sleeve stitching
        d.point((x, 23), fill=FLAG)
        d.point((x, 25), fill=FLAG)
    d.rectangle((9, 22, 10, 26), fill=FUR)                                           # the vest
    d.rectangle((13, 22, 14, 26), fill=FUR)
    d.rectangle((8, 12, 15, 16), fill=FLAG, outline=INK)                             # the scarf, too big
    d.line((9, 13, 14, 13), fill=WHITE)                                              # its white edge
    d.line((15, 16, 18, 20), fill=FLAG)                                              # its knot, too long
    d.point((18, 21), fill=FLAG_D)
    badge(d, 12, 23)
    d.line((4, 10, 4, 33), fill=WOOD)                                                # the crook
    d.arc((2, 7, 7, 13), 180, 360, fill=WOOD)
    return img


def csikos():
    """Hungary, the horse herder: a black hat with a brim far too wide, wide white linen trousers,
    the KY tunic tucked into them. Cracks a long whip."""
    img, d = body(trousers=WHITE)
    d.rectangle((6, 28, 17, 32), fill=WHITE, outline=LINE)                            # wide trousers
    d.line((11, 29, 12, 32), fill=WHITE_D)
    d.rectangle((10, 10, 13, 13), fill=BLACK, outline=INK)                           # the hat
    d.line((4, 14, 19, 14), fill=BLACK)                                              # its brim, far too wide
    d.line((5, 13, 18, 13), fill=INK)
    badge(d, 12, 23)
    d.line((17, 27, 20, 31), fill=WOOD)                                              # the whip
    d.line((20, 31, 23, 26), fill=BLACK)
    return img


def janosik():
    """Slovakia, the highwayman: a belt as wide as a hand with iron studs, a white
    shirt under a short red vest, a small black hat with a single feather, the valaška axe.
    The strongest of them, the one who leads."""
    img, d = body(tunic=WHITE, sleeves=(WHITE, WHITE), trousers=(196, 190, 180))
    d.rectangle((9, 22, 10, 24), fill=TUNIC)                                         # short red vest
    d.rectangle((13, 22, 14, 24), fill=TUNIC)
    d.rectangle((7, 25, 16, 28), fill=BLACK, outline=LINE)                            # the wide belt
    for x in (9, 11, 13, 15):
        d.point((x, 26), fill=SILVER)
    d.rectangle((9, 12, 14, 14), fill=BLACK, outline=INK)                            # small hat
    d.line((14, 12, 17, 5), fill=WHITE)                                              # the feather
    badge(d, 12, 23)
    d.line((19, 14, 19, 32), fill=WOOD)                                              # the valaška
    d.polygon([(19, 14), (22, 13), (22, 17), (19, 16)], fill=SILVER, outline=INK)
    return img


def bulgarian():
    """Bulgaria: a black sleeveless sukman dress over the white sleeves, a red apron, a row of
    silver coins across the forehead, one coin missing. Sings the school anthem."""
    img, d = body(tunic=BLACK, sleeves=(WHITE, WHITE), skirt=BLACK, hair=(30, 26, 30))
    d.rectangle((10, 25, 13, 32), fill=TUNIC, outline=LINE)                           # the apron
    for x in (11, 12):
        d.point((x, 30), fill=WHITE)
    d.rectangle((9, 12, 14, 13), fill=(30, 26, 30))                                  # hair piled up
    d.line((8, 13, 15, 13), fill=FLAG)                                               # headband
    for x in (8, 9, 11, 12, 14, 15):                                                 # the coins, one missing
        d.point((x, 14), fill=SILVER)
    badge(d, 12, 23)
    d.point((11, 20), fill=FLAG_D)                                                   # mouth open: singing
    return img


HACKERS = (
    (hutsul, "Hutsul", "Ukraine", 10,
     ["Tall black sheepskin hat, leaning;", "fleece vest over the KY tunic.",
      "Throws his bartka axe and it", "comes back to his hand."]),
    (montenegrin, "Kapa", "Montenegro", 9,
     ["Black cap with the red top, white", "braid, one grey school sleeve.",
      "One knife thrown becomes three", "(the multiply trick of Glitching)."]),
    (romanian, "Ie", "Romania", 11,
     ["Embroidered blouse, sheepskin vest,", "a red headscarf tied too big.",
      "Her crook hooks the one she aims", "at and drags them to her."]),
    (csikos, "Csikós", "Hungary", 8,
     ["Hat brim far too wide, wide white", "trousers with the tunic tucked in.",
      "The whip cracks and stuns for a", "moment. The weakest of them."]),
    (janosik, "Valach", "Slovakia", 12,
     ["Belt as wide as a hand, a feather", "in a small hat, the valaška axe.",
      "The leader. Jumps across the shaft", "from gallery to gallery."]),
    (bulgarian, "Sukman", "Bulgaria", 10,
     ["Black dress, red apron, a row of", "silver coins, one missing.",
      "Sings the school anthem: soldiers", "who hear it hit harder."]),
)


# ---------- the volcano cut open: the school round the crater ----------

FLOORS = (                       # y of each gallery floor, top to bottom, and what is on each side
    (112, "Great hall", "Opto's room"),
    (160, "Classrooms", "Teachers' floor"),
    (208, "Dormitories A B", "Dormitory C"),
    (256, "Drill yard", "Guard room"),
)
SHAFT = (178, 222)               # left and right wall of the crater shaft


def gradient(d, box, top, bottom):
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0)
        d.line((x0, y, x1, y), fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))


def cutaway():
    """400 x 320, shown at 2x."""
    W, H = 400, 320
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    gradient(d, (0, 0, W, H), (36, 28, 44), (104, 48, 40))
    rnd = random.Random(31)
    for _ in range(12):
        x, y = rnd.randrange(0, W), rnd.randrange(6, 50)
        d.ellipse((x, y, x + rnd.randrange(30, 70), y + rnd.randrange(8, 16)), fill=(96, 82, 90))
    # the mountain and the cut face
    d.polygon([(0, H), (110, 52), (178, 40), (222, 40), (290, 52), (W, H)], fill=BASALT_LIGHT, outline=INK)
    d.polygon([(52, H), (120, 84), (280, 84), (348, H)], fill=OBSIDIAN, outline=INK)
    for _ in range(50):
        x, y = rnd.randrange(60, 340), rnd.randrange(90, 300)
        d.line((x, y, x + rnd.randrange(3, 8), y), fill=OBS_MID)
    # the crater shaft: glowing more the deeper it goes
    l, r = SHAFT
    gradient(d, (l, 40, r, 290), (60, 30, 34), (210, 80, 30))
    d.line((l, 40, l, 290), fill=INK, width=2)
    d.line((r, 40, r, 290), fill=INK, width=2)
    d.rectangle((150, 286, 250, 304), fill=LAVA_DEEP, outline=INK)           # the lava lake
    for x in range(156, 246, 10):
        d.line((x, 293, x + 6, 293), fill=LAVA_HOT)
    d.rectangle((l + 6, 40, r - 6, 46), fill=LAVA)                            # the crater mouth glow
    for i in range(6):
        d.ellipse((190 + i * 3, 30 - i * 5, 206 + i * 4, 38 - i * 5), fill=(90, 76, 84))
    # rooms and galleries on each floor
    for y, left, right in FLOORS:
        d.rectangle((112 if y < 200 else 92, y - 34, l - 6, y), fill=(84, 54, 60), outline=INK)
        d.rectangle((r + 6, y - 34, 288 if y < 200 else 308, y), fill=(84, 54, 60), outline=INK)
        for x in range(120 if y < 200 else 100, l - 10, 12):                   # windows onto the shaft
            d.rectangle((x, y - 26, x + 4, y - 20), fill=GLOW, outline=INK)
        for x in range(r + 12, (284 if y < 200 else 304), 12):
            d.rectangle((x, y - 26, x + 4, y - 20), fill=GLOW, outline=INK)
        d.line((l - 6, y, l, y), fill=ASH, width=3)                            # gallery lips over the shaft
        d.line((r, y, r + 6, y), fill=ASH, width=3)
    # bridges across the shaft: one on the teachers' floor (Opto and Štipki), one at the dormitories
    for y in (160, 208):
        d.line((l, y, r, y), fill=WOOD, width=3)
        for x in range(l + 3, r, 6):
            d.point((x, y - 2), fill=INK)
    # stairs between floors, near side and far side
    for y in (160, 208, 256):
        d.line((l - 14, y, l - 30, y - 46), fill=ASH_DARK, width=2)
        d.line((r + 14, y - 48, r + 30, y - 2), fill=ASH_DARK, width=2)
    # the lava tube comes in at the drill yard, from the quarry slope on the left
    tube = [(8, 270), (40, 262), (70, 266), (92, 256)]
    for a, b in zip(tube, tube[1:]):
        d.line((a, b), fill=INK, width=8)
    for a, b in zip(tube, tube[1:]):
        d.line((a, b), fill=(120, 54, 38), width=4)
    # the people
    put(img, sprite("player_blue.png"), 150, 256)
    put(img, sprite("smokva/donat.png"), 136, 256)
    put(img, sprite("phoenix/olgra.png"), 122, 256)
    put(img, sprite("skamp/opto.png"), 236, 160)
    put(img, sprite("phoenix/stipki.png"), 206, 160)
    spots = ((166, 208, hutsul), (128, 208, csikos), (162, 160, romanian), (124, 160, montenegrin),
             (150, 112, bulgarian), (262, 208, janosik))
    for x, y, fn in spots:
        put(img, fn(), x, y)
    big = img.resize((W * 2, H * 2), Image.NEAREST)
    # the two routes, drawn at 2x so the lines stay thin
    bd = ImageDraw.Draw(big)
    squad = [(184, 506), (240, 506), (196, 478), (180, 430), (230, 410), (300, 410), (318, 396), (300, 360),
             (250, 316), (220, 316), (300, 316), (344, 316)]
    opto = [(500, 222), (470, 222), (470, 316), (420, 316), (400, 316), (456, 330), (470, 380), (470, 410), (440, 410)]
    for path, col in ((squad, SQUAD), (opto, OPTO)):
        for a, b in zip(path, path[1:]):
            bd.line((a, b), fill=col, width=3)
    bd.ellipse((390, 400, 420, 424), outline=GOLD, width=3)                   # where they meet
    return big


def floor_plan():
    """One floor seen from above: a ring of rooms round the shaft, the gallery, two bridges."""
    S = 260
    img = Image.new("RGBA", (S, S), BASALT_DARK)
    d = ImageDraw.Draw(img)
    c = S // 2
    d.ellipse((c - 120, c - 120, c + 120, c + 120), fill=OBSIDIAN, outline=INK, width=2)
    rooms = ("Dorm A", "Dorm B", "Stair", "Dorm C", "Wash", "Stair", "Store", "Guard")
    for i, name in enumerate(rooms):
        a0 = i * 45 + 4
        d.pieslice((c - 118, c - 118, c + 118, c + 118), a0, a0 + 37, fill=(84, 54, 60), outline=INK)
    d.ellipse((c - 70, c - 70, c + 70, c + 70), fill=ASH, outline=INK, width=2)           # the gallery
    d.ellipse((c - 54, c - 54, c + 54, c + 54), fill=LAVA_DEEP, outline=INK, width=2)     # the shaft
    d.ellipse((c - 34, c - 34, c + 34, c + 34), fill=LAVA)
    d.ellipse((c - 16, c - 16, c + 16, c + 16), fill=LAVA_HOT)
    d.rectangle((c - 56, c - 4, c + 56, c + 4), fill=WOOD, outline=INK)                   # bridge
    for x in range(c - 52, c + 54, 6):
        d.line((x, c - 4, x, c + 4), fill=INK)
    for i, name in enumerate(rooms):
        a = math.radians(i * 45 + 22)
        x, y = c + math.cos(a) * 95, c + math.sin(a) * 95
        f = font(10)
        w = d.textlength(name, font=f)
        d.text((x - w / 2, y - 6), name, font=f, fill=WHITE)
    for a_deg in (200, 250, 330):                                                         # vents on the gallery
        a = math.radians(a_deg)
        x, y = c + math.cos(a) * 62, c + math.sin(a) * 62
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=LAVA_HOT, outline=INK)
    return img


def sheet():
    SW, SH = 1700, 1040
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: THE KINDERYOUTH SCHOOL ROUND THE CRATER", font=font(22), fill=WHITE)
    d.text((24, 44), "Part two of the storm, redrawn (user, 2026-11-27). The school is built round the volcano's shaft. "
                     "The squad fights up the near side, Opto breaks out and fights Štipki on the far side, they meet at the dormitories.",
           font=font(14), fill=WHITE_D)
    cut = cutaway()
    ox, oy = 24, 76
    img.alpha_composite(cut, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + cut.width + 1, oy + cut.height + 1), outline=INK, width=3)
    for (y, left, right) in FLOORS:
        tag(d, ox + (210 if y < 200 else 190), oy + y * 2 - 80, left)
        tag(d, ox + (500 if y < 200 else 520), oy + y * 2 - 80, right)
    tag(d, ox + 400, oy + 600, "Lava lake")
    tag(d, ox + 96, oy + 560, "Lava tube (the way in)")
    tag(d, ox + 405, oy + 440, "They meet here", fill=GOLD)
    # legend under the cutaway
    ly = oy + cut.height + 14
    d.line((ox, ly + 8, ox + 30, ly + 8), fill=SQUAD, width=4)
    d.text((ox + 38, ly), "The squad: MC, Donat, Olgra and the Lenovijan fighters, up the near side", font=font(13), fill=CREAM)
    d.line((ox, ly + 30, ox + 30, ly + 30), fill=OPTO, width=4)
    d.text((ox + 38, ly + 22), "Opto: out of his room, down to the teachers' floor, Štipki on the bridge", font=font(13), fill=CREAM)

    rx = ox + cut.width + 36
    d.rectangle((rx - 16, 76, SW - 20, 76 + cut.height + 40), fill=PANEL, outline=INK, width=2)
    yy = 90
    d.text((rx, yy), "ONE FLOOR FROM ABOVE (the dormitory floor)", font=font(17), fill=GOLD)
    plan = floor_plan()
    img.alpha_composite(plan, (rx, yy + 30))
    d.rectangle((rx - 2, yy + 28, rx + plan.width + 1, yy + 30 + plan.height + 1), outline=INK, width=2)
    text_block(d, rx + plan.width + 20, yy + 30, [
        ("Every floor is a ring:", GOLD, 15),
        ("rooms on the outside, a gallery", CREAM, 13),
        ("round the shaft, and on some", CREAM, 13),
        ("floors a bridge across it.", CREAM, 13),
        ("", CREAM, 6),
        ("The gallery has no rail.", CREAM, 13),
        ("Vents on it spit heat (as in the", CREAM, 13),
        ("lava tube), and a knock-back", CREAM, 13),
        ("near the edge sends you to the", CREAM, 13),
        ("floor below, not into the lava.", CREAM, 13),
        ("", CREAM, 6),
        ("From any gallery you see the", CREAM, 13),
        ("other side across the shaft.", CREAM, 13),
    ])
    yy += 30 + plan.height + 22
    d.text((rx, yy), "THE NIGHT, PART TWO", font=font(17), fill=GOLD)
    text_block(d, rx, yy + 28, [
        ("1. The squad comes out of the lava tube into the drill yard (bottom floor) and fights", CREAM, 13),
        ("   the guards there, as already built.", CREAM, 13),
        ("2. Up the near-side stairs, floor by floor. The KY hackers wait on the galleries in pairs.", CREAM, 13),
        ("3. At the same time, Opto (played or shown in cuts) breaks his door: he heard the fight.", CREAM, 13),
        ("   He goes down the far side and meets Štipki on the bridge of the teachers' floor.", CREAM, 13),
        ("   His own fight: Ball Run, Ball Roll and Shield Link against Štipki.", CREAM, 13),
        ("4. Across the shaft the squad sees Opto fighting. Valach, the leader of the hackers,", CREAM, 13),
        ("   jumps the shaft to block them.", CREAM, 13),
        ("5. The two groups meet on the dormitory floor. Doors A, B and C open; Luka is behind C.", CREAM, 13),
        ("   Opto comes willingly: he has seen what the school is.", CREAM, 13),
    ])
    # the hackers
    hy = 76 + cut.height + 60
    d.text((24, hy), "THE KY HACKERS: six former pupils, now grown up (levels 8-12)", font=font(18), fill=GOLD)
    d.text((24, hy + 26), "Breecian like Olgra, who came out of the same school: a folk costume from a country not used yet, mixed "
                          "with the KY uniform (red tunic, white phoenix badge, black belt). A little wonky where the two do not fit.",
           font=font(13), fill=WHITE_D)
    cell = (SW - 48) // len(HACKERS)
    for i, (fn, name, land, lvl, lines) in enumerate(HACKERS):
        x = 24 + i * cell
        spr = fn().resize((24 * 4, 36 * 4), Image.NEAREST)
        d.rectangle((x, hy + 54, x + 104, hy + 54 + 152), fill=PANEL, outline=INK, width=2)
        img.alpha_composite(spr, (x + 4, hy + 58))
        d.text((x + 112, hy + 54), name, font=font(17), fill=WHITE)
        d.text((x + 112, hy + 76), "%s, lv %d" % (land, lvl), font=font(14), fill=GOLD)
        text_block(d, x + 112, hy + 98, [(l, CREAM, 12) for l in wrap(d, " ".join(lines), 12, cell - 122)])
    return img


if __name__ == "__main__":
    out = sheet().convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT)
    print("wrote", OUT)
