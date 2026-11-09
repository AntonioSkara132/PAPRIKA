#!/usr/bin/env python3
"""Draws a concept of the hacker arena's fighter picker: two slots per side,
the roster below, and the MC's weapon choice. Made with the game's own sprites
so the user can judge the layout before it is built.

Writes art/concepts/hacker_arena_picker_concept.png (640x360 drawn, saved 2x).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "assets" / "art"
OUT = ROOT / "art" / "concepts" / "hacker_arena_picker_concept.png"
W, H = 640, 360

INK = (17, 16, 27)
PANEL = (35, 28, 44)
CREAM = (240, 226, 196)
GOLD = (226, 178, 74)
MUTED = (150, 136, 150)
SIDE_A = (92, 196, 214)   # cyan
SIDE_B = (224, 92, 84)    # red

SPRITES = {
    "luster": "smokva/hackers/parrot_luster.png",
    "puffa": "smokva/hackers/parrot_puffa.png",
    "ruff": "smokva/hackers/parrot_ruff.png",
    "scoot": "skamp/kiwi_scoot.png",
    "snoot": "skamp/kiwi_snoot.png",
    "burrow": "skamp/kiwi_burrow.png",
    "flaps": "skamp/kiwi_flaps.png",
    "pumpoo": "turtles/pumpoo.png",
    "sandro": "turtles/sandro.png",
    "fidger": "turtles/fidger.png",
    "carrotnose": "turtles/carrotnose.png",
    "shelly": "turtles/shelly.png",
    "roko": "iskra/investigation/npcs/pelican_hacker.png",
    "pyjama": "rock/hacker.png",
    "jumpsuit": "rock/hacker_trooper.png",
    "hacker": "hacker.png",
    "phase_hacker": "hacker.png",
    "donat": "smokva/donat.png",
    "davor": "engineeria/davor.png",
    "opto": "skamp/opto.png",
    "mc": "player_plain.png",
}
NAMES = {
    "luster": "Luster", "puffa": "Puffa", "ruff": "Ruff",
    "scoot": "Scoot", "snoot": "Snoot", "burrow": "Burrow", "flaps": "Flaps",
    "pumpoo": "Pumpoo", "sandro": "Sandro", "fidger": "Fidger",
    "carrotnose": "CarrotNose", "shelly": "Shelly",
    "roko": "Roko", "pyjama": "Pyjama", "jumpsuit": "Jumpsuit",
    "hacker": "Hacker", "phase_hacker": "Phase H.",
    "donat": "Donat", "davor": "Davor", "opto": "Opto", "mc": "MC",
}
GROUPS = [
    ("SQUAD", ["mc", "donat", "davor", "opto"]),
    ("PARROTS", ["luster", "puffa", "ruff"]),
    ("KIWIS", ["scoot", "snoot", "burrow", "flaps"]),
    ("TURTLES", ["pumpoo", "sandro", "fidger", "carrotnose", "shelly"]),
    ("OTHERS", ["roko", "pyjama", "jumpsuit", "hacker", "phase_hacker"]),
]


def font(size, bold=False):
    name = "DejaVuSansMono-Bold.ttf" if bold else "DejaVuSansMono.ttf"
    return ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/{name}", size)


def sprite(key, height):
    image = Image.open(ART / SPRITES[key]).convert("RGBA")
    box = image.getbbox()
    if box:
        image = image.crop(box)
    scale = max(1, height // image.height)
    return image.resize((image.width * scale, image.height * scale), Image.NEAREST)


def deck():
    """Wooden planks of the Lasta's top deck, darkened under the menu."""
    image = Image.new("RGB", (W, H), (96, 64, 40))
    draw = ImageDraw.Draw(image)
    for y in range(0, H, 12):
        shade = (104, 70, 44) if (y // 12) % 2 else (92, 61, 38)
        draw.rectangle([0, y, W, y + 11], fill=shade)
        draw.line([0, y + 11, W, y + 11], fill=(60, 40, 26))
        offset = (y * 37) % 90
        for x in range(offset, W, 90):
            draw.line([x, y, x, y + 11], fill=(60, 40, 26))
    for x in (6, W - 7):
        draw.rectangle([x - 4, 0, x + 4, H], fill=(70, 46, 30))
    return Image.blend(image, Image.new("RGB", (W, H), INK), 0.45)


def panel(draw, box, edge):
    draw.rectangle(box, fill=PANEL, outline=edge, width=2)


def slot(base, draw, box, key, edge, active=False, weapon=None, empty_text="empty"):
    x0, y0, x1, y1 = box
    panel(draw, box, GOLD if active else edge)
    if key is None:
        draw.text(((x0 + x1) // 2, (y0 + y1) // 2), f"+ {empty_text}", fill=MUTED, font=font(9), anchor="mm")
        return
    image = sprite(key, 36)
    base.paste(image, (x0 + 8, y0 + (y1 - y0 - image.height) // 2), image)
    tx = x0 + 8 + image.width + 8
    draw.text((tx, y0 + 7), NAMES[key], fill=CREAM, font=font(11, True))
    stats = {
        "mc": "your save's health",
        "opto": "HP 120  rings, shield",
        "flaps": "Lv13 HP 640  glide, eggs",
        "pumpoo": "Lv14 HP 760  ice jet",
    }.get(key, "")
    draw.text((tx, y0 + 22), stats, fill=MUTED, font=font(8))
    if weapon:
        draw.text((tx, y0 + 34), f"◀ {weapon} ▶", fill=GOLD, font=font(9, True))


def main():
    base = deck()
    draw = ImageDraw.Draw(base)

    draw.text((W // 2, 14), "HACKER ARENA", fill=GOLD, font=font(15, True), anchor="mm")
    draw.text((W // 2, 29), "the Lasta's top deck  ·  up to two fighters a side", fill=MUTED, font=font(8), anchor="mm")

    # Side A and side B, two slots each.
    draw.text((20, 40), "SIDE A", fill=SIDE_A, font=font(10, True))
    draw.text((W - 20, 40), "SIDE B", fill=SIDE_B, font=font(10, True), anchor="ra")
    slot(base, draw, (16, 54, 252, 104), "mc", SIDE_A, weapon="Iron Sword")
    slot(base, draw, (16, 110, 252, 160), "opto", SIDE_A)
    slot(base, draw, (388, 54, 624, 104), "flaps", SIDE_B)
    slot(base, draw, (388, 110, 624, 160), "pumpoo", SIDE_B, active=True)
    draw.text((W // 2, 106), "VS", fill=CREAM, font=font(22, True), anchor="mm")
    draw.text((W // 2, 128), "2 v 2", fill=MUTED, font=font(9), anchor="mm")
    draw.text((W // 2, 146), "Enter: FIGHT", fill=GOLD, font=font(9, True), anchor="mm")

    # Roster: groups in rows, the cursor on the slot being filled.
    panel(draw, (16, 170, 624, 322), MUTED)
    draw.text((26, 175), "ROSTER  — choosing for side B, slot 2", fill=CREAM, font=font(9, True))
    y = 190
    for label, keys in GROUPS:
        draw.text((26, y + 10), label, fill=GOLD, font=font(8, True))
        x = 96
        for key in keys:
            cell = (x, y, x + 100, y + 25)
            chosen = key in ("mc", "opto", "flaps", "pumpoo")
            cursor = key == "pumpoo"
            draw.rectangle(cell, fill=(48, 38, 58) if not cursor else (76, 60, 40), outline=GOLD if cursor else (70, 58, 80))
            image = sprite(key, 22)
            if image.height > 22:
                image = image.resize((image.width * 22 // image.height, 22), Image.NEAREST)
            base.paste(image, (x + 3, y + 2), image)
            draw.text((x + 3 + image.width + 4, y + 7), NAMES[key], fill=CREAM if not chosen else GOLD, font=font(8))
            if chosen:
                side = SIDE_A if key in ("mc", "opto") else SIDE_B
                draw.rectangle([x + 92, y + 3, x + 97, y + 8], fill=side)
            x += 104
        y += 26

    draw.text((W // 2, 334), "↑↓←→ choose   Enter put in slot / fight   Del empty slot   Tab next slot", fill=CREAM, font=font(8), anchor="mm")
    draw.text((W // 2, 347), "◀▶ on the MC: weapon (sword / spear / bow)   Space pause   R rerun   1-3 speed", fill=MUTED, font=font(8), anchor="mm")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    base.resize((W * 2, H * 2), Image.NEAREST).save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
