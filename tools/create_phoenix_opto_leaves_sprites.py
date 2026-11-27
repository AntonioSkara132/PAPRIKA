#!/usr/bin/python3
"""Game sprites for step 5 on Phoenix, Opto's send-off (PhoenixOptoLeaves), from the concept
sheet tools/create_phoenix_opto_leaves_concept.py (picks of 2026-11-25):

- assets/art/phoenix/ko_carriage.png: the closed black obsidian carriage with two horses and the
  red KinderYouth phoenix on its door (the sheet's carriage(), 120 x 52);
- assets/art/phoenix/ky_guard.png: a KinderYouth guard in a black obsidian helmet with a spear
  (the sheet's masked_guard()), who stands at the quarry gate;
- assets/art/phoenix/quarry_gate.png: the gate across the quarry road, two obsidian posts and a
  red and black barrier, 48 x 20.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas
from create_phoenix_concept import OBSIDIAN, OBS_MID, GOLD
from create_phoenix_opto_leaves_concept import carriage, masked_guard, KY_RED, HERE

OUT = HERE / "assets/art/phoenix"


def quarry_gate():
    """The barrier seen from the south: a post on each side with a red lamp on top, and a bar
    with red and black stripes across the road."""
    img, d = canvas(48, 20)
    for x in (0, 42):
        d.rectangle((x, 2, x + 5, 19), fill=OBSIDIAN, outline=INK)
        d.rectangle((x + 1, 0, x + 4, 3), fill=KY_RED, outline=INK)
        d.point((x + 2, 9), fill=GOLD)
    d.rectangle((6, 9, 41, 13), fill=OBS_MID, outline=INK)
    for x in range(8, 40, 8):
        d.rectangle((x, 10, x + 3, 12), fill=KY_RED)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, img in (("ko_carriage.png", carriage()), ("ky_guard.png", masked_guard()), ("quarry_gate.png", quarry_gate())):
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)


if __name__ == "__main__":
    main()
