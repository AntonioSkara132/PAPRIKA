#!/usr/bin/python3
"""Look test for the bombardment escape on Krpa: the dome breach on the quay.

One game frame, drawn at the game's real size (640x360 world pixels, camera zoom 1) with the
real character sprites and the dock's container and hull drawings, then shown at 2x on a
sheet with numbered notes. It is a mock-up of how the scene should look in the game, not a
map: the point is to judge whether the escape can look good before any of it is built.

The moment: a shell has torn the dome wall open beside the quay. Air rushes out, pulling
loose things toward the hole. Opto holds his shield across the breach while the MC leads
the children past it and Olgra guards the rear. A camera watches the quay; a warning marker
shows where the next shell lands; a container stack burns where the last one hit.

Writes art/concepts/krpa_breach_mockup.png. Deterministic: only seeded random.Random.
Run with /usr/bin/python3.
"""

from pathlib import Path
import math
import random
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_krpa_dock_concept as k
from create_otpornik_concept import INK
from create_skamp_concept import person, shade, GOLD

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/krpa_breach_mockup.png"
FW, FH = 640, 360
SCALE = 2
FONTS = "/usr/share/fonts/truetype/dejavu/DejaVuSans"

# The dome wall runs down the right of the frame; the breach is where the quay meets it.
WALL = [(604, 0), (590, 90), (576, 180), (566, 270), (562, 360)]
BREACH = (118, 222)            # top and bottom of the hole in the wall
BREACH_AT = (574, 170)         # the middle of the hole, where the air goes
QUAY = [(0, 186), (200, 182), (380, 194), (470, 214), (512, 290), (522, 360)]
ALLEY = [(250, 186), (246, 120), (256, 0)]


def font(size, bold=False):
    return ImageFont.truetype(FONTS + ("-Bold.ttf" if bold else ".ttf"), size)


def wall_x(y):
    for (x0, y0), (x1, y1) in zip(WALL, WALL[1:]):
        if y0 <= y <= y1:
            return x0 + (x1 - x0) * (y - y0) / (y1 - y0)
    return WALL[-1][0]


def kid(hair, shirt, trousers):
    """A child: the player sprite with a shorter body, so the head stays big."""
    full = person(hair, shirt, trousers)
    rows = list(range(0, 12)) + [13, 15, 17] + [20, 21, 22, 23]
    out = Image.new("RGBA", (full.width, len(rows)), (0, 0, 0, 0))
    for i, r in enumerate(rows):
        out.paste(full.crop((0, r, full.width, r + 1)), (0, i))
    return out


def tilt(img, degrees):
    return img.rotate(degrees, resample=Image.NEAREST, expand=True)


def glow(frame, x, y, r, colour, strength=110):
    """Additive firelight: a soft disc that brightens what is under it."""
    layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(r, 0, -3):
        a = int(strength * (1 - i / r) ** 1.6)
        d.ellipse((x - i, y - i * .7, x + i, y + i * .7), fill=colour + (a,))
    frame.alpha_composite(layer)


def ground(frame):
    d = ImageDraw.Draw(frame)
    rng = random.Random(14)
    for ty in range(0, FH, 20):
        off = rng.randint(0, 30)
        for tx in range(-36 + off, FW, 36):
            c = rng.choice(k.PLATES) if rng.random() > .05 else k.RUST
            d.rectangle((tx, ty, tx + 35, ty + 19), fill=c, outline=shade(c, -10))
            d.point((tx + 2, ty + 2), fill=shade(c, 20))
            d.point((tx + 33, ty + 2), fill=shade(c, 20))
    for pts, width, col in ((QUAY, 56, k.QUAY), (ALLEY, 22, k.ALLEY)):
        d.line(pts, fill=k.QUAY_EDGE, width=width + 6, joint="curve")
        d.line(pts, fill=col, width=width, joint="curve")
    # Outside the wall: bare rock in vacuum.
    outside = [(wall_x(y) + 5, y) for y in range(0, FH + 1, 6)] + [(FW, FH), (FW, 0)]
    d.polygon(outside, fill=k.ROCK)
    for _ in range(500):
        y = rng.randrange(FH)
        x = rng.randrange(int(wall_x(y)) + 8, FW)
        d.point((x, y), fill=rng.choice((k.ROCK_LIGHT, k.ROCK_DARK)))
    # Oil, scorch marks and a few dropped things on the quay.
    for x, y, w in ((120, 200, 14), (300, 176, 18), (420, 226, 10)):
        d.ellipse((x, y, x + w, y + 5), fill=(70, 66, 70))
    d.ellipse((300, 140, 352, 160), fill=(48, 40, 40))


