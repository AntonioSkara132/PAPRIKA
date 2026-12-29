#!/usr/bin/python3
"""Draws Kalafat's people into assets/art/kalafat/people/ (KalafatWorld's NPCs).

Most are the plain player figure recoloured (create_skamp_concept.person, the same 16 x 24
figure as the other worlds' villagers) and told apart by what they wear and carry: hats,
aprons, tools, a net, a tray of fish. Breecia's existing townspeople and soldiers are reused
with a black mourning armband on the left arm. A "_seated" copy of a figure has its legs
folded under it, for the people on the square's benches.

Deterministic. Run with /usr/bin/python3, then import the PNGs with godot --headless --import.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

from create_skamp_concept import person
import create_kalafat_concept as k

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/art/kalafat/people"
PHOENIX = ROOT / "assets/art/phoenix"
INK = k.INK
MOURN = k.MOURN
SKIN = (220, 167, 120)

RED_COAT = (150, 40, 44)
NAVY = (44, 48, 80)
OILSKIN = (222, 182, 60)
LEATHER = (120, 78, 48)
OVERALL = (70, 74, 92)
GREY = (120, 116, 120)


def armband(img: Image.Image, row: float = 0.46, min_x: int = 0) -> Image.Image:
    """A black band round the left upper arm: the first two drawn pixels from column `min_x`
    on, in the two rows from `row` of the height down."""
    img = img.copy()
    px = img.load()
    w, h = img.size
    for y in (int(h * row), int(h * row) + 1):
        xs = [x for x in range(min_x, w) if px[x, y][3]]
        for x in xs[:2]:
            px[x, y] = MOURN + (255,)
    return img


def seated(img: Image.Image) -> Image.Image:
    """The figure sitting: the knees come forward over the shins, so the bottom five rows of
    the legs are cut and the shoes put back under the knees."""
    w, h = img.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(img.crop((0, 0, w, h - 7)), (0, 5))
    out.paste(img.crop((0, h - 2, w, h)), (0, h - 2))
    return out


def phoenix(name: str) -> Image.Image:
    return Image.open(PHOENIX / f"{name}.png").convert("RGBA")


# ---------- the new figures ----------

def newspaper_seller():
    return k.newspaper_seller()


def officer(hair=(60, 40, 30), seed=0):
    """A fleet officer: red coat, gold epaulettes, white cross-belt, a sabre at the hip."""
    def extra(d):
        d.rectangle((3, 9, 4, 10), fill=k.GOLD)
        d.rectangle((11, 9, 12, 10), fill=k.GOLD)
        d.line((5, 10, 10, 15), fill=k.WHITE)
        d.line((12, 14, 14, 21), fill=k.STEEL)
        d.point((12, 14), fill=k.GOLD)
        if seed % 2:
            d.rectangle((5, 1, 10, 2), fill=NAVY, outline=INK)       # a peaked cap
            d.line((4, 3, 11, 3), fill=INK)
    return armband(person(hair, RED_COAT, (40, 36, 44), extra))


def clerk(hair=(30, 26, 30)):
    """A clerk: white shirt, black waistcoat, sleeve guards, a pen behind the ear."""
    def extra(d):
        d.rectangle((6, 10, 9, 15), fill=(40, 36, 44))
        d.rectangle((3, 13, 4, 15), fill=(40, 36, 44))
        d.rectangle((11, 13, 12, 15), fill=(40, 36, 44))
        d.line((11, 3, 12, 1), fill=k.PAPER)
    return armband(person(hair, k.WHITE, (52, 48, 56), extra))


def shipwright():
    """A master shipwright: leather apron, flat cap, a wooden mallet."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=(80, 70, 64), outline=INK)
        d.rectangle((6, 11, 9, 18), fill=LEATHER)
        d.rectangle((13, 12, 15, 14), fill=k.WOOD, outline=INK)
        d.line((13, 15, 13, 18), fill=k.WOOD_DARK)
    return armband(person((200, 196, 190), (150, 60, 60), (60, 56, 52), extra))


