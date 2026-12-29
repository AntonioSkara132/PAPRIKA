"""Concept sheet for the fight with Sevina on the flagship's bridge.

Her moves, as the user chose them (2026-12-20):
  1. Spear ring: a gold ring under a target, then spears rise round it. Step out to dodge.
  2. Phalanx: a block of flying spears in formation that charges at the party.
  3. Camera strike: she aims through the bridge's screens; a red line, then a spear down it.
  4. Spear field: at half health, spears burst out of the floor in a wide area round her,
     with gaps the MC can weave through. It is continuous, a ripple like turbulence in
     water: the spears nearest her fire at once, the next ring a fraction of a second
     later, and so on outwards, so a wave of spears spreads from her.
  At a third of her health she runs to the escape pod.

Also her casting pose (her spear held up) and the escape pod, closed and launching.
The floor is the Kizaru ship's bridge floor (smokva.tmj): navy checks with gold dots.

Writes art/concepts/sevina_fight_concept.png and the sprites in art/concepts/sevina/.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "concepts"
ART = ROOT / "assets" / "art"

OUTLINE = (28, 23, 48)
NAVY = (44, 52, 92)
NAVY_L = (70, 82, 132)
NAVY_D = (30, 34, 64)
GOLD = (246, 200, 64)
GOLD_D = (178, 128, 34)
GOLD_L = (255, 226, 120)
GOLD_W = (255, 250, 222)
WHITE = (246, 244, 236)
BROWN = (120, 78, 46)
RED = (190, 60, 56)
RED_D = (122, 36, 34)
ICE = (150, 206, 236)
BG = (24, 22, 38)
ZOOM = 3


def load(path):
    return Image.open(ART / path).convert("RGBA")


SEVINA = load("republic/sevina.png")
SPEAR = load("republic/spear.png")
MC = load("player_plain.png")
OPTO = load("skamp/opto.png")
DONAT = load("smokva/donat.png")
MALKO = load("phoenix/malko.png")


def floor(w, h):
    """The Kizaru bridge floor: 8 px navy checks, a gold dot where four checks meet."""
    img = Image.new("RGBA", (w, h), NAVY)
    d = ImageDraw.Draw(img)
    for y in range(0, h, 8):
        for x in range(0, w, 8):
            if (x // 8 + y // 8) % 2 == 0:
                d.rectangle((x, y, x + 7, y + 7), fill=NAVY_L)
    for y in range(8, h, 16):
        for x in range(8, w, 16):
            d.rectangle((x - 1, y - 1, x, y), fill=GOLD_D)
            d.point((x - 1, y - 1), fill=GOLD)
    return img


def wall(img, h=22, screens=()):
    """The bridge's back wall along the top of a panel, gold-trimmed, with screens."""
    d = ImageDraw.Draw(img)
    w = img.width
    d.rectangle((0, 0, w, h), fill=NAVY_D)
    d.rectangle((0, h - 3, w, h - 2), fill=GOLD_D)
    d.line((0, h - 3, w, h - 3), fill=GOLD)
    d.line((0, h - 1, w, h - 1), fill=OUTLINE)
    for x in screens:
        d.rectangle((x - 9, 4, x + 9, 15), fill=OUTLINE)
        d.rectangle((x - 8, 5, x + 8, 14), fill=(20, 40, 48))
        d.ellipse((x - 4, 6, x + 4, 13), outline=RED)
        d.line((x - 6, 9, x + 6, 9), fill=RED)
        d.line((x, 5, x, 14), fill=RED)
        d.point((x, 9), fill=GOLD_W)


