#!/usr/bin/python3
"""Concept sheet for Donat's part of step 4 after Krpa: on a Breecian ice planet, where Donat is
looking for a ride back to the Sea of Propuh, a hacker on Gregorio's payroll tries to arrest him.
The user's idea (2026-11-25): a snow, tundra or ice planet, but with better infrastructure and
houses than Artichoke's trenches.

art/concepts/breecia_ice_concept.png:
- three ideas for the town, each with its own way to look for a ride;
- three candidates for the hacker, in the approved hacker style (rapper fashion made wonky,
  always with dots), each with a power that answers Donat's glitch evade;
- the scene beats.

Only the part of the town the scene needs is built (user, 2026-11-25): a few streets where
Donat asks for a ride and the place of the fight, not a whole planet.
Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK, canvas
from create_skamp_concept import person, shade
from create_phoenix_concept import WHITE, WHITE_D, FLAG, FLAG_D, GLOW, GLASS, STEEL, STEEL_DARK, CREAM, GOLD, OBSIDIAN
from create_phoenix_victory_concept import BG, PANEL, font, sprite, put, tag, text_block

OUT = HERE / "art/concepts/breecia_ice_concept.png"

SNOW = (226, 232, 240)
SNOW_SHADE = (184, 196, 214)
ICE = (160, 200, 222)
ICE_DARK = (110, 150, 180)
SKY_TOP = (34, 40, 70)
SKY_LOW = (90, 104, 140)
STEAM = (236, 240, 246)
WOOD = (120, 70, 50)
STONE = (140, 134, 140)
HOUSE_COLOURS = (FLAG_D, (176, 64, 52), (150, 50, 46), (200, 186, 160), (120, 56, 52))
DOT = (250, 220, 90)


def sky(img, d, w, h):
    for y in range(h):
        t = y / h
        d.line((0, y, w, y), fill=tuple(int(SKY_TOP[i] + (SKY_LOW[i] - SKY_TOP[i]) * t) for i in range(3)))
    r = random.Random(1)
    for _ in range(40):
        d.point((r.randrange(w), r.randrange(h // 2)), fill=WHITE_D)


def snowfall(d, w, h, seed, n=120):
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randrange(w), r.randrange(h)
        d.point((x, y), fill=WHITE)


def house(d, x, base, w, floors, colour, seed, chimney=True):
    """A Breecian winter house: painted walls, a steep roof under snow, lit windows."""
    r = random.Random(seed)
    top = base - floors * 14
    d.rectangle((x, top, x + w, base), fill=colour, outline=INK)
    d.line((x, top + 2, x + w, top + 2), fill=WHITE)
    for f in range(floors):
        for wx in range(x + 4, x + w - 5, 9):
            lit = r.random() < .7
            d.rectangle((wx, top + 4 + f * 14, wx + 4, top + 10 + f * 14), fill=GLOW if lit else (50, 50, 70), outline=INK)
    peak = top - w // 2 - 4
    d.polygon([(x - 3, top), (x + w // 2, peak), (x + w + 3, top)], fill=(70, 50, 50), outline=INK)
    d.polygon([(x - 3, top), (x + w // 2, peak), (x + w + 3, top), (x + w // 2, peak + 5)], fill=SNOW, outline=INK)
    if chimney:
        cx = x + w * 3 // 4
        d.rectangle((cx, peak + 6, cx + 4, peak + 16), fill=STONE, outline=INK)
        for k in range(4):
            d.ellipse((cx - k * 2, peak - 4 - k * 6, cx + 5 - k * 2, peak + 1 - k * 6), fill=STEAM)
    d.rectangle((x + w // 2 - 3, base - 9, x + w // 2 + 3, base), fill=WOOD, outline=INK)


def lamp(d, x, base):
    d.line((x, base, x, base - 16), fill=INK)
    d.rectangle((x - 2, base - 19, x + 2, base - 15), fill=GLOW, outline=INK)


def flag(d, x, base):
    d.line((x, base, x, base - 30), fill=INK)
    d.rectangle((x + 1, base - 30, x + 13, base - 26), fill=FLAG)
    d.rectangle((x + 1, base - 26, x + 13, base - 22), fill=WHITE)


def scene_frame(w=360, h=200):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    sky(img, d, w, h)
    return img, d


# ---------- the three towns ----------

def town_springs():
    """A: Toplica, a hot-spring town. Pipes from the springs heat the streets, so the town is
    clear and green-black while the tundra round it is white. Steaming pools, a bath house, the
    spaceport on the edge where the haulers stop to warm up."""
    img, d = scene_frame()
    d.polygon([(0, 110), (80, 70), (150, 96), (240, 60), (360, 100), (360, 200), (0, 200)], fill=SNOW_SHADE, outline=INK)
    d.rectangle((0, 140, 360, 200), fill=SNOW)
    d.rectangle((40, 150, 300, 200), fill=(70, 74, 72))                       # heated paving, no snow
    for x in range(40, 300, 16):
        d.line((x, 150, x - 6, 200), fill=(84, 88, 86))
    for x in (60, 120, 180, 240):                                             # pipes under the street
        d.line((x, 150, x, 200), fill=(176, 120, 70))
    for i, (x, w, f) in enumerate(((44, 30, 2), (84, 26, 3), (150, 40, 2))):
        house(d, x, 150, w, f, HOUSE_COLOURS[i], 10 + i)
    d.rectangle((210, 112, 290, 150), fill=CREAM, outline=INK)               # the bath house
    d.polygon([(206, 112), (250, 90), (294, 112)], fill=SNOW, outline=INK)
    d.ellipse((236, 96, 264, 110), fill=GLASS, outline=INK)
    d.text((222, 128), "TERME", fill=FLAG_D)
    for x, y in ((300, 176), (330, 160)):                                     # outdoor pools
        d.ellipse((x - 22, y - 8, x + 22, y + 8), fill=(90, 170, 180), outline=INK)
        for k in range(3):
            d.ellipse((x - 10 + k * 8, y - 18 - k * 4, x - 2 + k * 8, y - 10 - k * 4), fill=STEAM)
    lamp(d, 140, 186)
    flag(d, 30, 150)
    d.polygon([(310, 100), (350, 100), (356, 108), (304, 108)], fill=STEEL_DARK, outline=INK)  # a hauler on the pad
    put(img, sprite("smokva/donat.png"), 120, 190)
    snowfall(d, 360, 200, 2, 60)
    return img


def town_harbour():
    """B: Ledenica, a frozen harbour. Icebreakers keep a channel open; the haulers and trawlers
    that fly on to the Sea of Propuh tie up at the stone quay. Warehouses, cranes, a sailors'
    inn, and a harbour master who checks everyone's papers."""
    img, d = scene_frame()
    d.rectangle((0, 120, 360, 200), fill=ICE)
    for x in range(0, 360, 22):
        d.line((x, 120, x + 30, 200), fill=ICE_DARK)
    d.rectangle((150, 120, 230, 200), fill=(40, 60, 90))                      # the open channel
    d.rectangle((0, 140, 150, 200), fill=STONE, outline=INK)                  # the quay
    for x in range(0, 150, 12):
        d.line((x, 140, x, 200), fill=shade(STONE, -12))
    for i, (x, w, f) in enumerate(((6, 40, 2), (52, 34, 3), (92, 44, 2))):
        house(d, x, 140, w, f, HOUSE_COLOURS[i + 1], 20 + i)
    d.line((140, 140, 140, 70), fill=STEEL_DARK, width=3)                     # crane
    d.line((140, 72, 196, 72), fill=STEEL_DARK, width=3)
    d.line((190, 72, 190, 110), fill=INK)
    d.rectangle((184, 110, 196, 118), fill=WOOD, outline=INK)
    d.polygon([(170, 150), (250, 150), (262, 136), (160, 136)], fill=FLAG_D, outline=INK)   # icebreaker
    d.rectangle((196, 120, 222, 136), fill=WHITE, outline=INK)
    d.polygon([(250, 150), (270, 136), (262, 136)], fill=STEEL, outline=INK)
    d.polygon([(240, 110), (330, 110), (344, 96), (230, 96)], fill=STEEL_DARK, outline=INK)  # a trawler-hauler
    d.rectangle((300, 84, 320, 96), fill=GLASS, outline=INK)
    lamp(d, 120, 190)
    flag(d, 10, 140)
    put(img, sprite("smokva/donat.png"), 100, 186)
    put(img, person((150, 150, 150), (40, 44, 70), (40, 40, 50)), 130, 186)   # harbour master
    snowfall(d, 360, 200, 3, 80)
    return img