def riveter():
    """A riveter: yellow hard hat, soot on the face, a hammer and a bag of rivets."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=k.HAZARD, outline=INK)
        d.point((6, 7), fill=(90, 80, 80))
        d.point((9, 8), fill=(90, 80, 80))
        d.line((13, 11, 13, 17), fill=k.WOOD_DARK)
        d.rectangle((12, 10, 14, 11), fill=k.STEEL_DARK)
        d.rectangle((1, 15, 3, 18), fill=LEATHER, outline=INK)
    return armband(person((30, 26, 30), OVERALL, (60, 60, 70), extra))


def crane_man():
    """A crane man: orange hard hat and a hazard-striped vest."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=(220, 120, 40), outline=INK)
        for y in (11, 14):
            d.line((5, y, 10, y), fill=k.HAZARD)
    return armband(person((60, 40, 30), (60, 56, 70), (50, 48, 56), extra))


def plate_carrier():
    """A worker with a steel plate on his shoulder."""
    def extra(d):
        d.rectangle((1, 6, 9, 9), fill=k.STEEL, outline=INK)
        d.line((2, 7, 8, 7), fill=(190, 194, 206))
    return armband(person((140, 96, 60), (110, 40, 40), (60, 56, 52), extra))


def fuel_man():
    """A fuel man: oily overalls and a red fuel can."""
    def extra(d):
        d.point((7, 13), fill=k.TAR)
        d.point((8, 15), fill=k.TAR)
        d.rectangle((12, 14, 15, 19), fill=k.FLAG, outline=INK)
        d.point((13, 13), fill=INK)
    return armband(person((30, 26, 30), (60, 64, 80), (40, 40, 52), extra))


def dock_hand(seed=0):
    """A dock hand: knitted cap and a coil of rope on the shoulder."""
    def extra(d):
        d.rectangle((5, 1, 10, 3), fill=(110, 40, 40) if seed % 2 else (60, 64, 80), outline=INK)
        d.ellipse((10, 8, 15, 13), outline=k.HEMP, width=2)
    return armband(person((60, 40, 30), (90, 96, 110), (60, 56, 52), extra))


def fisherman():
    """A fisherman: yellow sou'wester and oilskin, a net over the arm."""
    def extra(d):
        d.rectangle((3, 1, 12, 3), fill=OILSKIN, outline=INK)
        d.line((3, 4, 12, 4), fill=OILSKIN)
        for x in range(12, 16, 2):
            d.line((x, 12, x, 18), fill=(150, 140, 110))
        d.line((12, 14, 15, 14), fill=(150, 140, 110))
        d.line((12, 17, 15, 17), fill=(150, 140, 110))
    return person((200, 196, 190), OILSKIN, (60, 60, 70), extra)


def ferryman():
    """The ferryman: a white-topped skipper's cap and a striped shirt."""
    def extra(d):
        d.rectangle((5, 1, 10, 2), fill=k.WHITE, outline=INK)
        d.line((4, 3, 11, 3), fill=INK)
        for y in (11, 13, 15):
            d.line((5, y, 10, y), fill=NAVY)
    return armband(person((60, 40, 30), k.WHITE, NAVY, extra))


def porter():
    """A cargo porter with a sack on his back."""
    def extra(d):
        d.ellipse((0, 7, 6, 15), fill=k.HEMP, outline=INK)
        d.line((2, 9, 4, 9), fill=k.WOOD)
    return person((30, 26, 30), (120, 100, 80), (70, 66, 60), extra)


def fish_seller():
    """The fish seller: headscarf, white apron and a tray of fish."""
    def extra(d):
        d.rectangle((5, 1, 10, 4), fill=(150, 60, 60), outline=INK)
        d.rectangle((6, 11, 9, 18), fill=k.WHITE)
        d.rectangle((1, 13, 14, 15), fill=k.WOOD, outline=INK)
        for x in (3, 7, 11):
            d.line((x, 12, x + 2, 12), fill=(170, 180, 190))
    return armband(person((60, 40, 30), (70, 60, 70), (50, 44, 52), extra))


