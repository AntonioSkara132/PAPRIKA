#!/usr/bin/python3
"""Game sprites for the night on the KinderYouth dormitory floor (KyDormsNight, user 2026-11-28):

- assets/art/phoenix/ky_matron.png: the matron in a grey dress, a white apron and cap, with the
  dormitory keys on a big ring at her waist;
- assets/art/phoenix/ky_tibi.png: Tibi, the boy locked in the cooler, in the children's olive
  smock, with a shirt-tail out and a bit of wire in his hand.

/tmp/check/dorms_new_characters.png shows the two at 1x and 6x. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))

from PIL import Image, ImageDraw

from create_otpornik_concept import INK
from create_skamp_concept import person
from create_phoenix_concept import STEEL
from create_krpa_breach_mockup import kid
from create_phoenix_opto_leaves_concept import KY_RED, HERE

OUT = HERE / "assets/art/phoenix"
CHECK = Path("/tmp/check/dorms_new_characters.png")
BRASS = (176, 132, 60)


def matron():
    """A grey dress to the ankles, a white apron and cap, grey hair, and the key ring at her waist."""
    grey, apron = (104, 100, 112), (232, 228, 218)
    def extra(d):
        d.rectangle((5, 0, 10, 2), fill=apron)                   # the cap
        d.line((4, 2, 11, 2), fill=INK)
        d.rectangle((6, 11, 9, 20), fill=apron)                  # the apron
        d.line((4, 19, 11, 19), fill=grey)                       # the dress down over the legs
        d.line((4, 20, 11, 20), fill=grey)
        d.ellipse((11, 14, 14, 17), outline=BRASS)               # the key ring and three keys
        d.line((11, 17, 11, 20), fill=BRASS)
        d.line((13, 17, 13, 21), fill=BRASS)
        d.line((14, 17, 15, 19), fill=BRASS)
    return person((168, 164, 160), grey, grey, extra)


def tibi():
    """A boy in the olive smock with his shirt-tail out, scruffy dark hair, a scrape on his cheek,
    and the wire from his bunk spring in his hand."""
    olive = (96, 120, 86)
    img = kid((70, 46, 34), olive, (70, 66, 60))
    d = ImageDraw.Draw(img)
    d.point((4, 0), fill=(70, 46, 34))                           # hair sticking up
    d.point((11, 1), fill=(70, 46, 34))
    d.point((10, 8), fill=(190, 96, 80))                         # the scrape
    d.rectangle((9, 13, 11, 13), fill=(236, 232, 224))           # the shirt-tail
    d.line((13, 9, 13, 12), fill=STEEL)                          # the wire, in his hand
    d.point((14, 8), fill=STEEL)
    return img


def sheet(sprites):
    """The sprites side by side, at 1x above and at 6x below, on the hall's dark floor."""
    big = 6
    w = sum(s.width * big + 24 for s in sprites) + 24
    h = 24 + 30 + max(s.height for s in sprites) * big + 24
    img = Image.new("RGBA", (w, h), (34, 28, 36, 255))
    x = 24
    for s in sprites:
        img.alpha_composite(s, (x, 12))
        img.alpha_composite(s.resize((s.width * big, s.height * big), Image.NEAREST), (x, 54))
        x += s.width * big + 24
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = [("ky_tibi.png", tibi()), ("ky_matron.png", matron())]
    for name, img in made:
        img.save(OUT / name)
        print((OUT / name).relative_to(HERE), img.size)
    CHECK.parent.mkdir(parents=True, exist_ok=True)
    sheet([img for _n, img in made]).save(CHECK)
    print(CHECK)


if __name__ == "__main__":
    main()
