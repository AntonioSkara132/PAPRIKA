"""Sevina's bridge, at one pixel per game pixel. Run with python3 and Pillow."""
from pathlib import Path

from PIL import Image, ImageDraw


OUT = Path(__file__).resolve().parents[1] / 'art' / 'concepts'
W, H = 560, 340
CX = W // 2
# The game's 64-colour palette, embedded so the drawing doesn't depend on a cache.
PALETTE = tuple(bytes.fromhex(c) for c in '''
1c1730 2c345c 465284 1e2240 f6c840 b28022 fffade f6f4ec
3a5460 7a5a56 423840 963e30 221c28 684e4e 4a4048 986c64
2e8464 704f4a 77574f 221c26 c8a292 8e625c 565052 422c2e
5c3e3c 694844 164838 543626 604c50 287a5c 54484c a2766c
6d4d48 845a54 646874 61423e 422c2b 442d2c 368e6c 247056
821a20 545862 80848c 7a4842 6e403c 664642 ba5a42 3c3238
584042 362e40 76544e eee6da 966846 969aa6 682822 7a5034
464250 b04234 9e342c 8a5e3e 9c928a 6e4c47 8e847e 5f403c
'''.split())
INK, NAVY, BLUE, DEEP, GOLD, BRASS, LIT, WHITE = range(8)
RUST, GREEN, ASH, MINT, ALARM = 11, 16, 22, 38, 58
IRON, WINE, SLATE, STEEL, FIRE, NIGHT = 34, 40, 41, 42, 46, 49
CREAM, COPPER, SILVER, OXBLOOD, SMOKE, RED = 51, 52, 53, 54, 56, 57

# Paint in opaque palette indices. All coordinates, including line ends, are inclusive.
art = Image.new('P', (W, H), INK)
art.putpalette(b''.join(PALETTE))
d = ImageDraw.Draw(art)


def box(x, y, r, b, c, edge=None):
    d.rectangle((x, y, r, b), c, edge)


def line(c, *points):
    d.line(points, c)


def poly(c, pts, edge=None):
    d.polygon(pts, c, edge)


def oval(x, y, rx, ry, c, edge=None):
    d.ellipse((x-rx, y-ry, x+rx, y+ry), c, edge)


def pair(half):
    """Return a symmetric outline, from a left-hand edge walked top to bottom."""
    return half + [(W-x, y) for x, y in reversed(half)]


def sprite(x, y, rows, key, flip=False):
    for j, row in enumerate(rows):
        for i, pixel in enumerate(row[::-1] if flip else row):
            if pixel != '.':
                d.point((x+i, y+j), key[pixel])


def spark(x, y, c=LIT):
    box(x-1, y, x+1, y, SILVER)
    box(x, y-2, x, y+2, SILVER)
    d.point((x, y), c)


def phoenix():
    # The ash-grey limb, a belt of volcanic islands, and ribbons of lit cloud.
    oval(246, 139, 113, 113, FIRE, COPPER)
    oval(246, 141, 113, 113, SILVER, LIT)
    oval(246, 144, 113, 113, IRON)
    poly(SMOKE, [(148,89),(168,69),(194,62),(201,57),(220,55),(225,51),
                 (245,52),(266,44),(277,44),(287,40),(296,43),(307,48),
                 (321,64),(336,81),(332,90)])
    poly(NIGHT, [(195,80),(209,71),(236,69),(247,62),(273,61),(291,52),
                 (304,51),(317,60),(336,82)])
    for pts in [
        [(166,76),(181,65),(189,66),(199,61),(213,61),(220,57),(229,58),(248,53)],
        [(190,74),(203,71),(206,66),(213,61)],
        [(233,75),(249,66),(262,67),(278,61),(290,61),(298,57),(311,58),(324,68)],
        [(287,61),(300,66),(299,70),(319,77)],
        [(270,48),(280,49),(291,46),(298,48)]
    ]:
        d.line(pts, RED, 3)
        line(FIRE, *pts)
    line(GOLD,(188,66),(199,61),(207,61))
    line(GOLD,(248,66),(258,67),(262,67),(272,63))
    line(GOLD,(301,57),(311,58),(319,64))
    for x, y, n in [(183,65,4),(211,61,4),(222,57,3),(261,67,3),(282,61,5),
                    (297,58,4),(302,71,2),(314,61,2),(285,48,2)]:
        box(x, y, x+n, y, GOLD)
    for c, pts in [
        (SILVER, [(188,48),(203,42),(213,42),(223,39),(256,38),(265,39),(230,41),(213,45)]),
        (SILVER, [(174,61),(189,53),(203,52),(213,49),(233,48),(221,51),(203,54),(198,57)]),
        (STEEL, [(247,44),(259,41),(277,40),(284,42),(265,42),(258,44)]),
        (IRON, [(215,70),(224,66),(240,61),(253,61),(239,64),(235,67)]),
        (ASH, [(275,75),(291,71),(309,74),(294,74),(286,76)])
    ]:
        poly(c, pts)
    box(211, 38, 222, 38, CREAM)
    box(205, 40, 213, 40, CREAM)
    box(231, 35, 249, 35, SILVER)
    box(235, 47, 244, 47, STEEL)
    box(182, 59, 191, 59, CREAM)


