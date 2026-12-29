#!/usr/bin/python3
"""Concept sheet: Raja's tiger-man form, for the escape from Greblo's cruiser.

The author's design (2026-12-27): Raja, of BugBeard's crew (approved look in
create_bugbeard_crew_concept.py), turns into a literal tiger man. He fights the Lastans in the
cruiser, and the fight ends when the ship's sprinklers come on, because he hates water.

The sheet shows: Raja as he is; the change, in BugBeard's green glitch; the tiger man on a
bigger 34x39 canvas; the tiger man soaked and running; and three proposed attacks.
Writes art/concepts/raja_tiger_concept.png and the sprites in art/concepts/raja_tiger/.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from create_bugbeard_crew_concept import raja, ORANGE, ORANGE_D, STEEL, STEEL_D, GREEN_GLITCH
from create_hacker_designs import OUTLINE, WHITE
from create_otpornik_ship_art import INK, CREAM, YELLOW

FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/raja_tiger_concept.png"
SPRITES = ROOT / "art/concepts/raja_tiger"

## The tiger man is drawn in a 40x46 design and comes out at K of that size.
K = 0.85
TW, TH = 34, 39
FUR = (238, 138, 42)
FUR_D = (184, 92, 26)
FUR_W = (248, 238, 222)
STRIPE = (36, 26, 30)
EYE = (250, 214, 60)
NOSE = (214, 110, 120)
MOUTH = (120, 36, 44)
RAG = (236, 132, 40)          # what is left of the tracksuit, the old orange
RAG_STRIPE = WHITE
WET = (150, 82, 40)
WET_D = (104, 56, 30)
DROP = (110, 180, 236)
BG = (36, 34, 52)
PANEL = (52, 50, 72)


class Scaled:
    """Draws in the 40x46 design's coordinates onto the smaller canvas (K of the size)."""

    def __init__(self, image):
        self.d = ImageDraw.Draw(image)

    @staticmethod
    def xy(points):
        return [(round(x * K), round(y * K)) for x, y in points]

    def polygon(self, points, fill):
        self.d.polygon(self.xy(points), fill=fill)

    def ellipse(self, box, fill):
        (x0, y0), (x1, y1) = self.xy([box[:2], box[2:]])
        self.d.ellipse((x0, y0, x1, y1), fill=fill)

    def line(self, points, fill, width=1):
        self.d.line(self.xy(points), fill=fill, width=width)


def _outlined(layer):
    """The layer over itself grown by a pixel in the outline colour."""
    grown = layer.getchannel("A").filter(ImageFilter.MaxFilter(3))
    img = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    img.paste(Image.new("RGBA", layer.size, OUTLINE + (255,)), (0, 0), grown)
    img.alpha_composite(layer)
    return img


