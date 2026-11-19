#!/usr/bin/python3
"""Concept sheet: Nikola in the air, phase 1 of the fight on the cap walk (the MC alone cannot win).

A) Nikola's flight poses at 4x with the game-size sprite beside each.
B) Telegraphs and effects: the growing shadow, the red swoop line, wind streaks, the landing dust.
C) Four small top-down scenes on the cap walk: hover, swoop over a rope bridge, landing, grab and throw.

Nikola is drawn by nikola() in create_sokoli_concept.py; the poses are that sprite turned, lifted or
squashed, with a few pixels added for the stretched arm. The MC is art/concepts/source/player.png.
The cap walk is cut from cap_level() in create_ambar_concept.py.

Deterministic: only seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/nikola_air_concept.png.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

import create_ambar_concept as amb
from create_skamp_cast_concept import over, flash, squash, label, wrap, OUTLINE, WARN
from create_sokoli_concept import nikola, fade
from create_otpornik_ship_art import INK, CREAM, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/nikola_air_concept.png"

BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
DUST = (236, 220, 190)
DUST_DARK = (190, 168, 134)
WIND = (250, 250, 255)
SKIN = (222, 168, 128)
SKIN_DARK = (190, 134, 100)
SILVER = (206, 212, 220)
SILVER_DARK = (132, 140, 152)
COAT = (30, 28, 36)
CHERRY = (190, 36, 62)
YELLOW = (255, 220, 90)

S4 = 4  # enlargement of the pose and effect frames
PW, PH = 56, 64  # pose frame, game pixels


def mc_sprite():
    return Image.open(ROOT / "art/concepts/source/player.png").convert("RGBA")


# ---------- drawing helpers ----------

def cap_floor(w, h, seed):
    """The top of a red cap, seen from above, with pale spots like the cap walk's mushrooms."""
    rng = random.Random(seed)
    base = amb.RED
    img = Image.new("RGBA", (w, h), base + (255,))
    d = ImageDraw.Draw(img)
    for _ in range(w * h // 30):
        d.point((rng.randrange(w), rng.randrange(h)), fill=amb.shade(base, rng.choice((-18, 14))) + (255,))
    for _ in range(max(3, w * h // 400)):
        x, y = rng.randrange(3, w - 3), rng.randrange(3, h - 3)
        d.ellipse((x - 2, y - 1, x + 2, y + 1), fill=amb.shade(base, 80) + (255,))
    return img


def shadow(frame, x, y, rx=7, ry=2, a=95):
    over(frame, lambda d: d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=(20, 8, 16, a)))


def put(frame, spr, x, feet, lift=0, sh=True, rx=7, a=95):
    """Sprite centred on x with its bottom row `lift` pixels above ground row `feet`."""
    if sh:
        shadow(frame, x, feet, rx, 2, a)
    frame.alpha_composite(spr, (x - spr.width // 2, feet - lift - spr.height))


def clear_right_arm(spr):
    """Remove the arm that hangs on the image-right side so a raised arm can be drawn instead."""
    out = spr.copy()
    px = out.load()
    for y in range(15, 29):
        for x in range(18, 21):
            px[x, y] = (0, 0, 0, 0)
    return out


def arm_out(frame, x0, y, length, glove=True):
    """A straight arm from Nikola's right shoulder (frame x0, y) reaching right."""
    d = ImageDraw.Draw(frame)
    d.rectangle((x0, y - 1, x0 + length, y + 2), fill=OUTLINE)
    d.rectangle((x0, y, x0 + length - 1, y + 1), fill=SKIN)
    d.line((x0, y + 1, x0 + length - 1, y + 1), fill=SKIN_DARK)
    if glove:
        d.rectangle((x0 + length - 4, y - 2, x0 + length + 1, y + 3), fill=OUTLINE)
        d.rectangle((x0 + length - 3, y - 1, x0 + length, y + 2), fill=SILVER)
        d.line((x0 + length - 3, y + 2, x0 + length, y + 2), fill=SILVER_DARK)


def streaks(frame, rows, x0, x1, a=200):
    def draw(d):
        for y, a0, b0 in rows:
            d.line((x0 + a0, y, x0 + b0, y), fill=WIND + (a,))
    over(frame, draw)


def dust_ring(frame, cx, cy, rx, ry, a=190):
    """A ring of dust puffs round a landing point; the far half is drawn first by the caller's order."""
    def draw(d):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=DUST + (a // 2,))
        for k in range(14):
            t = k / 14 * 2 * math.pi
            x, y = cx + math.cos(t) * rx, cy + math.sin(t) * ry
            r = 2 if k % 2 else 1
            d.ellipse((x - r, y - r, x + r, y + r), fill=DUST + (a,), outline=DUST_DARK + (a // 2,))
    over(frame, draw)


def warn_line(frame, p0, p1, width=3, dash=4):
    """The red warning band, with a dashed bright core and an arrowhead at p1."""
    x0, y0 = p0
    x1, y1 = p1
    n = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / n, (y1 - y0) / n
    nx, ny = -uy, ux

    def draw(d):
        d.line((x0, y0, x1, y1), fill=WARN + (80,), width=width)
        t = 0
        while t < n - 5:
            e = min(n - 5, t + dash)
            d.line((x0 + ux * t, y0 + uy * t, x0 + ux * e, y0 + uy * e), fill=WARN + (255,), width=1)
            t += dash * 2
        d.polygon([(x1, y1), (x1 - ux * 5 + nx * 3, y1 - uy * 5 + ny * 3),
                   (x1 - ux * 5 - nx * 3, y1 - uy * 5 - ny * 3)], fill=WARN + (255,))
    over(frame, draw)


# ---------- poses (A) ----------

def pose_hover(nk):
    f = cap_floor(PW, PH, 1)
    gy = 54
    put(f, nk, 24, gy, lift=14, rx=9, a=120)
    over(f, lambda d: (d.line((46, gy - 14, 46, gy), fill=CREAM + (230,)),
                       d.line((44, gy - 14, 48, gy - 14), fill=CREAM + (230,)),
                       d.line((44, gy, 48, gy), fill=CREAM + (230,))))
    return f


def pose_fast(nk):
    f = cap_floor(PW, PH, 2)
    gy = 54
    shadow(f, 32, gy, 12, 2, 80)
    body = nk.rotate(-90, expand=True)  # head to the right, 36 wide, 24 tall
    bx, by = 17, 20
    over(f, lambda d: (d.polygon([(bx + 4, by + 8), (bx - 14, by + 3), (bx - 17, by + 8), (bx - 12, by + 12), (bx + 4, by + 15)],
                                 fill=COAT + (255,), outline=OUTLINE + (255,)),
                       d.line((bx - 15, by + 8, bx + 3, by + 14), fill=CHERRY + (255,))))
    f.alpha_composite(body, (bx, by))
    streaks(f, [(14, 2, 18), (18, 6, 26), (40, 4, 22), (44, 8, 20), (36, 14, 24)], 0, 0, 170)
    return f


def pose_dive(nk, mc):
    f = cap_floor(PW, PH, 3)
    gy = 58
    over(f, lambda d: (d.ellipse((13, gy - 5, 43, gy + 3), outline=WARN + (255,)),
                       d.ellipse((19, gy - 3, 37, gy + 1), outline=WARN + (160,))))
    put(f, mc, 28, gy)
    f.alpha_composite(nk.rotate(180), (16, 4))
    streaks(f, [], 0, 0)
    over(f, lambda d: [d.line((x, 0, x, y), fill=WIND + (190,)) for x, y in ((18, 8), (22, 4), (34, 6), (38, 9))])
    return f


def pose_land(nk):
    f = cap_floor(PW, PH, 4)
    gy = 52
    dust_ring(f, 28, gy - 1, 22, 7)
    put(f, squash(nk, 0.9), 28, gy, rx=8)
    over(f, lambda d: [d.point(p, fill=DUST + (230,)) for p in ((10, 40), (46, 38), (7, 33), (49, 44), (14, 34))])
    return f


def pose_carry(nk, mc):
    f = cap_floor(PW, PH, 5)
    gy = 56
    put(f, clear_right_arm(nk), 15, gy, lift=12, rx=8, a=120)
    top = gy - 12 - 36
    arm_out(f, 21, top + 17, 13)
    mcx = 40
    put(f, mc, mcx, gy, lift=15, rx=6, a=100)
    # the collar is in the glove's hand
    over(f, lambda d: d.rectangle((mcx - 3, gy - 15 - 24 + 6, mcx + 3, gy - 15 - 24 + 7), fill=SILVER + (255,)))
    return f


def pose_throw(nk, mc):
    f = cap_floor(PW, PH, 6)
    gy = 56
    put(f, clear_right_arm(nk), 14, gy, lift=12, rx=8, a=120)
    top = gy - 12 - 36
    arm_out(f, 20, top + 17, 11)
    spin = mc.rotate(-90, expand=True)
    f.alpha_composite(spin, (30, 14))
    shadow(f, 42, gy, 8, 2, 70)
    over(f, lambda d: ([d.line((x, y, x + w, y), fill=WIND + (200,)) for x, y, w in ((24, 12, 5), (22, 18, 7), (24, 26, 5), (32, 32, 8))],
                       d.arc((20, 8, 52, 50), 270, 330, fill=WIND + (160,))))
    return f


# ---------- effects (B) ----------

EW, EH = 60, 36


def fx_shadow(nk):
    f = cap_floor(EW, EH, 11)
    for i, (x, rx, ry, a) in enumerate(((10, 3, 1, 50), (30, 6, 2, 90), (51, 9, 3, 140))):
        shadow(f, x, 28, rx, ry, a)
        over(f, lambda d, x=x, i=i: d.line((x, 2 + (2 - i) * 2, x, 8 + (2 - i) * 2), fill=WIND + (150 - i * 40,)))
    return f


def fx_warn(nk):
    f = cap_floor(EW, EH, 12)
    shadow(f, 52, 28, 5, 2, 100)
    f.alpha_composite(fade(nk.resize((12, 18), Image.NEAREST), 0.9), (46, 4))
    warn_line(f, (50, 22), (6, 22))
    return f


def fx_wind(nk):
    f = cap_floor(EW, EH, 13)
    body = nk.rotate(-90, expand=True).resize((24, 16), Image.NEAREST)
    f.alpha_composite(body, (32, 10))
    streaks(f, [(8, 0, 14), (12, 4, 24), (17, 0, 30), (22, 6, 20), (26, 0, 26), (30, 10, 22)], 0, 0, 200)
    return f


def fx_dust():
    f = cap_floor(EW, EH, 14)
    dust_ring(f, 10, 22, 5, 2, 240)
    dust_ring(f, 30, 22, 9, 3, 190)
    dust_ring(f, 50, 22, 12, 4, 120)
    return f


# ---------- scenes (C) ----------

SW, SH = 114, 80


def base_scene(box):
    img, _ = amb.cap_level(None, figures=False)
    return img.crop(box).convert("RGBA")


def sc_hover(nk, mc):
    f = base_scene((20, 16, 134, 96))
    put(f, mc, 30, 40)
    put(f, nk, 92, 50, lift=16, rx=9, a=120)
    over(f, lambda d: (d.line((104, 34, 104, 50), fill=CREAM + (220,)),
                       d.line((102, 34, 106, 34), fill=CREAM + (220,)),
                       d.line((102, 50, 106, 50), fill=CREAM + (220,)),
                       d.line((36, 20, 44, 14), fill=WIND + (200,)),
                       d.line((44, 14, 49, 17), fill=WIND + (200,))))
    return f


def sc_swoop(nk, mc):
    f = base_scene((150, 16, 264, 96))
    put(f, mc, 14, 40)
    warn_line(f, (98, 37), (24, 37), width=5, dash=5)
    put(f, fade(nk, 0.35), 62, 44, lift=6, sh=False)
    put(f, nk, 106, 48, lift=12, rx=8, a=110)
    streaks(f, [(22, 0, 6), (26, 0, 8), (30, 0, 6)], 110, 0, 220)
    over(f, lambda d: [d.line((x, y, x + 8, y), fill=WIND + (200,)) for x, y in ((92, 26), (96, 30), (92, 34))])
    return f


def sc_land(nk, mc):
    f = base_scene((20, 16, 134, 96))
    dust_ring(f, 88, 50, 20, 6)
    put(f, flash(squash(nk, 0.9), 0.25), 88, 50, rx=8)
    put(f, mc, 62, 52)
    over(f, lambda d: (d.line((70, 24, 76, 30), fill=WIND + (255,), width=2),
                       d.line((76, 30, 80, 38), fill=WIND + (255,), width=2),
                       d.line((88, 8, 88 + 14, 8), fill=(30, 20, 30, 255), width=3),
                       d.line((89, 8, 89 + 9, 8), fill=YELLOW + (255,), width=1),
                       d.point((92, 4), fill=YELLOW + (255,)), d.point((86, 3), fill=YELLOW + (255,)),
                       d.point((98, 3), fill=YELLOW + (255,))))
    return f


def market(f, x0, y0, x1, y1, seed):
    """The market far below: packed earth with stalls, hazed towards the sky."""
    rng = random.Random(seed)
    d = ImageDraw.Draw(f)
    d.rectangle((x0, y0, x1, y1), fill=(204, 180, 140, 255))
    for _ in range(60):
        d.point((rng.randint(x0, x1), rng.randint(y0, y1)), fill=(184, 158, 120, 255))
    cols = (amb.RED, amb.ORANGE, amb.TEAL, amb.PURPLE, amb.YELLOW, amb.PINK)
    x = x0 + 3
    k = 0
    while x < x1 - 12:
        w = rng.randint(11, 15)
        d.rectangle((x, y0 + 3, x + w, y0 + 8), fill=cols[k % 6] + (255,), outline=INK)
        d.line((x + 1, y0 + 5, x + w - 1, y0 + 5), fill=(255, 255, 255, 120))
        d.rectangle((x + 1, y0 + 9, x + w - 1, y0 + 10), fill=(120, 84, 56, 255))
        x += w + rng.randint(5, 8)
        k += 1
    over(f, lambda dd: dd.rectangle((x0, y0, x1, y1), fill=(196, 224, 236, 50)))


def sc_throw(nk, mc):
    f = base_scene((20, 26, 134, 106))
    market(f, 0, 58, SW, SH, 7)
    put(f, clear_right_arm(nk), 28, 36, lift=8, rx=8, a=130)
    arm_out(f, 34, 36 - 8 - 36 + 17, 9)
    f.alpha_composite(mc.rotate(-90, expand=True), (50, 36))
    shadow(f, 76, 68, 7, 2, 110)
    over(f, lambda d: (d.line((48, 38, 44, 40), fill=WIND + (200,)),
                       d.line((47, 44, 42, 45), fill=WIND + (160,)),
                       [d.point((76, y), fill=WARN + (255,)) for y in range(52, 62, 2)],
                       d.polygon([(76, 66), (73, 61), (79, 61)], fill=WARN + (255,)),
                       d.ellipse((67, 65, 85, 71), outline=WARN + (255,))))
    return f


# ---------- sheet ----------

def text(d, x, y, s, width, fill=CREAM, gap=12):
    for ln in wrap(d, s, width):
        d.text((x, y), ln, font=FONT, fill=fill)
        y += gap
    return y


def build():
    nk, mc = nikola(), mc_sprite()
    W = 1500
    cellw = 484
    sheet = Image.new("RGBA", (W, 1440), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "NIKOLA IN THE AIR - phase 1 of the fight on the cap walk. The MC is alone and cannot win this one.",
           font=FONT, fill=CREAM)
    d.text((14, 22), "Nikola flies and fights with his fists, no weapons. Frames are shown at 4x (poses, effects) or 3x (scenes) "
                     "with the game-size picture beside or under them.", font=FONT, fill=CREAM)

    # A
    y = 44
    label(d, 14, y, "A) FLIGHT POSES")
    y += 20
    poses = [
        ("Hovering", pose_hover(nk), "Feet off the ground. The dark shadow stays on the cap and the gap is his height. "
                                    "Short attacks cannot reach him."),
        ("Flying fast sideways", pose_fast(nk), "Head first, coat streaming out behind him. Used to cross the caps."),
        ("Diving at a target", pose_dive(nk, mc), "Head down onto the MC. The red ring on the cap shows where he will hit."),
        ("Landing", pose_land(nk), "Feet down with a ring of dust. He is crouched and slow for a moment."),
        ("Carrying", pose_carry(nk, mc), "He holds the MC up by the collar. Both of them have their feet off the cap."),
        ("Throwing", pose_throw(nk, mc), "Arm swung out and the MC flies away, spinning. The fall hurts him, not a punch."),
    ]
    for i, (name, fr, note) in enumerate(poses):
        x = 14 + (i % 3) * cellw
        yy = y + (i // 3) * (PH * S4 + 22)
        sheet.alpha_composite(fr.resize((PW * S4, PH * S4), Image.NEAREST), (x, yy + 16))
        d.rectangle((x - 1, yy + 15, x + PW * S4, yy + 16 + PH * S4), outline=INK)
        label(d, x, yy, f"{i + 1}. {name}".upper())
        gx = x + PW * S4 + 12
        d.text((gx, yy + 18), "game size", font=FONT, fill=CREAM)
        sheet.alpha_composite(fr, (gx, yy + 32))
        d.rectangle((gx - 1, yy + 31, gx + PW, yy + 32 + PH), outline=INK)
        text(d, gx, yy + 32 + PH + 8, note, cellw - PW * S4 - 36)
    y += 2 * (PH * S4 + 22) + 6

    # B
    label(d, 14, y, "B) WARNINGS AND EFFECTS (each at 4x, with the game-size picture under it)")
    y += 20
    fxs = [
        ("Shadow growing", fx_shadow(nk), "The shadow gets bigger and darker as he comes down. When it fills the spot he lands."),
        ("Red swoop line", fx_warn(nk), "A red line shows the path of a swoop, like the other red warnings. It stays a moment before he moves."),
        ("Wind streaks", fx_wind(nk), "White streaks behind him while he flies fast, so a fast dash reads before he arrives."),
        ("Dust ring", fx_dust(), "A ring of dust spreads out and fades where he lands. It is only for show and does not hurt."),
    ]
    cw = 362
    for i, (name, fr, note) in enumerate(fxs):
        x = 14 + i * cw
        label(d, x, y, name.upper())
        sheet.alpha_composite(fr.resize((EW * S4, EH * S4), Image.NEAREST), (x, y + 18))
        d.rectangle((x - 1, y + 17, x + EW * S4, y + 18 + EH * S4), outline=INK)
        sheet.alpha_composite(fr, (x, y + 18 + EH * S4 + 8))
        d.rectangle((x - 1, y + 18 + EH * S4 + 7, x + EW, y + 18 + EH * S4 + 8 + EH), outline=INK)
        text(d, x + EW + 10, y + 18 + EH * S4 + 8, note, cw - EW - 30)
    y += 18 + EH * S4 + 8 + EH + 18

    # C
    label(d, 14, y, "C) THE FIGHT ON THE CAP WALK (top-down scenes at 3x)")
    y += 20
    scenes = [
        (sc_hover(nk, mc), "1. Nikola hovers over the next cap, out of reach. The MC stands on a cap and cannot hit him."),
        (sc_swoop(nk, mc), "2. A red line crosses the rope bridge. He swoops along it, so the MC must leave the line."),
        (sc_land(nk, mc), "3. He lands with a ring of dust. For a moment he is open, so the MC can get one hit in (the bar is how long)."),
        (sc_throw(nk, mc), "4. He grabs the MC and throws him off the edge of the caps. The MC falls toward the market below (red mark)."),
    ]
    sw = SW * 3
    for i, (fr, cap) in enumerate(scenes):
        x = 14 + i * (sw + 12)
        sheet.alpha_composite(fr.resize((sw, SH * 3), Image.NEAREST), (x, y))
        d.rectangle((x - 1, y - 1, x + sw, y + SH * 3), outline=INK)
        text(d, x, y + SH * 3 + 6, cap, sw)
        sheet.alpha_composite(fr, (x, y + SH * 3 + 56))
        d.rectangle((x - 1, y + SH * 3 + 55, x + SW, y + SH * 3 + 56 + SH), outline=INK)
        d.text((x + SW + 8, y + SH * 3 + 56), "game size", font=FONT, fill=CREAM)
    y += SH * 3 + 56 + SH + 14
    return sheet.crop((0, 0, W, y))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img = build().convert("RGB")
    img.save(OUT)
    print(OUT.relative_to(ROOT), img.size)


if __name__ == "__main__":
    main()
