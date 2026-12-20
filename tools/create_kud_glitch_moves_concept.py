#!/usr/bin/python3
"""Concept sheet for two new glitch moves for Bojko and Malko (KUD, level 16). Nothing here
is built into the game; it only writes

    art/concepts/kud_glitch_moves_concept.png

The user asked (2026-11-29) for a glitch-based attack for each of them, because at level 16
they should be powerful; Štipki stays as he is. Breecian glitching is red and white.

- Bojko, Echo Glide: after the Hussar Wings glide a glitched copy of him glides back down
  the same band.
- Malko, Split Caber: the trunk splits into three as he throws it, fanned out.
- Their ordinary blows hit with their weapon's damage (Lance 46, Broadsword 52) instead of
  the 32 and 34 they use now.
"""

from pathlib import Path
import math
import random

from PIL import Image, ImageDraw

from create_gregorio_summit_kit_concept import (
    ART, BG, PANEL, GROUND, GROUND_D, INK, MUTED, TITLE, RED, WHITE, GOLD,
    F_TITLE, F_HEAD, F_TEXT, sprite, paste, wrap, sparks,
)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/concepts/kud_glitch_moves_concept.png"

W, H = 1280, 780
PW, PH = 404, 300
SCENE_H = 170
random.seed(16)


def glitched(name, scale=3, flip=False):
    """The sprite tinted red, half transparent, for a glitch copy."""
    im = sprite(name, scale, flip)
    r, g, b, a = im.split()
    red = Image.new("RGBA", im.size, RED + (255,))
    out = Image.blend(im, red, 0.55)
    out.putalpha(a.point(lambda v: int(v * 0.7)))
    return out


def paste_glitched(sheet, draw, name, x, y, scale=3, flip=False):
    im = glitched(name, scale, flip)
    left = int(x - im.width / 2)
    top = int(y - im.height)
    white = Image.new("RGBA", im.size, WHITE + (0,))
    white.putalpha(im.getchannel("A").point(lambda v: int(v * 0.35)))
    sheet.alpha_composite(white, (left - 4, top))
    sheet.alpha_composite(im, (left, top))
    sparks(draw, x, y - im.height / 2, im.width / 2 + 6, im.height / 2, 14, [RED, WHITE])


