#!/usr/bin/python3
"""Mašnica's packing room behind her gift shop in Dijkhaven, and everything MasnicaGame moves
about in it.

room() gives the empty room with its floor mask, props() what stands in it as [foot, sprite,
left, solid depth]; build_dijkhaven_world.py uses both for the area "wrap". main() writes the
moving art (presents, ribbons, the biting present, the parcels people end up in) into
assets/art/dijkhaven/gifts/, which build_dijkhaven_world.py does not clear, and
art/concepts/masnica_room.png.
"""
from pathlib import Path
import random

from PIL import Image, ImageDraw

from create_otpornik_concept import INK, WHITE, canvas
from create_bavarin_concept import GOLD, GOLD_DARK, WOOD, WOOD_DARK
from create_dijkhaven_map import CHEESE, PLANK, light

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/dijkhaven/gifts"
W, H, WALL = 520, 332, 86
PAPERS = {"red": (214, 58, 62), "blue": (74, 112, 214), "green": (62, 150, 88), "yellow": (240, 196, 66),
          "purple": (142, 84, 184), "white": (238, 236, 244), "orange": (236, 134, 52)}
RIBBONS = {"gold": (248, 206, 84), "silver": (196, 206, 224), "red": (222, 52, 60)}
WALLPAPER, WALLPAPER_2 = (150, 112, 164), (138, 100, 152)
FLOOR, FLOOR_2, FLOOR_LINE = (150, 104, 84), (142, 97, 78), (112, 74, 62)
RUG, RUG_2 = (120, 44, 70), (150, 60, 86)


def dark(c, k=.25):
    return tuple(int(v * (1 - k)) for v in c)


def bow(d, x, y, c, s=4):
    d.polygon([(x, y), (x - s, y - s + 1), (x - s, y + s - 1)], fill=c, outline=INK)
    d.polygon([(x, y), (x + s, y - s + 1), (x + s, y + s - 1)], fill=c, outline=INK)
    d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=dark(c), outline=INK)


