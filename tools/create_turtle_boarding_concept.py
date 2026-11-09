#!/usr/bin/python3
"""Concept sheet: the Snow Turtles board the Lasta on the flight from Skamp to Smokva.

It starts as a ship battle (scripts/ship_battle/) against the Turtles' ship. Their ship has a
grappling hook on a chain: when it catches the Lasta, the battle ends, the two ships are pulled
side by side, and the fight goes on on their roofs. The Lasta's top deck
(create_otpornik_ship_art.top_deck) is the north roof; the Turtles' ship is the south roof. They
are joined by the hook chain and two planks the Turtles throw across the gap.

The Turtles' ship looks like a turtle seen from above: an oval shell hull with ice-blue plates
whose lines form the gang's snowflake, a teal rim, four flippers for wings, and the head at the
nose as the cockpit. The hook launcher sits on its port side, so it hooks broadside.

The roof drawings are at half size, like the Lasta's decks; the game shows them at 2x.

Writes:
- assets/art/ship_battle/turtle_ship.png, the ship in the battle, nose right;
- assets/art/turtles/, the five Turtles' game sprites, their power poses, the snowman and
  Sandro painted to look like Davor (export_sprites);
- art/concepts/turtle_boarding_concept.png, the sheet for approval.
tools/build_smokva_world.py puts arena() on the Smokva map as the "board" area.
Deterministic.
"""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

import create_otpornik_ship_art as ship_art
from create_otpornik_ship_art import (INK, CREAM, FONT, SPACE, STAR, GLOW, GLOW_HOT, IRON, IRON_LIGHT,
                                      WOOD, WOOD_LIGHT, WOOD_DARK, YELLOW, HULL_DARK)
from create_skamp_cast_concept import place, party, sprite, warn_circle, wrap, label, RED
from create_snow_turtles_concept import (pumpoo, sandro, fidger, carrotnose, shelly, snowman, easel, spin_blur, tint,
                                         ICE, ICE_DARK, TEAL, TEAL_DARK, SNOW, STEEL, badge_large)

ROOT = Path(__file__).resolve().parent.parent
SHIP_OUT = ROOT / "assets/art/ship_battle/turtle_ship.png"
SPRITES = ROOT / "assets/art/turtles"
OUT = ROOT / "art/concepts/turtle_boarding_concept.png"

PLATE = (104, 176, 210)
PLATE_LIGHT = (150, 206, 232)
CHAIN = (150, 150, 162)
CHAIN_DARK = (92, 92, 104)
WATER = (90, 160, 220)
WARN = (255, 64, 64)

# The Turtles' roof below the Lasta's deck, in half-size pixels of the arena image.
DECK_W, DECK_H = 288, 112 + ship_art.DECK_DEPTH
GAP = 22
ROOF_W, ROOF_H = 256, 136
ROOF_X, ROOF_Y = 6, DECK_H + GAP
ARENA_W, ARENA_H = DECK_W, ROOF_Y + ROOF_H + 8
# The planks over the gap, x ranges on the deck's south rail.
PLANKS = [(70, 86), (164, 180)]


def snowflake(d, cx, cy, r, color):
    for i in range(6):
        t = i * math.pi / 3 + math.pi / 6
        d.line((cx, cy, cx + r * math.cos(t), cy + r * math.sin(t)), fill=color)


# ---------- the ship in the battle ----------

def turtle_ship():
    """Top view, 64x48, nose right: shell hull, flippers, head cockpit, hook launcher on the port
    (top) side with the hook in it."""
    img = Image.new("RGBA", (64, 48))
    d = ImageDraw.Draw(img)
    # flippers (wings): the front pair longer
    d.polygon([(34, 14), (44, 2), (50, 5), (42, 16)], fill=TEAL, outline=INK)
    d.polygon([(34, 34), (44, 46), (50, 43), (42, 32)], fill=TEAL, outline=INK)
    d.polygon([(12, 15), (6, 7), (12, 6), (18, 14)], fill=TEAL, outline=INK)
    d.polygon([(12, 33), (6, 41), (12, 42), (18, 34)], fill=TEAL, outline=INK)
    # exhaust at the tail
    d.rectangle((1, 21, 6, 27), fill=IRON, outline=INK)
    d.point((2, 24), fill=GLOW_HOT)
    # the head is the cockpit
    d.ellipse((46, 16, 62, 32), fill=TEAL, outline=INK)
    d.ellipse((52, 19, 60, 29), fill=ship_art.GLASS, outline=INK)
    d.point((57, 21), fill=ship_art.GLASS_LIGHT)
    # the shell
    d.ellipse((6, 9, 50, 39), fill=TEAL_DARK, outline=INK)
    d.ellipse((9, 12, 47, 36), fill=PLATE)
    for x, y in ((18, 18), (32, 18), (18, 30), (32, 30), (25, 24)):
        d.ellipse((x - 4, y - 3, x + 4, y + 3), outline=PLATE_LIGHT)
    snowflake(d, 28, 24, 9, SNOW)
    d.point((28, 24), fill=TEAL_DARK)
    # hook launcher on the port side, the hook ready in it
    d.rectangle((26, 6, 32, 11), fill=STEEL, outline=INK)
    d.line((29, 6, 29, 2), fill=IRON, width=2)
    d.arc((26, -1, 32, 4), 180, 360, fill=STEEL)
    return img


