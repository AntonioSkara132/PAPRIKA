#!/usr/bin/python3
"""Concept sheet, ending D: the shield turns it.

The end of the Ambar chapter in the market of Pajser. Davor is dead on the street, Nikola is beaten,
Opto lies hurt on the cobbles, and Julius has glitched the MC down onto the ground. He is sure the
Banishing arrow cannot reach him: he can phase out of its way. The MC fires and he phases sideways, as
he planned. Opto, still lying down, raises a small curved yellow shield in the arrow's path; the arrow
bends round it and comes back at Julius from behind. Panels:
  1. Julius gloats over the pinned MC, Opto lies hurt,
  2. the MC fires and Julius phases sideways out of the arrow's path,
  3. Opto raises a small curved shield where the arrow is going,
  4. the arrow bends round the shield and strikes Julius from behind,
  5. Julius is erased,
and a close-up of the erasing and of the arrow.

Shared drawing (arrow, erasing, layout) is in julius_end_common.py; Opto's shield colour is Opto's own from
create_skamp_cast_concept.py. Deterministic. Run with /usr/bin/python3.
Writes art/concepts/julius_end_d_concept.png.
"""

from pathlib import Path
import math
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
import julius_end_common as je
from create_skamp_cast_concept import SHIELD_FILL
from julius_end_common import (arrow_shape, arrow_path, bow, cast, curve, dead, erase_at, erase_strip, fringe,
                               glitched_down, hurt, lay_at, lying, over, pin_ring, quiver, squash, stand,
                               CYAN, MAGENTA, WHITE)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_end_d_concept.png"

BOX = (476, 596, 636, 716)
MC = (512, 652)
JU = (550, 646)              # where Julius stands, in the arrow's path
JU2 = (534, 626)             # where he phases to, out of it (up and left, in front of the stalls)
DA = (500, 630)
QV = (514, 631)
NI = (492, 694)
OP = (584, 671)              # Opto lying on the street, head to the right
SHIELD = (581, 641)          # centre of the circle the shield is part of; the arc faces west, toward the MC
SHIELD_R = 7
BOW_AT = (MC[0] + 6, MC[1] - 11)
SHOT_FROM = (MC[0] + 8, MC[1] - 11)
STRAIGHT_TO = (SHIELD[0] - SHIELD_R - 1, SHOT_FROM[1])
HIT = (13, 11)               # his back (the image-right side; he faces the MC)
STRIKE = (JU2[0] - 8 + HIT[0], JU2[1] + 1 - 24 + HIT[1])
# round the shield's northern edge, away from Opto, and back west into Julius's back
BEND = curve(STRAIGHT_TO, (SHIELD[0] + 30, SHIELD[1] - 34), (STRIKE[0] + 3, STRIKE[1]), n=30)
TRAVEL = math.atan2(BEND[-1][1] - BEND[-3][1], BEND[-1][0] - BEND[-3][0])


def game(p):
    return (p[0] - BOX[0], p[1] - BOX[1])


def straight(t):
    return (SHOT_FROM[0] + (STRAIGHT_TO[0] - SHOT_FROM[0]) * t, SHOT_FROM[1] + (STRAIGHT_TO[1] - SHOT_FROM[1]) * t)


def kneeling(c):
    return glitched_down(squash(c["mc"], 0.8))


def opto_down(c):
    return hurt(lying(c["op"], "right"))


def ghost(spr, a=80):
    """Where Julius was a moment ago: his outline left behind in cyan and magenta, see-through."""
    g = fringe(spr)
    al = g.getchannel("A").point(lambda v: min(v, a))
    g.putalpha(al)
    return g


def phase_trail(sc):
    """Short cyan and magenta dashes from where he stood to where he is now."""
    def draw(im):
        d = ImageDraw.Draw(im)
        step = 4 if JU2[1] > JU[1] else -4
        for i, dy in enumerate(range(JU[1] - 14, JU2[1] - 14, step)):
            t = (dy - (JU[1] - 14)) / (JU2[1] - JU[1])
            x = round(JU[0] + (JU2[0] - JU[0]) * t)
            d.line((x - 6, dy, x - 3, dy), fill=CYAN if i % 2 else MAGENTA)
            d.line((x + 4, dy + 2, x + 6, dy + 2), fill=MAGENTA if i % 2 else CYAN)
    sc.add(JU2[1] - 1, draw)


def shield(sc, up=1.0):
    """Opto's small curved shield: an arc of his yellow, see-through, held up from his hand on the street."""
    sx, sy = SHIELD
    r = SHIELD_R

    def draw(im):
        hand = (OP[0] - 6, OP[1] - 8)
        top = (sx + 2, sy + round(r * 0.7))
        d = ImageDraw.Draw(im)
        d.line((hand, top), fill=SHIELD_FILL + (255,))           # the thin line of shield from his hand
        box = (sx - r, sy - r, sx + r, sy + r)
        over(im, lambda d: (d.chord(box, 120, 240, fill=SHIELD_FILL + (round(70 * up),)),
                            d.arc(box, 120, 240, fill=SHIELD_FILL + (255,), width=2)))
        d = ImageDraw.Draw(im)
        d.arc((sx - r + 1, sy - r + 1, sx + r - 1, sy + r - 1), 150, 190, fill=WHITE)   # a shine on it
    sc.add(940, draw)


