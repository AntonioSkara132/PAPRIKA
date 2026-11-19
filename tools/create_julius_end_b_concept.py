#!/usr/bin/python3
"""Concept sheet, ending B: through the ground.

The end of the Ambar chapter in the market of Pajser. Davor is dead on the street, Nikola is beaten.
Julius pins the MC to the ground with ground glitching (the cyan and magenta streak through the cobbles
from create_julius_gold_concept.py) and gives his speech, watching the MC's hands. The MC does not fire:
they push the Banishing arrow into the stone. It runs under the street as a glitch streak in the MC's
colours (blue and yellow, not Julius's cyan and magenta) and comes up under Julius's feet. Panels:
  1. pinned by Julius's ground glitch,
  2. the MC pushes the arrow into the stone,
  3. the arrow runs under the street while Julius watches the MC's empty hands,
  4. it comes up under his feet,
  5. Julius is erased, from the feet up,
and a close-up of the erasing and of the arrow.

Shared drawing (arrow, erasing, layout) is in julius_end_common.py. Deterministic. Run with /usr/bin/python3.
Writes art/concepts/julius_end_b_concept.png.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_nikola_market_smash_concept as mk
import julius_end_common as je
from create_julius_gold_concept import ground_glitch
from julius_end_common import (arrow_shape, cast, curve, dead, erase_at, erase_strip, flash, glitched_down, hurt,
                               lay_at, lying, over, quiver, squash, stand, MC_BLUE, MC_YELLOW, HEAD_RIM, VOID,
                               WHITE, GLOW, SHAFT)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/julius_end_b_concept.png"

BOX = (476, 596, 636, 716)
MC = (512, 652)
JU = (556, 646)
DA = (572, 676)
QV = (588, 680)
NI = (492, 692)
HANDS = (516, 656)          # where the MC's hands touch the street
SAND = [(226, 204, 152, 255), (216, 192, 140, 255), (236, 216, 168, 255)]

# the arrow's way under the street: down and round, away from Julius's own glitch line, then up at his feet
PATH = curve(HANDS, (528, 694), (JU[0], JU[1] + 1), n=40)


def game(p):
    return (p[0] - BOX[0], p[1] - BOX[1])


def mc_streak(reach, seed=5, keep=1.0):
    """The arrow moving under the street, drawn like Julius's ground glitch but in the MC's colours: a band of
    real ground pixels slid sideways along PATH up to `reach`, with blue and yellow at the ends of the slid
    rows, dark holes, and at the front a pale glow with the arrow's violet head showing through the stones."""
    rng = random.Random(seed)
    seq = [(rng.random() < keep, rng.randint(-3, 3), rng.random()) for _ in range(len(PATH) * 8)]
    n = len(PATH) - 1

    def draw(im):
        src = im.copy()
        d = ImageDraw.Draw(im)
        k = 0
        for i, (x, y) in enumerate(PATH):
            if i / n > reach:
                break
            for r in range(-3, 4):
                on, sh, rr = seq[k % len(seq)]
                k += 1
                if not on:
                    continue
                yy = round(y) + r
                x0, x1 = round(x) - 3, round(x) + 3
                im.paste(src.crop((x0, yy, x1, yy + 1)), (x0 + sh, yy))
                if rr < 0.15:
                    d.line((x0 + sh + 1, yy, x0 + sh + 3, yy), fill=VOID)
                elif rr < 0.75:
                    col = MC_BLUE if rr < 0.48 else MC_YELLOW
                    a = x0 + sh + int(rr * 40) % 3
                    d.line((a, yy, a + 2 + int(rr * 100) % 3, yy), fill=col)
        if reach < 1:
            i = min(n, int(reach * n))
            hx, hy = PATH[i]
            px, py = PATH[max(0, i - 1)]
            ang = math.atan2(hy - py, hx - px)
            d.rectangle((round(hx) - 4, round(hy) - 4, round(hx) + 4, round(hy) + 4), outline=WHITE)
            d.rectangle((round(hx) - 2, round(hy) - 2, round(hx) + 2, round(hy) + 2), fill=je.HEAD, outline=HEAD_RIM)
            d.point((round(hx + 6), round(hy - 2)), fill=MC_YELLOW)
            d.point((round(hx - 6), round(hy + 2)), fill=MC_BLUE)
    return draw


def pin(sc):
    """Julius's ground glitch, from his feet to the MC, holding them down."""
    sc.add(-2, ground_glitch((JU[0] - 4, JU[1] + 1), (MC[0] + 10, MC[1]), 1.0, random.Random(3), keep=0.8))


def base(c, pinned=True):
    sc = mk.Scene(BOX)
    if pinned:
        pin(sc)
    lay_at(sc, dead(lying(c["dv"], "right")), DA)
    quiver(sc, QV, 0)
    stand(sc, squash(hurt(c["nk"]), 0.7), NI, rx=9)
    mc = lying(c["mc"], "left")
    lay_at(sc, glitched_down(mc) if pinned else mc, MC)
    return sc


def eyes_on_hands(sc, a=255):
    """A dotted white line from Julius's eyes to the MC's hands: what he is watching."""
    ex, ey = JU[0] - 2, JU[1] - 19

    def draw(im):
        def dots(d):
            n = 14
            for i in range(1, n):
                if i % 2:
                    continue
                t = i / n
                d.point((round(ex + (HANDS[0] - ex) * t), round(ey + (HANDS[1] - 3 - ey) * t)), fill=(255, 255, 255, a))
        over(im, dots)
    sc.add(950, draw)