def dome_wall(frame):
    d = ImageDraw.Draw(frame)
    top, bottom = BREACH
    upper = [p for p in WALL if p[1] <= top] + [(wall_x(top), top)]
    lower = [(wall_x(bottom), bottom)] + [p for p in WALL if p[1] >= bottom]
    for part in (upper, lower):
        d.line(part, fill=INK, width=12)
        d.line(part, fill=k.DOME_WALL, width=9)
        d.line(part, fill=k.GLASS, width=2)
    for y in range(6, FH, 30):
        if top - 6 < y < bottom + 6:
            continue
        x = wall_x(y)
        d.rectangle((x - 3, y - 8, x + 3, y + 2), fill=(140, 150, 160), outline=INK)
    # The hole itself: a dark ragged gap through the wall, with stars beyond the rock edge.
    gap = [(wall_x(y) - 4 + rng_gap, y) for y, rng_gap in ((top, 0), (top + 20, -6), (top + 50, -9), (bottom - 30, -7), (bottom, 0))]
    gap += [(wall_x(y) + 30 + w, y) for y, w in ((bottom, 0), (bottom - 34, 10), (top + 40, 14), (top, 0))]
    d.polygon(gap, fill=(8, 8, 18), outline=INK)
    srng = random.Random(9)
    for _ in range(18):
        y = srng.randint(top + 6, bottom - 6)
        d.point((wall_x(y) + srng.randint(4, 30), y), fill=(230, 230, 250))
    # Torn ends of the wall, bent outward by the blast.
    for y, sign in ((top, -1), (bottom, 1)):
        x = wall_x(y)
        d.polygon([(x - 6, y), (x + 6, y), (x + 16, y + sign * -2 + 6 * sign), (x + 2, y + sign * 10)], fill=k.DOME_WALL, outline=INK)
        d.line((x + 4, y + sign * 2, x + 18, y + sign * 8), fill=k.GLASS)
    # Peeled floor plates at the lip of the hole, pointing out.
    rng = random.Random(3)
    for y in range(top + 8, bottom - 6, 13):
        x = wall_x(y) - 10
        d.polygon([(x, y), (x + 14, y - 2), (x + 26 + rng.randint(0, 8), y + 4), (x + 12, y + 9)],
                  fill=rng.choice(k.PLATES), outline=INK)
    # Glass shards and plates already outside, flying away.
    for _ in range(26):
        y = rng.randint(top - 20, bottom + 20)
        x = wall_x(y) + rng.randint(14, 64)
        c = rng.choice((k.GLASS, (130, 134, 140), k.RUST))
        d.polygon([(x, y), (x + rng.randint(2, 5), y - 1), (x + rng.randint(1, 4), y + rng.randint(2, 4))], fill=c)


def wind(frame):
    """Streaks across the quay, all pointing at the breach; papers and cloth caught in them."""
    layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(7)
    bx, by = BREACH_AT
    for _ in range(150):
        x, y = rng.randint(250, 560), rng.randint(90, 300)
        dist = math.dist((x, y), (bx, by))
        if dist < 24 or x > wall_x(y) - 4:
            continue
        ux, uy = (bx - x) / dist, (by - y) / dist
        length = 6 + 900 / (dist + 30)
        d.line((x, y, x + ux * length, y + uy * length), fill=(226, 234, 244, rng.randint(70, 150)), width=1)
    frame.alpha_composite(layer)
    d = ImageDraw.Draw(frame)
    for x, y, c in ((470, 150, (236, 230, 214)), (500, 178, (236, 230, 214)), (530, 196, (214, 200, 170)),
                    (440, 180, (176, 90, 80)), (515, 140, (110, 150, 170)), (548, 160, (236, 230, 214))):
        d.polygon([(x, y), (x + 5, y + 1), (x + 4, y + 4), (x - 1, y + 3)], fill=c, outline=INK)


