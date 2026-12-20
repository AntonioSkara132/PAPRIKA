#!/usr/bin/python3
"""The top of the KinderYouth volcano: the Oath Terrace round the crater mouth, where the party fights
Gregorio and the KUD and escapes with the children on the Needle (concept approved 2026-11-29,
art/concepts/ky_summit_concept.png and ky_summit_concept_levels.png, drawn by create_ky_summit_concept.py).

The ground is the concept's own height field (create_ky_summit_concept.heights), drawn again at the
game's scale: one design unit is one pixel across (the concept used 1.3), at the same angle as the
school's floors. Two areas:

  "ky_summit"  the terrace: the throat (the open shaft down past the three floors), the Oath Ring
               round it, the three tiers rising north to the Crown with the pulpit and the Phoenix
               Fire, Bell Knoll in the north-west with the Oath Stair's head and the Robing Room's
               door in its face, the Mast Walk in the north-east, the rim walk round the south, the
               Notch in the south-east and the Quarry Ledge below it.
  "ky_summit_robing"  the Robing Room inside Bell Knoll, a room like the floors' rooms: the back
               wall seen from the front, its door to the Oath Ring at its bottom edge and the back
               stair up to the hatch on the knoll's top in its back wall.

places() returns {area: Place} like create_phoenix_ky_great_hall.places(): the picture, the walk mask
and the points at 1x. The terrace's Place also carries:
  heights  an "L" image: for every pixel you can stand on, its height + HEIGHT_ZERO (the Oath Ring is
           HEIGHT_ZERO); 0 elsewhere. A hit that pushes a body off one level onto a lower one is a fall
           (see WIRING below).
  stages   {2: Stage, 3: Stage}: what changes when the lava rises (overlays()).
  props    {name: Prop}: the things that move or break, as separate sprites (props()).

overlays() gives, for stages 2 and 3, the picture of everything the lava changes (to draw over the
terrace's picture; clear everywhere else), the lava's own mask (where a body burns) and the walk mask
at that stage. Stage 2: the lava over the Oath Ring and the throat. Stage 3: up to the Notch's sill,
over tier 1, the gully and the Saddle, and running out through the Notch down the groove.

WIRING (to do after the storm floors; nothing here is wired yet):
  - Areas: "ky_summit" (about 620 x 500 at 1x; run this to print the sizes; ROOM_SCALE 2 on the map like the floors) and
    "ky_summit_robing" (ROBING_SIZE). Both have to stand above y 3996 on the map (z_index limit).
  - The Oath Stair: a new flight up from the Phoenix Chapel ("ky_gh_chapel", in the back wall, like
    kw.stairs_flights' up flights) to "ks_stair"/"ks_stair_at" in the knoll's face. The chapel's
    picture comes from create_ky_great_hall_concept.py, which another agent is editing.
  - Doors (PhoenixWorld.LINKS): "ksh_robing" (terrace) <-> "ksr_robing" (room);
    "ksr_up" (the room's back stair) <-> "ks_hatch" (the hatch on the knoll's top, by the bell).
    The hatch works both ways from the start (team-lead's leaning; waiting for the user).
  - The ladder: "ks_ladder_low" (the foot of the quarry path, which steps down to the Quarry Ledge)
    <-> "ks_ladder_top" (rim walk), a link inside the area. The ledge and the path are the walk mask's
    second patch; this ladder and the Notch slide are its only ways in and out.
  - Points off the walk mask on purpose: door points ("ksh_robing", "ksr_robing", "ksr_up") sit in
    the wall like the floors' doors; "ks_pulpit", "ks_fire", "ks_ship" and "ks_throat" are anchors
    for props, the ship and the falls, not places to stand.
  - The Notch: a body pushed into the Notch slides to "ks_notch_land" on the Quarry Ledge (one way).
  - Falls between levels: when a hit pushes a body from a pixel of height h towards a pixel of
    the walk mask PUSH_REACH px away whose height is lower by more than FALL_MIN, the body lands
    there and takes the floor's FALL_DAMAGE (PhoenixCrater). Into the throat (THROAT_C, THROAT_R,
    as PhoenixCrater.GEOMETRY measures it) in stage 1: down to the great hall floor ("ky_hall") at the
    same place, back up the Oath Stair. From stage 2 the throat and the ring are lava: a body pushed
    into the lava mask takes LAVA_DAMAGE and is put on the nearest walkable pixel (the nearest step).
  - Stage 2 starts when Gregorio falls below half health ("ks_pulpit": he drives the Glitching Rod in):
    draw stage 2's overlay, swap in its walk mask, the children and their guards go from "ksr_kids"
    up "ksr_up" to "ks_kids_knoll". The floors below are lava now: their areas are shut.
  - Stage 3 (team-lead's leaning, waiting for the user: Gregorio at about a quarter health, with a
    timer after stage 2 as a backstop): stage 3's overlay and walk mask;
    the Needle hovers at "ks_ship" with its ramp to "ks_ramp"; the children board first. Cutting the
    mast ("ks_mast_cut") drops the "mast_fallen" prop from there to "ks_mast_end": its mask
    (Prop.walk) is added to the walk mask, the bridge across the Saddle to the knoll. Going up the
    ramp with everyone aboard ends the fight.
  - Props: "bell" at "ks_bell" (cut loose it rolls along BELL_PATH and knocks down whoever it
    touches, into the throat at its end), "fire" at "ks_fire" (tipped it rolls down the pulpit stair
    and leaves "coals" on the tiers), "mast" standing at "ks_mast_cut" and "mast_fallen", "stone" /
    "stone_broken" at "ks_stone_<n>" (they block walking and arrows until broken).
  - Start: the party at "ks_party_<0..3>" (out of the Oath Stair), Gregorio at "ks_gregorio" on the
    pulpit, Malko "ks_malko" (tier 2), Bojko "ks_bojko" (the ring, east), Štipki "ks_stipki" (Mast Walk);
    the children at "ksr_kids" in the Robing Room with the guards at "ksr_guard_<0,1>".

Run it with an output folder (default /tmp/check) to write previews: each area with its walk mask
in red and its points, each stage's overlay on the terrace, and the props.
"""

