#!/usr/bin/python3
"""Concept sheet, ending C: Nikola lets it through.

The end of the Ambar chapter in the market of Pajser. Davor is dead on the street, and Julius has
glitched the MC down onto the ground. Nikola, beaten, hovers above the mushroom caps at the edge of the
market. Julius is sure the Banishing arrow cannot reach him: if the MC fires, Nikola will catch it.
The MC fires and Julius calls to Nikola. Nikola could catch it, and lets it pass. Panels:
  1. Julius gloats, Nikola hovers beaten above the caps,
  2. the MC fires and Julius calls to Nikola to catch it,
  3. Nikola watches the arrow go by and does not move,
  4. it strikes Julius, who looks back up at Nikola,
  5. Julius is erased,
and a close-up of the erasing and of the arrow.

Shared drawing (arrow, erasing, layout) is in julius_end_common.py. Deterministic. Run with /usr/bin/python3.
Writes art/concepts/julius_end_c_concept.png.
"""

from pathlib import Path
import math
import sys

from PIL import ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
import julius_end_common as je
from julius_end_common import (arrow_shape, arrow_path, bow, cast, dead, erase_at, erase_strip, glitched_down, hurt,
                               lay_at, lying, over, pin_ring, quiver, squash, stand)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_end_c_concept.png"

# this sheet's picture sits higher on the map than A and B, so the mushroom caps north of the market are in it
BOX = (484, 524, 644, 644)
MC = (506, 637)
JU = (566, 633)
DA = (598, 642)
QV = (614, 643)
NI = (551, 571)             # Nikola's shadow on the big brown cap
NI_LIFT = 9
BOW_AT = (MC[0] + 6, MC[1] - 11)
SHOT_FROM = (MC[0] + 8, MC[1] - 11)
SHOT_TO = (JU[0] - 4, JU[1] - 8)
TRAVEL = math.atan2(SHOT_TO[1] - SHOT_FROM[1], SHOT_TO[0] - SHOT_FROM[0])
NI_EYES = (NI[0], NI[1] - NI_LIFT - 27)
JU_EYES = (JU[0] - 1, JU[1] - 19)


def game(p):
    return (p[0] - BOX[0], p[1] - BOX[1])


def on_line(t):
    return (SHOT_FROM[0] + (SHOT_TO[0] - SHOT_FROM[0]) * t, SHOT_FROM[1] + (SHOT_TO[1] - SHOT_FROM[1]) * t)


def kneeling(c):
    return glitched_down(squash(c["mc"], 0.8))


def nikola(sc, c):
    """Nikola hovering over the cap, beaten; drawn above the houses so the cap does not cover him."""
    stand(sc, hurt(c["nk"]), NI, lift=NI_LIFT, rx=9, a=110, depth=990)


def dotted(sc, p0, p1, a=255, n=None, depth=995):
    """A dotted white line from p0 to p1: who is looking at what."""
    n = n or max(6, round(math.hypot(p1[0] - p0[0], p1[1] - p0[1]) / 2))

    def draw(im):
        def dots(d):
            for i in range(1, n):
                if i % 2:
                    continue
                t = i / n
                d.point((round(p0[0] + (p1[0] - p0[0]) * t), round(p0[1] + (p1[1] - p0[1]) * t)), fill=(255, 255, 255, a))
        over(im, dots)
    sc.add(depth, draw)


def base(c, mc_pose="down"):
    sc = mk.Scene(BOX)
    lay_at(sc, dead(lying(c["dv"], "right")), DA)
    quiver(sc, QV, 0)
    nikola(sc, c)
    pin_ring(sc, MC)
    if mc_pose == "down":
        lay_at(sc, glitched_down(lying(c["mc"], "left")), MC)
    else:
        stand(sc, kneeling(c), MC)
    return sc


def flying(sc, t, trail=6):
    """The MC's bow and the arrow `t` of the way to Julius."""
    def draw(im):
        bow(im, *BOW_AT, aim=1, nocked=False)
        arrow_path(im, [SHOT_FROM, on_line(max(0.05, t - 0.25))])
        arrow_shape(im, on_line(t), TRAVEL, trail=trail)
    sc.add(900, draw)