def present(w, h, paper, ribbon, pattern="dots", with_bow=True, seed=0):
    """A present: the lid (a third of it), the body, a ribbon both ways."""
    top = 7 if with_bow else 0
    img, d = canvas(w, h + top)
    lid = top + max(5, h // 3)
    d.rectangle((1, lid, w - 2, h + top - 1), fill=dark(paper, .12), outline=INK)
    d.rectangle((0, top, w - 1, lid), fill=paper, outline=INK)
    d.line((1, top + 1, w - 2, top + 1), fill=light(paper, .4))
    mark = light(paper, .45) if sum(paper) < 640 else (200, 160, 210)
    for y in range(lid + 3, h + top - 2, 4):
        for x in range(4 + (y // 4 % 2) * 3, w - 3, 6):
            if pattern == "dots":
                d.point((x, y), fill=mark)
            elif pattern == "stripes":
                d.line((x, y - 1, x, y + 1), fill=mark)
            else:
                d.line((x - 1, y, x + 1, y), fill=mark)
                d.line((x, y - 1, x, y + 1), fill=mark)
    c = w // 2
    d.rectangle((c - 1, top + 1, c + 1, h + top - 2), fill=ribbon)
    d.line((c + 1, top + 1, c + 1, h + top - 2), fill=dark(ribbon))
    d.line((2, (lid + h + top) // 2, w - 3, (lid + h + top) // 2), fill=ribbon)
    if with_bow:
        bow(d, c, top - 1, ribbon, 5)
    return img


def heap(seed, w=74, h=54, n=11):
    """A heap of presents nobody will ever open."""
    rng = random.Random(seed)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    papers = list(PAPERS.values())
    items = []
    for i in range(n):
        s = rng.randint(14, 26)
        row = i % 3
        foot = h - 1 - row * 13 - rng.randint(0, 3)
        span = max(1, w - s - row * 18)
        items.append((foot, row * 9 + rng.randint(0, span - 1), s, rng.randint(11, 18)))
    for foot, x, s, tall in sorted(items):
        p = present(s, tall, rng.choice(papers), rng.choice(list(RIBBONS.values())), rng.choice(["dots", "stripes", "plus"]), rng.random() < .6)
        img.alpha_composite(p, (min(x, w - s), max(0, foot - p.height + 1)))
    return img


def roll(d, x, y, c, w=6, h=22):
    d.rectangle((x, y, x + w, y + h), fill=c, outline=INK)
    d.line((x + 2, y + 2, x + 2, y + h - 2), fill=light(c, .4))
    d.ellipse((x + 1, y - 2, x + w - 1, y + 2), fill=light(c, .6), outline=INK)


def shelf(w, seed):
    """Rolls of paper standing in a rack, spools of ribbon under them."""
    rng = random.Random(seed)
    img, d = canvas(w, 62)
    d.rectangle((0, 2, w - 1, 61), fill=WOOD_DARK, outline=INK)
    d.rectangle((3, 5, w - 4, 34), fill=(66, 44, 52))
    papers = list(PAPERS.values())
    for x in range(5, w - 10, 8):
        roll(d, x, 10 + rng.randint(0, 6), rng.choice(papers), 6, 23)
    d.rectangle((0, 34, w - 1, 38), fill=PLANK, outline=INK)
    for x in range(5, w - 13, 14):
        c = rng.choice(papers + list(RIBBONS.values()))
        d.ellipse((x, 41, x + 11, 52), fill=c, outline=INK)
        d.ellipse((x + 4, 45, x + 7, 48), fill=WHITE, outline=INK)
        d.line((x + 10, 48, x + 12, 58), fill=c)
    d.rectangle((0, 56, w - 1, 61), fill=PLANK, outline=INK)
    return img


def bench():
    """The packing bench: a half-wrapped goose of a parcel, tape, shears as long as an arm."""
    img, d = canvas(104, 48)
    for x in (4, 92):
        d.rectangle((x, 24, x + 7, 47), fill=WOOD_DARK, outline=INK)
    d.rectangle((0, 16, 103, 28), fill=WOOD, outline=INK)
    d.line((1, 18, 102, 18), fill=light(WOOD, .3))
    d.polygon([(8, 16), (34, 13), (44, 16), (40, 34), (30, 27), (14, 33)], fill=PAPERS["blue"], outline=INK)
    for x, y in ((16, 19), (24, 17), (32, 20), (20, 24), (35, 25)):
        d.point((x, y), fill=WHITE)
    d.ellipse((14, 3, 34, 16), fill=PAPERS["yellow"], outline=INK)
    d.line((24, 4, 24, 15), fill=RIBBONS["red"])
    d.ellipse((50, 9, 60, 17), fill=(214, 190, 150), outline=INK)
    d.ellipse((53, 11, 57, 15), fill=INK)
    d.line((66, 12, 98, 8), fill=INK, width=3)
    d.line((66, 9, 98, 13), fill=INK, width=3)
    d.line((76, 11, 97, 8), fill=(214, 220, 234))
    d.line((76, 10, 97, 13), fill=(168, 176, 196))
    for y in (5, 13):
        d.ellipse((60, y - 1, 69, y + 6), outline=RIBBONS["red"], width=2)
    return img


def lamp():
    img, d = canvas(16, 58)
    d.rectangle((7, 14, 8, 55), fill=GOLD_DARK, outline=INK)
    d.ellipse((3, 52, 12, 57), fill=GOLD_DARK, outline=INK)
    d.polygon([(4, 2), (11, 2), (15, 15), (0, 15)], fill=CHEESE, outline=INK)
    d.line((5, 3, 2, 14), fill=(255, 246, 200))
    d.line((3, 16, 3, 19), fill=RIBBONS["red"])
    d.line((12, 16, 12, 20), fill=RIBBONS["red"])
    return img


def dummy():
    """A dressmaker's dummy, wrapped for practice."""
    img, d = canvas(22, 46)
    d.rectangle((10, 34, 11, 43), fill=WOOD_DARK, outline=INK)
    d.ellipse((4, 41, 17, 45), fill=WOOD_DARK, outline=INK)
    d.ellipse((7, 3, 14, 11), fill=(224, 206, 184), outline=INK)
    d.polygon([(4, 12), (17, 12), (19, 22), (15, 36), (6, 36), (2, 22)], fill=PAPERS["green"], outline=INK)
    for y in range(15, 34, 4):
        for x in range(6, 16, 4):
            d.point((x + y // 4 % 2, y), fill=WHITE)
    d.line((10, 12, 10, 36), fill=RIBBONS["gold"], width=2)
    d.line((3, 23, 18, 23), fill=RIBBONS["gold"], width=2)
    bow(d, 10, 23, RIBBONS["gold"], 5)
    return img


def floor_mask():
    """The open floor: no straight sides, the heaps push into it."""
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.polygon([(30, WALL + 6), (490, WALL + 6), (506, 130), (500, 176), (510, 222), (492, 266), (440, 292), (390, 300), (300, 306),
               (296, 330), (224, 330), (220, 306), (140, 302), (84, 294), (30, 268), (12, 224), (22, 178), (12, 132)], fill=255)
    return mask


def room():
    img = Image.new("RGBA", (W, H), (28, 23, 48, 255))
    base = Image.new("RGBA", (W, H), FLOOR + (255,))
    d = ImageDraw.Draw(base)
    for i, y in enumerate(range(WALL, H, 11)):
        d.rectangle((0, y, W, y + 10), fill=FLOOR if i % 2 else FLOOR_2)
        d.line((0, y + 10, W, y + 10), fill=FLOOR_LINE)
        for x in range(30 + i * 41 % 100, W, 100):
            d.line((x, y, x, y + 10), fill=FLOOR_LINE)
    # the round rug she plays on
    cx, cy = W // 2, 196
    d.ellipse((cx - 196, cy - 74, cx + 196, cy + 74), fill=RUG, outline=INK)
    d.ellipse((cx - 188, cy - 69, cx + 188, cy + 69), outline=GOLD_DARK, width=2)
    d.ellipse((cx - 170, cy - 61, cx + 170, cy + 61), fill=RUG_2)
    d.ellipse((cx - 110, cy - 38, cx + 110, cy + 38), outline=RUG, width=3)
    # scraps of paper and curls of ribbon on the boards
    rng = random.Random(77)
    papers = list(PAPERS.values())
    for _ in range(120):
        x, y = rng.randint(16, W - 16), rng.randint(WALL + 10, H - 22)
        c = rng.choice(papers)
        if rng.random() < .6:
            d.polygon([(x, y), (x + rng.randint(2, 5), y - 1), (x + 3, y + rng.randint(1, 3))], fill=c)
        else:
            d.arc((x, y, x + 7, y + 5), rng.randint(0, 180), rng.randint(200, 340), fill=c)
    mask = floor_mask()
    from PIL import ImageFilter
    img.paste(base, (0, 0), mask.filter(ImageFilter.MaxFilter(15)))
    d = ImageDraw.Draw(img)
    # the wall: striped paper, a rail, ribbon looped along it
    d.polygon([(10, 12), (W - 11, 12), (W - 5, WALL), (4, WALL)], fill=WALLPAPER, outline=INK)
    for x in range(20, W - 14, 16):
        d.rectangle((x, 13, x + 7, WALL - 1), fill=WALLPAPER_2)
        d.point((x + 11, 30), fill=GOLD)
        d.point((x + 11, 52), fill=GOLD)
    d.rectangle((6, WALL - 9, W - 7, WALL), fill=WOOD_DARK, outline=INK)
    for i, x in enumerate(range(12, W - 40, 62)):
        d.arc((x, -8, x + 62, 34), 10, 170, fill=RIBBONS["red"], width=2)
        bow(d, x + 62 if x + 62 < W - 14 else x + 58, 15, (RIBBONS["gold"], RIBBONS["red"])[i % 2], 5)
    # orders pinned to the wall
    for x, y in ((214, 40), (232, 44), (292, 41), (306, 46)):
        d.rectangle((x, y, x + 10, y + 13), fill=WHITE, outline=INK)
        for k in range(3, 11, 3):
            d.line((x + 2, y + k, x + 8 - k % 2 * 2, y + k), fill=(150, 150, 170))
    # the way out
    d.rectangle((238, H - 12, 282, H - 1), fill=PLANK, outline=INK)
    d.line((239, H - 7, 281, H - 7), fill=WOOD)
    return img


def props():
    out = [[100, shelf(86, 1), 26, 14], [98, shelf(78, 2), 124, 12], [99, shelf(80, 3), 330, 12], [102, shelf(72, 4), 422, 14]]
    out += [[318, heap(5, 96, 62, 14), 24, 30], [312, heap(6, 86, 58, 12), 118, 18], [320, heap(7, 92, 60, 13), 320, 24],
            [316, heap(8, 100, 64, 15), 404, 34]]
    out += [[190, heap(9, 40, 46, 6), 0, 12], [252, heap(10, 38, 44, 6), 482, 12]]
    out += [[140, bench(), 402, 14], [146, dummy(), 38, 8], [150, dummy(), 66, 8], [128, lamp(), 176, 5], [128, lamp(), 328, 5]]
    return out


def lid_split(img, w, h, top):
    """(lid, body) of a present drawn by present(), each on the whole sprite's canvas."""
    lid_y = top + max(5, h // 3)
    lid, body = img.copy(), img.copy()
    lid.paste((0, 0, 0, 0), (0, lid_y + 1, img.width, img.height))
    body.paste((0, 0, 0, 0), (0, 0, img.width, lid_y))
    ImageDraw.Draw(body).line((1, lid_y, w - 2, lid_y), fill=INK)
    return lid, body


def snapper():
    """A present that bites: the lid is a jaw."""
    img, d = canvas(28, 32)
    red, ribbon = PAPERS["red"], RIBBONS["gold"]
    d.rectangle((8, 28, 10, 31), fill=INK)
    d.rectangle((17, 28, 19, 31), fill=INK)
    d.rectangle((2, 17, 25, 28), fill=dark(red, .12), outline=INK)
    d.rectangle((12, 18, 14, 27), fill=ribbon)
    d.rectangle((3, 12, 24, 17), fill=(70, 20, 34))
    for x in range(3, 24, 4):
        d.polygon([(x, 17), (x + 3, 17), (x + 1, 13)], fill=WHITE)
    d.polygon([(0, 10), (3, 3), (26, 1), (27, 8)], fill=red, outline=INK)
    for x in range(4, 24, 4):
        d.polygon([(x, 9), (x + 3, 9), (x + 2, 13)], fill=WHITE)
    d.rectangle((6, 4, 9, 6), fill=WHITE)
    d.point((8, 5), fill=INK)
    d.rectangle((17, 3, 20, 5), fill=WHITE)
    d.point((19, 4), fill=INK)
    bow(d, 14, 1, ribbon, 4)
    return img


def seat():
    """The present she sits on. Its lid is plain; the air holes are a sprite of their own."""
    return present(58, 40, (96, 60, 132), RIBBONS["red"], "plus", with_bow=False)


def holes(gap):
    img, d = canvas(gap * 2 + 3, 3)
    for x in (0, gap, gap * 2):
        d.rectangle((x, 0, x + 2, 1), fill=(24, 16, 30))
    return img


def parcel(w, h, paper, ribbon):
    """Paper and ribbon round somebody's middle."""
    img, d = canvas(w, h)
    d.rectangle((0, 1, w - 1, h - 1), fill=paper, outline=INK)
    for y in range(3, h - 1, 3):
        for x in range(2 + y % 2, w - 2, 4):
            d.point((x, y), fill=WHITE)
    d.line((1, h // 2, w - 2, h // 2), fill=ribbon, width=2)
    bow(d, w // 2, h // 2, ribbon, 4)
    return img


def masnica_down():
    """Mašnica in her own paper, on the floor, bow still on."""
    img = Image.new("RGBA", (40, 24), (0, 0, 0, 0))
    src = Image.open(ROOT / "assets/art/dijkhaven/people/masnica.png").convert("RGBA").rotate(90, expand=True)
    img.alpha_composite(src, (2, 0))
    img.alpha_composite(parcel(20, 15, PAPERS["blue"], RIBBONS["gold"]), (16, 6))
    return img


def sheet():
    """A loose sheet of wrapping paper, big enough to hide a present."""
    img, d = canvas(84, 58)
    c = PAPERS["purple"]
    d.polygon([(2, 6), (40, 0), (82, 8), (78, 52), (44, 57), (4, 50)], fill=c, outline=INK)
    for y in range(8, 52, 8):
        for x in range(10 + y // 8 % 2 * 5, 76, 10):
            d.rectangle((x, y, x + 1, y + 1), fill=light(c, .5))
    d.line((40, 2, 44, 55), fill=light(c, .25))
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, paper in PAPERS.items():
        for rib, ribbon in RIBBONS.items():
            if rib == "red" and name == "red":
                ribbon = (120, 20, 34)
            lid, body = lid_split(present(32, 26, paper, ribbon), 32, 26, 7)
            lid.save(OUT / f"lid_{name}_{rib}.png")
            body.save(OUT / f"body_{name}_{rib}.png")
    snapper().save(OUT / "snapper.png")
    lid, body = lid_split(seat(), 58, 40, 0)
    lid.save(OUT / "seat_lid.png")
    body.save(OUT / "seat_body.png")
    holes(5).save(OUT / "holes.png")
    holes(9).save(OUT / "seat_holes.png")
    parcel(16, 14, PAPERS["blue"], RIBBONS["red"]).save(OUT / "wrap_small.png")
    parcel(22, 20, PAPERS["green"], RIBBONS["red"]).save(OUT / "wrap_big.png")
    masnica_down().save(OUT / "masnica_down.png")
    sheet().save(OUT / "sheet.png")
    img, d = canvas(15, 11)
    bow(d, 7, 5, RIBBONS["red"], 6)
    img.save(OUT / "bow.png")
    img = room()
    for foot, s, x, _solid in sorted(props(), key=lambda t: t[0]):
        img.alpha_composite(s, (x, max(0, foot - s.height)))
    s = seat()
    img.alpha_composite(s, (W // 2 - 29, 126 - s.height))
    for i, name in enumerate(PAPERS):
        x = 92 + i * 56
        p = present(32, 26, PAPERS[name], RIBBONS["gold"])
        img.alpha_composite(p, (x - 16 + 0, 196 - p.height + (3 - abs(3 - i)) * 9))
    img.alpha_composite(snapper(), (250, 250))
    img.alpha_composite(masnica_down(), (150, 260))
    img.alpha_composite(sheet(), (330, 110))
    img.resize((W * 2, H * 2), Image.NEAREST).convert("RGB").save(ROOT / "art/concepts/masnica_room.png")


if __name__ == "__main__":
    main()
