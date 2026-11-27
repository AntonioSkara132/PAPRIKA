#!/usr/bin/python3
"""Concept sheets for the start of the Breecia chapter after Krpa (steps 1-3 of the order the
user approved on 2026-11-25).

Sheet 1, art/concepts/phoenix_victory_concept.png: the victory speech on the palace square.
Gregorio speaks from the balcony over the portal with two Admins and General the dog; the
Lastans and the eight Krpa kids stand on the palace steps; the crowd fills the square, with
guards at the portal. A Lenovijan in the crowd tries to kill Gregorio (red dashed line). The
right side shows three candidates for the assassin and three ways the attempt can fail.

Sheet 2, art/concepts/phoenix_ship_offer_concept.png: Malko shows Veki a Breecian courier ship
in a spaceport hangar. The right side shows three candidates for the ship.

It uses the Phoenix concept tools and sprites. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent.parent
MAIN = HERE
sys.path.insert(0, str(MAIN / "tools"))

from create_otpornik_concept import INK, canvas
from create_skamp_concept import person, dashed, shade
from create_phoenix_concept import (REDS, OBSIDIAN, OBS_MID, OBS_SHEEN, WHITE, WHITE_D, FLAG, FLAG_D, GLOW,
                                    GLASS, STEEL, STEEL_DARK, LAVA, LAVA_HOT, LENOV, PAVE, PAVE_DARK,
                                    BASALT, BASALT_LIGHT, CREAM, GOLD, palace, banner, citizen, brazier,
                                    red_wall, refugee)

ART = MAIN / "assets/art"
OUT_SPEECH = HERE / "art/concepts/phoenix_victory_concept.png"
OUT_OFFER = HERE / "art/concepts/phoenix_ship_offer_concept.png"

BG = (40, 34, 58)
PANEL = (58, 50, 72)
SKY = (52, 36, 44)
SKY_LOW = (96, 50, 40)
RED_LINE = (226, 56, 48)
GREEN = (60, 220, 90)
SKIN = (220, 167, 120)
DARK = (44, 40, 46)
GREY = (150, 146, 142)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def sprite(path):
    return Image.open(ART / path).convert("RGBA")


def put(img, spr, x, feet, scale=1):
    """Paste a sprite with its bottom centre at (x, feet)."""
    if scale != 1:
        spr = spr.resize((spr.width * scale, spr.height * scale), Image.NEAREST)
    box = spr.getbbox() or (0, 0, spr.width, spr.height)
    spr = spr.crop(box)
    img.alpha_composite(spr, (int(x - spr.width / 2), int(feet - spr.height)))


def tag(d, x, y, text, fill=GOLD):
    f = font(13)
    w = d.textlength(text, font=f)
    d.rounded_rectangle((x - w / 2 - 5, y - 9, x + w / 2 + 5, y + 9), 4, fill=fill, outline=INK, width=2)
    d.text((x - w / 2, y - 7), text, font=f, fill=INK)


def text_block(d, x, y, lines, width_px=None):
    """Lines are (text, colour, size); returns the y under the block."""
    for txt, col, size in lines:
        d.text((x, y), txt, font=font(size), fill=col)
        y += size + 6
    return y


# ---------- the assassin candidates (16x24, recoloured plain body) ----------

def assassin_student():
    """A: a young Lenovijan in a worn green jacket, a cap, a scarf over the mouth, a short bow
    (user, 2026-11-25: there are no guns in the game)."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=(60, 64, 56))           # flat cap
        d.line((4, 4, 12, 4), fill=(46, 48, 42))                 # its peak
        d.rectangle((6, 7, 10, 9), fill=(196, 188, 170))         # scarf over the mouth
        d.point((10, 10), fill=(196, 188, 170))
        for y in (11, 13, 15):                                   # patched jacket
            d.point((6, y), fill=shade(LENOV, -20))
        d.rectangle((8, 12, 9, 13), fill=(120, 100, 80))         # a patch
        bow = (120, 84, 48)                                      # short bow in the left hand
        d.line((14, 9, 15, 11), fill=bow)
        d.line((15, 11, 15, 15), fill=bow)
        d.line((15, 15, 14, 17), fill=bow)
        d.line((13, 10, 13, 16), fill=(210, 204, 190))           # its string
    return person((60, 40, 30), LENOV, (70, 66, 60), extra)


