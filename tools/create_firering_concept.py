#!/usr/bin/python3
"""Concept sheet: the Fire Ring hacker, one of Julius's people, who fights the player alone in
the yard inside the palace gate of Pajser on Ambar.

Three design options (A, B, C) side by side, each at 5x and at game size, with a blank line under
each for a caption. Below them, three top-down diagrams of the fire rings he fights with:
  1. three fireballs orbiting him at about 40 px,
  2. the ring swelling out to about 90 px, with a warning glow on the ground first,
  3. below half health, a second ring turning the other way.

Like the other hackers (create_hacker_designs.py) he wears rapper fashion pushed a little wonky,
with dots somewhere on the outfit. The body is the 16x24 player body on a 24x36 canvas so the hat
can stick out. No navy with gold (Republic), no black coat, no weapon: the fire is his attack.

Deterministic, no randomness. Run with /usr/bin/python3.
Writes art/concepts/firering_concept.png.
"""

from pathlib import Path
import math

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK, CREAM, YELLOW, FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/firering_concept.png"

W, H = 24, 36
OX, OY = 4, 12  # where the 16x24 body sits on the canvas
PLAIN = {"hair": (91, 57, 44), "outline": (28, 23, 48), "skin": (220, 167, 120), "shirt": (78, 131, 207),
         "trousers": (65, 57, 71)}
OUTLINE = PLAIN["outline"]
BG = (40, 34, 58, 255)
PANEL = (52, 46, 72)
WHITE = (246, 244, 236)
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
FIRE_RED = (214, 52, 34)
FIRE_ORANGE = (246, 128, 36)
FIRE_YELLOW = (255, 214, 72)
FIRE_CORE = (255, 246, 196)
SAND = (176, 150, 108)
SAND_DARK = (150, 124, 86)
STONE = (120, 112, 104)


