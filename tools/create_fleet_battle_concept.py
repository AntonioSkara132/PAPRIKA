#!/usr/bin/python3
"""Concept sheets: the big fleet battle, Breecia against the Republic.

Each side brings one flagship, two cruisers, four battleships and twelve escorts.
- escort: small and fast, one or two dynamite launchers in the nose;
- battleship: Lasta-sized, one row of cannons on each side;
- cruiser: large, two rows of cannons on each side and a small bow gun;
- flagship: the biggest ship, several rows of cannons on each side, two turrets
  that turn to aim anywhere, and a hangar that launches and takes back escorts.

Breecia is red stone and obsidian with lava-orange engines (Phoenix);
the Republic is navy and gold with blue engines.

Writes art/concepts/fleet_battle_ships_concept.png (the eight ships) and
art/concepts/fleet_battle_layout_concept.png (the battle mock-up), and the
ships for the game in assets/art/fleet_battle/.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

from create_otpornik_ship_art import INK, CREAM, YELLOW, FONT, SPACE, STAR, GLOW, GLOW_HOT, IRON, IRON_LIGHT, RUST
from create_ship_battle_concept import lasta, tnt, blast, starfield, turned, put, canvas, arc_wedge

ROOT = Path(__file__).resolve().parent.parent
OUT_SHIPS = ROOT / "art/concepts/fleet_battle_ships_concept.png"
OUT_LAYOUT = ROOT / "art/concepts/fleet_battle_layout_concept.png"
ASSETS = ROOT / "assets/art/fleet_battle"
FIRE = (250, 160, 60)

BREECIA = {
    "name": "BREECIA",
    "hull": (150, 62, 48), "hull_light": (186, 90, 66), "hull_dark": (104, 40, 34),
    "armor": (34, 28, 38), "armor_light": (70, 60, 80),
    "trim": (226, 120, 50), "glass": (250, 170, 80), "glass_light": (255, 226, 150),
    "engine": (255, 140, 50), "engine_hot": (255, 230, 140),
    "mortar": (196, 180, 170),
}
REPUBLIC = {
    "name": "REPUBLIC",
    "hull": (40, 52, 96), "hull_light": (70, 86, 140), "hull_dark": (26, 32, 64),
    "armor": (30, 36, 70), "armor_light": (60, 72, 120),
    "trim": (226, 186, 70), "glass": (120, 170, 220), "glass_light": (200, 230, 250),
    "engine": GLOW, "engine_hot": GLOW_HOT,
    "mortar": (54, 68, 118),
}


# ---------- pieces shared by all ships ----------

def engines(d, p, x, ys, h=4, w=5):
    for y in ys:
        d.rectangle((x, y, x + w, y + h), fill=IRON, outline=INK)
        d.line((x - 2, y + 1, x - 2, y + h - 1), fill=p["engine"])
        d.line((x - 3, y + 2, x - 3, y + h - 2), fill=p["engine_hot"])


def cannon_row(d, p, x0, x1, y, outward, step=8):
    """A row of side cannons: a port in the hull and a barrel poking out.
    outward is -1 for the top side (left of the ship) and +1 for the bottom (right)."""
    for x in range(x0, x1 + 1, step):
        d.rectangle((x, y - 1, x + 3, y + 1), fill=INK)
        d.rectangle((x + 1, y + outward * 2 - (1 if outward < 0 else 0), x + 2, y + outward * 3), fill=IRON_LIGHT)
        d.point((x + 1, y), fill=p["trim"])


def dynamite_launcher(d, p, x, y):
    """A short tube in the nose that throws dynamite straight ahead."""
    d.rectangle((x, y - 1, x + 6, y + 1), fill=IRON, outline=INK)
    d.point((x + 6, y), fill=(196, 58, 46))


def bricks(d, p, box, rng, rows):
    """Red stone in courses, for the Breecian hulls."""
    x0, y0, x1, y1 = box
    h = (y1 - y0) / rows
    for r in range(rows):
        y = int(y0 + r * h)
        d.line((x0, y, x1, y), fill=p["hull_dark"])
        offset = 3 if r % 2 else 0
        for x in range(x0 + offset, x1, 7):
            d.point((x, y + 1), fill=p["mortar"])
            if rng.random() < 0.2:
                d.rectangle((x + 1, y + 1, x + 5, int(y + h) - 1), fill=p["hull_light"])


def plates(d, p, box, step):
    """Navy plates with gold rivets, for the Republic hulls."""
    x0, y0, x1, y1 = box
    for x in range(x0, x1, step):
        d.line((x, y0, x, y1), fill=p["hull_dark"])
        d.point((x + 1, y0 + 1), fill=p["trim"])
        d.point((x + 1, y1 - 1), fill=p["trim"])


def skin(d, p, box, rng, rows=2, step=10):
    if p is BREECIA:
        bricks(d, p, box, rng, rows)
    else:
        plates(d, p, box, step)


def turret(d, p, cx, cy, angle, r=6, barrel=10):
    """A round turret that turns on its ring; two barrels point along `angle`."""
    d.ellipse((cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1), fill=INK)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=p["armor_light"], outline=p["trim"])
    c, s = math.cos(angle), math.sin(angle)
    for off in (-2, 2):
        ox, oy = -s * off, c * off
        d.line((cx + ox, cy + oy, cx + ox + c * (r + barrel), cy + oy + s * (r + barrel)), fill=IRON_LIGHT, width=2)
    d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=p["trim"])


# ---------- the four classes, nose to the right ----------

def escort(p, variant=0):
    """Small and fast. Breecia: an obsidian arrowhead with a red stone spine.
    Republic: a navy dart with gold wings. Dynamite launchers in the nose."""
    img, d = canvas(40, 24)
    if p is BREECIA:
        d.polygon([(4, 3), (26, 5), (38, 12), (26, 19), (4, 21), (9, 12)], fill=p["armor"], outline=INK)
        d.polygon([(10, 9), (28, 10), (31, 12), (28, 14), (10, 15)], fill=p["hull"], outline=INK)
        d.line((11, 10, 27, 10), fill=p["hull_light"])
        d.line((6, 4, 24, 6), fill=p["armor_light"])
    else:
        d.polygon([(6, 1), (16, 9), (16, 15), (6, 23), (10, 12)], fill=p["trim"], outline=INK)
        d.polygon([(6, 8), (30, 8), (38, 12), (30, 16), (6, 16)], fill=p["hull"], outline=INK)
        d.line((8, 9, 30, 9), fill=p["hull_light"])
        d.line((8, 12, 32, 12), fill=p["trim"])
    d.ellipse((22, 10, 28, 14), fill=p["glass"], outline=INK)
    d.point((25, 11), fill=p["glass_light"])
    engines(d, p, 2, (9, ) if variant else (6, 13), h=3, w=4)
    if variant:
        dynamite_launcher(d, p, 30, 12)
    else:
        dynamite_launcher(d, p, 28, 9)
        dynamite_launcher(d, p, 28, 15)
    return img


def battleship(p):
    """Lasta-sized: a long hull, a bridge, one row of cannons on each side."""
    img, d = canvas(76, 40)
    rng = random.Random(11)
    if p is BREECIA:
        d.polygon([(6, 8), (56, 8), (72, 20), (56, 32), (6, 32)], fill=p["hull"], outline=INK)
        skin(d, p, (8, 10, 56, 30), rng, rows=3)
        d.polygon([(56, 8), (72, 20), (56, 32), (62, 20)], fill=p["armor"], outline=INK)
        d.rectangle((6, 8, 12, 32), fill=p["armor"], outline=INK)
    else:
        d.rounded_rectangle((6, 8, 64, 32), radius=8, fill=p["hull"], outline=INK)
        skin(d, p, (12, 9, 58, 31), rng, step=9)
        d.polygon([(60, 11), (73, 20), (60, 29)], fill=p["trim"], outline=INK)
        d.line((10, 20, 60, 20), fill=p["trim"])
    # bridge
    d.rectangle((40, 14, 52, 26), fill=p["armor"], outline=INK)
    d.rectangle((48, 16, 51, 24), fill=p["glass"])
    d.point((49, 17), fill=p["glass_light"])
    engines(d, p, 2, (11, 25))
    cannon_row(d, p, 16, 48, 8, -1, step=8)
    cannon_row(d, p, 16, 48, 32, 1, step=8)
    return img


def cruiser(p):
    """Large: two rows of side cannons on each side (the outer row on the hull edge,
    the inner row on a raised deck) and a small bow gun."""
    img, d = canvas(124, 60)
    rng = random.Random(21)
    if p is BREECIA:
        d.polygon([(8, 8), (96, 8), (120, 30), (96, 52), (8, 52)], fill=p["hull"], outline=INK)
        skin(d, p, (10, 10, 96, 50), rng, rows=5)
        d.polygon([(96, 8), (120, 30), (96, 52), (104, 30)], fill=p["armor"], outline=INK)
        d.rectangle((20, 18, 88, 42), fill=p["armor"], outline=INK)
        d.line((22, 19, 86, 19), fill=p["armor_light"])
    else:
        d.rounded_rectangle((8, 8, 104, 52), radius=12, fill=p["hull"], outline=INK)
        skin(d, p, (16, 9, 100, 51), rng, step=10)
        d.polygon([(98, 14), (121, 30), (98, 46)], fill=p["trim"], outline=INK)
        d.rounded_rectangle((20, 18, 88, 42), radius=4, fill=p["hull_light"], outline=INK)
        plates(d, p, (24, 19, 86, 41), 8)
    # bridge tower
    d.rectangle((70, 24, 84, 36), fill=p["armor"], outline=p["trim"])
    d.rectangle((80, 26, 83, 34), fill=p["glass"])
    d.point((81, 27), fill=p["glass_light"])
    # small bow gun
    turret(d, p, 104 if p is BREECIA else 106, 30, 0.0, r=3, barrel=7)
    engines(d, p, 3, (12, 22, 32, 42))
    cannon_row(d, p, 18, 90, 8, -1, step=9)
    cannon_row(d, p, 18, 90, 52, 1, step=9)
    cannon_row(d, p, 24, 64, 18, -1, step=8)
    cannon_row(d, p, 24, 64, 42, 1, step=8)
    return img


def flagship_turrets(p):
    """Where the flagship's turrets sit on its sprite (212x100). Breecia's heavy
    flagship has two on the deck; the Republic's faster one has two on the deck
    and two more on the hull where its second row of cannons would be."""
    if p is BREECIA:
        return [(166, 50), (104, 50)]
    return [(160, 50), (104, 50), (64, 20), (64, 80)]


def flagship(p, bay_open=False, with_turrets=True):
    """The biggest ship: a flight deck down the middle and a hangar bay at the
    stern for the escorts. Breecia's has three rows of cannons on each side and
    two turrets; the Republic's has two rows and four turrets."""
    img, d = canvas(212, 100)
    rng = random.Random(31)
    if p is BREECIA:
        d.polygon([(10, 8), (168, 8), (208, 50), (168, 92), (10, 92)], fill=p["hull"], outline=INK)
        skin(d, p, (12, 10, 168, 90), rng, rows=9)
        d.polygon([(168, 8), (208, 50), (168, 92), (180, 50)], fill=p["armor"], outline=INK)
        d.rectangle((10, 8, 20, 92), fill=p["armor"], outline=INK)
        deck_fill = p["armor"]
    else:
        d.rounded_rectangle((10, 8, 178, 92), radius=18, fill=p["hull"], outline=INK)
        skin(d, p, (20, 9, 172, 91), rng, step=12)
        d.polygon([(170, 18), (209, 50), (170, 82)], fill=p["trim"], outline=INK)
        d.line((174, 50, 204, 50), fill=p["hull_dark"])
        deck_fill = p["hull_dark"]
    # flight deck with landing marks, from the hangar to the bow
    d.rectangle((22, 38, 160, 62), fill=deck_fill, outline=INK)
    for x in range(30, 156, 12):
        d.line((x, 50, x + 5, 50), fill=p["trim"])
    d.line((22, 39, 160, 39), fill=p["trim"])
    d.line((22, 61, 160, 61), fill=p["trim"])
    # hangar bay at the stern
    d.rectangle((6, 40, 22, 60), fill=INK)
    if bay_open:
        d.rectangle((2, 40, 6, 60), fill=GLOW_HOT if p is REPUBLIC else (255, 200, 120))
    else:
        for y in range(41, 60, 3):
            d.line((7, y, 21, y), fill=p["armor_light"])
    # parked escorts on the deck
    small = escort(p, 1).resize((20, 12), Image.NEAREST)
    for x in (40, 66):
        img.alpha_composite(small, (x, 44))
    # island bridge
    d.rectangle((118, 22, 146, 36), fill=p["armor"], outline=p["trim"])
    d.rectangle((140, 24, 144, 34), fill=p["glass"])
    d.point((141, 25), fill=p["glass_light"])
    engines(d, p, 3, (12, 24, 70, 82), h=6, w=7)
    cannon_row(d, p, 26, 160, 8, -1, step=9)
    cannon_row(d, p, 26, 160, 92, 1, step=9)
    if p is BREECIA:
        cannon_row(d, p, 32, 112, 19, -1, step=8)
        cannon_row(d, p, 32, 112, 81, 1, step=8)
    cannon_row(d, p, 40, 96, 30, -1, step=8)
    cannon_row(d, p, 40, 96, 70, 1, step=8)
    # turrets that turn; without them only their rings, for the game to draw on
    angles = [-0.5, 2.2, -1.9, 1.9]
    for (x, y), angle in zip(flagship_turrets(p), angles):
        if with_turrets:
            turret(d, p, x, y, angle, r=8, barrel=12)
        else:
            d.ellipse((x - 10, y - 10, x + 10, y + 10), fill=INK)
            d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=p["armor"], outline=p["hull_dark"])
    return img


