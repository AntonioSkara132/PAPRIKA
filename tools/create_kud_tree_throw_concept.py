#!/usr/bin/python3
"""Concept sheet for Malko's Tree Throw and the KUD's Fake Jump. Nothing here is built
into the game; it only writes

    art/concepts/kud_tree_throw_concept.png

The user proposed (2026-11-29):
- Tree Throw, replacing Malko's rolling Caber: he grows trees out of the ground with his
  glitching, then throws two of them; they fly like Dvornik's barrels.
- Fake Jump, a defensive glitch for Bojko and Malko: the Admin's hitbox jumps into the air,
  so melee blows cannot hit him, but he can still attack.
"""

import math

from PIL import Image, ImageDraw

from create_gregorio_summit_kit_concept import (
    BG, INK, MUTED, TITLE, RED, WHITE, GOLD, F_TITLE, F_HEAD, F_TEXT, sprite, paste, sparks,
)
from create_kud_glitch_moves_concept import (
    PW, panel, glitched, paste_glitched, arrow,
)

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kud_tree_throw_concept.png"
W, H = 1280, 780
RING = (150, 40, 36)


def ring(draw, cx, cy, r, fill=RING, outline=RED):
    draw.ellipse([cx - r, cy - r * 0.6, cx + r, cy + r * 0.6], fill=fill, outline=outline, width=2)


def tree(sheet, x, y, scale=2, angle=0, glitch=False, alpha=None):
    # The Caber's trunk, standing upright (angle 90 lays it flat again).
    im = sprite("phoenix/caber", scale).rotate(90, expand=True)
    if glitch:
        r = Image.new("RGBA", im.size, RED + (255,))
        a = im.getchannel("A")
        im = Image.blend(im, r, 0.45)
        im.putalpha(a)
    if angle:
        im = im.rotate(angle, expand=True)
    if alpha is not None:
        im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    sheet.alpha_composite(im, (int(x - im.width / 2), int(y - im.height)))


def dotted_arc(draw, a, b, height, color):
    for i in range(0, 21):
        t = i / 20
        x = a[0] + (b[0] - a[0]) * t
        y = a[1] + (b[1] - a[1]) * t - math.sin(math.pi * t) * height
        if i % 2 == 0:
            draw.ellipse([x - 2, y - 2, x + 2, y + 2], fill=color)


# ---- Malko: Tree Throw ----

def grow(sheet, draw, x, y, w, h):
    mx, my = x + 90, y + 130
    gx, gy = mx + 60, my - 2
    draw.ellipse([gx - 40, gy - 14, gx + 40, gy + 14], fill=(110, 40, 40))
    sparks(draw, gx, gy, 40, 14, 40, [RED, RED, WHITE])
    tree(sheet, gx - 18, gy + 4, 2, glitch=True)
    tree(sheet, gx + 20, gy + 4, 2, glitch=True, alpha=0.6)
    paste(sheet, "phoenix/malko", mx, my + 6, 3)
    paste(sheet, "player_armor", x + w - 60, my + 6, 3, flip=True)
    draw.text((x + 14, y + 8), "1. The floor glitches beside him; two trees grow (0.5 s)", font=F_TEXT, fill=INK)


def throw_one(sheet, draw, x, y, w, h):
    mx, my = x + 80, y + 140
    tx, ty = x + w - 70, y + 140
    ring(draw, tx, ty - 4, 26)
    dotted_arc(draw, (mx + 10, my - 70), (tx, ty - 10), 50, WHITE)
    tree(sheet, mx + 45, my + 2, 2, glitch=True)
    paste(sheet, "phoenix/malko", mx, my + 6, 3)
    tree(sheet, mx + 4, my - 52, 2, angle=90)
    paste(sheet, "player_armor", tx, ty + 6, 3, flip=True)
    draw.text((x + 14, y + 8), "2. Like Dvornik's barrel: red ring on the target, then the throw", font=F_TEXT, fill=INK)


def throw_two(sheet, draw, x, y, w, h):
    mx, my = x + 80, y + 140
    t1x, t1y = x + w - 150, y + 140
    t2x, t2y = x + w - 60, y + 110
    for i in range(6):
        a = i * math.tau / 6
        draw.rectangle([t1x + math.cos(a) * 18, t1y + math.sin(a) * 8, t1x + math.cos(a) * 18 + 5, t1y + math.sin(a) * 8 + 2], fill=(110, 80, 50))
    ring(draw, t2x, t2y - 4, 26)
    dotted_arc(draw, (mx + 10, my - 70), (t2x, t2y - 10), 60, WHITE)
    paste(sheet, "phoenix/malko", mx, my + 6, 3)
    tree(sheet, mx + 4, my - 52, 2, angle=90)
    paste(sheet, "player_armor", t2x, t2y + 6, 3, flip=True)
    arrow(draw, (t1x + 10, t1y - 30), (t2x - 20, t2y - 40), MUTED)
    draw.text((x + 14, y + 8), "3. The second tree: a new ring where the target is now", font=F_TEXT, fill=INK)