def put(img, sprite, x, y):
    """Put a sprite with its feet at (x, y), plus a small shadow."""
    d = ImageDraw.Draw(img)
    w, h = sprite.size
    d.ellipse((x - w // 3, y - 2, x + w // 3, y + 1), fill=NAVY_D)
    img.alpha_composite(sprite, (x - w // 2, y - h))


def spear_up(img, x, y, length=27, sink=0):
    """A spear standing in the floor, tip up, its foot at (x, y); `sink` px are under the floor."""
    s = SPEAR.crop((0, 0, 5, length - sink))
    img.alpha_composite(s, (x - 2, y - s.height))
    d = ImageDraw.Draw(img)
    d.point((x - 1, y), fill=GOLD)
    d.point((x + 1, y), fill=GOLD_D)


def spear_flying(img, x, y, angle_deg):
    """A spear flying, tip first, rotated so the tip points along angle_deg (0 = right)."""
    s = SPEAR.rotate(angle_deg - 90, resample=Image.NEAREST, expand=True)
    img.alpha_composite(s, (x - s.width // 2, y - s.height // 2))


def ring(img, cx, cy, rx, flat=0.62, colour=GOLD, sparks=10):
    d = ImageDraw.Draw(img)
    ry = rx * flat
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=colour)
    for i in range(sparks):
        a = i * 2 * math.pi / sparks
        d.point((cx + math.cos(a) * rx, cy + math.sin(a) * ry - 1), fill=GOLD_W)


def cast_aura(img, cx, cy, seed=1):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(14):
        a = rnd.random() * 2 * math.pi
        r = rnd.uniform(12, 18)
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.9
        d.point((x, y), fill=rnd.choice((GOLD_W, GOLD_L, GOLD)))


# ---- Sevina's casting pose: her spear taken from across her body and held up ----------

def sevina_cast():
    img = SEVINA.copy()
    px = img.load()
    shaft = (120, 78, 46)
    head = {(255, 250, 222), (246, 244, 236), (255, 226, 120), (246, 200, 64)}
    # Take the spear away: the shaft pixels, and its head above the hat.
    for y in range(6, 11):
        for x in range(13, 19):
            p = px[x, y]
            if p[3] and (p[:3] in head or p[:3] == shaft or p[:3] == (178, 128, 34)) and not (y == 10 and x < 14):
                px[x, y] = (0, 0, 0, 0)
    for y in range(11, 36):
        for x in range(24):
            if px[x, y][3] and px[x, y][:3] == shaft:
                around = [px[x + dx, y + dy] for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1))
                          if 0 <= x + dx < 24 and 0 <= y + dy < 36]
                around = [p for p in around if p[3] and p[:3] != shaft]
                if around:
                    px[x, y] = max(set(around), key=around.count)
    # Her spear held up in her right hand, beside her.
    big = Image.new("RGBA", (24, 36), (0, 0, 0, 0))
    big.alpha_composite(SPEAR.crop((0, 0, 5, 26)), (18, 0))
    big.alpha_composite(img)
    d = ImageDraw.Draw(big)
    d.rectangle((19, 20, 21, 21), fill=OUTLINE)            # her hand on the shaft
    d.point((20, 20), fill=(214, 166, 134))
    return big


# ---- The escape pod ------------------------------------------------------------------

def escape_pod(launching=False):
    w, h = 40, 52
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    lift = 8 if launching else 0
    if launching:                                             # the flame under it
        d.polygon([(12, 40), (28, 40), (24, 51), (20, 47), (16, 51)], fill=RED, outline=OUTLINE)
        d.polygon([(15, 40), (25, 40), (22, 47), (20, 45), (18, 47)], fill=GOLD_L)
        d.polygon([(18, 40), (22, 40), (20, 43)], fill=GOLD_W)
    y0 = 4 - lift
    d.rounded_rectangle((6, y0 + 8, 33, y0 + 40), 6, fill=NAVY, outline=OUTLINE)      # body
    d.ellipse((6, y0, 33, y0 + 20), fill=NAVY_L, outline=OUTLINE)                       # dome
    d.ellipse((9, y0 + 2, 30, y0 + 14), fill=(84, 98, 150))
    d.line((12, y0 + 4, 18, y0 + 3), fill=(120, 136, 186))
    d.rectangle((7, y0 + 22, 32, y0 + 25), fill=GOLD, outline=OUTLINE)                  # gold band
    d.line((8, y0 + 23, 31, y0 + 23), fill=GOLD_L)
    d.ellipse((14, y0 + 9, 25, y0 + 19), fill=OUTLINE)                                  # porthole
    d.ellipse((15, y0 + 10, 24, y0 + 18), fill=ICE)
    d.point((17, y0 + 12), fill=WHITE)
    d.rectangle((7, y0 + 26, 32, y0 + 38), fill=NAVY_D)
    for x in (10, 29):                                                                   # fins
        d.polygon([(x - 4, y0 + 30), (x, y0 + 26), (x, y0 + 40), (x - 4, y0 + 42)] if x < 20 else
                  [(x + 4, y0 + 30), (x, y0 + 26), (x, y0 + 40), (x + 4, y0 + 42)], fill=GOLD_D, outline=OUTLINE)
    d.rectangle((14, y0 + 38, 25, y0 + 41), fill=(60, 60, 72), outline=OUTLINE)         # nozzle
    if not launching:
        d.point((20, y0 + 31), fill=RED)                                                 # launch light
    else:
        d.point((20, y0 + 31), fill=GOLD_W)
    return img


def pod_hatch():
    """The hatch in the bridge floor that the pod stands in: a hazard-striped rim."""
    img = Image.new("RGBA", (48, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 47, 25), fill=OUTLINE)
    d.ellipse((2, 1, 45, 24), fill=GOLD)
    for i in range(0, 360, 30):                                 # black hazard stripes on the rim
        d.arc((2, 1, 45, 24), i, i + 12, fill=OUTLINE, width=3)
    d.ellipse((6, 4, 41, 21), fill=OUTLINE)
    d.ellipse((7, 5, 40, 20), fill=NAVY_D)
    d.ellipse((11, 7, 36, 18), fill=(36, 38, 58))
    return img


# ---- The four moves ---------------------------------------------------------------------

PW, PH = 220, 140


def panel_ring():
    img = floor(PW, PH)
    wall(img)
    # Left: the warning ring under the MC.
    ring(img, 60, 96, 16)
    put(img, MC, 60, 98)
    # Right: spears risen round Donat, who stayed in it.
    cx, cy = 160, 96
    ring(img, cx, cy, 16, colour=GOLD_D, sparks=0)
    spots = [(math.cos(a) * 16, math.sin(a) * 16 * 0.62) for a in [i * math.pi / 3 + 0.3 for i in range(6)]]
    for dx, dy in sorted(spots, key=lambda p: p[1]):
        if dy < 0:
            spear_up(img, int(cx + dx), int(cy + dy), sink=6)
    put(img, DONAT, cx, cy + 2)
    for dx, dy in sorted(spots, key=lambda p: p[1]):
        if dy >= 0:
            spear_up(img, int(cx + dx), int(cy + dy), sink=6)
    put(img, SEVINA, 196, 60)
    return img


def panel_phalanx():
    img = floor(PW, PH)
    wall(img)
    d = ImageDraw.Draw(img)
    # The lane it will cross, marked on the floor ahead of it.
    for x in range(30, 130, 6):
        d.line((x, 66, x + 2, 66), fill=GOLD_D)
        d.line((x, 118, x + 2, 118), fill=GOLD_D)
    # The phalanx: four ranks of four, flying left, each rank a step behind the last.
    for rank in range(4):
        for file in range(4):
            x = 118 + rank * 14 + (file % 2) * 4
            y = 72 + file * 13
            for k in range(3):                                  # speed streaks
                d.point((x + 16 + k * 3, y), fill=NAVY_L if k else (100, 112, 160))
            spear_flying(img, x, y, 180)
    put(img, SEVINA, 196, 106)
    cast_aura(img, 196, 88, 3)
    put(img, MALKO, 30, 104)
    put(img, MC, 48, 136)                                       # stepped out of the lane
    return img


def panel_camera():
    img = floor(PW, PH)
    wall(img, screens=(50, 110, 170))
    d = ImageDraw.Draw(img)
    tx, ty = 70, 110                                            # Opto, the target
    sx, sy = 170, 22                                            # from the screen she aims through
    n = 22
    for i in range(n):                                          # the red aiming line
        if i % 2 == 0:
            a = (sx + (tx - sx) * i / n, sy + (ty - sy) * i / n)
            b = (sx + (tx - sx) * (i + 1) / n, sy + (ty - sy) * (i + 1) / n)
            d.line((a, b), fill=RED)
    ang = math.degrees(math.atan2(-(ty - sy), tx - sx))
    spear_flying(img, int(sx + (tx - sx) * 0.35), int(sy + (ty - sy) * 0.35), ang)
    ring(img, tx, ty, 8, colour=RED, sparks=0)
    put(img, OPTO, tx, ty + 2)
    put(img, SEVINA, 190, 120)
    return img


def panel_field():
    img = floor(PW, PH)
    wall(img)
    cx, cy, rx, ry = 120, 86, 100, 52
    rnd = random.Random(11)
    # A winding path the MC can take in, and a ring of room round Sevina herself.
    def on_path(x, y):
        py = cy + 22 * math.sin((x - 20) / 26.0)
        return abs(y - py) < 11

    spots = []
    for y in range(cy - ry, cy + ry, 10):
        for x in range(cx - rx, cx + rx, 13):
            x2 = x + (6 if (y // 10) % 2 else 0) + rnd.randint(-1, 1)
            if ((x2 - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 > 1:
                continue
            if on_path(x2, y) or (abs(x2 - 150) < 16 and abs(y - (cy + 6)) < 10):
                continue
            if rnd.random() < 0.12:                             # some gaps of their own
                continue
            spots.append((x2, y))
    d = ImageDraw.Draw(img)
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=GOLD_D)
    for x in range(cx - rx + 6, 150, 3):                        # where the gaps run (for the sheet)
        d.point((x, cy + 22 * math.sin((x - 20) / 26.0) + 1), fill=NAVY_D)
    # A moment in the ripple: it spreads from Sevina, so the spears near her are fully up,
    # those at the wave front are still coming out, and past the front only sparks show.
    sx, sy = 150, cy + 12
    def reach(x, y):
        return math.hypot((x - sx) / rx, (y - sy) / ry)
    front = 0.95
    for k, r in enumerate((front + 0.04, front + 0.12, front + 0.2)):     # rings on the "water"
        col = (GOLD, GOLD_D, NAVY_D)[k]
        box = (sx - r * rx, sy - r * ry, sx + r * rx, sy + r * ry)
        d.arc(box, 0, 360, fill=col)
    people = [(MC, 60, int(cy + 22 * math.sin(40 / 26.0)) + 2), (SEVINA, sx, sy)]
    items = [(y, "spear", x) for x, y in spots] + [(y, "who", (s, x)) for s, x, y in people]
    for y, kind, what in sorted(items, key=lambda t: t[0]):
        if kind == "spear":
            e = reach(what, y)
            if e < front - 0.25:
                spear_up(img, what, y, sink=13)                         # long since up
            elif e < front:
                spear_up(img, what, y, sink=13 + int((e - (front - 0.25)) / 0.25 * 11))
            elif e < front + 0.12:
                d.point((what - 1, y), fill=GOLD_W)                      # about to burst up
                d.point((what + 1, y - 1), fill=GOLD)
        else:
            put(img, what[0], what[1], y)
    cast_aura(img, 150, cy - 6, 5)
    return img


def sheet():
    font = ImageFont.load_default(15)
    small = ImageFont.load_default(12)
    panels = [
        (panel_ring(), "1. SPEAR RING", "A gold ring under a target, then spears rise round it. Step out."),
        (panel_phalanx(), "2. PHALANX", "Ranks of flying spears charge in formation. Leave their lane."),
        (panel_camera(), "3. CAMERA STRIKE", "She aims through a bridge screen: red line, then a spear."),
        (panel_field(), "4. SPEAR FIELD (half health)", "Spears burst up in a ripple from her outwards; weave through the gaps."),
    ]
    pw, ph = PW * ZOOM, PH * ZOOM
    side = 300
    W = 2 * pw + side + 80
    H = 2 * (ph + 60) + 90
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 18), "SEVINA ON THE BRIDGE: her moves (concept)", fill=GOLD, font=ImageFont.load_default(22))
    for i, (p, title, text) in enumerate(panels):
        x = 20 + (i % 2) * (pw + 20)
        y = 60 + (i // 2) * (ph + 60)
        img.paste(p.resize((pw, ph), Image.NEAREST), (x, y))
        d.text((x, y + ph + 6), title, fill=GOLD, font=font)
        d.text((x, y + ph + 26), text, fill=WHITE, font=small)
    # Side column: her poses and the escape pod, at 4x.
    sx = 2 * pw + 60
    d.text((sx, 60), "STANDING / CASTING", fill=GOLD, font=font)
    for k, s in enumerate((SEVINA, sevina_cast())):
        bg = floor(28, 40)
        bg.alpha_composite(s, (2, 2))
        img.paste(bg.resize((112, 160), Image.NEAREST), (sx + k * 130, 84))
    d.text((sx, 270), "ESCAPE POD (a third of her health)", fill=GOLD, font=small)
    for k, launching in enumerate((False, True)):
        bg = floor(48, 64)
        bg.alpha_composite(pod_hatch(), (0, 38))
        bg.alpha_composite(escape_pod(launching), (4, 6))
        img.paste(bg.resize((144, 192), Image.NEAREST), (sx + k * 150, 292))
    d.text((sx, 492), "closed           launching", fill=WHITE, font=small)
    return img


def main():
    (OUT / "sevina").mkdir(parents=True, exist_ok=True)
    sevina_cast().save(OUT / "sevina" / "sevina_cast.png")
    escape_pod(False).save(OUT / "sevina" / "escape_pod.png")
    escape_pod(True).save(OUT / "sevina" / "escape_pod_launch.png")
    pod_hatch().save(OUT / "sevina" / "escape_pod_hatch.png")
    sheet().save(OUT / "sevina_fight_concept.png")
    print(OUT / "sevina_fight_concept.png")


if __name__ == "__main__":
    main()