FLEET = {'#': INK, 'k': NIGHT, 's': IRON, 'r': RUST, 'b': OXBLOOD, 'o': FIRE,
         'g': GOLD, 'w': LIT, 'a': SILVER}


def escort(x, y, flip=False):
    sprite(x, y, [
        '.....ssss..............',
        '....#kkkk########......',
        'gw#a#kkrrrrrrrrrk##....',
        '...#kkkroogrrbrrkkk##..',
        '...#kkkbbbbbbbbbbbbbb##',
        'gw#a#kkkrrrrrrrkk##....',
        '....##kkkkkkk####......',
        '......#####............'], FLEET, flip)


def cruiser(x, y, flip=False):
    sprite(x, y, [
        '....................s...........................',
        '..............s.....a............s..............',
        '............kkskkkkka............s..............',
        '...........#krrrrrrrrk##.....####s#.............',
        '...........#kbbrrrrrowg#....#rrrrrr#............',
        '.....#sssssskkkbbbbbbbb######bbbbbb#............',
        '.....#kkkkk#oooooooooooooooooooooooass..........',
        '..###akkkkk#rrrrrrrrrrrrrrrrrrrrrrrrkk##........',
        'ggw#aakkkkk#rraarrrraarrrraarrrraarrkkkk##......',
        '..###akkkkk#bbbbbbbbbbbbbbbbbbbbbbbbkkkkkk##....',
        '.....#kkkkk#rrrrrrrrrrrrrrrrrrrrrrrrkkkkkkkk##..',
        'ggwwaakkkkk#rrrrroooorrrroooorrrrrrrkkkkkkkkkka#',
        '...##akkkkk#bbbbbbbbbbbbbbbbbbbbbbbbkkkkkk##....',
        '.....#kkkkk#bkkkbbbbbbbbbbbbbbbbbbbbkkk###......',
        '.....######k#kkkkkkkkskkkkkkskkkkkk####.........',
        '............#########s######s######.............'], FLEET, flip)