def base(c, mc_pose="down"):
    sc = mk.Scene(BOX)
    lay_at(sc, dead(lying(c["dv"], "right")), DA)
    quiver(sc, QV, 0)
    stand(sc, squash(hurt(c["nk"]), 0.7), NI, rx=9)
    lay_at(sc, opto_down(c), OP)
    pin_ring(sc, MC)
    if mc_pose == "down":
        lay_at(sc, glitched_down(lying(c["mc"], "left")), MC)
    else:
        stand(sc, kneeling(c), MC)
    return sc


def fired(sc, t):
    def draw(im):
        bow(im, *BOW_AT, aim=1, nocked=False)
        arrow_path(im, [SHOT_FROM, straight(max(0.05, t - 0.3))])
        arrow_shape(im, straight(t), 0.0, trail=6)
    sc.add(900, draw)


def p1(c):
    sc = base(c)
    stand(sc, c["ju"], JU)
    return sc.render()


def p2(c):
    sc = base(c, mc_pose="up")
    sc.add(JU[1], lambda im: im.alpha_composite(ghost(c["ju"]), (JU[0] - 8, JU[1] + 1 - 24)))
    phase_trail(sc)
    stand(sc, fringe(c["ju"]), JU2)
    fired(sc, 0.62)
    return sc.render()


def p3(c):
    sc = base(c, mc_pose="up")
    stand(sc, c["ju"], JU2)
    shield(sc)
    fired(sc, 0.97)
    return sc.render()


def p4(c):
    sc = base(c, mc_pose="up")
    shield(sc, up=0.6)
    sc.add(900, lambda im: bow(im, *BOW_AT, aim=1, nocked=False))
    erase_at(sc, c["ju"], JU2, 0.12, HIT, TRAVEL, seed=41)

    def way(im):            # the way it went: straight at the shield, round it, back into his back
        arrow_path(im, [SHOT_FROM, STRAIGHT_TO] + BEND[1:-2], a=240)
    sc.add(899, way)
    return sc.render()


def p5(c):
    sc = base(c, mc_pose="up")
    sc.add(900, lambda im: bow(im, *BOW_AT, aim=1, nocked=False))
    erase_at(sc, c["ju"], JU2, 0.5, HIT, TRAVEL, seed=41)
    return sc.render()


def build():
    c = cast()
    j = game(JU)
    j2 = game(JU2)
    o = game(OP)
    panels = [
        ("1. JULIUS STANDS OVER THE MC", p1(c),
         "Davor lies dead, Nikola sits beaten, and the MC is held flat by Julius's glitch (the cyan and magenta ring). Opto lies hurt on "
         "the street to the right. Julius is sure the arrow cannot reach him: he will phase out of its way.",
         [(j[0], j[1] - 26, "Fire it. I'll just step aside.")]),
        ("2. THE MC FIRES, JULIUS PHASES ASIDE", p2(c),
         "From their knees the MC shoots. As he expected, Julius phases sideways out of the arrow's path: a cyan and magenta outline is "
         "left where he stood, and the arrow flies on through it.",
         [(j2[0] - 22, j2[1] - 14, "Predictable.")]),
        ("3. OPTO RAISES A SHIELD", p3(c),
         "Still lying on the cobbles, Opto lifts a hand and a small curved shield of his yellow comes up from it, right where the arrow "
         "is going. It is no bigger than a plate.",
         [(o[0] + 6, o[1] - 18, "Not this time.")]),
        ("4. IT BENDS ROUND AND HITS HIM FROM BEHIND", p4(c),
         "The arrow does not break on the shield: it slides round the curve, turns back (the violet line) and strikes Julius in the back, "
         "the one side he is not watching.",
         [(j2[0] - 22, j2[1] - 14, "From behind-?")]),
        ("5. JULIUS IS ERASED", p5(c),
         "He turns to void from the back through: near-black with a violet edge spreading through him, and the parts it has passed break "
         "off as dark squares and drift away. Opto's shield is gone.",
         []),
    ]
    tiles = erase_strip(c["ju"], HIT, TRAVEL, seed=41)
    je.build_sheet(OUT, [
        "JULIUS'S END, VERSION D: THE SHIELD TURNS IT - market of Pajser (Ambar). Davor is dead, Nikola is beaten, Opto lies hurt, and Julius has glitched "
        "the MC down and stands over them giving a speech.",
        "The MC fires and Julius phases out of the way; Opto raises a small curved shield in the arrow's path and it bends round and hits Julius from "
        "behind. All art is the game's own; the market is cut from the real town map.",
    ], panels, tiles,
        "Erasing, up close: struck in the back, white cracks run out of the hit, the void spreads through him and he breaks into dark "
        "drifting squares. Nothing gold: when he is gone only a dark violet mark and the spent arrow are left.")


if __name__ == "__main__":
    build()
