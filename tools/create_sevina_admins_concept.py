#!/usr/bin/python3
"""Concept sheet: the six new Republic Admins who guard Sevina's flagship.

Each Admin is hand-drawn on the approved Republic coat: the body of Dvornik's plain coat
(assets/art/dvornik/dvornik_plain.png: knee-length navy coat, light fold on the left, gold
placket, white gloves, dark belt with a bright buckle, gold hem, boots). The head, headgear,
accessories and weapon are drawn per Admin as pixel grids, so each one reads by silhouette,
as Zvonko's tricorn and plume or Miško's cap and briefcase do. They are all naval: the
flagship's own crew. A violet glow marks a Banishing weapon (Dvornik's Banishing-bolt colour).

Figures and their references (names are placeholders):
1. Samurai: a kabuto with a gold crescent crest (after Date Masamune), a steel menpo mask, square
   shoulder plates laced in gold and a katana at the hip; samurai schools also taught shuriken.
   Throws fans of stars; ranged, quick, makes the party keep moving.
2. Knives: the flagship's bosun, bandana, moustache, a bandolier of knives (an 18th-century
   boarding party / a circus knife-thrower). One knife is a Banishing knife.
3. Balls: a ship's gunner who throws round shot by hand (Napoleonic naval gun crews):
   bushy beard, red neckerchief, leather apron, a cannonball held at the chest. Heavy,
   slow throws that bounce and knock back; at home on the cannon floor.
4. Twin Blades: a fencing master of the officers' mess, bicorne and thin moustache, a
   sabre in each hand, both Banishing (a salle d'armes duellist).
5. Net & Trident: the harbour warden, a Roman retiarius in Republic colours: a gold
   shoulder guard (galerus), a net over the left arm, a trident (the sea god's weapon,
   fitting a navy).
6. Axe & Shield: a shieldmaiden (the Norse woman warrior), blonde braids under a crested morion, a round navy
   shield with a gold sun boss and a boarding axe (the naval boarding axe; a shieldwall).

The user approved all six (2026-12-20): faces of 3, 5 and 6 redrawn, 2 on the approved head,
one woman (6), no white gloves (those are Dvornik's own). Writes art/concepts/sevina_admins_concept.png and each Admin's game sprite in assets/art/flagship/admins/. Deterministic. Run with /usr/bin/python3.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/sevina_admins_concept.png"
BASE = ROOT / "assets/art/dvornik/dvornik_plain.png"

# The approved Republic palette (Zvonko, Mladen, Miško, Dvornik), plus a few extras.
PAL = {
    "o": (28, 23, 48),      # outline
    "n": (44, 52, 92),      # navy
    "N": (30, 34, 64),      # navy shadow
    "l": (70, 82, 132),     # navy light
    "g": (246, 200, 64),    # gold
    "G": (178, 128, 34),    # gold shadow
    "h": (255, 250, 222),   # gold highlight
    "w": (246, 244, 236),   # white
    "s": (234, 190, 156),   # skin
    "S": (214, 164, 128),   # skin shade
    "e": (90, 60, 46),      # eye / mouth
    "b": (58, 38, 30),      # dark hair
    "B": (112, 80, 60),     # brown hair
    "y": (172, 170, 164),   # grey hair
    "r": (150, 64, 40),     # red cloth
    "R": (110, 44, 30),     # red shadow
    "d": (120, 78, 46),     # wood / leather
    "D": (84, 54, 34),      # leather shadow
    "i": (84, 88, 98),      # iron
    "I": (52, 56, 66),      # iron shadow
    "t": (204, 210, 220),   # steel
    "T": (130, 138, 152),   # steel shadow
    "v": (196, 168, 255),   # Banishing glow
    "V": (240, 232, 255),   # Banishing core
    "c": (214, 202, 170),   # net cord
    "k": (168, 112, 76),    # darker skin
    "K": (134, 86, 56),     # darker skin shade
    "x": (24, 20, 22),      # black hair
    "Y": (238, 206, 110),   # blonde
    "P": (196, 156, 72),    # blonde shade
    "p": (196, 92, 88),     # lips
}


def put(img, x, y, rows):
    """Paints a grid at (x, y): each character a palette key, '.' or ' ' left as it is,
    '_' cleared to transparent."""
    px = img.load()
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in ". ":
                continue
            X, Y = x + i, y + j
            if 0 <= X < img.width and 0 <= Y < img.height:
                px[X, Y] = (0, 0, 0, 0) if ch == "_" else PAL[ch] + (255,)


def coat(hands="sS"):
    """Dvornik's plain coat with his head removed (rows above the collar cleared). His white
    gloves are his own (a vain aristocrat); the Admins get `hands`: the main and the shade
    palette keys, bare skin by default, as Mladen's."""
    img = Image.open(BASE).convert("RGBA")
    px = img.load()
    for y in range(0, 20):
        for x in range(img.width):
            px[x, y] = (0, 0, 0, 0)
    for x, y in ((7, 27), (8, 27), (15, 27), (16, 27)):
        px[x, y] = PAL[hands[0]] + (255,)
    for x, y in ((7, 28), (16, 28)):
        px[x, y] = PAL[hands[1]] + (255,)
    return img


