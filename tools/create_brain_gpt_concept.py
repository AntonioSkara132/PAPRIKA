#!/usr/bin/env python3
"""The Brain. Draw at game resolution; all coordinates are whole pixels."""

from math import atan2, cos, hypot, pi, sin, tau
from pathlib import Path

from PIL import Image, ImageColor, ImageDraw

OUT = Path(__file__).resolve().parents[1] / 'art/concepts'
W, H = 560, 330

# game_palette.txt, embedded so the generator also works outside the art cache.
PALETTE = tuple(ImageColor.getrgb('#' + s) for s in '''
1c1730 2c345c 465284 1e2240 f6c840 b28022 fffade f6f4ec
3a5460 7a5a56 423840 963e30 221c28 684e4e 4a4048 986c64
2e8464 704f4a 77574f 221c26 c8a292 8e625c 565052 422c2e
5c3e3c 694844 164838 543626 604c50 287a5c 54484c a2766c
6d4d48 845a54 646874 61423e 422c2b 442d2c 368e6c 247056
821a20 545862 80848c 7a4842 6e403c 664642 ba5a42 3c3238
584042 362e40 76544e eee6da 966846 969aa6 682822 7a5034
464250 b04234 9e342c 8a5e3e 9c928a 6e4c47 8e847e 5f403c
'''.split())
INK, NAVY, BLUE, DEEP, GOLD, OCHRE, LIGHT, CREAM = PALETTE[:8]
PIT, BLACK, PLUM, GRAPHITE = PALETTE[12], PALETTE[19], PALETTE[49], PALETTE[56]
SLATE, GREY, STEEL, SILVER = PALETTE[41], PALETTE[34], PALETTE[42], PALETTE[53]
BROWN, BRONZE, COPPER, RUST = PALETTE[27], PALETTE[55], PALETTE[52], PALETTE[11]
RED, VERMILION, ORANGE = PALETTE[40], PALETTE[57], PALETTE[46]
TEAL, GREEN, SAND, IVORY = PALETTE[8], PALETTE[16], PALETTE[20], PALETTE[51]

im = Image.new('RGB', (W, H), PIT)
d = ImageDraw.Draw(im)


def box(x, y, u, v, color, edge=None):
    d.rectangle((x, y, u, v), color, edge)


def line(points, color, width=1):
    d.line(points, color, width, joint='curve')


def oval(x, y, rx, ry, color, edge=None):
    d.ellipse((x-rx, y-ry, x+rx, y+ry), color, edge)


def shift(points, dx=0, dy=0):
    return [(x+dx, y+dy) for x, y in points]


def polar(x, y, r, a):
    return round(x+r*cos(a)), round(y+r*sin(a))


def cabinet(x, y, w, depth, height, top, front):
    """The back edge of the lid is at y; the foot is at y + depth + height."""
    box(x, y, x+w, y+depth+height, front, INK)
    box(x, y, x+w, y+depth, top, INK)


def hose(points, r, base, rim, clips=()):
    # Stamped pixel discs keep the outline continuous at tight bends.
    path = []
    for i in range(0, len(points)-1, 3):
        curve = points[i:i+4]
        steps = 2 * sum(round(hypot(a-x, b-y)) for (a,b), (x,y) in zip(curve, curve[1:]))
        for n in range(steps+1):
            t = n/steps
            s = 1-t
            weights = (s**3, 3*s*s*t, 3*s*t*t, t**3)
            pt = tuple(round(sum(k*v for k,v in zip(weights, axis))) for axis in zip(*curve))
            if not path or path[-1] != pt:
                path.append(pt)
    for rad, dy, c in [(r+1, 0, INK), (r, 0, rim), (r-1, 1, base)]:
        for x,y in path:
            oval(x, y+dy, rad, rad, c)
    for t in clips:
        i = round(t*len(path))
        x,y = path[i]
        a = atan2(path[i+3][1]-path[i-3][1], path[i+3][0]-path[i-3][0])
        for w, c in [(3, INK), (2, COPPER)]:
            d.polygon([polar(*polar(x,y,s*w,a), r+w-1, a+b*pi/2)
                       for s,b in [(-1,-1),(1,-1),(1,1),(-1,1)]], c)