def shield_plug(frame):
    """Opto's shield pressed across the hole: gold, see-through, cracking at the edges."""
    layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    top, bottom = BREACH
    left = [(wall_x(y) - 8 + 10 * math.sin((y - top) / (bottom - top) * math.pi), y) for y in range(top - 4, bottom + 5, 4)]
    right = [(wall_x(y) + 2 + 4 * math.sin((y - top) / (bottom - top) * math.pi), y) for y in range(bottom + 4, top - 5, -4)]
    d.polygon(left + right, fill=(255, 209, 51, 105))
    d.line(left, fill=(255, 226, 120, 240), width=2)
    d.line(right, fill=(255, 196, 60, 200), width=1)
    rng = random.Random(5)
    for _ in range(5):                                             # cracks where it strains
        y = rng.randint(top + 6, bottom - 6)
        x = wall_x(y) - 4
        pts = [(x, y)]
        for _ in range(3):
            x += rng.randint(-5, 2)
            y += rng.randint(-6, 6)
            pts.append((x, y))
        d.line(pts, fill=(255, 250, 220, 230), width=1)
    frame.alpha_composite(layer)


def warning(frame, x, y):
    d = ImageDraw.Draw(frame)
    for r, a in ((18, 90), (13, 160)):
        layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse((x - r, y - r * .6, x + r, y + r * .6), outline=(236, 56, 48, a), width=2)
        frame.alpha_composite(layer)
    d.line((x - 5, y, x + 5, y), fill=(236, 56, 48), width=1)
    d.line((x, y - 3, x, y + 3), fill=(236, 56, 48), width=1)


def camera_cone(frame, at, a, b):
    layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon([at, a, b], fill=(236, 70, 60, 46))
    frame.alpha_composite(layer)
    d = ImageDraw.Draw(frame)
    x, y = at
    d.line((x - 10, y - 3, x - 10, y + 28), fill=(70, 70, 80), width=2)
    d.rectangle((x - 8, y - 4, x + 3, y + 3), fill=(60, 64, 74), outline=INK)
    d.point((x + 2, y), fill=(255, 80, 70))