def band(draw, a, b, half, fill, outline):
    """A band of half-width `half` from point a to point b."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / length * half, dx / length * half
    pts = [(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)]
    draw.polygon(pts, fill=fill, outline=outline)


def arrow(draw, a, b, color):
    draw.line([a, b], fill=color, width=2)
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    for s in (-0.5, 0.5):
        draw.line([b, (b[0] - 9 * math.cos(ang + s), b[1] - 9 * math.sin(ang + s))], fill=color, width=2)


def panel(sheet, draw, x, y, title, text, scene):
    draw.rectangle([x, y, x + PW, y + PH], fill=PANEL, outline=(90, 78, 80))
    draw.text((x + 10, y + 8), title, font=F_HEAD, fill=TITLE)
    top = y + 30
    draw.rectangle([x + 8, top, x + PW - 8, top + SCENE_H], fill=GROUND)
    for k in range(0, PW - 16, 24):
        draw.line([x + 8 + k, top, x + 8 + k, top + SCENE_H], fill=GROUND_D)
    scene(sheet, draw, x + 8, top, PW - 16, SCENE_H)
    wrap(draw, text, x + 10, top + SCENE_H + 8, PW - 20)


# ---- Bojko ----

def wings_now(sheet, draw, x, y, w, h):
    cy = y + 100
    band(draw, (x + 30, cy), (x + w - 30, cy), 14, (150, 40, 36), RED)
    paste(sheet, "player_armor", x + w - 110, cy + 18, 3)
    paste(sheet, "phoenix/hussar_wings", x + 150, cy + 8, 3)
    paste(sheet, "phoenix/bojko", x + 150, cy + 18, 3)
    arrow(draw, (x + 185, cy - 50), (x + 290, cy - 50), WHITE)
    draw.text((x + 14, y + 8), "1. As now: red band, he glides along it (40)", font=F_TEXT, fill=INK)


def echo_glide(sheet, draw, x, y, w, h):
    cy = y + 100
    band(draw, (x + 30, cy), (x + w - 30, cy), 14, (170, 50, 46), WHITE)
    paste(sheet, "phoenix/bojko", x + w - 40, cy + 18, 3, flip=True)
    paste(sheet, "phoenix/hussar_wings", x + 200, cy + 8, 3, flip=True)
    paste_glitched(sheet, draw, "phoenix/bojko", x + 200, cy + 18, 3, flip=True)
    paste(sheet, "player_armor", x + 120, cy + 18, 3)
    arrow(draw, (x + 240, cy - 50), (x + 130, cy - 50), RED)
    draw.text((x + 14, y + 8), "2. The band flashes again (0.5 s), the copy glides back", font=F_TEXT, fill=INK)


def lance_blow(sheet, draw, x, y, w, h):
    cx, cy = x + w // 2 - 30, y + 110
    draw.pieslice([cx - 90, cy - 52, cx + 90, cy + 52], -45, 45, fill=(150, 40, 36), outline=RED)
    paste(sheet, "phoenix/bojko", cx, cy + 18, 3)
    draw.text((cx + 100, cy - 10), "32 -> 46", font=F_HEAD, fill=GOLD)
    draw.text((x + 14, y + 8), "Ordinary blow: a 90 degree wedge, the Lance's own damage", font=F_TEXT, fill=INK)


# ---- Malko ----

def caber_fan(sheet, draw, x, y, w, h, rolling):
    ox, oy = x + 50, y + 88
    for k, deg in enumerate((-20, 0, 20)):
        a = math.radians(deg)
        end = (ox + math.cos(a) * (w - 70), oy + math.sin(a) * (w - 70) * 0.7)
        real = deg == 0
        band(draw, (ox + 20, oy), end, 9, (150, 40, 36) if real else (130, 50, 60), RED if real else WHITE)
        if rolling:
            t = 0.8
            px, py = ox + 20 + (end[0] - ox - 20) * t, oy + (end[1] - oy) * t
            trunk = sprite("phoenix/caber", 2).rotate(90 - deg, expand=True)
            if not real:
                r = Image.new("RGBA", trunk.size, RED + (255,))
                alpha = trunk.getchannel("A")
                trunk = Image.blend(trunk, r, 0.55)
                trunk.putalpha(alpha.point(lambda v: int(v * 0.75)))
                sparks(draw, px, py, 16, 26, 10, [RED, WHITE])
            sheet.alpha_composite(trunk, (int(px - trunk.width / 2), int(py - trunk.height / 2)))
    paste(sheet, "phoenix/malko", ox, oy + 18, 3)


def split_warn(sheet, draw, x, y, w, h):
    caber_fan(sheet, draw, x, y, w, h, rolling=False)
    draw.text((x + 14, y + 8), "1. Three red bands, fanned 20 degrees apart (0.9 s)", font=F_TEXT, fill=INK)


def split_roll(sheet, draw, x, y, w, h):
    caber_fan(sheet, draw, x, y, w, h, rolling=True)
    draw.text((x + 14, y + 8), "2. One real trunk, two glitched copies; all 40", font=F_TEXT, fill=INK)


def sword_blow(sheet, draw, x, y, w, h):
    cx, cy = x + w // 2 - 30, y + 110
    draw.pieslice([cx - 60, cy - 36, cx + 60, cy + 36], -90, 90, fill=(150, 40, 36), outline=RED)
    paste(sheet, "phoenix/malko", cx, cy + 18, 3)
    draw.text((cx + 70, cy - 10), "34 -> 52", font=F_HEAD, fill=GOLD)
    draw.text((x + 14, y + 8), "Ordinary blow: the Broadsword's own damage", font=F_TEXT, fill=INK)


def main():
    sheet = Image.new("RGBA", (W, H), BG + (255,))
    draw = ImageDraw.Draw(sheet)
    draw.text((24, 14), "KUD glitch moves: Bojko and Malko (level 16)  -  approved 2026-11-29", font=F_TITLE, fill=TITLE)
    draw.text((24, 40), "Breecian glitching in red and white. Štipki stays as he is. Each move keeps its red warning, so it can be dodged.", font=F_TEXT, fill=MUTED)
    rows = [
        ("BOJKO  -  Echo Glide", [
            ("Hussar Wings", "Unchanged: a red band through the target's place, then he glides along it and hits everyone on it once for 40, with the Glitching Dash before the target.", wings_now),
            ("Echo Glide (new)", "When the glide ends, the band flashes red and white for 0.5 s and a glitched copy of him glides back along it: everyone on it is hit once more for 40. The copy cannot be hit. Stepping back into the band after he passes no longer works.", echo_glide),
            ("Lance 46", "His ordinary blow is a narrow wedge (90 degrees, half the usual half circle) and hits for 46, the Lance's own damage (was 32). Reach stays 42, the longest of the KUD.", lance_blow),
        ]),
        ("MALKO  -  Split Caber", [
            ("Split Caber: warning", "As he heaves the trunk it glitches into three. Three bands show for 0.9 s, fanned 20 degrees apart; the gaps between them are the safe places.", split_warn),
            ("Split Caber: rolling", "The middle trunk is real, the two outer ones are red and white copies. Each does 40; a fighter is hit at most once per throw.", split_roll),
            ("Broadsword 52", "His ordinary half circle hits for 52, the Broadsword's own damage (now 34). War Pipes, Jump and Glitch Wall stay as they are.", sword_blow),
        ]),
    ]
    for r, (heading, panels) in enumerate(rows):
        y = 70 + r * (PH + 28)
        draw.text((24, y), heading, font=F_HEAD, fill=WHITE)
        for c, (title, text, scene) in enumerate(panels):
            panel(sheet, draw, 24 + c * (PW + 12), y + 20, title, text, scene)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
