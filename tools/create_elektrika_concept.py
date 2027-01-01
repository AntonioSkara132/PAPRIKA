"""Elektrika: Alderstream, its river meadow and greenhouse levels."""
from pathlib import Path
from math import sin, cos, pi
from random import Random
from PIL import Image, ImageDraw, ImageFont
import create_skamp_concept as village

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'assets/art/elektrika'
OUT = ROOT / 'art/concepts'
INK, WOOD, OAK, COPPER, BRASS, CREAM = '#203342', '#72493c', '#af6841', '#dd8343', '#ffcc73', '#fff4d6'
JADE, LEAF, MINT, LIME, MOSS = '#226255', '#358453', '#60ad58', '#d2e570', '#9ecc63'
RIVER, DEEP, SKY, FOAM = '#2c99b1', '#25688a', '#74dbda', '#defff5'
PINK, VIOLET = '#ff8791', '#7861b9'

SPECIMENS = [
    """........KKKK........
.......KWWCCK.......
....KKKKCCBCKKKK....
...KWWCKBYYBKCWWK...
...KCCCKBWWBKCCCK...
....KKKKCBBCKKKK....
........KGGK........
....KKKKGLGK........
...KLLKKKDGK........
..KPPPK.KGLGKKKK....
.KPWPPK.KDGKKLLK....
.KPVVPK.KGLK.KPPPK..
.KVCCVK.KDGK.KPWPPK.
.KVVVVK.KGLK.KPVVPK.
..KKYKK.KDGK.KVCCVK.
...KOYK.KGLK.KVVVVK.
....KK.KKDGKK.KKYKK.
..KK..KLLGLGKK.KOYK.
.KLLKKLGGDDGLLK.KK..
..KGGLLGDDDDGGLLK...
...KKDDDDDDDDDKK....
.....KKKKKKKKK......""",
    """....KK........KK....
...KCK..KKKK..KCK...
..KCWK.KYYYYK.KWCK..
..KCBK.KYWWYK.KBCK..
.KCCBK.KYWWYK.KBCCK.
.KCBBK.KOYYOK.KBBCK.
.KBBBK..KKKK..KBBBK.
..KBBBK.KCCK.KBBBK..
..KCCBBKKWWKKBBCCK..
...KCCBBBBBBBBCCK...
...KKBBBBBBBBBBKK...
.KKLLKKCCCCCCKKLLKK.
KLLGLLKKPPPPKKLLGLLK
KGGPGGPPKPPKPPGGPGGK
.KDDGGDDKPPKDDGGDDK.
..KKDDDDKKKKDDDDKK..
....KKKKBCCBKKKK....
.....KCBKCCKBCK.....
....KCBKKBBKKBCK....
...KCBK.KCCK.KBCK...
..KCCWKKKBBKKKWCCK..
...KKKKKKKKKKKKKK...""",
    """..KK............KK..
.KVK....KKKK....KVK.
.KVPK..KCCWCK..KPVK.
..KVPKKWWCCWWKKPVK..
..KVVPKKCCWCKKPVVK..
...KVVKK.KK.KKVVK...
....KVVKKKKKKVVK....
....KKROYYYYORKK....
...KROOYYYYYYOORK...
..KROOYYKKKKYYOORK..
..KROOKCCWWCCKOORK..
..KRRKCCWWWWCCKRRK..
..KRRKBBCCCCBBKRRK..
..KRRROOKKKKOORRRK..
...KRRROOOOOORRRK...
.KKKRRRRROORRRRRKKK.
KLLGKKRRRRRRRRKKGLLK
KLGGLGKKKKKKKKGLGGLK
KGGKDGLLGGGGLLGDKGGK
.KK.KDDGGGGGGDDK.KK.
.....KKDDDDDDKK.....
.......KKKKKK.......""",
]


def specimen(rows):
    colors = dict(zip('KDGLOYRPVBCW', [INK, JADE, MINT, LIME, COPPER, BRASS, '#ac374d', PINK, VIOLET, DEEP, SKY, FOAM]))
    im = Image.new('RGBA', (20, 22))
    for y, row in enumerate(rows.splitlines()):
        for x, ch in enumerate(row):
            if ch != '.':
                im.putpixel((x, y), tuple(bytes.fromhex(colors[ch][1:])) + (255,))
    return im


