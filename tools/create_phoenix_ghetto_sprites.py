#!/usr/bin/python3
"""Game sprites for step 4 after Krpa, the MC in the Lenovijan ghetto, from the approved sheet
(tools/create_phoenix_ghetto_concept.py, picks of 2026-11-25):

- assets/art/phoenix/lenovijan_mother.png: the student's mother (B: grey hair, his cap in her
  hands), 16 x 24;
- assets/art/phoenix/lenovijan_sister.png: his younger sister (A: about ten, braids, a coat
  too big for her), 13 x 19;
- assets/art/phoenix/ridge.png: the ridge of basalt the MC raises across the lava channel
  (crossing B), 50 x 20, drawn over the channel by PhoenixGhetto once it is raised.

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_otpornik_concept import INK, canvas
from create_phoenix_concept import BASALT, BASALT_LIGHT, OBS_MID, LAVA_HOT
from create_phoenix_ghetto_concept import mother_jacket, sister_braids, HERE

OUT = HERE / "assets/art/phoenix"


def ridge():
    """The ridge seen from above, as on the sheet's crossing B: a slab of basalt with ribs
    across it, a dark seam along the middle, and lava still glowing at its edges."""
    img, d = canvas(50, 20)
    d.polygon([(0, 3), (6, 0), (44, 0), (49, 3), (49, 17), (44, 19), (6, 19), (0, 17)], fill=BASALT, outline=INK)
    for x in range(4, 46, 6):
        d.line((x, 2, x + 2, 17), fill=BASALT_LIGHT)
    d.line((2, 10, 47, 10), fill=OBS_MID)
    for x, y in ((1, 4), (48, 15), (1, 15), (48, 4)):
        d.point((x, y), fill=LAVA_HOT)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, img in (("lenovijan_mother.png", mother_jacket()), ("lenovijan_sister.png", sister_braids()), ("ridge.png", ridge())):
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)


if __name__ == "__main__":
    main()
