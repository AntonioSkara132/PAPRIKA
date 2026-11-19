#!/usr/bin/python3
"""In-game sprites for the Sokoli, drawn pixel for pixel as on the approved sheets:

- Cena, Colonel Pjeskers, Flasta (both forms) and Nikola from art/concepts/sokoli_concept.png
  (tools/create_sokoli_concept.py).
- Pjeskers dressed as an ordinary cook, from art/concepts/palace_phase2_concept.png
  (tools/create_palace_phase2_concept.py): he wears it in the palace kitchen until he gives himself away.

Each is a 24x36 transparent canvas, like the other single-image hackers.
Run with /usr/bin/python3. Writes assets/art/ambar/cena.png, pjeskers.png, pjeskers_cook.png, flasta.png, flasta_raging.png
and nikola.png.
"""

from pathlib import Path

import create_palace_phase2_concept as phase2
import create_sokoli_concept as sokoli

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/art/ambar"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in (("cena", sokoli.cena), ("pjeskers", sokoli.pjeskers), ("pjeskers_cook", phase2.cook),
                       ("flasta", sokoli.flasta_a), ("flasta_raging", sokoli.flasta_b), ("nikola", sokoli.nikola)):
        path = OUT / f"{name}.png"
        draw().save(path)
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