import sys
from pathlib import Path

import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))

import create_ky_summit_concept as ksc                                    # noqa: E402
from create_phoenix_concept import (INK, BASALT_DARK, REDS, FLAG, WHITE, WOOD, WOOD_DARK, WOOD_LIGHT,  # noqa: E402
                                    STEEL_DARK, OBSIDIAN, OBS_SHEEN, LAVA, LAVA_HOT, GLOW, shade)
import create_phoenix_ky_floors as kf                                    # noqa: E402
import create_phoenix_ky_wings as kw                                     # noqa: E402
import create_phoenix_ky_teachers as kt                                  # noqa: E402

# The terrace drawn at one design unit a pixel, on a canvas big enough for all of it; cut down after.
CANVAS_W, CANVAS_H = 720, 640
ksc.configure(1.0, CANVAS_W, CANVAS_H, 360, 330, 420, -560)

HEIGHT_ZERO = 100           # heights image: the Oath Ring's value
FALL_MIN = 6                # a drop of more than this is a fall
PUSH_REACH = 14             # how far a hit's push looks for the floor it sends a body to
LAVA_DAMAGE = 14            # placeholder: tune with real runs against 360-1200 health
ISLAND_MIN = 400            # a walkable patch smaller than this, cut off from the rest, is dropped
SMALL_FACE = 6              # a face up to this tall (a step's riser, a bump in the rock) is no edge
WALKABLE = (ksc.RING, ksc.RIM, ksc.TIER1, ksc.TIER2, ksc.TIER3, ksc.BANK, ksc.CROWN, ksc.MAST, ksc.KNOLL,
            ksc.SADDLE, ksc.NOTCH, ksc.STEPS, ksc.LEDGE)
ROBING_SIZE = (200, 124)
STONES = (150, 128, 48, 22, 350, 100, 74)       # the oath stones' angles on the ring (r 186)


class Stage:
    def __init__(self, overlay, lava, mask):
        self.overlay, self.lava, self.mask = overlay, lava, mask


class Prop:
    """A sprite the game moves: `img`, with `foot` the pixel of it that stands on its point; `walk`
    (only the fallen mast) the pixels it adds to the walk mask, in the terrace's pixels."""
    def __init__(self, img, foot, walk=None):
        self.img, self.foot, self.walk = img, foot, walk


def _rows(field, bufv):
    return np.clip(np.round((ksc.VMAX - bufv) / ksc.DV).astype(int), 0, len(field.vs) - 1)


def _tops(field, bufv, bufh, level=None):
    """True where the pixel shows the top of the ground (not a face), and the height there."""
    h, _z, _top = field.flooded(level)
    ys, xs = np.mgrid[0:CANVAS_H, 0:CANVAS_W]
    rows = _rows(field, bufv)
    ground = h[rows, xs]
    drop = ground - bufh
    # a face lower than SMALL_FACE (the bumps in the rock, the risers of steps) is walked over
    return (bufv > -1e8) & (drop > -0.75) & (drop < SMALL_FACE), ground