# ---- Fake Jump ----

def fake_up(sheet, draw, x, y, w, h):
    bx, by = x + 150, y + 160
    paste(sheet, "phoenix/bojko", bx, by, 2)
    paste_glitched(sheet, draw, "phoenix/bojko", bx, by - 50, 2)
    draw.rectangle([bx - 14, by - 124, bx + 14, by - 50], outline=WHITE)
    draw.text((bx + 18, by - 120), "hitbox", font=F_TEXT, fill=WHITE)
    paste(sheet, "player_armor", bx + 70, by, 2, flip=True)
    cx, cy = bx + 50, by - 24
    draw.arc([cx - 30, cy - 20, cx + 30, cy + 20], 120, 240, fill=(120, 200, 255), width=3)
    draw.text((x + 14, y + 140), "sword: no hit", font=F_HEAD, fill=GOLD)
    draw.text((x + 14, y + 8), "1. His hitbox glitches up into the air", font=F_TEXT, fill=INK)


def fake_attack(sheet, draw, x, y, w, h):
    bx, by = x + 140, y + 160
    draw.pieslice([bx - 70, by - 52, bx + 70, by + 30], -40, 40, fill=RING, outline=RED)
    paste(sheet, "phoenix/bojko", bx, by, 2)
    paste_glitched(sheet, draw, "phoenix/bojko", bx, by - 50, 2)
    paste(sheet, "player_armor", bx + 60, by, 2, flip=True)
    draw.text((x + 14, y + 8), "2. His body stays down and still attacks", font=F_TEXT, fill=INK)


def fake_reach(sheet, draw, x, y, w, h):
    bx, by = x + 120, y + 160
    paste(sheet, "phoenix/malko", bx, by, 2)
    paste_glitched(sheet, draw, "phoenix/malko", bx, by - 50, 2)
    arrow(draw, (x + w - 30, by - 100), (bx + 16, by - 85), WHITE)
    draw.text((x + w - 130, by - 120), "arrow, ring, thrown", font=F_TEXT, fill=WHITE)
    ring(draw, bx, by - 2, 30, fill=(110, 40, 40), outline=WHITE)
    draw.text((bx + 40, by - 10), "Ground Wave / Wall", font=F_TEXT, fill=WHITE)
    draw.text((x + 14, y + 8), "3. What still reaches him", font=F_TEXT, fill=INK)


def main():
    sheet = Image.new("RGBA", (W, H), BG + (255,))
    draw = ImageDraw.Draw(sheet)
    draw.text((24, 14), "Malko's Tree Throw and the KUD's Fake Jump  -  proposal, not built", font=F_TITLE, fill=TITLE)
    draw.text((24, 40), "Breecian glitching in red and white. The Tree Throw replaces the rolling Caber (and the Split Caber).", font=F_TEXT, fill=MUTED)
    rows = [
        ("MALKO  -  Tree Throw (replaces the Caber)", [
            ("Trees grow", "Every 8 s, at any range up to 220 px: the floor beside him glitches red and white for 0.5 s and two trees grow out of it. They stay until he throws them.", grow),
            ("First tree", "He pulls one up and lifts it over his head while a red ring shows on the target for 0.9 s; it flies in an arc (0.45 s) and hits everyone in the ring for 40, then splinters.", throw_one),
            ("Second tree", "As soon as the first lands he throws the second at a new ring where the target is then (0.7 s). Stepping out of each ring in time avoids it; both hits make 80.", throw_two),
        ]),
        ("BOJKO AND MALKO  -  Fake Jump (defensive glitch)", [
            ("Fake Jump", "Every 10 s, when a fighter is next to him: his hitbox jumps up as a red and white copy and stays in the air for 2 s. Swords, fists and other blows struck from beside him pass through.", fake_up),
            ("He still attacks", "His body stays where it is and goes on fighting: the lance, the broadsword, the Wings and the trees all work while the hitbox is up.", fake_attack),
            ("What still reaches him", "As with Štipki on the table: arrows, rings, fireballs and anything thrown hit him, and a Ground Wave or Ground Wall brings the hitbox down early.", fake_reach),
        ]),
    ]
    for r, (heading, panels) in enumerate(rows):
        y = 70 + r * (300 + 28)
        draw.text((24, y), heading, font=F_HEAD, fill=WHITE)
        for c, (title, text, scene) in enumerate(panels):
            panel(sheet, draw, 24 + c * (PW + 12), y + 20, title, text, scene)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
