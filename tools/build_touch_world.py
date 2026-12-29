#!/usr/bin/python3
"""Builds the walkable Touch (TouchWorld) from tools/create_touch_map.py: maps/touch.tmj,
touch_terrain.tsj, touch_objects.tsj and the art in assets/art/touch/ (people/ and props/ too).

The areas, at the size people are drawn at:
- "touch": the landing, the tall wheat, the town, the fencing school's yard, the two homes, the
  harbour with BugBeard's ship, the straw barns and the burning farm.
- "hall" and "gallery": inside the fencing school.
- "inn", "donat_home", "davor_home".
- "tunnels": the grain tunnels, from the well to the barge dock under the quay (GrainTunnels).
- "roof": the roof of the great silo (SiloRoof). It lies beside "hall" on the map, because there is
  no height left under the tunnels.
- "quay": the harbour quay with BugBeard's ship awake on it (ShipQuay), from tools/create_touch_quay.py,
  which also draws the ship and the big locusts. It lies beside "inn".
- "top": the silo's roof again, with the ship lying in its east side (LastBattle), from
  tools/create_touch_top.py. It lies beside "quay".
New areas go last, so that the earlier ones keep their places in saved games.
Markers: "<area>_<point>_at". Run with --debug to write /dev/shm/touch_map.png.
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_flagship_world as bf  # noqa: E402
import create_touch_map as tm  # noqa: E402
import create_touch_quay as tq  # noqa: E402
import create_touch_top as tt  # noqa: E402

ASSETS = tm.ROOT / "assets/art/touch"


def surface():
    img, eat, mask, masks, wheat = tm.terrain()
    tm.lay_bodies(img)
    things = tm.scenery(mask, eat, masks)
    walk = Image.new("L", img.size, 255)
    d = ImageDraw.Draw(walk)
    # The hedges are low: people step over them, so every field is open. Only the tall wheat, the
    # water, the yard's wall and the buildings are in the way.
    walk.paste(0, (0, 0), masks["tall"])
    walk.paste(255, (0, 0), ImageChops.lighter(mask, masks["town"]))
    walk.paste(0, (0, 0), masks["water"].filter(ImageFilter.MaxFilter(5)))
    for x, y, rx, ry in ((438, 802, 58, 15), (752, 776, 44, 11)):      # before Donat's home and the mill
        d.ellipse((*tm.k((x - rx, y - ry)), *tm.k((x + rx, y + ry))), fill=255)
    walk.paste(255, (0, 0), mask)                                       # the road goes over the brook
    d.polygon(masks["plank"], fill=255)
    # The yard's wall is low but shut, but for its two gates.
    x0, y0, x1, y1 = tm.YARD
    d.ellipse(tm.YARD, fill=0)
    d.ellipse((x0 + 8, y0 + 5, x1 - 8, y1 - 10), fill=255)
    d.polygon(tm.ks([(276, 250), (334, 262), (330, 286), (280, 280)]), fill=255)
    d.polygon(tm.ks([(240, 300), (270, 300), (266, 334), (246, 334)]), fill=255)
    d.rectangle((0, 0, 9, tm.H), fill=0)
    d.rectangle((tm.W - 10, 0, tm.W, tm.H), fill=0)
    d.rectangle((0, 0, tm.W, 30), fill=0)
    d.rectangle((0, tm.H - 8, tm.W, tm.H), fill=0)
    scenery = list(wheat)
    for s, x, foot, (share, depth) in sorted(things, key=lambda t: t[2]):
        x, foot = int(x), int(foot)
        half = int(s.width * share / 2)
        d.rectangle((x - half, foot - depth, x + half, foot), fill=0)
        tm.tc.shadow(img, int(x - s.width * .48), foot - 5, int(x + s.width * .5), foot + 5)
        scenery.append((foot, x - s.width // 2, s))
    area = bf.Area(img, walk, {f"touch_{n}_at": tm.k(p) for n, p in tm.POINTS.items()}, scenery)
    area.pockets = True           # ground shut in by water or the wheat stays shut
    return area


def inside(name, make, points):
    img, walk, scenery = make()
    return bf.Area(img, walk, {f"{name}_{n}_at": p for n, p in points.items()}, scenery)


def from_above():
    """The harbour as it looks from the great silo's roof: half as large, with the silo in the middle."""
    area = surface()
    whole = area.img.convert("RGBA")
    for foot, x, s in sorted(area.scenery, key=lambda t: t[0]):
        whole.alpha_composite(s, (max(0, int(x)), max(0, int(foot - s.height))))
    # East of the map's edge the land goes on as its own mirror picture, so the bay closes.
    wide = Image.new("RGBA", (whole.width + 800, whole.height))
    wide.paste(whole, (0, 0))
    wide.paste(ImageOps.mirror(whole.crop((whole.width - 800, 0, whole.width, whole.height))), (whole.width, 0))
    whole = wide
    x, y = map(int, tm.k((1044, 400)))
    w, h = tm.ROOF_W, tm.ROOF_H
    left, top = x - tm.ROOF_MIDDLE[0] * 2, y - tm.ROOF_MIDDLE[1] * 2
    view = Image.new("RGBA", (w * 2, h * 2), tm.tc.WATER + (255,))
    view.paste(whole.crop((max(0, left), max(0, top), min(whole.width, left + w * 2), min(tm.H, top + h * 2))), (max(0, -left), max(0, -top)))
    return view.resize((w, h), Image.LANCZOS)


def main():
    bf.build_map({
        "touch": surface,
        "hall": lambda: inside("hall", tm.hall, tm.HALL_POINTS),
        "gallery": lambda: inside("gallery", tm.gallery, tm.GALLERY_POINTS),
        "inn": lambda: inside("inn", tm.inn_room, tm.INN_POINTS),
        "donat_home": lambda: inside("donat_home", tm.donat_home, tm.DONAT_POINTS),
        "davor_home": lambda: inside("davor_home", tm.davor_home, tm.DAVOR_POINTS),
        "tunnels": lambda: inside("tunnels", tm.tunnels, {n: tm.k(p) for n, p in tm.TUNNEL_POINTS.items()}),
        "roof": lambda: inside("roof", lambda: tm.silo_roof(from_above()), tm.ROOF_POINTS),
        "quay": lambda: inside("quay", tq.quay, tq.POINTS),
        "top": lambda: inside("top", lambda: tt.broken_roof(from_above()), tt.POINTS),
    }, ASSETS, "touch", gap=176, beside={"roof": ("hall", 400), "quay": ("inn", 300), "top": ("quay", 400)})
    for folder, pictures in (("people", tm.people()), ("props", tm.small_art() | tq.small_art() | tt.small_art())):
        (ASSETS / folder).mkdir(exist_ok=True)
        for name, picture in pictures.items():
            picture.save(ASSETS / folder / f"{name}.png")
    # BugBeard with his beard of locusts (tools/create_bugbeard_beard.py), for the fight.
    for state in ("full_1", "full_2", "thin", "bare"):
        Image.open(tm.ROOT / f"art/concepts/bubobrad/bugbeard_{state}.png").save(tm.ROOT / f"assets/art/bugbeard/bugbeard_{state}.png")


if __name__ == "__main__":
    main()
