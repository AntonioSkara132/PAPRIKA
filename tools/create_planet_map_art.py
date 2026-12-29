#!/usr/bin/python3
"""Draw original 32px biome symbols for Craft's flat planets and a reusable atlas."""
from pathlib import Path
import json

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/art/planet_map"
PREVIEW = ROOT / "art/concepts/planet_sprite_sheet.png"
INK = (28, 23, 48)
GOLD = (245, 195, 76)
CREAM = (247, 241, 221)
NAMES = ["Otpornik", "Elektrika", "Iskra", "Skoljka", "Rudnik", "Paprika", "Brudet", "Pomidor", "Cichvarda", "Chvarak", "Artichoke", "Skamp", "Ambar", "Bavarin", "Smokva", "R-7", "Phoenix", "Ledomat", "Skrapa", "Rock 77", "Krpa", "Unknown", "Kalafat", "Dijkhaven"]
COLUMNS = 4
ROWS = (len(NAMES) + COLUMNS - 1) // COLUMNS


def key_of(name):
    """File and game id of a symbol: R-7 is the "rock" world in the game."""
    return {"R-7": "rock", "Rock 77": "rock77", "Krpa": "transfer_station"}.get(name, name.lower())


def world(top, side):
    image = Image.new("RGBA", (32, 32))
    draw = ImageDraw.Draw(image)
    draw.ellipse((2, 13, 29, 30), fill=INK)
    draw.ellipse((3, 12, 28, 28), fill=side)
    draw.ellipse((2, 8, 29, 26), fill=INK)
    draw.ellipse((3, 9, 28, 25), fill=top)
    return image


def terrain(image, paint):
    layer = Image.new("RGBA", image.size)
    paint(ImageDraw.Draw(layer))
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).ellipse((4, 10, 27, 24), fill=255)
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", image.size), mask))
    image.alpha_composite(layer)


def tree(draw, x, y, pine=False):
    draw.line((x, y-2, x, y+2), fill=(98, 63, 46))
    if pine:
        draw.polygon([(x, y-8), (x-3, y-2), (x+3, y-2)], fill=INK)
        draw.polygon([(x, y-7), (x-2, y-3), (x+2, y-3)], fill=(76, 136, 81))
        draw.point((x, y-5), fill=(145, 184, 92))
    else:
        draw.ellipse((x-3, y-7, x+3, y-1), fill=INK)
        draw.ellipse((x-2, y-6, x+2, y-2), fill=(77, 139, 77))
        draw.line((x-1, y-5, x+1, y-5), fill=(156, 185, 93))


def house(draw, x, y, roof=(176, 77, 51), wall=(211, 172, 118)):
    draw.rectangle((x-3, y-4, x+3, y), fill=INK)
    draw.rectangle((x-2, y-3, x+2, y-1), fill=wall)
    draw.polygon([(x-4, y-4), (x, y-8), (x+4, y-4)], fill=INK)
    draw.polygon([(x-2, y-5), (x, y-7), (x+2, y-5)], fill=roof)
    draw.point((x, y-2), fill=INK)


def mountain(draw, x, y, snow=False):
    draw.polygon([(x-5, y), (x, y-10), (x+5, y)], fill=INK)
    draw.polygon([(x-4, y-1), (x, y-9), (x+4, y-1)], fill=(147, 158, 164))
    draw.polygon([(x, y-8), (x+4, y-1), (x, y-1)], fill=(85, 100, 121))
    if snow:
        draw.polygon([(x, y-9), (x-2, y-5), (x, y-6), (x+2, y-5)], fill=(234, 244, 244))


def fields(draw, x, y):
    draw.rectangle((x, y, x+7, y+5), fill=(117, 93, 51))
    for offset in (0, 2, 4):
        draw.line((x, y+offset, x+7, y+offset), fill=(207, 178, 84))


def unknown():
    image = world((53, 51, 68), (37, 34, 48))
    draw = ImageDraw.Draw(image)
    for x, y in ((7, 15), (24, 15), (9, 22), (23, 21)):
        draw.line((x, y, x+1, y), fill=(107, 101, 121))
    draw.line([(12, 11), (12, 9), (18, 9), (20, 11), (20, 14), (16, 17), (16, 19)], fill=(214, 201, 173), width=2)
    draw.rectangle((15, 22, 17, 24), fill=GOLD)
    return image