def _walk(field, bufv, bufh, bufz, level=None):
    top, ground = _tops(field, bufv, bufh, level)
    ok = top & np.isin(bufz, WALKABLE)
    img = Image.fromarray((ok * 255).astype(np.uint8))
    return img.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(1)), ground, top


class Terrace:
    """The terrace drawn once: the picture, the buffers and the points, on the full canvas."""
    def __init__(self):
        self.field = ksc.Field()
        self.pic, self.bufv, self.bufh, self.bufz = ksc.render(self.field)
        self.mask, ground, top = _walk(self.field, self.bufv, self.bufh, self.bufz)
        self.points = {}
        self.blocks = []
        self._dress(self.pic, self.bufv, self.bufh)
        m = ImageDraw.Draw(self.mask)
        for b in self.blocks:
            m.rectangle(b, fill=0)
        walk = np.asarray(self.mask) > 0
        lab, n = ndimage.label(walk)                    # bits too small to be anywhere you could reach
        sizes = ndimage.sum(walk, lab, range(1, n + 1))
        walk = np.isin(lab, [i + 1 for i, sz in enumerate(sizes) if sz >= ISLAND_MIN])
        self.mask = Image.fromarray((walk * 255).astype(np.uint8))
        ys, xs = np.nonzero(walk)
        for name in ("ks_ladder_low", "ks_notch_land", "ks_ladder_top", "ks_kids_knoll", "ks_ramp"):
            x, y = self.points[name]
            if not walk[y, x]:                          # onto the nearest pixel you can stand on
                k = int(np.argmin((xs - x) ** 2 + (ys - y) ** 2))
                self.points[name] = (int(xs[k]), int(ys[k]))
        heights = np.where(np.asarray(self.mask) > 0, np.clip(ground + HEIGHT_ZERO, 1, 255), 0)
        self.heights = Image.fromarray(heights.astype(np.uint8))
        box = Image.fromarray(np.asarray(self.mask)).getbbox()
        self.box = (max(0, box[0] - 16), max(0, box[1] - 70), min(CANVAS_W, box[2] + 16), min(CANVAS_H, box[3] + 14))

    def block(self, x0, y0, x1, y1):
        if self._recording:
            self.blocks.append((int(x0), int(y0), int(x1), int(y1)))

    def _dress(self, pic, bufv, bufh, level=None):
        """Everything that stands on the terrace and does not move, and (at the start, `level` None)
        the points. Called again on each stage's picture, so the overlays keep the props."""
        self._recording = level is None
        d = ImageDraw.Draw(pic)
        p = self.points if level is None else {}
        at, at_polar, real = ksc.at, ksc.at_polar, ksc.real
        # rail posts along the throat's edge, broken in places
        for deg in range(0, 360, 7 if level is None else 400):
            if 100 < deg < 125 or 300 < deg < 318 or 20 < deg < 30:
                continue
            u, v = ksc.polar(deg, ksc.R0 + 2)
            x, y = ksc.proj(u, v, 0)
            if ksc.visible(bufv, bufh, x, y - 4, v, 4) and ksc.visible(bufv, bufh, x, y, v, 0):
                d.line((x, y - 4, x, y), fill=(196, 188, 170))
                d.point((x, y - 5), fill=INK)
        for deg in (20, 44, 90, 118, 140, 166):                 # torches round the rim walk
            x, y = at_polar(deg, 232)
            kw.torch(d, x, y - 8)
            self.block(x - 2, y - 2, x + 3, y + 1)
        # Bell Knoll's face: the Oath Stair's head and the Robing Room's door
        sx, rx, fy = ksc.knoll_face()
        ksc.arch(d, sx, fy, 16, 20)
        for k in range(4):
            d.line((sx - 6 + k, fy - 13 + 3 * k, sx + 6 - k, fy - 13 + 3 * k), fill=shade((120, 110, 112), -30 + 10 * k))
        ksc.arch(d, rx, fy - 1, 14, 18, lit=True)
        kw.torch(d, sx + 13, fy - 24)
        kw.torch(d, rx + 12, fy - 22)
        p["ks_stair"], p["ks_stair_at"] = (sx, fy + 1), (sx, fy + 10)
        p["ksh_robing"], p["ksh_robing_at"] = (rx, fy), (rx, fy + 9)
        # the knoll's top: the bell's frame (the bell itself is a prop) and the hatch
        kxr, kyr = real(*ksc.KNOLL_C)
        bx, by = at(kxr + 10, kyr - 26)
        d.rectangle((bx - 15, by - 30, bx - 12, by), fill=WOOD_DARK, outline=INK)
        d.rectangle((bx + 12, by - 30, bx + 15, by), fill=WOOD_DARK, outline=INK)
        d.rectangle((bx - 18, by - 33, bx + 18, by - 29), fill=WOOD, outline=INK)
        self.block(bx - 16, by - 3, bx - 11, by + 1)
        self.block(bx + 11, by - 3, bx + 16, by + 1)
        p["ks_bell"] = (bx, by)
        hx, hy = at(kxr - 36, kyr - 12)
        d.rectangle((hx - 7, hy - 4, hx + 7, hy + 1), fill=WOOD_DARK, outline=INK)
        d.line((hx - 6, hy - 2, hx + 6, hy - 2), fill=WOOD)
        p["ks_hatch"], p["ks_hatch_at"] = (hx, hy - 1), (hx, hy + 8)
        p["ks_kids_knoll"] = at(kxr - 8, kyr - 4)
        p["ks_ramp"] = at(kxr + 26, kyr - 10)
        p["ks_ship"] = ksc.ship_xy()
        p["ks_mast_end"] = at(kxr - 4, kyr - 64)
        # the Crown: the pulpit, the braziers and the masts (the west one is a prop: it can be cut)
        px, py = at_polar(270, 266)
        ksc.pulpit(d, px, py)
        self.block(px - 14, py - 4, px + 14, py + 1)
        p["ks_pulpit"] = (px, py)
        p["ks_gregorio"] = (px, py - 6)
        fx, fy2 = at(*real(40, -318))
        p["ks_fire"] = (fx, fy2)
        self.block(fx - 7, fy2 - 3, fx + 7, fy2 + 1)
        for deg, rr in ((258, 340), (288, 330), (302, 288), (318, 300), (336, 290)):
            mx, my = at_polar(deg, rr)
            ksc.mast(d, mx, my)
            self.block(mx - 3, my - 2, mx + 3, my + 1)
        p["ks_mast_cut"] = at_polar(*ksc.CUT_MAST)
        for du in (-58, 66):
            x, y = at(*real(du, -290))
            ksc.glow(pic, x, y - 8, 18, a=60)
            d = ImageDraw.Draw(pic)
            ksc.brazier(d, x, y)
            self.block(x - 5, y - 2, x + 5, y + 1)
        # the Quarry Ledge: the winch hut, the ladder up to the rim walk
        lx, ly = at(*real(*ksc.LEDGE_C))
        ksc.winch_hut(d, lx + 14, ly + 2)
        self.block(lx - 2, ly - 6, lx + 22, ly + 3)
        self.block(lx - 22, ly - 6, lx + 2, ly + 3)
        top, foot = at(*real(*ksc.LADDER_TOP)), at(*real(*ksc.LADDER_FOOT))
        ksc.ladder(d, top[0], top[1] - 2, foot[1])
        p["ks_ladder_top"] = (top[0], top[1] - 3)
        p["ks_ladder_low"] = (top[0], foot[1] + 3)
        p["ks_notch"] = at_polar(62, 230)
        p["ks_notch_land"] = (lx - 20, ly - 4)
        # the oath stones are props; their places
        for n, deg in enumerate(STONES):
            p[f"ks_stone_{n}"] = at_polar(deg, 186)
        # the start
        for n, (deg, rr) in enumerate(((178, 182), (170, 194), (186, 186), (164, 180))):
            p[f"ks_party_{n}"] = at_polar(deg, rr)
        p["ks_malko"] = at_polar(292, 236)
        p["ks_bojko"] = at_polar(326, 180)
        p["ks_stipki"] = at_polar(316, 288)
        p["ks_throat"] = (ksc.U0, ksc.Y0)
        # For the fight (KySummit), each moved onto ground that stays above the lava at the stage
        # it is used in (places()): Gregorio's place on the ring when he comes down for the duel;
        # Olgra's place on the rim walk below the stair, where he seals her; where Donat and Opto
        # wait beside her during the duel; where the MC and Gregorio stand when stage 3 begins.
        p["ks_ring_north"] = at_polar(270, 190)
        p["ks_olgra"] = (sx + 16, fy + 16)
        p["ks_wait_0"] = (sx - 6, fy + 30)
        p["ks_wait_1"] = (sx + 30, fy + 30)
        # Where Bojko steps aside to when he gives up: by Malko, above the stage 3 lava.
        p["ks_aside_bojko"] = (p["ks_malko"][0] - 26, p["ks_malko"][1] + 14)
        p["ks_crown_mc"] = (px - 40, py + 34)
        p["ks_crown_gregorio"] = (px + 40, py + 34)
        for name, (x, y) in list(p.items()):
            p[name] = (int(x), int(y))



