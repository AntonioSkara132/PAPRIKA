#!/usr/bin/python3
"""In-game sprites for the guards in Julius's palace on Ambar, drawn pixel for pixel as on
art/concepts/palace_phase2_concept.png (tools/create_palace_phase2_concept.py).

Each option on the sheet has a close-fighting guard and a guard who shoots. Pass the chosen option
(A, B or C) as the first argument; the default is A. 24x36 transparent canvases.
Run with /usr/bin/python3. Writes assets/art/ambar/palace_guard.png and palace_crossbow.png.
"""

import sys
from pathlib import Path

import create_palace_phase2_concept as phase2

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar"
OPTIONS = {
    "A": (phase2.guard_a_halberd, phase2.guard_a_crossbow),
    "B": (phase2.guard_b_spear, phase2.guard_b_sword),
    "C": (phase2.guard_c_greatsword, phase2.guard_c_bow),
}


def main():
    option = (sys.argv[1] if len(sys.argv) > 1 else "A").upper()
    close, shooter = OPTIONS[option]
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in (("palace_guard", close), ("palace_crossbow", shooter)):
        path = OUT / f"{name}.png"
        draw().save(path)
        print(path.relative_to(ROOT), "option", option)


if __name__ == "__main__":
    main()