def town_cable():
    """C: Vrhovo, a terraced mountain town. Houses climb the slope in rows; a cable car runs up
    to the spaceport on the ridge, the only flat ground. A ride means getting up there."""
    img, d = scene_frame()
    d.polygon([(0, 200), (0, 120), (120, 90), (260, 40), (360, 20), (360, 200)], fill=SNOW_SHADE, outline=INK)
    d.polygon([(250, 44), (360, 22), (360, 40), (260, 56)], fill=STONE, outline=INK)   # the ridge pad
    d.polygon([(300, 30), (340, 24), (346, 30), (306, 36)], fill=STEEL_DARK, outline=INK)
    rows = ((180, 0), (150, 50), (120, 100))
    for k, (base, x0) in enumerate(rows):
        d.rectangle((x0, base, x0 + 200, base + 6), fill=STONE, outline=INK)  # terrace walls
        for i in range(4):
            house(d, x0 + 6 + i * 46, base, 34, 2 if (i + k) % 2 else 1, HOUSE_COLOURS[(i + k) % 5], 30 + k * 4 + i)
    d.line((40, 196, 300, 34), fill=INK)                                      # the cable
    d.line((40, 192, 300, 30), fill=INK)
    d.rectangle((166, 100, 184, 114), fill=FLAG, outline=INK)                 # the car
    d.line((175, 100, 175, 94), fill=INK)
    d.rectangle((169, 103, 181, 108), fill=GLASS)
    put(img, sprite("smokva/donat.png"), 30, 198)
    snowfall(d, 360, 200, 4, 90)
    return img


