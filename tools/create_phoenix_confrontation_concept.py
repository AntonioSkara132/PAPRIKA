#!/usr/bin/python3
"""Concept sheet for the MC confronting Gregorio and the KUD in the council room.

art/concepts/phoenix_confrontation_concept.png. User's picks (2026-11-26): Gregorio sits at his
seat with two KUD members on each side (Malko, Bojko, Olgra, Stipki). When the talk is over the
four attack the MC, who cannot win against four fighters of level 14 to 16. It is a real fight
the player can land blows in; when the MC's health runs out it is the story knockout, not a
game over. Stipki fights with a bow. Admins rely on hacked items and weapons, jump, and can learn
Glitching; they do not have a hacker's powers. Afterwards the MC wakes in a prison cell. The sheet shows
the room with everyone in place, a proposed kit for each fighter, and three choices of cell.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK, canvas
from create_skamp_concept import dashed
from create_phoenix_concept import OBSIDIAN, OBS_MID, WHITE, WHITE_D, FLAG, STEEL, LAVA, LAVA_HOT, BASALT, BASALT_LIGHT, CREAM, GOLD
from create_phoenix_victory_concept import BG, PANEL, RED_LINE, font, sprite, put, tag, text_block

OUT = HERE / "art/concepts/phoenix_confrontation_concept.png"
AREA = HERE / "assets/art/phoenix"
ROOM_SCALE = 4
# Where everyone stands in the council room, in the room's own pixels (build_phoenix_world:
# "upper_gregorio" is (75, 30)).
PLACES = {
    "gregorio": (75, 31), "malko": (59, 33), "bojko": (46, 36),
    "olgra": (91, 33), "stipki": (104, 36), "mc": (75, 60),
}

# Admins do not have a hacker's range of powers: they fight with hacked items and good weapons,
# they can jump, and they can learn Glitching (user, 2026-11-26). Olgra is not an Admin: she came
# up through the KinderYouth: her fighter (OlgraFighter) is already built, and the user picked
# adding her hearing to it for this fight.
FIGHTERS = (
    ("phoenix/malko.png", "Malko  (Admin)", "Level 16  -  Health 820  -  Broadsword 52  -  Armor 5", ("pipes", "caber"), [
        "War Pipes (item): he plays a drone for 4 s; while it sounds the KUD",
        "  strike faster. A hit on Malko cuts the tune off.",
        "Caber (item): he hurls a tree trunk that rolls the length of the room.",
        "Jump: leaps in with the broadsword overhead (red ring where he lands).",
        "Glitching: Glitch Wall: raises a wall of glitched floor behind",
        "  you, cutting off the way back, then comes in with the broadsword.",
    ]),
    ("phoenix/bojko.png", "Bojko  (Admin)", "Level 16  -  Health 860  -  Lance 46  -  Armor 7", ("lance", "wings"), [
        "The Heavy Lance (item): he plants it in the floor; round it the ground",
        "  is heavy, and the MC moves at half speed and cannot evade.",
        "Hussar Wings (item): his feathers carry him in a long gliding charge,",
        "  over a Ground Wall and the table.",
        "Glitching: Dash, like Donat's: mid-charge he bursts forward, unhurt,",
        "  comes out behind the MC and turns.",
    ]),
    ("phoenix/olgra.png", "Olgra  (hacker, KinderYouth)", "Level 15  -  Health 720  -  Sword 48  -  Armor 6", ("ear",), [
        "Her fighter from Krpa (OlgraFighter), with her hearing added:",
        "Hearing: she hears an aimed Ground Trap, Wave or Wall being lined up",
        "  and steps off the line; only quick taps can catch her.",
        "Calls out: after an Evade she shouts where the MC will be, and the",
        "  others' next blow goes there.  Jump: a short hop back.  Glitching: Evade.",
    ]),
    ("phoenix/stipki.png", "Stipki  (Admin)", "Level 14  -  Health 560  -  Bow 34  -  Armor 3", ("bottle", "rope"), [
        "Bottled Bura (item): he uncorks the mountain wind; for 3 s it blows",
        "  across the room, pushing the MC and carrying his arrows faster.",
        "Goat step (jump): up onto the council table or the strongbox, out of",
        "  sword reach; a Ground Wave or a shove knocks him down.",
        "Glitching: Pinning Arrow (after Ground Trap): an arrow in the floor,",
        "  the floor round it glitches; whoever stands there is held 1.5 s.",
    ]),
)


def icon(kind):
    """A 20x20 picture of a fighter's item."""
    img, d = canvas(20, 20)
    if kind == "pipes":
        d.ellipse((3, 8, 13, 17), fill=(150, 40, 44), outline=INK)            # the bag, in tartan red
        for x, top in ((8, 1), (11, 3), (14, 5)):
            d.line((x, top, x - 2, 10), fill=(70, 46, 30), width=2)
        d.line((4, 14, 1, 19), fill=(70, 46, 30), width=2)                    # the chanter
    elif kind == "caber":
        d.polygon([(2, 15), (16, 2), (19, 5), (5, 18)], fill=(120, 84, 48), outline=INK)
        d.ellipse((15, 1, 19, 6), fill=(190, 150, 100), outline=INK)
    elif kind == "lance":
        d.line((10, 2, 10, 17), fill=(110, 80, 50), width=2)
        d.polygon([(8, 4), (12, 4), (10, -1)], fill=STEEL, outline=INK)
        d.ellipse((2, 14, 18, 19), outline=(200, 160, 60))                    # the heavy ring on the floor
    elif kind == "wings":
        for k in range(5):
            d.line((4 + k, 18, 2 + k * 3, 2 + k), fill=WHITE, width=2)
        d.line((3, 18, 17, 6), fill=(110, 80, 50), width=2)
    elif kind == "ear":
        d.ellipse((5, 3, 15, 17), fill=(222, 180, 150), outline=INK)
        d.arc((8, 6, 13, 14), 90, 300, fill=INK)
        for r in (3, 6):
            d.arc((15 - r, 10 - r, 15 + r + 3, 10 + r), 300, 60, fill=GOLD)
    elif kind == "bottle":
        d.rectangle((6, 7, 13, 18), fill=(150, 190, 200), outline=INK)
        d.rectangle((8, 3, 11, 7), fill=(120, 84, 48), outline=INK)
        for y in (9, 12, 15):
            d.arc((7, y - 2, 12, y + 2), 200, 340, fill=WHITE)
    elif kind == "rope":
        for k in range(4):
            d.ellipse((3 + k, 4 + k, 16 - k, 17 - k), outline=(180, 150, 90))
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


