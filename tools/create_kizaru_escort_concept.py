"""Concept sheet: Dvornik's escort ships in the Kizaru air battle over Smokva.

Before the Kizaru ship comes for the Lasta, a few small Republic escorts fight her. The sheet shows
three variants of the escort (top view, nose right, the view every ship battle uses, like
assets/art/ship_battle/), drawn at 3x with the battle size beside them, a size row against the
Lasta and the Kizaru ship, the escorts' one shared attack, and the proposed battle order.

The escorts are Republic ships, so navy and gold like the Kizaru ship (create_kizaru_ship_concept.py,
ship C), but plainer: painted navy hulls with gold trim instead of mirror-gold plating, and one bow
cannon each. No black.

Shared attack: chain shot. The bow cannon fires two iron balls joined by a chain. The pair spins as
it flies, so it sweeps a wide bar and is dodged by getting out of its lane, not by slipping between
shots. The Kizaru ship fires crossbow bolts, so this is different from all three of its attacks.

Deterministic: no randomness except seeded random.Random. Run with /usr/bin/python3.
Writes art/concepts/kizaru_escort_concept.png and the battle sprite (escort B, the cutter, the
user's pick) assets/art/ship_battle/kizaru_escort.png.
"""

from pathlib import Path
import math

from PIL import Image, ImageDraw, ImageFont

from create_otpornik_ship_art import INK, CREAM, SPACE, GLOW_HOT, IRON, GLASS_LIGHT
from create_skamp_cast_concept import sprite, WHITE, NAVY, GOLD, GOLD_DARK
from create_dvornik_concept import txt, tag, notes, NAVY_DARK, NAVY_LIGHT, GOLD_LIGHT
from create_kizaru_ship_concept import (ship_canvas, kizaru_c, lasta_hook, space, dotted, chain, burst,
                                        hook_shape, WARN, FIRE, SMOKE, FW, FH, FS)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kizaru_escort_concept.png"
TITLE_FONT = ImageFont.load_default(size=18)
BG = (30, 26, 44)
PANEL = SPACE
SW = 1700
SCALE = 3
BRONZE = (150, 104, 60)
WOOD = (120, 78, 46)

ESC_W, ESC_H = 44, 28  # smaller than the Lasta (72x40) and the Parrots (56x44)