def _mirrored(layer):
    """The left half of the layer, copied flipped onto the right half."""
    half = layer.crop((0, 0, TW // 2, TH))
    layer.paste(half.transpose(Image.FLIP_LEFT_RIGHT), (TW - TW // 2, 0))
    return layer


def tiger_man(wet=False):
    """The tiger man, front view, on a 34x39 canvas: a heavy, slouched build, the head low and
    forward between huge shoulders, long arms with the hands at the knees, a narrow waist and
    slim bent legs. Soaked: dark, flat fur, ears down, the tail dragging.
    The body is drawn in the 40x46 design's coordinates (Scaled), the left half mirrored; the
    face is drawn pixel by pixel at the real size so the eyes keep their shape."""
    fur, fur_d = (WET, WET_D) if wet else (FUR, FUR_D)
    belly = (200, 196, 190) if wet else FUR_W

    # The body, left half.
    layer = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    d = Scaled(layer)
    d.polygon([(18, 32), (15, 32), (14, 36), (15, 39), (17, 39), (18, 35)], fur)       # thigh
    d.polygon([(15, 38), (17, 38), (17, 42), (15, 42)], fur)                           # shin
    d.polygon([(13, 42), (17, 42), (17, 44), (13, 44)], fur)                           # foot
    d.polygon([(20, 21), (14, 21), (15, 32), (20, 32)], fur)                           # waist
    d.polygon([(20, 20), (18, 20), (18, 31), (20, 31)], belly)
    d.polygon([(20, 12), (12, 12), (10, 16), (13, 23), (20, 23)], fur)                 # chest
    d.polygon([(20, 9), (14, 8), (8, 10), (11, 13), (20, 13)], fur)                    # shoulders
    d.ellipse((4, 8, 13, 17), fur)
    d.polygon([(4, 15), (10, 15), (9, 25), (4, 25)], fur)                              # upper arm
    d.polygon([(3, 24), (10, 24), (10, 33), (2, 33)], fur)                             # forearm
    d.ellipse((1, 32, 10, 38), fur)                                                    # hand
    d.polygon([(20, 29), (15, 29), (14, 34), (15, 35), (16, 34), (17, 36), (18, 34), (20, 35)], RAG)
    d.line([(13, 19), (19, 20)], fur_d)                                                # the pecs
    for pts in ([(5, 11), (8, 13)], [(5, 14), (7, 15)], [(3, 28), (6, 29)], [(3, 31), (6, 31)],
                [(14, 25), (15, 24)], [(15, 28), (16, 27)], [(15, 40), (16, 40)], [(14, 15), (16, 16)]):
            d.line(pts, STRIPE)                                                        # stripes
    layer = _outlined(_mirrored(layer))
    px = ImageDraw.Draw(layer)
    # Knees and the tops of the feet, claws on hands and feet (real pixels, both sides).
    for left in (True, False):
        def at(x, y):
            return (x, y) if left else (TW - 1 - x, y)
        for x in (13, 14):
            px.point(at(x, 32), fill=OUTLINE)
            px.point(at(x, 35), fill=OUTLINE)
        for x in (2, 4, 7):
            px.point(at(x, 33), fill=STEEL)
            px.point(at(x, 34), fill=STEEL if x != 4 else STEEL_D)
        for x in (11, 13, 14):
            px.point(at(x, 38), fill=STEEL)
        # The muscle: where the shoulder ends, the elbow, the wrist.
        for x, y in ((9, 13), (9, 14), (8, 15)):
            px.point(at(x, y), fill=FUR_D if not wet else WET_D)
        for x in range(3, 8):
            px.point(at(x, 21), fill=FUR_D if not wet else WET_D)
        for x in range(2, 9):
            px.point(at(x, 27), fill=OUTLINE)

    # The tail, behind: up to his left, or dragging when he is wet.
    tail_layer = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    t = Scaled(tail_layer)
    tail = [(26, 33), (29, 33), (32, 31), (34, 28), (35, 25), (36, 22), (37, 20)] if not wet else \
           [(26, 34), (29, 36), (32, 38), (34, 40), (36, 42), (38, 43)]
    for i in range(len(tail) - 1):
        t.line([tail[i], tail[i + 1]], STRIPE if i % 2 else fur, width=2)
    img = _outlined(tail_layer)
    img.alpha_composite(layer)
    d = ImageDraw.Draw(img)
    # One torn sleeve of the tracksuit on his right shoulder, with its white stripe.
    d.polygon([(4, 11), (8, 11), (8, 16), (5, 17), (4, 16)], fill=RAG)
    d.line((4, 12, 4, 16), fill=RAG_STRIPE)
    # The tooth on its chain.
    d.line((13, 12, 16, 15), fill=(246, 200, 64))
    d.line((20, 12, 17, 15), fill=(246, 200, 64))
    d.rectangle((16, 16, 17, 17), fill=WHITE)

    # The head, low between the shoulders: left half, mirrored.
    head = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    h = ImageDraw.Draw(head)
    h.ellipse((12, 8, 21, 17), fill=fur)
    h.ellipse((10, 12, 14, 17), fill=belly)                    # cheek ruffs
    h.rectangle((14, 13, 17, 17), fill=belly)                  # the muzzle
    if wet:
        h.polygon([(12, 9), (9, 11), (12, 12)], fill=fur)      # ears flat
    else:
        h.polygon([(13, 9), (12, 5), (15, 8)], fill=fur)       # ears up
    head = _outlined(_mirrored(head))
    img.alpha_composite(head)
    d = ImageDraw.Draw(img)
    for left in (True, False):
        def at(x, y):
            return (x, y) if left else (TW - 1 - x, y)
        if not wet:
            d.point(at(12, 7), fill=NOSE)                      # inside the ear
        d.point(at(16, 8), fill=STRIPE)                        # stripes on the brow
        d.point(at(16, 9), fill=STRIPE)
        d.point(at(12, 11), fill=STRIPE)
        # The eyes: a black frame, yellow, a slit pupil on the inner side; the outer top
        # corner cut so they slant down to the nose. Soaked, they are half shut.
        top = 10 if wet else 9
        for x in range(12, 16):
            for y in range(top, 12):
                d.point(at(x, y), fill=STRIPE)
        if not wet:
            d.point(at(12, 9), fill=fur)
        for x in (13, 14):
            for y in range(top + 1 if not wet else 11, 12):
                d.point(at(x, y), fill=EYE)
        d.point(at(14, 11), fill=STRIPE)                       # the pupil, low on the inner side
        for y in (13, 15):                                     # whiskers
            d.point(at(7, y - 1), fill=WHITE)
            d.point(at(8, y), fill=WHITE)
            d.point(at(9, y), fill=WHITE)
    d.rectangle((16, 12, 17, 13), fill=NOSE)
    if wet:
        d.line((15, 15, 18, 15), fill=MOUTH)                   # a sulk
        for x, y in ((6, 8), (27, 7), (12, 20), (21, 24), (16, 4), (29, 15), (3, 21), (19, 34), (2, 26)):
            d.point((x, y), fill=DROP)
            d.point((x, y + 2), fill=DROP)
    else:
        d.rectangle((15, 15, 18, 16), fill=MOUTH)              # the snarl, with fangs
        d.point((15, 15), fill=WHITE)
        d.point((18, 15), fill=WHITE)
        d.point((15, 16), fill=WHITE)
        d.point((18, 16), fill=WHITE)
    return img


def changing():
    """Halfway: the human Raja on the bigger canvas, swelling, BugBeard's green glitch round him."""
    img = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    human = raja()
    tiger = tiger_man()
    big = human.resize((int(human.width * 1.15), int(human.height * 1.15)), Image.NEAREST)
    img.alpha_composite(big, ((TW - big.width) // 2, TH - big.height))
    # Bands of the tiger showing through, as if the glitch were swapping rows.
    for y in range(4, TH, 6):
        band = tiger.crop((0, y, TW, y + 2))
        img.alpha_composite(band, (0, y))
    d = ImageDraw.Draw(img)
    for i in range(26):
        x = (i * 13 + 5) % TW
        y = (i * 7 + 3) % TH
        d.rectangle((x, y, x + (i % 3), y), fill=GREEN_GLITCH)
    return img


def pounce_sketch():
    """Proposed: a pounce along a line, shown before the leap."""
    img = Image.new("RGBA", (120, 60), PANEL + (255,))
    d = ImageDraw.Draw(img)
    for x in range(10, 104, 6):
        d.line((x, 44, x + 3, 44), fill=(236, 132, 40))
    d.polygon([(104, 40), (112, 44), (104, 48)], fill=(236, 132, 40))
    t = tiger_man().resize((26, 30), Image.NEAREST)
    img.alpha_composite(t, (2, 20))
    ghost = tiger_man().resize((26, 30), Image.NEAREST)
    ghost.putalpha(ghost.getchannel("A").point(lambda a: a // 3))
    img.alpha_composite(ghost, (90, 10))
    return img


def swipe_sketch():
    """Proposed: three claw swipes in an arc in front of him."""
    img = Image.new("RGBA", (120, 60), PANEL + (255,))
    d = ImageDraw.Draw(img)
    t = tiger_man().resize((26, 30), Image.NEAREST)
    img.alpha_composite(t, (20, 24))
    for i, off in enumerate((0, 6, 12)):
        d.arc((40 + off, 10 + off // 2, 100 + off, 56), 290, 70, fill=STEEL if i != 1 else WHITE, width=2)
    return img


def roar_sketch():
    """Proposed: a roar, rings that push and stagger whoever they reach."""
    img = Image.new("RGBA", (120, 60), PANEL + (255,))
    d = ImageDraw.Draw(img)
    for i, rad in enumerate((14, 24, 34)):
        d.arc((50 - rad, 34 - rad, 50 + rad, 34 + rad), 200, 340, fill=(250, 214, 60) if i % 2 == 0 else CREAM, width=2)
    t = tiger_man().resize((26, 30), Image.NEAREST)
    img.alpha_composite(t, (39, 28))
    return img


SCALE = 6
CELL = 270


def label(d, x, y, title, notes):
    d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=YELLOW, outline=INK)
    d.text((x + 4, y + 1), title, font=FONT, fill=INK)
    for i, note in enumerate(notes):
        d.text((x, y + 18 + i * 13), note, font=FONT, fill=CREAM)


def figure(sheet, d, sprite, x, top):
    big = sprite.resize((sprite.width * SCALE, sprite.height * SCALE), Image.NEAREST)
    d.rectangle((x, top, x + TW * SCALE + 12, top + TH * SCALE + 6), fill=PANEL)
    sheet.alpha_composite(big, (x + (TW * SCALE + 12 - big.width) // 2, top + TH * SCALE + 6 - big.height))


def build():
    stages = [
        (raja(), "Raja  lv 15", ["as he is (approved look)", "hood, tracksuit, iron claws,", "a tail sewn on"]),
        (changing(), "the change", ["BugBeard's green glitch;", "he swells, the tracksuit", "tears, the hood is his head"]),
        (tiger_man(), "the tiger man", ["heavy and slouched (34x39),", "head low between the shoulders,", "hands at the knees, tracksuit rags"]),
        (tiger_man(wet=True), "soaked", ["the sprinklers come on:", "fur flat, ears down,", "he runs off yowling"]),
    ]
    width = 20 + CELL * len(stages)
    sheet = Image.new("RGBA", (width, 900), BG + (255,))
    d = ImageDraw.Draw(sheet)
    d.text((14, 10), "RAJA, THE TIGER MAN - BugBeard's crew, on Greblo's cruiser. Shown at 6x.", font=FONT, fill=CREAM)
    d.text((14, 26), "The Lastans' fight with him ends when the ship's sprinklers come on: he hates water.", font=FONT, fill=CREAM)
    top = 52
    SPRITES.mkdir(parents=True, exist_ok=True)
    x = 14
    for i, (sprite, title, notes) in enumerate(stages):
        sprite.save(SPRITES / f"stage_{i}.png")
        figure(sheet, d, sprite, x, top)
        label(d, x, top + TH * SCALE + 14, title, notes)
        x += CELL
    y = top + TH * SCALE + 80
    d.text((14, y), "proposed attacks in tiger form (not decided):", font=FONT, fill=CREAM)
    attacks = [
        (pounce_sketch(), "Pounce", ["an orange dashed line, then", "he leaps along it"]),
        (swipe_sketch(), "Claw swipes", ["three quick swipes in an", "arc in front of him"]),
        (roar_sketch(), "Roar", ["rings that push back and", "stagger whoever they reach"]),
    ]
    x = 14
    for sketch, title, notes in attacks:
        big = sketch.resize((sketch.width * 2, sketch.height * 2), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 20))
        label(d, x, y + 20 + big.height + 8, title, notes)
        x += big.width + 40
    # Beside the MC and Donat, at 3x, to show the size.
    y2 = y + 20 + 120 + 60
    d.text((14, y2), "at game size (3x), beside the MC and Donat:", font=FONT, fill=CREAM)
    strip = Image.new("RGBA", (150, 50), (58, 64, 84, 255))
    gx = 4
    for art in ("assets/art/player_plain.png", "assets/art/smokva/donat.png"):
        sprite = Image.open(ROOT / art).convert("RGBA")
        strip.alpha_composite(sprite, (gx, 48 - sprite.height))
        gx += sprite.width + 4
    for sprite in (raja(), tiger_man()):
        strip.alpha_composite(sprite, (gx, 48 - sprite.height))
        gx += sprite.width + 4
    big = strip.resize((strip.width * 3, strip.height * 3), Image.NEAREST)
    sheet.alpha_composite(big, (14, y2 + 18))
    return sheet.crop((0, 0, width, y2 + 18 + big.height + 14))


def main():
    OUT.parent.mkdir(parents=True, exist_ok=True)
    build().convert("RGB").save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
