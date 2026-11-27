#!/usr/bin/python3
"""Concept sheet for Ledomat, the frozen harbour on a Breecian ice planet (user's pick of
2026-11-25: town B of art/concepts/breecia_ice_concept.png, named Ledomat). Only the part
the scene needs (user, 2026-11-25): one street of the town, the quay and the harbour ice.

Overview at 1x, in the style of the other world sheets: buildings drawn upright on a
top-down ground, yellow labels, numbered places, Donat where he starts, the three hackers
where they wait, and the way to the meeting (red dashed line).

North to south:
- the town street: Breecian winter houses with steep snowy roofs, the inn "Pod Sidrom" where
  the captains drink, the harbour master's office with the flag; lamps, cleared paving;
- the stone quay: three warehouses, a crane, crates; three berths along the south edge: a
  trawler, the hauler of the captain who takes Donat's money, and an icebreaker;
- the harbour ice: the open channel the icebreaker keeps clear along the quay and out to the
  east; ice-fishing huts on the ice to the south-west, where the hackers wait; cracks and
  holes in the ice.

Writes art/concepts/ledomat_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK, canvas
from create_skamp_concept import dashed, shade
from create_phoenix_concept import WHITE, WHITE_D, FLAG, FLAG_D, GLOW, GLASS, STEEL, STEEL_DARK, CREAM, GOLD
from create_phoenix_victory_concept import BG, font, sprite, put, tag, text_block, RED_LINE
from create_breecia_ice_concept import (SNOW, SNOW_SHADE, ICE, ICE_DARK, STEAM, WOOD, STONE, HOUSE_COLOURS,
                                        hacker_bailiff, hacker_twins, hacker_sleeper)

OUT = HERE / "art/concepts/ledomat_concept.png"
W, H = 1024, 704
STREET = (186, 236)          # y range of the town street
QUAY = (300, 420)            # y range of the stone quay
CHANNEL = 470                # the open water runs from the quay edge to this y
WATER = (34, 54, 84)
WATER_LIGHT = (60, 90, 124)
PAVING = (124, 120, 124)
PAVING_LINE = (108, 104, 110)
QUAY_STONE = (150, 144, 140)
QUAY_LINE = (126, 120, 118)

# Upright things on the map: (kind, x of the left edge, bottom y, seed).
HOUSES = [(20, 180, 0, 44, 2), (80, 182, 1, 40, 3), (130, 180, 2, 36, 2), (420, 182, 3, 40, 2), (468, 180, 4, 34, 3),
          (700, 182, 1, 44, 2), (752, 180, 2, 36, 3), (800, 182, 0, 40, 2), (900, 180, 3, 44, 3), (952, 182, 4, 40, 2)]
# The back row: the town goes on up the hill behind the street (scenery, not walkable).
BACK_ROW = [(x, 104 + (i % 3) * 6, (i + 2) % 5, 36 + (i * 7) % 12, 2 + i % 2) for i, x in enumerate(range(10, 1000, 52))]
INN = (200, 182)
OFFICE = (560, 182)
WAREHOUSES = [(60, 300), (440, 300), (800, 300)]
CRANE = (660, 380)
BERTHS = {"trawler": (120, 470), "hauler": (470, 472), "icebreaker": (800, 470)}
HUTS = [(150, 600), (236, 640), (96, 662), (300, 580)]
RAMPS = [(330, 420), (40, 420)]
PLACES = {1: ((248, 196), "inn: Pod Sidrom"), 2: ((600, 196), "harbour master"), 3: ((520, 410), "the hauler's berth"),
          4: ((200, 610), "the meeting: ice huts"), 5: ((900, 520), "open channel")}
DONAT_AT = (300, 214)
HACKERS_AT = [(170, 622), (210, 628), (250, 618)]
ROUTE = [(300, 220), (330, 290), (340, 360), (330, 430), (280, 520), (220, 600)]


def house(w, floors, colour, seed):
    """A Breecian winter house: painted walls, a steep roof under snow, lit windows, a chimney."""
    r = random.Random(seed)
    h = floors * 14 + w // 2 + 30
    img, d = canvas(w + 8, h)
    base, x = h - 1, 4
    top = base - floors * 14
    d.rectangle((x, top, x + w, base), fill=colour, outline=INK)
    d.line((x, top + 2, x + w, top + 2), fill=WHITE)
    for f in range(floors):
        for wx in range(x + 4, x + w - 5, 9):
            d.rectangle((wx, top + 4 + f * 14, wx + 4, top + 10 + f * 14),
                        fill=GLOW if r.random() < .7 else (50, 50, 70), outline=INK)
    peak = top - w // 2 - 4
    d.polygon([(x - 3, top), (x + w // 2, peak), (x + w + 3, top)], fill=(70, 50, 50), outline=INK)
    d.polygon([(x - 3, top), (x + w // 2, peak), (x + w + 3, top), (x + w // 2, peak + 5)], fill=SNOW, outline=INK)
    cx = x + w * 3 // 4
    d.rectangle((cx, peak + 8, cx + 4, peak + 18), fill=STONE, outline=INK)
    d.rectangle((x + w // 2 - 3, base - 9, x + w // 2 + 3, base), fill=WOOD, outline=INK)
    return img


def inn():
    img = house(64, 2, (110, 70, 50), 40)
    d = ImageDraw.Draw(img)
    hgt = img.height
    d.rectangle((8, hgt - 48, 66, hgt - 36), fill=CREAM, outline=INK)
    d.text((10, hgt - 48), "POD SIDROM", fill=INK)
    d.line((60, hgt - 30, 70, hgt - 30), fill=INK)                 # a hanging anchor sign
    d.rectangle((66, hgt - 30, 72, hgt - 22), fill=STEEL_DARK, outline=INK)
    return img


def office():
    img = house(56, 2, FLAG_D, 41)
    d = ImageDraw.Draw(img)
    hgt = img.height
    d.line((52, hgt - 1, 52, hgt - 60), fill=INK)
    d.rectangle((53, hgt - 60, 63, hgt - 56), fill=FLAG)
    d.rectangle((53, hgt - 56, 63, hgt - 52), fill=WHITE)
    d.rectangle((10, hgt - 36, 46, hgt - 30), fill=WHITE, outline=INK)
    return img


def warehouse(seed):
    r = random.Random(seed)
    w, h = 120, 62
    img, d = canvas(w, h)
    colour = r.choice(((96, 84, 80), (110, 70, 60), (84, 90, 100)))
    d.rectangle((0, 22, w - 1, h - 1), fill=colour, outline=INK)
    d.polygon([(0, 22), (w // 2, 2), (w - 1, 22)], fill=SNOW, outline=INK)
    d.rectangle((40, 34, 80, h - 1), fill=shade(colour, -24), outline=INK)
    for x in range(44, 80, 6):
        d.line((x, 35, x, h - 2), fill=shade(colour, -10))
    d.text((8, 26), "SKLADISTE %d" % (seed % 3 + 1), fill=CREAM)
    return img


def crane():
    img, d = canvas(70, 90)
    d.rectangle((10, 30, 18, 89), fill=STEEL_DARK, outline=INK)
    d.line((14, 30, 66, 30), fill=STEEL_DARK, width=3)
    d.line((14, 10, 60, 30), fill=INK)
    d.line((14, 10, 14, 30), fill=INK)
    d.line((60, 30, 60, 60), fill=INK)
    d.rectangle((54, 60, 66, 68), fill=WOOD, outline=INK)
    return img


def crates(seed):
    r = random.Random(seed)
    img, d = canvas(40, 26)
    for i in range(4):
        x, y = r.randint(0, 24), r.randint(6, 12)
        d.rectangle((x, y, x + 14, y + 12), fill=WOOD, outline=INK)
        d.line((x, y, x + 14, y + 12), fill=shade(WOOD, -20))
        d.rectangle((x, y - 2, x + 14, y), fill=SNOW)
    return img


def lamp():
    img, d = canvas(8, 24)
    d.line((4, 23, 4, 4), fill=INK)
    d.rectangle((1, 0, 7, 5), fill=GLOW, outline=INK)
    return img


def ship_trawler():
    img, d = canvas(150, 50)
    d.polygon([(0, 24), (140, 24), (150, 12), (6, 12)], fill=(60, 90, 110), outline=INK)
    d.rectangle((90, 0, 120, 12), fill=WHITE, outline=INK)
    d.rectangle((96, 3, 114, 8), fill=GLASS)
    d.line((30, 12, 30, -10), fill=INK)
    d.rectangle((0, 24, 150, 30), fill=WATER_LIGHT)
    return img


def ship_hauler():
    img, d = canvas(170, 56)
    d.polygon([(0, 30), (160, 30), (170, 14), (10, 14)], fill=(110, 90, 70), outline=INK)
    for x in range(20, 140, 24):
        d.rectangle((x, 4, x + 20, 14), fill=(140, 80, 50), outline=INK)
    d.rectangle((140, 0, 164, 14), fill=CREAM, outline=INK)
    d.rectangle((144, 3, 160, 8), fill=GLASS)
    d.rectangle((60, 30, 90, 36), fill=STEEL_DARK)                 # the gangway
    return img


def ship_icebreaker():
    img, d = canvas(170, 60)
    d.polygon([(0, 34), (150, 34), (170, 16), (8, 16)], fill=FLAG_D, outline=INK)
    d.polygon([(150, 34), (170, 16), (176, 34)], fill=STEEL, outline=INK)
    d.rectangle((50, 0, 100, 16), fill=WHITE, outline=INK)
    d.rectangle((56, 4, 94, 9), fill=GLASS)
    d.rectangle((110, 4, 120, 16), fill=(40, 40, 40), outline=INK)
    return img


def ice_hut(seed):
    r = random.Random(seed)
    img, d = canvas(28, 30)
    colour = r.choice(((150, 60, 50), (60, 90, 120), (170, 140, 70)))
    d.rectangle((2, 10, 25, 29), fill=colour, outline=INK)
    d.polygon([(0, 10), (13, 0), (27, 10)], fill=SNOW, outline=INK)
    d.rectangle((10, 18, 16, 29), fill=shade(colour, -30), outline=INK)
    d.rectangle((19, 2, 22, 8), fill=STONE, outline=INK)
    return img


def ground():
    img = Image.new("RGBA", (W, H), SNOW)
    d = ImageDraw.Draw(img)
    r = random.Random(9)
    for _ in range(900):                                           # snow texture
        x, y = r.randrange(W), r.randrange(STREET[0])
        d.point((x, y), fill=SNOW_SHADE)
    d.rectangle((0, STREET[0], W, STREET[1]), fill=PAVING)         # the cleared street
    for x in range(0, W, 14):
        d.line((x, STREET[0], x - 4, STREET[1]), fill=PAVING_LINE)
    d.line((0, STREET[0], W, STREET[0]), fill=SNOW_SHADE, width=3)
    d.rectangle((0, STREET[1], W, QUAY[0]), fill=SNOW)             # snow between street and quay
    for x0 in (300, 640):                                          # two lanes down to the quay
        d.rectangle((x0, STREET[1], x0 + 60, QUAY[0]), fill=PAVING)
    d.rectangle((0, QUAY[0], W, QUAY[1]), fill=QUAY_STONE)
    for y in range(QUAY[0], QUAY[1], 12):
        d.line((0, y, W, y), fill=QUAY_LINE)
        for x in range((y // 12) % 2 * 12, W, 24):
            d.line((x, y, x, y + 12), fill=QUAY_LINE)
    d.line((0, QUAY[1], W, QUAY[1]), fill=INK, width=2)
    d.rectangle((0, QUAY[1], W, H), fill=ICE)                      # the harbour ice
    for _ in range(140):
        x, y = r.randrange(W), r.randrange(QUAY[1], H)
        d.line((x, y, x + r.randint(10, 40), y + r.randint(-4, 4)), fill=ICE_DARK)
    d.rectangle((0, QUAY[1] + 2, W, CHANNEL), fill=WATER)          # the channel along the quay
    d.polygon([(760, CHANNEL), (W, CHANNEL - 10), (W, H), (880, H), (820, 600)], fill=WATER)   # and out east
    for _ in range(60):
        x, y = r.randrange(W), r.randrange(QUAY[1], CHANNEL)
        d.line((x, y, x + 10, y), fill=WATER_LIGHT)
    for x, y, w in ((70, 560, 14), (330, 650, 10), (400, 540, 18)):  # holes and cracks
        d.ellipse((x, y, x + w * 2, y + w), fill=WATER, outline=ICE_DARK)
    for x0, y0 in ((60, 520), (360, 600), (520, 560)):
        pts = [(x0, y0)]
        for _ in range(6):
            pts.append((pts[-1][0] + r.randint(10, 24), pts[-1][1] + r.randint(-10, 10)))
        d.line(pts, fill=(80, 120, 150), width=2)
    for x, y in RAMPS:                                             # ice ramps off the quay
        d.polygon([(x, y), (x + 40, y), (x + 50, y + 54), (x - 10, y + 54)], fill=SNOW_SHADE, outline=INK)
        for k in range(6):
            d.line((x - 2 + k * 0, y + 8 + k * 8, x + 42, y + 8 + k * 8), fill=ICE_DARK)
    return img


def main():
    img = ground()
    upright = []
    for x, bottom, ci, w, floors in BACK_ROW + HOUSES:
        upright.append((bottom, house(w, floors, HOUSE_COLOURS[ci], x), x))
    upright.append((INN[1], inn(), INN[0]))
    upright.append((OFFICE[1], office(), OFFICE[0]))
    for i, (x, bottom) in enumerate(WAREHOUSES):
        upright.append((bottom, warehouse(i), x))
    upright.append((CRANE[1], crane(), CRANE[0]))
    for i, (x, b) in enumerate(((200, 330), (380, 400), (600, 330), (740, 400), (960, 340))):
        upright.append((b, crates(i), x))
    for x in range(40, W, 120):
        upright.append((STREET[1] - 2, lamp(), x))
    for name, (x, b) in BERTHS.items():
        pic = {"trawler": ship_trawler, "hauler": ship_hauler, "icebreaker": ship_icebreaker}[name]()
        upright.append((b, pic, x))
    for i, (x, b) in enumerate(HUTS):
        upright.append((b, ice_hut(i), x))
    for bottom, pic, x in sorted(upright, key=lambda t: t[0]):
        img.alpha_composite(pic, (int(x), int(bottom - pic.height + 1)))
    d = ImageDraw.Draw(img)
    r = random.Random(3)
    for _ in range(500):                                           # falling snow
        d.point((r.randrange(W), r.randrange(H)), fill=WHITE)
    put(img, sprite("smokva/donat.png"), *DONAT_AT)
    for build, at in zip((hacker_bailiff, hacker_twins, hacker_sleeper), HACKERS_AT):
        put(img, build(), *at)
    put(img, sprite("phoenix/citizen_3.png"), 560, 214)            # harbour master at his door
    put(img, sprite("phoenix/worker.png"), 540, 404)               # the hauler's captain at the gangway
    dashed(d, ROUTE, RED_LINE, dash=8, gap=5, width=2)
    SW, SH = W * 2 + 48, H * 2 + 260
    sheet = Image.new("RGBA", (SW, SH), BG)
    sd = ImageDraw.Draw(sheet)
    sd.text((24, 14), "LEDOMAT, THE FROZEN HARBOUR (the part Donat's scene needs)", font=font(22), fill=WHITE)
    sd.text((24, 44), "A Breecian ice planet, step 4 after Krpa, played as Donat. The town street, the quay, the "
                      "harbour ice. Shown at 2x; the map is 1024 x 704.", font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    sheet.alpha_composite(img.resize((W * 2, H * 2), Image.NEAREST), (ox, oy))
    sd.rectangle((ox - 2, oy - 2, ox + W * 2 + 1, oy + H * 2 + 1), outline=INK, width=3)
    for num, ((x, y), name) in PLACES.items():
        X, Y = ox + x * 2, oy + y * 2
        sd.ellipse((X - 13, Y - 13, X + 13, Y + 13), fill=GOLD, outline=INK, width=2)
        sd.text((X - 4, Y - 8), str(num), font=font(15), fill=INK)
        tag(sd, X, Y + 28, name)
    tag(sd, ox + DONAT_AT[0] * 2, oy + DONAT_AT[1] * 2 + 16, "Donat")
    tag(sd, ox + 210 * 2, oy + 650 * 2, "the Bailiff, Two-Tone, the Sleeper")
    tag(sd, ox + 360 * 2, oy + 470 * 2, "ice ramp")
    y = oy + H * 2 + 18
    sd.text((ox, y), "HOW IT PLAYS (proposal)", font=font(17), fill=GOLD)
    text_block(sd, ox, y + 28, [
        ("1. Evening. Donat by the inn (1). The captains inside won't take a hacker; the harbour master (2) wants Breecian papers he doesn't have.", CREAM, 14),
        ("2. The hauler's captain (3) agrees: cash, after dark, \"meet me at the fishing huts, I'll row you out to the ship\". Night falls.", CREAM, 14),
        ("3. Donat walks down the ice ramp to the huts (4, red line). The three hackers step out of the huts. The fight on the ice, all three at once,", CREAM, 14),
        ("   levels 10-12. Holes and cracks in the ice; falling into the water (5) or a hole costs health and puts you back on the ice.", CREAM, 14),
        ("4. Beaten, they drop the arrest order with Gregorio's seal. Donat finds the captain at the hauler, paid to set him up, and makes him fly to Phoenix.", CREAM, 14),
    ])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    main()
