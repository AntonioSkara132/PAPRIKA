#!/usr/bin/python3
"""Game sprites for the homecoming in Phoenix after Krpa, from the approved concept sheets
(tools/create_phoenix_victory_concept.py, picks of 2026-11-25):

- assets/art/phoenix/student.png: the Lenovijan student who shoots at Gregorio (candidate A);
- assets/art/phoenix/needle.png: the courier ship Malko offers Veki (ship A, the needle).

Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from create_phoenix_victory_concept import assassin_student, ship_swift, HERE

OUT = HERE / "assets/art/phoenix"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, img in (("student.png", assassin_student()), ("needle.png", ship_swift())):
        img = img.crop(img.getbbox()) if name == "needle.png" else img
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)


if __name__ == "__main__":
    main()
