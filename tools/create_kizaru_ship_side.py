#!/usr/bin/env python3
"""Side view of Dvornik's Istrator ship (ship C) for when it stands on the Smokva pad.

The ship battle uses the top view in assets/art/ship_battle/kizaru_ship.png. This is the
same ship seen from the side, nose right, drawn at the scale of the parked Lasta
(assets/art/otpornik/lasta.png, 220x112), and a little longer than her.

Writes:
  assets/art/smokva/kizaru_ship_side.png          the ship standing on its legs
  assets/art/smokva/kizaru_ship_side_damaged.png  the same after the fight, plates loose, scorched
  art/concepts/kizaru_ship_side_concept.png       both at 3x, the top view for comparison,
                                                  and a mock-up on the Smokva pad
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/smokva"
CONCEPT = ROOT / "art/concepts/kizaru_ship_side_concept.png"

W, H = 244, 108

# The colours of the top-view sprite, so both views read as one ship.
INK = (28, 23, 48)
GOLD = (246, 200, 64)
GOLD_DARK = (178, 128, 34)
GOLD_LIGHT = (255, 226, 120)
SHINE = (255, 250, 222)
NAVY = (44, 52, 92)
NAVY_DARK = (30, 34, 64)
NAVY_LIGHT = (70, 82, 132)
WHITE = (246, 244, 236)
WHITE_SHADE = (230, 226, 210)
GLASS = (170, 210, 230)
STEEL = (104, 104, 116)
STEEL_DARK = (70, 68, 78)
SOOT = (52, 46, 58)
SOOT_LIGHT = (86, 78, 88)
FIRE = (240, 140, 60)


def hull_shape():
    """The hull outline: a long body with a pointed nose on the right."""
    return [(30, 34), (176, 34), (196, 38), (214, 46), (234, 56), (214, 64), (196, 70), (176, 74), (30, 74), (24, 64), (24, 44)]


def draw_ship(damaged=False):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Landing legs first, so the hull covers their tops.
    for x in (52, 112, 168):
        d.polygon([(x, 72), (x + 6, 72), (x + 10, 96), (x + 4, 96)], fill=NAVY_DARK, outline=INK)
        d.rectangle((x - 2, 96, x + 16, 100), fill=STEEL, outline=INK)

    # The navy cape: two fins at the stern sweeping back and down like a cape in the wind.
    d.polygon([(34, 36), (4, 14), (0, 18), (16, 40), (24, 46)], fill=NAVY, outline=INK)
    d.polygon([(34, 70), (6, 92), (2, 86), (14, 66), (24, 60)], fill=NAVY, outline=INK)
    d.line([(28, 38), (8, 20)], fill=NAVY_LIGHT)
    d.line([(26, 68), (8, 86)], fill=NAVY_LIGHT)
    d.line([(30, 40), (12, 26)], fill=GOLD_DARK)
    # Engine nozzles at the back.
    for y in (42, 52, 62):
        d.rectangle((14, y, 24, y + 6), fill=STEEL_DARK, outline=INK)
        d.rectangle((15, y + 2, 17, y + 4), fill=FIRE if not damaged else SOOT)

    # Hull.
    d.polygon(hull_shape(), fill=GOLD, outline=INK)
    d.line([(30, 36), (176, 36)], fill=GOLD_LIGHT)
    d.line([(30, 37), (176, 37)], fill=SHINE)
    d.polygon([(26, 66), (196, 66), (176, 73), (30, 73)], fill=GOLD_DARK)
    # The navy stripe along the side, with a gold pinstripe.
    d.rectangle((30, 52, 200, 57), fill=NAVY)
    d.line([(30, 54), (200, 54)], fill=GOLD_LIGHT)
    # Plate seams.
    for x in (56, 84, 112, 140, 168):
        d.line([(x, 38), (x, 51)], fill=GOLD_DARK)
        d.line([(x, 58), (x, 65)], fill=GOLD_DARK)
    # Round portholes with gold rims.
    for x in (66, 94, 122, 150):
        d.ellipse((x - 4, 41, x + 4, 49), fill=GOLD_DARK, outline=INK)
        d.ellipse((x - 2, 43, x + 2, 47), fill=NAVY_LIGHT)
        d.point((x - 1, 44), fill=GLASS)
    # The cockpit: a navy window behind the nose.
    d.polygon([(184, 40), (200, 42), (212, 50), (184, 50)], fill=NAVY_DARK, outline=INK)
    d.line([(190, 42), (198, 48)], fill=GLASS)
    # The nose cone, a brighter gold point.
    d.polygon([(214, 46), (234, 56), (214, 64)], fill=GOLD_LIGHT, outline=INK)

    # The crest along the spine, navy and white like a helmet plume.
    crest = [(48, 34), (60, 22), (150, 18), (172, 24), (180, 34)]
    d.polygon(crest, fill=NAVY, outline=INK)
    for i, x in enumerate(range(64, 168, 8)):
        top = 22 if x < 150 else 24
        d.rectangle((x, top, x + 3, 32), fill=WHITE if i % 2 == 0 else WHITE_SHADE)
    d.line([(60, 22), (150, 18)], fill=GOLD_LIGHT)
    # A pennant mast at the top of the crest.
    d.line([(150, 18), (150, 6)], fill=INK)
    d.polygon([(151, 6), (164, 9), (151, 12)], fill=NAVY_LIGHT, outline=INK)

    # The engine pod on this side, a round gold capsule slung under the hull.
    d.rounded_rectangle((86, 66, 136, 80), radius=7, fill=GOLD, outline=INK)
    d.line([(92, 68), (130, 68)], fill=SHINE)
    d.line([(90, 77), (132, 77)], fill=GOLD_DARK)
    d.rectangle((80, 69, 86, 77), fill=STEEL_DARK, outline=INK)
    d.line([(100, 66), (100, 74)], fill=INK)
    d.line([(122, 66), (122, 74)], fill=INK)

    # The crossbow arms over the bow, swept forward past the nose, with the string.
    d.line([(204, 40), (218, 26), (236, 22)], fill=INK, width=3)
    d.line([(204, 40), (218, 26), (236, 22)], fill=GOLD_DARK, width=1)
    d.line([(204, 70), (218, 84), (236, 88)], fill=INK, width=3)
    d.line([(204, 70), (218, 84), (236, 88)], fill=GOLD_DARK, width=1)
    d.line([(236, 22), (226, 55), (236, 88)], fill=WHITE_SHADE)

    # The ramp, folded up against the hull by the middle leg.
    d.rectangle((150, 58, 168, 72), fill=STEEL, outline=INK)
    d.line([(152, 62), (166, 62)], fill=STEEL_DARK)
    d.line([(152, 66), (166, 66)], fill=STEEL_DARK)
    # Name on the stern plate.
    for i, x in enumerate(range(36, 52, 3)):
        d.rectangle((x, 60, x + 1, 63), fill=NAVY_DARK)

    if damaged:
        _damage(img, d)
    return img


def _damage(img, d):
    """Scorch marks, a plate hanging off, a broken crossbow arm, a dent in the crest."""
    for cx, cy, r in ((70, 60, 9), (128, 44, 7), (190, 62, 6), (44, 46, 6)):
        d.ellipse((cx - r, cy - r // 2, cx + r, cy + r // 2), fill=SOOT)
        d.ellipse((cx - r // 2, cy - r // 4, cx + r // 2, cy + r // 4), fill=SOOT_LIGHT)
    # A gold plate hanging loose by one corner.
    d.polygon([(112, 52), (126, 52), (130, 66), (118, 70)], fill=GOLD_DARK, outline=INK)
    d.rectangle((112, 40, 126, 51), fill=NAVY_DARK, outline=INK)
    # The upper crossbow arm snapped.
    d.line([(204, 40), (218, 26), (236, 22)], fill=(0, 0, 0, 0), width=3)
    d.line([(204, 40), (214, 30)], fill=INK, width=3)
    d.line([(214, 30), (220, 38)], fill=INK, width=3)
    d.line([(214, 30), (220, 38)], fill=GOLD_DARK)
    # A bite out of the crest.
    d.polygon([(118, 19), (126, 28), (134, 19)], fill=(0, 0, 0, 0))
    d.line([(118, 19), (126, 28), (134, 19)], fill=INK)
    # Smoke rising from the stern.
    for i, (x, y, r) in enumerate(((26, 30, 6), (20, 22, 7), (26, 12, 8), (18, 4, 6))):
        d.ellipse((x - r, y - r, x + r, y + r), fill=(SOOT_LIGHT if i % 2 else (110, 104, 116)) + (220,), outline=SOOT)


def mockup(side):
    """The ship on the Smokva pad, beside the bar, at the game's 2x map scale."""
    outside = Image.open(OUT / "outside.png").convert("RGBA")
    scene = outside.resize((outside.width * 2, outside.height * 2), Image.NEAREST)
    # The Istrator ship where the Lasta usually stands; she is still in the air on the hook's chain.
    scene.alpha_composite(side, (32, 270))
    return scene.crop((0, 120, 640, 480))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    whole = draw_ship(False)
    hurt = draw_ship(True)
    whole.save(OUT / "kizaru_ship_side.png")
    hurt.save(OUT / "kizaru_ship_side_damaged.png")

    top = Image.open(ROOT / "assets/art/ship_battle/kizaru_ship.png").convert("RGBA")
    pad = mockup(hurt)
    sheet = Image.new("RGBA", (W * 3 * 2 + 60, 20 + H * 3 + 30 + top.height * 3 + 30 + pad.height * 2 + 30 - 160), (22, 20, 36, 255))
    d = ImageDraw.Draw(sheet)
    d.text((20, 6), "ISTRATOR SHIP C, SIDE VIEW (for the Smokva pad). Left: as it lifts off. Right: after the fight, coming down.", fill=WHITE)
    sheet.alpha_composite(whole.resize((W * 3, H * 3), Image.NEAREST), (20, 22))
    sheet.alpha_composite(hurt.resize((W * 3, H * 3), Image.NEAREST), (40 + W * 3, 22))
    y = 22 + H * 3 + 10
    d.text((20, y), "Top view used in the ship battle (3x), for comparison:", fill=WHITE)
    sheet.alpha_composite(top.resize((top.width * 3, top.height * 3), Image.NEAREST), (20, y + 16))
    y += 16 + top.height * 3 + 14
    d.text((20, y), "Mock-up at 2x: the damaged ship on the Smokva pad, where the Lasta usually stands.", fill=WHITE)
    sheet.alpha_composite(pad.resize((pad.width * 2, pad.height * 2), Image.NEAREST), (20, y + 16))
    sheet.save(CONCEPT)


if __name__ == "__main__":
    main()
