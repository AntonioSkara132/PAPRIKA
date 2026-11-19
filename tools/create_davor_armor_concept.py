#!/usr/bin/python3
"""Concept: after the Kizaru fight the MC gives Davor gold armor, worn over his clothes.

Gold pauldrons, an engraved breastplate with a blue gem, a belt with a buckle, gold
tassets over the top of his trousers, knee cops, shin plates and gold boots. His beard,
hair, bow and trousers stay visible. Writes art/concepts/davor_armor_concept.png and the
game sprite assets/art/engineeria/davor_armored.png.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/art/engineeria/davor.png"
OUT = ROOT / "art/concepts/davor_armor_concept.png"
SPRITE_OUT = ROOT / "assets/art/engineeria/davor_armored.png"

GOLD = (236, 190, 70, 255)
LIGHT = (255, 232, 140, 255)
SHINE = (255, 250, 220, 255)
DARK = (176, 124, 40, 255)
DEEP = (120, 80, 30, 255)
GEM = (78, 131, 207, 255)
INK = (28, 23, 48, 255)
YELLOW = (246, 200, 64)
WHITE = (255, 255, 255)
BG = (22, 20, 36, 255)


# On the 20x28 canvas Davor's own sprite sits one pixel right and one down.
LEGS = ((7, 8, 9, 6), (11, 12, 13, 14))  # outer, middle, inner columns and the toe column


# Dvornik's palette (assets/art/dvornik/dvornik.png): ink outline, base gold,
# a light band on the left of each plate, a shadow band on the right, white trim.
INKP = (28, 23, 48, 255)
DV_GOLD = (246, 200, 64, 255)
DV_LIGHT = (255, 226, 120, 255)
DV_SHINE = (255, 250, 222, 255)
DV_SHADOW = (178, 128, 34, 255)
DV_TRIM = (246, 244, 236, 255)


def armored(base):
    """Davor in gold armor on a 20x28 canvas, at the game's normal pixel size,
    in Dvornik's style: ink-outlined plates lit from the left, white trim."""
    im = Image.new("RGBA", (20, 28), (0, 0, 0, 0))
    im.alpha_composite(base, (1, 1))
    px = im.load()
    A, F, E, H, G, D = INKP, DV_GOLD, DV_LIGHT, DV_SHINE, DV_SHADOW, DV_TRIM

    def row(y, x0, colours):
        for i, c in enumerate(colours):
            px[x0 + i, y] = c

    # Pauldrons: ink rim, lit edge, shadow edge, one pixel past each shoulder.
    for x0 in (3, 13):
        row(12, x0 + 1, [A, A, A])
        row(13, x0, [A, H, E, G])
        row(14, x0, [A, E, F, G])
    # Breastplate: gold plates with a
    # centre seam (light then shadow, as on Dvornik), ink sides.
    row(15, 6, [A, H, E, F, F, F, G, A])
    row(16, 6, [A, H, F, E, G, F, G, A])
    row(17, 6, [A, E, F, E, G, F, G, A])
    row(18, 6, [A, E, F, E, G, F, G, A])
    # Belt: white trim, as on Dvornik, with a gold buckle.
    row(19, 6, [A, D, D, E, H, D, D, A])
    # Legs, each outlined on its own: tasset, knee cop, shin, boot, ink sole.
    for a_, m, b_, toe in LEGS:
        row(20, a_, [E, F, G])
        px[a_, 21], px[m, 21], px[b_, 21] = E, H, G
        px[a_, 22], px[m, 22], px[b_, 22] = A, F, A
        # Boots like Dvornik's: a wide gold block, ink cuff on top, a white and
        # light highlight, and an ink sole under the whole foot.
        foot = sorted((a_, m, b_, toe))
        for x in foot:
            px[x, 23] = A
        px[foot[0], 24], px[foot[1], 24], px[foot[2], 24], px[foot[3], 24] = (
            (F, H, E, F) if toe < a_ else (F, E, H, F))
        for x in foot:
            px[x, 25] = F
        px[foot[0], 25] = A if toe < a_ else F
        px[foot[3], 25] = A if toe > a_ else F
        for x in range(foot[0], foot[3] + 1):
            px[x, 26] = A
    return im


def big(img, s):
    return img.resize((img.width * s, img.height * s), Image.NEAREST)


def sparkle(d, x, y, r=4, c=SHINE):
    d.line((x - r, y, x + r, y), fill=c)
    d.line((x, y - r, x, y + r), fill=c)


def ground(w, h):
    img = Image.open(ROOT / "assets/art/smokva/outside.png").convert("RGBA")
    return img.crop((260, 150, 260 + w, 150 + h))


