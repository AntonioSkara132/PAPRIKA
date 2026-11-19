#!/usr/bin/python3
"""Concept sheet, ending A: the fake arrow.

The end of the Ambar chapter in the market of Pajser. Davor is dead on the street, Nikola is beaten, and
Julius has glitched the MC down onto the ground. Julius pulls the Banishing arrow out of dead Davor's
quiver, snaps it in two and laughs. That one was a fake: in his last stand Davor pushed the real arrow
into the MC's armour. The MC draws it and fires while Julius still holds the broken pieces. Panels:
  1. Julius takes the arrow from Davor's quiver,
  2. he snaps it and laughs,
  3. the MC pulls the real arrow out of their armour,
  4. the MC fires, Julius still holding the pieces,
  5. Julius is erased,
and a close-up of the erasing and of the arrow.

Shared drawing (arrow, erasing, layout) is in julius_end_common.py. Deterministic. Run with /usr/bin/python3.
Writes art/concepts/julius_end_a_concept.png.
"""

from pathlib import Path
import math
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
import julius_end_common as je
from julius_end_common import (arrow_shape, arrow_path, bow, cast, dead, erase_at, erase_strip, flash, fringe,
                               glitched_down, hurt, lay_at, lying, over, pin_ring, quiver, squash, stand,
                               SHAFT, FLETCH, HEAD, HEAD_RIM, INKA, WHITE, GLOW)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_end_a_concept.png"

BOX = (476, 596, 636, 716)
MC = (512, 652)
JU = (550, 646)
JU_AT_DAVOR = (568, 656)
DA = (568, 674)
QV = (582, 678)
NI = (492, 692)


def game(p):
    return (p[0] - BOX[0], p[1] - BOX[1])


def pieces(im, jx, jy, fall=0):
    """The snapped fake arrow: the head half in his right hand (image left), the feather half in the other."""
    lx, ly = jx - 9, jy - 10 + fall
    rx, ry = jx + 8, jy - 10 + fall * 2
    arrow_shape(im, (lx - 2, ly - 5), math.radians(-110), length=6, glow=False)
    d = ImageDraw.Draw(im)
    d.point((lx, ly + 1), fill=SHAFT)
    d.line((rx, ry, rx + 3, ry - 5), fill=SHAFT)
    d.point((rx, ry + 1), fill=WHITE)
    d.line((rx + 3, ry - 5, rx + 5, ry - 6), fill=FLETCH)
    d.line((rx + 3, ry - 5, rx + 2, ry - 7), fill=FLETCH)


def base(c, mc_pose="down", davor_quiver=2):
    sc = mk.Scene(BOX)
    lay_at(sc, dead(lying(c["dv"], "right")), DA)
    quiver(sc, QV, davor_quiver)
    stand(sc, squash(hurt(c["nk"]), 0.7), NI, rx=9)
    if mc_pose == "down":
        pin_ring(sc, MC)
        lay_at(sc, glitched_down(lying(c["mc"], "left")), MC)
    return sc


def p1(c):
    sc = base(c, davor_quiver=1)
    stand(sc, c["ju"], JU_AT_DAVOR)

    def held(im):
        x, y = JU_AT_DAVOR
        arrow_shape(im, (x + 9, y - 27), -math.pi / 2, length=11)
    sc.add(JU_AT_DAVOR[1] + 1, held)
    return sc.render()


def p2(c):
    sc = base(c, davor_quiver=0)
    stand(sc, c["ju"], JU)

    def snap(im):
        x, y = JU
        pieces(im, x, y)
        d = ImageDraw.Draw(im)
        for dx, dy in ((-1, -14), (1, -16), (0, -18)):      # splinters between his hands
            d.point((x + dx * 3, y + dy - 6), fill=WHITE)
    sc.add(JU[1] + 1, snap)
    return sc.render()


def kneeling(c):
    return glitched_down(squash(c["mc"], 0.8))


def p3(c):
    sc = base(c, mc_pose="up", davor_quiver=0)
    pin_ring(sc, MC)
    stand(sc, kneeling(c), MC)

    def draw(im):
        x, y = MC
        # the real arrow, coming out of the armour at the MC's chest, glowing
        over(im, lambda d: d.ellipse((x - 6, y - 18, x + 6, y - 8), fill=GLOW + (70,)))
        arrow_shape(im, (x + 4, y - 27), math.radians(-80), length=13)
        d = ImageDraw.Draw(im)
        d.point((x + 2, y - 13), fill=WHITE)
        d.point((x + 6, y - 15), fill=WHITE)
    sc.add(MC[1] + 1, draw)
    stand(sc, c["ju"], JU)
    sc.add(JU[1] + 1, lambda im: pieces(im, *JU))
    return sc.render()


