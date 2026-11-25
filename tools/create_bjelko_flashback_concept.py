#!/usr/bin/python3
"""Concept sheet: flashback 1, Davor and Bjelko on Smokva, about 22 years before the game.

The MC has passed out after the fight with Julius and dreams Bjelko's memory. Davor, an Admin
of about 40, brings his Junior Admin Bjelko to Krešo's bar undercover ("the kid's my nephew")
to look for whoever is behind the Senator's murder. A man hiding the velvet-coloured half of his
face, a test subject of the Velvet Pups, runs when Davor notices it. His power is velvet dust: he breathes out a purple cloud;
inside it Davor and Bjelko cough and move at half speed and can hardly see, while he moves
freely. They catch him at his ship on the landing pad.

Panels:
- the cast: young Bjelko and Davor at about 40 in the plain clothes of the photo in the bar
  (tools/create_davor_photo_concept.py), young Krešo, and the man in the corner
  hiding the velvet half of his face under a cap, a turned-up collar and his hair;
- the bar back then, in the dream look (faded warm colours, dark edges): no TV yet, a beer
  poster in its place, no photo on the wall;
- the chase over the bridge through the velvet dust;
- the catch at his ship: Davor's Admin jump lands him on the ramp first.

Writes art/concepts/bjelko_flashback_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_skamp_cast_concept import body, place, over, OUTLINE, W, H
from create_davor_photo_concept import (FONT, INK, CREAM, YELLOW, SKIN, DAVOR_BEARD, DAVOR_CAP,
                                        DAVOR_VEST, DAVOR_SHIRT, DAVOR_EYE, BRINE_HAIR,
                                        BRINE_HAIR_SHINE, BRINE_CLOAK, BRINE_CLOAK_DARK, BRINE_EYE,
                                        BEER, FOAM, WALL_RED)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/bjelko_flashback_concept.png"
SMOKVA = ROOT / "assets/art/smokva"

VELVET = (138, 44, 118)
VELVET_D = (100, 28, 86)
VELVET_SPOT = (232, 176, 226)
VELVET_EYE = (255, 214, 255)
RAGS = (92, 84, 78)
COAT = (104, 84, 64)
COAT_D = (78, 62, 48)
CAP = (96, 72, 52)
CAP_D = (70, 52, 38)
RAGS_D = (66, 60, 56)
DUST = (150, 64, 170)
DUST_L = (196, 120, 214)
RUST = (150, 86, 52)
HULL = (118, 104, 92)
HULL_D = (82, 72, 66)
SHEET_BG = (40, 34, 58, 255)


# ---------- the cast (16x24 bodies on a 24x36 canvas) ----------

def bjelko():
    """Bjelko at about 20, as in the photo: dark hair swept to one side with a fringe over
    the brow, grey eyes, an open olive travel jacket over a light shirt. Plain clothes, so
    nobody in the bar takes him for an Admin."""
    f = body(skin=SKIN, hair=BRINE_HAIR, shirt=DAVOR_SHIRT, trousers=(62, 58, 66))
    f.pt(7, 2, BRINE_HAIR_SHINE)
    f.pt(8, 2, BRINE_HAIR_SHINE)
    f.pt(8, 5, BRINE_HAIR)          # fringe falling over the brow
    f.pt(9, 5, BRINE_HAIR)
    f.pt(8, 6, BRINE_EYE)
    f.pt(7, 8, (186, 132, 92))      # half-smile
    for y in range(10, 17):
        for x in (5, 6, 9, 10):
            f.pt(x, y, BRINE_CLOAK if x in (5, 10) else BRINE_CLOAK_DARK)
    for y in range(10, 14):          # sleeves; hands stay bare
        for x in (3, 4, 11, 12):
            f.pt(x, y, BRINE_CLOAK)
    return f.img


def davor40():
    """Davor at about 40, as in the photo: the same grey cap and blue eyes, a brown beard
    with the first grey in it, a brown vest over a light shirt."""
    f = body(skin=SKIN, hair=DAVOR_CAP, shirt=DAVOR_SHIRT, trousers=(70, 64, 60))
    f.line(4, 5, 11, 5, (170, 172, 180))   # cap brim
    f.pt(8, 6, DAVOR_EYE)
    for x in range(6, 10):
        f.pt(x, 7, DAVOR_BEARD)
        f.pt(x, 8, DAVOR_BEARD)
    f.pt(7, 7, SKIN)
    f.pt(9, 8, (176, 166, 150))            # first grey
    for y in range(10, 17):
        for x in (5, 6, 9, 10):
            f.pt(x, y, DAVOR_VEST)
    return f.img


def kreso_young():
    """Krešo as he is today: his sprite has no grey yet, so the young one is the same."""
    img = Image.new("RGBA", (W, H))
    img.alpha_composite(Image.open(SMOKVA / "kreso.png").convert("RGBA"), (4, 12))
    return img


def velvet_man():
    """The test subject, hiding it: he looks like any drinker. A brown cap pulled low, a coat
    collar turned up over his mouth, and long hair combed down over the left half of his
    face, which the experiments dyed velvet purple. Only a little velvet shows at the edge
    of the hair and on his left hand. Davor notices it; the player can too."""
    f = body(skin=SKIN, hair=(72, 58, 46), shirt=COAT, trousers=RAGS_D)
    for x in range(4, 12):
        f.pt(x, 2, CAP)                     # cap pulled low
        f.pt(x, 3, CAP)
    f.line(4, 4, 11, 4, CAP_D)              # brim
    for y in range(5, 9):                   # hair combed over the left half of the face
        f.pt(6, y, (72, 58, 46))
        f.pt(7, y, (72, 58, 46) if y < 7 else VELVET)
    f.pt(7, 6, VELVET_D)
    f.pt(8, 6, (60, 56, 52))                # his one visible eye
    for x in range(6, 10):                  # collar turned up over the mouth
        f.pt(x, 8, COAT_D)
    for y in range(10, 14):                 # coat sleeves
        for x in (3, 4, 11, 12):
            f.pt(x, y, COAT)
    f.pt(3, 14, VELVET)                     # the left hand: velvet
    f.pt(4, 14, VELVET)
    f.pt(3, 15, VELVET_D)
    f.line(5, 10, 5, 16, COAT_D)            # coat edges
    f.line(10, 10, 10, 16, COAT_D)
    return f.img


# ---------- the dream look ----------

def dream(img, strength=0.5):
    """Faded warm colours and darker edges: how the flashback looks in the game."""
    out = img.convert("RGBA").copy()
    px = out.load()
    w, h = out.size
    cx, cy = w / 2, h / 2
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            lum = 0.3 * r + 0.59 * g + 0.11 * b
            sr, sg, sb = lum * 1.1, lum * 0.95, lum * 0.78
            r, g, b = (r + (sr - r) * strength, g + (sg - g) * strength, b + (sb - b) * strength)
            d = math.hypot((x - cx) / cx, (y - cy) / cy)
            k = 1.0 - max(0.0, d - 0.75) * 0.9
            px[x, y] = (max(0, min(255, round(r * k))), max(0, min(255, round(g * k))),
                        max(0, min(255, round(b * k))), a)
    return out


# ---------- scenes ----------

def bar_then():
    """The bar about 22 years ago: a beer poster where the TV hangs today, no photo yet.
    Krešo behind the counter, Davor and Bjelko at the counter, the man hiding his face at the
    corner table."""
    room = Image.open(SMOKVA / "room.png").convert("RGBA")
    d = ImageDraw.Draw(room)
    d.rectangle((21, 5, 46, 15), fill=WALL_RED)            # the TV is not there yet
    d.rectangle((27, 4, 39, 16), fill=(236, 214, 150), outline=INK)
    d.rectangle((31, 8, 34, 13), fill=BEER)
    d.line((31, 7, 34, 7), fill=FOAM)
    d.point((35, 10), fill=(200, 220, 230))
    place(room, kreso_young(), 150, 34)
    place(room, davor40(), 132, 58)
    place(room, bjelko(), 147, 58)
    place(room, velvet_man(), 178, 98)
    return dream(room)


def dust_cloud(frame, cx, cy, rx, ry, seed):
    rng = random.Random(seed)

    def draw(d):
        for _ in range(26):
            a = rng.uniform(0, math.tau)
            r = rng.uniform(0, 1) ** 0.6
            x, y = cx + math.cos(a) * rx * r, cy + math.sin(a) * ry * r
            s = rng.uniform(5, 11)
            d.ellipse((x - s, y - s * 0.8, x + s, y + s * 0.8), fill=DUST + (110,))
        for _ in range(40):
            x, y = cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry)
            d.point((x, y), fill=DUST_L + (200,))
    over(frame, draw)


def chase():
    """Outside the bar: he crosses the bridge to the landing pad inside his cloud, leaving a
    trail of dust puffs; Davor and Bjelko cough at its edge at half speed."""
    out = Image.open(SMOKVA / "outside.png").convert("RGBA").crop((60, 100, 330, 250))
    place(out, velvet_man(), 92, 72)
    dust_cloud(out, 100, 62, 34, 22, 3)
    rng = random.Random(9)
    for i in range(5):                                       # the trail behind and ahead
        x, y = 60 - i * 11, 70 + rng.randint(-3, 3)
        dust_cloud(out, x, y, 6, 4, 20 + i)
    place(out, davor40(), 150, 82)
    place(out, bjelko(), 164, 90)
    d = ImageDraw.Draw(out)
    for x, y in ((146, 50), (160, 58)):                      # coughing
        d.text((x, y), "*", font=FONT, fill=CREAM)
    for k in range(3):                                       # slow lines
        d.line((174 + k * 3, 74 + k * 4, 180 + k * 3, 74 + k * 4), fill=(220, 210, 240))
    return dream(out, 0.35)


def ship():
    """His ship: a small rust-orange skiff with a round cockpit and a lowered ramp at the back."""
    img = Image.new("RGBA", (64, 34))
    d = ImageDraw.Draw(img)
    d.polygon([(3, 18), (14, 7), (50, 6), (62, 15), (56, 26), (8, 27)], fill=(176, 104, 60), outline=INK)
    d.polygon([(8, 27), (56, 26), (52, 29), (12, 30)], fill=(118, 66, 40), outline=INK)
    d.ellipse((36, 8, 51, 17), fill=(120, 176, 198), outline=INK)
    d.line((40, 10, 45, 10), fill=(214, 238, 246))
    for x, y in ((12, 20), (20, 11), (28, 22), (46, 21), (16, 15), (32, 14)):
        d.rectangle((x, y, x + 2, y + 1), fill=(120, 60, 36))
    d.rectangle((58, 12, 63, 18), fill=(90, 84, 92), outline=INK)            # engine
    d.polygon([(2, 22), (14, 22), (12, 33), (0, 33)], fill=(140, 132, 124), outline=INK)   # ramp
    return img


def catch():
    """The landing pad: he is a step from his ramp when Davor lands on it from the Admin jump
    off the bridge; Bjelko comes up behind him."""
    out = Image.open(SMOKVA / "outside.png").convert("RGBA").crop((0, 110, 200, 230))
    out.alpha_composite(ship(), (40, 28))
    d = ImageDraw.Draw(out)
    pts = [(168 - t * 122, 46 - math.sin(t * math.pi) * 36 + t * 14) for t in [i / 30 for i in range(31)]]
    for i in range(0, len(pts) - 3, 3):                                  # the jump arc
        d.line((pts[i], pts[i + 1]), fill=(250, 244, 220), width=1)
    dust_cloud(out, 76, 78, 7, 4, 41)
    place(out, velvet_man(), 66, 80)
    place(out, davor40(), 47, 72)
    place(out, bjelko(), 108, 86)
    for dx, dy in ((-6, -26), (6, -27), (0, -31)):                        # impact
        d.point((47 + dx, 72 + dy), fill=(255, 230, 128))
    return dream(out, 0.35)


# ---------- the sheet ----------

def build():
    sheet = Image.new("RGBA", (1500, 1110), SHEET_BG)
    d = ImageDraw.Draw(sheet)

    def label(x, y, title):
        d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
        d.text((x + 4, y + 1), title, font=FONT, fill=INK)

    def panel(img, x, y, scale, title, note):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(x, y, title)
        d.multiline_text((x, y + 26 + big.height), note, font=FONT, fill=CREAM, spacing=3)

    cast = [(bjelko(), "BJELKO, ABOUT 20", "Junior Admin, undercover.\nThe photo's young man:\ngrey eyes, olive jacket."),
            (davor40(), "DAVOR, ABOUT 40", "Admin, undercover.\nGrey cap, blue eyes,\nbrown beard going grey."),
            (kreso_young(), "KRESO", "Same as today;\nno grey yet."),
            (velvet_man(), "THE MAN IN THE CORNER", "A Velvet Pups test subject,\nhiding it: cap low, collar up,\nhair over the velvet half\nof his face; a velvet hand.")]
    for i, (spr, title, note) in enumerate(cast):
        panel(spr, 20 + i * 172, 10, 6, title, note)
    panel(bar_then(), 730, 10, 3, "THE BAR, ABOUT 22 YEARS AGO (DREAM LOOK)",
          "Faded warm colours and dark edges for the whole flashback.\n"
          "A beer poster where the TV hangs today; no photo on the wall yet.\n"
          "Davor: \"The kid's my nephew. I'm showing him the Sea.\"  The man in the corner keeps his face turned away.")
    panel(chase(), 20, 560, 3, "ESCAPE POWER: VELVET DUST",
          "He breathes out a purple cloud. Inside it Davor and Bjelko cough, move at half speed\n"
          "and can hardly see (the screen goes purple at the edges); he runs through it freely.\n"
          "Go round the cloud or push through it. He leaves a trail of dust puffs to follow.")
    panel(catch(), 870, 560, 3, "CAUGHT AT HIS SHIP",
          "He is a step from his ramp when Davor's Admin jump\n"
          "from the bridge lands Davor on it first.\n"
          "Bjelko comes up behind him. Then the questions.")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    build()