def hook_shape(d, x, y, up=True, color=STEEL):
    """A three-pronged grappling hook, 7 px, its points facing up (or down)."""
    s = -1 if up else 1
    d.line((x, y, x, y - s * 4), fill=color)
    d.arc((x - 3, y + s * 0 - 3, x + 3, y + 3), 0 if up else 180, 180 if up else 360, fill=color)
    d.point((x - 3, y - s), fill=color)
    d.point((x + 3, y - s), fill=color)


def chain_line(d, p0, p1, sag=0):
    """A chain of alternating links from p0 to p1."""
    n = max(2, int(math.dist(p0, p1) / 3))
    for i in range(n + 1):
        t = i / n
        x = p0[0] + (p1[0] - p0[0]) * t
        y = p0[1] + (p1[1] - p0[1]) * t + sag * math.sin(t * math.pi)
        d.point((round(x), round(y)), fill=CHAIN if i % 2 else CHAIN_DARK)
        d.point((round(x) + 1, round(y)), fill=CHAIN_DARK if i % 2 else CHAIN)


def space(w, h, seed):
    rng = random.Random(seed)
    img = Image.new("RGBA", (w, h), SPACE + (255,))
    d = ImageDraw.Draw(img)
    for _ in range(w * h // 90):
        d.point((rng.randrange(w), rng.randrange(h)), fill=rng.choice((STAR, GLOW, (120, 110, 170))))
    # the dust current, as in the ship battles
    for k in range(5):
        y = rng.randrange(h)
        d.line((0, y, w, y + rng.randint(-6, 6)), fill=(60, 52, 96))
    return img


def battle_frames():
    """How the boarding starts: four frames of the ship battle, 160x96 each."""
    lasta = sprite("assets/art/ship_battle/lasta.png")
    turtle = turtle_ship()
    frames = []

    # 1. The Turtles' ship comes alongside; a red strip shows where the hook will fly.
    fr = space(160, 96, 1)
    fr.alpha_composite(lasta, (60, 8))
    fr.alpha_composite(turtle, (34, 52))
    d = ImageDraw.Draw(fr, "RGBA")
    d.rectangle((60, 46, 68, 58), fill=WARN + (90,), outline=WARN + (230,))
    frames.append((fr, "1. The Turtles' ship comes alongside. A red strip shows where the hook will fly, a second before it does: steer away or take it."))

    # 2. The hook flies on its chain.
    fr = space(160, 96, 1)
    fr.alpha_composite(lasta, (60, 8))
    fr.alpha_composite(turtle, (34, 52))
    d = ImageDraw.Draw(fr)
    chain_line(d, (63, 54), (82, 40))
    hook_shape(d, 82, 40)
    frames.append((fr, "2. The hook flies on its chain. TNT still hurts their ship, but they don't need it whole."))

    # 3. It bites into the Lasta's hull and the winch pulls the ships together.
    fr = space(160, 96, 1)
    fr.alpha_composite(lasta, (60, 14))
    fr.alpha_composite(turtle, (50, 46))
    d = ImageDraw.Draw(fr)
    chain_line(d, (79, 48), (88, 44))
    hook_shape(d, 88, 44)
    for x, y in ((92, 40), (96, 44), (86, 38)):
        d.point((x, y), fill=GLOW_HOT)
    frames.append((fr, "3. The hook bites into the hull and the winch pulls the ships side by side. The battle ends."))

    # 4. On the roofs: the Turtles throw planks across and come over.
    fr = space(160, 96, 2)
    d = ImageDraw.Draw(fr)
    d.rectangle((10, 6, 150, 34), fill=WOOD, outline=INK)
    d.ellipse((14, 58, 140, 92), fill=PLATE, outline=INK)
    for x0 in (50, 100):
        d.rectangle((x0, 34, x0 + 8, 62), fill=WOOD_LIGHT, outline=INK)
    chain_line(d, (78, 60), (78, 34))
    p = party()
    for key, x in (("mc", 40), ("donat", 76), ("davor", 120)):
        place(fr, p[key], x, 32)
    place(fr, pumpoo(), 54, 84)
    place(fr, shelly(), 104, 60)
    frames.append((fr, "4. Up on the roofs: the Turtles throw two planks across and come over the rail. Pumpoo: \"Knock knock!\""))
    return frames


# ---------- the arena: the Lasta's deck and the Turtles' roof ----------

def turtle_roof():
    """The Turtles' ship's roof, half size, nose right: the shell plates with snow on them, a rim
    railing, the head cockpit dome at the nose, the hook winch on the north rim, Pumpoo's water
    standpipe, Sandro's easel, a snowman and two snow drifts. Returns the image and the floor plan
    in roof pixels."""
    rng = random.Random(77)
    w, h = ROOF_W, ROOF_H
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    # flippers sticking out under the shell
    for pts in (((150, 10), (176, 0), (190, 6), (170, 22)), ((150, h - 10), (176, h), (190, h - 6), (170, h - 22)),
                ((40, 14), (20, 2), (30, 0), (56, 12)), ((40, h - 14), (20, h - 2), (30, h), (56, h - 12))):
        d.polygon(pts, fill=TEAL, outline=INK)
    # the head cockpit at the nose
    d.ellipse((204, 40, 254, 96), fill=TEAL, outline=INK)
    d.ellipse((220, 52, 248, 84), fill=ship_art.GLASS, outline=INK)
    d.arc((224, 56, 244, 76), 200, 260, fill=ship_art.GLASS_LIGHT, width=2)
    # the shell: teal rim, then plates
    d.ellipse((0, 4, 220, h - 4), fill=TEAL_DARK, outline=INK)
    d.ellipse((8, 12, 212, h - 12), fill=PLATE)
    cx, cy = 110, h // 2
    # plate lines: rings of hexagon-like plates
    for ring, (rx, ry) in enumerate(((36, 22), (70, 42))):
        d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), outline=PLATE_LIGHT)
    for i in range(6):
        t = i * math.pi / 3 + math.pi / 6
        d.line((cx + 36 * math.cos(t), cy + 22 * math.sin(t), cx + 100 * math.cos(t), cy + 58 * math.sin(t)), fill=PLATE_LIGHT)
    # the big snowflake in the middle plates
    for i in range(6):
        t = i * math.pi / 3
        ex, ey = cx + 30 * math.cos(t), cy + 18 * math.sin(t)
        d.line((cx, cy, ex, ey), fill=SNOW, width=2)
        mx, my = cx + 18 * math.cos(t), cy + 11 * math.sin(t)
        for s in (-1, 1):
            d.line((mx, my, mx + 6 * math.cos(t + s * 0.9), my + 4 * math.sin(t + s * 0.9)), fill=SNOW)
    # snow dusting
    for _ in range(140):
        a, r = rng.random() * math.tau, math.sqrt(rng.random())
        d.point((cx + math.cos(a) * 96 * r, cy + math.sin(a) * 52 * r), fill=rng.choice((SNOW, ICE)))
    # snow drifts against the rim
    for x, y, rx, ry in ((40, 40, 14, 6), (160, 104, 16, 7)):
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=SNOW, outline=ICE_DARK)
    # rim railing posts
    for i in range(36):
        t = i / 36 * math.tau
        x, y = cx + 104 * math.cos(t), cy + 58 * math.sin(t)
        if 196 < x:  # open where the cockpit starts
            continue
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=STEEL, outline=INK)
    # the hook winch on the north rim, its chain running up to the Lasta
    d.rectangle((104, 6, 122, 18), fill=IRON, outline=INK)
    d.ellipse((108, 8, 118, 16), fill=STEEL, outline=INK)
    d.line((113, 8, 113, 16), fill=IRON)
    # Pumpoo's water standpipe with a hand pump, where he refills his tank
    d.rectangle((52, 92, 62, 104), fill=WATER, outline=INK)
    d.rectangle((54, 84, 60, 92), fill=STEEL, outline=INK)
    d.line((60, 86, 68, 82), fill=IRON, width=2)
    # Sandro's easel and a snowman on the south side
    lay = Image.new("RGBA", (w, h))
    easel(ImageDraw.Draw(lay), 150, 112)
    img.alpha_composite(lay)
    small = snowman()
    img.alpha_composite(small, (88, 98))
    plan = {
        # an oval inside the rim railing
        "walk": (22, 22, 198, h - 22),
        "blocked": [(102, 4, 124, 20), (50, 80, 70, 106), (138, 92, 160, 114), (86, 96, 102, 116)],
        "winch": (113, 24), "pump": (64, 108),
        "pumpoo": (110, 60), "sandro": (150, 90), "fidger": (70, 48), "carrotnose": (176, 70), "shelly": (40, 72),
    }
    return img, plan