def turret_sprite(p):
    """A flagship turret for the game, barrels to the right; it turns about (10, 10)."""
    img, d = canvas(34, 20)
    turret(d, p, 10, 10, 0.0, r=8, barrel=14)
    return img


def save_assets():
    """The ships for the game, nose to the right, in assets/art/fleet_battle/.
    The flagships are saved without turrets; the game draws the turrets on top
    so they can turn."""
    ASSETS.mkdir(parents=True, exist_ok=True)
    for p in (BREECIA, REPUBLIC):
        side = p["name"].lower()
        for name, img in (("flagship", flagship(p, with_turrets=False)), ("cruiser", cruiser(p)),
                          ("battleship", battleship(p)), ("escort", escort(p, 0)),
                          ("escort_light", escort(p, 1)), ("turret", turret_sprite(p))):
            path = ASSETS / f"{side}_{name}.png"
            img.save(path)
            print(path.relative_to(ROOT))


# ---------- sheet 1: the ships ----------

def label(d, x, y, title, colour=YELLOW):
    d.rectangle((x, y, x + int(d.textlength(title, font=FONT)) + 8, y + 13), fill=colour, outline=INK)
    d.text((x + 4, y + 1), title, font=FONT, fill=INK)


def pointer(d, x0, y0, x1, y1, text):
    d.line((x0, y0, x1, y1), fill=CREAM)
    d.rectangle((x0 - 1, y0 - 1, x0 + 1, y0 + 1), fill=YELLOW)
    d.text((x1 + 3, y1 - 6), text, font=FONT, fill=CREAM)


