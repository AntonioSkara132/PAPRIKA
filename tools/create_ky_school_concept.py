#!/usr/bin/python3
"""Concept sheet for the old KinderYouth school, where Veki goes on her "test flight" (step 9 of
the Phoenix chapter: PhoenixGhetto's "veki_left"). The user's brief (2026-11-26): a new planet
for the school, only the school itself, outside any city, in a biome and with flora not used so
far.

art/concepts/ky_school_concept.png:
- what the planets already use, so a new biome is not a repeat;
- three biomes for the school, each drawn as the same compound (hall with the phoenix flag,
  dormitory, watchtower, assembly yard, fence and gate) with Veki's Needle on the landing patch;
- the flora of each, and what it does for the story.

User's pick (2026-11-26): D, the grey cliffs (Skrapa). A, the salt flats (Slanik), is kept
for a later planet.

Only the school and its grounds are built, not a whole planet. Deterministic. Run with
/usr/bin/python3.
"""

from pathlib import Path
import random
import sys

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(HERE / "tools"))

from create_otpornik_concept import INK
from create_phoenix_concept import WHITE, WHITE_D, FLAG, FLAG_D, GLOW, STEEL, STEEL_DARK, CREAM, GOLD, OBSIDIAN
from create_phoenix_victory_concept import BG, PANEL, font, text_block

OUT = HERE / "art/concepts/ky_school_concept.png"

W, H = 360, 200
HORIZON = 84


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sky(d, top, low, horizon=HORIZON):
    for y in range(horizon + 1):
        d.line((0, y, W, y), fill=mix(top, low, y / horizon))


# ---------- the compound, the same in every biome ----------

def compound(d, wall, roof, ground_edge, post=(120, 84, 60), base=132):
    """The school at the horizon line's foot: a long hall with the red phoenix flag, a
    dormitory, a watchtower, the assembly yard in front, a fence with a gate."""
    d.rectangle((96, base - 26, 232, base), fill=wall, outline=INK)                  # the hall
    d.polygon([(92, base - 26), (164, base - 44), (236, base - 26)], fill=roof, outline=INK)
    for x in range(104, 226, 14):
        d.rectangle((x, base - 18, x + 6, base - 9), fill=GLOW, outline=INK)
    d.rectangle((158, base - 14, 170, base), fill=OBSIDIAN, outline=INK)             # the door
    d.rectangle((236, base - 20, 300, base), fill=wall, outline=INK)                 # the dormitory
    d.polygon([(232, base - 20), (268, base - 32), (304, base - 20)], fill=roof, outline=INK)
    for x in range(244, 296, 12):
        d.rectangle((x, base - 13, x + 5, base - 7), fill=GLOW, outline=INK)
    d.rectangle((62, base - 50, 74, base), fill=wall, outline=INK)                   # the tower
    d.rectangle((58, base - 58, 78, base - 48), fill=roof, outline=INK)
    d.rectangle((64, base - 54, 72, base - 50), fill=GLOW)
    d.line((164, base - 44, 164, base - 70), fill=INK, width=2)                      # the flag
    d.rectangle((165, base - 70, 180, base - 62), fill=FLAG, outline=INK)
    d.ellipse((170, base - 68, 175, base - 64), fill=GLOW)
    d.rectangle((70, base + 18, 300, base + 52), fill=ground_edge)                   # the yard
    d.rectangle((70, base + 18, 300, base + 52), outline=INK)
    for x in range(78, 300, 18):                                                     # the fence and gate
        d.line((x, base + 12, x, base + 22), fill=post, width=2)
    d.line((70, base + 15, 300, base + 15), fill=post, width=1)
    d.rectangle((158, base + 8, 178, base + 24), outline=INK, fill=None)
    d.line((70, base + 36, 300, base + 36), fill=mix(ground_edge, (0, 0, 0), .25))   # the drill line


_NEEDLE = None


