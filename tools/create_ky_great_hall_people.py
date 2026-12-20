#!/usr/bin/python3
"""The people the great hall floor adds for Opto's night walk (2026-11-28), drawn like the KY
hackers of create_ky_crater_concept.py (24x36, the Breecian sprite layout, the same head):

- cucha(): Cucha, a senior in his last year at the school, a Polish highlander, named after
  his cloak. He sleeps in the seniors' corridor. The KY tunic under a brown cucha, the
  highlanders' felt cloak, thrown round him like a blanket; the black highland hat with its band of white shells pulled down
  over his eyes, white felt trousers with the red parzenica hearts, one silver earring.
- night_cook(): the night cook of the dining hall, a tired woman who feeds the guards their
  soup at night. Not a hacker and not in uniform: a grey work dress, a stained apron, the
  sleeves rolled up, a scarf, a ladle.

build_phoenix_world.py people() writes them to assets/art/phoenix/ (ky_cucha.png,
ky_night_cook.png). Run by itself, this writes /tmp/check/great_hall_new_characters.png:
the two of them and the school guard (ky_guard.png), at 8x. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

import create_ky_crater_concept as kc
from create_ky_crater_concept import BLACK, LINE, SILVER, SKIN, WHITE, WHITE_D, WOOD, FLAG, INK

CUCHA = (150, 106, 70)
CUCHA_D = (110, 76, 50)
FELT = (226, 220, 204)
GREY = (112, 106, 112)
APRON = (214, 206, 190)
STAIN = (170, 120, 84)
SCARF = (96, 120, 92)


def cucha():
    img, d = kc.body(trousers=FELT, sleeves=(CUCHA, CUCHA), hair=(70, 48, 30))
    # the cloak over both shoulders and hanging past the belt on each side, worn like a blanket
    d.rectangle((6, 21, 8, 30), fill=CUCHA, outline=LINE)
    d.rectangle((15, 21, 17, 30), fill=CUCHA, outline=LINE)
    d.line((7, 22, 7, 29), fill=CUCHA_D)
    d.line((16, 22, 16, 29), fill=CUCHA_D)
    d.line((8, 21, 15, 21), fill=CUCHA_D)                                            # its collar, turned up
    kc.badge(d, 12, 23)
    # the parzenica, a red heart on each trouser leg
    for x in (9, 14):
        d.point((x, 29), fill=FLAG)
        d.point((x - 1 if x == 9 else x + 1, 28), fill=FLAG)
    # the highland hat, pulled down to the eyes: a low black crown, a wide brim, white shells
    d.rectangle((9, 12, 14, 15), fill=BLACK, outline=INK)
    d.line((6, 16, 17, 16), fill=BLACK)
    d.line((7, 17, 16, 17), fill=INK)
    for x in (9, 10, 12, 13, 14):
        d.point((x, 14), fill=WHITE)
    d.point((12, 18), fill=SKIN)                                                     # the eye under the brim:
    d.line((11, 18, 12, 18), fill=LINE)                                              # shut, a line
    d.point((11, 20), fill=BLACK)                                                    # mouth open: a yawn
    d.point((8, 20), fill=SILVER)                                                    # the earring
    return img


def night_cook():
    img, d = kc.body(tunic=GREY, sleeves=(SKIN, SKIN), skirt=GREY, hair=(150, 140, 136))
    d.rectangle((9, 22, 14, 32), fill=APRON, outline=LINE)                           # the apron
    d.point((10, 25), fill=STAIN)
    d.point((13, 28), fill=STAIN)
    d.point((11, 30), fill=STAIN)
    d.rectangle((8, 13, 15, 16), fill=SCARF, outline=INK)                            # the scarf
    d.point((15, 17), fill=SCARF)
    d.point((11, 20), fill=LINE)                                                     # mouth turned down
    d.line((18, 18, 18, 27), fill=SILVER)                                            # the ladle
    d.rectangle((17, 27, 19, 28), fill=SILVER, outline=LINE)
    return img


def check_picture(out):
    guard = Image.open(HERE / "assets/art/phoenix/ky_guard.png").convert("RGBA")
    figures = [("Cucha", cucha()), ("night cook", night_cook()), ("guard", guard), ("guard", guard)]
    scale = 8
    sheet = Image.new("RGB", (len(figures) * 30 * scale, 46 * scale), (44, 36, 46))
    d = ImageDraw.Draw(sheet)
    for i, (name, img) in enumerate(figures):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        x = i * 30 * scale + (30 * scale - big.width) // 2
        sheet.paste(big, (x, 2 * scale), big)
        d.text((i * 30 * scale + 12, 40 * scale), name, fill=(240, 232, 214))
    sheet.save(out)


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/check/great_hall_new_characters.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    check_picture(out)
    print(out)