def rock():
    """R-7: a small cratered rock, not a planet, with the scaffolding over the cave."""
    image = Image.new("RGBA", (32, 32))
    draw = ImageDraw.Draw(image)
    outline = [(5, 19), (8, 12), (14, 9), (21, 10), (27, 14), (28, 21), (23, 27), (13, 28), (7, 25)]
    draw.polygon(outline, fill=INK)
    draw.polygon([(6, 19), (9, 13), (14, 10), (21, 11), (26, 15), (27, 21), (22, 26), (13, 27), (8, 24)], fill=(116, 112, 124))
    draw.polygon([(8, 23), (13, 26), (22, 25), (26, 21), (26, 18), (19, 23), (11, 22)], fill=(84, 80, 94))
    for box in ((9, 15, 13, 18), (20, 19, 23, 22), (12, 21, 14, 23)):
        draw.ellipse(box, fill=(76, 72, 86))
        draw.point((box[0] + 1, box[1] + 1), fill=(150, 146, 156))
    # The cave mouth under its scaffolding.
    draw.pieslice((15, 12, 21, 20), 180, 360, fill=INK)
    draw.line((14, 11, 14, 16), fill=(184, 101, 52))
    draw.line((22, 11, 22, 16), fill=(184, 101, 52))
    draw.line((13, 11, 23, 11), fill=(184, 101, 52))
    return image


def smokva():
    """Smokva: a two-lobed rock with the landing pad on the west lobe and Krešo's
    bar, its green yard and the fig tree on the east one."""
    image = Image.new("RGBA", (32, 32))
    draw = ImageDraw.Draw(image)
    rock_fill, rock_shadow = (116, 112, 124), (84, 80, 94)
    draw.ellipse((2, 11, 15, 25), fill=INK)
    draw.ellipse((12, 6, 30, 27), fill=INK)
    draw.ellipse((3, 12, 14, 24), fill=rock_fill)
    draw.ellipse((13, 7, 29, 26), fill=rock_fill)
    draw.pieslice((3, 12, 14, 24), 20, 160, fill=rock_shadow)
    draw.pieslice((13, 7, 29, 26), 20, 160, fill=rock_shadow)
    # The bridge between the lobes and the landing pad.
    draw.rectangle((12, 16, 15, 17), fill=(214, 201, 173))
    draw.ellipse((5, 15, 10, 19), fill=(76, 72, 86))
    draw.point((7, 17), fill=GOLD)
    # The yard, the bar with its orange roof, and the fig tree.
    draw.ellipse((16, 12, 27, 23), fill=(88, 140, 72))
    draw.rectangle((21, 9, 27, 14), fill=(201, 92, 52))
    draw.rectangle((22, 12, 26, 14), fill=(232, 220, 184))
    draw.point((24, 13), fill=INK)
    draw.ellipse((16, 15, 21, 20), fill=(52, 98, 56))
    draw.line((18, 20, 18, 21), fill=(106, 80, 50))
    return image


def palm(draw, x, y):
    draw.line((x, y-6, x, y), fill=INK, width=2)
    draw.line((x, y-6, x, y), fill=(122, 86, 52))
    draw.polygon([(x-4, y-5), (x, y-8), (x+4, y-5), (x, y-6)], fill=INK)
    draw.line((x-3, y-6, x+3, y-6), fill=(76, 139, 77))
    draw.line((x-1, y-7, x+1, y-7), fill=(145, 184, 92))
    draw.point((x-4, y-5), fill=(76, 139, 77))
    draw.point((x+4, y-5), fill=(76, 139, 77))


