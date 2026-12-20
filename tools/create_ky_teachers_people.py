#!/usr/bin/python3
"""The people the teachers' floor adds (KyTeachersNight, 2026-11-28), drawn like the KY hackers of
create_ky_crater_concept.py (24x36, the Breecian sprite layout, the same head):

- jecerma(): Ječerma, the hacker who hides in the teachers' study as the junior handwriting teacher.
  A long grey teacher's coat, buttoned wrong, over the red embroidered ječerma vest with coloured dots
  down it, a gold chain, ink on his fingers, a quill behind his ear and a small red cap pushed to the side.
- opanak(): Opanak, the hacker glitched into the wall of the map room. Soft opanak shoes with turned-up
  toes (he makes no sound), a black scarf over his mouth, a short black sheepskin cap, a sheepskin vest
  over the KY tunic with violet dots on the sleeves, a short knife.
- librarian(): the school librarian, not a hacker: a grey cardigan over a dark dress, her hair in a bun,
  glasses, a ring of keys at her belt.
- drill_instructor(): the drill instructor, not a hacker: the staff's black tunic, a peaked cap, a
  moustache, a whistle on a cord, a cane.
- stairs_sergeant(): the sergeant of the squad at the far stairs: the school guard's black helmet and
  spear (assets/art/phoenix/ky_guard.png) with a gold sergeant's sash, a white crest and a horn.

build_phoenix_world.py people() writes them to assets/art/phoenix/ (ky_jecerma.png, ky_opanak.png,
ky_librarian.png, ky_drill_instructor.png, ky_stairs_sergeant.png). Run by itself, this writes
/tmp/check/teachers_new_characters.png: the five of them at 8x. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

import create_ky_crater_concept as kc
from create_ky_crater_concept import BLACK, LINE, SILVER, SKIN, TUNIC, WHITE, WOOD, FLAG, FUR, FLEECE, INK

COAT = (126, 128, 136)
COAT_D = (96, 98, 108)
GOLD = (232, 196, 84)
INK_BLUE = (40, 52, 120)
DOTS = ((250, 220, 70), (90, 220, 230), (240, 110, 200))
VIOLET = (170, 110, 240)
SHOE = (150, 100, 60)
CARDIGAN = (150, 150, 140)
DRESS = (70, 62, 80)
STAFF = (44, 40, 52)


def jecerma():
    img, d = kc.body(tunic=TUNIC, sleeves=(COAT, COAT), skirt=COAT, hair=(40, 30, 26))
    # the coat: down past the knees, open at the front over the vest, one button in the wrong hole
    d.rectangle((7, 22, 8, 27), fill=COAT)
    d.rectangle((15, 22, 16, 27), fill=COAT)
    d.rectangle((8, 27, 15, 31), fill=COAT)
    d.line((11, 28, 11, 31), fill=COAT_D)                                             # where the fronts meet
    d.line((8, 27, 15, 27), fill=COAT_D)                                              # the coat's belt
    d.point((9, 24), fill=SILVER)                                                     # the odd button
    # the ječerma vest between the coat's fronts: red with the coloured dots down it, gold braid
    d.rectangle((9, 22, 14, 27), fill=TUNIC)
    d.line((9, 22, 9, 27), fill=GOLD)
    d.line((14, 22, 14, 27), fill=GOLD)
    for (x, y), colour in zip(((10, 23), (13, 23), (11, 25), (12, 26), (10, 27)), DOTS + DOTS):
        d.point((x, y), fill=colour)
    d.line((10, 21, 13, 21), fill=GOLD)                                               # the gold chain
    d.point((7, 27), fill=INK_BLUE)                                                   # ink on his fingers
    d.point((16, 27), fill=INK_BLUE)
    # the small red cap pushed over one ear, its tassel hanging, and the quill behind the other
    d.rectangle((10, 12, 14, 14), fill=FLAG, outline=INK)
    d.line((14, 13, 16, 16), fill=BLACK)
    d.point((16, 17), fill=GOLD)
    d.line((8, 12, 9, 17), fill=WHITE)
    d.point((8, 11), fill=WHITE)
    return img


def opanak():
    img, d = kc.body(sleeves=(TUNIC, TUNIC), trousers=BLACK, hair=(26, 22, 26))
    for y in (22, 24, 26):                                                            # the sheepskin vest
        d.line((9, y, 10, y), fill=FUR)
        d.line((13, y, 14, y), fill=FUR)
    kc.badge(d, 12, 23)
    for x, y in ((7, 23), (16, 22), (8, 25), (15, 26)):                               # violet dots on the sleeves
        d.point((x, y), fill=VIOLET)
    d.rectangle((9, 19, 14, 20), fill=BLACK)                                          # the scarf over his mouth
    d.point((14, 21), fill=BLACK)
    d.point((15, 22), fill=BLACK)
    d.rectangle((9, 12, 14, 15), fill=BLACK, outline=INK)                             # the short sheepskin cap
    d.line((9, 15, 14, 15), fill=FUR)
    # the opanci: soft brown shoes with the toes turned up
    d.rectangle((8, 33, 16, 34), fill=SHOE)
    d.line((8, 35, 15, 35), fill=LINE)
    d.point((7, 32), fill=SHOE)
    d.point((17, 32), fill=SHOE)
    d.line((17, 24, 20, 21), fill=SILVER)                                             # the knife
    d.point((17, 25), fill=WOOD)
    return img


def librarian():
    img, d = kc.body(tunic=CARDIGAN, sleeves=(CARDIGAN, CARDIGAN), skirt=DRESS, hair=(170, 160, 156))
    d.rectangle((10, 12, 13, 14), fill=(170, 160, 156), outline=INK)                  # the bun
    d.line((10, 22, 10, 27), fill=DRESS)                                              # the dress at the cardigan's opening
    d.line((13, 22, 13, 27), fill=DRESS)
    d.point((11, 18), fill=SILVER)                                                    # the glasses
    d.point((13, 18), fill=SILVER)
    d.line((11, 20, 12, 20), fill=LINE)                                               # mouth: a tight line
    d.rectangle((15, 27, 17, 29), outline=SILVER)                                     # the key ring
    return img


def drill_instructor():
    img, d = kc.body(tunic=STAFF, sleeves=(STAFF, STAFF), trousers=STAFF, hair=(60, 40, 30))
    d.rectangle((9, 12, 14, 14), fill=STAFF, outline=INK)                             # the peaked cap
    d.line((12, 15, 16, 15), fill=BLACK)
    d.point((11, 13), fill=GOLD)
    d.line((10, 19, 13, 19), fill=(60, 40, 30))                                       # the moustache
    d.line((11, 21, 12, 25), fill=WHITE)                                              # the whistle on its cord
    d.point((12, 26), fill=SILVER)
    d.line((17, 24, 19, 33), fill=WOOD)                                               # the cane
    return img


def stairs_sergeant():
    """ky_guard.png is 16x24: the helmet on rows 0-9 with its visor on row 5, the red tunic on rows
    10-16 between columns 3 and 12, the spear in column 14."""
    img = Image.open(HERE / "assets/art/phoenix/ky_guard.png").convert("RGBA")
    d = ImageDraw.Draw(img)
    d.line((5, 0, 10, 0), fill=FLEECE)                                                # the white crest
    d.point((7, 1), fill=FLEECE)
    for k in range(6):                                                                # the gold sash, shoulder to hip
        d.point((5 + k, 10 + k), fill=GOLD)
    d.line((4, 16, 6, 16), fill=(220, 200, 150))                                      # the horn at his belt
    d.point((3, 15), fill=GOLD)
    return img


def check_picture(out):
    figures = [("Jecerma (fake teacher)", jecerma()), ("Opanak (in the wall)", opanak()), ("librarian", librarian()),
               ("drill instructor", drill_instructor()), ("stairs sergeant", stairs_sergeant())]
    scale = 8
    cell = 34
    sheet = Image.new("RGB", (len(figures) * cell * scale, 50 * scale), (44, 36, 46))
    d = ImageDraw.Draw(sheet)
    for i, (name, img) in enumerate(figures):
        big = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
        x = i * cell * scale + (cell * scale - big.width) // 2
        sheet.paste(big, (x, 2 * scale), big)
        d.text((i * cell * scale + 14, 46 * scale), name, fill=(240, 232, 214))
    sheet.save(out)


if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/check/teachers_new_characters.png")
    out.parent.mkdir(parents=True, exist_ok=True)
    check_picture(out)
    print(out)