def ships_sheet():
    sheet = Image.new("RGBA", (1600, 1180), (40, 34, 58, 255))
    d = ImageDraw.Draw(sheet)
    d.text((20, 8), "FLEET BATTLE - THE SHIPS.  Top: Breecia (red stone, obsidian, lava engines).  "
                    "Bottom: the Republic (navy and gold, blue engines).  Drawn at 3x; the strip at the bottom is game size.",
           font=FONT, fill=CREAM)
    S = 3
    for row, p in enumerate((BREECIA, REPUBLIC)):
        top = 30 + row * 520
        label(d, 20, top, p["name"] + " FLEET", p["trim"])
        # flagship, big, left
        fl = flagship(p).resize((212 * S, 100 * S), Image.NEAREST)
        fx, fy = 20, top + 40
        sheet.alpha_composite(fl, (fx, fy))
        label(d, fx, fy + fl.height + 6, "FLAGSHIP x1  (212x100)  " + ("slow and heavy" if p is BREECIA else "fast, turrets"))
        tx, ty = flagship_turrets(p)[0]
        pointer(d, fx + tx * S, fy + ty * S, fx + 120 * S, fy + 50 * S - 150, "turret, turns to aim anywhere")
        pointer(d, fx + 104 * S, fy + 50 * S, fx + 70 * S, fy + 50 * S - 150,
                "turret" if p is BREECIA else "4 turrets: faster, fewer cannons")
        pointer(d, fx + 12 * S, fy + 50 * S, fx - 4, fy + fl.height + 40, "hangar bay: escorts launch and land here")
        pointer(d, fx + 60 * S, fy + 8 * S, fx + 30 * S, fy - 10, "3 rows of cannons a side" if p is BREECIA else "2 rows of cannons a side")
        pointer(d, fx + 50 * S, fy + 50 * S, fx + 150, fy + fl.height + 60, "flight deck, parked escorts")
        # cruiser
        cr = cruiser(p).resize((124 * S, 60 * S), Image.NEAREST)
        cx, cy = 720, top + 40
        sheet.alpha_composite(cr, (cx, cy))
        label(d, cx, cy + cr.height + 6, "CRUISER x2  (124x60)")
        pointer(d, cx + 104 * S, cy + 30 * S, cx + 118 * S, cy - 8, "bow gun")
        pointer(d, cx + 40 * S, cy + 18 * S, cx + 40 * S, cy - 8, "2 rows a side")
        # battleship
        bs = battleship(p).resize((76 * S, 40 * S), Image.NEAREST)
        bx, by = 1150, top + 40
        sheet.alpha_composite(bs, (bx, by))
        label(d, bx, by + bs.height + 6, "BATTLESHIP x4  (76x40)")
        pointer(d, bx + 30 * S, by + 8 * S, bx + 60 * S, by - 8, "1 row a side, like the Lasta")
        # escorts, two variants
        for i in range(2):
            es = escort(p, i).resize((40 * S, 24 * S), Image.NEAREST)
            ex, ey = 1150 + i * 170, top + 230
            sheet.alpha_composite(es, (ex, ey))
        label(d, 1150, top + 230 + 24 * S + 6, "ESCORT x12  (40x24)  two or one launcher")
        pointer(d, 1150 + 34 * S, top + 230 + 9 * S, 1150 + 60 * S, top + 215, "dynamite, fires forward")
        notes = {
            "BREECIA": ["Breecia: hulls of red stone in courses with obsidian armour on bow and stern,",
                      "lava-orange engines and windows, the colours of Phoenix. Sharp angular bows.",
                      "Their flagship could be Gregorio's old warship (the one at the Phoenix spaceport)",
                      "or a new one under Olgra."],
            "REPUBLIC": ["Republic: navy plates with gold rivets and gold bows, rounded hulls,",
                       "blue engines like the Kizaru ships. The escorts are gold-winged darts",
                       "close to Dvornik's kizaru_escort."],
        }[p["name"]]
        for i, line in enumerate(notes):
            d.text((720, top + 290 + i * 12), line, font=FONT, fill=CREAM)
    # game-size strip with the Lasta for scale
    y = 1080
    label(d, 20, y - 20, "GAME SIZE, NEXT TO THE LASTA (72x40)")
    x = 20
    strip = [lasta()]
    for p in (BREECIA, REPUBLIC):
        strip += [flagship(p), cruiser(p), battleship(p), escort(p, 0), escort(p, 1)]
    for img in strip:
        sheet.alpha_composite(img, (x, y + (100 - img.height) // 2 - 10))
        x += img.width + 14
    return sheet


# ---------- sheet 2: the battle ----------

def formation(p, side):
    """The ships of one side: (kind, x, y, heading) in arena pixels.
    side -1 starts on the west and faces east, +1 on the east facing west."""
    face = 0.0 if side < 0 else math.pi
    cx = 900 if side < 0 else 3100
    f = lambda dx, dy: (cx - side * dx, 1200 + dy)
    ships = [("flagship",) + f(-200, 0) + (face,)]
    ships += [("cruiser",) + f(0, dy) + (face,) for dy in (-260, 260)]
    ships += [("battleship",) + f(200, dy) + (face,) for dy in (-420, -140, 140, 420)]
    for i in range(12):
        row, col = divmod(i, 6)
        ships.append(("escort",) + f(420 + row * 90, -560 + col * 225) + (face,))
    return ships


def minimap(w, h, rng):
    img, d = canvas(w, h, (18, 14, 38, 235))
    d.rectangle((0, 0, w - 1, h - 1), outline=CREAM)
    sx, sy = w / 4000, h / 2400
    for p, side in ((BREECIA, -1), (REPUBLIC, 1)):
        for kind, x, y, _ in formation(p, side):
            r = {"flagship": 3, "cruiser": 2, "battleship": 1.5, "escort": 0.6}[kind]
            px, py = x * sx, y * sy
            d.ellipse((px - r, py - r, px + r, py + r), fill=p["trim"])
    d.rectangle((900 * sx - 2, 760 * sy, 900 * sx + 640 * sx, 760 * sy + 360 * sy), outline=CREAM)
    return img


def battle_view():
    """The camera on the player: the Lasta sails in the Breecian line of battle,
    a Republic cruiser turns its broadside, escorts swarm, the enemy flagship's
    turrets track the Lasta and an escort leaves its hangar."""
    W, H = 640, 360
    rng = random.Random(4)
    img, d = canvas(W, H, SPACE + (255,))
    starfield(img, rng, 420)
    # Breecian line, left
    put(img, battleship(BREECIA), 120, 70)
    put(img, cruiser(BREECIA), 110, 300)
    # the player
    lasta_at = (250, 190)
    arc_wedge(d, *lasta_at, -0.2, -1, 100, YELLOW)
    put(img, turned(lasta(), math.degrees(0.2)), *lasta_at)
    d.text((lasta_at[0] - 30, lasta_at[1] + 24), "LASTA (you)", font=FONT, fill=YELLOW)
    # Republic line, right
    rc = (470, 110)
    put(img, turned(cruiser(REPUBLIC), 180 - 15), *rc)
    rf = flagship(REPUBLIC, bay_open=True)
    put(img, turned(rf, 180), 560, 300)
    put(img, turned(battleship(REPUBLIC), 165), 600, 40)
    # broadside from the Republic cruiser
    for i in range(5):
        x, y = 470 - 30 + i * 14, 140 + i * 2
        for k in range(4):
            d.ellipse((x - 1 - k * 18 * 0.3, y + k * 14, x + 1 - k * 18 * 0.3, y + 2 + k * 14), fill=IRON_LIGHT)
    blast(d, 300, 178, 8)
    # turret shots from the flagship toward the Lasta
    for k in range(6):
        d.point((520 - k * 30, 280 - k * 12), fill=GLOW_HOT)
        d.point((521 - k * 30, 280 - k * 12), fill=GLOW)
    # Lasta's barrels on their way to the cruiser
    for i, t in enumerate((0.3, 0.55, 0.8)):
        tnt(d, 250 + (440 - 250) * t, 190 + (130 - 190) * t - 10 * i, angle=i)
    # escorts in a dogfight
    for x, y, a, p in ((380, 230, 200, REPUBLIC), (400, 250, 190, REPUBLIC), (330, 280, 20, BREECIA),
                       (350, 60, -10, BREECIA), (420, 200, 160, REPUBLIC), (190, 120, 10, BREECIA)):
        put(img, turned(escort(p, int(x) % 2), a), x, y)
    # one Republic escort just launched from the flagship hangar
    put(img, turned(escort(REPUBLIC, 1), 180), 448, 300)
    d.line((462, 300, 476, 300), fill=GLOW)
    # sinking Breecian escort
    blast(d, 180, 240, 6)
    for k in range(8):
        d.ellipse((170 - k * 6, 242 + k * 2, 176 - k * 6, 247 + k * 2), fill=(100, 94, 108))
    # HUD
    d.rectangle((6, 6, 170, 46), fill=(28, 23, 48, 230), outline=YELLOW)
    d.text((12, 9), "LASTA  HULL", font=FONT, fill=CREAM)
    d.rectangle((82, 11, 164, 17), fill=INK, outline=CREAM)
    d.rectangle((83, 12, 140, 16), fill=(92, 150, 96))
    d.text((12, 21), "LEFT", font=FONT, fill=CREAM)
    d.rectangle((40, 24, 80, 29), fill=INK, outline=CREAM)
    d.rectangle((41, 25, 79, 28), fill=YELLOW)
    d.text((86, 21), "RIGHT", font=FONT, fill=CREAM)
    d.rectangle((116, 24, 164, 29), fill=INK, outline=CREAM)
    d.rectangle((117, 25, 126, 28), fill=(186, 64, 52))
    d.text((12, 33), "ORDER: FOLLOW THE FLAGSHIP", font=FONT, fill=BREECIA["trim"])
    # fleet strength bars
    for i, (p, n) in enumerate(((BREECIA, 15), (REPUBLIC, 13))):
        y = 6 + i * 16
        d.rectangle((W - 230, y, W - 104, y + 13), fill=(28, 23, 48, 230), outline=p["trim"])
        d.text((W - 226, y + 1), f"{p['name']} {n}/19", font=FONT, fill=p["trim"])
    img.alpha_composite(minimap(96, 58, rng), (W - 102, 6))
    d.rectangle((6, H - 22, 380, H - 6), fill=(28, 23, 48, 230), outline=YELLOW)
    d.text((12, H - 19), "Q left  E right  SPACE facing side  TAB map  1-3 orders", font=FONT, fill=CREAM)
    d.text((300, 330), "VEKI: Their cruiser is turning, get our side to them!", font=FONT, fill=CREAM)
    return img


def opening_map():
    """The whole arena at the start: the two fleets in their lines."""
    W, H = 500, 300
    img, d = canvas(W, H, SPACE + (255,))
    starfield(img, random.Random(8), 200)
    sx, sy = W / 4000, H / 2400
    for p, side in ((BREECIA, -1), (REPUBLIC, 1)):
        for kind, x, y, heading in formation(p, side):
            scale = {"flagship": 0.45, "cruiser": 0.5, "battleship": 0.5, "escort": 0.5}[kind]
            ship = {"flagship": flagship, "cruiser": cruiser, "battleship": battleship}.get(kind, escort)(p)
            ship = ship.resize((max(4, int(ship.width * scale)), max(3, int(ship.height * scale))), Image.NEAREST)
            put(img, turned(ship, math.degrees(-heading)), x * sx, y * sy)
    put(img, lasta().resize((14, 8), Image.NEAREST), 1100 * sx, 900 * sy)
    d.text((1100 * sx - 12, 900 * sy - 14), "you", font=FONT, fill=YELLOW)
    d.text((20, 10), "BREECIA", font=FONT, fill=BREECIA["trim"])
    d.text((W - 70, 10), "REPUBLIC", font=FONT, fill=REPUBLIC["trim"])
    d.text((10, H - 14), "arena 4000 x 2400 (now 1600 x 1000)", font=FONT, fill=CREAM)
    return img


def hangar_strip():
    """Escorts leave the flagship from the stern bay and come back to it."""
    W, H = 300, 110
    img, d = canvas(W, H, SPACE + (255,))
    starfield(img, random.Random(12), 50)
    put(img, flagship(BREECIA, bay_open=True), 180, 55)
    for i, (x, y, a) in enumerate(((60, 55, 180), (36, 40, 160), (20, 70, 200))):
        put(img, turned(escort(BREECIA, 1), a), x, y)
    d.text((6, 4), "launch: one every few seconds", font=FONT, fill=CREAM)
    d.text((6, H - 14), "damaged escorts fly home to repair", font=FONT, fill=CREAM)
    return img


def turret_strip():
    W, H = 220, 110
    img, d = canvas(W, H, SPACE + (255,))
    starfield(img, random.Random(13), 40)
    p = REPUBLIC
    for i, a in enumerate((-2.2, -0.6, 0.9)):
        turret(d, p, 40 + i * 70, 50, a, r=12, barrel=16)
    d.text((6, 4), "the two turrets turn to their target", font=FONT, fill=CREAM)
    d.text((6, H - 14), "slow, heavy; hull guns cannot", font=FONT, fill=CREAM)
    return img


def layout_sheet():
    sheet = Image.new("RGBA", (1920, 960), (40, 34, 58, 255))
    d = ImageDraw.Draw(sheet)

    def panel(img, x, y, scale, title, note):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        sheet.alpha_composite(big, (x, y + 18))
        label(d, x, y, title)
        d.text((x, y + 24 + big.height), note, font=FONT, fill=CREAM)

    panel(battle_view(), 20, 10, 2, "FLEET BATTLE - THE CAMERA ON THE LASTA",
          "The player sails the Lasta inside the Breecian line. The camera follows her; the minimap (top right) shows all 38 ships.\n"
          "A Republic cruiser turns its two rows of cannons on her; the enemy flagship's turrets track her and an escort leaves its hangar.\n"
          "Escorts from both sides dogfight in between and throw dynamite forward. The counters show how many ships each side has left.")
    panel(opening_map(), 1330, 10, 1, "THE OPENING",
          "Both fleets in line: escorts in front,\nbattleships, then cruisers, flagship behind.\nThe Lasta starts beside a Breecian battleship.")
    panel(hangar_strip(), 1330, 380, 1, "THE HANGAR",
          "The flagship keeps its 12 escorts topped up:\nwhile it has spares, a lost escort is replaced.")
    panel(turret_strip(), 1330, 580, 1, "THE TURRETS", "")
    d.multiline_text((1660, 380),
                     "HOW THE AI COULD FIGHT (proposal)\n"
                     "- Escorts: chase the nearest enemy, fire dynamite\n"
                     "  ahead, break off when hurt.\n"
                     "- Battleships and cruisers: sail in line and turn\n"
                     "  a side to the nearest big ship, like the Lasta.\n"
                     "- Flagship: slow, stays behind its line, turrets\n"
                     "  fire at anything in range, launches escorts.\n"
                     "\n"
                     "OPEN QUESTIONS\n"
                     "- Which side is the player on? (shown: Breecia)\n"
                     "- How is it won? (shown: sink their flagship;\n"
                     "  or the side with ships left after N minutes)\n"
                     "- Can the player give simple orders (1-3:\n"
                     "  follow, attack, cover the flagship)?\n"
                     "- Is the Lasta the player's ship, or does the\n"
                     "  player take a Breecian battleship?",
                     font=FONT, fill=CREAM, spacing=3)
    return sheet


def main():
    OUT_SHIPS.parent.mkdir(parents=True, exist_ok=True)
    ships_sheet().convert("RGB").save(OUT_SHIPS)
    layout_sheet().convert("RGB").save(OUT_LAYOUT)
    print(OUT_SHIPS.relative_to(ROOT))
    print(OUT_LAYOUT.relative_to(ROOT))
    save_assets()


if __name__ == "__main__":
    main()