def bavarin():
    """Bavarin: desert with dune ridges, the oasis village with palms and a pool
    in the south, and Martin's walled base in navy and gold in the north-east."""
    image = world((214, 176, 112), (156, 112, 68))
    draw = ImageDraw.Draw(image)

    def dunes(d):
        for points in ([(4, 15), (8, 13), (12, 15)], [(14, 22), (19, 20), (24, 22)], [(5, 21), (9, 19), (12, 21)]):
            d.line(points, fill=(240, 212, 150))
            d.line([(x, y + 1) for x, y in points[1:]], fill=(176, 134, 82))
        d.ellipse((17, 22, 22, 25), fill=(74, 151, 164))
    terrain(image, dunes)
    palm(draw, 13, 25)
    palm(draw, 25, 25)
    # The base: a wall with two towers, a navy hall and a gold flag.
    draw.rectangle((15, 9, 28, 17), fill=INK)
    draw.rectangle((16, 10, 27, 16), fill=(184, 150, 104))
    draw.rectangle((19, 11, 25, 15), fill=(46, 58, 104))
    draw.line((19, 11, 25, 11), fill=GOLD)
    for x in (15, 27):
        draw.rectangle((x - 2, 6, x + 2, 17), fill=INK)
        draw.rectangle((x - 1, 7, x + 1, 16), fill=(208, 178, 128))
        draw.point((x, 6), fill=(208, 178, 128))
        draw.point((x, 9), fill=INK)
    draw.line((22, 5, 22, 10), fill=INK)
    draw.rectangle((23, 5, 25, 6), fill=GOLD)
    return image


def autumn_tree(draw, x, y, leaves=(187, 48, 0), light=(225, 111, 0)):
    draw.line((x, y-2, x, y+2), fill=(98, 63, 46))
    draw.ellipse((x-3, y-7, x+3, y-1), fill=INK)
    draw.ellipse((x-2, y-6, x+2, y-2), fill=leaves)
    draw.line((x-1, y-5, x+1, y-5), fill=light)


def skamp():
    """Skamp: an autumn island village in the Sea of Propuh. Russet ground with
    fallen leaves, a harbour bay in the south-west, packed houses with rust
    roofs, red and orange trees, one green cypress and a pumpkin."""
    image = world((182, 104, 52), (118, 37, 0))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.polygon([(3, 19), (9, 18), (12, 22), (10, 27), (3, 27)], fill=(66, 132, 156))
        d.line([(5, 20), (8, 20)], fill=(150, 205, 214))
        d.line([(10, 22), (13, 23)], fill=(206, 170, 118), width=1)
        for x, y in ((14, 12), (22, 13), (18, 24), (25, 21), (7, 14), (13, 17)):
            d.point((x, y), fill=(233, 146, 23))
        for x, y in ((16, 15), (24, 18), (9, 12), (20, 21)):
            d.point((x, y), fill=(118, 37, 0))
    terrain(image, ground)
    autumn_tree(draw, 7, 16)
    autumn_tree(draw, 26, 21, (225, 111, 0), (233, 146, 23))
    # The cypress stays green.
    draw.polygon([(12, 7), (10, 15), (14, 15)], fill=INK)
    draw.line((12, 9, 12, 14), fill=(49, 93, 68), width=2)
    draw.point((12, 9), fill=(24, 74, 46))
    house(draw, 17, 15, (187, 48, 0), (226, 196, 150))
    house(draw, 24, 14, (118, 37, 0), (211, 172, 118))
    # A pumpkin in front of the houses.
    draw.rectangle((19, 20, 21, 22), fill=INK)
    draw.point((20, 21), fill=(233, 146, 23))
    draw.point((20, 20), fill=(49, 93, 68))
    return image