def signalman():
    """The tower signalman: white cap, a red and a white signal flag."""
    def extra(d):
        d.rectangle((5, 1, 10, 3), fill=k.WHITE, outline=INK)
        d.line((1, 6, 1, 13), fill=k.WOOD_DARK)
        d.rectangle((2, 6, 4, 8), fill=k.FLAG)
        d.line((14, 6, 14, 13), fill=k.WOOD_DARK)
        d.rectangle((11, 6, 13, 8), fill=k.WHITE)
    return armband(person((140, 96, 60), NAVY, (40, 36, 44), extra))


def armourer():
    """The armourer: grey beard, leather apron, a sword held up to the light."""
    def extra(d):
        d.rectangle((6, 7, 9, 8), fill=(200, 196, 190))
        d.rectangle((6, 11, 9, 18), fill=LEATHER)
        d.line((14, 4, 14, 14), fill=k.STEEL)
        d.line((13, 14, 15, 14), fill=k.GOLD)
    return armband(person((200, 196, 190), (90, 70, 56), (60, 56, 52), extra))


def smith():
    """The smith: bare arms, leather apron, a hammer."""
    def extra(d):
        d.rectangle((5, 10, 10, 17), fill=LEATHER)
        d.rectangle((12, 9, 15, 11), fill=k.STEEL_DARK, outline=INK)
        d.line((13, 12, 13, 17), fill=k.WOOD_DARK)
    return armband(person((30, 26, 30), SKIN, (60, 56, 52), extra))


def candle_woman():
    """A woman in a black headscarf holding a lit candle."""
    def extra(d):
        d.rectangle((4, 1, 11, 5), fill=MOURN, outline=INK)
        d.line((13, 10, 13, 13), fill=k.WHITE)
        d.point((13, 9), fill=k.GLOW)
    return person((60, 40, 30), (40, 36, 44), (40, 36, 44), extra)


def merchant():
    """A merchant: brown coat, a hat with a band, a ledger under the arm."""
    def extra(d):
        d.rectangle((4, 0, 11, 3), fill=(70, 50, 40), outline=INK)
        d.line((4, 2, 11, 2), fill=k.FLAG)
        d.rectangle((12, 12, 15, 16), fill=(90, 40, 40), outline=INK)
    return armband(person((60, 40, 30), (110, 80, 56), (60, 50, 44), extra))


def student():
    """A young townsman reading the notices: a scarf, a satchel."""
    def extra(d):
        d.line((5, 9, 10, 9), fill=k.FLAG)
        d.rectangle((11, 14, 14, 17), fill=LEATHER, outline=INK)
    return armband(person((180, 130, 70), (70, 60, 70), (50, 48, 56), extra))


def lenovijan_worker():
    """An old Lenovijan worker: a grey cap, a patched jacket, no armband."""
    def extra(d):
        d.rectangle((4, 1, 11, 3), fill=GREY, outline=INK)
        d.point((6, 13), fill=(130, 120, 104))
        d.point((9, 12), fill=(90, 96, 110))
    return person((200, 196, 190), (90, 96, 110), (70, 66, 60), extra)


FIGURES = {
    "newspaper_seller": newspaper_seller,
    "officer_0": lambda: officer((60, 40, 30), 0),
    "officer_1": lambda: officer((200, 196, 190), 1),
    "officer_2": lambda: officer((30, 26, 30), 1),
    "clerk_0": lambda: clerk((30, 26, 30)),
    "clerk_1": lambda: clerk((140, 96, 60)),
    "shipwright": shipwright,
    "riveter": riveter,
    "crane_man": crane_man,
    "plate_carrier": plate_carrier,
    "fuel_man": fuel_man,
    "dock_hand_0": lambda: dock_hand(0),
    "dock_hand_1": lambda: dock_hand(1),
    "fisherman": fisherman,
    "ferryman": ferryman,
    "porter": porter,
    "fish_seller": fish_seller,
    "signalman": signalman,
    "armourer": armourer,
    "smith": smith,
    "candle_woman": candle_woman,
    "merchant": merchant,
    "student": student,
    "lenovijan_worker": lenovijan_worker,
}
# Breecia's existing people, with the mourning armband.
REUSED = {f"citizen_{n}": f"citizen_{n}" for n in range(8)}
REUSED.update({"worker": "worker", "sentry_guard": "ky_guard", "sentry_cossack": "soldier_cossack",
               "sentry_archer": "soldier_chokha", "sentry_sergeant": "ky_stairs_sergeant"})