def burning(frame, x, bottom, rng):
    """A container stack after a hit: a blown hole, flames, smoke, chunks in the air."""
    stack = k.container_stack(random.Random(44))
    left, top = int(x - stack.width / 2), int(bottom - stack.height)
    frame.alpha_composite(stack, (left, top))
    d = ImageDraw.Draw(frame)
    hx, hy = left + stack.width // 2, top + stack.height // 2
    hole = [(hx + math.cos(a) * r, hy + math.sin(a) * r * .8)
            for a, r in ((i / 12 * math.tau, rng.randint(9, 17)) for i in range(12))]
    d.polygon(hole, fill=(30, 22, 26), outline=(90, 50, 40))
    for i in range(7):                                             # flames out of the hole
        fx = hx + rng.randint(-12, 12)
        fy = hy - rng.randint(2, 10)
        h = rng.randint(8, 16)
        d.polygon([(fx - 4, fy), (fx + 4, fy), (fx + rng.randint(-2, 2), fy - h)], fill=(246, 150, 50))
        d.polygon([(fx - 2, fy), (fx + 2, fy), (fx, fy - h * .6)], fill=(255, 226, 120))
    for i, (sx, sy, r) in enumerate(((hx - 6, top - 6, 9), (hx + 8, top - 18, 12), (hx - 2, top - 34, 14), (hx + 14, top - 50, 15))):
        layer = Image.new("RGBA", frame.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse((sx - r, sy - r * .8, sx + r, sy + r * .8), fill=(70, 66, 76, 200 - i * 30))
        frame.alpha_composite(layer)
    chunks = ["chunk_wall_1.png", "plank_1.png", "plank_2.png", "chunk_cap_2.png"]
    for name, (cx, cy) in zip(chunks, ((hx - 30, top - 10), (hx + 28, top + 4), (hx + 40, top - 20), (hx - 22, top - 26))):
        frame.alpha_composite(Image.open(ROOT / "assets/art/ambar/market_smash" / name).convert("RGBA"), (cx, cy))
    return hx, hy


def frame_image():
    frame = Image.new("RGBA", (FW, FH), (20, 18, 30, 255))
    ground(frame)
    rng = random.Random(11)
    placed = []
    # North side of the quay.
    for x, bottom, seed in ((50, 154, 2), (140, 150, 9), (200, 156, 16), (420, 166, 30), (480, 120, 31)):
        placed.append((k.container_stack(random.Random(seed)), x, bottom))
    placed.append((k.hull_house(110, 40, (118, 124, 132), random.Random(4)), 60, 86))
    # South side, in front.
    for x, bottom, seed in ((70, 290, 5), (180, 300, 19), (290, 286, 23), (380, 330, 27), (120, 372, 8), (250, 380, 12)):
        placed.append((k.container_stack(random.Random(seed)), x, bottom))
    for x, bottom in ((330, 240), (36, 218)):
        placed.append((k.barrels(rng), x, bottom))
    placed.append((k.crate_pile(rng), 440, 268))
    placed.append((k.lamp(), 210, 210))
    # The toppled container across the alley the party came down.
    fallen = tilt(k.container(58, 26, (70, 86, 120), random.Random(2), door=False, window=False), 14)
    placed.append((fallen, 252, 128))

    # People. Opto at the breach, shining gold as his shield does in the game.
    opto = Image.open(ROOT / "assets/art/skamp/opto.png").convert("RGBA")
    gold = Image.new("RGBA", opto.size, (255, 209, 51, 0))
    gold.putalpha(Image.eval(opto.getchannel("A"), lambda v: v * 45 // 100))
    opto.alpha_composite(gold)
    placed.append((opto, 552, 182))
    mc = Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")
    placed.append((mc, 508, 318))
    olgra = Image.open(ROOT / "assets/art/rock77/olgra.png").convert("RGBA")
    placed.append((olgra.transpose(Image.FLIP_LEFT_RIGHT), 392, 212))
    pr = random.Random(6)
    kid_spots = [(498, 296), (490, 278), (482, 262), (470, 246), (456, 232), (440, 222), (424, 216), (410, 222)]
    for i, (x, y) in enumerate(kid_spots):
        shirt = pr.choice(((96, 120, 86), (96, 120, 86), (110, 128, 100), (150, 86, 56), (176, 146, 70)))
        child = kid(pr.choice(((60, 40, 30), (150, 120, 80), (30, 26, 30), (196, 120, 60))), shirt, (70, 66, 60))
        if i in (3, 4):                                            # these two lean into the wind
            child = tilt(child, -12)
        placed.append((child, x, y))
    # Dockers running the other way.
    for x, y in ((150, 196), (96, 204)):
        placed.append((person((60, 40, 30), (176, 146, 70), (60, 66, 90)).transpose(Image.FLIP_LEFT_RIGHT), x, y))

    for im, x, bottom in sorted(placed, key=lambda t: t[2]):
        frame.alpha_composite(im, (int(x - im.width / 2), int(bottom - im.height)))

    fire = burning(frame, 330, 152, rng)
    dome_wall(frame)
    wind(frame)
    shield_plug(frame)
    warning(frame, 478, 336)
    camera_cone(frame, (226, 150), (470, 280), (360, 300))

    # Emergency lighting: the dock darkened, red beacons, firelight where things burn.
    dark = Image.new("RGBA", frame.size, (16, 14, 44, 70))
    frame.alpha_composite(dark)
    glow(frame, fire[0], fire[1], 70, (255, 140, 50), 120)
    glow(frame, 330, 232, 30, (255, 140, 50), 70)
    for y in (40, 300):
        x = wall_x(y) - 6
        glow(frame, x, y, 34, (255, 50, 40), 110)
        ImageDraw.Draw(frame).rectangle((x - 2, y - 2, x + 2, y + 2), fill=(255, 90, 80))
    glow(frame, BREACH_AT[0] - 8, BREACH_AT[1], 60, (255, 200, 60), 90)

    # HUD: the air left in this part of the dome, and Sevina on the loudspeaker.
    d = ImageDraw.Draw(frame)
    d.rectangle((8, 8, 132, 20), fill=INK, outline=(236, 230, 214))
    d.rectangle((40, 11, 40 + 54, 17), fill=(120, 190, 230))
    d.rectangle((40 + 54, 11, 129, 17), fill=(50, 56, 76))
    d.text((12, 9), "AIR", font=k.FONT, fill=(236, 230, 214))
    box = (150, 324, 470, 354)
    d.rectangle(box, fill=(28, 23, 48), outline=(236, 230, 214))
    d.text((158, 327), "SEVINA (loudspeaker)", font=k.FONT, fill=GOLD)
    d.text((158, 339), "The shield boy. How long can you hold that?", font=k.FONT, fill=(236, 230, 214))
    return frame


NOTES = [
    # number, what it points at, where the number sits (frame pixels), note
    (1, (566, 170), (520, 108), "The breach. A shell tore the dome wall open beside the quay. Air rushes out: streaks, papers and cloth all point at the hole, and anyone walking past is pulled toward it."),
    (2, (580, 214), (612, 250), "Opto's shield, pressed across the hole. This is the playable Opto part: hold the shield while the others pass. It cracks the longer he holds."),
    (3, (508, 306), (546, 300), "MC leads the children past the hole and down the quay. Children who fall behind get pulled; two are already leaning into the wind."),
    (4, (392, 200), (366, 232), "Olgra at the rear, turned back toward the fire and anything coming after them."),
    (5, (226, 150), (196, 128), "A dock camera and what it sees (red). Sevina aims her shells where the cameras see you. Break it, or keep out of its view."),
    (6, (478, 336), (440, 312), "Warning marker: the next shell lands here in about 1.5 seconds."),
    (7, (330, 120), (372, 74), "Where the last shell hit: a container stack blown open and burning. Uses the smash pieces from the Ambar fights."),
    (8, (262, 112), (290, 66), "A container knocked across the alley the party came down. The way back is shut."),
    (9, (132, 14), (150, 14), "Air left in this part of the dome. It runs down from here on."),
    (10, (310, 324), (310, 300), "Sevina is never on the dock. She speaks over the loudspeakers and comments on what her cameras show."),
]


def wrap(text, f, width, d):
    words, lines, line = text.split(), [], ""
    for w in words:
        test = (line + " " + w).strip()
        if d.textlength(test, font=f) > width:
            lines.append(line)
            line = w
        else:
            line = test
    lines.append(line)
    return lines


def main():
    frame = frame_image().resize((FW * SCALE, FH * SCALE), Image.NEAREST)
    margin, top = 30, 96
    note_font = font(15)
    probe = ImageDraw.Draw(Image.new("RGB", (1, 1)))
    col_w = (FW * SCALE - 30) // 2
    rows = [wrap(t, note_font, col_w - 40, probe) for _, _, _, t in NOTES]
    half = (len(NOTES) + 1) // 2
    col_h = [sum(len(r) * 20 + 10 for r in rows[:half]), sum(len(r) * 20 + 10 for r in rows[half:])]
    sheet_h = top + FH * SCALE + 30 + max(col_h) + 40
    sheet = Image.new("RGB", (FW * SCALE + margin * 2, sheet_h), (33, 28, 49))
    d = ImageDraw.Draw(sheet)
    d.text((margin, 18), "PAPRIKA / LOOK TEST", font=font(14, True), fill=GOLD)
    d.text((margin, 38), "KRPA: THE BREACH ON THE QUAY", font=font(28, True), fill=(240, 232, 213))
    d.text((margin, 72), "One game frame at real size (640 x 360, camera zoom 1), shown at 2x. Real sprites; the mock-up of how it should look, not a map.",
           font=font(14), fill=(190, 181, 206))
    sheet.paste(frame, (margin, top))
    d.rectangle((margin - 2, top - 2, margin + FW * SCALE + 1, top + FH * SCALE + 1), outline=(240, 232, 213), width=2)
    for n, (tx, ty), (x, y), _ in NOTES:
        ax, ay = margin + tx * SCALE, top + ty * SCALE
        cx, cy = margin + x * SCALE, top + y * SCALE
        d.line((ax, ay, cx, cy), fill=INK, width=4)
        d.line((ax, ay, cx, cy), fill=GOLD, width=2)
        d.ellipse((ax - 4, ay - 4, ax + 4, ay + 4), fill=GOLD, outline=INK, width=2)
        d.ellipse((cx - 13, cy - 13, cx + 13, cy + 13), fill=GOLD, outline=INK, width=3)
        t = str(n)
        f = font(15, True)
        d.text((cx - d.textlength(t, font=f) / 2, cy - 9), t, font=f, fill=INK)
    y0 = top + FH * SCALE + 30
    for col, items in enumerate((range(half), range(half, len(NOTES)))):
        x = margin + col * (col_w + 30)
        y = y0
        for i in items:
            n = NOTES[i][0]
            d.ellipse((x, y, x + 24, y + 24), fill=GOLD, outline=INK, width=2)
            d.text((x + 12 - d.textlength(str(n), font=font(13, True)) / 2, y + 4), str(n), font=font(13, True), fill=INK)
            for j, line in enumerate(rows[i]):
                d.text((x + 36, y + 2 + j * 20), line, font=note_font, fill=(240, 232, 213))
            y += len(rows[i]) * 20 + 10
    sheet.save(OUT)
    print("wrote", OUT, sheet.size)


if __name__ == "__main__":
    main()
