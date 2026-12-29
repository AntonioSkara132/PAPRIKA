#!/usr/bin/python3
"""BugBeard's beard made of locusts (the author, 2026-12-29): it is the swarm he fights with, so
he loses it when he sends the locusts out and it grows back as they return.

Writes art/concepts/bubobrad/bugbeard_<state>.png, 26 x 38 like create_bubobrad_concept.py:
full_1 and full_2 (the beard crawls), thin (part of it is out) and bare (all of it is out).
"""
import create_bubobrad_concept as bb
from PIL import Image

STATES = ("full_1", "full_2", "thin", "bare")
# One locust in the beard, 4 x 3: wing, body, eye, and the dark between them.
TILE = ("QQm.", "MLLr", ".m.m")
COLORS = {"Q": (176, 200, 92), "L": (134, 172, 70), "M": (78, 106, 42), "m": (44, 60, 34), "r": (222, 70, 54), ".": (24, 24, 30)}
CHIN = (                                 # canvas rows 13 to 20: a small round chin with stubble
    "......osssspwgwwpsssso......",
    "......ossssspppppsssso......",
    ".......oSssssssssssSo.......",
    ".......oSSsSssSssSsSo.......",
    "........oSSsSSsSSsSo........",
    ".........ooSSSSSSoo.........",
    "...........oooooo...........",
)


def crawl(x, y, step):
    row = (y + (x // 8) % 2) // 3
    k = x + row * 2 + step * (1 if row % 2 else -1)
    c = TILE[(y + (x // 8) % 2) % 3][k % 4]
    # Only a few of them look at you.
    return COLORS["M" if c == "r" and (k // 4 + row * 2) % 5 else c]


def figure(state):
    img = Image.new("RGBA", (bb.W, bb.H), (0, 0, 0, 0))
    bb.body(img)
    if state == "bare":
        bb.put(img, 0, 10, [r.replace("x", "s") for r in bb.FACE])
        bb.put(img, 0, 13, CHIN)
        bb.put(img, 0, 0, bb.HAT[:9] + [bb.HAT[9].replace("x", "s")])
        return bb.shrink(img)
    bb.put(img, 0, 15, bb.BEARD)
    bb.put(img, 0, 10, bb.FACE)
    bb.put(img, 0, 0, bb.HAT)
    px = img.load()
    beard = {bb.PAL[k] for k in "xX"}
    step = 1 if state == "full_2" else 0
    for y in range(10, 25):
        for x in range(bb.W):
            if px[x, y][:3] in beard or (y >= 15 and px[x, y][:3] in (bb.PAL["L"], bb.PAL["Q"])):
                px[x, y] = crawl(x, y, step) + (255,)
    if state == "thin":                  # the braids are gone and the rest has holes in it
        whole = Image.new("RGBA", img.size, (0, 0, 0, 0))
        bb.body(whole)
        coat = whole.load()
        for y in range(16, 25):
            for x in range(4, 24):
                edge = 19 - abs(x - 13.5) * .35
                if y > edge or (x * 5 + y * 3) % 11 == 0:
                    px[x, y] = coat[x, y]
        for x, y in ((8, 21), (12, 22), (17, 21), (20, 20), (6, 19)):      # stragglers
            px[x, y], px[x + 1, y] = COLORS["Q"] + (255,), COLORS["L"] + (255,)
    else:                                # ragged edge: legs and wings stick out
        for x, y in ((2, 17), (25, 16), (3, 20), (24, 20), (5, 22), (12, 24), (20, 23)):
            if (x + y + step) % 2:
                px[x, y] = COLORS["L"] + (255,)
    return bb.shrink(img)


def main():
    for state in STATES:
        figure(state).save(bb.SPRITES / f"bugbeard_{state}.png")


if __name__ == "__main__":
    main()
