#!/usr/bin/python3
"""Concept sheet: HeeMob, the headhunter in the wreck (follows EscortFlight's last scene).

The author's design (2026-12-28): a headhunter and inventor inspired by Michael Jackson; a woman.
The Lastans rescue her from a wreck. Aboard the escort she takes Olgra's letter from Veki as bait
and jumps through the cockpit window onto her own ship. A ship battle, then the fight on her
stage; at the end she is left on her broken ship, stranded for real.
The sheet shows her look, the ships (top view, nose right, as in every ship battle) at one scale,
the order of the scenes, her stage and her moves. The body is the 16x24 player body on a 24x36
canvas, as in create_hacker_designs.py; her sequins are the hacker dots.
Writes art/concepts/heemob_concept.png and the sprites in art/concepts/heemob/.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from create_hacker_designs import W, H, OUTLINE, GOLD, WHITE, RED, body, box, pt, line

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/heemob_concept.png"
SPRITES = ROOT / "art/concepts/heemob"
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans"
FONT = ImageFont.truetype(SANS + ".ttf", 13)
BOLD = ImageFont.truetype(SANS + "-Bold.ttf", 13)
HEAD = ImageFont.truetype(SANS + "-Bold.ttf", 20)
BG = (36, 34, 52)
PANEL = (52, 48, 72)
FLOOR = (66, 62, 88)
CREAM = (238, 230, 214)
YELLOW = (246, 200, 64)

SKIN = (206, 150, 112)
HAIR = (30, 24, 34)
HAIR_L = (70, 54, 74)
BLACK = (44, 40, 58)
BLACK_L = (74, 70, 96)
SILVER = (214, 222, 236)
SILVER_D = (140, 148, 170)
CYAN = (110, 226, 240)
BRASS = (206, 150, 60)
EYE = (8, 6)
VIOLET = (190, 110, 240)


def curls(d):
    """Long dark curls down over both shoulders, one lock over the forehead."""
    for y in range(4, 15):
        pt(d, 4 - (y % 2), y, HAIR)
        pt(d, 11 + (y % 2), y, HAIR)
        if y > 6:
            pt(d, 3 + (y % 2), y, HAIR_L if y % 4 == 0 else HAIR)
            pt(d, 12 - (y % 2), y, HAIR_L if y % 4 == 2 else HAIR)
    pt(d, 6, 4, HAIR)
    pt(d, 6, 5, HAIR)


def face(d):
    pt(d, EYE[0], EYE[1], (90, 150, 220))                           # body() recolours it with the shirt
    pt(d, EYE[0], EYE[1] - 1, HAIR)                                 # lashes
    pt(d, EYE[0] + 1, EYE[1] - 1, HAIR)
    pt(d, EYE[0], EYE[1] + 2, (196, 56, 72))                        # red lipstick


def fedora(d, felt, band, y=0):
    box(d, 5, y - 2, 10, y + 2, felt, OUTLINE)
    line(d, 6, y + 1, 9, y + 1, band)
    line(d, 2, y + 3, 13, y + 3, OUTLINE)
    line(d, 3, y + 2, 4, y + 2, felt)
    line(d, 11, y + 2, 12, y + 2, felt)


def goggles(d, y):
    """An inventor's goggles, pushed up on the hat."""
    for x in (6, 9):
        pt(d, x, y, CYAN)
        pt(d, x + (1 if x == 6 else -1), y, BRASS)


def shoes(d, colour=BLACK, socks=WHITE):
    """Short trousers, bright socks, flat black shoes with a coil in the heel."""
    for x0 in (5, 9):
        line(d, x0, 20, x0 + 1, 20, socks)
        line(d, x0, 21, x0 + 1, 21, socks)
    box(d, 3, 22, 7, 23, colour, OUTLINE)
    box(d, 8, 22, 12, 23, colour, OUTLINE)
    pt(d, 4, 23, CYAN)
    pt(d, 11, 23, CYAN)


def glove(d, x=12, y=14, big=False):
    """The one glove, an invention: a magnet with a light in the palm."""
    box(d, x - 1, y - 1, x + (2 if big else 1), y + 2, SILVER, OUTLINE)
    pt(d, x, y, CYAN)
    pt(d, x + 1, y + 1, WHITE)


