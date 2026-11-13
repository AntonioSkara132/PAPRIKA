#!/usr/bin/python3
"""Concept sheet: the landing on Smokva and the MC's duel with Dvornik.

After the Admins are beaten on the bridge, Veki lowers the damaged Kizaru ship onto the Smokva
pad on the chain, where the Lasta usually stands. The Lasta stays in the air above the pad, and
the MC jumps down from her to fight Dvornik alone (user, 2026-11-10). Dvornik's Banishing volley
cannot banish the MC, a Brine, but the bolts still hurt like ordinary bolts.

The sheet shows:
- the landing in four frames: the ship comes down, the Lasta hovers, the MC jumps, Dvornik waits;
- two places for the duel to choose from: A, the bar's yard (tables, the fig tree, beer barrels
  on the terrace), and B, the pad itself, next to the downed ship (open rock, craters, crates);
- the end: gold plates crack off, he slips in beer or mud and stops to clean himself, and at the
  end the MC takes the armor and he walks off to a Republic launch.

Figures come from the approved concepts: Dvornik variant A (create_dvornik_concept.py), the
Republic soldiers (create_artichoke_concept.py), the MC, Krešo and the Lasta from the game art.
Deterministic. Writes art/concepts/dvornik_duel_concept.png.
"""
from pathlib import Path
import random

from PIL import Image, ImageDraw

import create_dvornik_concept as dc
from create_skamp_cast_concept import place, sprite, over, WHITE
from create_otpornik_ship_art import FONT
from create_artichoke_concept import REPUBLIC_SOLDIERS

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/dvornik_duel_concept.png"

BG = (22, 20, 36, 255)
PANEL = (34, 30, 52, 255)
YELLOW = (246, 200, 64)
INK = (28, 23, 48)
RED = (255, 64, 64)
LAV = (196, 168, 255)
BEER = (214, 150, 40)
MUD = (100, 72, 44)
GOLD = (246, 200, 64)

FRAME_W, FRAME_H = 320, 200


def outside(x, y):
    """A FRAME_W x FRAME_H crop of the Smokva outside map at 1x, top left at map pixel (x, y)."""
    img = Image.open(ROOT / "assets/art/smokva/outside.png").convert("RGBA")
    return img.crop((x, y, x + FRAME_W, y + FRAME_H))


def side_ship(scale=0.5):
    ship = Image.open(ROOT / "assets/art/smokva/kizaru_ship_side_damaged.png").convert("RGBA")
    return ship.resize((int(ship.width * scale), int(ship.height * scale)), Image.NEAREST)


def lasta(scale=0.45):
    img = Image.open(ROOT / "assets/art/otpornik/lasta.png").convert("RGBA")
    return img.resize((int(img.width * scale), int(img.height * scale)), Image.NEAREST)


def dvornik():
    return dc.dvornik_a()


def mc():
    return sprite("assets/art/player_blue.png")


def label(d, x, y, text):
    d.rectangle((x, y, x + int(d.textlength(text, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=INK)


def wrap(d, text, width):
    lines, cur = [], ""
    for word in text.split():
        test = (cur + " " + word).strip()
        if d.textlength(test, font=FONT) > width and cur:
            lines.append(cur)
            cur = word
        else:
            cur = test
    return lines + [cur]


def caption(sheet, x, y, text, width):
    d = ImageDraw.Draw(sheet)
    for i, line in enumerate(wrap(d, text, width)):
        d.text((x, y + i * 12), line, font=FONT, fill=WHITE)


def dotted(d, points, fill, step=4):
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        n = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) / step))
        for i in range(0, n, 2):
            t = i / n
            d.point((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), fill=fill)