def p1(c):
    sc = base(c)
    stand(sc, c["ju"], JU)

    def stamp(im):
        d = ImageDraw.Draw(im)
        x, y = JU
        d.ellipse((x - 10, y - 2, x + 10, y + 3), outline=je.CYAN)
        d.ellipse((x - 7, y - 1, x + 7, y + 2), outline=je.MAGENTA)
    sc.add(JU[1] - 3, stamp)
    return sc.render()


def p2(c):
    sc = base(c)
    stand(sc, c["ju"], JU)
    eyes_on_hands(sc)

    def push(im):
        x, y = HANDS
        # ring in the MC's colours where the arrow goes into the stone
        d = ImageDraw.Draw(im)
        d.ellipse((x - 5, y - 1, x + 5, y + 3), outline=MC_BLUE)
        d.ellipse((x - 3, y, x + 3, y + 2), fill=VOID)
        # the arrow going in head first: only the back half and the feathers stick out
        arrow_shape(im, (x, y + 1), math.radians(80), length=10, glow=True)
        d = ImageDraw.Draw(im)
        d.ellipse((x - 3, y, x + 3, y + 2), outline=MC_YELLOW)
    sc.add(MC[1] + 2, push)
    return sc.render()


def p3(c):
    sc = base(c)
    sc.add(-1, mc_streak(0.6))
    stand(sc, c["ju"], JU)
    eyes_on_hands(sc)

    def empty(im):          # the hole where it went in, closing
        x, y = HANDS
        d = ImageDraw.Draw(im)
        d.ellipse((x - 3, y, x + 3, y + 2), outline=MC_BLUE, fill=VOID)
    sc.add(MC[1] + 2, empty)
    return sc.render()


def p4(c):
    sc = base(c)
    sc.add(-1, mc_streak(1.0, keep=0.6))

    def burst(im):
        x, y = JU
        d = ImageDraw.Draw(im)
        d.ellipse((x - 9, y - 2, x + 9, y + 3), outline=MC_BLUE)
        d.ellipse((x - 6, y - 1, x + 6, y + 2), outline=MC_YELLOW, fill=VOID)
        for dx, dy in ((-11, -3), (11, -3), (-8, 2), (8, 2)):           # stones thrown up
            d.rectangle((x + dx, y + dy - 4, x + dx + 1, y + dy - 3), fill=SAND[0], outline=je.INKA)
    sc.add(JU[1] - 2, burst)
    stand(sc, flash(c["ju"], 0.3), JU, rx=0, a=0)

    def up(im):
        arrow_shape(im, (JU[0] - 1, JU[1] - 15), -math.pi / 2 + 0.06, length=15, trail=0)
    sc.add(JU[1] + 2, up)
    return sc.render()


HIT = (8, 23)
TRAVEL = -math.pi / 2


def p5(c):
    sc = base(c, pinned=False)
    erase_at(sc, c["ju"], JU, 0.5, HIT, TRAVEL, seed=21)
    return sc.render()


def build():
    c = cast()
    j = game(JU)
    panels = [
        ("1. PINNED BY THE GROUND", p1(c),
         "Davor lies dead, Nikola sits beaten. Julius has stamped, and his glitch runs through the cobbles to the MC (cyan and magenta) "
         "and holds them flat. He is sure the Banishing arrow cannot touch him.",
         [(j[0], j[1] - 26, "Shoot me. Go on. It can't touch me.")]),
        ("2. THE MC PUSHES THE ARROW INTO THE STONE", p2(c),
         "The MC does not raise the bow. Lying flat, they push the arrow head first into the street; a blue and yellow ring opens round it. "
         "Julius keeps his eyes on the MC's hands (the dotted line), waiting for a shot.",
         [(j[0], j[1] - 26, "Your hands are shaking.")]),
        ("3. IT RUNS UNDER THE STREET", p3(c),
         "The arrow goes along under the cobbles as a glitch streak in the MC's colours, blue and yellow, not Julius's cyan and magenta. "
         "It takes a curve away from his own line. He is still watching the MC's empty hands.",
         []),
        ("4. IT COMES UP UNDER HIS FEET", p4(c),
         "The streak reaches him. The ground under his shoes opens in a blue and yellow ring, stones jump, and the arrow comes straight up "
         "into him from below.",
         [(j[0] + 2, j[1] - 26, "What-")]),
        ("5. JULIUS IS ERASED", p5(c),
         "He turns to void from the feet up: near-black with a violet edge climbing through him, and what it has passed breaks into dark "
         "squares that rise and drift away. His glitch on the MC lets go.",
         []),
    ]
    tiles = erase_strip(c["ju"], HIT, TRAVEL, seed=21)
    je.build_sheet(OUT, [
        "JULIUS'S END, VERSION B: THROUGH THE GROUND - market of Pajser (Ambar). Davor is dead, Nikola is beaten, Julius pins the MC down with ground "
        "glitching and stands over them giving a speech.",
        "The MC pushes the arrow into the stone instead of firing; it runs under the street in the MC's colours and comes up under his feet. All art is the "
        "game's own; the market is cut from the real town map.",
    ], panels, tiles,
        "Erasing, up close: hit from below, the void climbs from his shoes to his hat, and he breaks into dark drifting squares. Nothing "
        "gold: when he is gone only a dark violet mark and the spent arrow are left.")


if __name__ == "__main__":
    build()