def tool_belt(d):
    line(d, 5, 16, 10, 16, BRASS)
    pt(d, 5, 17, SILVER)
    pt(d, 10, 17, RED)


def heemob():
    img, d = body(skin=SKIN, hair=HAIR, shirt=BLACK, trousers=BLACK, dots=SILVER, dot_every=2)
    line(d, 7, 10, 7, 14, WHITE)                                   # the open shirt
    line(d, 8, 10, 8, 14, WHITE)
    for x in (3, 4):                                               # sequinned sleeves, a white armband
        for y in range(10, 14):
            pt(d, x, y, SILVER if (x + y) % 2 else BLACK_L)
            pt(d, x + 8, y, SILVER if (x + y) % 2 else BLACK_L)
    line(d, 3, 12, 4, 12, WHITE)
    curls(d)
    face(d)
    tool_belt(d)
    shoes(d)
    fedora(d, BLACK, WHITE)
    goggles(d, -1)
    glove(d)
    return img


PW, PH = 92, 50


def scene():
    img = Image.new("RGBA", (PW, PH), PANEL + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 30, PW, PH), fill=FLOOR)
    for x in range(-20, PW, 14):
        d.line((x + 12, 30, x, PH), fill=PANEL)
    return img, d


def put(img, sprite, x, foot, alpha=255):
    if alpha < 255:
        sprite = sprite.copy()
        sprite.putalpha(sprite.getchannel("A").point(lambda a: a * alpha // 255))
    img.alpha_composite(sprite, (x, foot - sprite.height))


def mc():
    return Image.open(ROOT / "assets/art/player_plain.png").convert("RGBA")


def donat():
    return Image.open(ROOT / "assets/art/smokva/donat.png").convert("RGBA")


def move_glide(her):
    img, d = scene()
    for i, a in enumerate((60, 110, 170)):
        put(img, her, 24 + i * 11, 45, a)
    put(img, her, 60, 45)
    put(img, mc(), 4, 45)
    d.arc((8, 24, 30, 44), 290, 60, fill=YELLOW)
    d.line((34, 47, 74, 47), fill=CYAN)
    d.line((70, 45, 74, 47), fill=CYAN)
    return img


def move_lean(her):
    img, d = scene()
    foot = 45
    big = Image.new("RGBA", (72, 72), (0, 0, 0, 0))
    big.alpha_composite(her, (24, 0))
    leaned = big.rotate(-42, Image.NEAREST, center=(36, 35))
    img.alpha_composite(leaned.crop((0, 0, 72, 37)), (26, foot - 36))
    put(img, donat(), 8, 45)
    d.arc((4, 6, 46, 40), 240, 330, fill=YELLOW)
    d.line((57, 46, 67, 46), fill=CYAN)
    return img


def move_glove(her):
    img, d = scene()
    put(img, her, 6, 45)
    put(img, mc(), 70, 45)
    for r in (6, 11, 16):
        d.arc((21 - r, 35 - r, 21 + r, 35 + r), 320, 40, fill=CYAN)
    d.line((42, 34, 54, 32), fill=SILVER, width=2)                 # the sword, flying to the glove
    d.line((54, 30, 54, 35), fill=GOLD)
    d.line((55, 32, 58, 32), fill=BRASS)
    for x in (61, 65, 69):
        d.point((x, 32), fill=CYAN)
    return img


def art(path):
    return Image.open(ROOT / "assets/art" / path).convert("RGBA")


def wreck():
    """The small ship she waits in: a hole in the hull and a dead engine."""
    img = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(10, 6), (46, 6), (60, 15), (60, 17), (46, 26), (10, 26)], fill=(120, 104, 92), outline=OUTLINE)
    d.line((11, 7, 46, 7), fill=(158, 140, 122))
    for x in (20, 32, 44):
        d.line((x, 8, x, 24), fill=(96, 82, 74))
    d.rectangle((12, 18, 18, 23), fill=(96, 116, 96))              # patches
    d.rectangle((36, 9, 43, 13), fill=(136, 118, 78))
    d.polygon([(50, 11), (57, 15), (57, 17), (50, 21)], fill=(48, 58, 74), outline=OUTLINE)
    d.polygon([(23, 17), (26, 13), (30, 15), (34, 13), (36, 18), (32, 22), (26, 21)], fill=(18, 14, 24), outline=(170, 92, 56))
    d.rectangle((2, 12, 9, 20), fill=(84, 88, 100), outline=OUTLINE)
    return img