def arena():
    """The whole boarding arena at half size: the Lasta's deck on top, the Turtles' roof below,
    the chain and the planks between. Returns the image and the floor plan."""
    rng = random.Random(5)
    img = Image.new("RGBA", (ARENA_W, ARENA_H), SPACE + (255,))
    d = ImageDraw.Draw(img)
    for _ in range(260):
        d.point((rng.randrange(ARENA_W), rng.randrange(ARENA_H)), fill=rng.choice((STAR, GLOW, (120, 110, 170))))
    deck, deck_plan = ship_art.top_deck(apron=False)
    img.alpha_composite(deck.crop((0, 0, DECK_W, DECK_H - 14)), (0, 0))  # drop the deck's own stars below the hull
    roof, roof_plan = turtle_roof()
    img.alpha_composite(roof, (ROOF_X, ROOF_Y))
    d = ImageDraw.Draw(img)
    # the hook: bitten into the Lasta's south hull plating, the chain down to the winch
    hook_y = DECK_H - 20
    chain_line(d, (ROOF_X + 113, ROOF_Y + 10), (ROOF_X + 113, hook_y + 4))
    hook_shape(d, ROOF_X + 113, hook_y, up=False)
    # two planks over the gap, over the broken rail
    rail_y = 82 + ship_art.DECK_DEPTH
    for x0, x1 in PLANKS:
        d.rectangle((x0, rail_y - 4, x1, ROOF_Y + 26), fill=WOOD_LIGHT, outline=INK)
        for y in range(rail_y, ROOF_Y + 26, 6):
            d.line((x0 + 1, y, x1 - 1, y), fill=WOOD_DARK)
    # ("rect" or "oval", box): the deck and the planks are rectangles, the shell roof an oval
    walk = [("rect", deck_plan["walk"]), ("oval", (ROOF_X + roof_plan["walk"][0], ROOF_Y + roof_plan["walk"][1],
                                                  ROOF_X + roof_plan["walk"][2], ROOF_Y + roof_plan["walk"][3]))]
    walk += [("rect", (x0 + 2, deck_plan["walk"][3], x1 - 2, ROOF_Y + 30)) for x0, x1 in PLANKS]
    blocked = list(deck_plan["blocked"]) + [(ROOF_X + a, ROOF_Y + b, ROOF_X + c, ROOF_Y + e)
                                            for a, b, c, e in roof_plan["blocked"]]
    points = {"party_mc": (120, 92), "party_donat": (150, 100), "party_davor": (96, 84), "party_opto": (176, 96),
              "hook": (ROOF_X + 113, deck_plan["walk"][3] - 4),  # the deck by the rail where the hook bit
              "plank_west": ((PLANKS[0][0] + PLANKS[0][1]) // 2, DECK_H + GAP // 2),
              "plank_east": ((PLANKS[1][0] + PLANKS[1][1]) // 2, DECK_H + GAP // 2)}
    for name in ("winch", "pump", "pumpoo", "sandro", "fidger", "carrotnose", "shelly"):
        x, y = roof_plan[name]
        points[name] = (ROOF_X + x, ROOF_Y + y)
    return img, {"walk": walk, "blocked": blocked, "points": points}


def arena_scene(base):
    """The arena at 2x with everyone placed at game size, mid-fight."""
    big = base.resize((base.width * 2, base.height * 2), Image.NEAREST)
    _, plan = arena()
    pts = {k: (v[0] * 2, v[1] * 2) for k, v in plan["points"].items()}
    p = party()
    opto = sprite("assets/art/skamp/opto.png")
    lay = Image.new("RGBA", big.size)
    ld = ImageDraw.Draw(lay)
    # Pumpoo's ice floor on the east plank, Fidger's cloud on the west of their roof
    ld.ellipse((pts["plank_east"][0] - 30, pts["plank_east"][1] - 40, pts["plank_east"][0] + 30, pts["plank_east"][1] + 40),
               fill=ICE + (150,), outline=ICE_DARK + (220,))
    ld.ellipse((pts["fidger"][0] - 34, pts["fidger"][1] - 24, pts["fidger"][0] + 34, pts["fidger"][1] + 24), fill=SNOW + (170,))
    warn_circle(ld, pts["party_davor"][0], pts["party_davor"][1] - 4, 20, 60)
    big.alpha_composite(lay)
    for key, spr in (("party_mc", p["mc"]), ("party_donat", p["donat"]), ("party_davor", p["davor"]), ("party_opto", opto)):
        place(big, spr, *pts[key])
    place(big, shelly(), pts["party_davor"][0] + 22, pts["party_davor"][1] + 2)
    place(big, pumpoo(), pts["plank_east"][0], pts["plank_east"][1] + 30)
    place(big, sandro(), *pts["sandro"])
    place(big, fidger(), *pts["fidger"])
    place(big, carrotnose(), *pts["carrotnose"])
    place(big, snowman(), pts["carrotnose"][0] - 30, pts["carrotnose"][1] - 16)
    return big


def floor_plan(base):
    _, plan = arena()
    img = base.copy()
    d = ImageDraw.Draw(img, "RGBA")
    for kind, box in plan["walk"]:
        (d.ellipse if kind == "oval" else d.rectangle)(box, outline=(90, 230, 110, 255))
    for box in plan["blocked"]:
        d.rectangle(box, fill=(230, 60, 60, 90), outline=(230, 60, 60, 255))
    big = img.resize((img.width * 2, img.height * 2), Image.NEAREST)
    bd = ImageDraw.Draw(big)
    for name, (x, y) in plan["points"].items():
        x, y = x * 2, y * 2
        bd.ellipse((x - 3, y - 3, x + 3, y + 3), fill=YELLOW, outline=INK)
        bd.text((x + 5, y - 6), name, font=FONT, fill=CREAM)
    return big


# ---------- the sheet ----------

BG = (34, 44, 58, 255)


def build():
    base, _ = arena()
    sheet = Image.new("RGBA", (1480, 1560), BG)
    d = ImageDraw.Draw(sheet)
    d.text((14, 8), "THE SNOW TURTLES BOARD THE LASTA - on the flight from Skamp to Smokva, after Davor's drills. "
           "A ship battle that ends with their hook, then the fight on the two roofs.", font=FONT, fill=CREAM)

    # the ship, big and at game size
    label(d, 14, 28, "THE TURTLES' SHIP (ship battle)")
    ship = turtle_ship()
    sheet.alpha_composite(ship.resize((ship.width * 5, ship.height * 5), Image.NEAREST), (14, 48))
    sheet.alpha_composite(ship, (350, 48 + 240 - ship.height))
    sheet.alpha_composite(sprite("assets/art/ship_battle/lasta.png"), (350, 140))
    d.text((350, 126), "game size, with the Lasta", font=FONT, fill=CREAM)
    for i, line in enumerate(wrap(d, "A turtle seen from above: the shell is the hull, ice-blue plates whose lines make the gang's "
                                  "snowflake, a teal rim, four flippers for wings, the head is the cockpit. The hook launcher "
                                  "sits on the port side, so the hook flies broadside like the TNT.", 330)):
        d.text((14, 292 + i * 12), line, font=FONT, fill=CREAM)
    badge = badge_large()
    sheet.alpha_composite(badge.resize((60, 60), Image.NEAREST), (440, 48))

    # how it starts
    label(d, 540, 28, "HOW IT STARTS")
    for i, (fr, cap) in enumerate(battle_frames()):
        x = 540 + i * 232
        sheet.alpha_composite(fr.resize((224, 134), Image.NEAREST), (x, 48))
        for j, line in enumerate(wrap(d, cap, 220)):
            d.text((x, 190 + j * 12), line, font=FONT, fill=CREAM)
    rules = ("Proposed rules: the Turtles' ship keeps close and only fires the hook from the side, with the red strip as "
             "warning. The battle can't be lost: if the Lasta's hull runs low, or their ship's hull hits 0, they fire the "
             "hook from point blank and it always catches. Dodging the hook only buys time to land more TNT, which "
             "costs them nothing in the roof fight (hackers are never weakened), so it is for style and for Veki's comments.")
    for j, line in enumerate(wrap(d, rules, 920)):
        d.text((540, 262 + j * 12), line, font=FONT, fill=(255, 236, 140))

    # the arena mid-fight
    y0 = 340
    label(d, 14, y0, "THE ROOFS, MID-FIGHT (game size)")
    scene = arena_scene(base)
    sheet.alpha_composite(scene, (14, y0 + 20))
    notes = ("North: the Lasta's top deck as it is. South: the Turtles' roof, the shell plates with snow on them, the "
             "hook winch on the north rim, Pumpoo's water standpipe where he refills his tank, Sandro's easel, a snowman. "
             "Between them the hook chain and two planks over the broken rail. Nobody can step off into space. "
             "In the picture: Shelly runs circles round Davor, Pumpoo has frozen the east plank, Fidger's cloud hides the "
             "west of their roof, Mr. CarrotNose has a snowman up, Sandro paints by his easel.")
    for j, line in enumerate(wrap(d, notes, 560)):
        d.text((14, y0 + 30 + scene.height + j * 12), line, font=FONT, fill=CREAM)

    # floor plan
    label(d, 620, y0, "FLOOR PLAN")
    plan = floor_plan(base)
    sheet.alpha_composite(plan, (620, y0 + 20))
    d.text((620, y0 + 26 + plan.height), "Green: walkable. Red: blocked. Yellow: points (half size from the arena's top left).",
           font=FONT, fill=CREAM)

    # the fight
    y1 = y0 + 30 + scene.height + 90
    label(d, 14, y1, "THE FIGHT (proposed)")
    fight = [
        "The party (MC, Donat, Davor, Opto) starts on the Lasta's deck by the hatch. All five Turtles come over the planks, "
        "each with the power and drawback from the Snow Turtles sheet. Party orders (Q, R, T) and body switching (1-4) work as on Smokva.",
        "Pumpoo's ice floor makes the planks and the deck slippery for both sides. When his tank is empty he walks back to the "
        "standpipe on his roof to refill it: that is the moment to hit him.",
        "It is a test, so nobody dies: a beaten Turtle sits down at the rail (\"Ow. Fair.\"), a beaten party member is knocked down "
        "as in the other party fights. The fight is won when all five are down.",
        "If the party loses, Pumpoo laughs, helps everyone up and they start again from the deck (\"Again! You were almost interesting.\").",
        "After the fight: the Turtles say it was a test, admit they hit the diplomats' ship at Chvarak on Julius's orders (the "
        "tension scene), propose the attack on Julius, and warn that Dvornik's ship is on Smokva. That leads to the Dvornik chapter.",
    ]
    yy = y1 + 20
    for para in fight:
        for j, line in enumerate(wrap(d, "- " + para, 1440)):
            d.text((14, yy), line, font=FONT, fill=CREAM)
            yy += 12
        yy += 4
    return sheet.crop((0, 0, 1480, yy + 14))


def sandro_as_davor():
    """Sandro painted to look like Davor: Davor's sprite, still holding the brush, dripping teal."""
    img = sprite("assets/art/engineeria/davor.png").copy()
    d = ImageDraw.Draw(img)
    d.line((20, 6, 20, 30), fill=WOOD_DARK + (255,))
    d.rectangle((19, 3, 21, 7), fill=TEAL + (255,), outline=INK + (255,))
    for x, y in ((8, 31), (13, 33), (17, 32), (20, 9)):
        d.point((x, y), fill=TEAL + (255,))
        d.point((x, y + 1), fill=TEAL_DARK + (255,))
    return img


def export_sprites():
    """The game sprites, 24x36 like the other hackers: each Turtle standing, plus the poses
    their powers use."""
    SPRITES.mkdir(parents=True, exist_ok=True)
    out = {
        "pumpoo": pumpoo(), "pumpoo_pump": pumpoo("pump"),
        "sandro": sandro(), "sandro_paint": sandro("paint"), "sandro_davor": sandro_as_davor(),
        "fidger": fidger(), "fidger_spin": spin_blur(fidger()),
        "carrotnose": carrotnose(), "carrotnose_cold": tint(carrotnose(), (120, 170, 240), 0.45),
        "shelly": shelly(), "shelly_tired": shelly("tired"),
        "snowman": snowman(),
    }
    for name, img in out.items():
        img.save(SPRITES / f"{name}.png")
    return out


def main():
    SHIP_OUT.parent.mkdir(parents=True, exist_ok=True)
    turtle_ship().save(SHIP_OUT)
    export_sprites()
    build().convert("RGB").save(OUT)
    print(SHIP_OUT.relative_to(ROOT))
    print(OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