class Fig:
    """A 24x36 canvas; drawing calls take body coordinates (the 16x24 sprite)."""

    def __init__(self, skin, hair, shirt, trousers, dots=None, dot_every=3):
        src = Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")
        px = src.load()
        swap = {PLAIN["skin"]: skin, PLAIN["hair"]: hair, PLAIN["shirt"]: shirt, PLAIN["trousers"]: trousers}
        for y in range(src.height):
            for x in range(src.width):
                c = px[x, y]
                if not c[3]:
                    continue
                new = swap.get(c[:3])
                if c[:3] == PLAIN["shirt"] and dots and y % 2 == 0 and (x + y // 2) % dot_every == 0:
                    new = dots
                if new:
                    px[x, y] = new + (255,)
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.img.alpha_composite(src, (OX, OY))
        self.d = ImageDraw.Draw(self.img)

    def pt(self, x, y, c):
        self.d.point((x + OX, y + OY), fill=c)

    def box(self, x0, y0, x1, y1, fill, outline=None):
        self.d.rectangle((x0 + OX, y0 + OY, x1 + OX, y1 + OY), fill=fill, outline=outline)

    def line(self, x0, y0, x1, y1, c):
        self.d.line((x0 + OX, y0 + OY, x1 + OX, y1 + OY), fill=c)

    def rows(self, x0, y0, rows, colors):
        """Paint a small pixel pattern: each character is a key in colors, '.' is skipped."""
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != ".":
                    self.pt(x0 + i, y0 + j, colors[ch])

    def sneakers(self, color, sole=WHITE, wide=1):
        self.box(4 - wide, 21, 7, 23, color, OUTLINE)
        self.box(8, 21, 11 + wide, 23, color, OUTLINE)
        self.line(4 - wide, 23, 7, 23, sole)
        self.line(8, 23, 11 + wide, 23, sole)

    def chain(self, y, x0=5, x1=10, drop=2):
        mid = (x0 + x1) / 2
        for x in range(x0, x1 + 1):
            dy = round(drop * (1 - abs(x - mid) / (mid - x0 + 0.01)))
            self.pt(x, y + dy, GOLD if x % 2 else GOLD_DARK)
        return round(mid), y + drop + 1


# ---------- option A: flame hair ----------

def option_a():
    """Hair styled and dyed into a tall flame, red at the roots and yellow at the tips. An orange
    tracksuit two sizes too big with yellow dots, a lighter on the chain, small round green
    shades, a flame tattoo up one forearm, red sneakers with yellow laces."""
    tracksuit = (232, 108, 34)
    f = Fig(skin=(196, 138, 98), hair=FIRE_RED, shirt=tracksuit, dots=FIRE_YELLOW, trousers=tracksuit)
    # baggy trousers with a pale stripe
    f.box(4, 16, 11, 21, tracksuit, OUTLINE)
    f.line(8, 17, 8, 21, OUTLINE)
    f.line(4, 17, 4, 20, FIRE_CORE)
    f.line(11, 17, 11, 20, FIRE_CORE)
    for x, y in ((6, 18), (9, 20), (10, 17)):
        f.pt(x, y, FIRE_YELLOW)
    f.sneakers(FIRE_RED, WHITE, wide=1)
    f.pt(5, 22, FIRE_YELLOW)
    f.pt(10, 22, FIRE_YELLOW)
    # sleeves hang past the wrists: cover the arms in tracksuit colour
    f.box(3, 10, 4, 13, tracksuit)
    f.box(11, 10, 12, 13, tracksuit)
    # flame tattoo on the left forearm (bare skin rows 14-15)
    f.pt(3, 14, FIRE_RED)
    f.pt(4, 15, FIRE_ORANGE)
    # the flame hair: a tall tongue of fire, leaning a bit
    f.rows(4, -10, [
        "......Y...",
        ".....YY...",
        ".....YO...",
        "....YOO..Y",
        "...YOOO.YO",
        "...OORO.OO",
        "..YORRO.OR",
        "..OORRROOR",
        ".OORRRRRRR",
        ".ORRRRRRRR",
        "..RRRRRRR.",
        "..RRRRRR..",
    ], {"Y": FIRE_YELLOW, "O": FIRE_ORANGE, "R": FIRE_RED})
    f.box(5, 2, 10, 4, FIRE_RED)
    f.line(5, 4, 10, 4, (150, 30, 24))
    # small round green shades
    f.pt(6, 6, (40, 150, 90))
    f.pt(8, 6, (40, 150, 90))
    f.pt(9, 6, (40, 150, 90))
    f.pt(7, 6, OUTLINE)
    # a lighter on the chain
    x, y = f.chain(10, drop=2)
    f.box(x - 1, y, x, y + 2, (210, 40, 40), OUTLINE)
    f.pt(x, y - 1, FIRE_YELLOW)
    return f.img


# ---------- option B: candle hat ----------

def option_b():
    """A tall wax candle worn as a hat, wax dripping down the sides onto the brim, the wick lit.
    A cream puffer vest with red dots over a rust hoodie, a soot smudge under one eye, a match
    tattooed on the neck, chunky orange sneakers."""
    cream = (238, 226, 196)
    rust = (168, 72, 42)
    f = Fig(skin=(236, 196, 160), hair=(110, 60, 40), shirt=cream, dots=FIRE_RED, trousers=(96, 90, 82))
    # hoodie sleeves under the vest
    f.box(3, 10, 4, 13, rust)
    f.box(11, 10, 12, 13, rust)
    # puffer quilting
    for y in (11, 13, 15):
        f.line(5, y, 10, y, (206, 190, 156))
    f.line(7, 10, 7, 16, OUTLINE)  # the zip
    # baggy grey trousers
    f.box(4, 16, 11, 21, (96, 90, 82), OUTLINE)
    f.line(8, 17, 8, 21, OUTLINE)
    f.sneakers(FIRE_ORANGE, WHITE, wide=2)
    # soot smudge under the eye and a match tattoo on the neck
    f.pt(8, 7, (90, 80, 80))
    f.pt(9, 7, (120, 110, 104))
    f.pt(9, 9, FIRE_RED)
    f.pt(9, 8, (230, 200, 150))
    # the candle hat: a wide brim, a tall wax body, drips, the lit wick
    wax, wax_dark = (244, 236, 214), (206, 194, 168)
    f.box(3, 1, 12, 3, (168, 72, 42), OUTLINE)  # rust brim
    f.box(5, -9, 10, 0, wax, OUTLINE)
    f.line(9, -8, 9, -1, wax_dark)
    for x, length in ((5, 4), (7, 2), (10, 6)):
        f.line(x, -8, x, -8 + length, wax)
    f.pt(4, -3, wax)  # drips over the edge and onto the brim
    f.pt(4, -2, wax)
    f.pt(11, -4, wax)
    f.pt(11, -3, wax)
    f.pt(11, 1, wax)
    f.pt(4, 1, wax)
    f.line(7, -10, 7, -11, OUTLINE)  # the wick
    f.rows(5, -15, [
        "..Y..",
        ".YOY.",
        ".OWO.",
        "..O..",
    ], {"Y": FIRE_YELLOW, "O": FIRE_ORANGE, "W": FIRE_CORE})
    return f.img


# ---------- option C: chimney hat ----------

def option_c():
    """A brick stovepipe hat built like a chimney, smoke curling out of the top. A khaki tracksuit
    with orange ember dots, flame tattoos on both forearms, a thick gold rope chain with a lump of
    glowing coal, oven mitts as gloves, sneakers with flame decals."""
    khaki = (138, 128, 82)
    f = Fig(skin=(150, 98, 66), hair=(30, 24, 26), shirt=khaki, dots=FIRE_ORANGE, dot_every=3, trousers=khaki)
    f.box(4, 16, 11, 21, khaki, OUTLINE)
    f.line(8, 17, 8, 21, OUTLINE)
    for x, y in ((5, 17), (10, 19), (6, 20)):
        f.pt(x, y, FIRE_ORANGE)
    f.sneakers(WHITE, (70, 60, 60), wide=1)
    f.pt(4, 22, FIRE_RED)
    f.pt(5, 22, FIRE_ORANGE)
    f.pt(10, 22, FIRE_RED)
    f.pt(11, 22, FIRE_ORANGE)
    # flame tattoos on both forearms, oven mitts on the hands
    for x in (3, 12):
        f.pt(x, 12, FIRE_ORANGE)
        f.pt(x, 13, FIRE_RED)
    f.box(3, 14, 4, 15, (214, 70, 60), OUTLINE)
    f.box(11, 14, 12, 15, (214, 70, 60), OUTLINE)
    # half-closed sleepy eyes
    f.line(7, 6, 9, 6, OUTLINE)
    # gold rope chain with a glowing coal
    x, y = f.chain(10, drop=3)
    f.chain(11, drop=3)
    f.box(x - 1, y + 1, x + 1, y + 2, (60, 40, 40), OUTLINE)
    f.pt(x, y + 1, FIRE_ORANGE)
    # the chimney hat: brick courses, a cap on top, smoke
    brick, mortar = (176, 74, 52), (214, 196, 170)
    f.box(4, 1, 11, 3, (120, 64, 48), OUTLINE)  # brim
    f.box(5, -8, 10, 0, brick, OUTLINE)
    for j, y in enumerate(range(-7, 0, 2)):
        f.line(6, y, 9, y, mortar)
        f.pt(7 + (j % 2), y + 1, mortar)
    f.box(4, -10, 11, -9, (110, 104, 100), OUTLINE)  # chimney cap
    smoke = [(7, -11), (8, -12), (8, -13), (9, -14), (10, -14), (10, -15), (11, -16), (6, -12)]
    for i, (sx, sy) in enumerate(smoke):
        f.pt(sx, sy, (150, 146, 150) if i % 2 else (190, 186, 190))
    f.pt(6, -11, FIRE_ORANGE)  # an ember in the smoke
    return f.img


OPTIONS = [
    (option_a, "A  FLAME HAIR",
     "Hair styled and dyed into a tall\nflame, red to yellow. Baggy orange\ntracksuit with yellow dots, a\nlighter on the chain, small green\nshades, flame tattoo on one arm."),
    (option_b, "B  CANDLE HAT",
     "A lit wax candle worn as a hat,\ndripping onto a rust brim. Cream\npuffer vest with red dots over a\nrust hoodie, soot under one eye,\na match tattooed on the neck."),
    (option_c, "C  CHIMNEY HAT",
     "A brick chimney stovepipe hat\nwith smoke coming out. Khaki\ntracksuit with ember dots, flame\ntattoos on both arms, rope chain\nwith a glowing coal, oven mitts."),
]


# ---------- fire-ring diagrams ----------

def fireball(d, cx, cy, r=6):
    d.ellipse((cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2), fill=FIRE_RED + (200,))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=FIRE_ORANGE)
    d.ellipse((cx - r // 2 - 1, cy - r // 2 - 1, cx + r // 2, cy + r // 2), fill=FIRE_YELLOW)
    d.point((cx - 1, cy - 1), fill=FIRE_CORE)


def orbit_arrow(d, cx, cy, r, start_deg, clockwise, color):
    """An arc of 40 degrees with an arrowhead showing which way the ring turns."""
    sweep = 40
    a0, a1 = (start_deg, start_deg + sweep) if clockwise else (start_deg - sweep, start_deg)
    d.arc((cx - r, cy - r, cx + r, cy + r), a0, a1, fill=color, width=2)
    tip = math.radians(a1 if clockwise else a0)
    tx, ty = cx + r * math.cos(tip), cy + r * math.sin(tip)
    # tangent direction (PIL angles grow clockwise on screen)
    sgn = 1 if clockwise else -1
    dx, dy = -math.sin(tip) * sgn, math.cos(tip) * sgn
    nx, ny = -dy, dx
    d.polygon([(tx + dx * 7, ty + dy * 7), (tx + nx * 5, ty + ny * 5), (tx - nx * 5, ty - ny * 5)], fill=color)


def yard(size):
    """Sandy yard ground with a few flagstones, seen from above."""
    img = Image.new("RGBA", (size, size), SAND + (255,))
    d = ImageDraw.Draw(img)
    for i in range(0, size, 24):
        for j in range(0, size, 24):
            if (i // 24 * 7 + j // 24 * 3) % 5 == 0:
                d.rectangle((i + 3, j + 3, i + 18, j + 14), fill=SAND_DARK)
    for k in range(0, size, 11):
        d.point(((k * 37) % size, (k * 53) % size), fill=STONE)
    return img


def scale_bar(d, x, y, px, label, scale):
    d.line((x, y, x + px * scale, y), fill=WHITE, width=1)
    d.line((x, y - 3, x, y + 3), fill=WHITE)
    d.line((x + px * scale, y - 3, x + px * scale, y + 3), fill=WHITE)
    d.text((x + 4, y - 14), label, font=FONT, fill=WHITE)


def diagram(kind, hero, size=260, scale=1.3):
    """One top-down panel; distances are game pixels times scale."""
    img = yard(size)
    over = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    cx, cy = size // 2, size // 2 + 4
    r40 = round(40 * scale)
    r90 = round(90 * scale)
    if kind == 1:
        d.ellipse((cx - r40, cy - r40, cx + r40, cy + r40), outline=(255, 230, 160, 150), width=1)
        for k in range(3):
            a = math.radians(-90 + k * 120)
            fireball(d, round(cx + r40 * math.cos(a)), round(cy + r40 * math.sin(a)))
        orbit_arrow(d, cx, cy, r40 + 12, -60, True, WHITE)
        d.line((cx, cy, cx + r40, cy), fill=WHITE)
        d.text((cx + 10, cy + 2), "40 px", font=FONT, fill=WHITE)
    elif kind == 2:
        # the warning glow on the ground first, then the fireballs swing out
        d.ellipse((cx - r90 - 9, cy - r90 - 9, cx + r90 + 9, cy + r90 + 9), fill=(230, 40, 30, 70))
        d.ellipse((cx - r90 + 9, cy - r90 + 9, cx + r90 - 9, cy + r90 - 9), fill=SAND + (0,))
        img.alpha_composite(over)
        over = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        d = ImageDraw.Draw(over)
        d.ellipse((cx - r90, cy - r90, cx + r90, cy + r90), outline=(255, 90, 60, 230), width=2)
        d.ellipse((cx - r40, cy - r40, cx + r40, cy + r40), outline=(255, 230, 160, 110), width=1)
        for k in range(3):
            a = math.radians(-90 + k * 120)
            x0, y0 = cx + r40 * math.cos(a), cy + r40 * math.sin(a)
            x1, y1 = cx + (r90 - 2) * math.cos(a), cy + (r90 - 2) * math.sin(a)
            for t in (0.0, 0.33, 0.66):  # faded trail of the swell
                px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                d.ellipse((px - 3, py - 3, px + 3, py + 3), fill=FIRE_ORANGE + (90,))
            fireball(d, round(x1), round(y1))
        d.line((cx, cy, cx - r90, cy), fill=WHITE)
        d.text((cx - r90 + 6, cy + 2), "90 px", font=FONT, fill=WHITE)
    else:
        r_in, r_out = r40, round(70 * scale)
        d.ellipse((cx - r_in, cy - r_in, cx + r_in, cy + r_in), outline=(255, 230, 160, 150), width=1)
        d.ellipse((cx - r_out, cy - r_out, cx + r_out, cy + r_out), outline=(140, 210, 255, 150), width=1)
        for k in range(3):
            a = math.radians(-90 + k * 120)
            fireball(d, round(cx + r_in * math.cos(a)), round(cy + r_in * math.sin(a)))
        for k in range(5):
            a = math.radians(-54 + k * 72)
            fireball(d, round(cx + r_out * math.cos(a)), round(cy + r_out * math.sin(a)), r=5)
        orbit_arrow(d, cx, cy, r_in + 11, 20, True, WHITE)
        orbit_arrow(d, cx, cy, r_out + 12, 200, False, (140, 210, 255))
        # his health bar, under half
        hy = cy + 14
        d.rectangle((cx - 16, hy, cx + 16, hy + 4), fill=(30, 26, 40), outline=WHITE)
        d.rectangle((cx - 15, hy + 1, cx - 3, hy + 3), fill=(220, 60, 50))
        d.line((cx, hy - 1, cx, hy + 5), fill=YELLOW)
    img.alpha_composite(over)
    # game-size sprite, feet just below the centre of the rings
    img.alpha_composite(hero, (cx - W // 2, cy - H + 8))
    if kind != 2:
        scale_bar(ImageDraw.Draw(img), 10, size - 12, 40, "40 px", scale)
    return img


DIAGRAMS = [
    (1, "1  THREE FIREBALLS",
     "Three fireballs circle him at about\n40 px, turning clockwise. Touching\none burns; they block arrows."),
    (2, "2  THE RING SWELLS",
     "The ground glows red first (the\nwarning), then the ring swells out\nto about 90 px and pulls back in."),
    (3, "3  BELOW HALF HEALTH",
     "A second, wider ring of five turns\nthe other way (blue arrow). The\ngaps line up only now and then."),
]


def tag(d, x, y, text):
    d.rectangle((x, y, x + int(d.textlength(text, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=INK)


def build():
    scale = 5
    cell_w = 380
    top = 46
    fig_h = H * scale
    caption_y = top + 18 + fig_h + 10
    diag_top = caption_y + 44
    diag_size = 260
    sheet_w = 14 + cell_w * 3
    sheet_h = diag_top + 18 + diag_size + 64
    sheet = Image.new("RGBA", (sheet_w, sheet_h), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "FIRE RING HACKER - Julius's man, fights the player alone in the palace-gate yard of Pajser"
           " (Ambar). Three options to pick from.", font=FONT, fill=CREAM)
    d.text((14, 24), "Rapper fashion, a little wonky, dots on every outfit. No weapon: the rings of fire are"
           " his attack. Shown at 5x with the game-size sprite (16x24 body, 24x36 with hat) beside.",
           font=FONT, fill=CREAM)
    for i, (draw, name, note) in enumerate(OPTIONS):
        x = 14 + i * cell_w
        img = draw()
        big = img.resize((W * scale, fig_h), Image.NEAREST)
        tag(d, x, top, name)
        d.rectangle((x, top + 18, x + big.width, top + 18 + fig_h), fill=PANEL)
        sheet.alpha_composite(big, (x, top + 18))
        d.text((x + big.width + 10, top + 30), note, font=FONT, fill=CREAM)
        sheet.alpha_composite(img, (x + big.width + 12, top + 18 + fig_h - H))
        d.text((x + big.width + 10 + W + 8, top + 18 + fig_h - 12), "game size", font=FONT, fill=(170, 160, 190))
        # the empty caption line
        d.text((x, caption_y), "Caption:", font=FONT, fill=(170, 160, 190))
        d.line((x + 52, caption_y + 11, x + cell_w - 30, caption_y + 11), fill=(110, 100, 130))
    d.line((14, diag_top - 14, sheet_w - 14, diag_top - 14), fill=(80, 72, 104))
    hero = option_a()
    d.text((14, diag_top - 8), "Fire-ring attacks, seen from above (option A at game size as stand-in;"
           " distances in game pixels)", font=FONT, fill=CREAM)
    for i, (kind, name, note) in enumerate(DIAGRAMS):
        x = 14 + i * cell_w
        tag(d, x, diag_top + 6, name)
    for i, (kind, name, note) in enumerate(DIAGRAMS):
        x = 14 + i * cell_w
        panel = diagram(kind, hero, diag_size)
        sheet.alpha_composite(panel, (x, diag_top + 22))
        d.rectangle((x, diag_top + 22, x + diag_size - 1, diag_top + 22 + diag_size - 1), outline=INK)
        d.text((x, diag_top + 28 + diag_size), note, font=FONT, fill=CREAM)
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