# --- 1. Samurai: kabuto with a gold crescent, menpo mask, laced shoulder plates -----------
def shuriken():
    img = coat(hands="NI")
    put(img, 6, 6, [
        "..g......g..",            # gold crescent crest (maedate)
        "..hg....gh..",
        "...gg..gg...",
        "....gggg....",
        "....oooo....",            # helmet bowl
        "...onnnno...",
        "..onlnnnno..",
        ".oggggggggo.",            # gold rim
        "onnssssssnno",            # flared neck guard around the face
        "onnseSSesnno",
        "onnTttttTnno",            # steel face mask
        "olnTTTTTTnno",
        "oo.oooooo.oo",
    ])
    for x in (3, 17):              # square shoulder plates laced in gold (sode)
        put(img, x, 19, [
            "ooooo",
            "onnlo",
            "ogggo",
            "onnlo",
            "ogggo",
            "onnlo",
            "ooooo",
        ])
    put(img, 1, 25, [              # katana at the left hip, gold guard
        "w.....",
        "ow....",
        ".oG...",
        "..gNo.",
        "...oNo",
        "....oN",
    ])
    put(img, 16, 25, [           # a star in the right hand
        "t.t",
        ".T.",
        "t.t",
    ])
    put(img, 19, 19, [           # one in flight
        "t.t",
        ".T.",
        "t.t",
    ])
    put(img, 20, 14, [           # and a third
        ".t.",
        "tTt",
        ".t.",
    ])
    return img


# --- 2. Knives: the bosun ----------------------------------------------------------------
def knives():
    img = coat()
    put(img, 9, 14, [            # the approved head: 6 wide, small face (as Mladen, Dvornik)
        "rrrrrr..",              # red bandana
        "rRrrrrRr",              # its knot's tails to the right
        "bssssb..",
        "besseb..",
        "osbbso..",              # small moustache
        "oSssSo..",
    ])
    put(img, 8, 21, [            # bandolier with knife handles
        "dD......",
        ".dt.....",
        "..dD....",
        "...dt...",
        "....dD..",
        ".....dt.",
    ])
    put(img, 17, 20, [           # the Banishing knife, raised in the right hand
        ".v.",
        "vVv",
        "vVv",
        "vVv",
        ".d.",
        ".d.",
    ])
    put(img, 4, 24, [            # a plain knife in the left hand
        ".t",
        ".t",
        ".T",
        ".d",
    ])
    return img


# --- 3. Balls: the gunner ----------------------------------------------------------------
def balls():
    img = coat(hands="dD")
    put(img, 8, 12, [
        "..oooo..",
        ".oddddo.",              # leather gunner's cap
        "oddDDddo",
        "oyyyyyyo",              # bushy grey brows
        "oseeSeeo",              # squinting eyes either side of a broad nose
        "orsSSsro",              # ruddy cheeks
        "oyyyyyyo",              # bushy grey beard
        ".oyyyyo.",
    ])
    put(img, 8, 20, ["rrRrrRrr"])           # red neckerchief
    put(img, 8, 27, [            # leather apron over the coat's skirt
        "oddddddo",
        "odDddDdo",
        "oddddddo",
        "odDddDdo",
        "oddddddo",
    ])
    put(img, 9, 22, [            # a cannonball held at the chest
        ".oooo.",
        "oiiiIo",
        "oitiIo",
        "oiiIIo",
        ".oooo.",
    ])
    put(img, 17, 24, [           # a net bag of shot at the hip
        ".cc.",
        "ciic",
        "ciIc",
        "ciic",
        ".cc.",
    ])
    return img


# --- 4. Twin Blades: the fencing master ----------------------------------------------------
def twin_blades():
    img = coat()
    put(img, 5, 10, [            # bicorne, gold-edged
        "....oooooo....",
        "..oonnnnnnoo..",
        ".onnnnnnnnnno.",
        "ogggggggggggo.",
    ])
    put(img, 9, 14, [
        "obbbbo",
        "ssssss",
        "seSSes",
        "ssssss",
        "sbbbbs",                # thin moustache
        "SsssS.",
    ])
    put(img, 3, 18, [            # left sabre, angled down
        "V.",
        "vV",
        ".vV",
        "..vV",
        "...vV",
        "....g",
    ])
    put(img, 17, 18, [           # right sabre
        "...V",
        "..Vv",
        ".Vv.",
        "Vv..",
        "g...",
    ])
    put(img, 7, 20, ["gg", ".."])          # epaulettes
    put(img, 15, 20, ["gg"])
    return img


