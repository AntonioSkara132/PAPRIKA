#!/usr/bin/python3
"""The people of Dijkhaven, 16 x 24 like everybody else in the game: Veki's friend Joost, Captain
Kroon of the Police Fleet, BugBeard's men passing for sailors, the townsfolk at their work, and
those who give the city's jobs: the miller, the dock foreman, Griet and Sander.

Writes assets/art/dijkhaven/people/<name>.png and the sheet art/concepts/dijkhaven_cast.png.
"""
from pathlib import Path

from PIL import Image, ImageDraw

from create_otpornik_concept import INK, WHITE, sign
from create_bavarin_concept import NAVY, NAVY_LIGHT, GOLD, GOLD_DARK
from create_skamp_concept import person

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/dijkhaven/people"
SKIN = (220, 167, 120)
CHEESE, TILES, COPPER = (255, 212, 82), (226, 88, 60), (88, 178, 150)
BLOND, GREY, BROWN, BLACK, GINGER = (226, 190, 110), (206, 206, 210), (104, 66, 44), (44, 36, 44), (206, 104, 48)
LOCUST = (112, 150, 58)


def apron(c):
    return lambda d: (d.rectangle((6, 13, 9, 18), fill=c), d.line((6, 12, 6, 13), fill=c), d.line((9, 12, 9, 13), fill=c))


def cap(c, brim=None):
    def draw(d):
        d.rectangle((4, 1, 11, 3), fill=c)
        d.line((5, 0, 10, 0), fill=INK)
        d.line((4, 3, 12, 3), fill=brim or INK)
    return draw


def white_bonnet(d):
    d.rectangle((4, 1, 11, 3), fill=WHITE)
    d.line((5, 0, 10, 0), fill=INK)
    d.line((3, 4, 3, 6), fill=WHITE)
    d.point((4, 4), fill=WHITE)


def straw(d):
    d.rectangle((5, 1, 10, 2), fill=CHEESE)
    d.line((5, 0, 10, 0), fill=INK)
    d.line((2, 3, 13, 3), fill=CHEESE)
    d.line((2, 4, 4, 4), fill=INK)


def all_of(*fs):
    return lambda d: [f(d) for f in fs]


def joost():
    """Round, cheerful, blond moustache, a flat cap, a cheese under his arm."""
    img = person(BLOND, (232, 236, 240), (84, 74, 96), all_of(cap(TILES), apron(CHEESE)))
    d = ImageDraw.Draw(img)
    d.line((7, 8, 11, 8), fill=BLOND)
    for y in (13, 14, 15, 16):                      # his belly
        d.point((3, y), fill=INK)
        d.point((12, y), fill=INK)
    d.rectangle((4, 13, 5, 16), fill=(232, 236, 240))
    d.rectangle((10, 13, 11, 16), fill=(232, 236, 240))
    d.ellipse((10, 12, 15, 17), fill=CHEESE, outline=INK)
    d.point((12, 14), fill=(255, 240, 180))
    return img


def kroon():
    """Captain Kroon: a peaked navy cap, a grey-blond plait, gold on her shoulders, a short cape."""
    img = person((214, 190, 140), NAVY, (40, 44, 70), None)
    d = ImageDraw.Draw(img)
    d.rectangle((4, 0, 11, 2), fill=NAVY)
    d.line((4, 0, 11, 0), fill=INK)
    d.line((4, 3, 12, 3), fill=GOLD)
    d.point((8, 1), fill=GOLD)
    d.line((3, 5, 3, 13), fill=(214, 190, 140))     # the plait
    d.point((3, 14), fill=TILES)
    d.line((5, 11, 6, 11), fill=GOLD)
    d.line((9, 11, 10, 11), fill=GOLD)
    d.line((8, 12, 8, 16), fill=GOLD_DARK)
    d.line((4, 12, 4, 18), fill=NAVY_LIGHT)
    d.line((5, 17, 10, 17), fill=WHITE)
    return img


def pirate(kind):
    """BugBeard's men in borrowed sailors' clothes. What gives them away: a locust each."""
    if kind == "blade":
        img = person(BLACK, WHITE, (52, 62, 96), None)
        d = ImageDraw.Draw(img)
        for y in (12, 14, 16):
            d.line((6, y, 9, y), fill=(150, 50, 48))
        d.rectangle((4, 1, 11, 3), fill=(150, 50, 48))
        d.point((3, 4), fill=(150, 50, 48))
        d.line((5, 8, 10, 8), fill=BLACK)
    elif kind == "hook":
        img = person(GINGER, (70, 64, 84), (52, 44, 54), None)
        d = ImageDraw.Draw(img)
        d.rectangle((5, 8, 11, 10), fill=GINGER)
        d.line((7, 5, 9, 5), fill=INK)
        d.point((13, 17), fill=(214, 220, 230))
        d.point((14, 18), fill=(214, 220, 230))
        d.point((13, 19), fill=(214, 220, 230))
    else:
        img = person((86, 52, 36), (92, 34, 40), (60, 52, 50), None)
        d = ImageDraw.Draw(img)
        d.rectangle((4, 1, 11, 2), fill=(46, 44, 58))
        d.line((2, 3, 13, 3), fill=(46, 44, 58))
        d.line((5, 0, 10, 0), fill=INK)
        d.point((9, 9), fill=GOLD)
        d.line((6, 12, 9, 16), fill=(178, 128, 34))
    d.point((11, 11), fill=LOCUST)
    d.point((12, 10), fill=LOCUST)
    d.point((12, 11), fill=(70, 96, 38))
    return img