def panel(w, h):
    f = ground(w // 4, h // 4)
    f = big(f, 4)
    shade = Image.new("RGBA", f.size, (10, 8, 20, 110))
    f.alpha_composite(shade)
    return f


def callout(d, tx, ty, px_, py_, text):
    d.line((tx, ty + 6, px_, py_), fill=YELLOW)
    d.ellipse((px_ - 2, py_ - 2, px_ + 2, py_ + 2), fill=YELLOW)
    w = int(d.textlength(text))
    d.rectangle((tx - 3, ty - 2, tx + w + 3, ty + 12), fill=YELLOW, outline=INK)
    d.text((tx, ty), text, fill=INK)


def main():
    base = Image.open(SRC).convert("RGBA")
    arm = armored(base)
    arm.save(SPRITE_OUT)
    mc = Image.open(ROOT / "assets/art/player_blue.png").convert("RGBA")

    W, H = 980, 520
    sheet = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((16, 10), "DAVOR'S GOLD ARMOR", fill=YELLOW)
    d.text((16, 26), "After the Kizaru fight the MC gives Davor the gold armor from the Kizaru armoury. He wears it over his own clothes.", fill=WHITE)

    # Panel 1: the gift.
    p = panel(300, 300)
    pd = ImageDraw.Draw(p)
    p.alpha_composite(big(mc, 5), (40, 120))
    p.alpha_composite(big(base, 5), (190, 110))
    # The folded armor held out between them: breastplate on top of boots.
    pd.rectangle((128, 176, 168, 196), fill=GOLD, outline=INK)
    pd.rectangle((132, 178, 164, 182), fill=LIGHT)
    pd.rectangle((128, 198, 146, 208), fill=DARK, outline=INK)
    pd.rectangle((150, 198, 168, 208), fill=DARK, outline=INK)
    for sx, sy in ((124, 168), (172, 172), (148, 160)):
        sparkle(pd, sx, sy)
    pd.rectangle((10, 10, 290, 50), fill=(255, 255, 255, 235), outline=INK)
    pd.text((18, 16), "MC: You leapt that hole for all of us.", fill=INK)
    pd.text((18, 30), "This one's yours, Davor.", fill=INK)
    sheet.alpha_composite(p, (16, 56))
    d.text((16, 362), "1. The MC hands over the armor.", fill=WHITE)

    # Panel 2: putting it on, with the old sprite and a glow ring.
    p = panel(300, 300)
    pd = ImageDraw.Draw(p)
    pd.ellipse((90, 90, 210, 260), outline=(255, 220, 120, 160), width=3)
    p.alpha_composite(big(base, 5), (105, 110))
    p.alpha_composite(big(arm.crop((0, 12, 20, 28)), 5), (100, 105 + 12 * 5))
    for sx, sy in ((100, 180), (200, 200), (150, 270), (95, 240), (205, 150)):
        sparkle(pd, sx, sy, 5)
    pd.rectangle((10, 10, 290, 50), fill=(255, 255, 255, 235), outline=INK)
    pd.text((18, 16), "Davor: Heavier than a plank.", fill=INK)
    pd.text((18, 30), "...I'll get used to it.", fill=INK)
    sheet.alpha_composite(p, (336, 56))
    d.text((336, 362), "2. Davor buckles it on over his clothes.", fill=WHITE)

    # Panel 3: the finished look, large, with callouts.
    S = 10
    fig = big(arm, S)
    fx, fy = 700, 50
    sheet.alpha_composite(fig, (fx, fy))
    callout(d, 610, 120, fx + 5 * S + 5, fy + 13 * S + 5, "pauldrons")
    callout(d, 610, 170, fx + 10 * S, fy + 16 * S + 5, "breastplate, blue gem")
    callout(d, 610, 220, fx + 10 * S, fy + 19 * S + 5, "belt and buckle")
    callout(d, 610, 250, fx + 7 * S + 5, fy + 20 * S + 5, "tassets")
    callout(d, 610, 280, fx + 8 * S + 5, fy + 21 * S + 5, "knee cops, shin plates")
    callout(d, 610, 310, fx + 14 * S + 5, fy + 24 * S + 5, "gold boots")
    d.text((910, 130), "beard, hair,", fill=WHITE)
    d.text((910, 144), "bow and", fill=WHITE)
    d.text((910, 158), "trousers stay", fill=WHITE)
    d.text((910, 172), "his own", fill=WHITE)
    d.text((660, 362), "3. Davor's new look.", fill=WHITE)

    # Bottom row: in-game size comparison.
    d.text((16, 392), "In game (2x):", fill=YELLOW)
    for i, (img, label) in enumerate(((base, "before"), (arm, "after"))):
        x = 20 + i * 80
        sheet.alpha_composite(big(img, 2), (x, 410))
        d.text((x + 2, 466), label, fill=WHITE)
    d.text((300, 410), "Story: the armor comes from the Kizaru armoury, the cage Donat dashed into.", fill=WHITE)
    d.text((300, 428), "Davor is the one who opened the bridge by leaping the hole, so the MC gives it to him.", fill=WHITE)
    d.text((300, 446), "Fight effect still to decide: more armor, more health, or both.", fill=WHITE)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