PLANTS = list(map(specimen, SPECIMENS))


def put(im, s, x, y, scale=1):
    if scale != 1:
        s = s.resize((s.width * scale, s.height * scale), 0)
    im.alpha_composite(s, (x - s.width // 2, y - s.height))


def field(w, h):
    im = Image.new('RGBA', (w, h), MOSS)
    d = ImageDraw.Draw(im)
    r = Random(555)
    for _ in range(w*h // 530):
        x, y = r.randrange(w), r.randrange(h)
        c = r.choice(['#99c860', '#a8cf63', '#acd468', '#95c560'])
        for i in range(6):
            a, b = x + r.randint(-29, 29), y + r.randint(-10, 10)
            d.ellipse((a-14, b-5, a+14, b+5), c)
    for i in range(w*h//41):
        x, y = r.randrange(w), r.randrange(h)
        c = r.choice(['#b1da70','#83b858','#9dcc64','#bbdc73'])
        d.line((x,y,x+r.randint(0,4),y),c)
        if i%7 == 0:
            d.line((x+1,y,x,y-2),c)
    return im


def tree(d, x, y, k=1, blossom=False):
    r=Random(x*1000+y)
    d.ellipse((x-14*k,y-5*k,x+19*k,y+3*k), '#689e50')
    d.line((x,y,x,y-22*k),WOOD,5*k)
    for dx in [-9,8]:d.line((x,y-6*k,x+dx*k,y-21*k),WOOD,3*k)
    d.line((x-1,y-2,x-1,y-16*k),OAK,k)
    palette = ('#904568','#c25a79','#f18592','#ffb8a5','#ffdfb5') if blossom else ('#215951','#257258','#379254','#69b54f','#a8d758')
    for dx,dy,z in [(0,18,14),(10,22,10),(-11,21,10),(-5,29,11),(6,30,10),(0,36,8)]:
        a,b = x+dx*k,y-dy*k
        for i in range(4):
            rad = (z-i)*k
            d.ellipse((a-rad,b-rad-i*k,a+rad,b+rad-2*i*k),palette[i])
        for i in range(29):
            u,v = r.randint(-z+1,z-1), r.randint(-z+1,z-1)
            if u*u+v*v >= (z-1)**2: continue
            c = palette[r.choice([3,4,4] if v<0 else [1,2,3])]
            d.rectangle((a+u*k,b+v*k-3*k,a+u*k+2*k,b+v*k-2*k),c)


def flowers(d,x,y,w,n):
    r=Random(x*5+y)
    for i in range(n):
        a,b=x+r.randint(-w,w),y+r.randint(-6,6)
        d.line((a-2,b-2,a,b+1,a+2,b-3),LEAF)
        if i%3:
            c=r.choice([PINK,'#ffe871',CREAM,'#f78344',VIOLET])
            d.rectangle((a-1,b-4,a+1,b-3),c);d.point((a,b-5),c)


def water(d, points, width, n=500):
    for wd,c in [(width+10,LEAF),(width+6,JADE),(width+3,FOAM),(width,SKY),(width-6,RIVER),(width-16,'#2b8ead')]:
        d.line(points,c,wd,joint='curve')
    r=Random(n)
    for _ in range(n):
        j=r.randrange(len(points)-1);x,y=points[j];u,v=points[j+1];t=r.random()
        off=r.randint(-width//2+2,width//2-2)
        a,b=round(x*(1-t)+u*t),round(y*(1-t)+v*t)
        if abs(x-u)>abs(y-v):b+=off
        else:a+=off
        d.line((a,b,a+r.randint(1,6),b),r.choice([SKY,'#43bec4','#54cacc',RIVER,FOAM]))


def fall(d,x,y,w,h):
    r=Random(x)
    d.ellipse((x-6,y+h-5,x+w+6,y+h+5),SKY)
    d.rectangle((x,y,x+w,y+h),RIVER)
    for i in range(w):
        c=r.choice([SKY,SKY,RIVER,'#a8f3ec',FOAM]);a=x+i
        d.line((a,y,a,y+h),c);d.line((a,y,a,y+r.randint(1,6)),FOAM)
        d.line((a,y+h-r.randint(0,6),a,y+h+2),FOAM)
    for _ in range(w):
        a,b=x+r.randrange(-6,w+5),y+h+r.randint(-8,7)
        d.line((a,b,a+2,b),FOAM)


def wheel(d,x,y,z,animated=False):
    for i,c in [(z+2,INK),(z+1,OAK),(z,BRASS),(z-3,WOOD),(z-5,INK)]:
        d.ellipse((x-i,y-i,x+i,y+i),outline=c,width=2)
    if animated: return
    for i in range(12):
        a=i*pi/6
        for w,c in [(4,INK),(2,COPPER)]:
            d.line((x,y,x+round(cos(a)*z),y+round(sin(a)*z)),c,w)
    for i,c in [(6,INK),(5,BRASS),(3,WOOD)]:d.ellipse((x-i,y-i,x+i,y+i),c)


def bridge(d,x,y,h):
    d.rectangle((x-17,y,x+17,y+h),WOOD,INK)
    for k in range(y+1,y+h,4):d.rectangle((x-16,k,x+16,k+2),'#cf9660' if k%8 else '#d79f65')
    for u in (x-16,x+16):
        for k in range(y,y+h+1,12):d.rectangle((u-2,k-9,u+2,k),OAK,INK)
        d.line((u,y-8,u,y+h-8),WOOD,3);d.line((u-1,y-8,u-1,y+h-8),BRASS)


def path(d,pts,w=18):
    for z,c in [(w+5,'#87b759'),(w+2,'#d7c579'),(w,'#efd892')]:d.line(pts,c,z,joint='curve')
    r=Random(76)
    for (x,y),(xx,yy) in zip(pts,pts[1:]):
        for _ in range(int(abs(xx-x)+abs(yy-y))//2):
            t=r.random();a=int(x+(xx-x)*t)+r.randint(-w//3,w//3);b=int(y+(yy-y)*t)+r.randint(-w//3,w//3)
            d.line((a,b,a+2,b),r.choice(['#ffebb0','#dac583']))


def home(im,x,y,w=54,h=2,seed=2,roof='gable'):
    spec=dict(seed=seed,w=w,floors=h,roof=roof,wall=village.PLASTERS[seed%6],roofc=seed%4,shutter=(42,120,115),feat={'flowers','gallery'})
    house=village.house(spec)
    d=ImageDraw.Draw(im);d.ellipse((x-w//2-3,y-9,x+w//2+9,y+4),'#608b52');put(im,house,x,y)


def turbine(d,x,y,h=60,angle=None):
    a=y-h
    d.polygon([(x-3,a),(x+3,a),(x+8,y),(x-8,y)],CREAM,INK)
    d.polygon([(x+1,a+6),(x+2,a+6),(x+6,y-2),(x+1,y-2)],'#c4c6b3')
    d.rectangle((x-9,y-6,x+9,y),COPPER,INK);d.rectangle((x-4,y-15,x+4,y),WOOD,INK)
    d.rectangle((x-6,a+7,x+6,a+10),COPPER,INK)
    if angle is not None:
        z=int(h*.61)
        for i in range(4):
            t=angle+i*pi/2
            def p(u,v):return x+int(u*cos(t)-v*sin(t)),a+int(v*cos(t)+u*sin(t))
            d.line((p(0,0),p(z,0)),WOOD,4)
            d.line((p(0,0),p(z,0)),COPPER,2)
            d.polygon([p(9,0),p(z,0),p(z,6),p(9,6)],BRASS,WOOD)
            for k in range(10,z,5):d.line((p(k,0),p(k,6)),WOOD)
    d.ellipse((x-5,a-5,x+5,a+5),COPPER,INK);d.ellipse((x-2,a-2,x+2,a+2),CREAM)


def glass(im,x,y,w):
    d=ImageDraw.Draw(im);a=x-w//2;b=x+w//2;h=int(w*.42);top=y-h-19
    d.ellipse((a-5,y-7,b+8,y+5),JADE)
    d.pieslice((a,top,b,top+h*2),180,360,'#a4ece1',INK,2)
    d.rectangle((a,y-20,b,y),'#468e89',INK)
    d.rectangle((a+2,y-22,b-2,y-8),'#64b5a6')
    for i in range(a+8,b-5,14):
        d.line((i,y-25,i+7,y-32),FOAM,2)
        d.line((i,y-22,i+7,y-29),FOAM)
    for j in range(3):
        m=3+int(j*w*.13)
        d.arc((a+m,top,b-m,top+2*h),180,360,WOOD,3);d.arc((a+m,top,b-m,top+2*h),180,360,BRASS)
        for i in (a+m,b-m):d.line((i,y-19,i,y-3),WOOD,2)
    for j in (-1,1):
        put(im,PLANTS[0 if j>0 else 1],x+j*w//4,y-3)
    d.rectangle((a-2,y-6,b+2,y),OAK,INK);d.line((a,y-5,b,y-5),BRASS)
    d.rounded_rectangle((x-9,y-24,x+9,y),radius=6,fill=WOOD,outline=INK)
    d.rectangle((x-7,y-16,x+7,y),JADE,INK);d.line((x,y-16,x,y),BRASS)
    d.rectangle((x-7,top-5,x+7,top+1),COPPER,INK)
    for i in (-4,1):d.rectangle((x+i,top-11,x+i+3,top-5),BRASS,WOOD)


def landing():
    im=field(560,320);d=ImageDraw.Draw(im)
    for x in range(-10,582,21):tree(d,x,Random(x).randint(20,50),1,x%5==1)
    water(d,[(174,-12),(179,50),(196,84),(186,134)],29,161)
    path(d,[(35,104),(130,107),(219,98),(273,105),(352,98),(536,112)])
    path(d,[(261,91),(260,176),(226,202),(135,204),(77,232),(15,229)],15)
    water(d,[(-20,111),(54,125),(169,141),(247,132),(335,141),(423,127),(504,135),(579,109)],37,339)
    for x,y in [(22,85),(58,81),(132,50),(225,74),(336,66),(485,67),(538,99)]:tree(d,x,y,1,x in (58,336))
    home(im,99,106,65,3,1);home(im,49,107,39,2,5,'tile')
    home(im,514,107,48,2,2);home(im,383,98,39,2,4)
    glass(im,434,112,96)
    for x in (161,200):
        d.rectangle((x-3,49,x+4,117),'#948377',INK)
        for yy in range(52,117,6):d.rectangle((x-3,yy,x+4,yy+4),'#cec5a5',WOOD)
        d.rectangle((x-5,46,x+6,53),COPPER,INK);d.line((x-4,47,x+5,47),BRASS)
    d.rectangle((128,103,166,111),OAK,INK);d.line((129,104,161,104),BRASS)
    fall(d,166,55,33,78);wheel(d,151,108,24,True)
    put(im,village.bench(),351,113)
    for px in (244,276):
        d.line((px,173,px,151),WOOD,2);d.polygon([(px,151),(px+11,153),(px,157)],COPPER,WOOD)
    for x in (82,378):
        for y in (166,171):d.line((x,y,x+62,y),WOOD,2)
        for u in range(x,x+66,12):d.rectangle((u,162,u+2,175),OAK,WOOD)
    turbine(d,300,111,58);bridge(d,260,104,72)
    for x,y in [(22,168),(119,168),(214,166),(318,172),(406,164),(500,166)]:flowers(d,x,y,27,42)
    for x,y in [(41,188),(0,206),(513,195),(548,198),(511,276),(553,246),(8,302),(37,269),(531,326)]:tree(d,x,y,2,x in (41,511,8))
    for x in range(0,568,24):flowers(d,x,304+int(5*sin(x*.05)),15,54)
    for x in range(-6,600,37):tree(d,x,342+(x%13),1,x%3==0)
    for i,(x,y) in enumerate([(57,193),(65,270),(481,232),(485,219),(463,166),(34,219),(151,309),(179,308),(386,310)]):put(im,PLANTS[i%3],x,y)
    for x in (94,198,337,457):
        for y in (184,286):flowers(d,x,y,16,14)
    return im


SIGNS = [
    """...K........K...
.KKKKKKKKKKKKKK.
KOYOOOOOOOOOOYOK
KOBBBBBBBBBBBBOK
KOBBBBBBBBBBBBOK
KOBBKKKKKKKKKBOK
KOBKWWWWWWWWKBOK
KOBBKKSSSSSSKBOK
KOBBBBKSSSKBBBOK
KOBBBBKDDDKBBBOK
KOBBBKSSSSSKBBOK
KOBBKDDDDDDDKBOK
KOBBKKKKKKKKKBOK
KOBBBBBBBBBBBBOK
KOYOOOOOOOOOOYOK
.KKKKKKKKKKKKKK.""",
    """...K........K...
.KKKKKKKKKKKKKK.
KOYOOOOOOOOOOYOK
KOBBBBBBBBBBBBOK
KOBBKKKBBKKKBBOK
KOBKWWWKKWWWKBOK
KOBKWSWKKWSWKBOK
KOBKWWWKKWWWKBOK
KOBKWSWKKWSWKBOK
KOBKWWWKKWWWKBOK
KOBKWSWKKWSWKBOK
KOBKRRRYYRRRKBOK
KOBBKKKKKKKKBBOK
KOBBBBBBBBBBBBOK
KOYOOOOOOOOOOYOK
.KKKKKKKKKKKKKK.""",
    """...K........K...
.KKKKKKKKKKKKKK.
KOYOOOOOOOOOOYOK
KOBBBBBBBBBBBBOK
KOBBBKKBBKKBBBOK
KOBBKWWKKWWKBBOK
KOBBKPPPPPPKBBOK
KOBBBKRYYRKBBBOK
KOBBKPPPPPPKBBOK
KOBKPRPPPPRPKBOK
KOBKPRPPPPRPKBOK
KOBKWWWWWWWWKBOK
KOBBKKKKKKKKBBOK
KOBBBBBBBBBBBBOK
KOYOOOOOOOOOOYOK
.KKKKKKKKKKKKKK.""",
    """...K........K...
.KKKKKKKKKKKKKK.
KOYOOOOOOOOOOYOK
KOBBBBBBBBBBBBOK
KOBBBBBBBBBBBBOK
KOBBBKKKKKKBBBOK
KOBBKYWYYWYKBBOK
KOBKYWYYWYYOKBOK
KOBKOYOOYOOOKBOK
KOBKOOOOOOOOKBOK
KOBKDDDDDDDDKBOK
KOBBKKKKKKKKBBOK
KOBBBBBBBBBBBBOK
KOBBBBBBBBBBBBOK
KOYOOOOOOOOOOYOK
.KKKKKKKKKKKKKK.""",
]


def sign(index):
    colors=dict(zip('KDSWOYRLBPC',[INK,WOOD,'#9babb0',CREAM,COPPER,BRASS,'#cc574d',LEAF,'#314361',PINK,SKY]))
    s=Image.new('RGBA',(16,16));d=ImageDraw.Draw(s)
    for y,row in enumerate(SIGNS[index].splitlines()):
        for x,c in enumerate(row):
            if c!='.':d.point((x,y),colors[c])
    return s


def cove(d, r):
    for pad,c in [(14,'#e6ce86'),(5,FOAM),(3,SKY),(-5,RIVER),(-24,'#2b8ead')]:
        d.ellipse((704-pad,97-pad,908+pad,252+pad),c)
    for _ in range(330):
        x,y=r.randint(710,900),r.randint(98,250)
        if ((x-806)/98)**2+((y-175)/73)**2 < 1:
            d.line((x,y,x+r.randint(2,7),y),r.choice([SKY,'#43bec4',RIVER,FOAM]))
    for x in range(804,894,10):
        y=round(184+11*sin(x*.05))
        d.ellipse((x-2,y-2,x+2,y+2),CREAM if x%20==4 else COPPER,WOOD)
    for y in range(188,260,5):d.rectangle((789,y,807,y+4),'#d79f65',WOOD)
    for y in [189,215,242]:
        for x in (788,808):d.rectangle((x,y-6,x+3,y+1),OAK,INK)
    for x,y in [(838,212),(861,200)]:
        d.ellipse((x-7,y-3,x+7,y+3),outline=CREAM,width=3)
        d.line((x-2,y+2,x+2,y+2),COPPER,3)


def town(scenery=None,blocks=None):
    live=scenery is not None
    if blocks is None:blocks=[]
    im=field(960,768);d=ImageDraw.Draw(im);r=Random(311)
    for _ in range(290):
        x,y=r.randrange(960),r.randrange(768);flowers(d,x,y,17,12)
    for x in range(-10,985,17):
        for y in [r.randrange(12,72),r.randrange(748,804)]:
            if not (315<x<381 and y>300):tree(d,x,y,1,x%6==0)
    for y in range(92,769,14):
        for x in [r.randrange(0,39),r.randrange(920,968)]:tree(d,x,y,1,r.random()<.14)
    for pts in [
        [(350,769),(350,589),(425,486),(448,389),(416,292),(350,210),(350,86),(600,80)],
        [(350,589),(181,568),(94,530),(94,409),(142,275),(416,292),(578,239),(690,266),(794,277)],
        [(794,258),(840,310),(840,419),(795,557),(605,569),(425,486)],
        [(94,409),(227,418),(448,389),(630,421),(840,419)],
        [(240,286),(228,419),(287,578)],[(630,421),(688,273)],[(630,421),(605,569)]]:
        path(d,pts,19)
    cove(d,r)
    water(d,[(97,-12),(100,87),(155,110),(252,123),(353,138),(482,123),(550,117),(634,126),(716,150),(767,160)],46,640)
    d.ellipse((714,131,800,193),'#2b8ead')
    for _ in range(60):
        x,y=r.randint(720,792),r.randint(140,184)
        d.line((x,y,x+4,y),r.choice([SKY,'#43bec4',RIVER]))
    fall(d,77,20,43,76)
    water(d,[(170,115),(168,145),(135,166),(131,208)],17,90)
    bridge(d,350,97,81)
    from elektrika_village import landscape, finish, MILLS
    landscape(im)
    for x,y in MILLS:turbine(d,x,y,55,None if live else .45)
    def layer(x,y,draw):
        pic=Image.new('RGBA',(136,152))
        draw(pic,68,151)
        box=pic.getbbox()
        left=x-68+box[0]
        sprite=pic.crop(box)
        if live: scenery.append((y+box[3]-151,left,sprite))
        else: im.alpha_composite(sprite,(left,y+box[1]-151))
    def house(x,y,w,h,seed,roof,icon=None):
        blocks.append((x-w//2,y-26,x+w//2,y-2))
        def paint(pic,u,v):
            home(pic,u,v,w,h,seed,roof)
            if icon is not None:put(pic,sign(icon),u+27,v-7)
        layer(x,y,paint)
    for x,y in [(66,171),(256,207),(140,342),(338,375),(354,518),(62,491),(188,731),(397,215),(672,240),(878,329),(881,430),(882,523),(577,740),(473,540)]:
        layer(x,y,lambda p,u,v:tree(ImageDraw.Draw(p),u,v,1,True));layer(x+26,y+9,lambda p,u,v:tree(ImageDraw.Draw(p),u,v));flowers(d,x,y+12,26,34)
    for j,(x,y) in enumerate([(99,380),(284,380),(99,510),(240,528),(342,570),(289,257),(459,254),(657,232),(573,371),(644,366),(707,369),(571,524),(648,524),(845,530),(385,349),(510,352),(145,491),(315,480),(513,481),(704,444)]):
        house(x,y,44+j%3*4,2+j%2,j,['tile','gable','flat'][j%3])
    for x,y,w in [(110,239,80),(198,236,107)]:
        layer(x,y,lambda p,u,v:glass(p,u,v,w))
        blocks.append((x-w//2,y-30,x+w//2,y-1))
    for j,x in enumerate([77,141,166,232]):put(im,PLANTS[j%3],x,256)
    d.line((504,150,579,192),WOOD,9);d.line((504,148,579,190),BRASS,3);wheel(d,504,145,30,live)
    for x,y in [(191,141),(309,161),(399,161),(639,156),(738,233),(874,247)]:put(im,PLANTS[1],x,y)
    for x,y in [(399,424),(489,415),(432,438)]:put(im,village.bench(),x,y)
    d.ellipse((411,381,478,416),'#b2a693',WOOD);d.ellipse((417,384,472,410),RIVER,CREAM,2)
    d.line((444,398,444,367),WOOD,6);d.arc((429,367,459,396),180,360,FOAM,2)
    for x,y,i in [(581,214,0),(204,390,1),(785,378,1),(178,550,2),(717,542,3)]:
        house(x,y,70,3 if i==1 else 2,x,'gable',i)
        if i==1:turbine(d,x-45,y-12,44,None if live else .3)
        if i>1:put(im,village.stall(PINK if i==2 else COPPER,[CREAM,BRASS,LEAF]),x-48,y+4)
    for x,y in [(82,305),(251,450),(541,440),(865,365),(768,575),(425,570)]:layer(x,y,lambda p,u,v:put(p,village.fig_tree(),u,v))
    for x,y in [(91,156),(79,442),(267,750),(396,550),(854,268),(611,754)]:
        for k in range(4):put(im,village.cypress(),x+11*k,y+int(4*sin(k)))
    for x,y in [(161,310),(289,433),(359,311),(620,393),(803,405),(682,579),(237,585),(745,273)]:put(im,village.bench(),x,y)
    finish(im,live)
    return im


def label(im,x,y,t,n=19,c=CREAM):
    f=ImageFont.truetype('/usr/share/fonts/truetype/lato/Lato-Bold.ttf',n)
    assert x+f.getlength(t)<im.width,t
    ImageDraw.Draw(im).text((x,y),t,c,font=f,anchor='lt')


def enlarge(im,s,x,y,k=2):
    im.paste(s.resize((s.width*k,s.height*k),0),(x,y))


def sheet(title,subtitle,size):
    im=Image.new('RGB',size,'#242538')
    label(im,28,21,title,32,BRASS);label(im,29,66,subtitle,20)
    return im


def overview():
    im=sheet('ELEKTRIKA    /    ALDERSTREAM','Engineeria     •     The river turns the forge hammer. Wind from the ridge opens the glasshouse vents.',(1976,1692))
    enlarge(im,town(),28,107)
    for i,(x,y,t) in enumerate([(101,103,'Aqualume Falls'),(505,103,'Spindle Wheel'),(172,177,'Research greenhouses'),(581,154,'Coppercoil forge'),(204,308,'Reed-Bell school'),(785,300,'Turbine Hall school'),(171,493,'Clothes shop'),(717,485,'Food shop'),(817,147,'Swimming cove'),(430,435,'Fountain square'),(350,745,'To the landing meadow'),(189,36,'Hydroelectric station'),(592,687,'Electric cultivator'),(456,604,'Alderstream tram')],1):
        d=ImageDraw.Draw(im);f=ImageFont.truetype('/usr/share/fonts/truetype/lato/Lato-Bold.ttf',19)
        name=f'{i}   {t}';u,v=28+x*2,107+y*2;w=round(f.getlength(name)/2)+11
        d.rounded_rectangle((u-w,v-16,u+w,v+16),5,INK,BRASS,2);d.text((u,v-1),name,fill=CREAM,font=f,anchor='mm')
    label(im,28,1658,'The river waters the greenhouses and turns the forge wheel before it reaches the lake. A separate spring feeds the drinking fountain.',19)
    return im


def section(lab):
    im=Image.new('RGBA',(306,184),'#182035');d=ImageDraw.Draw(im)
    for y in [60,122]:
        room,_=village.room(275,52,'wood' if y==60 else 'stone');im.alpha_composite(room,(15,y))
        d.rectangle((12,y+51,292,y+56),WOOD,INK);d.line((13,y+52,291,y+52),BRASS)
        for x in [15,286]:d.rectangle((x-3,y,x+3,y+50),OAK,INK)
        for x in range(33,285,45):d.rectangle((x,y+4,x+21,y+15),RIVER,INK);d.line((x+2,y+7,x+19,y+7),SKY,2)
    if lab:
        for x in [83,220]:
            d.pieslice((x-70,13,x+70,107),180,360,'#428483',INK)
            for w in [22,46,69]:d.arc((x-w,13,x+w,107),180,360,BRASS,2)
            turbine(d,x,49,32,.5)
        for y in [86,154]:
            for x in [35,78,180,221]:
                d.rectangle((x,y,x+33,y+12),WOOD,INK);d.rectangle((x+2,y+2,x+31,y+6),SKY if x>150 else MINT)
                put(im,PLANTS[(x+y)%3],x+16,y+5)
        for x in [23,261]:
            d.line((x,169,x,62,150,62),COPPER,3)
            for y in range(65,148,8):d.line((x-2,y,x+2,y),BRASS)
        put(im,village.villagers()[4],149,164)
    else:
        d.polygon([(9,60),(56,12),(252,12),(297,60)],WOOD,INK)
        for i in range(6):d.line((55-7*i,15+8*i,253+7*i,15+8*i),COPPER,4)
        for x in [40,111,194]:
            village.tbl(d,x,90,39,12,False);d.rectangle((x+4,85,x+24,94),CREAM,INK);d.line((x+6,91,x+15,87,x+22,92),DEEP)
            wheel(d,x+34,80,10)
        wheel(d,37,145,27);d.line((37,145,96,145),WOOD,5);d.line((37,144,96,144),BRASS,2)
        d.rectangle((84,132,107,167),INK,WOOD)
        for k in range(6):d.line((82,135+k*5,110,135+k*5),COPPER,3)
        d.polygon([(123,145),(160,145),(157,151),(146,154),(146,160),(154,164),(154,167),(131,167),(131,163),(138,159),(138,154),(129,154)],'#52677a',INK)
        d.line((124,145,159,145),CREAM,2)
        d.rectangle((190,145,244,166),WOOD,INK);d.rectangle((193,147,241,158),RIVER,SKY)
        put(im,village.villagers()[1],172,162)
    village.ladder_v(d,272,99,164)
    return im


def levels():
    im=sheet('ELEKTRIKA    /    WORKSHOPS AND GARDENS','The numbers match the town map. Both buildings have an upper floor reached by ladder.',(1600,1220))
    for i,(name,top,bottom) in enumerate([('03    Research greenhouses','Upper walk   /   Wind-driven vents and mist pipes.','Ground floor   /   Seed beds and river-fed tanks.'),('04    Coppercoil forge','Loft   /   Winding benches and wheel plans.','Ground floor   /   Drive shaft from 02, hearth and quench tank.')]):
        x=30+i*778;label(im,x,120,name,25,BRASS);enlarge(im,section(i==0),x,166);label(im,x,556,top);label(im,x,588,bottom)
    for i,(title,a,b) in enumerate([('Chime-reed','Its bells change pitch as the wind rises.','Pupils use them to forecast storms.'),('Aqualume','Its roots trap silt in the millrace.','A glowing seed lights the river path.'),('Coppercoil','The curled leaves collect static.','The blue ring glows before a storm.')]):
        x=32+i*516;label(im,x,665,title,24,BRASS);put_im=PLANTS[i].resize((120,132),0);im.paste(put_im,(x,715),put_im)
        for j,line in enumerate((a,b)):label(im,x,873+j*30,line,19)
    label(im,32,992,'12    River generators    /    14    Electric tram',23,BRASS);label(im,32,1042,'The falls drive two dynamos. Copper wires feed the tram loop.')
    label(im,32,1081,'The same line charges the field wagon (13) between shifts.')
    label(im,32,1113,'Follow the south path back to the landing meadow (11).')
    meadow=landing();d=ImageDraw.Draw(meadow);wheel(d,151,108,24);turbine(d,300,111,58,.15)
    im.paste(meadow.crop((0,0,560,202)),(950,976))
    return im


if __name__ == '__main__':
    ART.mkdir(exist_ok=True)
    landing().convert('RGB').save(ART/'landing.png')
    overview().save(OUT/'elektrika_concept.png')
    levels().save(OUT/'elektrika_concept_levels.png')