def smoke(img, x, y, n=5):
    d = ImageDraw.Draw(img)
    for i in range(n):
        r = 2 + i
        cx, cy = x - i * 6, y - i * 3
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(112 - i * 10, 110 - i * 10, 124 - i * 9))


def real_ship():
    """Her ship from above: a black hull with sequins and a white band, a stage in the middle."""
    img = Image.new("RGBA", (84, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y0, y1, tip in ((14, 14, 2), (37, 37, 49)):                # wings with a lamp at each tip
        d.polygon([(22, y0), (50, y1), (34, tip), (20, tip)], fill=BLACK, outline=OUTLINE)
        d.line((24, tip + (2 if tip < 20 else -2), 33, tip + (2 if tip < 20 else -2)), fill=SILVER)
        d.ellipse((24, tip - 1, 30, tip + 3) if tip < 20 else (24, tip - 3, 30, tip + 1), fill=YELLOW, outline=OUTLINE)
    d.polygon([(12, 13), (58, 13), (76, 23), (80, 25), (76, 28), (58, 38), (12, 38), (7, 30), (7, 21)], fill=BLACK, outline=OUTLINE)
    for y in range(15, 37, 2):                                     # sequins
        for x in range(12, 58, 2):
            if (x // 2 * 3 + y // 2 * 5) % 7 == 0:
                d.point((x, y), fill=SILVER)
            elif (x // 2 + y // 2 * 3) % 5 == 0:
                d.point((x, y), fill=BLACK_L)
    d.rectangle((54, 14, 57, 37), fill=WHITE)                      # the hat band
    d.polygon([(61, 19), (71, 24), (71, 27), (61, 32)], fill=CYAN, outline=OUTLINE)
    d.line((63, 21, 68, 24), fill=WHITE)
    d.ellipse((22, 14, 45, 37), fill=(22, 18, 32), outline=GOLD)   # the stage is a record
    d.ellipse((26, 18, 41, 33), outline=BLACK_L)
    d.ellipse((30, 22, 37, 29), fill=RED, outline=GOLD)
    d.point((34, 26), fill=WHITE)
    for y in (16, 30):                                             # engines
        d.rectangle((1, y, 9, y + 5), fill=SILVER_D, outline=OUTLINE)
        d.line((0, y + 1, 0, y + 4), fill=VIOLET)
    return img


SPACE = (18, 15, 34)
FW, FH = 150, 90


def frame(seed):
    rng = random.Random(seed)
    img = Image.new("RGBA", (FW, FH), SPACE + (255,))
    for _ in range(80):
        img.putpixel((rng.randrange(FW), rng.randrange(FH)), rng.choice(((200, 200, 230), (110, 100, 160), (80, 150, 170))) + (255,))
    return img


def glow(img, shape, box_, colour):
    """A see-through light on the picture."""
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    getattr(ImageDraw.Draw(over), shape)(box_, fill=colour)
    img.alpha_composite(over)


def chain_shot(d, x, y):
    d.line((x, y, x + 8, y + 5), fill=SILVER)
    for cx, cy in ((x, y), (x + 8, y + 5)):
        d.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=(96, 94, 108), outline=OUTLINE)


def inside(x, y):
    """A piece of the escort's deck (assets/art/dijkhaven/area_escort.png)."""
    img = frame(4)
    img.alpha_composite(art("dijkhaven/area_escort.png").crop((x, y, x + FW, y + FH)))
    return img


def letter(d, x, y):
    d.rectangle((x, y, x + 6, y + 4), fill=WHITE, outline=OUTLINE)
    d.point((x + 3, y + 2), fill=(60, 170, 90))                    # Breecian green


def step_rescue(her):
    img = inside(185, 172)
    put(img, her, 52, 80)
    put(img, mc(), 34, 80)
    put(img, art("skamp/opto.png"), 82, 78)
    put(img, donat(), 112, 54)
    ImageDraw.Draw(img).text((117, 14), "!", font=BOLD, fill=YELLOW)
    return img


def step_theft(her):
    img = inside(425, 138)
    glow(img, "rectangle", (0, 0, FW, FH), (12, 8, 30, 130))       # the lights are out
    glow(img, "ellipse", (92, 22, 140, 72), (246, 200, 64, 60))
    put(img, art("iskra/npcs/veki.png"), 56, 64)
    put(img, donat(), 22, 72)
    put(img, her.rotate(-25, Image.NEAREST, expand=True), 98, 70)
    d = ImageDraw.Draw(img)
    letter(d, 124, 34)
    for x, y in ((136, 26), (142, 40), (138, 56), (145, 50), (132, 66), (146, 30)):   # broken glass
        d.polygon([(x, y), (x + 3, y + 1), (x + 1, y + 3)], fill=(170, 225, 245))
    return img


def step_catch(her):
    img = frame(2)
    glow(img, "polygon", [(34, 46), (112, 0), (149, 0), (149, 40)], (246, 200, 64, 50))
    img.alpha_composite(art("ship_battle/kizaru_escort.png"), (12, 6))
    img.alpha_composite(real_ship(), (52, 36))
    d = ImageDraw.Draw(img)
    for t in range(0, 12):                                         # her jump, from the nose to the stage
        x = 56 + t * 2.6
        d.point((round(x), round(20 + (t - 3) ** 2 * 0.45)), fill=WHITE)
    small = her.crop((6, 8, 22, 36))
    img.alpha_composite(small, (78, 34))
    letter(d, 93, 38)
    for x, y in ((112, 14), (126, 20), (140, 12)):
        d.line((x, y, x, y + 5), fill=YELLOW)
        d.rectangle((x - 2, y + 5, x, y + 6), fill=YELLOW)
        d.line((x, y, x + 2, y + 1), fill=YELLOW)
    return img


def step_ships(her):
    img = frame(3)
    glow(img, "ellipse", (8, 44, 50, 86), (246, 200, 64, 90))
    ImageDraw.Draw(img).ellipse((8, 44, 50, 86), outline=YELLOW)
    img.alpha_composite(real_ship().transpose(Image.FLIP_LEFT_RIGHT), (62, 2))
    img.alpha_composite(art("ship_battle/kizaru_escort.png").rotate(35, Image.NEAREST, expand=True), (44, 44))
    d = ImageDraw.Draw(img)
    chain_shot(d, 88, 58)
    for x, y in ((22, 58), (34, 70), (28, 64)):                    # where the shells come down
        d.line((x - 2, y, x + 2, y), fill=RED)
        d.line((x, y - 2, x, y + 2), fill=RED)
    return img


def step_stranded(her):
    img = frame(5)
    ship = real_ship()
    dark = Image.eval(ship.convert("RGB"), lambda v: v // 2).convert("RGBA")
    dark.putalpha(ship.getchannel("A"))
    img.alpha_composite(dark, (8, 34))
    smoke(img, 22, 52, 5)
    put(img, her.crop((6, 8, 22, 36)), 34, 66)
    img.alpha_composite(art("ship_battle/kizaru_escort.png"), (104, 6))
    d = ImageDraw.Draw(img)
    d.rectangle((58, 22, 98, 36), fill=CREAM, outline=OUTLINE)
    d.polygon([(58, 32), (52, 40), (64, 36)], fill=CREAM)
    d.text((62, 21), "Hello?", font=ImageFont.truetype(SANS + ".ttf", 11), fill=OUTLINE)
    return img


def stage(her):
    """The top of her ship: a giant record under the lamps. People at their real size."""
    rng = random.Random(7)
    img = Image.new("RGBA", (380, 200), SPACE + (255,))
    for _ in range(300):
        img.putpixel((rng.randrange(380), rng.randrange(200)), rng.choice(((200, 200, 230), (110, 100, 160), (80, 150, 170))) + (255,))
    d = ImageDraw.Draw(img)
    d.polygon([(14, 8), (300, 8), (366, 70), (376, 100), (366, 130), (300, 192), (14, 192), (4, 160), (4, 40)], fill=BLACK, outline=OUTLINE)
    for x in range(12, 296, 5):
        for y in range(14, 190, 5):
            if (x * 3 + y * 7) % 35 < 10:
                d.point((x, y), fill=SILVER)
    d.rectangle((300, 10, 307, 190), fill=WHITE)
    d.polygon([(318, 60), (352, 88), (352, 112), (318, 140)], fill=CYAN, outline=OUTLINE)
    d.line((323, 72, 342, 87), fill=WHITE)
    cx, cy, rx, ry = 154, 100, 136, 84
    disc = (cx - rx, cy - ry, cx + rx, cy + ry)
    d.ellipse(disc, fill=(26, 22, 38), outline=GOLD)
    # Eight slices, each cut into an inner and an outer part; some are lit.
    lit = {(0, 1): RED, (7, 1): RED, (2, 0): YELLOW, (3, 1): YELLOW, (5, 1): YELLOW}
    for ring, scale in ((1, 0.97), (0, 0.62)):
        for i in range(8):
            shape = (cx - rx * scale, cy - ry * scale, cx + rx * scale, cy + ry * scale)
            fill = lit.get((i, ring), (40, 35, 56) if (i + ring) % 2 else (31, 27, 45))
            d.pieslice(shape, i * 45, i * 45 + 45, fill=fill, outline=(20, 16, 30))
    for k in (0.45, 0.54, 0.72, 0.82, 0.9):                        # grooves
        d.ellipse((cx - rx * k, cy - ry * k, cx + rx * k, cy + ry * k), outline=(60, 54, 80))
    d.ellipse((cx - 38, cy - 23, cx + 38, cy + 23), fill=RED, outline=GOLD)
    d.ellipse((cx - 30, cy - 18, cx + 30, cy + 18), outline=(250, 120, 110))
    d.ellipse((cx - 3, cy - 2, cx + 3, cy + 2), fill=WHITE, outline=OUTLINE)
    for x, y, c in ((20, 20, YELLOW), (288, 20, RED), (20, 180, YELLOW), (288, 180, RED)):   # lamps
        d.ellipse((x - 7, y - 7, x + 7, y + 7), fill=c, outline=OUTLINE)
    for x in (56, 250):                                            # loudspeakers at the back
        d.rectangle((x - 9, 2, x + 9, 22), fill=(60, 54, 80), outline=OUTLINE)
        d.ellipse((x - 6, 9, x + 6, 21), fill=OUTLINE, outline=SILVER_D)
    for i, a in enumerate((60, 110, 170)):
        put(img, her, 122 + i * 10, 112, a)
    put(img, her, 152, 112)
    letter(ImageDraw.Draw(img), 174, 92)
    put(img, mc(), 98, 120)
    put(img, art("skamp/opto.png"), 196, 146)
    put(img, donat(), 62, 96)
    return img


MOVES = (
    (move_glide, "1  The Glide", ["She slides backwards while facing", "you. Chasing her doesn't work:", "cut her off."]),
    (move_lean, "2  The Lean", ["Magnet shoes hold her; she leans", "right under a swing. A second hit", "while she is down there lands."]),
    (move_glove, "3  The Glove", ["A magnet that pulls metal weapons", "out of your hands. Opto's shield is", "not metal."]),
)
STEPS = (
    (step_rescue, "1  The rescue", ["She was in the wreck, coughing and grateful.", "Everyone likes her except Donat. She sees Veki", "touch the jacket where Olgra's letter is."]),
    (step_theft, "2  The letter", ["The lights go out and music starts. She has", "Veki's letter, tips her hat and jumps backwards", "through the cockpit window."]),
    (step_catch, "3  The catch", ["Her real ship comes up below and she lands on", "its stage. She waves the letter: come and get", "it. It's bait; she is after you."]),
    (step_ships, "4  Ship against ship", ["Her attack: a spotlight follows you, stops, and", "shells fall inside it. Get out of the light.", "You fire chain shot, then hook her ship."]),
    None,
    (step_stranded, "6  Stranded for real", ["Her engine is dead, with real smoke. BugBeard's", "news comes over her radio. You fly off, and she", "calls for help again. She has air and food."]),
)


def words(d, x, y, name, notes):
    d.text((x, y), name, font=BOLD, fill=YELLOW)
    for i, note in enumerate(notes):
        d.text((x, y + 20 + i * 17), note, font=FONT, fill=CREAM)


def build():
    sheet = Image.new("RGBA", (1480, 2320), BG + (255,))
    d = ImageDraw.Draw(sheet)

    def paste(img, k, x, y):
        sheet.alpha_composite(img.resize((img.width * k, img.height * k), Image.NEAREST), (x, y))

    SPRITES.mkdir(parents=True, exist_ok=True)
    her = heemob()
    her.save(SPRITES / "heemob.png")
    wreck().save(SPRITES / "wreck.png")
    real_ship().save(SPRITES / "heemob_ship.png")
    d.text((30, 20), "HeeMob: headhunter, inventor, dancer", font=HEAD, fill=YELLOW)
    d.rectangle((30, 60, 270, 360), fill=PANEL)
    paste(her, 8, 54, 66)
    words(d, 290, 64, "Her look", ["Black hat with goggles, long", "curls, white armband, white", "socks, one magnet glove.", "The sequins are the hacker dots."])
    strip = Image.new("RGBA", (124, 44), (58, 64, 84, 255))
    gx = 5
    for who in (mc(), donat(), her, art("skamp/opto.png"), art("iskra/npcs/veki.png")):
        strip.alpha_composite(who, (gx, 42 - who.height))
        gx += who.width + 3
    paste(strip.crop((0, 0, gx, 44)), 3, 290, 190)
    d.text((290, 330), "Beside the MC, Donat, Opto and Veki.", font=FONT, fill=CREAM)

    d.text((680, 20), "The ships, at the same scale", font=HEAD, fill=YELLOW)
    d.rectangle((680, 60, 1450, 290), fill=SPACE)
    smoking = Image.new("RGBA", (92, 52), (0, 0, 0, 0))
    smoke(smoking, 28, 28, 4)
    smoking.alpha_composite(wreck(), (26, 14))
    paste(art("ship_battle/kizaru_escort.png"), 3, 700, 130)
    paste(smoking, 3, 840, 90)
    paste(real_ship(), 3, 1170, 96)
    for x, t in ((700, "The stolen escort"), (930, "The wreck she waits in"), (1190, "HeeMob's real ship")):
        d.text((x, 300), t, font=BOLD, fill=YELLOW)
    d.text((1190, 320), "a stage shaped like a record,", font=FONT, fill=CREAM)
    d.text((1190, 337), "a lamp on each wing", font=FONT, fill=CREAM)

    y = 390
    d.text((30, y), "What happens", font=HEAD, fill=YELLOW)
    for i, step in enumerate(STEPS):
        x, top = 30 + i % 3 * 476, y + 36 + i // 3 * 380
        if step is None:                                           # the stage has its own picture below
            paste(stage(her).crop((78, 50, 78 + FW, 50 + FH)), 3, x, top)
            words(d, x, top + FH * 3 + 8, "5  On her stage", ["You jump over and fight her on a giant", "record. The whole stage is below."])
            continue
        make, name, notes = step
        paste(make(her), 3, x, top)
        words(d, x, top + FH * 3 + 8, name, notes)

    y = 1190
    d.text((30, y), "Her stage", font=HEAD, fill=YELLOW)
    paste(stage(her), 3, 30, y + 36)
    words(d, 1190, y + 40, "Her dance floor", ["Slices of the record light up", "in time with the music.", "", "Yellow: a warning.", "Red: the shock comes now.", "", "It can shock her too, if she", "is made to stand on red."])
    words(d, 1190, y + 250, "Who fights", ["The MC, Donat and Opto.", "Veki flies the escort.", "If Opto joined Sevina, only", "the MC and Donat."])

    y = 1860
    d.text((30, y), "Her moves", font=HEAD, fill=YELLOW)
    for i, (make, name, notes) in enumerate(MOVES):
        x = 30 + i * 476
        paste(make(her), 5, x, y + 36)
        words(d, x, y + 36 + PH * 5 + 8, name, notes)
    return sheet.convert("RGB")


if __name__ == "__main__":
    build().save(OUT)
    print(OUT.relative_to(ROOT))