def needle(img, x, y, width=56):
    """Veki's Needle on a landing patch, whole: the game sprite (assets/art/phoenix/needle.png,
    dark slim body, red stripe, fin on top) scaled down. (x, y) is the bottom-left of the ship."""
    global _NEEDLE
    if _NEEDLE is None:
        sp = Image.open(HERE / "assets/art/phoenix/needle.png").convert("RGBA")
        _NEEDLE = sp.crop(sp.getbbox())
    ship = _NEEDLE.resize((width, max(1, round(width * _NEEDLE.height / _NEEDLE.width))), Image.LANCZOS)
    d = ImageDraw.Draw(img)
    d.ellipse((x - 4, y - 4, x + width + 4, y + 5), fill=(70, 70, 76), outline=INK)       # landing patch
    d.ellipse((x + 2, y - 2, x + width - 2, y + 3), outline=(200, 190, 120))
    img.alpha_composite(ship, (x, y - ship.height + 1))


def scene(biome):
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    biome(img, d)
    return img


# ---------- A: salt flats ----------

SALT = (232, 226, 222)
SALT_SHADE = (200, 190, 196)
BRINE = (214, 110, 132)
BRINE_DARK = (170, 70, 100)
SAMPHIRE = (190, 52, 60)


def biome_salt(img, d):
    sky(d, (190, 150, 170), (250, 226, 222))
    r = random.Random(11)
    d.rectangle((0, HORIZON - 3, W, HORIZON + 1), fill=(255, 240, 238))                # mirage glare
    for x in range(0, W, 3):                                                          # far white ridge
        d.line((x, HORIZON - 5 - int(4 * abs(((x * 7) % 40) - 20) / 20), x, HORIZON - 4), fill=(236, 218, 224))
    d.rectangle((0, HORIZON, W, H), fill=SALT)
    for _ in range(46):                                                               # the cracked crust
        x, y = r.randrange(W), r.randrange(HORIZON + 4, H)
        s = 5 + (y - HORIZON) // 7
        d.line((x, y, x + s, y + s // 3), fill=SALT_SHADE)
        d.line((x + s, y + s // 3, x + s + s // 2, y - s // 4), fill=SALT_SHADE)
    for x, y, w in ((14, 168, 40), (280, 176, 56), (320, 112, 22), (28, 108, 18)):   # brine pans
        d.ellipse((x, y, x + w, y + w // 3), fill=BRINE, outline=BRINE_DARK)
        d.ellipse((x + 4, y + 2, x + w - 8, y + w // 3 - 3), outline=mix(BRINE, WHITE, .4))
    compound(d, (238, 232, 224), FLAG_D, (210, 200, 204))
    needle(img, 304, 187, 50)
    for x, y in ((100, 162), (126, 170), (190, 168), (214, 160), (60, 150), (300, 146), (330, 160), (22, 140)):
        samphire(d, x, y, r)
    for x, y, h in ((330, 134, 16), (344, 138, 10), (8, 128, 12)):                  # salt pillars
        d.polygon([(x, y), (x + 3, y - h), (x + 8, y - h + 3), (x + 10, y)], fill=WHITE, outline=SALT_SHADE)
    d.ellipse((270, 14, 296, 40), fill=(255, 244, 232))                              # a pale sun


def samphire(d, x, y, r):
    """Glasswort: little jointed red succulents in tufts."""
    for k in range(5):
        dx = (k - 2) * 2
        h = 4 + r.randrange(4)
        d.line((x + dx, y, x + dx + (k % 2) - 1, y - h), fill=SAMPHIRE, width=2)
        d.point((x + dx, y - h // 2), fill=(240, 120, 110))


# ---------- B: rainforest ----------

LEAF = (46, 138, 84)
LEAF_DARK = (22, 84, 62)
LEAF_LIGHT = (110, 196, 110)
MUD = (96, 70, 52)


def biome_jungle(img, d):
    sky(d, (60, 120, 110), (176, 214, 184))
    r = random.Random(12)
    for x in range(-10, W + 10, 14):                                                  # the far canopy
        d.ellipse((x, HORIZON - 22 - r.randrange(8), x + 30, HORIZON + 8), fill=LEAF_DARK)
    d.rectangle((0, HORIZON, W, H), fill=MUD)
    for _ in range(90):
        d.point((r.randrange(W), r.randrange(HORIZON, H)), fill=mix(MUD, LEAF_DARK, .5))
    for _ in range(10):                                                                # mist
        x, y = r.randrange(W), r.randrange(HORIZON - 4, HORIZON - 2)
        d.ellipse((x, y, x + 30, y + 5), fill=mix((176, 214, 184), WHITE, .5))
    compound(d, (196, 170, 130), (110, 60, 50), (130, 100, 70), post=(60, 40, 30))
    needle(img, 304, 187, 50)
    for x in (20, 340, 4, 356):                                                       # buttress trees at the edges
        tree(d, x, 150 + r.randrange(10), r)
    for x, y in ((90, 170), (150, 178), (210, 166), (300, 172), (46, 176)):
        fern(d, x, y)
    for k in range(9):                                                                # hanging vines at the top
        x = 20 + k * 40 + r.randrange(10)
        d.line((x, 0, x + r.randrange(-4, 5), 30 + r.randrange(40)), fill=LEAF, width=2)
    for x, y in ((110, 150), (250, 150), (330, 170)):                                 # orchids
        d.line((x, y, x, y - 8), fill=LEAF_DARK)
        d.ellipse((x - 3, y - 12, x + 3, y - 7), fill=(230, 120, 200), outline=INK)


def tree(d, x, base, r):
    d.polygon([(x - 10, base + 20), (x - 4, base - 40), (x + 4, base - 40), (x + 10, base + 20)], fill=(86, 60, 44), outline=INK)
    d.ellipse((x - 34, base - 78, x + 34, base - 30), fill=LEAF, outline=LEAF_DARK)
    d.ellipse((x - 22, base - 70, x + 14, base - 46), fill=LEAF_LIGHT)


def fern(d, x, y):
    """A tree fern: a short trunk and a crown of long fronds."""
    d.line((x, y, x, y - 10), fill=(86, 60, 44), width=2)
    for dx, dy in ((-10, -4), (-6, -9), (0, -12), (6, -9), (10, -4)):
        d.line((x, y - 10, x + dx, y - 10 + dy + 6), fill=LEAF_LIGHT, width=2)


# ---------- C: savanna ----------

GRASS = (214, 176, 90)
GRASS_DARK = (168, 128, 60)
EARTH = (190, 120, 70)


def biome_savanna(img, d):
    sky(d, (96, 150, 206), (246, 220, 180))
    r = random.Random(13)
    d.rectangle((0, HORIZON, W, H), fill=GRASS)
    for _ in range(220):                                                              # long dry grass
        x, y = r.randrange(W), r.randrange(HORIZON, H)
        d.line((x, y, x + r.randrange(-2, 3), y - 3 - (y - HORIZON) // 20), fill=GRASS_DARK)
    d.polygon([(0, H), (120, 150), (210, 150), (300, H)], fill=EARTH)                 # the red dirt road
    compound(d, (226, 196, 150), (150, 70, 50), (196, 150, 90))
    needle(img, 304, 187, 50)
    for x, y in ((24, 120), (330, 118), (300, 100)):                                  # umbrella thorn trees
        d.line((x, y + 24, x + 1, y), fill=(86, 60, 44), width=3)
        d.ellipse((x - 26, y - 12, x + 26, y + 2), fill=(70, 120, 60), outline=LEAF_DARK)
    for x, y in ((120, 176), (180, 182)):                                             # termite towers
        d.polygon([(x - 6, y), (x - 2, y - 14), (x + 2, y - 14), (x + 6, y)], fill=(150, 100, 70), outline=INK)
    d.ellipse((24, 14, 50, 40), fill=(255, 244, 200))


# ---------- D: grey cliffs ----------

ROCK = (128, 130, 138)
ROCK_DARK = (84, 86, 98)
ROCK_LIGHT = (170, 172, 178)
LICHEN = (150, 168, 110)
HEATHER = (140, 80, 140)


def biome_cliffs(img, d):
    sky(d, (118, 126, 146), (206, 210, 216))
    r = random.Random(14)
    d.rectangle((0, HORIZON - 14, W, HORIZON + 4), fill=(150, 160, 176))                # the sea far below
    for x in range(0, W, 12):
        d.line((x, HORIZON - 10 + (x // 12) % 3, x + 7, HORIZON - 10 + (x // 12) % 3), fill=(190, 198, 208))
    for x, w, h in ((30, 26, 40), (300, 22, 52), (330, 16, 30)):                        # sea stacks
        d.polygon([(x, HORIZON + 4), (x + 3, HORIZON + 4 - h), (x + w - 4, HORIZON + 4 - h + 6), (x + w, HORIZON + 4)], fill=ROCK, outline=INK)
        d.line((x + 4, HORIZON + 4 - h + 4, x + 6, HORIZON + 2), fill=ROCK_LIGHT)
    d.rectangle((0, HORIZON + 4, W, H), fill=(110, 122, 96))                            # the plateau, grey-green
    for _ in range(160):
        x, y = r.randrange(W), r.randrange(HORIZON + 6, H)
        d.point((x, y), fill=r.choice((LICHEN, ROCK, (96, 108, 84))))
    d.rectangle((0, HORIZON + 4, W, HORIZON + 10), fill=ROCK_DARK)                      # the cliff lip
    for x in range(0, W, 9):
        d.line((x, HORIZON + 10, x - 2, HORIZON + 16 + (x // 9) % 4), fill=ROCK_DARK)
    compound(d, (150, 152, 160), (70, 60, 72), (140, 142, 138))
    needle(img, 304, 187, 50)
    for x, y in ((24, 150), (330, 140), (340, 176), (16, 176)):                         # boulders with lichen
        d.polygon([(x - 14, y), (x - 10, y - 12), (x + 6, y - 16), (x + 14, y)], fill=ROCK, outline=INK)
        d.line((x - 8, y - 10, x + 2, y - 13), fill=LICHEN, width=2)
    for x, y in ((100, 176), (140, 184), (220, 178), (60, 160), (310, 156)):            # heather
        for k in range(6):
            d.line((x + k * 2 - 6, y, x + k * 2 - 6, y - 4 - k % 3), fill=HEATHER, width=2)
    for x, y in ((14, 120), (350, 126)):                                                # wind-bent pines
        d.line((x, y + 20, x + 4, y), fill=(70, 52, 40), width=3)
        d.polygon([(x - 2, y + 2), (x + 20, y - 6), (x + 22, y + 4)], fill=(40, 80, 64), outline=INK)


BIOMES = (
    (biome_salt, "A", "Slanik: the salt flats",
     ["A dry lake bed: white crust cracked into plates, pink and red brine",
      "pans, salt pillars, a white mirage at the horizon, one pale sun.",
      "Flora: samphire (red glasswort), sea lavender, low tamarisk."],
     ["Nothing grows tall, so you see the school from far off and",
      "it sees you. Children cannot walk away: 200 km of flat white,",
      "no water. The pans are the new hazard: salt crust that",
      "breaks under a heavy body. Strongest colours of the three,",
      "and the whitest planet so far; nothing like Phoenix's red."]),
    (biome_jungle, "B", "Zelenika: the rainforest",
     ["Tree fern and buttress-root forest in mist, hanging vines, orchids",
      "on the trunks, mud paths. The school is cut into a clearing.",
      "Flora: tree ferns, buttress trees, orchids, giant leaf, lianas."],
     ["The most flora by far, so the most art to draw. Hides the",
      "school until you are at the gate: good for sneaking in as Veki.",
      "Closest to Paprika's and Rudnik's forests in play (green,",
      "dense, paths), so the planet would feel less new."]),
    (biome_savanna, "C", "Suhica: the savanna",
     ["Long dry grass, umbrella thorn trees, termite towers, a red dirt",
      "road to the gate. Hot, dry, a huge sky.",
      "Flora: golden grass, umbrella thorn, baobab, termite mounds."],
     ["Easy to read and cheap to draw. But open farmland already",
      "carries Paprika, and the dry warm look sits close to",
      "Bavarin's desert; it adds the least that is new."]),
    (biome_cliffs, "D", "Skrapa: the grey cliffs",
     ["A bare grey granite plateau on a sea cliff: lichen, heather, wind-bent",
      "pines, boulders, sea stacks below and fog on the water. The school",
      "stands on the lip. Flora: lichen, heather, gorse, stunted pine."],
     ["Cold, bare and close-fitting: one stair and one cable car",
      "down the cliff, so the school is a fortress. Cliff edges and",
      "fog give hazards: a push over the edge, a landing that can",
      "miss. Nearest to Chvarak's mountains and to the dead rocks;",
      "it is the sea, the lichen and the heather that are new."]),
)

USED = (
    ("Otpornik", "port town"), ("Iskra", "artificial city"), ("Skoljka", "ocean"),
    ("Rudnik", "broadleaf forest"), ("Paprika", "fields and forest villages"), ("Brudet", "rivers and wetlands"),
    ("Chvarak", "mountain farms"), ("Artichoke", "snow, frozen coast"), ("Skamp", "autumn village"),
    ("Ambar", "mushroom forest"), ("Bavarin", "desert"), ("Phoenix", "volcano, lava"),
    ("Ledomat", "ice harbour"), ("Rock 77, R-7, Krpa", "dead rock"),
)


def main():
    SW, SH = 1500, 1990
    img = Image.new("RGBA", (SW, SH), BG)
    d = ImageDraw.Draw(img)
    d.text((24, 14), "THE OLD KINDERYOUTH SCHOOL: A NEW PLANET", font=font(22), fill=WHITE)
    d.text((24, 44), "Veki flies the Needle there on her \"test flight\". Only the school and its grounds are built, outside "
                     "any city. The pick is D, Skrapa; A, Slanik, is kept for a later planet.", font=font(14), fill=WHITE_D)
    d.text((24, 76), "ALREADY USED", font=font(16), fill=GOLD)
    for k, (planet, what) in enumerate(USED):
        d.text((24 + (k % 4) * 232, 102 + (k // 4) * 18), "%s: %s" % (planet, what), font=font(12), fill=WHITE_D)
    y = 186
    for build, letter, name, flora, why in BIOMES:
        pic = scene(build).resize((W * 2, H * 2), Image.NEAREST)
        img.alpha_composite(pic, (24, y))
        d.rectangle((22, y - 2, 24 + pic.width + 1, y + pic.height + 1), outline=INK, width=3)
        x = 24 + pic.width + 24
        d.text((x, y + 4), "%s  %s" % (letter, name), font=font(18), fill=WHITE)
        yy = text_block(d, x, y + 36, [(t, CREAM, 13) for t in flora])
        d.text((x, yy + 10), "WHAT IT DOES FOR THE STORY", font=font(13), fill=GOLD)
        text_block(d, x, yy + 34, [(t, WHITE_D, 13) for t in why])
        y += pic.height + 18
    bx = 24 + W * 2 + 24
    d.rectangle((bx - 8, SH - 210, SW - 20, SH - 20), fill=PANEL, outline=INK, width=2)
    d.text((bx, SH - 198), "THE VISIT (proposal, not built yet)", font=font(15), fill=GOLD)
    text_block(d, bx, SH - 170, [
        ("Veki lands on the patch. The teachers are friendly and the children are drilled.", CREAM, 13),
        ("- She is shown round.", CREAM, 13),
        ("- The boy is \"away on an exercise\".", CREAM, 13),
        ("- The letters were collected and never sent.", CREAM, 13),
        ("- One stair and one cable car, both guarded.", CREAM, 13),
        ("- Her departure time is fixed.", CREAM, 13),
        ("On the way back Breecian escorts attack the Needle (separate step).", CREAM, 13),
    ])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.convert("RGB").save(OUT)
    print(OUT.relative_to(HERE))


if __name__ == "__main__":
    main()
