#!/usr/bin/python3
"""Game sprites for the cutscenes on top of the KinderYouth volcano (KySummitScenes,
scripts/world/ky_summit_scenes.gd), all in assets/art/phoenix/:

- ks_sausage.png, ks_portrait.png, ks_cat.png: the wrong things Gregorio pulls out of the
  Bottomless Pocket first (a smoked sausage, a framed portrait of himself, a very angry cat);
  the Oath Seal itself is oath_seal.png, drawn with OathSeal (scripts/actors/oath_seal.gd);
- ks_brine_cutter.png: the blade he pulls out last, held point up: a pale grey-white blade
  with a dark edge, a plain guard and a grip wrapped in faded violet velvet with a tassel;
- ks_escort.png: a Breecian escort ship as seen from the terrace, nose left, obsidian hull with a
  red band and a white fin, a red and white pennant;
- ks_rope_ladder.png: the rope ladder an escort lets down, 8 x 64;
- ks_bomb.png: one of the Needle's bombs, black with a red band and a lit fuse;
- ks_blast.png: the burst where a bomb lands, orange round a white core.

Breecian red and white, no guns. Deterministic. Run with /usr/bin/python3; pass a folder
(default /tmp/check) to also write a preview sheet there.
"""

from pathlib import Path
import math
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
OUT = HERE / "assets/art/phoenix"

INK = (28, 23, 48)
GOLD = (255, 205, 70)
GOLD_D = (176, 126, 36)
GOLD_L = (255, 238, 150)
RED = (196, 40, 44)
RED_D = (130, 26, 32)
WHITE = (238, 230, 218)
WHITE_D = (196, 188, 178)
OBSIDIAN = (34, 28, 40)
OBS_MID = (54, 46, 64)
OBS_SHEEN = (96, 86, 132)
SKIN = (226, 176, 140)
SKIN_D = (184, 132, 104)
BLACK = (22, 18, 24)
VELVET = (92, 46, 110)
VELVET_L = (128, 72, 146)
BLADE = (214, 220, 222)
BLADE_D = (150, 158, 166)
LAVA = (255, 124, 28)
LAVA_HOT = (255, 214, 96)
GREY = (150, 146, 142)
GREY_L = (196, 192, 186)
COAT = (110, 22, 30)
ROPE = (150, 112, 70)
ROPE_D = (104, 74, 46)


def canvas(w, h):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def sausage():
    """A smoked sausage, curved a little, with the string at one end."""
    img, d = canvas(16, 8)
    d.rounded_rectangle((1, 2, 14, 6), radius=2, fill=(150, 62, 44), outline=INK)
    d.line((3, 3, 11, 3), fill=(190, 96, 70))
    for x in (4, 7, 10):
        d.point((x, 5), fill=(110, 44, 32))
    d.line((14, 3, 15, 1), fill=WHITE_D)
    return img


def portrait():
    """A gilded frame round Gregorio's head and shoulders: swept-back grey hair, the grey
    moustache, the dark red coat with the white mantle on his left shoulder, on a dark red
    ground."""
    img, d = canvas(16, 18)
    d.rectangle((0, 0, 15, 17), fill=GOLD, outline=GOLD_D)
    d.rectangle((2, 2, 13, 15), fill=RED_D, outline=GOLD_D)
    for x, y in ((0, 0), (15, 0), (0, 17), (15, 17)):
        d.point((x, y), fill=GOLD_L)
    # coat, and the white mantle on his left shoulder
    d.rectangle((4, 11, 11, 15), fill=COAT)
    d.rectangle((4, 11, 6, 15), fill=WHITE)
    d.line((7, 12, 7, 15), fill=RED)
    # face, moustache
    d.rectangle((6, 6, 9, 10), fill=SKIN)
    d.line((6, 9, 9, 9), fill=GREY)
    # swept-back grey hair
    d.rectangle((5, 4, 9, 5), fill=GREY)
    d.line((6, 4, 8, 4), fill=GREY_L)
    d.line((5, 6, 5, 8), fill=GREY)
    return img


def cat():
    """A very angry cat seen from the side: back arched, fur up, tail puffed, mouth open."""
    img, d = canvas(20, 14)
    fur, fur_d = (156, 138, 120), (112, 96, 84)
    # body, arched
    d.ellipse((4, 3, 15, 10), fill=fur, outline=INK)
    # spiky fur along the back
    for x in range(5, 15, 2):
        d.line((x, 3, x + 1, 1), fill=fur_d)
    # legs, stiff
    for x in (5, 7, 12, 14):
        d.rectangle((x, 9, x + 1, 12), fill=fur_d)
    # puffed tail up
    d.ellipse((15, 0, 19, 7), fill=fur, outline=INK)
    # head
    d.ellipse((0, 4, 6, 10), fill=fur, outline=INK)
    d.polygon([(1, 5), (1, 2), (3, 4)], fill=fur, outline=INK)
    d.polygon([(4, 4), (5, 1), (6, 4)], fill=fur, outline=INK)
    d.point((2, 6), fill=(250, 220, 60))
    d.point((4, 6), fill=(250, 220, 60))
    # open mouth
    d.rectangle((1, 8, 3, 9), fill=(170, 30, 40))
    d.point((1, 8), fill=WHITE)
    return img