_TERRACE = None


def terrace():
    global _TERRACE
    if _TERRACE is None:
        _TERRACE = Terrace()
    return _TERRACE


def _crop_points(points, box):
    return {k: (x - box[0], y - box[1]) for k, (x, y) in points.items()}


def throat():
    """The throat's centre and radii in the terrace's pixels (for the falls, like PhoenixCrater.GEOMETRY)."""
    t = terrace()
    return (ksc.U0 - t.box[0], ksc.Y0 - t.box[1]), (ksc.R0 * ksc.S, ksc.R0 * ksc.S * ksc.K)


BELL_PATH = None            # set by props(): the bell's roll, knoll -> ring -> throat, in the terrace's pixels


def props():
    """{name: Prop}: the bell, the Phoenix Fire and its coals, the cut mast standing and fallen, the oath stone."""
    global BELL_PATH
    t = terrace()
    box = t.box
    out = {}
    img = Image.new("RGBA", (24, 22))
    d = ImageDraw.Draw(img)
    x, y = 12, 30
    d.polygon([(x - 4, y - 28), (x + 4, y - 28), (x + 9, y - 10), (x - 9, y - 10)], fill=STEEL_DARK, outline=INK)
    d.line((x - 8, y - 12, x + 8, y - 12), fill=(150, 150, 160))
    d.line((x - 2, y - 26, x - 5, y - 13), fill=(150, 150, 160))
    d.ellipse((x - 2, y - 11, x + 2, y - 7), fill=INK)
    img = img.crop(img.getbbox())
    out["bell"] = Prop(img, (img.width // 2, img.height + 10))      # it hangs 10 px above its point
    bx, by = t.points["ks_bell"]
    tx, ty = ksc.U0, ksc.Y0 - 30
    BELL_PATH = [(bx - box[0], by - box[1]), (bx - box[0] + 30, by - box[1] + 56), (tx - box[0] - 60, ty - box[1] + 40)]
    img = Image.new("RGBA", (40, 40))
    ksc.brazier(ImageDraw.Draw(img), 20, 38, big=True)
    img = img.crop(img.getbbox())
    out["fire"] = Prop(img, (img.width // 2, img.height - 1))
    img = Image.new("RGBA", (18, 10))
    d = ImageDraw.Draw(img)
    for cx, cy in ((3, 6), (8, 4), (13, 7), (6, 8)):
        d.ellipse((cx - 2, cy - 1, cx + 2, cy + 1), fill=LAVA)
        d.point((cx, cy), fill=LAVA_HOT)
    out["coals"] = Prop(img, (9, 5))
    img = Image.new("RGBA", (24, 50))
    ksc.mast(ImageDraw.Draw(img), 4, 48, cut=True)
    img = img.crop(img.getbbox())
    out["mast"] = Prop(img, (3, img.height - 1))
    # the fallen mast: a pole from the Crown's west edge across the Saddle to the knoll's north end
    a = t.points["ks_mast_cut"]
    b = t.points["ks_mast_end"]
    x0, y0 = min(a[0], b[0]) - 8, min(a[1], b[1]) - 8
    img = Image.new("RGBA", (abs(a[0] - b[0]) + 16, abs(a[1] - b[1]) + 16))
    d = ImageDraw.Draw(img)
    pa, pb = (a[0] - x0, a[1] - y0), (b[0] - x0, b[1] - y0)
    d.line((pa, pb), fill=INK, width=7)
    d.line((pa, pb), fill=WOOD_DARK, width=5)
    d.line((pa, pb), fill=WOOD_LIGHT, width=2)
    d.polygon([(pb[0], pb[1]), (pb[0] - 14, pb[1] - 3), (pb[0] - 12, pb[1] + 4)], fill=FLAG, outline=INK)
    walk = Image.new("L", (CANVAS_W, CANVAS_H), 0)
    ImageDraw.Draw(walk).line((a, b), fill=255, width=5)
    out["mast_fallen"] = Prop(img, (pa[0], pa[1]), walk.crop(box))
    img = Image.new("RGBA", (12, 14))
    ksc.oath_stone(ImageDraw.Draw(img), 6, 13)
    img = img.crop(img.getbbox())
    out["stone"] = Prop(img, (img.width // 2, img.height - 1))
    img = Image.new("RGBA", (14, 6))
    d = ImageDraw.Draw(img)
    for cx, cy, r in ((3, 3, 2), (8, 4, 2), (11, 2, 1)):
        d.rectangle((cx - r, cy - r, cx + r, cy + r), fill=OBSIDIAN, outline=INK)
        d.point((cx, cy - r), fill=OBS_SHEEN)
    out["stone_broken"] = Prop(img, (7, 5))
    return out


def overlays():
    """{2: Stage, 3: Stage} in the terrace's pixels."""
    t = terrace()
    base = np.asarray(t.pic.convert("RGB")).astype(int)
    out = {}
    for stage, level in ((2, ksc.STAGE2), (3, ksc.STAGE3)):
        pic, bufv, bufh, bufz = ksc.render(t.field, level)
        t._dress(pic, bufv, bufh, level)
        now = np.asarray(pic.convert("RGB")).astype(int)
        changed = np.abs(now - base).sum(2) > 6
        top, _ground = _tops(t.field, bufv, bufh, level)
        lava = top & (bufz == ksc.LAVAZ)
        changed |= lava
        rgba = np.dstack([now, (changed * 255)]).astype(np.uint8)
        overlay = Image.fromarray(rgba, "RGBA")
        lava_img = Image.fromarray((lava * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
        mask = np.asarray(t.mask) > 0
        mask &= ~(np.asarray(lava_img) > 0)
        out[stage] = Stage(overlay.crop(t.box), lava_img.crop(t.box), Image.fromarray((mask * 255).astype(np.uint8)).crop(t.box))
    return out


def terrace_place():
    t = terrace()
    pic = t.pic.copy()
    place = kt.Place("ky_summit", "THE OATH TERRACE", pic.crop(t.box), t.mask.crop(t.box), _crop_points(t.points, t.box))
    first = "ks_stair_at"
    place.points = {first: place.points.pop(first), **place.points}
    place.heights = t.heights.crop(t.box)
    return place


def robing_place():
    """The Robing Room: oath sashes on pegs, Gregorio on the wall, benches, the chest of oath books;
    the door to the Oath Ring at the bottom edge, the back stair up to the hatch in the back wall."""
    w, h = ROBING_SIZE
    a = kw.Area("ky_summit_robing", "THE ROBING ROOM", w, h)
    kw.floor_fill(a, "stone", (0, 0, w, h))
    kw.band(a, shade(REDS[3], -70))
    d = a.d
    band = kw.BAND
    for x in range(14, w - 60, 20):                      # pegs with the oath sashes, red and white
        if abs(x - (w // 2 - 10)) < 16:
            continue
        d.line((x, 6, x, 18), fill=FLAG)
        d.line((x + 2, 6, x + 2, 18), fill=WHITE)
        d.point((x + 1, 5), fill=WOOD_DARK)
    kw.portrait(d, w // 2 - 18, 3)
    kw.torch(d, 6, 8)
    kw.torch(d, w - 58, 8)
    sx = w - 44                                          # the back stair up into the rock, as kw.stairs_flights draws one
    for k in range(6):
        d.rectangle((sx, band + 10 - k * 3, sx + 24, band + 13 - k * 3), fill=shade(REDS[3], k * 8), outline=INK)
    d.rectangle((sx, 0, sx + 24, band - 8), fill=INK)
    a.blocked.append((sx, band, sx + 24, band + 13))
    up = ((sx + 12, band + 8), (sx + 12, band + 22))
    for y in (band + 30, band + 62):                     # benches
        d.rectangle((16, y, 110, y + 5), fill=WOOD, outline=INK)
        d.line((18, y + 5, 18, y + 9), fill=WOOD_DARK)
        d.line((108, y + 5, 108, y + 9), fill=WOOD_DARK)
        a.blocked.append((16, y, 110, y + 5))
    d.rectangle((134, band + 44, 160, band + 58), fill=WOOD_DARK, outline=INK)     # the chest of oath books
    d.line((134, band + 50, 160, band + 50), fill=STEEL_DARK)
    a.blocked.append((134, band + 44, 160, band + 58))
    stand = kw.draw_door(a, "front", w // 2, "open")
    ImageDraw.Draw(a.img).rectangle((0, 0, w - 1, h - 1), outline=INK, width=2)
    a.m.rectangle((4, band + 2, w - 5, h - 5), fill=255)
    for b in a.blocked:
        a.m.rectangle(b, fill=0)
    points = {"ksr_robing_at": stand, "ksr_robing": (w // 2, h - 4), "ksr_up": up[0], "ksr_up_at": up[1],
              "ksr_kids": (70, band + 48), "ksr_guard_0": (w // 2 - 22, h - 16), "ksr_guard_1": (w // 2 + 22, h - 16)}
    return kt.Place(a.key, a.title, a.img, a.mask, points)


# Points that have to stand on ground that is still there at a stage: moved onto that stage's
# walk mask (the nearest pixel) by places().
STAGE_POINTS = {3: ("ks_olgra", "ks_wait_0", "ks_wait_1", "ks_aside_bojko", "ks_crown_mc", "ks_crown_gregorio"), 1: ("ks_ring_north",)}
# How far inside a stage's walk mask a point is moved, in room px: the 8 px map cell
# round it (4 room px) is then wholly on the mask and never shut by that stage.
SNAP_MARGIN = 6


def _snap(points, mask, names):
    """Moves each named point to the nearest pixel at least SNAP_MARGIN inside `mask`."""
    walk = np.asarray(mask) > 0
    inner = walk.copy()
    h, w = walk.shape
    m = SNAP_MARGIN
    for dy in range(-m, m + 1):
        for dx in range(-m, m + 1):
            shifted = np.zeros_like(walk)
            shifted[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)] = walk[max(0, dy):h - max(0, -dy), max(0, dx):w - max(0, -dx)]
            inner &= shifted
    ys, xs = np.nonzero(inner)
    for name in names:
        x, y = points[name]
        if not inner[y, x]:
            k = int(np.argmin((xs - x) ** 2 + (ys - y) ** 2))
            points[name] = (int(xs[k]), int(ys[k]))


def places():
    """{area: Place}: the terrace, then the Robing Room."""
    terrace_ = terrace_place()
    terrace_.stages = overlays()
    terrace_.props = props()
    for stage, names in STAGE_POINTS.items():
        _snap(terrace_.points, terrace_.stages[stage].mask if stage > 1 else terrace_.mask, names)
    return {"ky_summit": terrace_, "ky_summit_robing": robing_place()}


# The Oath Stair's foot in the Phoenix Chapel ("ky_gh_chapel"): a narrow flight into the back wall's
# east corner, past the painted line, drawn like kw.stairs_flights' up flights.
OATH_STAIR_X = 192
OATH_STAIR_W = 14


def oath_stair(place):
    """Draws the Oath Stair's flight into the chapel's picture, takes it off the walk mask and adds
    its points: "kghr_oath_stair" (the spot) and "kghr_oath_stair_at" (where you arrive coming down)."""
    d = ImageDraw.Draw(place.img)
    band = kw.BAND
    x0, x1 = OATH_STAIR_X, OATH_STAIR_X + OATH_STAIR_W
    d.rectangle((x0, 0, x1, band - 8), fill=INK)
    for k in range(6):
        y = band + 10 - k * 3
        d.rectangle((x0, y, x1, y + 3), fill=shade(REDS[3], k * 8), outline=INK)
    d.line((x0 - 1, 0, x0 - 1, band + 13), fill=WOOD_DARK)
    ImageDraw.Draw(place.mask).rectangle((x0, band, x1, band + 13), fill=0)
    cx = (x0 + x1) // 2
    place.points["kghr_oath_stair"] = (cx, band + 8)
    place.points["kghr_oath_stair_at"] = (cx, band + 22)
    return place


def runtime_data(place, origin, scale, cell, walk):
    """What the game needs to change the terrace while the fight runs (KySummit), in map pixels and
    map cells: `origin` is the terrace's top left on the map, `scale` its scale, `cell` the walk
    grid's cell and `walk(col, row)` whether the builder left that cell open (stage 1).
      cells      the terrace's cells: first column and row, columns, rows
      height     per cell, row by row: the ground's height + HEIGHT_ZERO where the cell is open, else 0
      lava       per cell: 2 where the lava covers it from stage 2, 3 from stage 3, 0 where it never does
      shut       {stage: [[col, row], ...]} the open cells the lava takes at that stage (stage 3 has 2's too)
      mast       the cells the fallen mast lies on: once it is down they stay open whatever the lava does
      mast_gap   those of them with no ground under the mast (KySummit shuts them until it falls)
      height_zero, fall_min, push_reach (map px), lava_damage: the falls and the lava (see the WIRING)
      throat     the throat's centre and radii, map pixels
      bell_path  the bell's roll, map pixels"""
    w, h = place.img.size
    c0, r0 = origin[0] // cell, origin[1] // cell
    cols, rows = -(-w * scale // cell), -(-h * scale // cell)
    heights = np.asarray(place.heights)
    lavas = {s: np.asarray(st.lava) > 0 for s, st in place.stages.items()}
    masks = {s: np.asarray(st.mask) > 0 for s, st in place.stages.items()}
    mast = np.asarray(place.props["mast_fallen"].walk) > 0
    ground = np.asarray(place.mask) > 0

    def pix(col, row):
        x = ((col * cell + cell // 2) - origin[0]) // scale
        y = ((row * cell + cell // 2) - origin[1]) // scale
        return int(min(max(x, 0), w - 1)), int(min(max(y, 0), h - 1))

    def all_on(m, x, y):
        return all(0 <= x + dx < w and 0 <= y + dy < h and m[y + dy, x + dx] for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)))

    height, lava, shut, mast_cells, mast_gap = [], [], {2: [], 3: []}, [], []
    for row in range(r0, r0 + rows):
        for col in range(c0, c0 + cols):
            x, y = pix(col, row)
            is_open = walk(col, row)
            height.append(int(heights[y, x]) if is_open else 0)
            lava.append(2 if lavas[2][y, x] else 3 if lavas[3][y, x] else 0)
            if is_open and mast[y, x]:
                mast_cells.append([col, row])
                if not all_on(ground, x, y):
                    mast_gap.append([col, row])
                    continue
            for s in (2, 3):
                if is_open and not all_on(masks[s], x, y):
                    shut[s].append([col, row])
    (tcx, tcy), (trx, try_) = throat()
    return {
        "cells": [c0, r0, cols, rows],
        "height": height, "lava": lava, "shut": {str(k): v for k, v in shut.items()}, "mast": mast_cells, "mast_gap": mast_gap,
        "height_zero": HEIGHT_ZERO, "fall_min": FALL_MIN, "push_reach": PUSH_REACH * scale, "lava_damage": LAVA_DAMAGE,
        "throat": {"c": [origin[0] + tcx * scale, origin[1] + tcy * scale], "r": [trx * scale, try_ * scale]},
        "bell_path": [[origin[0] + x * scale, origin[1] + y * scale] for x, y in BELL_PATH],
    }


def _preview(place, out, name, scale=2):
    view = place.img.convert("RGB").copy()
    red = Image.new("RGB", view.size, (20, 40, 120))
    view = Image.composite(view, Image.blend(view, red, 0.6), place.mask)
    vd = ImageDraw.Draw(view)
    for key, (x, y) in place.points.items():
        vd.ellipse((x - 1, y - 1, x + 1, y + 1), fill=(0, 255, 0))
    big = view.resize((view.width * scale, view.height * scale), Image.NEAREST)
    bd = ImageDraw.Draw(big)
    for key, (x, y) in place.points.items():
        bd.text((x * scale + 4, y * scale - 6), key, fill=(255, 255, 255))
    big.save(f"{out}/{name}.png")


def main(out):
    every = places()
    ter = every["ky_summit"]
    print("ky_summit", ter.img.size, "ky_summit_robing", every["ky_summit_robing"].img.size)
    _preview(ter, out, "summit_terrace")
    _preview(every["ky_summit_robing"], out, "summit_robing", 3)
    for stage, st in ter.stages.items():
        view = ter.img.copy()
        view.alpha_composite(st.overlay)
        m = Image.composite(Image.new("RGB", view.size, (0, 0, 0)), Image.new("RGB", view.size, (255, 0, 0)), st.mask)
        tint = Image.blend(view.convert("RGB"), m, 0.25)
        td = ImageDraw.Draw(tint)
        for key, (x, y) in ter.points.items():
            td.ellipse((x - 1, y - 1, x + 1, y + 1), fill=(0, 255, 0))
            td.text((x + 3, y - 5), key[3:], fill=(255, 255, 255))
        both = Image.new("RGB", (view.width * 2 + 8, view.height))
        both.paste(view.convert("RGB"), (0, 0))
        both.paste(tint, (view.width + 8, 0))
        both.resize((both.width * 2, both.height * 2), Image.NEAREST).save(f"{out}/summit_stage{stage}.png")
    sheet = Image.new("RGBA", (360, 120), (40, 34, 58, 255))
    x = 8
    for name, prop in ter.props.items():
        sheet.alpha_composite(prop.img, (x, 8))
        ImageDraw.Draw(sheet).text((x, 100), name[:8], fill=(255, 240, 210))
        x += prop.img.width + 10
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(f"{out}/summit_props.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "/tmp/check")