TOWNS = (
    (town_springs, "A", "Toplica, the hot springs",
     ["Pipes from hot springs heat the streets, so the", "town is clear while the tundra round it is white.",
      "Bath house, steaming pools. Haulers stop here", "to warm up; Donat asks round the bath house."]),
    (town_harbour, "B", "Ledenica, the frozen harbour",
     ["Icebreakers keep a channel open in the ice.", "Haulers and trawlers fly on to the Sea of Propuh",
      "from the stone quay. Warehouses, cranes, an inn,", "a harbour master who checks everyone's papers."]),
    (town_cable, "C", "Vrhovo, the mountain terraces",
     ["Houses climb the slope in terraces. The", "spaceport is on the ridge, the only flat ground;",
      "a cable car goes up. The fight can be on the", "terraces, or in and on the cable car."]),
)


# ---------- the hackers (24x36) ----------

def body(hair, shirt, trousers, extra):
    img, d = canvas(24, 36)
    p = person(hair, shirt, trousers)
    img.alpha_composite(p, (4, 12))
    extra(ImageDraw.Draw(img))
    return img


def dots(d, pts):
    for x, y in pts:
        d.point((x, y), fill=DOT)


def hacker_bailiff():
    """A: the Bailiff. A powder-blue puffer tracksuit with dots, a fur trapper hat, novelty
    handcuffs as big as dinner plates on a gold chain round his neck."""
    def extra(d):
        d.rectangle((6, 9, 17, 14), fill=(120, 80, 50))                       # trapper hat
        d.rectangle((5, 13, 7, 19), fill=(150, 110, 70))
        d.rectangle((16, 13, 18, 19), fill=(150, 110, 70))
        d.rectangle((8, 8, 15, 10), fill=(170, 130, 90))
        d.line((8, 24, 16, 24), fill=GOLD)                                    # the chain
        d.ellipse((7, 25, 12, 30), outline=GOLD)                              # the cuffs
        d.ellipse((12, 25, 17, 30), outline=GOLD)
        dots(d, ((8, 31), (14, 33), (10, 35), (16, 29)))
    return body((60, 40, 30), (150, 190, 226), (120, 160, 200), extra)


def hacker_twins():
    """B: Two-Tone. A coat that is two different coats sewn down the middle, one ski boot and
    one slipper, a hat with two bobbles. Splits into copies of himself."""
    def extra(d):
        d.rectangle((8, 22, 11, 30), fill=(230, 120, 40))                     # left half orange
        d.rectangle((12, 22, 15, 30), fill=(120, 60, 160))                    # right half purple
        d.rectangle((7, 9, 16, 13), fill=(60, 180, 120))                      # bobble hat
        d.ellipse((5, 5, 9, 9), fill=WHITE)
        d.ellipse((14, 5, 18, 9), fill=WHITE)
        d.rectangle((7, 33, 10, 35), fill=(40, 40, 40))                       # ski boot
        d.rectangle((13, 33, 16, 35), fill=(240, 160, 200))                   # slipper
        dots(d, ((9, 24), (13, 26), (10, 28), (14, 29)))
    return body((240, 220, 120), (230, 120, 40), (60, 60, 80), extra)


