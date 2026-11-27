#!/usr/bin/python3
"""Concept sheet for step 5 of the Breecia chapter (the order the user approved on 2026-11-25):
Opto goes to his "new home".

art/concepts/phoenix_opto_leaves_concept.png. User's picks (2026-11-25): Gregorio sends him
openly, as a "new home for gifted children"; Opto goes half proud and half unsure; the MC sees
him off, and afterwards nobody will say where he is. The new KinderYouth facility is under the
volcano. The sheet shows the send-off in front of the palace with the road that takes him
towards the volcano, and three choices: who comes for him, what takes him, and what the MC
learns when he asks around afterwards.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK, canvas
from create_skamp_concept import person, dashed, shade
from create_phoenix_concept import (OBSIDIAN, OBS_MID, WHITE, WHITE_D, FLAG, GLASS, STEEL, STEEL_DARK, LAVA,
                                    LAVA_HOT, PAVE, PAVE_DARK, BASALT, BASALT_LIGHT, CREAM, GOLD, palace, citizen,
                                    brazier)
from create_phoenix_victory_concept import BG, PANEL, SKY, SKY_LOW, RED_LINE, font, sprite, put, tag, text_block

OUT = HERE / "art/concepts/phoenix_opto_leaves_concept.png"
KY_RED = (196, 40, 44)


# ---------- who comes for him ----------

def warden():
    """A: the Warden of the KinderYouth: a long white coat, a red sash with the phoenix, grey
    hair in a bun, a kind smile, a clipboard."""
    def extra(d):
        d.rectangle((5, 0, 10, 2), fill=(170, 166, 160))
        d.point((7, -0 + 0), fill=(150, 146, 140))
        d.line((4, 10, 11, 16), fill=KY_RED, width=2)           # the sash
        d.point((9, 13), fill=GOLD)
        d.rectangle((12, 12, 15, 16), fill=(200, 180, 140), outline=INK)   # clipboard
        d.line((5, 19, 5, 22), fill=(236, 232, 224))             # the coat's long skirt
        d.line((10, 19, 10, 22), fill=(236, 232, 224))
    return person((170, 166, 160), (236, 232, 224), (90, 84, 90), extra)


def masked_guard(seed=0):
    """C: a KinderYouth guard: black obsidian helmet that hides the face, a red coat, a spear."""
    def extra(d):
        d.rectangle((4, 0, 11, 8), fill=OBSIDIAN, outline=INK)
        d.line((5, 5, 10, 5), fill=LAVA)                         # eye slit
        d.line((14, 0, 14, 22), fill=(120, 84, 48))              # spear
        d.polygon([(13, 0), (15, 0), (14, -3)], fill=STEEL)
    return person((30, 26, 30), KY_RED, OBSIDIAN, extra)


ESCORTS = (
    (warden, "A", "The Warden", ["A kind old woman in white with the red sash of the", "KinderYouth. She knows every child's name and calls", "Opto \"our brightest\". Easy to like, which is the point."]),
    (lambda: sprite("phoenix/stipki.png"), "B", "Stipki himself", ["The Admin who runs the KinderYouth. Gregorio's", "own man, polite and cold. The MC has met him at", "the speech, so it says how much Opto matters."]),
    (masked_guard, "C", "Two masked guards", ["KinderYouth guards in black obsidian helmets.", "Gregorio calls it an honour guard. Opto jokes about", "it; the MC does not like it."]),
)


# ---------- what takes him ----------

def carriage():
    """A: a closed black obsidian carriage with the KinderYouth phoenix in red, two dark horses."""
    img, d = canvas(120, 52)
    for hx in (8, 30):                                           # the horses
        d.rectangle((hx, 24, hx + 18, 34), fill=(40, 32, 30), outline=INK)
        d.rectangle((hx - 4, 18, hx + 2, 28), fill=(40, 32, 30), outline=INK)
        for lx in (hx + 1, hx + 15):
            d.line((lx, 34, lx, 44), fill=INK, width=2)
    d.rectangle((54, 8, 112, 40), fill=OBSIDIAN, outline=INK)
    d.rectangle((60, 14, 74, 26), fill=(70, 56, 60), outline=INK)    # a curtained window
    d.line((60, 20, 74, 20), fill=KY_RED)
    d.polygon([(88, 16), (98, 26), (88, 34), (78, 26)], fill=KY_RED, outline=INK)
    d.point((88, 26), fill=GOLD)
    for wx in (62, 100):
        d.ellipse((wx - 8, 36, wx + 8, 52), fill=(60, 40, 30), outline=INK)
        d.ellipse((wx - 2, 42, wx + 2, 46), fill=GOLD)
    d.line((48, 28, 56, 28), fill=INK, width=2)
    return img


def ore_lift():
    """B: the quarry's ore lift: an iron cage gondola on a cable up the volcano's side."""
    img, d = canvas(120, 70)
    d.line((0, 66, 120, 2), fill=INK, width=2)                   # the cable
    d.line((52, 38, 58, 26), fill=STEEL_DARK, width=2)
    d.rectangle((40, 38, 74, 64), fill=STEEL_DARK, outline=INK)
    for x in range(44, 74, 6):
        d.line((x, 40, x, 62), fill=STEEL)
    d.rectangle((48, 44, 66, 56), fill=(80, 60, 50))
    d.ellipse((54, 22, 62, 30), fill=STEEL, outline=INK)
    d.rectangle((40, 58, 74, 64), fill=KY_RED, outline=INK)
    return img


def shuttle():
    """C: a small KinderYouth shuttle, white with a red band, landing on the palace square."""
    img, d = canvas(120, 50)
    d.polygon([(6, 30), (24, 16), (96, 14), (116, 26), (96, 36), (24, 38)], fill=WHITE, outline=INK)
    d.polygon([(10, 28), (110, 24), (110, 28), (10, 32)], fill=KY_RED)
    d.rectangle((84, 16, 100, 22), fill=GLASS, outline=INK)
    for lx in (30, 90):
        d.line((lx, 38, lx - 4, 48), fill=INK, width=2)
    d.ellipse((0, 26, 10, 34), fill=LAVA, outline=INK)
    return img


RIDES = (
    (carriage, "A", "A closed carriage", ["Down the avenue and out by the quarry road, up the", "volcano's side. Slow, so the MC can follow it to the", "quarry gate, where the guards turn the MC back."]),
    (ore_lift, "B", "The quarry's ore lift", ["The carriage takes him to the quarry, and the iron", "ore lift carries him up the volcano into the smoke.", "The lift is how the MC gets in later."]),
    (shuttle, "C", "A KinderYouth shuttle", ["It lands on the palace square, takes him and flies", "off towards \"the school\", but the MC sees it turn", "down into the volcano's crater."]),
)

AFTER = (
    ("1", "The palace says nothing", ["Servants and guards all say \"at the school, he's happy there\"", "and change the subject. Malko is suddenly very busy."]),
    ("2", "The quarry workers saw it", ["Down in the quarry they saw it go up the volcano and never", "come back down. One says the night shift hears children singing."]),
    ("3", "Opto's letter", ["A letter comes a day later, in Opto's hand, all happy words.", "The MC knows how Opto talks: he never wrote any of it."]),
)


# ---------- the scene ----------

def scene():
    """The palace front in the morning, 440 x 330: the send-off on the steps, and the road to the
    volcano on the right."""
    W, H = 440, 330
    img = Image.new("RGBA", (W, H), SKY)
    d = ImageDraw.Draw(img)
    for y in range(0, 130):
        t = y / 130
        d.line((0, y, W, y), fill=tuple(int(SKY[i] + (SKY_LOW[i] - SKY[i]) * t) for i in range(3)))
    d.polygon([(300, 130), (372, 30), (404, 30), (440, 90), (440, 130)], fill=BASALT, outline=INK)   # the volcano
    d.ellipse((370, 22, 406, 36), fill=LAVA, outline=(120, 40, 20))
    for i in range(5):                                           # its smoke
        d.ellipse((380 + i * 6, 2 + i * 2 - 0, 400 + i * 8, 18 + i * 2), fill=(96, 86, 90))
    pal = palace()
    img.alpha_composite(pal.crop((0, 0, 320, 250)), (0, 0))
    # the square and the road
    d.rectangle((0, 246, W, H), fill=PAVE)
    for y in range(252, H, 8):
        d.line((0, y, W, y), fill=PAVE_DARK)
        for x in range((y // 8) % 2 * 10, W, 20):
            d.line((x, y - 8, x, y), fill=PAVE_DARK)
    d.polygon([(330, 330), (380, 330), (420, 130), (404, 130)], fill=BASALT_LIGHT, outline=INK)   # the quarry road
    # the carriage (choice A) at the foot of the steps, and the escort
    put(img, carriage(), 300, 300)
    put(img, warden(), 230, 300)
    # Gregorio with Opto; the MC, Donat is gone, Olgra and Malko watch
    put(img, sprite("phoenix/gregorio.png"), 196, 284)
    put(img, sprite("skamp/opto.png"), 212, 288)
    put(img, sprite("player_blue.png"), 140, 298)
    put(img, sprite("phoenix/olgra.png"), 122, 296)
    put(img, sprite("phoenix/malko.png"), 168, 282)
    put(img, sprite("phoenix/general.png"), 184, 288)
    for x in (30, 290):
        put(img, brazier(), x, 262)
    rng = random.Random(7)
    for x in range(10, 110, 14):                                 # a few people watching
        put(img, citizen(rng.randint(0, 999)), x, 318)
    return img, (330, 280), (412, 136)


def sheet():
    S = 2
    sc, road_from, road_to = scene()
    SW, SH = 1720, 1060
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: OPTO GOES TO HIS \"NEW HOME\"", font=font(22), fill=WHITE)
    d.text((24, 44), "Step 5. Gregorio sends Opto away openly, as a new home for gifted children. Opto goes half proud, "
                     "half unsure. The new KinderYouth facility is under the volcano.", font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    big = sc.resize((sc.width * S, sc.height * S), Image.NEAREST)
    img.alpha_composite(big, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + big.width + 1, oy + big.height + 1), outline=INK, width=3)
    dashed(d, [(ox + road_from[0] * S, oy + road_from[1] * S), (ox + 380 * S, oy + 220 * S), (ox + road_to[0] * S, oy + road_to[1] * S)],
           RED_LINE, dash=10, gap=6, width=3)
    for x, y, t in ((ox + 204 * S, oy + 238 * S, "G  Gregorio, O  Opto"), (ox + 131 * S, oy + 266 * S, "Olgra  MC"),
                    (ox + 300 * S, oy + 318 * S, "the ride (A)"), (ox + 236 * S, oy + 316 * S, "escort (A)"),
                    (ox + 390 * S, oy + 90 * S, "to the volcano"), (ox + 168 * S, oy + 226 * S, "Malko  General")):
        tag(d, x, y, t)
    y = oy + big.height + 22
    d.text((ox, y), "THE SCENE", font=font(17), fill=GOLD)
    text_block(d, ox, y + 26, [
        ("1. Morning. At breakfast Gregorio announces it: Opto has earned a place in the new KinderYouth home,", CREAM, 14),
        ("   \"a school for the gifted, where his gift will be looked after properly\". Opto is flattered.", CREAM, 14),
        ("2. On the palace steps: Gregorio's hand on Opto's shoulder, the escort waiting by the ride.", CREAM, 14),
        ("   Opto to the MC: \"It's a school, not a prison. I'll write.\" The MC can only see him off.", CREAM, 14),
        ("3. The ride goes off up the quarry road towards the volcano (red line).", CREAM, 14),
        ("4. Afterwards nobody will say where he is. What the MC learns (right) leads to step 6,", CREAM, 14),
        ("   the MC confronting Gregorio. Gregorio already knows about the ghetto (the police saw the ridge).", CREAM, 14),
    ])
    rx = ox + big.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    y = 90
    d.text((rx, y), "WHO COMES FOR HIM - pick one", font=font(18), fill=GOLD)
    y += 32
    for build, letter, name, lines in ESCORTS:
        spr = build()
        b = spr.resize((spr.width * 4, spr.height * 4), Image.NEAREST)
        img.alpha_composite(b, (rx, y))
        d.text((rx + 90, y), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + 90, y + 24, [(t, WHITE_D, 13) for t in lines])
        y += 104
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    y += 12
    d.text((rx, y), "WHAT TAKES HIM - pick one", font=font(18), fill=GOLD)
    y += 32
    for build, letter, name, lines in RIDES:
        spr = build()
        b = spr.resize((spr.width * 1, spr.height * 1), Image.NEAREST)
        img.alpha_composite(b, (rx, y))
        d.text((rx + 130, y), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + 130, y + 24, [(t, WHITE_D, 13) for t in lines])
        y += 90
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    y += 12
    d.text((rx, y), "WHAT THE MC LEARNS AFTER - pick any", font=font(18), fill=GOLD)
    y += 34
    for num, name, lines in AFTER:
        d.ellipse((rx, y, rx + 22, y + 22), fill=GOLD, outline=INK, width=2)
        d.text((rx + 7, y + 3), num, font=font(14), fill=INK)
        d.text((rx + 34, y + 2), name, font=font(16), fill=WHITE)
        y = text_block(d, rx + 34, y + 26, [(t, WHITE_D, 13) for t in lines]) + 8
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    sheet()