# --- 5. Net & Trident: the harbour warden ---------------------------------------------------
def net_trident():
    img = coat(hands="kK")
    put(img, 9, 13, [
        "oxxxxo",                # close-cropped black hair
        "xxxxxx",
        "gggggg",                # gold headband
        "kxkkxk",                # heavy brows
        "kokkok",
        "kkKKkk",                # broad nose
        "kKeeKk",                # stubble and a hard mouth
        "KkkkKo",
    ])
    put(img, 4, 18, [            # gold shoulder guard on the left, high
        "..oooo",
        ".ogggho",
        "ogGggo.",
        "oGgGo..",
        ".ooo...",
    ])
    put(img, 3, 22, [            # net over the left arm, hanging
        "c.c.c",
        ".c.c.",
        "c.c.c",
        ".c.c.",
        "c.c.c",
        ".c.c.",
        "c.c.c",
        ".c.c.",
    ])
    put(img, 17, 7, [            # trident, held upright in the right hand
        "t.t.t",
        "t.t.t",
        "ttttt",
        "..T..",
    ] + ["..d.."] * 23)
    return img


# --- 6. Axe & Shield: the marine ------------------------------------------------------------
def axe_shield():
    img = coat()
    put(img, 8, 9, [             # morion with a gold crest
        "...gg...",
        "..oggo..",
        ".otttto.",
        "otttTtto",
        "tttttttt",
        ".oTTTTo.",
    ])
    for y in range(14, 27):        # blonde braids from under the helmet
        c = "Y" if y % 2 == 0 else "P"
        put(img, 8, y, [c])
        put(img, 15, y, [c])
    put(img, 8, 27, ["r"])
    put(img, 15, 27, ["r"])
    put(img, 9, 15, [
        "PYYYYP",                # fringe
        "sossos",                # lashes
        "ssSSss",
        "sspPss",                # lips
        ".SssS.",
    ])
    put(img, 2, 20, [            # round shield on the left arm
        "..oooooo..",
        ".ogggggggo",
        "ognnnnnnlgo",
        "ognngghnlg",
        "ognghhgnlg",
        "ognngggnlg",
        "ognnnnnnlg",
        ".ognnnnlgo",
        "..oggggggo",
        "...oooooo.",
    ])
    put(img, 17, 17, [           # boarding axe, right hand
        ".ttTo",
        "ttttT",
        ".tTTo",
        "..d..",
        "..d..",
        "..d..",
        "..d..",
        "..d..",
        "..d..",
        "..D..",
        "..d..",
    ])
    return img


FIGURES = (
    (shuriken, "1", "Samurai", "ranged · shuriken"),
    (knives, "2", "Knives", "ranged · Banishing"),
    (balls, "3", "Balls", "ranged"),
    (twin_blades, "4", "Twin Blades", "melee · Banishing"),
    (net_trident, "5", "Net & Trident", "melee"),
    (axe_shield, "6", "Axe & Shield", "melee"),
)

# The game sprites (assets/art/flagship/admins/<id>.png), by figure.
SPRITES = ROOT / "assets/art/flagship/admins"
SPRITE_IDS = {"shuriken": "samurai", "knives": "bosun", "balls": "gunner", "twin_blades": "fencer",
              "net_trident": "warden", "axe_shield": "shieldmaiden"}

BG = (36, 40, 54)
FLOOR = (58, 64, 84)
FLOOR_D = (44, 48, 66)
TEXT = (236, 232, 222)
TEXT_D = (160, 164, 180)
GOLD = PAL["g"]
VIOLET = PAL["v"]
SCALE = 7
COL = 24 * SCALE + 26


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def main():
    w = 40 + COL * len(FIGURES)
    h = 400
    img = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(img)
    d.text((20, 14), "SEVINA'S FLAGSHIP: THE SIX NEW ADMINS", fill=TEXT, font=font(18))
    d.text((20, 38), "on the approved Republic coat; violet glow = Banishing weapon (names are placeholders)",
           fill=TEXT_D, font=font(13))
    floor = 316
    d.rectangle((0, floor, w, floor + 12), fill=FLOOR)
    for x in range(0, w, 30):
        d.line((x, floor, x, floor + 12), fill=FLOOR_D)
    for i, (build, num, name, kind) in enumerate(FIGURES):
        x = 20 + i * COL + (COL - 24 * SCALE) // 2
        spr = build().resize((24 * SCALE, 36 * SCALE), Image.NEAREST)
        img.paste(spr, (x, floor + 6 - spr.height), spr)
        cx = 20 + i * COL + COL // 2
        for j, (txt, col, size) in enumerate(((num, GOLD, 15), (name, TEXT, 14), (kind, VIOLET if "Banish" in kind else TEXT_D, 13))):
            fnt = font(size)
            tw = d.textlength(txt, font=fnt)
            d.text((cx - tw / 2, 336 + j * 20), txt, fill=col, font=fnt)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT)
    print(OUT.relative_to(ROOT))
    # Each Admin as a game sprite (24 x 36) for FlagshipWorld.
    SPRITES.mkdir(parents=True, exist_ok=True)
    for build, num, name, kind in FIGURES:
        build().save(SPRITES / f"{SPRITE_IDS[build.__name__]}.png")
    print(SPRITES.relative_to(ROOT))


if __name__ == "__main__":
    main()