def hacker_sleeper():
    """C: the Sleeper. A dotted dressing gown over a puffer, a sleep mask pushed up, a nightcap
    with a pom-pom, a pillow under his arm. Slows time in a bubble round him."""
    def extra(d):
        d.polygon([(7, 12), (16, 12), (20, 4)], fill=(80, 70, 150), outline=INK)   # nightcap
        d.ellipse((18, 2, 22, 6), fill=WHITE)
        d.rectangle((8, 13, 15, 15), fill=(40, 40, 60))                       # mask, pushed up
        d.rectangle((15, 24, 21, 29), fill=WHITE, outline=INK)                # pillow
        for y in range(22, 34, 2):
            d.line((7, y, 16, y), fill=(110, 90, 170))
        dots(d, ((9, 23), (12, 27), (8, 30), (14, 32)))
    return body((200, 190, 180), (110, 90, 170), (80, 70, 120), extra)


HACKERS = (
    (hacker_bailiff, "A", "The Bailiff",
     ["Throws his cuffs on a chain. The chain glitches", "into copies along Donat's evade path, so the",
      "evade that saves Donat elsewhere gets him", "caught here: he has to stop and break the chain."]),
    (hacker_twins, "B", "Two-Tone",
     ["Splits into copies of himself (the glitch that", "multiplies). Only the real one leaves tracks",
      "in the snow; Donat has to read the ground,", "not dodge everything."]),
    (hacker_sleeper, "C", "The Sleeper",
     ["Slows time in a bubble round him. Inside it,", "Donat's evade comes too late; he has to fight",
      "him from the edge, or pull him out of it.", "Yawns, and the bubble drops for a moment."]),
)


# ---------- the sheet ----------

def main():
    SW, SH = 2160, 1400
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "A BREECIAN ICE PLANET: DONAT AND GREGORIO'S HACKER", font=font(22), fill=WHITE)
    d.text((24, 44), "Step 4 after Krpa, played as Donat. He left the Lastans before Krpa and is looking for a ride "
                     "back to the Sea of Propuh. Only the part of the town the scene needs is built.", font=font(14), fill=WHITE_D)
    d.text((24, 82), "THE TOWN - pick one (the name too, or give your own)", font=font(18), fill=GOLD)
    y = 114
    for build, letter, name, lines in TOWNS:
        pic = build()
        pic = pic.resize((pic.width * 2, pic.height * 2), Image.NEAREST)
        img.alpha_composite(pic, (24, y))
        d.rectangle((22, y - 2, 24 + pic.width + 1, y + pic.height + 1), outline=INK, width=3)
        d.text((24 + pic.width + 20, y + 4), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, 24 + pic.width + 20, y + 32, [(t, WHITE_D, 13) for t in lines])
        y += pic.height + 18
    rx = 1180
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    d.text((rx, 90), "GREGORIO'S HACKER - pick one", font=font(18), fill=GOLD)
    y = 124
    for build, letter, name, lines in HACKERS:
        spr = build()
        img.alpha_composite(spr.resize((spr.width * 5, spr.height * 5), Image.NEAREST), (rx, y))
        d.text((rx + 140, y + 4), "%s  %s" % (letter, name), font=font(16), fill=WHITE)
        text_block(d, rx + 140, y + 32, [(t, WHITE_D, 13) for t in lines])
        y += 196
    d.line((rx, y, SW - 36, y), fill=INK, width=2)
    d.text((rx, y + 12), "THE SCENE (proposal)", font=font(17), fill=GOLD)
    text_block(d, rx, y + 40, [
        ("1. Control switches to Donat. He asks round for a ride to the Sea of", CREAM, 14),
        ("   Propuh. Captains won't take a hacker without Breecian papers.", CREAM, 14),
        ("2. One captain says yes, for cash, at night. At the meeting place the", CREAM, 14),
        ("   hacker is waiting: \"Donat of the Lastans? You're under arrest.\"", CREAM, 14),
        ("3. The boss fight. The hacker is level 14-15, Donat fights alone.", CREAM, 14),
        ("4. Beaten, the hacker drops the arrest order: the charge is murder of", CREAM, 14),
        ("   a Breecian officer, and it bears Gregorio's own seal. The captain", CREAM, 14),
        ("   was paid to set it up. Donat: \"He wants me out of the way before", CREAM, 14),
        ("   he does something to them.\" He takes the captain's ship to Phoenix.", CREAM, 14),
    ])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    main()