def p4(c):
    sc = base(c, mc_pose="up", davor_quiver=0)
    pin_ring(sc, MC)
    stand(sc, kneeling(c), MC)
    stand(sc, c["ju"], JU)
    sc.add(JU[1] + 1, lambda im: pieces(im, *JU))

    def shot(im):
        x, y = MC
        bow(im, x + 6, y - 11, aim=1, nocked=False)
        p0 = (x + 8, y - 11)
        p1 = (JU[0] - 4, JU[1] - 8)
        arrow_path(im, [p0, (p0[0] + (p1[0] - p0[0]) * 0.3, p0[1] + (p1[1] - p0[1]) * 0.3)])
        tip = (p0[0] + (p1[0] - p0[0]) * 0.55, p0[1] + (p1[1] - p0[1]) * 0.55)
        arrow_shape(im, tip, math.atan2(p1[1] - p0[1], p1[0] - p0[0]), trail=6)
    sc.add(900, shot)
    return sc.render()


TRAVEL = math.atan2(-2, 30)
HIT = (6, 11)


def p5(c):
    sc = base(c, mc_pose="up", davor_quiver=0)
    pin_ring(sc, MC)
    stand(sc, squash(c["mc"], 0.8), MC)
    sc.add(MC[1] + 1, lambda im: bow(im, MC[0] + 6, MC[1] - 11, aim=1, nocked=False))
    erase_at(sc, c["ju"], JU, 0.5, HIT, TRAVEL, seed=11)

    def fallen(im):            # the fake's pieces dropped on the street
        x, y = JU
        arrow_shape(im, (x - 10, y + 2), math.radians(200), length=5, glow=False)
        d = ImageDraw.Draw(im)
        d.line((x + 9, y + 1, x + 13, y), fill=SHAFT)
        d.point((x + 14, y - 1), fill=FLETCH)
    sc.add(JU[1] + 2, fallen)
    return sc.render()


def build():
    c = cast()
    j = game(JU)
    panels = [
        ("1. JULIUS TAKES THE ARROW FROM DAVOR", p1(c),
         "Davor lies dead on the street, Nikola sits beaten, and the MC is held flat on the ground by Julius's glitch (the cyan and magenta "
         "ring). Julius walks over to Davor and pulls the Banishing arrow out of his quiver.",
         [(game(JU_AT_DAVOR)[0], game(JU_AT_DAVOR)[1] - 30, "Is this what you were counting on?")]),
        ("2. HE SNAPS IT IN TWO AND LAUGHS", p2(c),
         "He stands over the MC and snaps the arrow, the head in one hand, the feathers in the other. He is sure nothing can touch him now. "
         "This arrow was a fake.",
         [(j[0], j[1] - 26, "HA HA HA! That was your last hope?")]),
        ("3. THE REAL ONE IS IN THE MC'S ARMOUR", p3(c),
         "In his last stand Davor pushed the real arrow into the MC's armour. While Julius is still laughing, the MC pulls it out; it glows "
         "violet against the chest. Julius still holds the two broken pieces.",
         []),
        ("4. THE MC FIRES", p4(c),
         "From their knees the MC shoots. The real arrow flies at Julius with a faint violet trail. His hands are full of the fake.",
         [(j[0] + 4, j[1] - 26, "...wait")]),
        ("5. JULIUS IS ERASED", p5(c),
         "The arrow hits him in the chest. From there he turns to void: near-black with a violet edge that spreads through him, and the "
         "parts it has passed break off as dark squares and drift away. The pieces of the fake fall on the street.",
         []),
    ]
    tiles = erase_strip(c["ju"], HIT, TRAVEL, seed=11)
    je.build_sheet(OUT, [
        "JULIUS'S END, VERSION A: THE FAKE ARROW - market of Pajser (Ambar). Davor is dead, Nikola is beaten, Julius has glitched the MC down and stands over "
        "them giving a speech.",
        "Julius snaps the arrow from Davor's quiver and laughs, but it was a fake. Davor had pushed the real one into the MC's armour. All art is the game's own; "
        "the market is cut from the real town map.",
    ], panels, tiles,
        "Erasing, up close: the arrow strikes, white cracks run out of the hit, the void spreads through him and he breaks into dark drifting "
        "squares. Nothing gold: when he is gone only a dark violet mark and the spent arrow are left.")


if __name__ == "__main__":
    build()