def hull(d, poly, top, bottom, x0, x1):
    """A painted navy hull with gold trim along both edges."""
    d.polygon(poly, fill=NAVY, outline=INK)
    d.line((x0, top + 1, x1, top + 1), fill=GOLD)
    d.line((x0, bottom - 1, x1, bottom - 1), fill=GOLD_DARK)
    d.line((x0 + 2, (top + bottom) // 2, x1 - 4, (top + bottom) // 2), fill=NAVY_LIGHT)


def cannon(d, x, y, length=7):
    """A short bronze bow cannon pointing right, with a dark muzzle."""
    d.rectangle((x - 3, y - 2, x + 1, y + 2), fill=WOOD, outline=INK)
    d.rectangle((x, y - 1, x + length, y + 1), fill=BRONZE, outline=INK)
    d.point((x + length, y), fill=INK)


def escort_a():
    """The pike boat: a narrow navy hull with a gold ram point, small swept fins like a Republic
    soldier's spearhead, a bronze bow cannon and one engine. Designed on 44x28."""
    img, d = ship_canvas(44, 28, (ESC_W, ESC_H))
    for s in (1, -1):  # swept fins
        d.polygon([(18, 14 - s * 3), (8, 14 - s * 11), (4, 14 - s * 10), (10, 14 - s * 3)], fill=NAVY, outline=INK)
        d.line((5, 14 - s * 10, 9, 14 - s * 10), fill=GOLD)
    hull(d, [(4, 11), (8, 9), (32, 9), (36, 11), (36, 17), (32, 19), (8, 19), (4, 17)], 9, 19, 6, 33)
    d.polygon([(35, 10), (43, 14), (35, 18)], fill=GOLD, outline=INK)  # ram point
    d.line((36, 11, 41, 14), fill=GOLD_LIGHT)
    d.rectangle((20, 12, 25, 16), fill=NAVY_DARK, outline=GOLD_DARK)  # cockpit
    d.point((21, 13), fill=GLASS_LIGHT)
    cannon(d, 30, 14, 6)
    d.rectangle((1, 12, 4, 16), fill=IRON, outline=INK)
    d.point((1, 14), fill=GLOW_HOT)
    return img


def escort_b():
    """The cutter: a short, broad navy hull with a gold band across it, a tall navy and gold
    pennant fin on top like a Republic standard, twin bow cannons. Designed on 44x28."""
    img, d = ship_canvas(44, 28, (ESC_W, ESC_H))
    hull(d, [(6, 8), (12, 5), (32, 5), (40, 10), (40, 18), (32, 23), (12, 23), (6, 20)], 5, 23, 8, 36)
    d.rectangle((24, 6, 26, 22), fill=GOLD, outline=GOLD_DARK)  # gold band
    d.polygon([(10, 14), (2, 6), (2, 22)], fill=NAVY_DARK, outline=INK)  # standard fin
    d.line((3, 8, 3, 20), fill=GOLD)
    d.point((5, 14), fill=GOLD_LIGHT)
    d.rectangle((14, 11, 20, 17), fill=NAVY_DARK, outline=GOLD_DARK)
    d.point((15, 12), fill=GLASS_LIGHT)
    for y in (10, 18):
        cannon(d, 34, y, 5)
    for y in (8, 20):
        d.point((6, y), fill=GLOW_HOT)
    return img


def escort_c():
    """The pod boat: a small copy of the Kizaru ship's layout, a navy hull with one gold engine
    pod on each side like his pauldrons, a small gold nose and a cannon between the pods.
    Designed on 44x28; matches ship C most closely, so it reads as his."""
    img, d = ship_canvas(44, 28, (ESC_W, ESC_H))
    hull(d, [(6, 11), (10, 9), (30, 9), (34, 11), (34, 17), (30, 19), (10, 19), (6, 17)], 9, 19, 8, 30)
    d.polygon([(33, 10), (42, 14), (33, 18)], fill=GOLD, outline=INK)
    d.line((34, 11, 40, 14), fill=GOLD_LIGHT)
    for s in (1, -1):  # gold pods
        cy = 14 - s * 9
        d.ellipse((10, cy - 3, 22, cy + 3), fill=GOLD, outline=INK)
        d.line((12, cy - 2, 17, cy - 2), fill=GOLD_LIGHT)
        d.point((9, cy), fill=GLOW_HOT)
        d.line((16, cy + s * 3, 16, 14 - s * 5), fill=GOLD_DARK)
    d.polygon([(8, 12), (2, 9), (2, 19), (8, 16)], fill=NAVY_DARK, outline=INK)  # small cape fin
    d.line((14, 14, 26, 14), fill=WHITE)  # crest stripe
    d.rectangle((24, 12, 28, 16), fill=NAVY_DARK, outline=GOLD_DARK)
    d.point((25, 13), fill=GLASS_LIGHT)
    cannon(d, 30, 14, 5)
    return img


ESCORTS = [
    (escort_a, "ESCORT A: the pike boat",
     "Narrow navy hull, gold ram point, swept fins like a spearhead, one bronze bow cannon, one "
     "engine. Reads fastest; the thinnest target. 44x28."),
    (escort_b, "ESCORT B: the cutter (picked)",
     "Short broad navy hull with a gold band, a navy standard fin at the stern, two bow cannons. "
     "Stubbiest and easiest to hit. 44x28. Picked: this is the battle sprite."),
    (escort_c, "ESCORT C: the pod boat",
     "A small version of the Kizaru ship's layout: gold engine pods like pauldrons, gold nose, white "
     "crest stripe, a small cape fin. Reads clearly as Dvornik's. 44x28."),
]


# ---------- the shared attack ----------

def chain_shot(d, x, y, ang, half=5):
    """Two iron balls on a short chain, the bar turned to angle ang."""
    ux, uy = math.cos(ang) * half, math.sin(ang) * half
    chain(d, (round(x - ux), round(y - uy)), (round(x + ux), round(y + uy)))
    for sx in (1, -1):
        bx, by = x + sx * ux, y + sx * uy
        d.ellipse((bx - 2, by - 2, bx + 2, by + 2), fill=IRON + (255,), outline=INK + (255,))
        d.point((round(bx - 1), round(by - 1)), fill=(170, 170, 184, 255))


def puff(d, x, y):
    for k, (dx, dy, r) in enumerate(((0, 0, 3), (3, -2, 2), (3, 2, 2), (-2, 0, 2))):
        d.ellipse((x + dx - r, y + dy - r, x + dx + r, y + dy + r), fill=SMOKE + (200,))
    d.point((x, y), fill=FIRE + (255,))


def attack_frames(esc):
    """Chain shot in two frames: the warning lane and the shot sweeping through it."""
    lasta = sprite("assets/art/ship_battle/lasta.png")
    f1 = space(11)
    f1.alpha_composite(esc, (8, 46))
    f1.alpha_composite(lasta, (120, 40))
    d = ImageDraw.Draw(f1, "RGBA")
    d.polygon([(52, 54), (198, 44), (198, 76), (52, 66)], fill=WARN + (40,))  # the lane it sweeps
    dotted(d, [(52, 54), (198, 44)], WARN + (200,), 2)
    dotted(d, [(52, 66), (198, 76)], WARN + (200,), 2)
    puff(d, 52, 60)
    f2 = space(11)
    f2.alpha_composite(esc, (8, 46))
    f2.alpha_composite(lasta, (118, 4))
    d = ImageDraw.Draw(f2, "RGBA")
    for k, (x, a) in enumerate(((70, 0.3), (96, 1.3), (122, 2.3), (148, 3.3))):
        y = 60 + (x - 52) * -0.068
        if k < 3:  # fading earlier positions show the spin
            ux, uy = math.cos(a) * 5, math.sin(a) * 5
            d.line((x - ux, y - uy, x + ux, y + uy), fill=CREAM + (60 + 40 * k,))
        else:
            chain_shot(d, x, y, a)
    burst(d, 190, 58, 5)
    return [(f1, "Chain shot, 1: the cannon puffs and a faint red lane shows where the pair will sweep, "
                 "about 0.8 s ahead. The lane is wide: as wide as the Lasta is long."),
            (f2, "2: two iron balls on a chain spin down the lane. Weaving does not help; get out of the "
                 "lane sideways. About 5 damage; slower than a bolt.")]


def detail_shot():
    """The chain shot itself at 6x, in four turns of its spin."""
    img = Image.new("RGBA", (64, 16), SPACE + (255,))
    d = ImageDraw.Draw(img, "RGBA")
    for k in range(4):
        chain_shot(d, 8 + k * 16, 8, k * math.pi / 4)
    return img


# ---------- battle order ----------

def order_frames(esc):
    k = kizaru_c().resize((60, 30), Image.NEAREST)  # half size: far off at the edge
    lasta = sprite("assets/art/ship_battle/lasta.png")
    lh = lasta_hook()
    frames = []

    f = space(21)  # 1. the first escort alone
    f.alpha_composite(lasta, (20, 60))
    f.alpha_composite(esc, (140, 30))
    f.alpha_composite(k, (138, 88))
    d = ImageDraw.Draw(f, "RGBA")
    dotted(d, [(196, 52), (184, 48)], CREAM + (180,), 2)
    frames.append((f, "1. The first escort comes in alone; the Kizaru ship holds back at the far edge, out "
                      "of the fight, and fires nothing."))

    f = space(22)  # 2. two together
    f.alpha_composite(lasta, (70, 44))
    f.alpha_composite(esc, (8, 6))
    f.alpha_composite(esc, (150, 82))
    f.alpha_composite(k, (138, 2))
    d = ImageDraw.Draw(f, "RGBA")
    burst(d, 172, 92, 6)
    frames.append((f, "2. When it is beaten, the other two come in together from opposite sides, so the "
                      "Lasta can't keep one broadside on both."))

    f = space(23)  # 3. the Kizaru ship comes for the hook
    f.alpha_composite(lh, (20, 64))
    big = kizaru_c()
    f.alpha_composite(big, (86, 8))
    d = ImageDraw.Draw(f, "RGBA")
    d.rectangle((60, 58, 120, 66), fill=WARN + (60,), outline=WARN + (220,))  # warning strip
    chain(d, (120, 52), (84, 70))
    hook_shape(d, 84, 70)
    for x, y in ((6, 20), (30, 8)):  # wrecks of the escorts drifting off
        w = esc.rotate(40, resample=Image.NEAREST, expand=True)
        f.alpha_composite(w, (x, y))
        d.point((x + 12, y + 14), fill=SMOKE + (255,))
    frames.append((f, "3. All three down: the Kizaru ship comes in and tries to hook the Lasta (red strip, "
                      "then its own hook), with its fan, exploding and turning bolts as now."))

    f = space(24)  # 4. the Lasta's hook catches it
    f.alpha_composite(big, (70, 10))
    f.alpha_composite(lh, (30, 74))
    d = ImageDraw.Draw(f, "RGBA")
    chain(d, (84, 76), (104, 44))
    hook_shape(d, 104, 44)
    frames.append((f, "4. As now: worn to half hull, a catch with the Lasta's own hook holds it, and the "
                      "party boards. If its hook catches the Lasta first, it is a loss and Veki pulls out."))
    return frames


def framed(sheet, d, img, x, y, cap):
    sheet.alpha_composite(img.resize((img.width * FS, img.height * FS), Image.NEAREST), (x, y))
    d.rectangle((x - 1, y - 1, x + FW * FS, y + FH * FS), outline=INK)
    return notes(d, [cap], x, y + FH * FS + 5, FW * FS)


def build():
    sheet = Image.new("RGBA", (SW, 1400), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "DVORNIK'S ESCORTS IN THE KIZARU AIR BATTLE", font=TITLE_FONT, fill=CREAM)
    txt(d, (14, 32), "Small Republic ships that fight the Lasta before the Kizaru ship comes for her. Navy hulls "
        "with gold trim (plainer than the Kizaru ship's mirror gold), one bronze bow cannon. Top view, nose right, "
        "as in every ship battle.", CREAM)
    txt(d, (14, 46), "Ships at 3x with the battle size beside them; sketches at 2x. Pick one escort; all three "
        "escorts in the battle use it.", CREAM)

    top, bottom, col = 70, 70, 400
    for i, (make, name, note) in enumerate(ESCORTS):
        x = 14 + i * col
        tag(d, x, top, name)
        img = make()
        big = img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST)
        d.rectangle((x, top + 18, x + big.width, top + 18 + big.height), fill=PANEL)
        sheet.alpha_composite(big, (x, top + 18))
        sheet.alpha_composite(img, (x + big.width + 8, top + 18 + big.height - img.height))
        bottom = max(bottom, notes(d, [note], x, top + 24 + big.height, col - 40))

    x = 14 + 3 * col
    tag(d, x, top, "THE CHAIN SHOT (6x)")
    ds = detail_shot()
    sheet.alpha_composite(ds.resize((ds.width * 6, ds.height * 6), Image.NEAREST), (x, top + 18))
    bottom = max(bottom, notes(d, ["The pair spins a quarter turn every few frames. Iron balls, a steel "
                                   "chain; no glow, so it reads as a cannon shot, not a bolt."],
                               x, top + 24 + 96, 380))

    top = bottom + 18
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "SIZE AT THE SAME SCALE (3x)")
    row = [(escort_a(), "A 44x28"), (escort_b(), "B 44x28"), (escort_c(), "C 44x28"),
           (sprite("assets/art/ship_battle/parrot_ship.png"), "Parrots 56x44"),
           (sprite("assets/art/ship_battle/lasta.png"), "Lasta 72x40"), (kizaru_c(), "Kizaru 120x60")]
    sh = 64
    strip = Image.new("RGBA", (sum(r.width for r, _ in row) + 16 * (len(row) + 1), sh), SPACE + (255,))
    sx, xs = 16, []
    for r, _ in row:
        strip.alpha_composite(r, (sx, sh - 2 - r.height))
        xs.append(sx)
        sx += r.width + 16
    sheet.alpha_composite(strip.resize((strip.width * 3, sh * 3), Image.NEAREST), (14, top + 18))
    for sx, (_, name) in zip(xs, row):
        txt(d, (14 + sx * 3, top + 24 + sh * 3), name, CREAM)
    low = top + 40 + sh * 3

    gap = (SW - 28 - 4 * FW * FS) // 3
    top = low + 14
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "THE SHARED ATTACK: CHAIN SHOT (sketched with escort C)")
    esc = escort_c()
    for k, (fr, cap) in enumerate(attack_frames(esc)):
        low = max(low, framed(sheet, d, fr, 14 + k * (FW * FS + gap), top + 18, cap))
    x = 14 + 2 * (FW * FS + gap)
    notes(d, ["Escort stats (proposal): 40 hull each, fast and nimble (max speed 80, turn 2.3), tactic "
              "standoff at about 120. Chain shot 5 damage every 3.5 s. At 0 hull the engine dies and the "
              "escort drifts off the field; it does not flee.",
              "Half-medieval: cannons, chain and iron, matching the TNT launchers on the Lasta; no rifles, "
              "no light bolts."], x, top + 24, 2 * FW * FS)

    top = low + 14
    d.line((14, top - 9, SW - 14, top - 9), fill=(52, 46, 72))
    tag(d, 14, top, "BATTLE ORDER: THREE ESCORTS, THEN THE HOOK")
    for k, (fr, cap) in enumerate(order_frames(esc)):
        low = max(low, framed(sheet, d, fr, 14 + k * (FW * FS + gap), top + 18, cap))
    return sheet.crop((0, 0, SW, low + 10))


SPRITE_OUT = ROOT / "assets/art/ship_battle/kizaru_escort.png"


def main():
    escort_b().save(SPRITE_OUT)
    print(SPRITE_OUT.relative_to(ROOT))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
