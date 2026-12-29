#!/usr/bin/python3
"""Concept sheet: inside Sevina's flagship, the boarding after the fleet battle, in the style
of the Ambar chapter (AmbarWorld): the Breecians fight beside the Lastans as the Snow Turtles
did, the squad splits, a fight the player leaves is won by the allies on their own, bosses
run off at a third of their health and come back for the finale, and every step is a flag
that saves (a loss restarts only that fight, from its wave).

The ship is cut open from the side, nose right: the bridge tower on top, the Brain floor, the
gun gallery and the hangar deck. Numbers are the story steps; gold dots are the Lastans' way,
red dots the Breecians'. Orange circles are links between floors.

Writes art/concepts/flagship_interior_concept.png. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_sevina_admins_concept as admins

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/flagship_interior_concept.png"

BG = (36, 40, 54)
SPACE = (24, 26, 40)
HULL = (44, 52, 92)
HULL_D = (30, 34, 64)
ROOM = (58, 66, 104)
ROOM_D = (48, 54, 88)
GOLD = (246, 200, 64)
GOLD_D = (178, 128, 34)
WHITE = (236, 232, 222)
GREY = (160, 164, 180)
RED = (222, 72, 60)
ORANGE = (246, 140, 50)
CYAN = (110, 220, 240)
OUTLINE = (28, 23, 48)


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def sprite(src, scale=2):
    im = src if isinstance(src, Image.Image) else Image.open(ROOT / src).convert("RGBA")
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


def stand(img, src, x, floor, scale=2):
    s = sprite(src, scale)
    img.paste(s, (x - s.width // 2, floor - s.height), s)


def dots(d, pts, colour, step=9):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) / step))
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            y = y0 + (y1 - y0) * i / n
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=colour)


def badge(d, x, y, n, colour=GOLD):
    d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=colour, outline=OUTLINE, width=2)
    t = str(n)
    f = font(13)
    d.text((x - d.textlength(t, font=f) / 2, y - 8), t, fill=OUTLINE, font=f)


def link(d, x, y, label):
    d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=ORANGE, outline=OUTLINE, width=2)
    f = font(11)
    d.text((x - d.textlength(label, font=f) / 2, y - 7), label, fill=OUTLINE, font=f)


def room(d, x0, y0, x1, y1, title):
    d.rectangle((x0, y0, x1, y1), fill=ROOM, outline=GOLD_D, width=2)
    d.rectangle((x0 + 2, y1 - 8, x1 - 2, y1 - 2), fill=ROOM_D)          # floor strip
    d.text((x0 + 8, y0 + 5), title, fill=WHITE, font=font(12))


def main():
    W, H = 1640, 790
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 12), "SEVINA'S FLAGSHIP, INSIDE: THE BOARDING (Ambar style)", fill=WHITE, font=font(18))
    d.text((20, 36), "Cut open from the side, nose right. Numbers are story steps; gold dots the Lastans' way, red dots "
           "the Breecians'; orange circles link floors.", fill=GREY, font=font(13))

    d.rectangle((20, 60, W - 20, 520), fill=SPACE)
    for i in range(70):                                                   # stars
        x = 30 + (i * 233) % (W - 60)
        y = 66 + (i * 97) % 440
        d.point((x, y), fill=GREY)

    hull = [(90, 176), (1070, 176), (1070, 86), (1440, 86), (1470, 176), (1610, 300), (1490, 462),
            (90, 462), (50, 320)]
    d.polygon(hull, fill=HULL, outline=GOLD)
    d.line(hull + [hull[0]], fill=GOLD, width=3)
    for x in range(180, 1460, 90):                                        # gun ports on the hull
        d.rectangle((x, 352, x + 22, 358), fill=OUTLINE)

    # Floors and rooms -------------------------------------------------------------------
    room(d, 1090, 98, 1420, 172, "BRIDGE  (Sevina, Martin)")
    room(d, 240, 184, 760, 260, "SERVER HALLS")
    room(d, 770, 184, 1440, 260, "THE BRAIN  (Misko at the console)")
    room(d, 120, 270, 1500, 348, "GUN GALLERY  (turret lanes)")
    room(d, 120, 364, 900, 450, "HANGAR")
    room(d, 910, 364, 1150, 450, "CREW QUARTERS")
    room(d, 1160, 364, 1460, 450, "ARMOURY")

    # The Brain: a giant round computer.
    cx, cy = 1250, 222
    d.ellipse((cx - 34, cy - 34, cx + 34, cy + 34), fill=OUTLINE, outline=CYAN, width=3)
    d.ellipse((cx - 20, cy - 20, cx + 20, cy + 20), fill=(30, 90, 110), outline=CYAN, width=2)
    for a in range(-30, 31, 15):
        d.line((cx - 34, cy + a, cx - 70, cy + a), fill=CYAN)
    # Turret lanes on the gun gallery floor.
    for x in range(320, 1460, 230):
        d.rectangle((x, 300, x + 150, 306), fill=(150, 60, 50))
    # The escape pod at the nose.
    d.ellipse((1446, 120, 1476, 150), fill=GOLD, outline=OUTLINE, width=2)
    d.text((1484, 126), "escape pod", fill=GOLD, font=font(12))

    # Hooks: the Lasta and the Breecian escort bite into the hangar from below.
    for x, name, colour in ((330, "the Lasta's hook", GOLD), (720, "the Breecian escort's hook", RED)):
        d.line((x, 462, x, 500), fill=colour, width=3)
        d.polygon([(x - 8, 462), (x + 8, 462), (x, 450)], fill=colour)
        d.text((x - d.textlength(name, font=font(12)) / 2, 502), name, fill=colour, font=font(12))

    # People -------------------------------------------------------------------------------
    hangar_floor = 442
    for i, src in enumerate(("assets/art/player_plain.png", "assets/art/smokva/donat.png", "assets/art/skamp/opto.png")):
        stand(img, src, 280 + i * 34, hangar_floor)
    for i, src in enumerate(("assets/art/phoenix/malko.png", "assets/art/phoenix/stipki.png",
                             "assets/art/phoenix/bojko.png", "assets/art/dvornik/dvornik_plain.png")):
        stand(img, src, 640 + i * 38, hangar_floor)
    for i, src in enumerate(("assets/art/artichoke/objects/republic_soldier.png", "assets/art/artichoke/objects/republic_soldier_2.png")):
        stand(img, src, 470 + i * 40, hangar_floor)
    stand(img, "assets/art/artichoke/objects/republic_soldier.png", 1030, hangar_floor)
    stand(img, admins.axe_shield(), 1290, hangar_floor)
    stand(img, admins.net_trident(), 1360, hangar_floor)

    gun_floor = 340
    stand(img, admins.balls(), 560, gun_floor)
    stand(img, admins.shuriken(), 640, gun_floor)
    stand(img, "assets/art/artichoke/objects/republic_soldier_2.png", 900, gun_floor)

    brain_floor = 252
    stand(img, admins.knives(), 860, brain_floor)
    stand(img, admins.twin_blades(), 930, brain_floor)
    stand(img, "assets/art/kizaru/zvonko.png", 1010, brain_floor)
    stand(img, "assets/art/kizaru/mladen.png", 1080, brain_floor)
    stand(img, "assets/art/republic/clerk_admin.png", 1160, brain_floor)
    stand(img, "assets/art/artichoke/objects/republic_soldier.png", 420, brain_floor)

    bridge_floor = 164
    stand(img, "assets/art/republic/sevina.png", 1300, bridge_floor)
    stand(img, "assets/art/rock/martin.png", 1360, bridge_floor)

    # Links and routes ---------------------------------------------------------------------
    link(d, 860, 358, "L1")      # hangar -> gun gallery (stairs)
    link(d, 1440, 356, "L2")     # armoury -> Brain (lift through the gun gallery)
    link(d, 700, 266, "L3")      # gun gallery -> server halls (stairs)
    link(d, 1110, 178, "L4")     # Brain -> bridge (stairs)
    dots(d, [(330, 420), (900, 420), (1150, 420), (1420, 420), (1440, 356), (1440, 230), (1150, 230),
             (1110, 178), (1150, 140)], GOLD)
    dots(d, [(720, 410), (860, 410), (860, 358), (860, 320), (700, 320), (700, 266), (700, 236),
             (1050, 236), (1110, 178), (1180, 150)], RED)

    badge(d, 200, 395, 1)
    badge(d, 240, 395, 2)
    badge(d, 1030, 395, 3)
    badge(d, 760, 290, 4, RED)
    badge(d, 1200, 395, 5)
    badge(d, 1020, 205, 6)
    badge(d, 1240, 140, 7)
    badge(d, 1405, 140, 8)

    # Steps --------------------------------------------------------------------------------
    steps = [
        ("1  hooked", "Both ships hook the hangar. Sevina speaks over the ship's loudspeakers. (saves)"),
        ("2  hangar_won", "Three waves of Republic soldiers; Lastans and Breecians fight as one team. Then the squad splits."),
        ("3  optional", "Small squads in the crew quarters, as Ambar's street fights."),
        ("4  gallery_won", "The Breecians against the Gunner and the Samurai among the turret lanes. Walk up the stairs (L1) to help,"),
        ("", "or leave it: they win on their own and Malko says so on the radio."),
        ("5  armoury_won", "The Lastans against the Shieldmaiden and Net & Trident. The lift (L2) goes up to the Brain."),
        ("6  brain_won", "Knives and Twin Blades (Banishing!) with Zvonko and Mladen; Misko fires the Brain's hazards from the console."),
        ("", "The Breecians come in from the server halls halfway. Admins run off at a third of their health. The Brain is smashed:"),
        ("", "the flagship goes dark."),
        ("7  bridge_met", "Sevina, Martin and the admins who ran off wait on the bridge. Dvornik and Sevina have words."),
        ("8  bridge_won", "Everyone against them. At a third of her health Sevina runs for the escape pod and gets away."),
    ]
    y = 540
    for key, text in steps:
        d.text((24, y), key, fill=GOLD if key else GOLD, font=font(13))
        d.text((150, y), text, fill=WHITE, font=font(13))
        y += 19
    d.text((24, y + 8), "A loss restarts only that fight, from its current wave; every numbered step saves (one checkpoint per floor).",
           fill=GREY, font=font(12))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
