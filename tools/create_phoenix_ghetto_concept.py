#!/usr/bin/python3
"""Concept sheet for step 4 after Krpa: the MC goes into the Lenovijan ghetto (user's picks of
2026-11-25: over the lava, with the ground power; the poverty walk; the student's family).

art/concepts/phoenix_ghetto_concept.png:
- left: the south-east of Phoenix from the Phoenix concept (the checkpoint bridge, the lava
  channel, the ghetto), with the checkpoint's view, the MC's way round it, the crossing and
  the four places in the ghetto, spread out so the player walks between them;
- right: three ways the crossing can look and play, three candidates for the student's mother
  and two for his younger sister;
- bottom: the wall of names, the tent school, and the family's shack from the inside.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

import create_phoenix_concept as pc
from create_otpornik_concept import INK, canvas
from create_skamp_concept import person, dashed, shade
from create_phoenix_concept import (OBSIDIAN, OBS_MID, WHITE, WHITE_D, FLAG, GLOW, LAVA, LAVA_HOT, LENOV,
                                    BASALT, BASALT_LIGHT, CREAM, GOLD, refugee, shack, tent)
from create_phoenix_victory_concept import (BG, PANEL, RED_LINE, GREEN, SKIN, DARK, font, sprite, put, tag,
                                            text_block, assassin_student)

OUT = HERE / "art/concepts/phoenix_ghetto_concept.png"

# The part of the Phoenix map on the sheet, in map pixels.
CROP = (1112, 900, 1792, 1280)
CHECKPOINT = (1236, 1082)
CROSSING = (1196, 1236)
ROUTE = [(1118, 1040), (1122, 1120), (1132, 1190), (1160, 1230), (CROSSING[0] - 14, CROSSING[1])]
INSIDE = [(CROSSING[0] + 16, CROSSING[1]), (1262, 1220), (1300, 1150)]
PLACES = (
    (1, CROSSING, "the crossing"),
    (2, (1306, 1146), "wall of names"),
    (3, (1488, 1186), "soup line"),
    (4, (1688, 1100), "tent school"),
    (5, (1742, 1250), "the family's shack"),
)
WATCHER = (1150, 1010)
ASH = (110, 106, 104)


# ---------- the crossing, three ways ----------

def bank_scene():
    """A slice of the channel seen from above: city bank, lava, ghetto bank. 130 x 70."""
    img, d = canvas(130, 70)
    d.rectangle((0, 0, 130, 70), fill=(92, 70, 64))
    d.rectangle((84, 0, 130, 70), fill=ASH)
    d.rectangle((40, 0, 84, 70), fill=LAVA)
    for y in range(0, 70, 6):
        d.line((44, y, 80, y + 3), fill=LAVA_HOT)
    d.line((40, 0, 40, 70), fill=INK)
    d.line((84, 0, 84, 70), fill=INK)
    return img, d


def stone(d, x, y, hot=False):
    d.ellipse((x - 6, y - 5, x + 6, y + 5), fill=LAVA_HOT if hot else BASALT, outline=INK)
    d.ellipse((x - 3, y - 3, x + 2, y), fill=GLOW if hot else BASALT_LIGHT)


def crossing_stones():
    img, d = bank_scene()
    for i, x in enumerate((48, 62, 76)):
        stone(d, x, 34 + (i % 2) * 6)
    put(img, sprite("player_blue.png"), 26, 46)
    return img


def crossing_ridge():
    img, d = bank_scene()
    d.polygon([(38, 28), (86, 28), (86, 42), (38, 42)], fill=BASALT, outline=INK)
    for x in range(42, 84, 6):
        d.line((x, 29, x + 2, 41), fill=BASALT_LIGHT)
    d.line((38, 35, 86, 35), fill=OBS_MID)
    put(img, sprite("player_blue.png"), 52, 40)
    return img


def crossing_sinking():
    img, d = bank_scene()
    stone(d, 48, 34)                        # cooled, behind
    d.ellipse((42, 30, 54, 38), outline=LAVA_HOT)
    stone(d, 62, 38)                        # under the MC
    stone(d, 76, 34, hot=True)              # rising ahead
    put(img, sprite("player_blue.png"), 62, 40)
    return img


CROSSINGS = (
    (crossing_stones, "A", "Stepping stones",
     ["Three basalt stones rise out of the lava, glow,", "and cool to black. They stay, so the way back",
      "is the same. A short scene, no challenge."]),
    (crossing_ridge, "B", "A ridge",
     ["The bank humps up into a narrow ridge of rock", "across the channel. It stays: a hidden way in",
      "that the movement can use later (step 9)."]),
    (crossing_sinking, "C", "Stones that sink",
     ["Each stone rises under the next step and sinks", "behind. The player crosses while the patrol's",
      "lantern looks away; touching lava sends you back."]),
)


# ---------- the student's mother and sister ----------

def mother_scarf():
    """A: a headscarf and an apron over a faded green dress."""
    def extra(d):
        d.rectangle((4, 1, 11, 4), fill=(150, 60, 54))
        d.line((4, 5, 4, 8), fill=(150, 60, 54))
        d.line((11, 5, 11, 8), fill=(150, 60, 54))
        d.rectangle((6, 12, 10, 18), fill=(208, 200, 184))
        for y in range(18, 22):
            d.line((5, y, 11, y), fill=shade(LENOV, -16))
    return person((60, 40, 30), LENOV, shade(LENOV, -16), extra)


def mother_jacket():
    """B: grey hair; his cap in her hands."""
    def extra(d):
        for y in range(17, 22):
            d.line((5, y, 11, y), fill=(84, 76, 70))
        d.rectangle((10, 13, 13, 14), fill=(60, 64, 56))
        d.line((10, 15, 13, 15), fill=(46, 48, 42))
    return person((176, 172, 166), (110, 104, 98), (84, 76, 70), extra)


def mother_quarry():
    """C: a quarry worker still in her dusty work clothes, a kerchief round her neck."""
    def extra(d):
        for x, y in ((5, 11), (9, 13), (7, 15), (10, 17), (6, 19)):
            d.point((x, y), fill=(30, 26, 34))
        d.rectangle((6, 9, 10, 10), fill=(200, 160, 60))
    return person((40, 30, 26), (100, 84, 70), (66, 60, 56), extra)


def sister_braids():
    """A: about ten, two braids, a coat too big for her."""
    img = person((90, 60, 40), (120, 110, 90), (70, 66, 60), lambda d: (
        d.line((3, 4, 3, 10), fill=(90, 60, 40)), d.line((12, 4, 12, 10), fill=(90, 60, 40)),
        d.line((5, 18, 11, 18), fill=(120, 110, 90))))
    return img.resize((13, 19), Image.NEAREST)


def sister_scarf():
    """B: about fourteen, angry, wearing his scarf."""
    def extra(d):
        d.rectangle((6, 9, 10, 11), fill=(196, 188, 170))
        d.line((4, 6, 6, 7), fill=INK)
        d.line((9, 7, 11, 6), fill=INK)
    img = person((30, 26, 30), (90, 96, 110), (60, 60, 70), extra)
    return img.resize((14, 21), Image.NEAREST)


MOTHERS = (
    (mother_scarf, "A", ["Headscarf, apron, a faded green", "dress: the old Lenovijan green."]),
    (mother_jacket, "B", ["Grey hair, his cap in her hands.", "Older than her years."]),
    (mother_quarry, "C", ["Back from the obsidian quarry,", "still in her dusty work clothes."]),
)
SISTERS = (
    (sister_braids, "A", ["About ten. Doesn't understand", "yet; asks the MC to find him."]),
    (sister_scarf, "B", ["About fourteen, wears his scarf.", "Knows who the MC is. Furious."]),
)


# ---------- props and the shack ----------

def wall_of_names(width=120, height=56):
    """The sheet draws it 120 x 56; the game (build_phoenix_world.py) a smaller one."""
    img, d = canvas(width, height)
    d.rectangle((0, 8, width, height - 4), fill=(86, 80, 78), outline=INK)
    r = random.Random(5)
    for y in range(14, height - 6, 5):
        x = 4
        while x < width - 8:
            w = r.randint(6, 16)
            d.line((x, y, min(x + w, width - 4), y), fill=(196, 190, 176) if r.random() < .8 else LENOV)
            x += w + 3
    for x in (width * 14 // 120, width * 52 // 120, width * 96 // 120):   # candles and flowers at the foot
        d.rectangle((x, height - 10, x + 2, height - 4), fill=CREAM)
        d.point((x + 1, height - 11), fill=GLOW)
    d.rectangle((width // 2, 2, width // 2 + 12, 10), fill=LENOV, outline=INK)   # a small green flag
    return img


def tent_school():
    img, d = canvas(120, 64)
    d.polygon([(4, 30), (60, 4), (116, 30), (116, 34), (4, 34)], fill=(150, 140, 120), outline=INK)
    d.rectangle((8, 34, 112, 62), fill=(70, 64, 60), outline=INK)
    d.rectangle((40, 38, 80, 50), fill=(40, 52, 44), outline=INK)   # a blackboard
    d.line((44, 42, 70, 42), fill=WHITE_D)
    d.line((44, 46, 60, 46), fill=WHITE_D)
    for i, x in enumerate(range(20, 104, 14)):
        img.alpha_composite(refugee(40 + i).resize((10, 15), Image.NEAREST), (x, 47))
    return img


def family_shack():
    """Inside, 200 x 110."""
    img, d = canvas(200, 110)
    d.rectangle((0, 0, 200, 110), fill=(70, 64, 62), outline=INK, width=2)
    for y in range(10, 110, 10):
        d.line((2, y, 198, y), fill=(64, 58, 56))
    d.rectangle((0, 0, 200, 14), fill=(110, 100, 92), outline=INK)   # scrap wall
    d.rectangle((150, 18, 186, 40), fill=(60, 56, 58), outline=INK)  # stove and pipe
    d.rectangle((164, 0, 170, 18), fill=(60, 56, 58), outline=INK)
    d.rectangle((156, 22, 170, 30), fill=GLOW)
    d.rectangle((10, 60, 60, 80), fill=(140, 130, 110), outline=INK)  # the family's mattress
    d.rectangle((12, 62, 26, 70), fill=CREAM)
    d.rectangle((90, 80, 130, 96), fill=(120, 110, 90), outline=INK)  # his cot, made, empty
    d.rectangle((118, 82, 128, 86), fill=(60, 64, 56))               # his cap on it
    d.rectangle((80, 20, 120, 40), fill=CREAM, outline=INK)          # a child's drawing of Lenovija
    d.polygon([(82, 38), (92, 26), (104, 38)], fill=(90, 150, 80))
    d.polygon([(96, 38), (108, 28), (118, 38)], fill=(70, 130, 70))
    d.ellipse((108, 22, 114, 28), fill=GLOW)
    d.rectangle((40, 30, 60, 40), fill=(90, 70, 50), outline=INK)    # a table with two bowls
    for x in (44, 52):
        d.ellipse((x, 32, x + 5, 36), fill=CREAM)
    put(img, mother_scarf(), 50, 58)
    put(img, sister_braids(), 70, 58)
    put(img, sprite("player_blue.png"), 140, 70)
    d.rectangle((96, 100, 116, 110), fill=(150, 140, 120))           # the door
    return img


# ---------- the sheet ----------

def to_sheet(p, ox, oy, s):
    return ox + (p[0] - CROP[0]) * s, oy + (p[1] - CROP[1]) * s


def main():
    S = 2
    city = pc.exterior().crop(CROP)
    SW, SH = 2160, 1380
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: INTO THE LENOVIJAN GHETTO", font=font(22), fill=WHITE)
    d.text((24, 44), "Step 4 after Krpa. The checkpoint is closed after the attempt on Gregorio. The MC goes round "
                     "it, across the lava channel with the ground power, and sees how the Lenovijans live.",
           font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    big = city.resize((city.width * S, city.height * S), Image.NEAREST)
    img.alpha_composite(big, (ox, oy))
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(over)
    cx, cy = to_sheet(CHECKPOINT, ox, oy, S)
    # The guards watch the bridge and the banks next to it, not the alleys behind the houses.
    od.polygon([(cx, cy), (cx - 150, cy - 70), (cx - 150, cy + 90)], fill=(250, 220, 90, 60))
    od.polygon([(cx, cy), (cx + 120, cy - 90), (cx + 120, cy + 120)], fill=(250, 220, 90, 60))
    img.alpha_composite(over)
    d.rectangle((ox - 2, oy - 2, ox + big.width + 1, oy + big.height + 1), outline=INK, width=3)
    dashed(d, [to_sheet(p, ox, oy, S) for p in ROUTE], RED_LINE, dash=10, gap=6, width=3)
    a, b = to_sheet(ROUTE[-1], ox, oy, S), to_sheet(INSIDE[0], ox, oy, S)
    d.line((a, b), fill=GREEN, width=4)
    dashed(d, [to_sheet(p, ox, oy, S) for p in INSIDE], RED_LINE, dash=10, gap=6, width=3)
    for num, at, name in PLACES:
        x, y = to_sheet(at, ox, oy, S)
        d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=GOLD, outline=INK, width=2)
        d.text((x - 4, y - 8), str(num), font=font(15), fill=INK)
        tag(d, x, y + 26, name)
    tag(d, cx, cy - 40, "checkpoint: closed", fill=(250, 220, 90))
    wx, wy = to_sheet(WATCHER, ox, oy, S)
    put(img, refugee(3).resize((16, 24)), wx, wy, 2)
    tag(d, wx + 10, wy - 60, "grey coat (secret police, unseen)", fill=(190, 186, 180))
    # the beats
    y = oy + big.height + 20
    d.text((ox, y), "THE SCENE (proposal)", font=font(17), fill=GOLD)
    y = text_block(d, ox, y + 26, [
        ("1. After the offers the MC can walk to the checkpoint. The guards: \"No entry. President's orders since this", CREAM, 14),
        ("   morning.\" The yellow area is what they watch. The red line goes south behind the houses along the bank.", CREAM, 14),
        ("2. At the crossing (1) the MC raises the ground out of the lava (green) and crosses. One of the three ways, right.", CREAM, 14),
        ("3. Inside, the people know the MC's face from the speech. Some turn away, a few spit, one old man says thank you", CREAM, 14),
        ("   and means it badly. The wall of names (2), the soup line (3) and the tent school (4) are spread out, so the", CREAM, 14),
        ("   player walks the whole ghetto. Children follow the MC at a distance.", CREAM, 14),
        ("4. The family's shack (5), at the far end: the mother, the sister, his empty cot with his cap on it.", CREAM, 14),
        ("   The mother: \"They took my youngest to the KinderYouth school two years ago. The letters stopped.\"", CREAM, 14),
        ("   That is why the MC asks Veki to fly the Needle to the old school (the next scene, at the pad).", CREAM, 14),
        ("5. The MC crosses back. A grey coat on the city bank saw it all; the MC never sees him (step 6 pays it off).", CREAM, 14),
    ])
    # the props, the shack
    y += 10
    d.text((ox, y), "IN THE GHETTO (2x)", font=font(17), fill=GOLD)
    y += 30
    x = ox
    for build, label in ((wall_of_names, "2  the wall of names"),
                         (tent_school, "4  the tent school"),
                         (family_shack, "5  the family's shack, inside")):
        pic = build()
        pic = pic.resize((pic.width * 2, pic.height * 2), Image.NEAREST)
        img.alpha_composite(pic, (x, y + 22))
        d.text((x, y), label, font=font(13), fill=WHITE_D)
        x += max(pic.width, int(d.textlength(label, font=font(13)))) + 40
    # right column
    rx = ox + big.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    d.text((rx, 90), "THE CROSSING - pick one", font=font(18), fill=GOLD)
    y = 122
    for build, letter, name, lines in CROSSINGS:
        pic = build()
        pic = pic.resize((pic.width * 2, pic.height * 2), Image.NEAREST)
        img.alpha_composite(pic, (rx, y))
        d.rectangle((rx - 1, y - 1, rx + pic.width, y + pic.height), outline=INK, width=2)
        d.text((rx + pic.width + 18, y + 4), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + pic.width + 18, y + 30, [(t, WHITE_D, 13) for t in lines])
        y += pic.height + 22
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    d.text((rx, y + 12), "THE MOTHER - pick one", font=font(18), fill=GOLD)
    y += 46
    x = rx
    for build, letter, lines in MOTHERS:
        spr = build()
        img.alpha_composite(spr.resize((spr.width * 5, spr.height * 5), Image.NEAREST), (x, y))
        d.text((x + 88, y + 4), letter, font=font(16), fill=WHITE)
        text_block(d, x, y + 128, [(t, WHITE_D, 12) for t in lines])
        x += 250
    y += 180
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    d.text((rx, y + 12), "THE SISTER - pick one", font=font(18), fill=GOLD)
    y += 46
    x = rx
    for build, letter, lines in SISTERS:
        spr = build()
        img.alpha_composite(spr.resize((spr.width * 5, spr.height * 5), Image.NEAREST), (x, y + 120 - spr.height * 5))
        d.text((x + 88, y + 4), letter, font=font(16), fill=WHITE)
        text_block(d, x, y + 128, [(t, WHITE_D, 12) for t in lines])
        x += 250
    big_s = assassin_student()
    img.alpha_composite(big_s.resize((80, 120), Image.NEAREST), (x + 20, y))
    text_block(d, x + 10, y + 128, [("for reference: him", WHITE_D, 12)])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    main()
