"""Builds the map of the Dust Coyotes' raid on the Lasta (CoyoteRaidWorld): maps/coyote_raid.tmj,
coyote_raid_terrain.tsj, coyote_raid_objects.tsj and the art in assets/art/coyote_raid/.

One area, "deck": the Lasta's top deck in flight (create_otpornik_ship_art.top_deck, the same
deck the Snow Turtles boarded), drawn at 2x like the other decks, with the Coyotes' skiffs
(tools/create_coyotes_concept.py) roped alongside her north and south rails, where the riders
jumped across. The walkable floor is the deck's own plan (its walk rectangle minus its crates,
rigging and gear).

Markers, in the area's pixels (FlagshipWorld's builder, build_flagship_world.build_map, puts them
on open ground and fails the build if one is not):
- deck_mc_at, deck_donat_at, deck_opto_at: the party, by the hatch; deck_veki_at: Veki at it;
- deck_sundown_at, deck_lasso_at, deck_dolly_at, deck_deadeye_at: the four named Coyotes,
  landed at the rails at the deck's bow end;
- deck_rider_1_at .. deck_rider_8_at: where plain riders who boarded stand;
- deck_rect_origin / deck_rect_end.
Run with --debug to write /dev/shm/coyote_raid_map.png.
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_flagship_world as bf  # noqa: E402
import create_otpornik_ship_art as ship_art  # noqa: E402
from create_otpornik_ship_art import INK, SPACE, STAR, GLOW  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets/art/coyote_raid"
SKIFFS = ROOT / "assets/art/ship_battle"
ROPE = (214, 186, 120)

# Half-size canvas; the deck sits at DECK_AT in it. The area is this at 2x.
HALF_W, HALF_H = 320, 220
DECK_AT = (16, 30)


def _half_to_area(x, y):
    return (DECK_AT[0] + x) * 2, (DECK_AT[1] + y) * 2


def deck() -> bf.Area:
    rng = random.Random(77)
    half = Image.new("RGBA", (HALF_W, HALF_H), SPACE + (255,))
    d = ImageDraw.Draw(half)
    for _ in range(320):
        d.point((rng.randrange(HALF_W), rng.randrange(HALF_H)), fill=rng.choice((STAR, GLOW, (120, 110, 170))))
    for _ in range(4):  # the dust current, as in the ship battles
        y = rng.randrange(HALF_H)
        d.line((0, y, HALF_W, y + rng.randint(-6, 6)), fill=(60, 52, 96))
    top, plan = ship_art.top_deck(apron=False)
    half.alpha_composite(top, DECK_AT)
    img = half.resize((HALF_W * 2, HALF_H * 2), Image.NEAREST)
    # The skiffs alongside, at game size, nose right like the Lasta, roped to her rails.
    d = ImageDraw.Draw(img)
    hull_top = (DECK_AT[1] + 22) * 2
    hull_bottom = (DECK_AT[1] + 92 + ship_art.DECK_DEPTH) * 2
    moored = [("sundown", 380, hull_top - 20), ("lasso", 300, hull_top - 22), ("rider", 196, hull_top - 20),
              ("dolly", 360, hull_bottom + 2), ("deadeye", 270, hull_bottom + 4), ("rider", 160, hull_bottom + 2)]
    for kind, x, y in moored:
        skiff = Image.open(SKIFFS / f"coyote_skiff_{kind}.png").convert("RGBA")
        img.alpha_composite(skiff, (x, y))
        rail = hull_top + 4 if y < hull_top else hull_bottom - 4
        d.line((x + 10, y + 9, x + 4, rail), fill=ROPE)
        d.line((x + 24, y + 9, x + 30, rail), fill=ROPE)
    # Walkable: the deck's plan at 2x.
    walk = Image.new("L", img.size, 0)
    wd = ImageDraw.Draw(walk)
    x0, y0, x1, y1 = plan["walk"]
    wd.rectangle((*_half_to_area(x0, y0), *_half_to_area(x1, y1)), fill=255)
    for bx0, by0, bx1, by1 in plan["blocked"]:
        wd.rectangle((*_half_to_area(bx0, by0), *_half_to_area(bx1, by1)), fill=0)
    points = {
        "deck_mc_at": (210, 200), "deck_veki_at": (272, 178), "deck_donat_at": (186, 216), "deck_opto_at": (236, 214),
        "deck_sundown_at": (390, 220), "deck_lasso_at": (330, 160), "deck_dolly_at": (330, 272),
        "deck_deadeye_at": (444, 222),
        "deck_rider_1_at": (262, 156), "deck_rider_2_at": (300, 276), "deck_rider_3_at": (222, 152),
        "deck_rider_4_at": (404, 196), "deck_rider_5_at": (252, 274), "deck_rider_6_at": (300, 150),
        "deck_rider_7_at": (404, 248), "deck_rider_8_at": (130, 200),
    }
    return bf.Area(img, walk, points, [])


AREAS = {"deck": deck}


def main():
    bf.build_map(AREAS, ASSETS, "coyote_raid")


if __name__ == "__main__":
    main()