def hover_lasta(frame, x, y, height):
    """The Lasta in the air: her shadow on the ground at (x, y), the ship `height` px above it."""
    ship = lasta()
    over(frame, lambda d: d.ellipse((x - ship.width // 2 + 8, y - 5, x + ship.width // 2 - 8, y + 5), fill=(0, 0, 0, 70)))
    frame.alpha_composite(ship, (x - ship.width // 2, y - height - ship.height))


# ---------- the landing ----------

def landing_frames():
    frames = []
    # 1. The Kizaru ship comes down on the chain; the Lasta above holds it.
    f = outside(0, 70)
    over(f, lambda d: d.line((75, 60, 75, 80), fill=(150, 150, 160), width=1))
    f.alpha_composite(side_ship(), (20, 70))
    hover_lasta(f, 75, 150, 75)
    frames.append((f, "1. Veki lowers the Kizaru ship onto the pad on the hook's chain. Smoke from its stern, plates hanging loose."))
    # 2. The chain is let go; the Lasta hovers over the pad.
    f = outside(0, 70)
    f.alpha_composite(side_ship(), (20, 92))
    hover_lasta(f, 150, 175, 70)
    frames.append((f, "2. The chain drops. The Lasta stays in the air over the pad, her ramp down. Donat, Davor, Opto and Krešo watch from it."))
    # 3. The MC jumps down; Dvornik waits.
    f = outside(0, 70)
    f.alpha_composite(side_ship(), (20, 92))
    hover_lasta(f, 150, 175, 70)
    over(f, lambda d: dotted(d, [(150, 50), (165, 80), (180, 120), (190, 150)], (255, 255, 255, 220)))
    place(f, mc(), 192, 158)
    place(f, dvornik(), 250, 150)
    frames.append((f, "3. The MC jumps from the ramp. Dvornik stands on the bridge to the yard, wiping a bolt: \"Just you? How economical.\""))
    # 4. Soldiers ring the duel.
    f = outside(130, 90)
    rng = random.Random(4)
    for i, (x, y) in enumerate([(30, 70), (60, 40), (250, 40), (290, 80), (40, 170), (290, 170)]):
        place(f, REPUBLIC_SOLDIERS[i % len(REPUBLIC_SOLDIERS)], x, y)
    place(f, mc(), 120, 130)
    place(f, dvornik(), 190, 110)
    frames.append((f, "4. Republic soldiers stand round the yard and keep out of it: the duel is his, he wants no help. They only watch."))
    return frames


# ---------- the two places to choose from ----------

def arena_yard():
    f = outside(195, 90)
    d = ImageDraw.Draw(f)
    d.rectangle((6, 4, FRAME_W - 6, FRAME_H - 4), outline=YELLOW)
    for x, y in ((150, 30), (176, 30), (202, 30)):  # beer barrels on the terrace
        d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(120, 78, 46), outline=INK)
        d.line((x - 6, y, x + 6, y), fill=(84, 88, 102))
    d.ellipse((120, 150, 160, 166), fill=BEER + (180,))
    d.ellipse((40, 110, 70, 122), fill=MUD + (220,))
    place(f, mc(), 90, 140)
    place(f, dvornik(), 210, 120)
    d.text((10, 186), "fenced yard; tables and barrels to throw; beer and mud", font=FONT, fill=WHITE)
    return f


def arena_pad():
    f = outside(0, 110)
    d = ImageDraw.Draw(f)
    f.alpha_composite(side_ship(), (10, 52))
    d.rectangle((6, 4, FRAME_W - 6, FRAME_H - 4), outline=YELLOW)
    for x, y in ((180, 150), (200, 160), (260, 120)):  # cargo crates off the ship
        d.rectangle((x - 6, y - 6, x + 6, y + 6), fill=(120, 78, 46), outline=INK)
    d.ellipse((220, 160, 250, 172), fill=MUD + (220,))
    place(f, mc(), 160, 120)
    place(f, dvornik(), 250, 100)
    d.text((10, 186), "open rock by the downed ship; crates; craters of mud", font=FONT, fill=WHITE)
    return f


# ---------- the fight and the end ----------

def fight_frames():
    frames = []
    # Volley: Banishing bolts as plain damage.
    f = outside(195, 90)
    place(f, dvornik(), 220, 110)
    place(f, mc(), 100, 120)

    def volley(d):
        for dy in (-30, -15, 0, 15, 30):
            d.line((205, 100, 115, 105 + dy), fill=LAV, width=1)
            d.rectangle((113, 104 + dy, 116, 107 + dy), fill=LAV)
    over(f, volley)
    frames.append((f, "The Banishing volley: five bolts in a fan. They can't banish a Brine, so each one is an ordinary bolt. The gaps are where you stand."))
    # Dirt: he slips in beer and stops to clean.
    f = outside(195, 90)
    over(f, lambda d: d.ellipse((190, 115, 240, 132), fill=BEER + (190,)))
    place(f, dvornik(), 215, 125)
    over(f, lambda d: d.text((206, 76), "!", font=FONT, fill=WHITE))
    place(f, mc(), 160, 128)
    frames.append((f, "Knock a barrel over and he slips in the beer. He stops to wipe his armor with a white cloth: the opening."))
    # Plates crack off.
    f = outside(195, 90)
    place(f, dvornik(), 200, 120)

    def plates(d):
        for x, y in ((180, 128), (220, 132), (190, 140), (230, 118)):
            d.rectangle((x, y, x + 3, y + 2), fill=GOLD)
    over(f, plates)
    place(f, mc(), 140, 124)
    frames.append((f, "At each quarter of his health gold plates crack off and he gets faster, not weaker. Dirt shows on the navy underneath."))
    # The end.
    f = outside(0, 110)
    f.alpha_composite(side_ship(), (10, 52))
    place(f, mc(), 190, 120)
    over(f, lambda d: d.rectangle((182, 92, 198, 100), fill=GOLD, outline=INK))
    place(f, dvornik(), 270, 140)
    over(f, lambda d: dotted(d, [(270, 140), (300, 170)], (255, 255, 255, 200)))
    frames.append((f, "The end: the MC takes the Elite Armor. Dvornik, in his navy underclothes and still in his white gloves, walks to a Republic launch and leaves."))
    return frames


def build():
    landing = landing_frames()
    fights = fight_frames()
    scale = 2
    cell_w, cell_h = FRAME_W * scale // 2 + 20, FRAME_H * scale // 2 + 60
    sheet = Image.new("RGBA", (24 + 4 * cell_w, 40 + (cell_h + 30) * 3 + 20), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "THE LANDING ON SMOKVA AND THE DUEL WITH DVORNIK", font=FONT, fill=YELLOW)
    d.text((14, 22), "The Lasta hovers over the pad and the MC jumps down alone. Banishing bolts can't banish him but still hurt. Choose where the duel is fought: A or B.", font=FONT, fill=WHITE)

    def row(y, title, entries):
        label(d, 14, y, title)
        for i, (img, text) in enumerate(entries):
            x = 14 + i * cell_w
            sheet.alpha_composite(img, (x, y + 18))
            caption(sheet, x, y + 22 + img.height, text, img.width)

    row(42, "THE LANDING", landing)
    row(42 + cell_h + 30, "WHERE THE DUEL IS FOUGHT: A, THE YARD   |   B, THE PAD", [
        (arena_yard(), "A, the yard: Krešo's tables and benches, the fig tree in the middle, beer barrels on the terrace. More to throw, more beer to slip in, more cover from bolts."),
        (arena_pad(), "B, the pad: open rock beside the downed Kizaru ship, cargo crates thrown out of it, crater mud. Fewer things in the way; bolts are harder to hide from."),
    ])
    row(42 + (cell_h + 30) * 2, "IN THE DUEL AND AT THE END", fights)
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