# The six hackers behind Bojko on the square: the former KinderYouth pupils the
# squad fought on the crater galleries in the storm (KyHackers). Their
# 24 x 36 figures carry staffs and halberds on the left, so the band is looked for
# from column 6 on, on the upper arm just below the shoulder.
HACKERS = ("csikos", "hutsul", "ie", "kapa", "sukman", "valach")
SEATED = ["citizen_0", "citizen_2", "citizen_4", "citizen_6", "candle_woman", "student", "merchant"]


# Bojko on the square: his Phoenix sprite (assets/art/phoenix/bojko.png) with the white KUD
# coat turned into a buttoned black mourning coat, and the same coat open over the obsidian
# plate of Gregorio's Istrator armour, for the reveal in the duel with Malko. The plate's
# colours are those of tools/create_gregorio_armour_concept.py (gregorio_summit.png).
BOJKO_COAT = (40, 36, 46)
BOJKO_COAT_EDGE = (70, 64, 78)
BOJKO_BUTTON = (150, 140, 120)
OBSIDIAN = (34, 28, 40)
OBS_MID = (54, 46, 64)
OBS_SHEEN = (96, 86, 132)
SEAM = (196, 40, 44)
KUD_WHITE = (242, 238, 228)
KUD_RED = (184, 38, 42)
KUD_DARK_RED = (128, 24, 32)


def bojko_mourning() -> Image.Image:
    """The white KUD coat (rows 22-31) dyed black; its red braid becomes dark grey and the
    braid's dark red knots become buttons."""
    img = phoenix("bojko")
    px = img.load()
    for y in range(22, 32):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if (r, g, b) == KUD_WHITE:
                px[x, y] = BOJKO_COAT + (255,)
            elif (r, g, b) == KUD_RED:
                px[x, y] = BOJKO_COAT_EDGE + (255,)
            elif (r, g, b) == KUD_DARK_RED:
                px[x, y] = BOJKO_BUTTON + (255,)
    return img


def bojko_kizaru() -> Image.Image:
    """The mourning coat thrown open: its fronts stay at columns 9 and 14, the sleeves and
    hands as they were, and between them the obsidian cuirass with a red seam down the
    middle and across the chest, the faulds below it, and plated legs."""
    img = bojko_mourning()
    px = img.load()
    for y in range(22, 32):
        for x in range(10, 14):
            px[x, y] = (OBS_MID if y < 28 else OBSIDIAN) + (255,)
    for x in (9, 14):
        for y in range(22, 32):
            px[x, y] = BOJKO_COAT_EDGE + (255,)
    for y in range(22, 27):
        px[10, y] = OBS_SHEEN + (255,)
    for y in range(22, 28):
        px[12, y] = SEAM + (255,)
    for x in range(10, 14):
        px[x, 24] = SEAM + (255,)
        px[x, 28] = SEAM + (255,)
    px[11, 30] = OBS_MID + (255,)
    px[13, 30] = OBS_MID + (255,)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, draw in FIGURES.items():
        made[name] = draw()
    for name, source in REUSED.items():
        made[name] = armband(phoenix(source))
    for name in HACKERS:
        made[f"hacker_{name}"] = armband(phoenix(f"ky_{name}"), 0.64, 6)
    made["bojko_mourning"] = bojko_mourning()
    made["bojko_kizaru"] = bojko_kizaru()
    # Whoever is beaten in the duel stays down on one knee where he fell.
    made["malko_kneeling"] = seated(phoenix("malko"))
    made["bojko_kizaru_kneeling"] = seated(made["bojko_kizaru"])
    for name in SEATED:
        made[name + "_seated"] = seated(made[name])
    for name, img in made.items():
        img.save(OUT / f"{name}.png")
    print(f"{len(made)} figures in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
