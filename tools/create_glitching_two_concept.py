#!/usr/bin/python3
"""Concept sheet: Glitching II, the MC's second level of glitch moves.

Glitching has two basics: multiplying objects or motions, and glitching your own body so
things pass through it. Glitching I (Donat on the Lasta) gives Evade (C) and Combo (X).
Glitching II gives one move from each basic, picked by the user on 2026-11-11:

- Repeat (Z), from multiplying motions: right after an attack, a cyan copy of the MC stays
  where the attack was made and does the same attack again a moment later. The MC is free to
  step away; the copy's blow lands anyway.
- Phase Strike (G), from glitching the body: the MC's next blow glitches through armor and
  shields and lands in full. Against Dvornik it ignores the plate that otherwise turns four
  fifths of every blow outside his openings.

Glitching III (ground glitching: stuck in the ground, ground waves, walls) is kept for later.
Deterministic. Writes art/concepts/glitching_two_concept.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw

import create_dvornik_concept as dc
from create_skamp_cast_concept import place, sprite, over, WHITE
from create_otpornik_ship_art import FONT

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/glitching_two_concept.png"

BG = (22, 20, 36, 255)
YELLOW = (246, 200, 64)
INK = (28, 23, 48)
CYAN = (90, 230, 240)
GOLD = (246, 200, 64)
RED = (255, 70, 70)

FRAME_W, FRAME_H = 240, 150


def yard():
    img = Image.open(ROOT / "assets/art/smokva/outside.png").convert("RGBA")
    return img.crop((260, 150, 260 + FRAME_W, 150 + FRAME_H))


def mc():
    return sprite("assets/art/player_blue.png")


def glitched(img, shift=2):
    """A cyan, see-through copy of a sprite with its rows jittered sideways."""
    src = img.convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for y in range(src.height):
        dx = (shift if (y // 2) % 3 == 0 else -shift if (y // 2) % 3 == 1 else 0)
        for x in range(src.width):
            a = src.getpixel((x, y))[3]
            if a and 0 <= x + dx < src.width:
                out.putpixel((x + dx, y), CYAN + (150,))
    return out


def slash(d, x, y, colour, width=2, flip=False):
    s = -1 if flip else 1
    d.arc((x - 14, y - 14, x + 14, y + 14), 300 if not flip else 120, 60 if not flip else 240, fill=colour, width=width)
    d.line((x + 6 * s, y - 12, x + 12 * s, y - 4), fill=colour)


def number(d, x, y, text, colour):
    d.text((x, y), text, font=FONT, fill=INK)
    d.text((x - 1, y - 1), text, font=FONT, fill=colour)


def label(d, x, y, text):
    d.rectangle((x, y, x + int(d.textlength(text, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), text, font=FONT, fill=INK)


def wrap(d, text, width):
    lines, cur = [], ""
    for word in text.split():
        test = (cur + " " + word).strip()
        if d.textlength(test, font=FONT) > width and cur:
            lines.append(cur)
            cur = word
        else:
            cur = test
    return lines + [cur]


# ---------- Repeat ----------

def repeat_frames():
    frames = []
    dv = dc.dvornik_a()
    f = yard()
    place(f, dv, 150, 80)
    place(f, mc(), 122, 84)
    over(f, lambda d: slash(d, 136, 72, WHITE))
    frames.append((f, "1. The MC strikes Dvornik during an opening and presses Z."))

    f = yard()
    place(f, glitched(mc()), 122, 84)
    place(f, dv, 150, 80)
    place(f, mc(), 70, 100)
    over(f, lambda d: (d.line((115, 86, 78, 100), fill=CYAN), d.text((84, 76), "Z", font=FONT, fill=CYAN)))
    frames.append((f, "2. A cyan copy stays where the strike was made. The MC steps out of reach of the backhand."))

    f = yard()
    place(f, glitched(mc()), 122, 84)
    place(f, dv, 150, 80)
    place(f, mc(), 70, 100)

    def hit(d):
        slash(d, 136, 72, CYAN, 3)
        number(d, 150, 40, "-12", CYAN)
    over(f, hit)
    frames.append((f, "3. 0.5 s later the copy does the same strike again, and it lands even though the MC is away. Then the copy flickers out."))

    f = yard()
    place(f, dv, 170, 70)
    place(f, mc(), 60, 96)
    place(f, glitched(mc()), 60, 96)

    def arrow(d):
        d.line((70, 90, 160, 70), fill=WHITE)
        d.line((74, 96, 164, 76), fill=CYAN)
    over(f, arrow)
    frames.append((f, "With a bow the copy fires the same arrow again from the same spot, and it uses no second arrow from the pack."))
    return frames


# ---------- Phase Strike ----------

def phase_frames():
    frames = []
    dv = dc.dvornik_a()
    f = yard()
    place(f, dv, 150, 80)
    place(f, mc(), 122, 84)

    def guarded(d):
        slash(d, 136, 72, WHITE)
        d.ellipse((138, 56, 162, 82), outline=GOLD)
        number(d, 150, 40, "-3", GOLD)
    over(f, guarded)
    frames.append((f, "Without it: outside his openings his gold plate turns the blow, and only a fifth of it lands."))

    f = yard()
    place(f, dv, 150, 80)
    place(f, glitched(mc(), 1), 122, 84)
    place(f, mc(), 122, 84)
    over(f, lambda d: d.text((112, 52), "G", font=FONT, fill=CYAN))
    frames.append((f, "1. Press G: the MC's weapon flickers cyan. The next blow within 1.5 s is a Phase Strike."))

    f = yard()
    place(f, dv, 150, 80)
    place(f, mc(), 122, 84)

    def through(d):
        slash(d, 136, 72, CYAN, 3)
        for y in (64, 70, 76):
            d.line((150, y, 166, y + 2), fill=CYAN)
        number(d, 150, 40, "-15", CYAN)
    over(f, through)
    frames.append((f, "2. The blade glitches through the plate: no gold flash, the whole blow lands. It also goes through shields."))

    f = yard()
    place(f, dv, 150, 80)
    place(f, mc(), 122, 84)
    place(f, glitched(mc()), 122, 84)

    def both(d):
        slash(d, 136, 72, CYAN, 3)
        number(d, 146, 36, "-15", CYAN)
        number(d, 160, 50, "-15", CYAN)
    over(f, both)
    frames.append((f, "Together: a Phase Strike followed by Repeat. The copy repeats the phased blow too, so both go through the plate."))
    return frames


def build():
    rows = [("REPEAT (Z): MULTIPLYING A MOTION", repeat_frames()), ("PHASE STRIKE (G): GLITCHING THROUGH ARMOR", phase_frames())]
    scale = 1
    cell_w, cell_h = FRAME_W + 16, FRAME_H + 70
    sheet = Image.new("RGBA", (24 + 4 * cell_w, 70 + len(rows) * (cell_h + 24) + 40), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "GLITCHING II", font=FONT, fill=YELLOW)
    for i, line in enumerate(wrap(d, "Two new moves on the glitch meter, one from each basic of glitching: Repeat copies a motion, Phase Strike glitches the body through armor. Glitching I (Evade C, Combo X) stays. Ground glitching is Glitching III.", 4 * cell_w)):
        d.text((14, 24 + i * 12), line, font=FONT, fill=WHITE)
    y = 56
    for title, frames in rows:
        label(d, 14, y, title)
        for i, (img, text) in enumerate(frames):
            x = 14 + i * cell_w
            sheet.alpha_composite(img.resize((img.width * scale, img.height * scale), Image.NEAREST), (x, y + 18))
            for j, line in enumerate(wrap(d, text, FRAME_W)):
                d.text((x, y + 22 + FRAME_H + j * 12), line, font=FONT, fill=WHITE)
        y += cell_h + 24
    d.text((14, y), "Meter costs to tune in fights: Repeat 35, Phase Strike 40 (meter 100, refills 16/s). Keys Z and G are free.", font=FONT, fill=WHITE)
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