CELLS = ("A", "Under the arena", ["The barred cells under the arena, where", "fighters wait for their bouts. The room", "is already built; the MC wakes in one."]), \
        ("B", "The palace cellar", ["A cold store room off the palace kitchen,", "the door bolted from outside. The cook", "and the servants pass by and say nothing."]), \
        ("C", "A cell in the volcano", ["An obsidian cell cut into the volcano,", "warm, lit red by lava through a slit.", "Somewhere close, children are reciting."])


def room():
    img = Image.open(AREA / "area_palace_upper.png").convert("RGBA")
    big = img.resize((img.width * ROOM_SCALE, img.height * ROOM_SCALE), Image.NEAREST)
    for who, (x, y) in PLACES.items():
        art = "player_blue.png" if who == "mc" else "phoenix/%s.png" % who
        put(big, sprite(art), x * ROOM_SCALE, y * ROOM_SCALE, scale=2)
    return big


def cell_a():
    img = Image.open(AREA / "area_under_arena.png").convert("RGBA")
    crop = img.crop((2, 4, 50, 34))
    big = crop.resize((crop.width * 4, crop.height * 4), Image.NEAREST)
    put(big, sprite("player_blue.png"), 88, 84, scale=2)
    return big


def cell_b():
    img = Image.open(AREA / "area_palace_pantry.png").convert("RGBA")
    big = img.resize((int(img.width * 3.4), int(img.height * 3.4)), Image.NEAREST)
    put(big, sprite("player_blue.png"), 94, 130, scale=2)
    return big


def cell_c():
    img, d = canvas(96, 60)
    d.rectangle((0, 0, 95, 59), fill=OBSIDIAN, outline=INK)
    d.rectangle((4, 4, 91, 55), fill=OBS_MID, outline=INK)
    d.rectangle((40, 4, 56, 8), fill=LAVA_HOT, outline=INK)                 # the slit, lava behind it
    for x in range(42, 56, 3):
        d.line((x, 4, x, 8), fill=INK)
    d.polygon([(40, 8), (56, 8), (66, 40), (30, 40)], fill=(120, 60, 50))   # the red light
    d.rectangle((8, 40, 28, 49), fill=BASALT_LIGHT, outline=INK)            # a stone bench
    d.rectangle((78, 22, 87, 47), fill=BASALT, outline=INK)                 # the door
    d.rectangle((80, 29, 85, 32), fill=LAVA, outline=INK)
    put(img, sprite("player_blue.png"), 48, 48, scale=1)
    return img.resize((img.width * 2, img.height * 2), Image.NEAREST)