def burst(x, y, small=False):
    rows = [
        '.....g...', '..r..g.r.', '...rogo..', '.rogwgoor',
        '..rgwgo..', '.rorogr..', '...r..or.', '.......r.'] if small else [
        '..............g....', '.............g.....', '..o......rr..g.....',
        '...go...roorg..r...', '....og.rrogg...o...', '....rogoogggroo....',
        '..rroogggwwgogo....', '...oogggwwwgggggggo', 'gggggwwwwwgggoo....',
        '...rogggwwwgoorr...', '..roorggggggooo....', '....roggoogorggo...',
        '....ogoorroo..ro...', '...go..r..ro....o..', '..o........r.......']
    sprite(x-len(rows[0])//2, y-len(rows)//2, rows, FLEET)


def battle():
    for x, y in [(53,77),(64,64),(76,69),(101,50),(123,42),(134,65),(147,83),
                 (157,39),(183,32),(191,41),(228,21),(275,19),(309,30),(326,39),
                 (337,26),(354,62),(367,50),(368,30),(380,75),(397,41),(417,36),
                 (421,68),(441,53),(459,47),(482,68),(502,80),(510,93)]:
        d.point((x,y), SILVER)
        d.point((x+4,y-2), BLUE)
    for x, y in [(97,83),(164,48),(320,22),(391,65),(473,62)]:
        spark(x,y)
    phoenix()
    cruiser(81, 55)
    escort(152, 31)
    escort(91, 77)
    escort(388, 42, True)
    escort(452, 79, True)
    cruiser(358, 54, True)
    for x,y in [(60,87),(131,78),(175,49),(365,73),(382,32),(437,82),(493,84),(503,73)]:
        d.point((x,y),WHITE)
    line(FIRE,(70,63),(81,63))
    line(GOLD,(75,63),(81,63))
    line(FIRE,(404,65),(416,65))
    line(GOLD,(404,65),(411,65))
    for a,b in [((128,45),(149,49)),((144,62),(158,61)),((381,39),(359,41)),
                ((418,77),(442,72)),((331,55),(312,51)),((176,38),(183,45))]:
        line(FIRE, a, b)
        d.point(b, LIT)
    burst(155,57)
    burst(188,40,True)
    burst(447,70)
    burst(372,41,True)


def carpet():
    # A continuous navy runner with ivory side galleries.
    outside = pair([(123,66),(17,119),(17,280),(79,316)])
    poly(CREAM, outside, GOLD)
    for y in range(98,316):
        for x in range(18+(y*3)%11,543,11):
            if art.getpixel((x,y)) == CREAM:
                d.point((x,y), WHITE)
    edge = [(118,85),(99,108),(99,144),(74,159),(74,222),
            (125,249),(125,291),(159,311)]
    poly(DEEP, pair([(x-4,y+3) for x,y in edge]), INK)
    poly(NAVY, pair(edge), GOLD)
    # The Kizaru's six-pixel repeat, with a much smaller blue check behind each dot.
    for y in range(95,309,6):
        for x in range(76,485,6):
            if art.getpixel((x,y)) == NAVY:
                d.point((x,y), BRASS)
            if art.getpixel((x+3,y+3)) == NAVY:
                box(x+2,y+2,x+3,y+3,BLUE)
    poly(None, pair(edge), GOLD)
    for s in (-1,1):
        line(BLUE, *((CX+s*(CX-x-4),y-2) for x,y in edge))
    compass(280, 215)


def compass(x,y):
    # A foreshortened version of the Kizaru wheel. Its north point is a spear.
    oval(x,y,59,43,NAVY,BRASS)
    for s in (-1,1):
        for t in (-1,1):
            line(BRASS, (x+s*7,y+t*5),(x+s*29,y+t*21))
            line(BRASS, (x+s*39,y+t*28),(x+s*44,y+t*32))
        line(BRASS,(x+s*45,y),(x+s*66,y))
        for i in range(3):
            end = x+s*(43-i*7)
            poly(BRASS,[(x+s*9,y+5*i-5),(end,y+5*i-9),
                        (end-s*5,y+5*i-6),(x+s*9,y+5*i-3)])
            line(GOLD, (end-s*10,y+5*i-8),(end-s*2,y+5*i-9))
        poly(BRASS, [(x,y+s*51),(x-5,y+s*36),(x,y+s*39),(x+5,y+s*36)])
        line(BRASS, (x,y+s*8),(x,y+s*40))
        line(GOLD, (x,y+s*50),(x-3,y+s*40))
    oval(x,y,13,10,NAVY,BRASS)
    poly(BRASS, [(x,y-16),(x-5,y),(x,y+16),(x+5,y)])
    poly(GOLD, [(x,y-15),(x-4,y),(x,y+3)])
    for s in (-1,1):
        # Two ranks of smaller lances inlaid either side of the wheel.
        for i in range(3):
            u = x+s*(111+i*9)
            v = y-32+i*5
            box(u-2,v,u+2,v+53,NAVY)
            box(u-4,v+3,u+4,v+9,NAVY)
            box(u,v+5,u,v+53,BRASS)
            poly(BRASS, [(u,v),(u-3,v+8),(u,v+6),(u+3,v+8)])
            line(GOLD, (u,v+1),(u-2,v+6))
            box(u-1,v+10,u+1,v+10,BRASS)
            box(u-1,v+49,u+1,v+49,BRASS)


def lamp(x,y):
    oval(x,y+3,7,5,DEEP,INK)
    oval(x,y,7,6,BRASS,INK)
    oval(x,y-1,5,4,GOLD)
    oval(x,y-2,3,2,LIT)


def hull():
    edge = [(122,53),(5,112),(5,286),(76,327)]
    poly(DEEP, pair([(x,y+8) for x,y in edge]), BRASS)
    poly(NAVY, pair(edge), GOLD)
    poly(DEEP, pair([(x+5,y-4) for x,y in edge]), BLUE)
    carpet()


def bow():
    # Wrap the window, rails and the front face of the sill around one curve.
    battle()
    sky = art.copy()
    box(0,0,W-1,H-1,INK)
    hull()
    glass = Image.new('1', (W,H))
    panes = ImageDraw.Draw(glass)

    def rise(x):
        return round(49*(abs(x-CX)/246)**2.5)

    for x in range(W):
        h = rise(x)
        if x < 34 or x > 526:
            box(x,0,x,111+abs(x-280)//13,INK)
            continue
        panes.line((x,h+17,x,h+78), 1)
        for y0,y1,c in [(0,0,GOLD),(1,5,NAVY),(6,7,BLUE),(8,9,DEEP),
                        (10,10,BRASS),(11,11,GOLD),(12,13,DEEP),
                        (76,77,BRASS),(78,78,GOLD),(79,83,BLUE),(84,91,DEEP),
                        (92,92,BRASS),(93,95,INK)]:
            box(x,h+y0+3,x,h+y1+3,c)
        box(x,0,x,h+2,INK)
    art.paste(sky,(0,0),glass)
    for s in (-1,1):
        for dx in (74, 148, 212, 247):
            a = CX+s*dx
            b = a-s*(dx//15)
            y = rise(a)+11
            z = rise(b)+84
            for i,c in enumerate([INK,BRASS,DEEP,NAVY,BLUE,INK]):
                line(c,(a+i-3,y),(b+i-3,z))
        def side(points):
            return [(CX+s*(CX-x),y) for x,y in points]
        poly(DEEP,side([(5,114),(5,85),(33,50),(49,66),(49,125),(17,143),(17,169),(5,169)]),INK)
        poly(NAVY,side([(5,85),(33,50),(40,55),(18,87),(18,120),(5,128)]),GOLD)
        poly(BLUE,side([(19,87),(39,59),(41,60),(36,109),(19,119)]),INK)
        line(GOLD,*side([(5,116),(5,177)]))
        # Recessed strip in the tall corner stanchion.
        poly(DEEP,side([(23,87),(34,72),(34,92),(23,98)]),INK)
        line(BRASS,*side([(26,93),(26,88),(32,80)]))
        line(GOLD,*side([(27,92),(27,88),(32,81)]))
        for dx in (102,179):
            x = CX+s*dx
            lamp(x, rise(x)+86)


def dais():
    # Cut corners expose the vertical fascia either side of the central stairs.
    edge = [(211,85),(196,94),(196,111),(221,126)]
    for dy,c,o in [(18,DEEP,DEEP),(15,DEEP,INK),(12,NAVY,INK),(7,DEEP,BRASS),(2,BRASS,INK),(0,CREAM,GOLD)]:
        poly(c, pair([(x,y+dy) for x,y in edge]), o)
    poly(BLUE,pair([(257,86),(248,98),(248,117),(257,125)]),BRASS)
    for s in (-1,1):
        x = CX+s*48
        box(x-8,130,x+8,135,NAVY,INK)
        box(x-5,132,x+5,132,GOLD)
        def wing(points):
            return [(CX+s*u, v) for u,v in points]
        line(BRASS,*wing([(39,88),(66,88),(79,96),(79,109),(57,122),(38,122)]))
        # Short gold standards flanking the fleet table.
        u = CX+s*43
        oval(u,101,8,4,SLATE,INK)
        oval(u,99,7,3,BRASS,INK)
        box(u-1,67,u+1,99,BRASS,INK)
        poly(NAVY,[(u-8,72),(u+8,72),(u+8,92),(u,87),(u-8,92)],INK)
        line(GOLD,(u-6,88),(u,84),(u+6,88))
        poly(GOLD,[(u,74),(u-3,79),(u,84),(u+3,79)])
        box(u-10,70,u+10,72,GOLD,INK)
        poly(GOLD,[(u,62),(u-3,67),(u,71),(u+3,67)],INK)
        lamp(CX+s*65,106)
    for i in range(4):
        x, y = 257-2*i, 124+i*5
        box(x-2,y,W-x+2,y+5,DEEP,INK)
        box(x,y,W-x,y+2,CREAM)
        box(x+1,y,W-x-1,y,WHITE)
        box(x-1,y,x+1,y+3,GOLD)
        box(W-x-1,y,W-x+1,y+3,GOLD)
    command_post()


def command_post():
    # Set the pedestal toward the glass, leaving standing room on the near side.
    poly(DEEP, pair([(260,97),(256,102),(261,106)]))
    box(261,98,299,103,NAVY,INK)
    box(265,89,295,100,DEEP,INK)
    for x in (267,291):
        box(x,93,x+2,99,BRASS)
        box(x,94,x,98,GOLD)
    poly(GOLD,[(280,93),(283,96),(280,99),(277,96)])
    for s in (-1,1):
        line(BRASS,(280+s*3,96),(280+s*9,95))

    # Chamfered brass lip and recessed, upward-facing tactical glass.
    rim = [(257,72),(252,77),(252,86),(257,91)]
    poly(BRASS,pair([(x,y+4) for x,y in rim]),INK)
    poly(GOLD,pair(rim),INK)
    box(258,73,302,73,LIT)
    poly(DEEP,pair([(259,75),(255,78),(255,85),(259,88)]),INK)
    oval(280,81,10,5,None,BLUE)
    line(NAVY,(259,81),(301,81))
    line(NAVY,(280,76),(280,87))
    for x,y,c in [(262,79,FIRE),(268,81,FIRE),(263,84,FIRE),
                  (287,82,MINT),(293,78,MINT),(296,84,MINT)]:
        box(x,y,x+1,y+1,c)
    box(279,80,281,82,GOLD)
    d.point((280,81),LIT)


def controls(x,y,n):
    """Low blocks, each with a sloping work surface and a recessed foot."""
    box(x+1,y+8,x+n-1,y+18,INK)
    box(x,y,x+n,y+15,DEEP,INK)
    box(x+1,y+1,x+n-1,y+1,BLUE)
    box(x+1,y+9,x+n-1,y+9,INK)
    for i in range(x+4,x+n-3,6):
        box(i,y+4,i+2,y+6,(RED,MINT,GOLD,BLUE)[((i-x)//6)%4])
    for i in range(x+6,x+n-6,14):
        box(i,y+11,i+8,y+13,NAVY)


def camera(x,y,side):
    # A tracking camera following one of the opposing escorts.
    box(x-32,y,x+32,y+40,DEEP,INK)
    box(x-31,y+1,x+31,y+4,BLUE)
    box(x-9,y-6,x+9,y+4,NAVY,INK)
    box(x-8,y-5,x+8,y-3,STEEL)
    oval(x,y+1,5,5,SLATE,INK)
    oval(x,y+1,3,3,ALARM,INK)
    box(x-1,y,x,y,FIRE)
    d.point((x-1,y),LIT)
    box(x-30,y+6,x+30,y+37,NAVY,INK)
    box(x-28,y+8,x+28,y+35,DEEP)
    for j in (-1,1):
        for k in (-1,1):
            line(SILVER,(x+j*22,y+21+k*10),(x+j*26,y+21+k*10),(x+j*26,y+21+k*7))
    u,v=x+5*side,y+21-2*side
    sprite(u-10,v-4,[
        '....sssss.............','..#kkkkkkssssss.......','..#kkaaaaaaaaas##.....',
        'ss#kksssssssssakk##...','..#kkkkkkkkkkkkkkkk##.',
        'ss#kksssssssssskk##...','..#kkkkkkkkkkkk##.....','...###########........'],FLEET,side==1)
    oval(u,v,11,10,None,ALARM)
    oval(u,v,10,9,None,FIRE)
    box(u,y+8,u,y+35,FIRE)
    box(x-28,v,x+28,v+1,ALARM)
    box(x-28,v,x+28,v,FIRE)
    for i in (-1,1):
        box(u+10*i,v-2,u+10*i,v+2,RED)
        box(u-2,v+9*i,u+2,v+9*i,RED)
    for i in range(3):
        box(x-side*18-4+i*3,y+30,x-side*18-3+i*3,y+31,RED)
    box(u-1,v-1,u+1,v+1,FIRE)
    box(u,v,u,v,LIT)
    box(x-4,y+38,x+3,y+38,BRASS)
    controls(x-34,y+40,68)
    stool(x,y+57)


def stool(x,y):
    # Padded back, recessed seat and pedestal.
    oval(x,y+11,10,4,SLATE,INK)
    box(x-3,y+6,x+3,y+10,STEEL,INK)
    box(x-9,y-5,x+9,y+6,DEEP,INK)
    box(x-7,y-4,x+7,y-1,BLUE)
    box(x-8,y+1,x+8,y+7,NAVY,INK)
    box(x-7,y+2,x+7,y+2,BRASS)


def rack(x,y):
    box(x-22,y+30,x+24,y+37,SILVER)
    box(x-22,y+6,x+22,y+35,DEEP,INK)
    box(x-21,y+7,x+21,y+9,BLUE)
    for u in range(x-15,x+16,6):
        sprite(u-2,y-2,['..#..','.#g#.','.#w#.','#wgb#','#wgb#','gggbb','#bbb#','..b..','b.b.b'],
               {'#':INK,'g':GOLD,'w':LIT,'b':BRASS})
        box(u-1,y+7,u+1,y+30,INK)
        box(u,y+7,u,y+30,BRASS)
        box(u,y+11,u,y+13,GOLD)
    for v in (y+15,y+29):
        box(x-23,v,x+23,v+5,NAVY,INK)
        box(x-22,v+1,x+22,v+1,BLUE)
        box(x-22,v+2,x+22,v+2,GOLD)
        for a in (x-20,x+20):
            box(a-1,v+2,a+1,v+3,BRASS)


def stripes(x,y,n):
    box(x,y,x+n,y+6,INK)
    for i in range(1,n):
        for j in range(1,6):
            if (i+j)%8 < 4:
                d.point((x+i,y+j),GOLD)


def hatch(x,y):
    box(x-28,y+20,x+33,y+32,SILVER)
    box(x-29,y-23,x+29,y+28,DEEP,INK)
    box(x-28,y-22,x+28,y-16,BLUE)
    box(x-25,y-15,x+25,y+21,SLATE,INK)
    for i in (-1,1):
        u = x+i*28
        box(u-4,y-15,u+4,y+22,NAVY,INK)
        box(u-3,y-14,u+3,y-9,BLUE)
        box(u-3,y-8,u+3,y-8,BRASS)
        box(u-2,y-2,u+2,y+16,DEEP)
        for v in range(y,y+15,3):
            box(u-2,v,u+2,v,IRON)
    oval(x,y+4,23,22,DEEP,INK)
    oval(x,y,23,22,STEEL,INK)
    d.arc((x-22,y-21,x+22,y+21),195,327,SILVER,2)
    oval(x,y,19,18,DEEP,INK)
    oval(x,y+1,16,15,SLATE,INK)
    box(x-1,y-13,x+1,y+15,INK)
    for i in (-1,1):
        for j in (-1,1):
            box(x+i*15-1,y+j*14-1,x+i*15+1,y+j*14+1,INK)
            line(INK,(x+i*5,y+j*5),(x+i*11,y+j*11))
    oval(x,y,8,8,BRASS,INK)
    oval(x,y,5,5,DEEP,GOLD)
    box(x-7,y-1,x+7,y+1,GOLD,INK)
    stripes(x-24,y+22,48)
    box(x-10,y-29,x+10,y-21,DEEP,INK)
    box(x-8,y-28,x+8,y-22,GREEN)
    box(x-7,y-27,x+7,y-23,MINT)
    box(x-5,y-26,x+5,y-25,LIT)
    for i in (-1,1):
        box(x+18*i-3,y-20,x+18*i+3,y-20,BRASS)


def breach():
    # The port blast door has been driven inwards. Sheared leaves, two hot cuts.
    box(0,177,20,240,INK)
    box(0,186,29,229,SLATE)
    for x in range(0,27,5):
        box(x,188,x+2,228,IRON)
    for y in (174,229):
        box(0,y,28,y+11,DEEP,INK)
        box(0,y+1,27,y+4,BLUE)
        box(0,y+6,27,y+6,GOLD)
    poly(SLATE,[(19,174),(22,199),(29,194),(33,202),(35,189),(45,194),(36,178)],INK)
    poly(STEEL,[(19,174),(36,178),(45,194),(39,190),(33,182),(20,179)],INK)
    poly(SLATE,[(18,229),(25,215),(29,221),(34,212),(35,221),(46,217),(39,234),(27,237)],INK)
    line(FIRE,(23,198),(29,193),(33,200),(35,188))
    line(FIRE,(25,215),(29,221),(34,213))
    line(INK,(22,184),(35,186),(38,190))
    line(STEEL,(22,225),(35,229),(43,224))
    line(INK,(22,227),(35,231),(42,227))
    for y in (172,231):
        box(3,y,18,y+12,DEEP,INK)
        box(4,y+1,17,y+5,BLUE)
        box(5,y+7,16,y+10,WINE)
        box(8,y+7,13,y+8,FIRE)
    # Buckled rib, torn free, and small pieces of the door skin.
    poly(SLATE,[(51,187),(56,192),(63,196),(70,194),(65,187),(57,183)],INK)
    line(SILVER,(54,187),(59,191),(66,192))
    line(BRASS,(58,185),(64,187),(67,191))
    for x,y in [(47,199),(37,210),(51,218),(61,216),(55,225),(84,209)]:
        poly(IRON,[(x,y),(x+4,y-1),(x+6,y+2),(x+1,y+3)],INK)
        box(x+1,y,x+3,y,SILVER)
    for x,y in [(33,197),(29,218),(51,194),(43,191),(40,223)]:
        box(x,y,x+2,y,FIRE)
        d.point((x+1,y-1),GOLD)


def aft_wall():
    # Foreground wall sections: flat caps, then recessed panels facing the viewer.
    for s in (-1,1):
        x = CX+s*122
        box(x-79,324,x+79,326,BLUE)
        for u in (x-42,x+42):
            box(u-31,328,u+31,333,NAVY,INK)
            box(u-28,330,u+28,330,DEEP)
            for k in (-1,1):
                d.point((u+k*27,331),BRASS)
        box(x-9,307,x+9,335,NAVY,INK)
        box(x-8,308,x+8,316,BLUE)
        box(x-8,317,x+8,318,DEEP)
        box(x-8,319,x+8,319,GOLD)
        box(x-6,322,x+6,333,DEEP,INK)
        for v in range(324,333,3):
            box(x-4,v,x+4,v,BLUE)
        lamp(x,307)


def entry():
    box(245,305,315,339,INK)
    for i in range(7):
        y = 305+i*5
        top, tread, riser = [(SILVER,STEEL,SLATE),(STEEL,IRON,SMOKE),
                            (IRON,SLATE,NIGHT)][i//3]
        box(250,y,310,y+3,tread)
        box(250,y,310,y,top)
        box(250,y+3,310,y+3,riser)
        for x in (251,309):
            d.point((x,y+1),riser)
    for x in (239,311):
        box(x,302,x+10,339,DEEP,INK)
        box(x+2,303,x+8,339,NAVY)
        box(x+3,304,x+4,339,GOLD)
        box(x-2,291,x+12,311,DEEP,INK)
        box(x-1,292,x+11,299,BLUE)
        box(x-1,302,x+11,302,BRASS)
        lamp(x+5,292)


def draw_bridge():
    bow()
    for s in (-1,1):
        camera(CX+s*224,102,s)
        controls(CX+s*136-29,109,58)
        stool(CX+s*136,127)
        controls(CX+s*119-19,259,38)
    dais()
    rack(514,189)
    rack(84,251)
    hatch(480,266)
    breach()
    aft_wall()
    entry()


def snap(image):
    # Explicit nearest-RGB lookup, once per distinct input colour. Never diffuse errors.
    colours = image.getpalette()
    lookup = list(range(256))
    for _, i in image.getcolors():
        rgb = colours[3*i:3*i+3]
        lookup[i] = min(range(len(PALETTE)), key=lambda k: sum(
            (a-b)**2 for a,b in zip(rgb, PALETTE[k])))
    result = image.point(lookup)
    result.putpalette(b''.join(PALETTE))
    return result.convert('RGB')


# Where the bridge's things are, in its own pixels (tools/build_flagship_world.py and
# FlagshipWorld use them): the two big screens Sevina aims through, and the pod hatch.
SCREENS = [(CX - 224, 118), (CX + 224, 118)]
HATCH = (480, 266)


def build():
    """Draws the room (once) and returns it as RGB."""
    draw_bridge()
    return snap(art)


if __name__ == '__main__':
    image = build()
    image.save(OUT / 'bridge_gpt_concept.png')
    image.resize((W*2,H*2), Image.Resampling.NEAREST).save(OUT / 'bridge_gpt_concept_x2.png')
    print(f'{W} x {H}: {len(image.getcolors())} distinct colours')
