#!/usr/bin/python3
"""Concept sheet for Gregorio's moves in the fight on the volcano top (the Oath Terrace,
art/concepts/ky_summit_concept.png). Nothing here is built into the game; it only writes

    art/concepts/gregorio_summit_kit_concept.png

What the user decided (2026-11-29): before the fight Gregorio holds Olgra with a Ground Trap
from one of his items; the MC, Donat and Opto fight Štipki, Bojko and Malko team against team
(no switching between fights); Gregorio then fights the MC alone; the KUD surrender; soldiers
come up for the children and the Needle bombs them and fights the escort ships that came to
support Gregorio. Breecian glitching is red and white (the MC's is blue and yellow). The sheet
shows a proposal for each stage, with three choices for the item that holds Olgra.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets/art"
OUT = ROOT / "art/concepts/gregorio_summit_kit_concept.png"

W, H = 1280, 880
BG = (24, 20, 30)
PANEL = (52, 44, 46)
GROUND = (74, 62, 58)
GROUND_D = (60, 50, 48)
INK = (238, 228, 210)
MUTED = (170, 160, 150)
TITLE = (255, 214, 120)
RED = (255, 58, 46)
WHITE = (255, 244, 230)
LAVA = (255, 120, 30)
LAVA_D = (190, 60, 20)
GOLD = (255, 205, 70)
VIOLET = (120, 40, 160)
BLUE = (74, 140, 255)
YELLOW = (255, 210, 60)

random.seed(7)


def font(size):
    for name in ["DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"]:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


F_TITLE = font(20)
F_HEAD = font(14)
F_TEXT = font(11)


def sprite(name, scale=3, flip=False):
    im = Image.open(ART / (name + ".png")).convert("RGBA")
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def paste(sheet, name, x, y, scale=3, flip=False, alpha=None):
    """Pastes a sprite with its feet at (x, y)."""
    im = sprite(name, scale, flip)
    if alpha is not None:
        a = im.getchannel("A").point(lambda v: int(v * alpha))
        im.putalpha(a)
    sheet.alpha_composite(im, (int(x - im.width / 2), int(y - im.height)))


def wrap(draw, text, x, y, width, fnt=F_TEXT, fill=INK, gap=3):
    words = text.split()
    line = ""
    for word in words:
        trial = (line + " " + word).strip()
        if draw.textlength(trial, font=fnt) > width and line:
            draw.text((x, y), line, font=fnt, fill=fill)
            y += fnt.size + gap
            line = word
        else:
            line = trial
    if line:
        draw.text((x, y), line, font=fnt, fill=fill)
        y += fnt.size + gap
    return y


def sparks(draw, cx, cy, rx, ry, n, colors):
    for _ in range(n):
        a = random.random() * math.tau
        r = math.sqrt(random.random())
        x = cx + math.cos(a) * rx * r
        y = cy + math.sin(a) * ry * r
        draw.rectangle([x, y, x + random.choice([4, 6, 8]), y + 3], fill=random.choice(colors))


def panel(sheet, draw, x, y, w, h, title, text, scene):
    draw.rectangle([x, y, x + w, y + h], fill=PANEL, outline=(90, 78, 80))
    draw.text((x + 10, y + 8), title, font=F_HEAD, fill=TITLE)
    ground_top = y + 30
    ground_bottom = y + 30 + 150
    draw.rectangle([x + 8, ground_top, x + w - 8, ground_bottom], fill=GROUND)
    for k in range(0, w - 16, 24):
        draw.line([x + 8 + k, ground_top, x + 8 + k, ground_bottom], fill=GROUND_D)
    scene(sheet, draw, x + 8, ground_top, w - 16, 150)
    wrap(draw, text, x + 10, ground_bottom + 8, w - 20)


# ---- the scenes, each in a box (x, y, w, h) ----

def olgra_held(option):
    def scene(sheet, draw, x, y, w, h):
        cx, cy = x + w // 2, y + 110
        draw.ellipse([cx - 46, cy - 18, cx + 46, cy + 18], fill=(110, 40, 40))
        sparks(draw, cx, cy, 46, 18, 40, [RED, RED, WHITE])
        if option == "A":
            # a gold seal stamped into the ground
            draw.ellipse([cx - 14, cy - 6, cx + 14, cy + 6], fill=GOLD, outline=(150, 110, 30))
            draw.text((cx - 4, cy - 6), "G", font=F_TEXT, fill=(120, 80, 20))
        elif option == "B":
            # four brass stakes round her, red lines between them
            pts = [(cx - 34, cy - 10), (cx + 34, cy - 10), (cx + 34, cy + 12), (cx - 34, cy + 12)]
            for i, p in enumerate(pts):
                q = pts[(i + 1) % 4]
                draw.line([p, q], fill=RED, width=2)
            for p in pts:
                draw.rectangle([p[0] - 2, p[1] - 14, p[0] + 2, p[1]], fill=GOLD)
        else:
            # the Glitching Rod planted beside her
            draw.line([cx + 30, cy - 50, cx + 30, cy + 4], fill=(40, 30, 30), width=4)
            draw.ellipse([cx + 23, cy - 60, cx + 37, cy - 46], fill=RED, outline=WHITE)
        paste(sheet, "phoenix/olgra", cx, cy + 4, 3, alpha=0.75)
        for dx in (-3, 3):
            paste(sheet, "phoenix/olgra", cx + dx, cy + 4, 3, alpha=0.18)
        paste(sheet, "phoenix/gregorio", x + 40, y + 120, 3)
    return scene


def team_fight(sheet, draw, x, y, w, h):
    # Ours on the left facing right, the KUD on the right facing left, one pair per line.
    for i, (ours, theirs, scale) in enumerate([("player_armor", "phoenix/bojko", 3), ("smokva/donat", "phoenix/malko", 2), ("skamp/opto", "phoenix/stipki", 3)]):
        py = y + 62 + i * 42
        paste(sheet, ours, x + 40 + i * 14, py, scale if ours != "smokva/donat" else 2)
        paste(sheet, theirs, x + 150 + i * 14, py, 2, flip=True)
        draw.line([x + 64 + i * 14, py - 16, x + 128 + i * 14, py - 16], fill=RED, width=1)
    paste(sheet, "phoenix/gregorio", x + w - 34, y + 70, 2)
    draw.text((x + w - 86, y + 76), "on the pulpit", font=F_TEXT, fill=MUTED)


def halberd(sheet, draw, x, y, w, h):
    gx, gy = x + 70, y + 110
    draw.pieslice([gx - 70, gy - 60, gx + 70, gy + 40], -60, 60, fill=(120, 50, 50))
    draw.line([gx + 10, gy - 20, gx + w - 60, gy - 20], fill=(200, 200, 210), width=3)
    draw.polygon([(gx + w - 60, gy - 28), (gx + w - 40, gy - 20), (gx + w - 60, gy - 12)], fill=(220, 220, 230))
    draw.line([gx + 10, gy - 10, gx + w - 40, gy - 10], fill=RED, width=1)
    paste(sheet, "phoenix/gregorio", gx, gy, 3)
    paste(sheet, "player_armor", x + w - 30, gy, 3, flip=True)


def boots(sheet, draw, x, y, w, h):
    sx, sy = x + 50, y + 120
    ex, ey = x + w - 70, y + 120
    for k in range(10):
        t = k / 9
        px = sx + (ex - sx) * t
        py = sy - math.sin(t * math.pi) * 80
        draw.ellipse([px - 2, py - 2, px + 2, py + 2], fill=GOLD)
    draw.ellipse([ex - 40, ey - 12, ex + 40, ey + 14], outline=RED, width=2)
    paste(sheet, "phoenix/gregorio", (sx + ex) / 2, sy - 36, 3)
    draw.ellipse([(sx + ex) / 2 - 16, sy - 6, (sx + ex) / 2 + 16, sy + 4], fill=(40, 34, 34))
    paste(sheet, "player_armor", ex + 10, ey, 3)


def ground_moves(sheet, draw, x, y, w, h):
    gx, gy = x + 40, y + 120
    for k in range(12):
        px = gx + 30 + k * 16
        sparks(draw, px, gy - 4, 8, 6, 3, [RED, RED, WHITE])
    draw.rectangle([x + w - 80, gy - 46, x + w - 40, gy - 6], fill=(120, 96, 80), outline=(50, 40, 34))
    sparks(draw, x + w - 60, gy - 2, 26, 6, 14, [RED, WHITE])
    paste(sheet, "phoenix/gregorio", gx, gy, 3)
    paste(sheet, "player_armor", x + w - 110, gy, 3, flip=True)


def armor(sheet, draw, x, y, w, h):
    gx, gy = x + 90, y + 120
    paste(sheet, "phoenix/gregorio", gx, gy, 4)
    for k, (dx, dy) in enumerate([(-14, -100), (8, -96), (-10, -72), (10, -70)]):
        draw.rectangle([gx + dx, gy + dy, gx + dx + 12, gy + dy + 10], outline=GOLD, width=2)
    for k in range(5):
        draw.line([gx + 40 + k * 6, gy - 60 - k * 8, gx + 56 + k * 8, gy - 70 - k * 8], fill=(210, 210, 220), width=1)
    draw.polygon([(x + w - 70, gy - 24), (x + w - 58, gy - 30), (x + w - 52, gy - 18), (x + w - 64, gy - 14)], fill=GOLD)
    draw.text((x + w - 86, gy - 4), "a plate cracks off", font=F_TEXT, fill=GOLD)
    paste(sheet, "player_armor", x + w - 120, gy, 3, flip=True)


def rod_flood(sheet, draw, x, y, w, h):
    draw.rectangle([x, y + 100, x + w, y + h], fill=LAVA_D)
    for k in range(18):
        px = x + random.randint(0, w - 10)
        py = y + 104 + random.randint(0, 40)
        draw.rectangle([px, py, px + 10, py + 4], fill=LAVA)
    draw.rectangle([x + 60, y + 50, x + 140, y + 100], fill=(70, 50, 50))
    draw.line([x + 100, y + 20, x + 100, y + 70], fill=(30, 24, 24), width=4)
    draw.ellipse([x + 93, y + 12, x + 107, y + 26], fill=RED, outline=WHITE)
    paste(sheet, "phoenix/gregorio", x + 125, y + 70, 3)
    paste(sheet, "player_armor", x + w - 60, y + 96, 3, flip=True)
    draw.text((x + w - 150, y + 6), "lava fills the Oath Ring", font=F_TEXT, fill=LAVA)


def fireballs(sheet, draw, x, y, w, h):
    gx, gy = x + 50, y + 120
    paste(sheet, "phoenix/gregorio", gx, gy, 3)
    for k in range(3):
        tx = x + 140 + k * 70
        ty = y + 120 - (k % 2) * 30
        draw.line([gx + 20, gy - 60, tx, ty - 6], fill=(255, 160, 60), width=1)
        draw.ellipse([tx - 18, ty - 8, tx + 18, ty + 8], fill=(150, 60, 20))
        draw.ellipse([tx - 8, ty - 14, tx + 8, ty + 2], fill=LAVA, outline=GOLD)
    paste(sheet, "player_armor", x + w - 30, gy, 3, flip=True)


def banishing(sheet, draw, x, y, w, h):
    gx, gy = x + 90, y + 120
    draw.pieslice([gx - 80, gy - 80, gx + 80, gy + 40], -70, 70, fill=(60, 20, 70))
    draw.arc([gx - 80, gy - 80, gx + 80, gy + 40], -70, 70, fill=VIOLET, width=4)
    draw.line([gx + 10, gy - 40, gx + 60, gy - 90], fill=(20, 10, 24), width=5)
    draw.line([gx + 10, gy - 40, gx + 60, gy - 90], fill=VIOLET, width=1)
    paste(sheet, "phoenix/gregorio", gx, gy, 3)
    paste(sheet, "player_armor", x + w - 50, gy, 3, flip=True)
    draw.text((x + w - 140, y + 6), "long wind-up: dodge it", font=F_TEXT, fill=(200, 150, 230))


def needle_escape(sheet, draw, x, y, w, h):
    needle = sprite("phoenix/needle", 1)
    sheet.alpha_composite(needle, (x + 20, y + 4))
    for k in range(3):
        bx = x + 90 + k * 50
        draw.line([bx, y + 40, bx + 10, y + 110], fill=(255, 200, 120), width=1)
        draw.ellipse([bx - 6, y + 104, bx + 26, y + 124], fill=LAVA, outline=GOLD)
    for k in range(4):
        paste(sheet, "phoenix/soldier_cossack" if k % 2 else "phoenix/soldier_chokha", x + 100 + k * 40, y + 140, 2)
    draw.polygon([(x + w - 70, y + 20), (x + w - 30, y + 30), (x + w - 70, y + 40)], fill=(160, 60, 50))
    draw.polygon([(x + w - 90, y + 50), (x + w - 50, y + 60), (x + w - 90, y + 70)], fill=(160, 60, 50))
    draw.text((x + w - 120, y + 76), "escorts", font=F_TEXT, fill=MUTED)
    paste(sheet, "phoenix/lenovijan_sister", x + 30, y + 146, 2)


def main():
    sheet = Image.new("RGBA", (W, H), BG)
    draw = ImageDraw.Draw(sheet)
    draw.text((20, 14), "GREGORIO ON THE OATH TERRACE: what he fights with, stage by stage (concept, proposal)", font=F_TITLE, fill=TITLE)
    draw.text((20, 40), "Breecian glitching in red and white. Decided: Olgra held by a Ground Trap from an item; MC, Donat, Opto vs Štipki, Bojko, Malko; then Gregorio vs the MC alone; the KUD surrender; the Needle comes in.", font=F_TEXT, fill=MUTED)

    cols = 4
    pw, ph = 300, 270
    gap = 12
    top = 74

    def at(col, row):
        return 20 + col * (pw + gap), top + row * (ph + 14)

    rows = [
        ("BEFORE THE FIGHT: how Olgra is held", [
            ("A  The Oath Seal", "A gold seal with his face, from the Bottomless Pocket. Stamped into the ground at her feet: a red Ground Trap that does not run out while the seal is there.", olgra_held("A")),
            ("B  Brass Stakes", "Four stakes thrown round her; red lines join them and the ground inside holds. Pulled out one by one in stage 3 to free her.", olgra_held("B")),
            ("C  The Glitching Rod", "He plants the Rod beside her and the ground holds; he takes it back in stage 2 to wake the volcano, which frees her for stage 3.", olgra_held("C")),
            ("STAGE 1a  Team against team", "MC, Donat and Opto against Bojko, Malko and Štipki on the Oath Ring. No switching. Each KUD fighter who loses surrenders. Gregorio watches from the pulpit.", team_fight),
        ]),
        ("STAGE 1b  Gregorio against the MC", [
            ("Halberd: sweep and thrust", "A wide sweep in front of him, and the thrust: the halberd extends far along a thin red line, after a short draw-back.", halberd),
            ("Golden Boots", "He rises out of reach, flies to the MC's side and slams down: everyone near the landing is hit. No hit lands on him in the air.", boots),
            ("Glitching III in red", "Ground Wave along a line through the floor, and Ground Wall to cut the MC off. The same moves as the MC's, in Breecia's colours.", ground_moves),
            ("Kizaru armor prototype (option)", "Worn under his coat: most blows turn off it except in his openings, like Dvornik's plate, and it cracks off at each quarter. Keep for later, or use here?", armor),
        ]),
        ("STAGE 2 (below half)  and  STAGE 3", [
            ("Glitching Rod into the pulpit", "Below half health he drives the Rod into the pulpit: the volcano wakes, the lava fills the Oath Ring and the fight moves up onto the tiers.", rod_flood),
            ("Fireball rod", "In stage 2: three fireballs lobbed at marked spots; each leaves a burning patch for a few seconds, so the tiers get smaller.", fireballs),
            ("Banishing sword (stage 3)", "His last weapon: a long, clearly shown wind-up, and a hit erases whoever it lands on (the MC: the fight is lost). Every swing has to be dodged.", banishing),
            ("The Needle comes in", "Soldiers come up the Oath Stair for the children; the Needle bombs them, and fights the escort ships that came to support Gregorio.", needle_escape),
        ]),
    ]
    for r, (heading, panels) in enumerate(rows):
        for c, (title, text, scene) in enumerate(panels):
            x, y = at(c, r)
            panel(sheet, draw, x, y + 4, pw, ph - 18, title, text, scene)
        draw.text((at(0, r)[0], at(0, r)[1] - 12), heading, font=F_TEXT, fill=TITLE)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