def sheet():
    sc = room()
    SW, SH = 1640, 1124
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "PHOENIX: THE MC CONFRONTS GREGORIO AND THE KUD", font=font(22), fill=WHITE)
    d.text((24, 44), "The council room. Gregorio sits at his seat, two of the KUD on each side. When the talking is over the four "
                     "attack. The MC cannot win.", font=font(14), fill=WHITE_D)
    ox, oy = 24, 76
    img.alpha_composite(sc, (ox, oy))
    d.rectangle((ox - 2, oy - 2, ox + sc.width + 1, oy + sc.height + 1), outline=INK, width=3)
    S = ROOM_SCALE
    labels = {"gregorio": "Gregorio (seated)", "malko": "Malko", "bojko": "Bojko", "olgra": "Olgra", "stipki": "Stipki", "mc": "MC"}
    # Labels under the feet, the outer pair a row lower so neighbours do not overlap.
    for who, (x, y) in PLACES.items():
        drop = 22 if who in ("bojko", "stipki") else -58 if who == "gregorio" else 10
        tag(d, ox + x * S, oy + y * S + drop, labels[who], fill=(GOLD if who != "mc" else (150, 190, 240)))
    dashed(d, [(ox + 46 * S, oy + 40 * S), (ox + 70 * S, oy + 56 * S)], RED_LINE, dash=10, gap=6, width=3)
    tag(d, ox + 50 * S, oy + 50 * S, "Bojko's charge", fill=(240, 120, 110))
    y = oy + sc.height + 22
    d.text((ox, y), "THE SCENE", font=font(17), fill=GOLD)
    text_block(d, ox, y + 26, [
        ("1. Back from the ghetto (after Donat's Ledomat), the MC goes up to the", CREAM, 14),
        ("   council room. Gregorio sits; Malko and Bojko stand on his right, Olgra", CREAM, 14),
        ("   and Stipki on his left. The doors are shut behind the MC.", CREAM, 14),
        ("2. The MC asks about Opto, and the boy whose letters stopped. Gregorio", CREAM, 14),
        ("   is calm: he knows about the ridge (the secret police saw it), and", CREAM, 14),
        ("   Olgra heard the rest through the walls.", CREAM, 14),
        ("3. One last offer: work for Breecia, and Opto is safe. The MC says no.", CREAM, 14),
        ("4. \"Alive, please. The carpet is new.\" The four attack. A real fight:", CREAM, 14),
        ("   the MC can land blows, but four fighters of level 14-16 wear them", CREAM, 14),
        ("   down. At zero health it is the knockout, not a game over.", CREAM, 14),
        ("5. The MC wakes in a cell (pick one, right). Getting out comes next.", CREAM, 14),
    ])
    rx = ox + sc.width + 40
    d.rectangle((rx - 16, 76, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    yy = 90
    d.text((rx, yy), "THE FOUR - items, jumps and Glitching; change anything", font=font(18), fill=GOLD)
    yy += 32
    for art, name, stats, items, lines in FIGHTERS:
        spr = sprite(art)
        b = spr.resize((spr.width * 3, spr.height * 3), Image.NEAREST)
        img.alpha_composite(b, (rx, yy))
        for k, kind in enumerate(items):
            img.alpha_composite(icon(kind), (rx + k * 42, yy + 78))
        d.text((rx + 96, yy), name, font=font(16), fill=WHITE)
        d.text((rx + 96, yy + 22), stats, font=font(13), fill=GOLD)
        text_block(d, rx + 96, yy + 42, [(t, WHITE_D, 13) for t in lines])
        yy += max(150, 42 + 19 * len(lines) + 12)
    d.line((rx, yy, SW - 36, yy), fill=INK, width=2)
    yy += 12
    d.text((rx, yy), "THE CELL - pick one", font=font(18), fill=GOLD)
    yy += 30
    x = rx
    for build, (letter, name, lines) in zip((cell_a, cell_b, cell_c), CELLS):
        pic = build()
        img.alpha_composite(pic, (x, yy))
        d.rectangle((x - 1, yy - 1, x + pic.width, yy + pic.height), outline=INK, width=2)
        d.text((x, yy + pic.height + 10), "%s  %s" % (letter, name), font=font(15), fill=WHITE)
        text_block(d, x, yy + pic.height + 32, [(t, WHITE_D, 12) for t in lines])
        x += max(pic.width, 230) + 26
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    sheet()