def p1(c):
    sc = base(c)
    stand(sc, c["ju"], JU)
    return sc.render()


def p2(c):
    sc = base(c, mc_pose="up")
    stand(sc, c["ju"], JU)
    flying(sc, 0.3)
    return sc.render()


def p3(c):
    sc = base(c, mc_pose="up")
    stand(sc, c["ju"], JU)
    flying(sc, 0.62)
    dotted(sc, NI_EYES, (on_line(0.62)[0] - 2, on_line(0.62)[1] - 3))

    def still(im):          # his hands stay down: a small mark at each hand, nothing reaching
        d = ImageDraw.Draw(im)
        x, y = NI[0], NI[1] - NI_LIFT
        for hx in (x - 11, x + 10):
            d.point((hx, y - 12), fill=je.WHITE)
    sc.add(996, still)
    return sc.render()


HIT = (5, 11)


def p4(c):
    sc = base(c, mc_pose="up")
    sc.add(900, lambda im: bow(im, *BOW_AT, aim=1, nocked=False))
    erase_at(sc, c["ju"], JU, 0.12, HIT, TRAVEL, seed=31)
    dotted(sc, JU_EYES, (NI[0] + 4, NI[1] - NI_LIFT - 6), a=220)
    return sc.render()


def p5(c):
    sc = base(c, mc_pose="up")
    sc.add(900, lambda im: bow(im, *BOW_AT, aim=1, nocked=False))
    erase_at(sc, c["ju"], JU, 0.5, HIT, TRAVEL, seed=31)
    return sc.render()


def build():
    c = cast()
    j = game(JU)
    n = game(NI)
    panels = [
        ("1. NIKOLA HOVERS ABOVE THE CAPS", p1(c),
         "Davor lies dead, and the MC is held flat by Julius's glitch (the cyan and magenta ring). Nikola, beaten, hovers over the big brown "
         "mushroom cap. Julius is sure of him: whatever the MC fires, Nikola will catch.",
         [(j[0], j[1] - 26, "Go on, shoot. Nikola catches arrows.")]),
        ("2. THE MC FIRES", p2(c),
         "The MC gets up on one knee inside the ring and shoots. The real arrow flies at Julius with a faint violet trail. Julius does not "
         "move; he shouts up at Nikola.",
         [(j[0] + 2, j[1] - 26, "Nikola! Catch it!")]),
        ("3. NIKOLA LETS IT PASS", p3(c),
         "Nikola is fast enough to drop down and take it out of the air; he has done harder. He watches it go under him (the dotted "
         "line) and keeps his hands where they are.",
         [(n[0] + 19, n[1] - NI_LIFT - 22, "...")]),
        ("4. IT STRIKES JULIUS", p4(c),
         "The arrow hits him in the chest. White cracks run out of the hit. He does not look at the arrow or at the MC: he looks up at "
         "Nikola (the dotted line), not believing it.",
         [(j[0], j[1] - 26, "Nikola...?")]),
        ("5. JULIUS IS ERASED", p5(c),
         "He turns to void from the chest out: near-black with a violet edge spreading through him, and the parts it has passed break off "
         "as dark squares and drift away. Nikola stays where he is, over the cap.",
         []),
    ]
    tiles = erase_strip(c["ju"], HIT, TRAVEL, seed=31)
    je.build_sheet(OUT, [
        "JULIUS'S END, VERSION C: NIKOLA LETS IT THROUGH - market of Pajser (Ambar). Davor is dead, Julius has glitched the MC down and stands over them "
        "giving a speech; beaten Nikola hovers above the mushroom caps.",
        "The MC fires and Julius calls to Nikola to catch the arrow. Nikola could, and lets it pass. All art is the game's own; the market is cut from the "
        "real town map.",
    ], panels, tiles,
        "Erasing, up close: the arrow strikes, white cracks run out of the hit, the void spreads through him and he breaks into dark drifting "
        "squares. Nothing gold: when he is gone only a dark violet mark and the spent arrow are left.")


if __name__ == "__main__":
    build()