def assassin_widow():
    """B: an old Lenovijan woman in a dark shawl with flowers for the President; the pistol is
    in the bouquet."""
    def extra(d):
        shawl = (54, 50, 66)
        d.rectangle((4, 2, 11, 4), fill=shawl)                   # shawl over the head
        d.line((4, 5, 4, 9), fill=shawl)
        d.line((11, 5, 11, 9), fill=shawl)
        for y in range(9, 13):                                   # and over the shoulders
            d.line((3, y, 12, y), fill=shawl)
        d.line((5, 7, 6, 7), fill=shade(SKIN, -30))              # wrinkles
        for y in range(16, 22):                                  # a long skirt
            d.line((5, y, 11, y), fill=(72, 60, 58))
        d.line((12, 12, 12, 15), fill=(70, 120, 60))             # stems
        for x, y, c in ((11, 10, (230, 60, 60)), (13, 10, WHITE), (12, 9, (236, 200, 70)),
                        (13, 11, (230, 60, 60)), (11, 11, WHITE)):
            d.point((x, y), fill=c)
        d.point((12, 14), fill=DARK)                             # the pistol grip in the stems
    return person((200, 196, 190), (96, 104, 90), (72, 60, 58), extra)


def assassin_worker():
    """C: a quarry worker with obsidian dust on his clothes, a hard hat, and a home-made bomb
    with a lit fuse."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=(200, 160, 60))          # hard hat
        d.line((3, 4, 12, 4), fill=(170, 130, 40))
        for x, y in ((5, 11), (9, 13), (7, 15), (10, 11), (6, 14)):
            d.point((x, y), fill=(30, 26, 34))                   # obsidian dust
        d.rectangle((11, 12, 14, 15), fill=(110, 96, 80), outline=INK)  # the bomb, a tin box
        d.line((13, 11, 14, 9), fill=(200, 190, 170))            # fuse
        d.point((14, 8), fill=LAVA_HOT)
        d.point((15, 8), fill=LAVA)
    return person((30, 26, 30), (82, 74, 70), (60, 56, 52), extra)


ASSASSINS = (
    (assassin_student, "A", "The student",
     ["Young, from the ghetto. Faded green jacket", "(the old Lenovijan flag), scarf over his face.",
      "Draws a short bow on the balcony.",
      "Could be the link to the ghetto movement", "that later helps Donat."]),
    (assassin_widow, "B", "The widow",
     ["An old woman lets through the guards with", "flowers for the President. The pistol is in",
      "the bouquet. Lost her family in the war.",
      "The crowd does not expect her."]),
    (assassin_worker, "C", "The quarry worker",
     ["Works the obsidian quarry with a worker's", "pass. Throws a home-made bomb at the",
      "steps under the balcony, where the Lastans", "and the kids stand, so they are in danger too."]),
)

FAILS = (
    ("1", "The MC stops it",
     ["The MC reacts first (a quick power or a shove).", "Gregorio calls the MC a hero of Breecia.",
      "Later, in the ghetto, the MC learns who they saved."]),
    ("2", "An Admin stops it",
     ["An Admin on the balcony stops the shot or the bomb.", "It shows the Admins' strength before",
      "the final fight against the KUD."]),
    ("3", "Olgra heard the plot",
     ["Olgra heard it through a wall the night before;", "the guards are waiting and take the assassin.",
      "She is Lenovijan too, which hurts more later."]),
)


# ---------- sheet 1: the victory speech ----------

def speech_scene():
    """The palace square in game pixels, 440 x 340."""
    W, H = 440, 340
    img = Image.new("RGBA", (W, H), SKY)
    d = ImageDraw.Draw(img)
    for y in range(0, 120):                                      # the evening glow of the volcano
        t = y / 120
        d.line((0, y, W, y), fill=tuple(int(SKY[i] + (SKY_LOW[i] - SKY[i]) * t) for i in range(3)))
    d.polygon([(330, 120), (380, 40), (402, 40), (440, 110), (440, 120)], fill=BASALT, outline=INK)
    d.ellipse((380, 34, 402, 44), fill=LAVA, outline=(120, 40, 20))
    pal = palace()
    img.alpha_composite(pal, (0, 0))
    bx, by = pal.info["balcony"]
    # the square
    d.rectangle((0, 246, W, H), fill=PAVE)
    for y in range(252, H, 8):
        d.line((0, y, W, y), fill=PAVE_DARK)
        for x in range((y // 8) % 2 * 10, W, 20):
            d.line((x, y - 8, x, y), fill=PAVE_DARK)
    # the balcony: Gregorio speaking, two Admins, the dog
    put(img, sprite("phoenix/malko.png"), bx - 32, by - 2)
    put(img, sprite("phoenix/stipki.png"), bx + 32, by - 2)
    put(img, sprite("phoenix/general.png"), bx + 18, by - 2)
    put(img, sprite("phoenix/gregorio.png"), bx, by - 2)
    d.line((bx + 9, by - 26, bx + 11, by - 32), fill=INK)        # raised hand
    # guards at the portal
    put(img, sprite("phoenix/soldier_cossack.png"), 184, 246)
    put(img, sprite("phoenix/soldier_chokha.png"), 256, 246)
    # the Lastans on the steps, west; the kids, east
    for i, path in enumerate(("player_blue.png", "skamp/opto.png", "smokva/donat.png", "iskra/npcs/veki.png")):
        put(img, sprite(path), 150 - i * 15, 248 - (3 - min(i, 3)) * 0)
    for i in range(8):
        put(img, sprite("krpa/kid_%d.png" % i), 272 + i * 11, 247)
    # braziers on the square
    for x in (30, 410):
        put(img, brazier(), x, 262)
    # the crowd, in rows
    rng = random.Random(4)
    for row, feet in enumerate((276, 296, 318, 340)):
        for x in range(10 + row * 5 % 11, W - 6, 13 + row % 2):
            if row == 1 and abs(x - 330) < 12:
                continue
            near = abs(x - 330) < 60 and rng.random() < .6       # refugees stand round the assassin
            put(img, (refugee if near else citizen)(rng.randint(0, 999)), x + rng.randint(-2, 2), feet)
            if rng.random() < .15:                               # a small flag held up
                fx = x + 6
                d.line((fx, feet - 26, fx, feet - 16), fill=INK)
                d.rectangle((fx + 1, feet - 26, fx + 7, feet - 22), fill=FLAG)
                d.line((fx + 1, feet - 24, fx + 7, feet - 24), fill=WHITE)
    # the assassin (candidate A on the plan)
    ax, af = 330, 296
    put(img, assassin_student(), ax, af)
    return img, (bx, by - 22), (ax + 6, af - 12)


def sheet_speech():
    S = 2
    scene, target, shooter = speech_scene()
    SW, SH = 1720, 1010
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: THE VICTORY SPEECH AND THE ATTEMPT ON GREGORIO", font=font(22), fill=WHITE)
    d.text((24, 44), "Steps 1-2 after Krpa: the kids come home, Gregorio thanks the Lastans as friends of Breecia, "
                     "and a Lenovijan in the crowd tries to kill him. It fails.", font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    big = scene.resize((scene.width * S, scene.height * S), Image.NEAREST)
    img.alpha_composite(big, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + big.width + 1, oy + big.height + 1), outline=INK, width=3)
    tx, ty = ox + target[0] * S, oy + target[1] * S
    sx, sy = ox + shooter[0] * S, oy + shooter[1] * S
    dashed(d, [(sx, sy), (tx + 8, ty + 10)], RED_LINE, dash=10, gap=6, width=3)
    d.ellipse((sx - 8, sy - 8, sx + 8, sy + 8), outline=RED_LINE, width=3)
    for x, y, t in ((tx, ty - 58, "G  Gregorio"), (ox + 120 * S, oy + 196 * S, "L  Lastans"),
                    (ox + 310 * S, oy + 202 * S, "K  Krpa kids"), (sx + 30, sy - 70, "A  assassin"),
                    (ox + 220 * S, oy + 214 * S, "guards"), (ox + 220 * S, oy + 125 * S, "Malko  Stipki  General")):
        tag(d, x, y, t)
    # under the scene: the beats
    y = oy + big.height + 22
    d.text((ox, y), "THE SCENE", font=font(17), fill=GOLD)
    y = text_block(d, ox, y + 26, [
        ("1. The Lasta lands with the kids; Malko meets them and leads a second parade to the palace square.", CREAM, 14),
        ("2. The Lastans and the kids stand on the palace steps. Gregorio speaks from the balcony:", CREAM, 14),
        ("   the Lastans are friends of Breecia, the KinderYouth are home, Julius is beaten.", CREAM, 14),
        ("3. In the middle of the speech the assassin acts (red line). The square panics.", CREAM, 14),
        ("4. The guards drag the assassin off through the portal. Gregorio carries on:", CREAM, 14),
        ("   \"You see what the Lenovijans are. This is why Breecia must stay strong.\" The crowd cheers;", CREAM, 14),
        ("   the refugees in the crowd go quiet, and the MC notices. This leads to the ghetto visit (step 4).", CREAM, 14),
    ])
    # right column: the candidates
    rx = ox + big.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    d.text((rx, 90), "THE ASSASSIN - pick one", font=font(18), fill=GOLD)
    y = 122
    for build, letter, name, lines in ASSASSINS:
        spr = build()
        big_s = spr.resize((spr.width * 5, spr.height * 5), Image.NEAREST)
        img.alpha_composite(big_s, (rx, y))
        d.text((rx + 100, y + 4), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + 100, y + 30, [(t, WHITE_D, 13) for t in lines])
        y += 136
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    d.text((rx, y + 12), "HOW IT FAILS - pick one", font=font(18), fill=GOLD)
    y += 46
    for num, name, lines in FAILS:
        d.ellipse((rx, y, rx + 22, y + 22), fill=GOLD, outline=INK, width=2)
        d.text((rx + 7, y + 3), num, font=font(14), fill=INK)
        d.text((rx + 34, y + 2), name, font=font(16), fill=WHITE)
        y = text_block(d, rx + 34, y + 26, [(t, WHITE_D, 13) for t in lines]) + 10
    OUT_SPEECH.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT_SPEECH)
    print(OUT_SPEECH.relative_to(HERE))


# ---------- sheet 2: Malko's ship offer ----------

def ship_swift():
    """A: a needle-shaped fast courier: black obsidian plates, a red band, a white cockpit fin."""
    img, d = canvas(150, 60)
    hull = [(4, 34), (30, 24), (120, 22), (148, 30), (120, 40), (30, 44)]
    d.polygon(hull, fill=OBSIDIAN, outline=INK)
    for x in range(36, 120, 12):
        d.line((x, 24, x - 3, 42), fill=OBS_MID)
    d.polygon([(20, 32), (130, 29), (130, 33), (20, 37)], fill=FLAG)
    d.line((24, 34, 128, 31), fill=WHITE)
    d.polygon([(84, 22), (96, 8), (112, 8), (114, 22)], fill=WHITE, outline=INK)
    d.rectangle((98, 11, 110, 16), fill=GLASS, outline=INK)
    d.polygon([(30, 24), (16, 10), (24, 10), (46, 23)], fill=OBS_MID, outline=INK)   # tail fin
    d.polygon([(30, 44), (14, 56), (22, 56), (46, 43)], fill=OBS_MID, outline=INK)
    d.ellipse((0, 29, 10, 39), fill=LAVA, outline=INK)
    return img


def ship_mule():
    """B: a short, deep courier with a big hold and two oversized engines, built to run blockades."""
    img, d = canvas(150, 70)
    d.rounded_rectangle((26, 16, 128, 58), 10, fill=OBSIDIAN, outline=INK, width=1)
    d.polygon([(128, 18), (148, 32), (148, 44), (128, 56)], fill=OBS_MID, outline=INK)
    d.rectangle((116, 26, 136, 34), fill=GLASS, outline=INK)
    d.rectangle((26, 34, 128, 40), fill=FLAG)
    d.line((26, 37, 128, 37), fill=WHITE)
    d.rectangle((50, 42, 100, 56), fill=STEEL_DARK, outline=INK)                    # hold door
    for x in range(54, 100, 8):
        d.line((x, 43, x, 55), fill=STEEL)
    for y in (16, 46):                                                             # engines
        d.rounded_rectangle((2, y, 32, y + 14), 5, fill=STEEL_DARK, outline=INK)
        d.ellipse((-2, y + 2, 8, y + 12), fill=LAVA, outline=INK)
    return img


def ship_lenovijan():
    """C: an older Lenovijan ship that Breecia took in the war and repainted; faded green shows
    where the new red paint has chipped."""
    img, d = canvas(150, 64)
    hull = [(6, 36), (24, 20), (110, 18), (146, 34), (112, 50), (24, 50)]
    d.polygon(hull, fill=shade(LENOV, -10), outline=INK)
    d.polygon([(10, 36), (24, 24), (108, 22), (138, 34), (108, 46), (24, 46)], fill=FLAG_D)
    rng = random.Random(7)
    for _ in range(14):                                                            # chipped paint
        x, y = rng.randint(30, 120), rng.randint(26, 44)
        d.rectangle((x, y, x + rng.randint(2, 5), y + rng.randint(1, 3)), fill=LENOV)
    d.line((24, 34, 136, 34), fill=WHITE)
    d.ellipse((104, 24, 126, 34), fill=GLASS, outline=INK)
    d.rectangle((40, 8, 54, 20), fill=shade(LENOV, -10), outline=INK)              # old antenna mast
    d.line((47, 8, 47, 0), fill=INK)
    for y in (24, 40):
        d.rectangle((0, y, 14, y + 8), fill=STEEL_DARK, outline=INK)
        d.ellipse((-3, y + 1, 5, y + 7), fill=LAVA)
    d.rectangle((60, 38, 74, 44), fill=CREAM, outline=INK)                         # old Lenovijan name plate
    return img


SHIPS = (
    (ship_swift, "A", "The needle",
     ["A fast courier for diplomats and orders.", "Faster than the Lasta, almost no hold.",
      "Veki loves the engines."]),
    (ship_mule, "B", "The runner",
     ["A short blockade runner with a big hold and", "oversized engines. Slow to turn, hard to catch.",
      "Built to beat the Republic's patrols."]),
    (ship_lenovijan, "C", "The prize",
     ["An older Lenovijan ship taken in the war and", "repainted red. Faded green shows through.",
      "A small first hint about Lenovija for Veki."]),
)


def offer_scene():
    """The hangar at the spaceport, inside, in game pixels, 440 x 230."""
    W, H = 440, 230
    rng = random.Random(3)
    img = Image.new("RGBA", (W, H), (34, 30, 40))
    d = ImageDraw.Draw(img)
    red_wall(d, (0, 30, W, 200), REDS[5], rng)
    d.rectangle((0, 0, W, 30), fill=OBSIDIAN)                    # the obsidian roof, seen from inside
    for x in range(0, W, 40):                                    # its steel ribs
        d.line((x, 0, x, 30), fill=STEEL_DARK, width=3)
    d.line((0, 30, W, 30), fill=INK, width=2)
    d.rectangle((360, 40, 436, 196), fill=(96, 50, 40), outline=INK, width=2)   # the open hangar door
    d.polygon([(360, 150), (392, 120), (436, 150), (436, 196), (360, 196)], fill=BASALT)
    d.ellipse((404, 60, 414, 70), fill=(230, 220, 200))         # a moon over the spaceport
    for x in (60, 220, 380):                                     # hanging lamps
        d.line((x, 0, x, 40), fill=INK)
        d.polygon([(x - 8, 48), (x + 8, 48), (x + 4, 40), (x - 4, 40)], fill=STEEL_DARK, outline=INK)
        d.ellipse((x - 4, 46, x + 4, 52), fill=GLOW)
    for bx in (40, 400):
        banner(d, bx, 70, 40)
    d.rectangle((0, 196, W, H), fill=(64, 60, 66))
    for x in range(0, W, 24):
        d.line((x, 196, x - 10, H), fill=(52, 48, 56))
    d.line((0, 196, W, 196), fill=INK, width=2)
    ship = ship_swift().resize((300, 120), Image.NEAREST)
    img.alpha_composite(ship, (80, 64))
    for x in (130, 280):                                         # the cradle
        d.polygon([(x - 18, 196), (x - 8, 166), (x + 8, 166), (x + 18, 196)], fill=STEEL_DARK, outline=INK)
    d.rectangle((60, 170, 110, 196), fill=(90, 74, 60), outline=INK)  # a tool chest
    d.line((60, 182, 110, 182), fill=INK)
    put(img, sprite("phoenix/malko.png"), 220, 198)
    put(img, sprite("iskra/npcs/veki.png"), 86, 170)             # on the tool chest, at the engines
    put(img, sprite("player_blue.png"), 330, 198)
    put(img, sprite("phoenix/worker.png"), 400, 198)
    return img


def sheet_offer():
    S = 2
    scene = offer_scene()
    SW, SH = 1720, 780
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: MALKO OFFERS VEKI A SHIP", font=font(22), fill=WHITE)
    d.text((24, 44), "Step 3 after Krpa, the first of Gregorio's three offers. Veki's is a ship; "
                     "Opto's is a home; the MC's is lessons in how Breecia held out against the Republic.",
           font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    big = scene.resize((scene.width * S, scene.height * S), Image.NEAREST)
    img.alpha_composite(big, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + big.width + 1, oy + big.height + 1), outline=INK, width=3)
    for x, y, t in ((ox + 220 * S, oy + 152 * S, "Malko"), (ox + 86 * S, oy + 136 * S, "Veki"),
                    (ox + 330 * S, oy + 162 * S, "MC"), (ox + 400 * S, oy + 162 * S, "mechanic")):
        tag(d, x, y, t)
    y = oy + big.height + 22
    d.text((ox, y), "THE SCENE (proposal)", font=font(17), fill=GOLD)
    text_block(d, ox, y + 26, [
        ("Malko: \"Breecia needs pilots like you. She's yours, with a crew and a salary, if you fly for us.\"", CREAM, 14),
        ("Veki climbs straight into the engines and does not answer yet.", CREAM, 14),
        ("Step 4: when the MC asks her to check the old KinderYouth school, she takes this ship", CREAM, 14),
        ("on a \"test flight\". Her answer to Malko stays open until the end of the chapter.", CREAM, 14),
        ("The hangar is the existing one at the spaceport (Phoenix concept sheet, SW).", WHITE_D, 13),
    ])
    rx = ox + big.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    d.text((rx, 90), "THE COURIER SHIP - pick one", font=font(18), fill=GOLD)
    y = 124
    for build, letter, name, lines in SHIPS:
        spr = build()
        big_s = spr.resize((spr.width * 2, spr.height * 2), Image.NEAREST)
        img.alpha_composite(big_s, (rx, y))
        d.text((rx + 320, y + 6), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + 320, y + 32, [(t, WHITE_D, 13) for t in lines])
        y += max(big_s.height, 110) + 30
    OUT_OFFER.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT_OFFER)
    print(OUT_OFFER.relative_to(HERE))


if __name__ == "__main__":
    sheet_speech()
    sheet_offer()