def brine_cutter():
    """The blade point up: pale and matt, nothing like the Banishing sword's violet; a plain
    dark guard and a grip in faded violet velvet with a short tassel."""
    img, d = canvas(11, 34)
    d.polygon([(5, 0), (8, 4), (8, 22), (2, 22), (2, 4)], fill=BLADE, outline=INK)
    d.line((5, 2, 5, 21), fill=BLADE_D)
    d.line((7, 5, 7, 21), fill=WHITE)
    # three small notches near the hilt
    for y in (17, 19):
        d.point((2, y), fill=INK)
    d.rectangle((0, 23, 10, 24), fill=OBS_MID, outline=INK)
    d.rectangle((4, 25, 6, 31), fill=VELVET, outline=INK)
    d.point((5, 27), fill=VELVET_L)
    d.point((5, 29), fill=VELVET_L)
    d.line((5, 32, 4, 33), fill=VELVET_L)
    d.line((5, 32, 6, 33), fill=VELVET_L)
    return img


def escort():
    """A Breecian escort ship seen from the terrace below, nose to the left: a long obsidian
    hull with a red band, a white fin over the cockpit, two engines glowing at the back and a
    red and white pennant on a short mast."""
    img, d = canvas(72, 30)
    hull = [(2, 18), (12, 13), (56, 12), (66, 15), (66, 23), (56, 25), (12, 24)]
    d.polygon(hull, fill=OBSIDIAN, outline=INK)
    d.line((14, 15, 60, 15), fill=OBS_SHEEN)
    d.rectangle((14, 18, 60, 20), fill=RED)
    d.line((14, 21, 60, 21), fill=RED_D)
    for x in range(20, 58, 8):
        d.line((x, 13, x, 24), fill=OBS_MID)
    # cockpit fin
    d.polygon([(16, 13), (22, 7), (32, 7), (34, 13)], fill=WHITE, outline=INK)
    d.rectangle((23, 9, 30, 11), fill=OBS_MID)
    # engines
    for y in (15, 21):
        d.rectangle((64, y - 1, 69, y + 2), fill=OBS_MID, outline=INK)
        d.rectangle((70, y, 71, y + 1), fill=LAVA)
    # pennant
    d.line((46, 12, 46, 3), fill=INK)
    d.polygon([(47, 3), (56, 5), (47, 7)], fill=RED)
    d.line((47, 5, 53, 5), fill=WHITE)
    # hatch underneath where the ladder hangs
    d.rectangle((38, 24, 43, 25), fill=INK)
    return img


def rope_ladder():
    img, d = canvas(8, 64)
    d.line((1, 0, 1, 63), fill=ROPE_D)
    d.line((6, 0, 6, 63), fill=ROPE_D)
    for y in range(3, 64, 6):
        d.line((1, y, 6, y), fill=ROPE)
    return img


def bomb():
    img, d = canvas(9, 12)
    d.ellipse((0, 3, 8, 11), fill=OBSIDIAN, outline=INK)
    d.line((1, 7, 7, 7), fill=RED)
    d.point((2, 5), fill=OBS_SHEEN)
    d.rectangle((3, 2, 5, 3), fill=OBS_MID)
    d.line((4, 1, 5, 0), fill=ROPE)
    d.point((6, 0), fill=LAVA_HOT)
    return img


def blast():
    """A ragged burst: orange spikes round a hot yellow ring round a white core."""
    img, d = canvas(36, 28)
    cx, cy = 18, 14
    spikes = []
    for k in range(18):
        a = k * math.tau / 18
        r = 13 if k % 2 == 0 else 8
        spikes.append((cx + math.cos(a) * r * 1.3, cy + math.sin(a) * r))
    d.polygon(spikes, fill=LAVA)
    d.ellipse((cx - 9, cy - 7, cx + 9, cy + 7), fill=LAVA_HOT)
    d.ellipse((cx - 4, cy - 3, cx + 4, cy + 3), fill=(255, 250, 236))
    for x, y in ((4, 4), (31, 6), (6, 23), (30, 22), (18, 1)):
        d.point((x, y), fill=LAVA_HOT)
    return img


SPRITES = {
    "ks_sausage.png": sausage,
    "ks_portrait.png": portrait,
    "ks_cat.png": cat,
    "ks_brine_cutter.png": brine_cutter,
    "ks_escort.png": escort,
    "ks_rope_ladder.png": rope_ladder,
    "ks_bomb.png": bomb,
    "ks_blast.png": blast,
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    images = {}
    for name, make in SPRITES.items():
        img = make()
        img.save(OUT / name)
        images[name] = img
        print((OUT / name).relative_to(HERE), img.size)
    preview_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/tmp/check")
    preview_dir.mkdir(parents=True, exist_ok=True)
    width = sum(i.width for i in images.values()) + 8 * (len(images) + 1)
    height = max(i.height for i in images.values()) + 16
    sheet = Image.new("RGBA", (width, height), (70, 58, 60, 255))
    x = 8
    for img in images.values():
        sheet.alpha_composite(img, (x, 8))
        x += img.width + 8
    sheet = sheet.resize((width * 4, height * 4), Image.NEAREST)
    sheet.save(preview_dir / "ks_scene_sprites.png")
    print(preview_dir / "ks_scene_sprites.png")


if __name__ == "__main__":
    main()
