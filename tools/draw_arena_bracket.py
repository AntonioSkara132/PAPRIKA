#!/usr/bin/env python3
"""Draws a hacker arena tournament bracket as a PNG.

Usage: draw_arena_bracket.py TOURNAMENT_JSON OUT_PNG

The JSON is written by HackerArena.write_tournament (ArenaTournament.to_dict).
The layout follows the arena's bracket screen (scripts/arena/arena_bracket_view.gd):
one column per round, the play-in matches in the first column next to the
place their winner takes, then a champion panel. Uses the game's sprites and
UI colours.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

INK = (28, 23, 48)
PANEL = (41, 37, 59)
CELL = (48, 43, 58)
CELL_EDGE = (87, 80, 109)
CREAM = (247, 241, 221)
GOLD = (245, 195, 76)
MUTED = (182, 173, 191)
RED = (217, 75, 75)

W, H = 1400, 820
TOP, BOTTOM = 110, 770
ROW = 30
GAP = 14
FONT_DIR = Path("/usr/share/fonts/truetype/dejavu")


def font(size, bold=False):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    try:
        return ImageFont.truetype(str(FONT_DIR / name), size)
    except OSError:
        return ImageFont.load_default()


def sprite(path, height, cache={}):
    key = (path, height)
    if key not in cache:
        try:
            image = Image.open(path).convert("RGBA")
            width = max(1, round(image.width * height / image.height))
            cache[key] = image.resize((width, height), Image.NEAREST)
        except OSError:
            cache[key] = None
    return cache[key]


def paste_art(image, paths, x, y, height):
    """Pastes the entrant's sprites (both for a pair) side by side; returns the right edge."""
    if isinstance(paths, str):
        paths = [paths]
    right = x
    for path in paths:
        picture = sprite(path, height)
        if picture is not None:
            image.alpha_composite(picture, (int(right), int(y)))
            right += picture.width + 2
    return right - 2 if right > x else x


