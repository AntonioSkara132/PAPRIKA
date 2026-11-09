#!/usr/bin/python3
"""Concept sheet: the Snow Turtles, a hacker group of five, in the format of the Kiwi sheet
(tools/create_skamp_kiwis_concept.py).

Gang colours are ice blue, white and teal (no navy with gold: that is the Republic). The gang
mark is a turtle shell whose plate lines form a snowflake. Each Turtle has one turtle detail:
Sandro's palette is a shell, Pumpoo's water tank is a shell, Fidger's beanie is a shell, Mr.
CarrotNose wears a turtle brooch, and Shelly's backpack is a small shell. They use the normal
16x24 body on a 24x36 canvas.

Every power strip ends with the power's drawback, which is the player's opening.

Writes art/concepts/snow_turtles_concept.png. Deterministic.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

from create_skamp_cast_concept import (Fig, body, over, place, flash, squash, stars, party, warn_circle,
                                       wrap, label, OUTLINE, WHITE, RED, W, H)
from create_skamp_kiwis_concept import bubble, note, slash
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/snow_turtles_concept.png"

ICE = (170, 222, 240)
ICE_DARK = (118, 178, 210)
TEAL = (36, 150, 150)
TEAL_DARK = (22, 104, 110)
SNOW = (242, 248, 252)
SHELL = (104, 146, 84)
SHELL_DARK = (66, 100, 56)
WOOD = (196, 160, 110)
WOOD_DARK = (150, 116, 76)
STEEL = (200, 204, 214)
CARROT = (240, 130, 40)
COAL = (30, 30, 36)
PAINTS = [(36, 150, 150), (222, 60, 70), (250, 200, 60), (120, 170, 240)]


def behind(f, draw):
    """Draw something behind the body (a shell on the back): draw it on an empty canvas,
    then lay the body over it. Returns the new Fig."""
    back = Image.new("RGBA", f.img.size)
    bf = Fig(back, f.ox, f.oy)
    draw(bf)
    back.alpha_composite(f.img)
    return Fig(back, f.ox, f.oy)


def shell_cells(x0, y0, x1, y1):
    cx, cy, rx, ry = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 + 0.5, (y1 - y0) / 2 + 0.5
    return {(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0}


def plates(x, y, base=SHELL, line=SHELL_DARK):
    """Turtle shell plates: a plain colour crossed by a loose hex grid."""
    if (y % 3 == 0 and x % 2 == 0) or ((x + (y // 3) * 2) % 4 == 0 and y % 3 != 0):
        return line
    return base


def badge(f, x, y):
    """The worn gang mark, 3x3: a shell with a white snowflake cross."""
    for dx in range(3):
        for dy in range(3):
            f.pt(x + dx, y + dy, TEAL if (dx + dy) % 2 == 0 else SNOW)
    f.pt(x + 1, y + 1, ICE)


# ---------- Sandro ----------

def sandro(pose="stand"):
    """The painter. A teal beret, a white smock covered in paint splatters (his hacker dots), a
    palette shaped like a turtle shell on his back, half-closed calm eyes, a grey moustache and
    goatee, a spear with a big brush tied at the tip. pose "paint": brush hand raised."""
    f = body(skin=(210, 160, 124), hair=(62, 58, 62), shirt=SNOW, trousers=(70, 90, 96))

    def palette(b):
        b.blob(shell_cells(0, 7, 15, 19), lambda x, y: plates(x, y, WOOD, WOOD_DARK))
        for i, (x, y) in enumerate(((0, 11), (15, 10), (1, 16), (14, 15), (2, 8), (13, 18))):
            b.pt(x, y, PAINTS[i % 4])
    f = behind(f, palette)
    for y in range(10, 15):  # smock sleeves
        for x in (3, 4, 11, 12):
            f.pt(x, y, SNOW)
    rng = random.Random(3)
    for _ in range(14):  # the splatters are his dots
        f.pt(rng.randint(3, 12), rng.randint(10, 17), PAINTS[rng.randrange(4)])
    badge(f, 5, 11)
    f.blob({(x, y) for y in range(1, 4) for x in range(4, 12)} | {(3, 3), (8, 0)}, TEAL)  # beret
    f.line(5, 3, 11, 3, TEAL_DARK)
    f.pt(6, 6, (40, 30, 30))  # calm, half-closed eyes
    f.pt(8, 6, (40, 30, 30))
    f.pt(6, 5, (184, 134, 100))
    f.pt(8, 5, (184, 134, 100))
    f.pt(7, 7, (150, 146, 140))  # thin moustache and goatee
    f.pt(8, 7, (150, 146, 140))
    f.pt(7, 8, (150, 146, 140))
    # spear with a brush at the tip
    f.line(14, -6, 14, 23, (122, 84, 56))
    f.blob({(x, y) for y in range(-12, -6) for x in (13, 14, 15)}, lambda x, y: TEAL if y < -10 else (236, 226, 200))
    f.line(13, -6, 15, -6, STEEL)
    if pose == "paint":
        f.box(12, 8, 13, 9, (210, 160, 124), OUTLINE)
    f.box(4, 21, 11, 23, (40, 36, 40))
    return f.img


# ---------- Pumpoo, the leader ----------

def pumpoo(pose="stand"):
    """Big, loud and cheerful. Teal overalls over a white shirt with ice-blue dots, black rubber
    boots with ice toe caps, a hand-pump water tank made from a turtle shell on his back, a hose
    to a nozzle in his hand, a squint-eyed grin and a ginger moustache, a club on his belt.
    pose "pump": the pump handle pushed up."""
    f = body(skin=(196, 136, 100), hair=(196, 100, 50), shirt=SNOW, trousers=TEAL)

    def tank(b):
        b.blob(shell_cells(0, 5, 15, 17), plates)
        hy = -2 if pose == "pump" else 1
        b.line(0, hy + 1, 0, 6, STEEL)
        b.line(-1, hy, 1, hy, (40, 40, 46))
    f = behind(f, tank)
    big = {(x, y) for y in range(9, 17) for x in range(2, 14)}  # a broad chest
    f.blob(big, lambda x, y: ICE if y % 2 == 0 and (x + y // 2) % 3 == 0 else SNOW)
    f.box(5, 11, 10, 17, TEAL, TEAL_DARK)  # overall bib
    f.line(5, 9, 5, 11, TEAL)
    f.line(10, 9, 10, 11, TEAL)
    f.pt(5, 11, STEEL)
    f.pt(10, 11, STEEL)
    badge(f, 7, 13)
    f.line(2, 15, 2, 20, (110, 76, 48))  # club on the belt
    f.box(1, 14, 3, 15, (86, 60, 40))
    # hose from the tank to the nozzle in his right hand
    for i, (x, y) in enumerate(((14, 9), (15, 10), (15, 11), (15, 12), (14, 13), (14, 14))):
        f.pt(x, y, (60, 60, 66))
    f.box(13, 15, 14, 16, (196, 136, 100), OUTLINE)
    f.box(15, 14, 16, 15, STEEL, OUTLINE)
    # grin and happy squint, a big moustache
    f.line(6, 6, 7, 5, (40, 30, 30))
    f.line(8, 5, 9, 6, (40, 30, 30))
    f.line(5, 7, 10, 7, (196, 100, 50))
    f.line(6, 8, 9, 8, WHITE)
    f.box(4, 19, 7, 23, COAL, OUTLINE)  # rubber boots
    f.box(8, 19, 11, 23, COAL, OUTLINE)
    f.line(4, 22, 7, 22, ICE)
    f.line(8, 22, 11, 22, ICE)
    return f.img


# ---------- Fidger ----------

def fidger(pose="stand"):
    """Restless. A hoodie with spiral stripes in white, teal and ice with dark teal dots, a
    beanie shaped like a turtle shell with a red and white propeller, wide eyes, mouth open
    (talking), one foot up tapping, two short swords at his hips."""
    f = body(skin=(230, 184, 146), hair=(150, 110, 70), shirt=SNOW, trousers=(90, 96, 104))
    hoodie = {(x, y) for y in range(9, 17) for x in range(2, 14)}

    def spiral(x, y):
        r = math.hypot(x - 7.5, (y - 12.5) * 1.2)
        a = math.atan2(y - 12.5, x - 7.5) / (2 * math.pi)
        k = int(r / 1.4 + a * 3) % 3
        if y % 3 == 0 and (x + y) % 4 == 0:
            return TEAL_DARK
        return (SNOW, TEAL, ICE)[k]
    f.blob(hoodie, spiral)
    f.line(6, 9, 6, 11, WHITE)  # hood strings
    f.line(9, 9, 9, 11, WHITE)
    badge(f, 10, 13)
    for x in (0, 15):  # sword hilts
        f.line(x, 14, x, 18, STEEL)
        f.line(x - 1, 14, x + 1, 14, TEAL_DARK)
    f.blob({(x, y) for y in range(0, 4) for x in range(4, 12)} | {(x, -1) for x in range(5, 11)}, plates)
    f.line(4, 4, 11, 4, TEAL)
    f.line(7, -2, 7, -3, STEEL)  # propeller
    f.line(4, -4, 6, -4, RED)
    f.line(8, -4, 10, -4, WHITE)
    f.pt(7, -4, (40, 40, 46))
    f.pt(6, 6, (40, 30, 30))  # wide eyes, open mouth
    f.pt(8, 6, (40, 30, 30))
    f.pt(7, 8, (120, 40, 40))
    f.box(4, 21, 7, 23, ICE, OUTLINE)
    if pose == "stand":  # tapping foot
        f.box(8, 20, 11, 22, ICE, OUTLINE)
        f.pt(12, 23, WHITE)
        f.pt(13, 22, WHITE)
    else:
        f.box(8, 21, 11, 23, ICE, OUTLINE)
    return f.img


# ---------- Mr. CarrotNose ----------

def carrotnose(pose="stand"):
    """A polite gentleman. A black top hat with a teal band and white dots, a monocle, a white
    moustache and a real carrot nose, a long teal-and-white striped scarf with a turtle brooch,
    a white coat with coal-black button dots, a bow on his back, white spats."""
    f = body(skin=(238, 206, 180), hair=(220, 220, 220), shirt=SNOW, trousers=(96, 100, 110))
    f.line(15, 6, 15, 19, (122, 84, 56))  # bow on the back
    f.line(14, 7, 14, 18, (210, 210, 210))
    coat = {(x, y) for y in range(9, 21) for x in range(3, 13)}
    f.blob(coat, SNOW)
    for y in (11, 13, 15, 17):
        f.pt(7, y, COAL)
    for x, y in ((4, 12), (10, 10), (11, 16), (5, 18), (9, 19), (4, 15)):
        f.pt(x, y, COAL)
    f.line(7, 19, 7, 20, (210, 220, 228))
    for y in range(9, 20):  # the long scarf
        f.pt(5, y, TEAL if (y // 2) % 2 else WHITE)
    f.line(5, 9, 10, 9, TEAL)
    f.pt(4, 20, TEAL)
    f.pt(6, 20, WHITE)
    f.box(9, 11, 10, 12, (104, 146, 84))  # turtle brooch
    f.pt(11, 11, (150, 190, 120))
    badge(f, 9, 14)
    f.box(4, 21, 7, 23, COAL, OUTLINE)
    f.box(8, 21, 11, 23, COAL, OUTLINE)
    f.line(4, 21, 7, 21, WHITE)
    f.line(8, 21, 11, 21, WHITE)
    # top hat, monocle, moustache, carrot nose
    f.blob({(x, y) for y in range(-5, 3) for x in range(5, 11)}, COAL)
    f.blob({(x, 3) for x in range(3, 13)}, COAL)
    f.line(5, 1, 10, 1, TEAL)
    f.pt(6, 1, WHITE)
    f.pt(9, 1, WHITE)
    f.pt(8, 6, (40, 30, 30))
    f.pt(6, 6, ICE)
    f.pt(5, 6, (200, 200, 210))
    f.line(6, 8, 9, 8, (236, 236, 236))
    f.line(8, 7, 11, 7, CARROT)
    f.pt(11, 7, (200, 96, 30))
    return f.img


# ---------- Shelly ----------

SHELLY_SKIN = (226, 170, 128)
SHELLY_HAIR = (170, 70, 50)


def shelly(pose="stand"):
    """Confident and competitive. A high auburn ponytail with a teal hair tie, a teal headband
    with white dots, long side locks, eyelashes and pink lips, a fitted ice-blue track jacket
    with white sleeve stripes and dots, dark teal leggings, white sneakers, a small turtle
    shell on her back worn like a racing backpack, a short sword at her hip.
    pose "tired": bent over, hands on her knees."""
    f = body(skin=SHELLY_SKIN, hair=SHELLY_HAIR, shirt=ICE, trousers=TEAL_DARK)

    def back(b):
        b.blob(shell_cells(2, 7, 13, 13), plates)
    f = behind(f, back)
    for y in range(10, 15):  # sleeves with stripes
        f.pt(3, y, WHITE)
        f.pt(4, y, ICE)
        f.pt(11, y, ICE)
        f.pt(12, y, WHITE)
    for x, y in ((6, 10), (9, 12), (6, 14), (10, 15)):
        f.pt(x, y, WHITE)
    f.line(7, 10, 7, 16, TEAL)  # zip
    f.line(5, 9, 5, 13, TEAL_DARK)  # backpack straps
    f.line(10, 9, 10, 13, TEAL_DARK)
    badge(f, 8, 13)
    f.line(13, 16, 13, 20, STEEL)  # short sword
    f.line(12, 16, 14, 16, TEAL)
    f.box(4, 21, 7, 23, WHITE, OUTLINE)
    f.box(8, 21, 11, 23, WHITE, OUTLINE)
    f.line(4, 22, 7, 22, TEAL)
    f.line(8, 22, 11, 22, TEAL)
    # hair: side locks, headband, high ponytail swinging to the right
    for y in (5, 6, 7):
        f.pt(5, y, SHELLY_HAIR)
        f.pt(10, y, SHELLY_HAIR)
    f.line(5, 3, 10, 3, TEAL)
    f.pt(7, 3, WHITE)
    f.pt(9, 3, WHITE)
    tail = [(11, 1), (12, 1), (13, 2), (14, 3), (14, 4), (15, 5), (15, 6), (15, 7), (14, 8)]
    f.blob(set(tail) | {(x + 1, y) for x, y in tail[2:6]}, SHELLY_HAIR)
    f.pt(11, 1, TEAL)  # hair tie
    f.pt(8, 5, (40, 30, 30))  # eyelash over the eye
    f.pt(9, 5, (40, 30, 30))
    f.pt(6, 6, (40, 30, 30))
    f.line(7, 8, 8, 8, (222, 84, 112))  # pink lips
    if pose == "tired":
        img = f.img
        top = img.crop((0, 0, W, 12 + 16))
        bent = Image.new("RGBA", img.size)
        bent.alpha_composite(img.crop((0, 12 + 16, W, H)), (0, 12 + 16))
        bent.alpha_composite(top, (0, 4))
        d = Fig(bent)
        for x in (3, 12):  # arms straight down, hands on the knees
            d.line(x, 14, x, 19, SHELLY_SKIN)
            d.pt(x, 20, OUTLINE)
        d.pt(1, 10, (150, 210, 240))  # sweat drops
        d.pt(14, 9, (150, 210, 240))
        return bent
    return f.img


# ---------- effects ----------

SHADOW = (90, 110, 150)


def snow_ground(w, h, seed):
    """Packed snow with a few dents and blue-grey specks."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (w, h), (224, 234, 242, 255))
    d = ImageDraw.Draw(img)
    for _ in range(w * h // 16):
        d.point((rng.randrange(w), rng.randrange(h)), fill=rng.choice([(204, 216, 230), (246, 250, 253)]))
    for _ in range(w * h // 700):
        x, y = rng.randrange(w - 4), rng.randrange(h - 1)
        d.line((x, y, x + 3, y), fill=(204, 216, 230))
    return img


def tint(spr, color, k=0.5):
    out = spr.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (round(r + (color[0] - r) * k), round(g + (color[1] - g) * k),
                            round(b + (color[2] - b) * k), a)
    return out


def painted(spr):
    """A companion painted to look like a Turtle: a painted shell behind him, a teal wash,
    white dots."""
    out = Image.new("RGBA", spr.size)
    f = Fig(out, 0, 0)
    w, h = spr.size
    f.blob(shell_cells(1, h // 3, w - 2, h - 6), plates)
    out.alpha_composite(tint(spr, TEAL, 0.45))
    px = out.load()
    for y in range(0, out.height, 2):
        for x in range(out.width):
            if px[x, y][3] and (x + y // 2) % 3 == 0:
                px[x, y] = SNOW + (255,)
    return out


def fallen(spr):
    """Lying on the ground: the sprite turned on its side."""
    return spr.rotate(90, expand=True)


def snowman(small=False):
    img = Image.new("RGBA", (12, 16))
    d = ImageDraw.Draw(img)
    d.ellipse((1, 6, 10, 15), fill=SNOW, outline=(150, 170, 196))
    d.ellipse((3, 1, 8, 7), fill=SNOW, outline=(150, 170, 196))
    d.point((4, 3), fill=COAL)
    d.point((6, 3), fill=COAL)
    d.line((5, 4, 7, 4), fill=CARROT)
    d.line((0, 8, 2, 9), fill=(110, 76, 48))
    d.line((9, 9, 11, 7), fill=(110, 76, 48))
    d.line((3, 7, 8, 7), fill=TEAL)  # a little scarf
    d.point((5, 10), fill=COAL)
    d.point((5, 12), fill=COAL)
    return img


def cloud(d, cx, cy, rx, ry, seed, a=225):
    rng = random.Random(seed)
    for _ in range(14):
        x, y = cx + rng.uniform(-rx, rx) * 0.8, cy + rng.uniform(-ry, ry) * 0.8
        r = rng.uniform(5, 9)
        d.ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), fill=(250, 252, 255, a))


def snowball(d, x, y):
    d.ellipse((x - 1, y - 1, x + 2, y + 2), fill=(255, 255, 255, 255), outline=(150, 170, 196, 255))


def swirl(d, x, y, color=TEAL):
    """A small spiral over a head: confused or under mind control."""
    for i in range(10):
        t = i * 0.9
        r = 0.5 + i * 0.35
        d.point((round(x + r * math.cos(t)), round(y + r * math.sin(t) * 0.7)), fill=color + (255,))


def paint_splat(d, x, y, color):
    d.ellipse((x - 3, y - 2, x + 3, y + 2), fill=color + (230,))
    for dx, dy in ((-5, -1), (4, 3), (2, -4)):
        d.point((x + dx, y + dy), fill=color + (230,))


def frame(seed):
    return snow_ground(96, 72, seed)


def puts(fr, *items):
    """Place several (sprite, x, y) at once."""
    for spr, x, y in items:
        place(fr, spr, x, y)


# ---------- Sandro ----------

def confused_step(seed, victim, caption):
    """Sandro's drawback, the last step of both his strips."""
    fr = frame(seed)
    s = sandro()
    over(fr, lambda d: (paint_splat(d, 30, 60, PAINTS[1]), paint_splat(d, 58, 50, PAINTS[2]),
                        paint_splat(d, 64, 42, PAINTS[0])))
    puts(fr, (s, 34, 56), (flash(victim, 0.4), 62, 54))
    over(fr, lambda d: (swirl(d, 34, 18, (222, 60, 70)), stars(d, 62, 30),
                        d.line((40, 40, 56, 36), fill=PAINTS[0] + (220,), width=2)))
    return fr, caption


def disguise_frames():
    p = party()
    out = []
    fr = frame(31)
    over(fr, lambda d: [d.arc((20, 24 + i * 3, 74, 60 + i * 3), 200, 330, fill=PAINTS[i] + (230,), width=2) for i in range(3)])
    puts(fr, (sandro("paint"), 16, 56), (p["mc"], 50, 58), (p["davor"], 76, 56))
    out.append((fr, "1. Sandro flicks quick brushstrokes at Davor: \"Hold still. Lovely.\""))

    fr = frame(31)
    puts(fr, (sandro(), 16, 56), (p["mc"], 50, 58), (painted(p["davor"]), 76, 56))
    out.append((fr, "2. For a few seconds Davor looks like a Turtle. Don't hit him."))

    fr = frame(31)
    fake = p["davor"].copy()
    puts(fr, (p["mc"], 50, 58), (p["davor"], 76, 56), (fake, 22, 56))
    over(fr, lambda d: (d.line((14, 30, 14, 52), fill=(122, 84, 56, 255)), d.rectangle((13, 26, 15, 30), fill=TEAL + (255,)),
                        d.point((24, 44), fill=TEAL + (255,)), d.point((24, 45), fill=TEAL + (255,))))
    out.append((fr, "3. Or he paints himself to look like an ally. The fake still holds the brush and drips teal."))

    out.append(confused_step(31, pumpoo(), "4. Drawback: afterwards he is confused and splashes paint at whoever is "
                                          "nearest, his own Turtles included."))
    return out


def mind_frames():
    p = party()
    out = []
    fr = frame(32)
    over(fr, lambda d: (d.ellipse((62, 52, 82, 60), outline=TEAL + (255,), width=2), swirl(d, 72, 22),
                        d.arc((24, 18, 68, 50), 200, 320, fill=TEAL + (200,), width=1)))
    puts(fr, (sandro("paint"), 16, 56), (p["mc"], 46, 60), (p["donat"], 72, 57))
    out.append((fr, "1. He paints a spiral in the air at Donat; a teal ring under Donat shows who is taken."))

    fr = frame(32)
    over(fr, lambda d: swirl(d, 62, 22))
    puts(fr, (sandro(), 16, 56), (flash(p["mc"], 0.5), 46, 60), (tint(p["donat"], TEAL, 0.35), 60, 57))
    over(fr, lambda d: (d.arc((42, 36, 62, 56), 140, 230, fill=(255, 255, 255, 230), width=2), stars(d, 46, 34)))
    out.append((fr, "2. For a few seconds Donat fights for the Turtles. Never the body you are playing."))

    fr = frame(32)
    puts(fr, (sandro(), 16, 56), (p["mc"], 46, 60), (p["donat"], 64, 57))
    over(fr, lambda d: (d.text((66, 18), "?", fill=INK + (255,)),))
    out.append((fr, "3. It wears off and Donat shakes his head."))

    out.append(confused_step(32, fidger(), "4. Drawback: Sandro is confused and splashes paint at the nearest "
                                          "body, here Fidger."))
    return out


# ---------- Pumpoo ----------

def ice_floor(d, x0, y0, x1, y1):
    d.ellipse((x0, y0, x1, y1), fill=(196, 234, 250, 230), outline=ICE_DARK + (255,))
    for i in range(4):
        x = x0 + 8 + i * (x1 - x0 - 16) / 3
        d.line((x, y0 + 4, x + 4, y0 + 8), fill=(255, 255, 255, 255))


def jet_frames():
    p = party()
    out = []
    fr = frame(33)
    over(fr, lambda d: d.line((28, 50, 92, 50), fill=(255, 64, 64, 90), width=6))
    puts(fr, (pumpoo(), 18, 58), (p["mc"], 66, 56))
    out.append((fr, "1. A red strip shows where the jet will go. \"Bath time!\""))

    fr = frame(33)
    over(fr, lambda d: (d.line((30, 49, 74, 49), fill=ICE_DARK + (255,), width=4), d.line((30, 48, 74, 48), fill=(255, 255, 255, 255)),
                        [d.point((76 + i, 44 + i * 2 % 7), fill=ICE_DARK + (255,)) for i in range(6)]))
    puts(fr, (pumpoo(), 18, 58), (flash(p["mc"], 0.3), 80, 56))
    out.append((fr, "2. The water jet pushes you back."))

    fr = frame(33)
    over(fr, lambda d: ice_floor(d, 30, 40, 92, 64))
    puts(fr, (pumpoo(), 18, 58), (p["mc"], 70, 58))
    over(fr, lambda d: ([d.line((52 + i * 3, 56 + i, 58 + i * 3, 56 + i), fill=(110, 140, 190, 255)) for i in range(3)],
                        d.arc((72, 34, 90, 52), -40, 40, fill=(255, 255, 255, 200), width=2)))
    out.append((fr, "3. The water freezes into an ice floor: you slide and drift, and swings miss."))

    fr = frame(33)
    over(fr, lambda d: (ice_floor(d, 30, 40, 92, 64), d.line((10, 18, 10, 22), fill=INK + (255,)), d.line((8, 22, 10, 24), fill=INK + (255,))))
    puts(fr, (pumpoo("pump"), 18, 58), (p["mc"], 40, 60))
    out.append((fr, "4. Drawback: the tank is empty and he refills it by hand, standing still. Hit him now."))

    fr = frame(33)
    over(fr, lambda d: ice_floor(d, 30, 40, 92, 64))
    puts(fr, (pumpoo("pump"), 18, 58), (p["mc"], 86, 70))
    f = fallen(shelly())
    fr.alpha_composite(f, (48, 44))
    over(fr, lambda d: stars(d, 62, 44))
    out.append((fr, "5. Drawback: his own Turtles slip on the ice too."))
    return out


# ---------- Fidger ----------

def spin_blur(spr):
    out = Image.new("RGBA", spr.size)
    for dx in (-3, 3):
        ghost = spr.copy()
        ghost.putalpha(spr.getchannel("A").point(lambda a: a // 3))
        out.alpha_composite(ghost.transform(spr.size, Image.AFFINE, (1, 0, dx, 0, 1, 0)))
    out.alpha_composite(spr)
    return out


def spin_frames():
    p = party()
    cx, cy = 50, 50
    out = []
    fr = frame(34)
    over(fr, lambda d: d.ellipse((cx - 24, cy - 16, cx + 24, cy + 16), fill=(255, 64, 64, 60), outline=(255, 64, 64, 220)))
    puts(fr, (shelly(), 44, 48), (fidger(), 26, 54), (p["mc"], 86, 58))
    out.append((fr, "1. \"Okay okay okay -\" A red area shows where he will spin."))

    fr = frame(34)
    over(fr, lambda d: d.arc((cx - 24, cy - 16, cx + 24, cy + 16), 0, 360, fill=(160, 180, 210, 200), width=2))
    puts(fr, (shelly(), 44, 48), (spin_blur(fidger("spin")), 70, 54), (p["mc"], 86, 58))
    over(fr, lambda d: cloud(d, cx, cy - 6, 22, 14, 7))
    out.append((fr, "2. He spins like a top round it and a snow powder cloud hides the Turtles inside."))

    fr = frame(34)
    over(fr, lambda d: cloud(d, cx - 6, cy - 6, 20, 14, 7, 200))
    puts(fr, (flash(spin_blur(fidger("spin")), 0.5), 72, 56), (p["mc"], 86, 58))
    over(fr, lambda d: (d.arc((70, 36, 88, 54), 140, 230, fill=(255, 255, 255, 230), width=2), stars(d, 72, 30)))
    out.append((fr, "3. He still takes damage while spinning."))

    fr = frame(34)
    over(fr, lambda d: cloud(d, cx - 10, cy - 6, 18, 12, 7, 160))
    f = fallen(fidger("spin"))
    fr.alpha_composite(f, (54, 46))
    puts(fr, (p["mc"], 86, 58))
    over(fr, lambda d: (swirl(d, 66, 44, (240, 180, 40)), stars(d, 70, 52)))
    out.append((fr, "4. Drawback: dizzy, he stumbles and falls over."))

    fr = frame(34)
    puts(fr, (p["mc"], 60, 52), (p["davor"], 74, 58), (shelly(), 22, 56))
    over(fr, lambda d: (cloud(d, 66, 40, 20, 14, 9, 215), d.text((26, 14), "?", fill=INK + (255,))))
    out.append((fr, "5. Drawback: the cloud hides your party from the Turtles too."))
    return out


# ---------- Mr. CarrotNose ----------

def snowmen_frames():
    p = party()
    men = [(40, 30), (44, 62)]
    out = []
    fr = frame(35)
    over(fr, lambda d: [(d.ellipse((x - 6, y - 3, x + 6, y + 2), fill=(250, 252, 255, 255), outline=(170, 186, 210, 255)),
                         d.point((x - 4, y - 7), fill=(255, 255, 255, 255)), d.point((x + 3, y - 8), fill=ICE_DARK + (255,)))
                        for x, y in men])
    puts(fr, (carrotnose(), 16, 52), (p["mc"], 82, 50))
    out.append((fr, "1. \"Up you get, children.\" Snowmen rise out of the snow."))

    fr = frame(35)
    over(fr, lambda d: [d.line((x + 4, y - 8, 80, 40), fill=(255, 64, 64, 200)) for x, y in men])
    puts(fr, (carrotnose(), 16, 52), (snowman(), 40, 30), (snowman(), 44, 62), (p["mc"], 82, 50))
    out.append((fr, "2. They throw fast snowballs along red lines. The balls push you; they don't hurt."))

    fr = frame(35)
    over(fr, lambda d: ([d.line((22, 36, 90, 36 + k * 10), fill=(255, 64, 64, 160)) for k in (-1, 0, 1)],
                        [snowball(d, 46 + k * 4, 36 + k * 4) for k in (-1, 0, 1)]))
    puts(fr, (carrotnose(), 16, 52), (snowman(), 40, 30), (snowman(), 44, 62), (p["mc"], 82, 50))
    out.append((fr, "3. He can throw a quick volley of three himself."))

    fr = frame(35)
    puts(fr, (tint(carrotnose(), (120, 160, 230), 0.45), 16, 52), (snowman(), 40, 30), (snowman(), 44, 62), (p["mc"], 70, 50))
    over(fr, lambda d: ([d.line((6, 26 + k * 6, 8, 26 + k * 6), fill=(80, 110, 180, 255)) for k in range(3)],
                        [d.line((24, 26 + k * 6, 26, 26 + k * 6), fill=(80, 110, 180, 255)) for k in range(3)],
                        d.rectangle((8, 12, 24, 14), fill=(40, 40, 50, 255)), d.rectangle((9, 13, 12, 13), fill=(222, 60, 70, 255))))
    out.append((fr, "4. Drawback: each snowman cost him health. He shivers, turns blue and slows down."))

    fr = frame(35)
    over(fr, lambda d: (snowball(d, 58, 36), [d.line((60 + k * 4, 32 + k * 3, 64 + k * 4, 32 + k * 3), fill=(150, 170, 196, 255)) for k in range(3)]))
    puts(fr, (snowman(), 40, 30), (fidger(), 78, 52), (p["mc"], 50, 64))
    over(fr, lambda d: stars(d, 78, 26))
    out.append((fr, "5. Drawback: the snowballs push his own Turtles too."))
    return out


# ---------- Shelly ----------

def run_frames():
    mc = party()["mc"]
    cx, cy = 52, 46
    out = []
    fr = frame(36)
    over(fr, lambda d: d.ellipse((cx - 22, cy - 14, cx + 22, cy + 14), outline=(255, 64, 64, 230), width=2))
    puts(fr, (shelly(), 14, 60), (mc, cx, cy + 10))
    out.append((fr, "1. \"Too slow!\" A red ring round you: she is about to run circles."))

    fr = frame(36)
    s = shelly()
    for i, t in enumerate((0.0, 0.8, 1.6, 2.4)):
        ghost = s.copy()
        ghost.putalpha(s.getchannel("A").point(lambda a, i=i: a * (i + 1) // 4))
        place(fr, ghost, round(cx + 22 * math.cos(t)), round(cy + 10 + 14 * math.sin(t)))
    puts(fr, (mc, cx, cy + 10))
    out.append((fr, "2. She runs circles round you, a fast turtle."))

    fr = frame(36)
    puts(fr, (flash(mc, 0.6), cx, cy + 10), (s, 88, 40))
    over(fr, lambda d: (stars(d, cx, cy - 16), d.line((60, 46, 80, 38), fill=(255, 255, 255, 200))))
    out.append((fr, "3. She hits and is gone."))

    fr = frame(36)
    puts(fr, (shelly("tired"), 72, 50), (mc, cx - 20, cy + 10))
    out.append((fr, "4. Drawback: out of breath, hands on knees, slower than anyone for a few seconds. "
                    "\"I'm... fine.\""))
    return out


# ---------- group shot and badge ----------

def easel(d, x, y):
    """A small easel with a canvas, feet at (x, y)."""
    d.line((x - 4, y, x, y - 18), fill=(122, 84, 56, 255))
    d.line((x + 4, y, x, y - 18), fill=(122, 84, 56, 255))
    d.rectangle((x - 6, y - 20, x + 6, y - 9), fill=(250, 246, 232, 255), outline=(122, 84, 56, 255))
    d.line((x - 4, y - 12, x + 3, y - 17), fill=TEAL + (255,))
    d.point((x + 2, y - 13), fill=PAINTS[1] + (255,))


GROUP = [  # sprite, feet x, head y for the bubble, bubble text, bubble lift
    (lambda: sandro("paint"), 16, 22, "A fine composition.", 0),
    (carrotnose, 50, 16, "Mind your manners, children.", 30),
    (pumpoo, 84, 22, "HA HA HA!", 0),
    (fidger, 114, 18, "Are we going? Now? Now?", 18),
    (shelly, 142, 22, "Keep up!", 0),
]


def group_scene():
    fr = snow_ground(156, 60, 41)
    over(fr, lambda d: easel(d, 28, 56))
    for make, x, _, _, _ in GROUP:
        spr = make()
        if make is fidger:
            spr = spin_blur(spr)
        place(fr, spr, x, 56 if make is not shelly else 48)
    place(fr, snowman(), 64, 58)
    over(fr, lambda d: ([d.line((150 - k * 2, 30 + k * 4, 154 - k * 2, 30 + k * 4), fill=(150, 170, 196, 255)) for k in range(3)],
                        d.line((106, 50, 108, 52), fill=INK + (255,)), d.line((121, 50, 123, 48), fill=INK + (255,))))
    return fr


def badge_large():
    """The gang mark at 20x20: a turtle seen from above, its shell ice blue with a teal rim,
    the plate lines in white forming a snowflake; teal head and flippers."""
    img = Image.new("RGBA", (20, 20))
    d = ImageDraw.Draw(img)
    for x, y in ((9, 0), (2, 3), (15, 3), (2, 15), (15, 15)):  # head and flippers
        d.ellipse((x, y, x + 2, y + 2), fill=TEAL + (255,), outline=INK + (255,))
    d.ellipse((2, 2, 17, 18), fill=TEAL + (255,), outline=INK + (255,))
    d.ellipse((4, 4, 15, 16), fill=(104, 176, 210, 255))
    cx, cy = 9.5, 10
    for i in range(6):
        t = i * math.pi / 3 + math.pi / 6
        ex, ey = cx + 5.5 * math.cos(t), cy + 5.5 * math.sin(t)
        d.line((cx, cy, ex, ey), fill=SNOW + (255,))
        mx, my = cx + 3.4 * math.cos(t), cy + 3.4 * math.sin(t)
        for s in (-1, 1):
            d.point((round(mx + 1.3 * math.cos(t + s * 1.0)), round(my + 1.3 * math.sin(t + s * 1.0))), fill=SNOW + (255,))
    d.point((round(cx), round(cy)), fill=TEAL_DARK + (255,))
    return img


# ---------- the sheet ----------

BG = (34, 44, 58, 255)
PANEL = (48, 62, 80)
TITLE = (170, 222, 240)

TURTLES = [
    (pumpoo, "PUMPOO (leader)  level 14", "Weapon: club",
     "Big, loud and cheerful; a plumber or fireman who loves water. Overalls, rubber boots, a hand-pump "
     "water tank made from a turtle shell on his back."),
    (sandro, "SANDRO  level 12", "Weapon: spear with a big brush tied at the tip",
     "The painter. Calm, soft-spoken, artsy; calls a fight \"a composition\". Beret, a smock covered in "
     "paint splatters (his hacker dots), a palette shaped like a turtle shell on his back."),
    (fidger, "FIDGER  level 12", "Weapon: two short swords",
     "Restless, can't stand still, talks fast, taps his feet. A hoodie with spiral stripes, a "
     "turtle-shell beanie with a propeller."),
    (carrotnose, "MR. CARROTNOSE  level 11", "Weapon: bow",
     "A polite, old-fashioned gentleman who treats his snowmen like his children. Top hat, long scarf, "
     "white coat with coal-black buttons, a turtle brooch, a real carrot nose he is proud of."),
    (shelly, "SHELLY  level 10", "Weapon: short sword",
     "Confident, competitive, always first, mocks anyone slow. The first woman among the hacker groups. "
     "Headband, track jacket, ponytail, sneakers, a small shell on her back like a racing backpack."),
]

STRIPS = [
    ("SANDRO - PAINT DISGUISE", disguise_frames),
    ("SANDRO - MIND CONTROL", mind_frames),
    ("PUMPOO - WATER JET AND ICE FLOOR", jet_frames),
    ("FIDGER - SPIN AND SNOW CLOUD", spin_frames),
    ("MR. CARROTNOSE - SNOWMEN", snowmen_frames),
    ("SHELLY - RUN CIRCLES", run_frames),
]


def build():
    scale, fscale, cell = 5, 3, 284
    fw, fh = 96, 72
    width = 14 + 5 * (fw * fscale + 10) + 14
    sheet = Image.new("RGBA", (width, 4000), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "THE SNOW TURTLES - a hacker group of five. Gang colours ice blue, white and teal. Gang mark: a turtle "
           "shell whose plates form a snowflake. Each wears one turtle detail (Sandro: shell palette; Pumpoo: shell "
           "tank;", font=FONT, fill=CREAM)
    d.text((14, 24), "Fidger: shell beanie; Mr. CarrotNose: turtle brooch; Shelly: shell backpack). Figures at 5x with "
           "game size beside; powers top-down at 3x. Red on the ground = where a power will hit. The last step of "
           "every power is its drawback.", font=FONT, fill=CREAM)

    y = 48
    text_bottom = y
    for i, (draw, name, weapon, note_text) in enumerate(TURTLES):
        x = 14 + i * cell
        img = draw()
        big = img.resize((W * scale, H * scale), Image.NEAREST)
        label(d, x, y, name)
        d.rectangle((x, y + 18, x + big.width, y + 18 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, y + 18))
        sheet.alpha_composite(img, (x + big.width + 8, y + 18 + big.height - H))
        ty = y + 24 + big.height
        for j, ln in enumerate(wrap(d, weapon, cell - 14)):
            d.text((x, ty + j * 12), ln, font=FONT, fill=TITLE)
            ty2 = ty + (j + 1) * 12
        for j, ln in enumerate(wrap(d, note_text, cell - 14)):
            d.text((x, ty2 + 4 + j * 12), ln, font=FONT, fill=CREAM)
            text_bottom = max(text_bottom, ty2 + 4 + (j + 1) * 12)
    y = text_bottom + 20

    for name, make in STRIPS:
        frames = make()
        label(d, 14, y, name)
        bottom = y + 18
        for i, (fr, cap) in enumerate(frames):
            fx = 14 + i * (fw * fscale + 10)
            sheet.alpha_composite(fr.resize((fw * fscale, fh * fscale), Image.NEAREST), (fx, y + 18))
            d.rectangle((fx - 1, y + 17, fx + fw * fscale, y + 18 + fh * fscale), outline=INK)
            lines = wrap(d, cap, fw * fscale)
            for j, ln in enumerate(lines):
                d.text((fx, y + 22 + fh * fscale + j * 12), ln, font=FONT, fill=CREAM)
            bottom = max(bottom, y + 26 + fh * fscale + len(lines) * 12)
        if len(frames) < 5:  # game-size copies in the free slot
            gx = 14 + 4 * (fw * fscale + 10)
            d.text((gx, y + 4), "game size:", font=FONT, fill=CREAM)
            for i, (fr, _) in enumerate(frames):
                sheet.alpha_composite(fr, (gx + (i % 2) * (fw + 6), y + 18 + (i // 2) * (fh + 6)))
        y = bottom + 16

    label(d, 14, y, "THE GANG")
    scene = group_scene()
    gs = 4
    big = scene.resize((scene.width * gs, scene.height * gs), Image.NEAREST)
    top = y + 24
    sheet.alpha_composite(big, (14, top))
    d.rectangle((13, top - 1, 14 + big.width, top + big.height), outline=INK)
    for _, x, head, text, lift in GROUP:
        bubble(d, 14 + x * gs, top + head * gs - 4 - lift, text)
    d.text((14, top + big.height + 6), "Shelly already ahead, Fidger fidgeting, Mr. CarrotNose with a small snowman, "
           "Pumpoo grinning in the middle, Sandro painting. Game size:", font=FONT, fill=CREAM)
    sheet.alpha_composite(scene, (14 + big.width - scene.width, top + big.height + 22))

    bx = 14 + big.width + 50
    label(d, bx, y, "THE GANG MARK: SNOWFLAKE SHELL")
    sheet.alpha_composite(badge_large().resize((160, 160), Image.NEAREST), (bx, top))
    small = Image.new("RGBA", (W, H))
    badge(Fig(small, 0, 0), 0, 0)
    sheet.alpha_composite(small.crop((0, 0, 3, 3)).resize((48, 48), Image.NEAREST), (bx + 190, top + 56))
    for j, ln in enumerate(wrap(d, "Left: the mark at 8x for flags, patches and the ship. Right: the 3x3 version "
                                   "every Turtle wears, at 16x.", 280)):
        d.text((bx, top + 172 + j * 12), ln, font=FONT, fill=CREAM)
    y = max(top + big.height + 22 + scene.height, top + 210) + 14
    return sheet.crop((0, 0, width, y))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