def mushroom(draw, x, y, cap, spot, tall=6, wide=4):
    """A mushroom house standing on (x, y): a cream stem with a door, a round cap with spots."""
    draw.rectangle((x - 2, y - tall, x + 2, y), fill=INK)
    draw.rectangle((x - 1, y - tall + 1, x + 1, y - 1), fill=(236, 222, 190))
    draw.point((x, y - 1), fill=(110, 67, 39))
    draw.ellipse((x - wide - 1, y - tall - 5, x + wide + 1, y - tall + 2), fill=INK)
    draw.ellipse((x - wide, y - tall - 4, x + wide, y - tall + 1), fill=cap)
    draw.point((x - wide // 2, y - tall - 2), fill=spot)
    draw.point((x + wide // 2, y - tall - 1), fill=spot)


def ambar():
    """Ambar: an independent planet of giant mushrooms and amber in the Sea of Propuh.
    Dark teal grass and a pale mint street (the city's ground), amber glinting in the
    ground, and Pajser's mushroom houses: a tall purple one, a red one and a small amber one."""
    image = world((44, 114, 110), (34, 62, 66))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.line([(4, 21), (11, 18), (17, 19), (23, 15), (28, 14)], fill=(196, 232, 206), width=2)
        d.line([(17, 19), (19, 24)], fill=(196, 232, 206), width=2)
        for x, y in ((8, 13), (21, 22), (26, 19), (13, 23), (6, 17)):
            d.point((x, y), fill=(242, 160, 61))
        for x, y in ((9, 13), (22, 22)):
            d.point((x, y), fill=GOLD)
        for x, y in ((12, 12), (25, 11), (5, 20), (15, 21)):
            d.point((x, y), fill=(22, 66, 72))
    terrain(image, ground)
    mushroom(draw, 10, 18, (150, 96, 200), (220, 190, 245), tall=8, wide=5)
    mushroom(draw, 22, 16, (214, 72, 60), (250, 200, 180))
    mushroom(draw, 17, 23, (242, 160, 61), (255, 222, 140), tall=4, wide=3)
    return image


def phoenix():
    """Phoenix: Breecia's capital on a volcanic planet. Grey ash ground, a black volcano with a
    glowing crater and a smoke plume, a lava channel crossed by a stone bridge, and red stone
    houses with the palace's black dome."""
    image = world((112, 104, 104), (48, 42, 48))
    draw = ImageDraw.Draw(image)

    def ground(d):
        # The black lava field in the east and the channel across the city.
        d.polygon([(21, 18), (28, 15), (28, 25), (20, 25)], fill=(34, 28, 40))
        d.line([(4, 21), (10, 22), (16, 20), (22, 22), (27, 21)], fill=(204, 58, 22), width=2)
        d.line([(5, 21), (10, 21), (16, 19)], fill=(255, 124, 28))
        d.point((24, 21), fill=(255, 214, 96))
        # The bridge over the channel.
        d.rectangle((12, 19, 14, 23), fill=(138, 130, 126))
        for x, y in ((7, 16), (18, 24), (25, 17)):
            d.point((x, y), fill=(86, 80, 82))
    terrain(image, ground)
    # The volcano, its crater glowing and smoke above it.
    draw.polygon([(17, 18), (23, 6), (25, 6), (29, 18)], fill=INK)
    draw.polygon([(18, 17), (23, 7), (25, 7), (28, 17)], fill=(48, 42, 48))
    draw.line((22, 8, 26, 8), fill=(255, 124, 28))
    draw.line((24, 9, 23, 13), fill=(204, 58, 22))
    for x, y in ((24, 4), (25, 2), (23, 3)):
        draw.point((x, y), fill=(160, 150, 150))
    # Red stone houses and the palace with its black dome.
    house(draw, 6, 18, (34, 28, 40), (190, 88, 66))
    draw.rectangle((10, 11, 17, 18), fill=INK)
    draw.rectangle((11, 12, 16, 17), fill=(158, 52, 44))
    draw.ellipse((11, 7, 16, 13), fill=INK)
    draw.ellipse((12, 8, 15, 12), fill=(54, 46, 64))
    draw.point((13, 15), fill=(255, 214, 96))
    draw.point((15, 14), fill=(255, 214, 96))
    return image


def ledomat():
    """Ledomat: one of Breecia's ice planets. White snow, a harbour frozen pale blue with a dark
    open channel, a row of red houses along the quay and the red icebreaker in the channel."""
    image = world((226, 234, 242), (112, 140, 172))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.rectangle((3, 18, 28, 26), fill=(176, 206, 228))                   # the harbour ice
        d.line([(16, 21), (28, 20)], fill=(40, 58, 92), width=2)              # the open channel
        d.line((3, 17, 28, 17), fill=(120, 116, 126))                         # the quay
        for x, y in ((8, 22), (12, 24)):                                      # fishing huts
            d.point((x, y), fill=(160, 60, 50))
    terrain(image, ground)
    for x, colour in ((7, (176, 52, 44)), (11, (214, 196, 160)), (15, (150, 40, 40)), (19, (176, 52, 44))):
        draw.rectangle((x - 1, 13, x + 2, 16), fill=INK)
        draw.rectangle((x, 14, x + 1, 16), fill=colour)
        draw.polygon([(x - 2, 13), (x + 0.5, 10), (x + 3, 13)], fill=INK)
        draw.line((x - 1, 12, x + 2, 12), fill=(240, 244, 248))
        draw.point((x, 15), fill=(255, 214, 96))
    draw.rectangle((22, 19, 26, 20), fill=(200, 40, 40))                      # the icebreaker
    draw.point((24, 18), fill=INK)
    return image


def skrapa():
    """Skrapa: a bare grey granite plateau above a sea cliff, with the old school's long hall,
    its red flag and a drill yard fence on it."""
    image = world((126, 130, 138), (84, 86, 98))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.rectangle((3, 10, 28, 14), fill=(104, 122, 144))                   # the sea beyond the cliff edge
        d.line((3, 15, 28, 15), fill=(72, 74, 88))                            # the cliff edge
        d.rectangle((9, 20, 24, 25), fill=(150, 152, 150))                    # the drill yard
        for x, y in ((6, 19), (26, 21), (7, 25)):
            d.point((x, y), fill=(140, 80, 140))                              # heather
        d.point((5, 22), fill=(150, 168, 110))
    terrain(image, ground)
    draw.rectangle((8, 14, 20, 19), fill=INK)                                 # the hall
    draw.rectangle((9, 15, 19, 18), fill=(158, 160, 170))
    draw.polygon([(7, 14), (14, 10), (21, 14)], fill=INK)
    draw.polygon([(9, 14), (14, 11), (19, 14)], fill=(70, 60, 72))
    draw.line((14, 10, 14, 6), fill=INK)
    draw.rectangle((15, 6, 18, 8), fill=(196, 40, 44))                        # the phoenix flag
    draw.point((12, 16), fill=(255, 188, 96))
    draw.point((16, 16), fill=(255, 188, 96))
    draw.line((9, 22, 24, 22), fill=(120, 84, 60))                            # the yard fence
    return image


def rock77():
    """Rock 77: a dead grey rock a few hours from Phoenix, with a white survey flag on the
    meeting ground."""
    image = rock().copy()
    draw = ImageDraw.Draw(image)
    draw.polygon([(15, 12), (21, 12), (21, 20), (15, 20)], fill=(116, 112, 124))   # no scaffolding here
    draw.line((14, 11, 23, 11), fill=(116, 112, 124))
    draw.line((14, 11, 14, 16), fill=(116, 112, 124))
    draw.line((22, 11, 22, 16), fill=(116, 112, 124))
    draw.ellipse((15, 14, 20, 18), fill=(84, 80, 94))
    draw.line((18, 6, 18, 15), fill=INK)                                      # the survey flag
    draw.rectangle((19, 6, 22, 8), fill=(240, 240, 236))
    draw.point((22, 9), fill=INK)
    return image


def krpa():
    """Krpa: a cheap independent dock on a small rock, under a dome patched with odd panels,
    with one crooked quay sticking out."""
    image = rock().copy()
    draw = ImageDraw.Draw(image)
    draw.polygon([(15, 12), (21, 12), (21, 20), (15, 20)], fill=(116, 112, 124))
    for line in ((14, 11, 23, 11), (14, 11, 14, 16), (22, 11, 22, 16)):
        draw.line(line, fill=(116, 112, 124))
    draw.pieslice((7, 6, 25, 24), 180, 360, fill=INK)                         # the dome
    draw.pieslice((8, 7, 24, 23), 180, 360, fill=(150, 196, 210))
    for box, colour in (((11, 10, 13, 12), (184, 140, 70)), ((18, 9, 20, 11), (170, 80, 60)), ((15, 12, 17, 14), (120, 140, 90))):
        draw.rectangle(box, fill=colour)                                      # the patches
    draw.line((8, 15, 24, 15), fill=INK)
    draw.rectangle((11, 13, 13, 14), fill=(200, 120, 60))                     # containers under it
    draw.rectangle((17, 13, 20, 14), fill=(80, 120, 150))
    draw.line((24, 17, 29, 19), fill=(140, 110, 80), width=2)                 # the crooked quay
    return image


def kalafat():
    """Kalafat: Breecia's main shipyard. Red stone quays round an emerald square, the flagship
    in its dry dock with a crane over it, and the sea of the civil harbour to the south."""
    image = world((150, 96, 78), (84, 70, 86))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.rectangle((3, 21, 28, 26), fill=(52, 92, 124))                     # the civil harbour
        d.line((3, 20, 28, 20), fill=(110, 64, 56))                           # the quay edge
        d.rectangle((6, 16, 10, 19), fill=(52, 150, 104))                     # the emerald square
        d.point((8, 17), fill=(232, 220, 170))                                # the statue
        d.rectangle((13, 13, 27, 19), fill=(70, 60, 72))                      # the dry dock pit
        for x in (8, 20, 25):
            d.point((x, 23), fill=(240, 240, 236))                            # boats on the sea
    terrain(image, ground)
    draw.rectangle((14, 14, 25, 17), fill=INK)                                # the flagship
    draw.rectangle((15, 15, 24, 16), fill=(176, 52, 44))
    draw.polygon([(25, 14), (28, 15.5), (25, 17)], fill=INK)
    for x in (16, 18, 20, 22):
        draw.point((x, 15), fill=(255, 214, 96))                              # lit windows
    draw.line((12, 6, 12, 13), fill=INK)                                      # the crane over the dock
    draw.line((12, 6, 20, 6), fill=(196, 40, 44))
    draw.line((19, 6, 19, 9), fill=INK)
    for x, colour in ((5, (176, 52, 44)), (8, (150, 40, 40))):                # houses by the square
        draw.rectangle((x, 12, x + 2, 15), fill=INK)
        draw.rectangle((x, 13, x + 1, 15), fill=colour)
        draw.point((x, 14), fill=(255, 214, 96))
    return image


def dijkhaven():
    """Dijkhaven, on Nizina: canal houses inside a ring canal, green polder with a windmill, and
    the sea held back by the dyke to the north."""
    image = world((116, 158, 92), (92, 82, 74))
    draw = ImageDraw.Draw(image)

    def ground(d):
        d.rectangle((3, 9, 28, 12), fill=(62, 112, 150))                      # the sea
        d.line((3, 13, 28, 13), fill=(206, 186, 140))                         # the dyke
        d.ellipse((9, 15, 27, 25), fill=(70, 140, 176))                       # the ring canal
        d.ellipse((11, 16, 25, 23), fill=(222, 196, 158))                     # the city
        d.line((18, 16, 18, 24), fill=(70, 140, 176))                         # the canal through it
        for y in (17, 20, 23):
            d.line((4, y, 7, y), fill=(150, 184, 104))                        # polder fields
    terrain(image, ground)
    for x, top, colour in ((11, 12, (196, 84, 58)), (14, 10, (232, 206, 150)), (20, 11, (214, 124, 66)), (23, 13, (92, 112, 170))):
        draw.rectangle((x, top, x + 3, 19), fill=INK)                         # canal houses
        draw.rectangle((x + 1, top + 1, x + 2, 18), fill=colour)
        draw.point((x + 1, top + 3), fill=(255, 218, 113))
    draw.rectangle((5, 13, 7, 19), fill=INK)                                  # the windmill
    draw.line((6, 14, 6, 18), fill=(244, 226, 188))
    draw.line((3, 10, 9, 16), fill=CREAM)
    draw.line((3, 16, 9, 10), fill=CREAM)
    draw.point((6, 13), fill=(196, 84, 58))
    return image


def touch():
    """Touch: gold wheat in fields, the town in the middle with its red silo, and grey on the east
    side where BugBeard's locusts have been."""
    image = world((226, 180, 78), (120, 92, 62))
    draw = ImageDraw.Draw(image)

    def ground(d):
        for x0, y0, x1, y1, colour in ((3, 8, 12, 14, (240, 200, 104)), (13, 6, 21, 11, (208, 156, 60)), (4, 16, 13, 24, (212, 164, 66)), (14, 20, 22, 27, (238, 196, 96))):
            d.rectangle((x0, y0, x1, y1), fill=colour)
        for x in range(3, 23, 2):
            d.line((x, 6, x - 2, 27), fill=(196, 146, 58))
        d.polygon([(23, 5), (30, 8), (30, 26), (22, 27), (24, 20), (21, 14)], fill=(112, 104, 94))
        d.line([(4, 26), (12, 23), (20, 25), (28, 21)], fill=(70, 128, 156), width=2)
        d.ellipse((9, 13, 22, 21), fill=(222, 202, 158))
    terrain(image, ground)
    for x, top in ((10, 13), (14, 11), (18, 14)):
        draw.rectangle((x, top + 2, x + 3, top + 6), fill=INK)
        draw.rectangle((x + 1, top + 3, x + 2, top + 5), fill=CREAM)
        draw.line((x, top + 1, x + 3, top + 1), fill=(214, 168, 78))
    draw.rectangle((22, 8, 26, 19), fill=INK)
    draw.rectangle((23, 9, 25, 18), fill=(176, 72, 52))
    draw.line((23, 12, 25, 12), fill=(120, 48, 40))
    for x, y in ((27, 5), (29, 9), (21, 5), (28, 14), (25, 3)):
        draw.point((x, y), fill=INK)
    return image


def planet(key):
    if key == "touch":
        return touch()
    if key == "dijkhaven":
        return dijkhaven()
    if key == "kalafat":
        return kalafat()
    if key == "ledomat":
        return ledomat()
    if key == "skrapa":
        return skrapa()
    if key == "rock77":
        return rock77()
    if key == "transfer_station":
        return krpa()
    if key == "rock":
        return rock()
    if key == "smokva":
        return smokva()
    if key == "bavarin":
        return bavarin()
    if key == "skamp":
        return skamp()
    if key == "ambar":
        return ambar()
    if key == "phoenix":
        return phoenix()
    if key in ("unknown", "elektrika", "cichvarda"):
        return unknown()
    palettes = {
        "paprika": ((115, 160, 78), (106, 80, 50)),
        "brudet": ((74, 134, 112), (49, 79, 81)),
        "pomidor": ((181, 146, 101), (119, 84, 70)),
        "chvarak": ((125, 158, 84), (100, 94, 81)),
        "artichoke": ((209, 227, 230), (109, 143, 163)),
        "rudnik": ((99, 134, 89), (99, 86, 78)),
        "skoljka": ((47, 117, 162), (29, 66, 109)),
        "iskra": ((75, 63, 56), (114, 76, 41)),
        "otpornik": ((104, 160, 84), (92, 86, 98)),
    }
    image = world(*palettes[key])
    draw = ImageDraw.Draw(image)
    if key == "paprika":
        terrain(image, lambda d: fields(d, 17, 18))
        tree(draw, 8, 17)
        tree(draw, 12, 14)
        house(draw, 21, 16)
        draw.line((12, 21, 16, 23), fill=(207, 181, 133))
    elif key == "brudet":
        def rivers(d):
            d.line([(14, 9), (12, 14), (18, 18), (15, 25)], fill=(53, 155, 188), width=4)
            d.line([(12, 14), (6, 17), (3, 17)], fill=(70, 179, 196), width=2)
            d.line((10, 13, 15, 15), fill=(223, 201, 154), width=2)
        terrain(image, rivers)
        tree(draw, 7, 22)
        house(draw, 22, 16, (76, 121, 142))
        draw.line((17, 20, 21, 21), fill=(223, 201, 154), width=2)
    elif key == "pomidor":
        house(draw, 8, 19, (191, 96, 57))
        house(draw, 24, 20, (217, 125, 64))
        draw.rectangle((12, 9, 20, 19), fill=INK)
        draw.rectangle((13, 10, 19, 18), fill=(235, 205, 149))
        draw.polygon([(10, 10), (16, 5), (22, 10)], fill=(174, 80, 49))
        for x in (14, 18):
            draw.line((x, 12, x, 17), fill=(124, 109, 93))
        draw.ellipse((14, 22, 19, 24), fill=(74, 151, 164))
    elif key == "chvarak":
        mountain(draw, 12, 15, True)
        mountain(draw, 22, 16, True)
        terrain(image, lambda d: fields(d, 7, 19))
        house(draw, 22, 23, (162, 64, 51))
    elif key == "artichoke":
        mountain(draw, 9, 16, True)
        mountain(draw, 17, 13, True)
        terrain(image, lambda d: d.polygon([(20, 19), (29, 17), (29, 27), (18, 27)], fill=(93, 151, 175)))
        draw.line([(7, 20), (12, 20), (12, 22), (18, 22)], fill=(103, 102, 101), width=2)
        draw.line((24, 12, 24, 18), fill=INK)
        draw.rectangle((24, 12, 28, 14), fill=(82, 139, 81))
        draw.point((7, 24), fill=(231, 242, 235))
    elif key == "rudnik":
        mountain(draw, 21, 18)
        tree(draw, 7, 19)
        tree(draw, 12, 15)
        draw.rectangle((18, 16, 23, 21), fill=INK)
        draw.line([(17, 21), (17, 15), (24, 15), (24, 21)], fill=(185, 124, 65), width=1)
        draw.line((20, 22, 18, 26), fill=(162, 174, 174))
        draw.line((23, 22, 21, 26), fill=(162, 174, 174))
    elif key == "skoljka":
        def sea(d):
            for x, y in ((6, 13), (22, 14), (8, 22), (22, 22)):
                d.line((x, y, x+3, y), fill=(100, 189, 205))
        terrain(image, sea)
        draw.ellipse((9, 11, 22, 24), fill=INK)
        draw.ellipse((10, 12, 21, 23), fill=(57, 150, 175))
        draw.line((16, 12, 16, 22), fill=(166, 227, 222))
        draw.line((11, 19, 20, 19), fill=(139, 210, 212))
        draw.arc((10, 12, 21, 23), 185, 320, fill=(201, 237, 227), width=1)
        draw.rectangle((22, 9, 28, 12), fill=(168, 112, 61), outline=INK)
        draw.line((25, 12, 23, 17), fill=(235, 171, 69))
    elif key == "iskra":
        draw.arc((3, 9, 28, 25), 0, 180, fill=GOLD)
        for x, y in ((7, 17), (24, 18), (9, 23), (22, 24)):
            draw.rectangle((x-1, y-5, x+2, y), fill=INK)
            draw.rectangle((x, y-4, x+1, y-1), fill=(133, 108, 76))
            draw.point((x, y-3), fill=(255, 218, 113))
        draw.line((16, 8, 16, 22), fill=INK, width=5)
        draw.line((16, 8, 16, 22), fill=(181, 134, 76), width=3)
        for y in (11, 15, 19):
            draw.line((14, y, 18, y), fill=GOLD)
        draw.ellipse((11, 4, 21, 10), fill=INK)
        draw.pieslice((12, 5, 20, 12), 180, 360, fill=(237, 202, 124))
        draw.line((11, 9, 21, 9), fill=GOLD)
        draw.rectangle((13, 22, 20, 24), fill=(91, 153, 92))
    elif key == "otpornik":
        # Beach in the south west, the spaceport pad in the south east and the
        # university's twin towers with teal roofs in the north.
        terrain(image, lambda d: d.polygon([(3, 20), (12, 22), (14, 26), (3, 26)], fill=(232, 207, 142)))
        terrain(image, lambda d: d.rectangle((18, 18, 28, 26), fill=(139, 141, 152)))
        draw.ellipse((20, 19, 26, 23), fill=INK)
        draw.ellipse((21, 20, 25, 22), fill=(242, 182, 64))
        for x in (11, 17):
            draw.rectangle((x - 2, 7, x + 2, 17), fill=INK)
            draw.rectangle((x - 1, 8, x + 1, 16), fill=(229, 214, 172))
            draw.point((x, 10), fill=(77, 128, 166))
            draw.point((x, 13), fill=(77, 128, 166))
            draw.polygon([(x - 3, 8), (x, 4), (x + 3, 8)], fill=INK)
            draw.polygon([(x - 2, 7), (x, 5), (x + 2, 7)], fill=(70, 156, 141))
        draw.line((13, 11, 15, 11), fill=(126, 196, 214))
        tree(draw, 6, 17)
    return image


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (COLUMNS * 32, ROWS * 32))
    sheet = Image.new("RGBA", (COLUMNS * 144, ROWS * 156), (17, 17, 29, 255))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()
    records = []
    for index, name in enumerate(NAMES):
        key = key_of(name)
        sprite = planet(key)
        sprite.save(OUT / f"{key}.png")
        x, y = index % 4 * 32, index // 4 * 32
        atlas.alpha_composite(sprite, (x, y))
        records.append({"id": key, "image": f"{key}.png", "region": [x, y, 32, 32]})
        px, py = index % 4 * 144, index // 4 * 156
        draw.rectangle((px+3, py+3, px+140, py+152), fill=(29, 28, 42), outline=(96, 82, 61))
        sheet.alpha_composite(sprite.resize((128, 128), Image.Resampling.NEAREST), (px+8, py+3))
        width = draw.textbbox((0, 0), name, font=font)[2]
        draw.text((px+(144-width)//2, py+137), name, font=font, fill=CREAM)
    atlas.save(OUT / "sheet.png")
    (OUT / "sheet.json").write_text(json.dumps(records, indent=2) + "\n")
    sheet.save(PREVIEW)
    print(f"Exported {len(records)} 32px planet symbols and {PREVIEW}")


if __name__ == "__main__":
    main()