def main():
    data = json.loads(Path(sys.argv[1]).read_text())
    out = Path(sys.argv[2])
    rounds = data["rounds"]
    names = data["names"]
    art = data["art"]
    entrants = data["entrants"]
    play_in = rounds[0]["name"] == "Play-in"
    base = 1 if play_in else 0

    image = Image.new("RGBA", (W, H), INK + (255,))
    draw = ImageDraw.Draw(image)
    title = font(30, True)
    small = font(14)
    small_bold = font(14, True)
    label = font(16, True)

    draw.text((W / 2, 34), "HACKER ARENA PAIRS TOURNAMENT" if data.get("pairs") else "HACKER ARENA TOURNAMENT", font=title, fill=GOLD, anchor="mm")
    mc = data.get("mc_weapon", "")
    kind = "pairs" if data.get("pairs") else "entrants"
    random_draw = data.get("random_draw", False)
    subtitle = ("%d " + kind + "  ·  best of %d, final best of %d  ·  MC: %s, %s loadout  ·  seed %d" + ("  ·  RANDOM DRAW" if random_draw else "")) % (
        len(entrants), rounds[0]["best_of"], rounds[-1]["best_of"], mc, data["mc_level"], data["seed"])
    draw.text((W / 2, 66), subtitle, font=small, fill=MUTED, anchor="mm")

    columns = len(rounds) + 1
    width = (W - 24 - GAP * (columns - 1)) / columns

    def column_x(r):
        return 12 + r * (width + GAP)

    centres = [[] for _ in rounds]
    count = len(rounds[base]["matches"])
    for i in range(count):
        centres[base].append(TOP + (BOTTOM - TOP) * (i + 0.5) / count)
    for r in range(base + 1, len(rounds)):
        for i in range(len(rounds[r]["matches"])):
            centres[r].append((centres[r - 1][i * 2] + centres[r - 1][i * 2 + 1]) / 2)
    if play_in:
        for i in range(len(rounds[0]["matches"])):
            parent = centres[1][i // 2]
            centres[0].append(parent + (-ROW / 2 - 1 if i % 2 == 0 else ROW / 2 + 1))

    def seed_of(entrant):
        return entrants.index(entrant) + 1

    for r, rnd in enumerate(rounds):
        x = column_x(r)
        draw.text((x, TOP - 22), "%s (bo%d)" % (rnd["name"], rnd["best_of"]), font=label, fill=GOLD)
        for i, m in enumerate(rnd["matches"]):
            if r == 0 and play_in and m["bye"]:
                continue
            row = ROW - 4 if (r == 0 and play_in) else ROW
            centre = centres[r][i]
            for k, side in enumerate(("a", "b")):
                y0 = centre - row + k * row
                draw.rectangle((x, y0, x + width, y0 + row - 2), fill=CELL)
                entrant = m[side]
                if not entrant:
                    draw.text((x + 8, y0 + row / 2 - 1), "—", font=small, fill=CELL_EDGE, anchor="lm")
                    continue
                text_x = paste_art(image, art.get(entrant, []), x + 4, y0 + 2, row - 6) + 4
                lost = m["winner"] and m["winner"] != entrant
                won = m["winner"] == entrant
                name = names[entrant] if random_draw else "%d %s" % (m["seed_" + side], names[entrant])
                draw.text((text_x, y0 + row / 2 - 1), name, font=small_bold if won else small, fill=MUTED if lost else CREAM, anchor="lm")
                score = "bye" if m["bye"] else ("" if not m["games"] and not m["winner"] else str(m["wins_" + side]))
                draw.text((x + width - 6, y0 + row / 2 - 1), score, font=small_bold, fill=GOLD if won else MUTED, anchor="rm")
            if m["draws"]:
                draw.text((x + width - 4, centre + row + 1), "%d draw%s" % (m["draws"], "" if m["draws"] == 1 else "s"), font=font(11), fill=MUTED, anchor="ra")
            winner_seed = m["seed_a"] if m["winner"] == m["a"] else m["seed_b"]
            loser_seed = m["seed_b"] if m["winner"] == m["a"] else m["seed_a"]
            if m["winner"] and not m["bye"] and winner_seed > loser_seed and not random_draw:
                draw.rectangle((x - 2, centre - row - 2, x + width + 2, centre + row), outline=RED, width=2)
            if r + 1 < len(rounds):
                target = centres[r + 1][i // 2] + (-ROW / 2 if i % 2 == 0 else ROW / 2)
                start = (x + width, centre)
                end = (column_x(r + 1), target)
                mid = (start[0] + end[0]) / 2
                draw.line([start, (mid, start[1]), (mid, end[1]), end], fill=CELL_EDGE, width=2)

    # Champion
    x = column_x(len(rounds))
    centre = centres[-1][0]
    draw.text((x, TOP - 22), "Champion", font=label, fill=GOLD)
    draw.line([(column_x(len(rounds) - 1) + width, centre), (x, centre)], fill=CELL_EDGE, width=2)
    box = (x, centre - 60, x + width, centre + 60)
    draw.rectangle(box, fill=PANEL, outline=GOLD, width=3)
    champion = data["champion"]
    if champion:
        paths = art.get(champion, [])
        paths = [paths] if isinstance(paths, str) else paths
        total = sum((sprite(p, 64).width + 2) if sprite(p, 64) is not None else 0 for p in paths) - 2
        paste_art(image, paths, x + (width - total) / 2, centre - 52, 64)
        draw.text((x + width / 2, centre + 26), names[champion], font=font(15, True), fill=GOLD, anchor="mm")
        draw.text((x + width / 2, centre + 46), "random draw" if random_draw else "seed %d" % seed_of(champion), font=small, fill=MUTED, anchor="mm")

    if random_draw:
        footer = "Places in the bracket drawn at random (seed %d), not seeded by the ranking; no upsets are marked." % data["seed"]
    else:
        footer = "A red frame marks an upset (the lower seed won). Seeded from %s." % data["seeding"]
    draw.text((W / 2, H - 22), footer, font=small, fill=MUTED, anchor="mm")
    out.parent.mkdir(parents=True, exist_ok=True)
    image.convert("RGB").save(out)


if __name__ == "__main__":
    main()
