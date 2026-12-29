#!/usr/bin/python3
"""Concept sheet: BugBeard's crew and the headhunter Mašnica (docs/story/after_the_flagship.md,
"BugBeard's crew and the headhunter").

The author's design (2026-12-24): BugBeard's own team is completely loco, three strong hackers:
- Hank (16), BugBeard's right hand: an American who never stops smoking and complains about
  nonsense ("those damn hackers", while glitching; America, the greatest country there is,
  though it no longer exists). A trucker cap, mirror shades, a star-spangled cape whose stars
  are the hacker dots, a cooler, an eagle-headed mace.
- Raja (15) thinks he is a tiger reborn as a man: hates water, wants to eat ducks. A tiger
  hood with ears, an orange tracksuit with stripes, iron tiger claws, a tail sewn on.
- Žeravica (15), the pyromaniac: a fireman's helmet worn backwards, singed hair, a pink party
  dress dotted with burn holes, huge fire gloves, a bellows on her back.
Mašnica (15) is not in the team: a headhunter after BugBeard's bounty on Donat. A dress of
dotted wrapping paper with a ribbon round it, a giant bow, scissors and tape; she means to
deliver Donat gift-wrapped (the last figure).

The bodies are the 16x24 player body on a 24x36 canvas, as in create_hacker_designs.py.
Writes art/concepts/bugbeard_crew_concept.png and the sprites in art/concepts/bugbeard_crew/.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from create_hacker_designs import (W, H, OX, OY, OUTLINE, GOLD, GOLD_DARK, WHITE, RED, body, box, pt,
                                   line, chain, sneakers, baggy_legs)
from create_otpornik_ship_art import INK, CREAM, YELLOW

## The game's pixel font has no Š or Ž.
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/bugbeard_crew_concept.png"
SPRITES = ROOT / "art/concepts/bugbeard_crew"

FLAG_BLUE = (52, 70, 150)
SMOKE = (170, 170, 178)
SMOKE_D = (120, 120, 130)
LEATHER = (110, 70, 42)
LEATHER_D = (70, 44, 26)
STEEL = (214, 220, 230)
STEEL_D = (130, 138, 152)
ORANGE = (236, 132, 40)
ORANGE_D = (176, 88, 26)
FLAME = (250, 150, 40)
FLAME_Y = (252, 222, 90)
PINK = (240, 130, 170)
PINK_D = (196, 90, 130)
WRAP = (60, 150, 90)
WRAP_D = (40, 110, 66)
BOW = (222, 52, 60)
BOW_D = (150, 30, 40)
GREEN_GLITCH = (150, 236, 96)


def poly(d, points, fill, outline=OUTLINE):
    """A polygon in body coordinates."""
    d.polygon([(x + OX, y + OY) for x, y in points], fill=fill, outline=outline)


# ---------- BugBeard's team ----------

def hank():
    img, d = body(skin=(232, 180, 140), hair=(170, 130, 80), shirt=WHITE, trousers=(70, 96, 150), dots=RED)
    # The cape behind him: stripes down both sides, the blue corner with white dots for stars.
    for x in (2, 13):
        for y in range(9, 21):
            pt(d, x, y, RED if y % 2 else WHITE)
        pt(d, x, 21, OUTLINE)
    box(d, 2, 8, 4, 10, FLAG_BLUE)
    box(d, 11, 8, 13, 10, FLAG_BLUE)
    for x, y in ((2, 9), (4, 8), (12, 9), (13, 8)):
        pt(d, x, y, WHITE)
    baggy_legs(d, (70, 96, 150))
    sneakers(d, LEATHER, LEATHER_D)
    line(d, 5, 16, 10, 16, LEATHER)
    box(d, 7, 16, 8, 16, GOLD)                                     # the big buckle
    # A trucker cap: red, a white front with a blue star, the brim forward.
    box(d, 5, 0, 10, 3, RED, OUTLINE)
    box(d, 6, 1, 9, 2, WHITE)
    pt(d, 7, 1, FLAG_BLUE)
    pt(d, 8, 2, FLAG_BLUE)
    line(d, 4, 4, 11, 4, (180, 30, 36))
    # Mirror shades, stubble, the cigarette and its smoke.
    line(d, 6, 6, 9, 6, INK)
    pt(d, 7, 6, (120, 200, 240))
    pt(d, 9, 6, WHITE)
    for x in (6, 7, 9):
        pt(d, x, 8, (200, 150, 116))
    pt(d, 10, 8, WHITE)
    pt(d, 11, 8, WHITE)
    pt(d, 12, 8, FLAME)
    for i, (x, y) in enumerate(((13, 7), (13, 5), (14, 4), (13, 2), (14, 0), (15, -2), (14, -4))):
        pt(d, x, y, SMOKE if i % 2 else SMOKE_D)
    # The cooler under one arm.
    box(d, -2, 11, 3, 15, RED, OUTLINE)
    line(d, -1, 12, 2, 12, WHITE)
    line(d, 0, 10, 1, 10, OUTLINE)
    # The eagle-headed mace in the other hand.
    line(d, 13, 3, 13, 17, LEATHER)
    box(d, 12, 0, 14, 3, GOLD, OUTLINE)
    pt(d, 15, 1, GOLD_DARK)
    pt(d, 13, 1, INK)
    return img


def raja():
    img, d = body(skin=(184, 124, 84), hair=ORANGE, shirt=ORANGE, trousers=ORANGE, dots=WHITE, dot_every=4)
    # The tail, sewn on, ringed black.
    for i, (x, y) in enumerate(((12, 16), (13, 17), (14, 17), (15, 16), (16, 15), (16, 14), (15, 13))):
        pt(d, x, y, INK if i % 3 == 2 else ORANGE)
    for ax in (3, 11):                                             # tracksuit sleeves, with stripes
        box(d, ax, 10, ax + 1, 14, ORANGE)
        pt(d, ax, 12, INK)
        pt(d, ax + 1, 11, INK)
    baggy_legs(d, ORANGE)
    for y in (17, 19, 21):
        pt(d, 5, y, INK)
        pt(d, 10, y, INK)
    line(d, 4, 17, 4, 21, WHITE)                                   # the tracksuit's side stripe
    line(d, 11, 17, 11, 21, WHITE)
    sneakers(d, WHITE, (200, 200, 210))
    for y in (11, 14):                                             # stripes on the top
        line(d, 5, y, 6, y + 1, INK)
        line(d, 9, y + 1, 10, y, INK)
    # The tiger hood with its ears; his face in the opening.
    poly(d, [(4, 2), (4, -2), (7, 1)], ORANGE)
    poly(d, [(11, 2), (11, -2), (8, 1)], ORANGE)
    box(d, 4, 1, 11, 9, ORANGE, OUTLINE)
    box(d, 6, 4, 9, 8, (184, 124, 84))
    for x, y in ((6, 2), (7, 1), (9, 2), (5, 5), (10, 5), (5, 7), (10, 7)):
        pt(d, x, y, INK)
    pt(d, 7, 1, WHITE)
    pt(d, 8, 1, WHITE)
    # Yellow eyes, whisker marks, a fang.
    pt(d, 6, 5, (250, 210, 60))
    pt(d, 9, 5, (250, 210, 60))
    pt(d, 6, 7, INK)
    pt(d, 9, 7, INK)
    pt(d, 7, 8, WHITE)
    pt(d, 8, 8, (150, 50, 48))
    chain(d, 10, drop=2, pendant=lambda d, x, y: pt(d, x, y, WHITE))  # a tooth on the chain
    # Iron claws, three on each hand.
    for hx in (3, 11):
        for i in range(3):
            pt(d, hx - 1 + i, 16 + (i % 2), STEEL if i != 1 else STEEL_D)
    return img


def zeravica():
    img, d = body(skin=(236, 196, 164), hair=(200, 70, 30), shirt=PINK, trousers=(44, 40, 52),
                  dots=(52, 36, 36), dot_every=3)
    # The bellows on her back, its nozzle over the shoulder.
    box(d, -2, 4, 2, 11, (150, 96, 54), OUTLINE)
    for y in (6, 8, 10):
        line(d, -1, y, 1, y, LEATHER_D)
    line(d, 0, 1, 0, 3, STEEL)
    # The party dress, flaring, with burn holes and a yellow frill.
    poly(d, [(5, 13), (10, 13), (13, 18), (2, 18)], PINK)
    for x, y in ((4, 17), (7, 15), (9, 17), (11, 16), (6, 17)):
        pt(d, x, y, (52, 36, 36))
    line(d, 3, 18, 12, 18, FLAME_Y)
    for y in (19, 21):                                             # striped stockings
        line(d, 5, y, 7, y, WHITE)
        line(d, 9, y, 11, y, WHITE)
    sneakers(d, (200, 40, 40), (120, 20, 20), wide=0)
    # Singed hair sticking out, the helmet worn backwards: its long brim droops in front.
    for x, y, c in ((3, 5, (200, 70, 30)), (3, 7, INK), (12, 6, (200, 70, 30)), (12, 8, INK),
                    (4, 9, (200, 70, 30)), (11, 9, (200, 70, 30)), (4, 4, INK)):
        pt(d, x, y, c)
    box(d, 4, 0, 11, 3, RED, OUTLINE)
    line(d, 6, 0, 9, 0, (250, 90, 80))
    line(d, 3, 4, 12, 4, (160, 30, 30))
    line(d, 4, 5, 11, 5, (160, 30, 30))
    pt(d, 7, 2, GOLD)
    pt(d, 8, 2, GOLD)
    # Soot, a big happy smile.
    pt(d, 6, 7, (120, 104, 100))
    pt(d, 9, 6, (120, 104, 100))
    line(d, 7, 8, 8, 8, (150, 50, 48))
    # The huge gloves, and a flame she is holding like a pet.
    box(d, 1, 13, 4, 16, (210, 168, 70), OUTLINE)
    box(d, 11, 13, 14, 16, (210, 168, 70), OUTLINE)
    for x, y, c in ((12, 12, FLAME), (13, 12, FLAME_Y), (13, 11, FLAME), (12, 10, RED), (14, 10, FLAME), (13, 9, FLAME_Y)):
        pt(d, x, y, c)
    return img


# ---------- the headhunter ----------

def masnica():
    img, d = body(skin=(240, 206, 180), hair=(250, 226, 140), shirt=WRAP, trousers=WHITE, dots=WHITE, dot_every=3)
    # The skirt of wrapping paper, the ribbon round her like round a present.
    poly(d, [(5, 13), (10, 13), (12, 18), (3, 18)], WRAP)
    for x, y in ((4, 17), (6, 15), (10, 17), (9, 15)):
        pt(d, x, y, WHITE)
    line(d, 7, 10, 7, 18, BOW)
    line(d, 5, 13, 10, 13, BOW)
    line(d, 3, 18, 12, 18, WRAP_D)
    sneakers(d, BOW, BOW_D, wide=0)
    # Pigtails, ribbon tails, the giant bow.
    for x, y in ((4, 5), (4, 6), (4, 7), (11, 5), (11, 6), (11, 7)):
        pt(d, x, y, (250, 226, 140))
    poly(d, [(7, 0), (1, -4), (0, 1), (2, 3)], BOW)
    poly(d, [(8, 0), (14, -4), (15, 1), (13, 3)], BOW)
    for x, y in ((2, -2), (3, 1), (13, -2), (12, 1)):
        pt(d, x, y, BOW_D)
    box(d, 6, -1, 9, 1, BOW_D, OUTLINE)
    # A sweet face: rosy cheeks, a little smile.
    pt(d, 6, 7, (240, 150, 150))
    pt(d, 9, 7, (240, 150, 150))
    line(d, 7, 8, 8, 8, (150, 50, 48))
    # Scissors in one hand, a present in the other, tape round the wrist.
    for x, y, c in ((13, 12, STEEL), (14, 11, STEEL), (12, 11, STEEL_D), (13, 13, BOW), (12, 14, BOW)):
        pt(d, x, y, c)
    box(d, -1, 14, 3, 18, (90, 120, 220), OUTLINE)
    line(d, 1, 14, 1, 18, GOLD)
    line(d, -1, 16, 3, 16, GOLD)
    pt(d, 4, 13, (214, 190, 150))
    return img


def donat_wrapped():
    """Donat as the present: his boots stick out of the box; the card for the captain hangs off it."""
    src = Image.open(ROOT / "assets/art/smokva/donat.png").convert("RGBA")
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    img.alpha_composite(src, (OX, OY))
    d = ImageDraw.Draw(img)
    box(d, 1, 0, 14, 19, (130, 80, 170), OUTLINE)
    for y in range(2, 19, 3):
        for x in range(3 + (y % 2), 14, 3):
            pt(d, x, y, WHITE)
    line(d, 8, 0, 8, 19, GOLD)
    line(d, 1, 10, 14, 10, GOLD)
    poly(d, [(8, 0), (3, -4), (3, 0)], GOLD, GOLD_DARK)
    poly(d, [(8, 0), (13, -4), (13, 0)], GOLD, GOLD_DARK)
    # The card on a string.
    line(d, 14, 11, 16, 13, INK)
    box(d, 15, 13, 18, 16, WHITE, OUTLINE)
    pt(d, 16, 14, BOW)
    return img


TEAM = (
    (hank, "Hank", "16", ["BugBeard's right hand", "smoke rings, smoke screen,", "fireworks; complains"]),
    (raja, "Raja", "15", ["a tiger reborn as a man", "claws, pounce, roar;", "hates water, wants ducks"]),
    (zeravica, "Žeravica", "15", ["the pyromaniac", "oil jugs, bellows flame,", "fire trail; names her fires"]),
)
HUNTER = (
    (masnica, "Mašnica", "15", ["headhunter, alone", "gift shop in Dijkhaven;", "wraps fighters as presents"]),
    (donat_wrapped, "Donat, wrapped", "", ["the night of the coil:", "\"To Captain BugBeard.", "With love.\""]),
)
BG = (40, 34, 58)
PANEL = (52, 46, 72)
SCALE = 6
CELL = 190


def label(d, x, y, name, level, notes):
    title = name + (f"  lv {level}" if level else "")
    d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), title, font=FONT, fill=INK)
    for i, note in enumerate(notes):
        d.text((x, y + 18 + i * 13), note, font=FONT, fill=CREAM)


def figure(sheet, d, sprite, x, top):
    big = sprite.resize((sprite.width * SCALE, sprite.height * SCALE), Image.NEAREST)
    d.rectangle((x, top, x + 26 * SCALE, top + 38 * SCALE), fill=PANEL)
    sheet.alpha_composite(big, (x + (26 * SCALE - big.width) // 2, top + 38 * SCALE - big.height))


def build():
    captain = Image.open(ROOT / "art/concepts/bubobrad/bubobrad_a.png").convert("RGBA")
    figures = [(lambda: captain, "BugBeard", "", ["the Third Hacker Lord", "(approved look)"])] + list(TEAM)
    width = 20 + CELL * (len(figures) + len(HUNTER)) + 30
    sheet = Image.new("RGBA", (width, 560), BG + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "BUGBEARD'S CREW - completely loco - and the headhunter. Shown at 6x; in game 16x24 bodies.",
           font=FONT, fill=CREAM)
    d.text((14, 26), "The team glitches in BugBeard's green. Mašnica works alone.", font=FONT, fill=CREAM)
    top = 52
    SPRITES.mkdir(parents=True, exist_ok=True)
    for old in SPRITES.glob("*.png"):
        old.unlink()
    x = 14
    row = []
    for i, (build_one, name, level, notes) in enumerate(figures + list(HUNTER)):
        if i == len(figures):
            d.line((x - 8, top, x - 8, top + 300), fill=GOLD, width=2)
            x += 14
        sprite = build_one()
        row.append(sprite)
        if build_one is not figures[0][0]:
            sprite.save(SPRITES / f"{name.split(',')[0].lower().replace('š', 's').replace('ž', 'z')}.png")
        figure(sheet, d, sprite, x, top)
        label(d, x, top + 38 * SCALE + 8, name, level, notes)
        x += CELL
    # At game size, with the MC and Donat for scale.
    y = top + 38 * SCALE + 80
    d.text((14, y), "at game size (3x), beside the MC and Donat:", font=FONT, fill=CREAM)
    strip_h = 42
    strip = Image.new("RGBA", (W * 9 + 20, strip_h), (58, 64, 84, 255))
    gx = 4
    for art in ("assets/art/player_plain.png", "assets/art/smokva/donat.png"):
        sprite = Image.open(ROOT / art).convert("RGBA")
        strip.alpha_composite(sprite, (gx + 4, strip_h - 2 - sprite.height))
        gx += 20
    for sprite in row[:-1]:
        strip.alpha_composite(sprite, (gx, strip_h - 2 - sprite.height))
        gx += sprite.width + 2
    big = strip.resize((strip.width * 3, strip.height * 3), Image.NEAREST)
    sheet.alpha_composite(big, (14, y + 18))
    return sheet


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    # Mašnica stands at her shop in Dijkhaven (DijkhavenWorld FOLK "masnica").
    masnica().save(ROOT / "assets/art/dijkhaven/people/masnica.png")
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
