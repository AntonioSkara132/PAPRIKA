#!/usr/bin/python3
"""Concept sheet for storming the new KinderYouth school under the volcano on Phoenix
(user, 2026-11-27: "the next step is storming the KY inside the volcano").

art/concepts/phoenix_ky_volcano_concept.png:
- the volcano cut open, with the school inside it: gate, drill yard, dormitories, great hall,
  Opto's room, and the lava tube that is the quiet way in;
- the night in two parts (user's picks): the Lenovijan fighters, Donat, Olgra and the MC go in
  tonight, first quietly through the lava tube, then a pitched fight through the halls; the goal
  is to free the children and reach Opto;
- three candidates for the quiet way in.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK
from create_phoenix_concept import (BASALT, BASALT_LIGHT, BASALT_DARK, LAVA, LAVA_HOT, LAVA_DEEP, OBSIDIAN, OBS_MID,
                                    WHITE, WHITE_D, FLAG, FLAG_D, GLOW, CREAM, GOLD, ASH, ASH_DARK, CRUST, STEEL)
from create_phoenix_victory_concept import BG, PANEL, RED_LINE, font, sprite, put, tag, text_block

OUT = HERE / "art/concepts/phoenix_ky_volcano_concept.png"
CONE = (255, 214, 96, 70)


def sky(d, w, h):
    for y in range(h):
        t = y / h
        d.line((0, y, w, y), fill=(int(36 + 70 * t), int(28 + 20 * t), int(44 - 8 * t)))


def lit_window(d, x, y):
    d.rectangle((x, y, x + 3, y + 4), fill=GLOW, outline=INK)


def cutaway():
    """The volcano cut in half, with the school in its heart (360 x 300, shown at 2x)."""
    img = Image.new("RGBA", (360, 300), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    sky(d, 360, 300)
    rnd = random.Random(77)
    # ash clouds
    for _ in range(14):
        x, y = rnd.randrange(0, 360), rnd.randrange(8, 70)
        d.ellipse((x, y, x + rnd.randrange(30, 70), y + rnd.randrange(8, 16)), fill=(96, 82, 90))
    # the mountain
    d.polygon([(0, 300), (92, 70), (126, 54), (234, 54), (268, 70), (360, 300)], fill=BASALT_LIGHT, outline=INK)
    for _ in range(60):
        x, y = rnd.randrange(10, 350), rnd.randrange(80, 296)
        d.line((x, y, x + rnd.randrange(3, 9), y + 1), fill=BASALT)
    # crater and its glow, and smoke rising
    d.polygon([(126, 54), (234, 54), (214, 66), (146, 66)], fill=LAVA_DEEP, outline=INK)
    d.rectangle((158, 56, 202, 62), fill=LAVA)
    for i in range(8):
        d.ellipse((168 + i * 4 - (i % 3) * 3, 44 - i * 5, 184 + i * 5, 52 - i * 5), fill=(90, 76, 84))
    # the cavity (cut open): the school
    d.rectangle((84, 112, 276, 286), fill=OBSIDIAN, outline=INK, width=2)
    # great hall at the top, pupils reciting
    d.rectangle((136, 118, 224, 150), fill=(96, 40, 40), outline=INK)
    d.rectangle((136, 118, 224, 124), fill=FLAG_D)
    for x in range(144, 218, 9):
        d.rectangle((x, 138, x + 4, 146), fill=(210, 180, 150), outline=INK)
    d.rectangle((176, 122, 184, 132), fill=FLAG, outline=INK)
    # Opto's room, off the hall
    d.rectangle((234, 126, 266, 156), fill=(70, 50, 70), outline=INK)
    d.rectangle((240, 146, 250, 152), fill=(150, 110, 90), outline=INK)
    lit_window(d, 256, 134)
    # dormitory tiers, left
    for i, y in enumerate((120, 152, 184)):
        d.rectangle((92, y, 128, y + 26), fill=(84, 62, 68), outline=INK)
        for x in (98, 108, 118):
            d.rectangle((x, y + 14, x + 6, y + 21), fill=(150, 120, 110), outline=INK)
            lit_window(d, x + 1, y + 5)
    # drill yard: a wide cavern with the flag
    d.rectangle((140, 186, 250, 252), fill=(60, 46, 58), outline=INK)
    d.line((140, 252, 250, 252), fill=ASH, width=2)
    for x in range(150, 245, 14):
        d.rectangle((x, 238, x + 3, 251), fill=(210, 180, 150), outline=INK)
    d.line((195, 186, 195, 208), fill=ASH_DARK, width=2)
    d.rectangle((196, 188, 206, 196), fill=FLAG, outline=INK)
    # the gate and the front stair, left slope
    d.rectangle((84, 244, 140, 270), fill=(70, 56, 64), outline=INK)
    d.rectangle((66, 250, 86, 272), fill=BASALT_DARK, outline=INK)
    d.rectangle((62, 262, 90, 276), fill=BASALT, outline=INK)
    for k in range(4):
        d.line((98, 270 - k * 4, 130, 270 - k * 4), fill=ASH_DARK)
    # lava below the school, and the lava tube from the quarry side
    d.rectangle((84, 268, 276, 286), fill=LAVA_DEEP, outline=INK)
    for x in range(90, 270, 12):
        d.line((x, 274, x + 7, 274), fill=LAVA_HOT)
    tube = [(300, 236), (284, 226), (276, 230), (268, 252), (256, 262), (236, 262), (210, 262), (170, 262), (144, 258), (130, 236), (126, 200), (126, 164)]
    for a, b in zip(tube, tube[1:]):
        d.line((a, b), fill=INK, width=8)
    for a, b in zip(tube, tube[1:]):
        d.line((a, b), fill=(120, 54, 38), width=4)
    d.ellipse((294, 228, 310, 244), fill=BASALT_DARK, outline=INK)  # the mouth on the quarry slope
    for k in range(5):
        d.line((300, 262 - k * 6, 360, 288 - k * 6), fill=BASALT, width=1)   # quarry terraces
    d.rectangle((330, 232, 352, 238), fill=ASH, outline=INK)
    # the road up from the city to the gate
    d.polygon([(0, 282), (66, 268), (66, 276), (0, 300)], fill=ASH, outline=INK)
    # the people: the stormers at the tube mouth, a sentry at the gate
    put(img, sprite("player_blue.png"), 318, 252)
    put(img, sprite("smokva/donat.png"), 332, 258)
    put(img, sprite("phoenix/olgra.png"), 306, 258)
    put(img, sprite("phoenix/soldier_cossack.png"), 56, 282)
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


def mini_adit():
    """A: the old quarry adit: a mine drift off the obsidian terraces."""
    img = Image.new("RGBA", (150, 96), BASALT_DARK)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 149, 95), fill=(40, 32, 40))
    d.rectangle((0, 62, 149, 95), fill=(70, 58, 62), outline=INK)
    for x in range(8, 150, 26):
        d.rectangle((x, 26, x + 4, 62), fill=(122, 80, 52), outline=INK)
        d.rectangle((x - 2, 24, x + 30, 28), fill=(122, 80, 52), outline=INK)
    d.rectangle((16, 66, 60, 70), fill=(110, 110, 120), outline=INK)  # rails
    d.rectangle((70, 50, 86, 62), fill=(150, 100, 70), outline=INK)    # a cart
    d.rectangle((120, 34, 134, 62), fill=GLOW, outline=INK)            # the glow at the far end
    put(img, sprite("player_blue.png"), 30, 82)
    put(img, sprite("smokva/donat.png"), 46, 86)
    return img.resize((264, 169), Image.NEAREST)


def mini_tube():
    """B: the lava tube: a crust walk beside the river, glowing, with a patrol crossing."""
    img = Image.new("RGBA", (150, 96), BASALT_DARK)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, 149, 95), fill=(38, 28, 38))
    d.rectangle((0, 46, 149, 70), fill=LAVA_DEEP, outline=INK)
    for x in range(4, 150, 14):
        d.line((x, 56, x + 8, 56), fill=LAVA_HOT)
    d.rectangle((0, 70, 149, 95), fill=BASALT, outline=INK)   # the walk
    d.rectangle((0, 30, 149, 46), fill=BASALT_LIGHT)
    for x in range(10, 150, 30):
        d.polygon([(x, 30), (x + 8, 30), (x + 4, 44)], fill=BASALT_DARK)  # stalactites
    cone = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(cone).polygon([(104, 80), (60, 70), (60, 94)], fill=CONE)
    img.alpha_composite(cone)
    put(img, sprite("phoenix/soldier_cossack.png"), 108, 92)
    put(img, sprite("player_blue.png"), 22, 92)
    put(img, sprite("phoenix/olgra.png"), 38, 92)
    return img.resize((264, 169), Image.NEAREST)


def mini_gate():
    """C: the front gate: the Lenovijans make a noise at the front while three slip round the side."""
    img = Image.new("RGBA", (150, 96), (60, 40, 48))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 70, 149, 95), fill=ASH_DARK)
    d.rectangle((84, 30, 126, 76), fill=BASALT, outline=INK)
    d.rectangle((98, 48, 112, 76), fill=BASALT_DARK, outline=INK)
    d.rectangle((92, 22, 118, 30), fill=FLAG, outline=INK)
    put(img, sprite("phoenix/soldier_cossack.png"), 92, 82)
    put(img, sprite("phoenix/soldier_cossack.png"), 120, 82)
    for x in (18, 28, 38, 12):
        put(img, sprite("phoenix/citizen_%d.png" % (x % 5)), x, 88)
    d.rectangle((50, 30, 56, 36), fill=LAVA_HOT, outline=INK)  # a torch thrown
    put(img, sprite("player_blue.png"), 70, 72)
    return img.resize((264, 169), Image.NEAREST)


def mini_fight():
    """Part two: the yard: Lenovijan fighters, Donat and Olgra against the school guards."""
    img = Image.new("RGBA", (200, 110), (60, 46, 58))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 90, 199, 109), fill=ASH_DARK)
    d.line((100, 20, 100, 60), fill=ASH_DARK, width=2)
    d.rectangle((101, 22, 111, 30), fill=FLAG, outline=INK)
    for i, x in enumerate((140, 156, 172, 148, 164)):
        put(img, sprite("phoenix/soldier_cossack.png" if i % 2 else "phoenix/soldier_chokha.png"), x, 74 + (i % 3) * 8)
    for i, x in enumerate((20, 32, 44, 26)):
        put(img, sprite("phoenix/citizen_%d.png" % (i % 5)), x, 78 + (i % 3) * 8)
    put(img, sprite("smokva/donat.png"), 76, 82)
    put(img, sprite("phoenix/olgra.png"), 64, 94)
    put(img, sprite("player_blue.png"), 88, 98)
    return img.resize((400, 220), Image.NEAREST)


def sheet():
    SW, SH = 1700, 1010
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: STORMING THE KINDERYOUTH SCHOOL UNDER THE VOLCANO", font=font(22), fill=WHITE)
    d.text((24, 44), "The same night as the escape. Lenovijan fighters, Donat, Olgra and the MC go in. Part one is the quiet way in, "
                     "part two the fight through the halls. The goal: free the children and reach Opto.", font=font(14), fill=WHITE_D)
    sc = cutaway()
    ox, oy = 24, 76
    img.alpha_composite(sc, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + sc.width + 1, oy + sc.height + 1), outline=INK, width=3)
    for x, y, txt in ((152, 560, "1 Front gate"), (604, 440, "2 Lava tube"), (390, 440, "3 Drill yard"), (220, 436, "4 Dormitories"),
                      (360, 272, "5 Great hall"), (500, 322, "6 Opto")):
        tag(d, ox + x, oy + y, txt)
    y = oy + sc.height + 22
    d.text((ox, y), "THE NIGHT", font=font(17), fill=GOLD)
    text_block(d, ox, y + 26, [
        ("1. In the shack, after Olgra's story, the ghetto fighters come in one by one:", CREAM, 14),
        ("   men and women who have hidden swords and spears since the speech.", CREAM, 14),
        ("   They have waited years for a way against Gregorio. The MC is it.", CREAM, 14),
        ("2. Gregorio does the transfer tomorrow night. Opto is in the school, and", CREAM, 14),
        ("   so are the children from Skrapa, Luka among them. It has to be tonight.", CREAM, 14),
        ("3. PART ONE, the quiet way in (right): the fighters draw the sentries to the", CREAM, 14),
        ("   front gate, and the MC, Donat and Olgra go in by the quarry adit and the", CREAM, 14),
        ("   lava tube, past patrols that see in cones as before.", CREAM, 14),
        ("4. PART TWO: the signal, and the Lenovijans storm the yard. A real-time", CREAM, 14),
        ("   fight with allies: the guards and instructors are Breecian, level 6-9.", CREAM, 14),
        ("   Through the yard and up the dormitory stairs, opening each door.", CREAM, 14),
        ("5. Opto, in the room off the great hall, will not simply come with you.", CREAM, 14),
        ("   Veki, back from Skrapa with the Needle, comes later (next step).", CREAM, 14),
    ])
    rx = ox + sc.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    yy = 90
    d.text((rx, yy), "PART ONE - one route, three stages (the three ways in, joined)", font=font(18), fill=GOLD)
    yy += 30
    picks = (
        (mini_gate(), "1  The front gate (cutscene)", ["The ghetto fighters make noise at the", "front. The sentries go to the gate, and", "the way round the side is left thin.", "Not walked: only the result is."]),
        (mini_adit(), "2  The quarry adit (walked)", ["The three climb the obsidian terraces", "and go in through an old mine drift with", "rails and a cart. Dark and short, no", "patrols: the sentries are at the gate."]),
        (mini_tube(), "3  The lava tube (walked)", ["The drift opens onto a walk beside a lava", "river. Patrols with cones as in the", "escape, heat to keep away from, and", "the way comes out inside the school."]),
    )
    px = rx
    for pic, title, lines in picks:
        img.alpha_composite(pic, (px, yy))
        d.rectangle((px - 2, yy - 2, px + pic.width + 1, yy + pic.height + 1), outline=INK, width=2)
        d.text((px, yy + pic.height + 8), title, font=font(15), fill=WHITE)
        text_block(d, px, yy + pic.height + 32, [(l, CREAM, 12) for l in lines])
        px += pic.width + 20
    yy += 169 + 120
    d.line((rx, yy, SW - 40, yy), fill=INK, width=2)
    yy += 16
    d.text((rx, yy), "PART TWO - the yard and the halls", font=font(18), fill=GOLD)
    yy += 30
    fight = mini_fight()
    img.alpha_composite(fight, (rx, yy))
    d.rectangle((rx - 2, yy - 2, rx + fight.width + 1, yy + fight.height + 1), outline=INK, width=2)
    text_block(d, rx + fight.width + 24, yy, [
        ("The yard", GOLD, 15),
        ("Real time, like the fleet battle's boarding: the MC, Donat", CREAM, 13),
        ("and Olgra in the line with a dozen Lenovijans. Guards in", CREAM, 13),
        ("red coats and black shakos, instructors with batons. No", CREAM, 13),
        ("guns: swords, spears, bows. Donat holds a door, Olgra", CREAM, 13),
        ("hears the guards behind it and calls them.", CREAM, 13),
        ("", CREAM, 8),
        ("The halls", GOLD, 15),
        ("After the yard: the dormitory doors one by one (a key", CREAM, 13),
        ("from the guard room), the children led out down the", CREAM, 13),
        ("stair, and the great hall where Opto waits.", CREAM, 13),
    ])
    yy += fight.height + 28
    d.text((rx, yy), "WHAT IS NEW AND WHAT IS REUSED", font=font(15), fill=GOLD)
    text_block(d, rx, yy + 24, [
        ("New to draw: the volcano interior (tube, yard, dormitory stair, great hall, Opto's room), pupils as small sprites.", CREAM, 13),
        ("Reused: Phoenix's red stone and lava palette, the guards and cones of the escape, the Lenovijans of the ghetto.", CREAM, 13),
        ("Opto is not a fight: he is a talk, and what he says decides whether the transfer is stopped tomorrow.", CREAM, 13),
    ])
    return img


if __name__ == "__main__":
    out = sheet().convert("RGB")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT)
    print("wrote", OUT)