def cylinder(x, y, r, depth, height, top, front):
    # Orthographic projection: sides drop vertically from the ellipse above.
    oval(x, y+height, r, depth, front, INK)
    box(x-r, y, x+r, y+height, INK)
    box(x-r+1, y, x+r-1, y+height, front)
    oval(x, y, r, depth, top, INK)


def cog(x, y, r, teeth, brass=True, phase=0):
    face, side, dark = (COPPER, BRONZE, BROWN) if brass else (GREY, GRAPHITE, PLUM)
    # Fluted drive housing below the gear.
    h = r//2
    cylinder(x, y+6, r-9, h-5, 37, GRAPHITE, PLUM)
    for a in range(-r+13, r-10, 10):
        b = y+6+round((h-5)*(1-(a/(r-9))**2)**.5)
        box(x+a, b, x+a+4, b+35, GRAPHITE, INK)
    # Project teeth, hub and spoke cutouts into the same horizontal plane.
    def p(rad, a):
        return round(x+rad*cos(a)), round(y+.56*rad*sin(a))
    step = tau/teeth
    outline = [p(rad, phase+(i+t)*step) for i in range(teeth)
               for rad,t in [(r-7,-.5),(r-7,-.26),(r,-.2),(r,.2),(r-7,.26)]]
    # Paint the exposed vertical facets back to front. Repeating the top
    # outline down the entire shaft would turn the tooth faces solid black.
    edges = list(zip(outline, outline[1:] + outline[:1]))
    for (a,b),(u,v) in sorted(edges, key=lambda e: e[0][1]+e[1][1]):
        if a > u:
            d.polygon([(a,b),(u,v),(u,v+9),(a,b+9)], side, INK)
    d.polygon(outline, face, INK)
    # Six windows expose the dark inner race. The axle sits proud of the rim.
    for i in range(6):
        a = phase+i*pi/3
        window = [p(r-12, a+.14+j*.13) for j in range(7)]
        window += [p(r*.37, a+.77), p(r*.37, a+.27)]
        d.polygon(window, dark, INK)
        line(window[:7], INK, 2)
    cylinder(x, y-5, r//4, r//8, 5, face, side)
    oval(x, y-5, r//9, max(2,r//16), INK)


def pistons(x, y, strokes):
    """Each pump has a fixed barrel and a piston extended a different distance."""
    for i, stroke in enumerate(strokes):
        a = x+24*i
        cylinder(a, y, 11, 5, 36, GREY, GRAPHITE)
        box(a-7, y+6, a-5, y+35, SLATE)
        for offset in (10, 26):
            cabinet(a-10, y+offset, 20, 2, 4, SLATE, PLUM)
        box(a-4, y+16, a+4, y+20, INK)
        box(a-2, y+17, a+2, y+18, ORANGE if stroke > 16 else RED)
        cylinder(a, y-stroke, 5, 2, stroke, SILVER, STEEL)
        box(a-3, y-stroke+1, a-2, y, IVORY)
        cylinder(a, y-stroke-5, 10, 5, 7, COPPER, BRONZE)
        oval(a, y-stroke-5, 5, 2, BRONZE)


def logic(x, y, n, word):
    """A bank of repeaters, with a red return bus and front indicator lamps."""
    cabinet(x, y, 20*n+5, 21, 17, PLUM, DEEP)
    for i in range(n):
        a = x+3+20*i
        on = word[i] == '1'
        c = VERMILION if on else RED
        line([(a-2,y+5),(a+5,y+5),(a+5,y+16),(a+15,y+16),
              (a+15,y+5),(a+20,y+5)], c, 2)
        cabinet(a+1, y+6, 9, 5, 3, SLATE, GRAPHITE)
        for b in (a+3, a+8):
            line([(b,y+3),(b,y+9)], INK, 2)
            box(b-1, y+2, b+2, y+5, ORANGE if on else RED, INK)
        box(a+1, y+24, a+16, y+35, PLUM, INK)
        for k in (3,10):
            box(a+k, y+27, a+k+4, y+31, OCHRE if on else BROWN, INK)
            if on:
                box(a+k+1, y+28, a+k+2, y+29, GOLD)


def machine():
    # Low, unlit runs of cable duct, seen between the larger machines.
    for x in range(-12, W, 48):
        box(x, 0, x+27, H, PLUM, INK)
        for k in (5, 13, 21):
            box(x+k, 0, x+k+2, H, INK)
    for y in range(12, H, 64):
        box(0, y, W, y+8, GRAPHITE, INK)
        line([(0,y+3),(W,y+3)], RED, 2)
    for x,y in [(-6,82), (99,10), (437,61), (15,213), (325,268), (200,302)]:
        logic(x, y, 7, '1011001')
    cable = [(PLUM,GRAPHITE), (RED,RUST), (DEEP,TEAL), (BROWN,BRONZE)]
    for i, colors in enumerate(cable):
        hose([(163+i*10,-15),(120+i*15,65),(120+i*12,68),(244,114+i*10)],4,*colors,[.4])
        hose([(573,204+i*11),(489,208+i*9),(465,252+i*14),(383,213+i*9)],4,*colors,[.58])
    cog(115, 3, 34, 12, False, .1)
    cog(41, 32, 54, 18, True, .07)
    cog(536, 9, 45, 16, False)
    pistons(390, 48, [18,31,12,24])
    cog(13, 280, 46, 16, False, .19)
    cog(399, 319, 34, 12, False, .15)
    cog(486, 282, 64, 20, True, .31)
    pistons(132, 304, [26,10,20,30])
    # The looms cross the lower housings, but run behind the control wall.
    for i, colors in enumerate(cable[:3]):
        hose([(-20,51+i*11),(55,50+i*10),(26,112+i*10),(112,69+i*11),
              (145,53+i*11),(188,50+i*11),(221,59+i*11)],4,*colors,[.3,.67])
        hose([(342,45+i*11),(396,80+i*11),(505,94+i*10),(510+i*11,43),
              (513+i*11,13),(545+i*11,28),(587,-8+i*12)],4,*colors,[.28,.68])
        hose([(-15,317+i*10),(91,334+i*10),(37,225+i*11),(145,221+i*11)],4,*colors,[.36,.74])
        hose([(247+i*12,227),(183+i*12,314),(324+i*11,276),(292+i*11,350)],5,*colors,[.42])
        hose([(471+i*11,351),(480+i*12,310),(514+i*12,343),(582,277+i*10)],4,*colors)
    hose([(73,347),(94,259),(117,284),(118,186)],3,BROWN,COPPER,[.42])
    hose([(344,236),(355,300),(245,364),(217,241)],3,PLUM,SLATE,[.57])
    hose([(363,239),(380,297),(236,384),(210,245)],2,RED,RUST)
    pistons(51, 153, [14,26,18])
    for i, colors in enumerate(cable[:3]):
        hose([(-16,105+i*12),(43,112+i*12),(2,181+i*11),(61,177+i*11),
              (98,174+i*11),(89,216+i*10),(133,205+i*10)],4,*colors,[.35,.72])
    logic(-13, 205, 5, '01101')
    logic(446, 88, 6, '100101')


# Separate floor and upright faces. The catwalks pass through breaks in the rail.
# The platform's edges (the user asked for a bigger platform, 2026-12-20): left,
# right, top, bottom, and the cut of its corners.
PL, PR, PT, PB, CUT = 72, 488, 84, 278, 24
RIM = [(258,H+12),(258,PB),(PL+CUT,PB),(PL,PB-CUT),(PL,PT+CUT),(PL+CUT,PT),
       (PR-CUT,PT),(PR,PT+CUT),(PR,151),(553,151),(553,194),(PR,194),
       (PR,PB-CUT),(PR-CUT,PB),(302,PB),(302,H+12)]


def deck():
    for (x,y),(u,v) in zip(RIM,RIM[1:]):
        if x > u:
            d.polygon([(x,y),(u,v),(u,v+18),(x,y+18)],DEEP,INK)
            line([(x,y+11),(u,v+11)],OCHRE)
    for x,u,y in [(PL+CUT,258,PB),(302,PR-CUT-1,PB),(PR,553,194)]:
        box(x, y+2, u, y+14, NAVY, INK)
        box(x, y+11, u, y+12, OCHRE)
        for a in range(x+4,u-5,16):
            d.point((a,y+6), BLUE)
            d.point((a+5,y+6), BLUE)
    d.polygon(RIM, NAVY, INK)
    # Fine repeat of the Republic ship's brass floor tacks.
    for y in range(PT+7,PB-1,12):
        for x in range(PL+6,PR,12):
            if abs(x-280)+abs(y+4-(PT+PB)//2) <= (PR-PL)//2+CUT+30:
                d.point((x,y), GOLD)
                d.point((x+4,y+4), BLUE)
                d.point((x-4,y+4), BLUE)
                d.point((x,y+8), BLUE)
    for x,y,u,v in [(258,PB,302,H),(PR,151,553,194)]:
        box(x,y,u,v,IVORY)
        for j in range(y+5,v-1,8):
            for i in range(x+10 if v == H else x+4,u,12):
                d.point((i,j),SAND)
    for x in (261,299):
        line([(x,PB),(x,H)],OCHRE)
    for y in (154,191):
        line([(PR,y),(553,y)],OCHRE)
    # Gold compass inlay on the foreshortened floor.
    x,y = 280,(PT+PB)//2+8
    oval(x,y,40,28,None,OCHRE)
    for k in range(8):
        a = k*pi/4
        line([(x+round(10*cos(a)),y+round(7*sin(a))),
              (x+round(40*cos(a)),y+round(28*sin(a)))], OCHRE)
    oval(x,y,10,7,NAVY,OCHRE)
    d.polygon([(x,y-6),(x+3,y),(x,y+6),(x-3,y)], GOLD)


def rails():
    for (x,y),(u,v) in zip(RIM,RIM[1:]):
        n = max(1,round(hypot(u-x,v-y)/32))
        for k in range(n+1):
            a,b = round(x+(u-x)*k/n),round(y+(v-y)*k/n)
            box(a-1,b-9,a+1,b,OCHRE,INK)
    line(RIM, OCHRE)
    line(shift(RIM,dy=-9), INK, 4)
    line(shift(RIM,dy=-9), OCHRE, 2)
    line(shift(RIM,dy=-10), GOLD)
    # Seen end-on, the south rail needs visible post caps along each side.
    for x in (258,302):
        for y in range(PB-9,H,32):
            box(x-2,y-2,x+2,y+5,OCHRE,INK)
            box(x-1,y-1,x+1,y+1,GOLD)
    for x,y in [(PL+CUT,PT),(PR-CUT,PT),(PL+CUT,PB),(PR-CUT,PB)]:
        cabinet(x-4,y-8,8,2,7,GREY,DEEP)
        oval(x,y-12,7,7,OCHRE,INK)
        oval(x,y-13,5,5,GOLD)
        box(x-2,y-15,x,y-13,LIGHT)


def exits():
    # Stairs rise away from the party. Each tread has a dark riser.
    cabinet(496,99,57,13,39,IVORY,DEEP)
    for y in range(111,157,7):
        cabinet(499,y,51,4,3,SILVER,SLATE)
    for x in (496,549):
        box(x,105,x+4,162,OCHRE,INK)
        box(x+1,106,x+2,158,GOLD)
    for x in (496,550):
        box(x-2,157,x+5,164,NAVY,INK)
        box(x-1,157,x+4,159,GOLD)


def grating(x,y):
    cabinet(x-17,y-10,34,19,3,STEEL,SLATE)
    box(x-14,y-7,x+14,y+6,INK)
    for a in range(x-12,x+14,3):
        box(a,y-6,a+1,y+5,SLATE)
    line([(x-14,y),(x+14,y)],GREY)
    for b in (y-9,y+7):
        box(x-13,b,x+13,b+1,INK)
        for a in range(x-12,x+12,5):
            line([(a,b+1),(a+2,b)],OCHRE,2)


def steam(x,y):
    # Opaque, stepped flecks like the tiny splashes around the pumps.
    for dx,h in [(-7,12),(0,20),(7,15)]:
        a = x+dx
        line([(a,y),(a,y-4),(a+2,y-7),(a+2,y-h+3),(a,y-h)],SILVER,2)
        line([(a,y-3),(a,y-5),(a+2,y-8)],IVORY)
        box(a-1,y-h-5,a,y-h-4,SILVER)


def controls():
    # A wall of individual lamp blocks, not a CRT. The outer relays feed a
    # central eye, with four square terminals corresponding to the steam valves.
    cabinet(183,5,194,7,76,BLUE,DEEP)
    box(185,13,375,85,OCHRE,INK)
    box(187,15,373,84,NAVY,INK)
    lamps = [
        '011000000000000000000110',
        '011110000011110000011110',
        '000001001100001100100000',
        '000000110011110011000000',
        '111111000011110000111111',
        '000000110011110011000000',
        '000001001100001100100000',
        '011110000011110000011110',
        '011000000000000000000110',
    ]
    for j,row in enumerate(lamps):
        for i,v in enumerate(row):
            x,y = 196+i*7,16+j*7
            box(x,y,x+7,y+7,OCHRE if v=='1' else GRAPHITE,INK)
            if v=='1':
                box(x+1,y+1,x+5,y+5,GOLD)
    # Two long banks of switches. A thrown handle leans towards the operator.
    for row,settings in enumerate(('1101001001110101','0011101010010110')):
        y = 82+row*15
        cabinet(188,y,184,14,7,GREY,DEEP)
        for i,v in enumerate(settings):
            x = 198+11*i
            box(x-3,y+3,x+3,y+10,GRAPHITE,INK)
            up = v=='1'
            a,b = (x-2,y+2) if up else (x+2,y+11)
            line([(x,y+8 if up else y+5),(a,b)],INK,3)
            line([(x,y+8 if up else y+5),(a,b)],IVORY)
            box(a-2,b-2,a+2,b+1,ORANGE if up else OCHRE,INK)
    for x in (195,345):
        for i in range(5):
            box(x+i*5,114,x+1+i*5,115,GREEN if i%2 else VERMILION)


def snap_to_palette():
    def closest(rgb):
        return min(PALETTE, key=lambda p: sum((a-b)**2 for a,b in zip(p,rgb)))
    mapping = {rgb: closest(rgb) for _,rgb in im.getcolors(W*H)}
    im.putdata([mapping[im.getpixel((x,y))] for y in range(H) for x in range(W)])
    print(f'{len(im.getcolors())} distinct palette colours')


# The four steam grates on the deck (the Brain's hazards, FlagshipWorld).
GRATES = [(PL+82, PT+52), (PL+82, PB-40), (PR-82, PT+52), (PR-82, PB-40)]


def build():
    """Draws the room (once) and returns it; tools/build_flagship_world.py uses it as the area."""
    machine()
    deck()
    rails()
    exits()
    for x, y in GRATES:
        grating(x, y)
    steam(GRATES[3][0], GRATES[3][1]-2)
    controls()
    snap_to_palette()
    return im


def main():
    build()
    im.save(OUT/'brain_gpt_concept.png')
    im.resize((2*W,2*H),Image.Resampling.NEAREST).save(OUT/'brain_gpt_concept_x2.png')


if __name__ == '__main__':
    main()