def cast():
    return {
        "joost": joost(), "kroon": kroon(),
        "pirate_blade": pirate("blade"), "pirate_hook": pirate("hook"), "pirate_hat": pirate("hat"),
        "innkeeper": person(GINGER, (66, 124, 108), (70, 58, 70), all_of(white_bonnet, apron(WHITE))),
        "corrie": person(GREY, (70, 84, 140), (60, 60, 84), white_bonnet),
        "huib": person(GREY, (134, 78, 60), (66, 60, 66), all_of(cap((70, 66, 80)), lambda d: d.rectangle((6, 8, 10, 9), fill=GREY))),
        "bram": person(BLOND, NAVY, (60, 60, 84), lambda d: (d.line((7, 12, 7, 15), fill=GOLD), d.point((9, 5), fill=WHITE))),
        "fenna": person(BROWN, (226, 120, 64), (52, 62, 96), cap(NAVY_LIGHT)),
        "herring": person(BROWN, (120, 176, 214), (70, 66, 84), all_of(white_bonnet, apron((200, 214, 226)))),
        "tulips": person(BLOND, (110, 172, 84), (96, 72, 56), all_of(straw, apron((250, 130, 170)))),
        "carrier": person(BROWN, WHITE, (60, 74, 120), all_of(straw, lambda d: d.line((6, 12, 9, 16), fill=TILES))),
        "docker": person(BLACK, (170, 104, 66), (60, 66, 90), cap(TILES)),
        "docker2": person(GINGER, (96, 120, 150), (84, 66, 56), cap((70, 66, 80))),
        "sweeper": person(GREY, (150, 160, 104), (80, 70, 70), cap(BROWN)),
        "lamplighter": person(BLACK, (246, 196, 78), (64, 60, 84), lambda d: (d.rectangle((5, 0, 10, 2), fill=(52, 48, 66)), d.line((3, 3, 12, 3), fill=INK))),
        "postie": person(GINGER, (196, 66, 56), (52, 56, 86), all_of(cap((196, 66, 56), GOLD), lambda d: d.rectangle((10, 14, 13, 18), fill=(150, 100, 60), outline=INK))),
        "washer": person(BLOND, (196, 150, 210), (80, 76, 110), all_of(white_bonnet, apron(WHITE))),
        "angler": person(GREY, (94, 130, 96), (90, 78, 70), straw),
        "child": person(GINGER, (255, 212, 82), (66, 104, 168), None),
        "gardener": person(BLACK, COPPER, (108, 78, 58), straw),
        "engineer": person(BROWN, (210, 214, 222), (150, 88, 54), lambda d: (d.rectangle((5, 3, 10, 4), fill=(196, 116, 64)), d.point((9, 4), fill=WHITE))),
        "police": person(BROWN, NAVY, (40, 44, 70), lambda d: (d.rectangle((5, 0, 10, 2), fill=NAVY), d.line((5, 2, 10, 2), fill=GOLD), d.point((7, 12), fill=GOLD))),
        # the city's jobs (DijkhavenJobs)
        "miller": person(GREY, (236, 230, 214), (120, 96, 70), all_of(cap(WHITE), apron((212, 204, 184)), flour)),
        "foreman": person(BROWN, (176, 62, 50), (60, 66, 90), all_of(cap(NAVY), lambda d: (d.line((7, 11, 7, 13), fill=GOLD), d.point((8, 13), fill=GOLD)))),
        "griet": person(GREY, (56, 50, 70), (44, 40, 56), all_of(white_bonnet, lambda d: (d.point((12, 12), fill=WHITE), d.point((13, 11), fill=WHITE), d.point((12, 13), fill=(110, 172, 84))))),
        "sander": person(BLACK, (84, 112, 76), (60, 52, 50), lambda d: (d.line((5, 11, 10, 11), fill=TILES), d.point((10, 12), fill=TILES))),
    }


def flour(d):
    """The miller is white to the elbows."""
    for x, y in ((5, 14), (10, 16), (7, 19), (9, 21)):
        d.point((x, y), fill=WHITE)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    people = cast()
    for name, img in people.items():
        img.putpixel((8, 6), (40, 44, 70, 255))     # person() gives the eye the shirt's colour
        img.save(OUT / f"{name}.png")
    big = [("joost", "JOOST, Veki's friend"), ("kroon", "CAPTAIN KROON"), ("pirate_blade", "BUGBEARD'S MEN"), ("pirate_hook", "(as sailors)"), ("pirate_hat", "(a locust each)")]
    sheet = Image.new("RGBA", (1100, 520), (234, 190, 162, 255))
    for i, (name, label) in enumerate(big):
        sheet.alpha_composite(people[name].resize((160, 240), Image.NEAREST), (30 + i * 214, 20))
        sign(sheet, 110 + i * 214, 268, label)
    rest = [n for n in people if n not in dict(big)]
    for i, name in enumerate(rest):
        x, y = 24 + i % 12 * 90, 296 + i // 12 * 112
        sheet.alpha_composite(people[name].resize((64, 96), Image.NEAREST), (x, y))
        sign(sheet, x + 32, y + 96, name)
    sheet.convert("RGB").save(ROOT / "art/concepts/dijkhaven_cast.png")


if __name__ == "__main__":
    main()
