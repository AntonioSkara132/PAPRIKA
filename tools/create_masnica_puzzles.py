#!/usr/bin/python3
"""Makes the tag puzzles of Mašnica's presents: maps/dijkhaven_presents.json (MasnicaPuzzles reads
it; its head comment says what each kind promises, and tests/masnica_puzzles_smoke.gd checks it).

They are made here because a good one is rare: about one random set of tags in twenty for "count"
and one in several thousand for "ribbon", too many tries to make while the game runs.
A tag is [kind, a, b]: the presents it names by their place from the left.
"""
import itertools
import json
import random
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "maps/dijkhaven_presents.json"
KINDS = ["here", "not_here", "at", "not_at", "either", "beside", "left", "right", "truth", "lie"]
ABOUT = ("truth", "lie")
EACH = 160


def holds(tag, i, pos, truths):
    kind, a, b = tag
    return {"here": pos == i, "not_here": pos != i, "at": pos == a, "not_at": pos != a, "either": pos in (a, b),
            "beside": abs(pos - i) == 1, "left": pos < i, "right": pos > i, "truth": bool(truths[a]), "lie": not truths[a]}[kind]


def random_tags(n):
    tags = []
    for i in range(n):
        a, b = random.sample([x for x in range(n) if x != i], 2)
        tags.append([random.choice(KINDS), a, b])
    return tags


def key(tag):
    if tag[0] in ("at", "not_at", *ABOUT):
        return (tag[0], tag[1])
    return (tag[0], *sorted(tag[1:])) if tag[0] == "either" else (tag[0],)


def varied(tags):
    """No two tags say the same, and neither end present says the empty side of it."""
    keys = [key(t) for t in tags]
    return len(set(keys)) == len(keys) and keys[0][0] != "left" and keys[-1][0] != "right"


def about(tags):
    return sum(t[0] in ABOUT for t in tags)


def count_answers(tags, k=None):
    n = len(tags)
    return [pos for pos in range(n) if any((k is None or sum(tr) == k) and all(holds(tags[i], i, pos, tr) == bool(tr[i]) for i in range(n))
                                          for tr in itertools.product((0, 1), repeat=n))]


def answer(question, x, pos, honest, ribbons):
    truthful = ribbons[x] == honest
    fact = {"inside": pos == x, "beside": abs(pos - x) == 1, "gold": ribbons[pos] == "gold", "honest": truthful}[question]
    return fact == truthful


def count_puzzles():
    out = {}
    while len(out) < EACH:
        tags = random_tags(5)
        if about(tags) not in (2, 3) or not varied(tags):
            continue
        k = random.choice((1, 2, 2, 3))
        found = count_answers(tags, k)
        # as many puzzles for each present; and the number has to matter
        if len(found) != 1 or sum(p["answer"] == found[0] for p in out.values()) >= EACH // 5 or len(count_answers(tags)) < 4:
            continue
        out[str(tags)] = {"tags": tags, "k": k, "answer": found[0]}
    return list(out.values())


def ribbon_puzzles():
    out = {}
    while len(out) < EACH:
        tags = random_tags(6)
        if about(tags) > 1 or not varied(tags):
            continue
        ribbons = ["gold"] * 3 + ["silver"] * 3
        random.shuffle(ribbons)
        worlds = [(p, h) for h in ("gold", "silver") for p in range(6)
                  if all(holds(tags[i], i, p, [r == h for r in ribbons]) == (ribbons[i] == h) for i in range(6))]
        left = sorted({p for p, _ in worlds})
        if len(left) != 2:
            continue
        decide, naive = 0, False
        for x in range(6):
            for q in ("inside", "beside", "gold", "honest"):
                by = {True: set(), False: set()}
                for p, h in worlds:
                    by[answer(q, x, p, h, ribbons)].add(p)
                if len(by[True]) < 2 and len(by[False]) < 2:
                    decide += 1
                    naive |= q == "inside" and x in left
        if naive or decide > 7:
            continue
        pos, honest = random.choice(worlds)
        out[str(tags)] = {"tags": tags, "ribbons": ribbons, "left": left, "answer": pos, "honest": honest}
    return list(out.values())


if __name__ == "__main__":
    random.seed(97)
    data = {"count": count_puzzles(), "ribbon": ribbon_puzzles()}
    OUT.write_text(json.dumps(data, separators=(",", ":")) + "\n")
    print(OUT.name, {k: len(v) for k, v in data.items()})
