#!/usr/bin/env python3
"""Dijkhaven from the tulip bank. A pixel-art location study, not the street plan.

Run with Python and Pillow. All scenery is drawn here at 880 x 540, then
printed at 2x so pixels survive a full-screen look at the inn and the quays.
"""
from pathlib import Path
from math import asin, cos, sin, pi, sqrt, exp
from random import Random

from PIL import Image, ImageDraw, ImageColor

OUT = Path(__file__).resolve().parents[1] / 'art/concepts/dijkhaven_quay.png'
W, H = 880, 540
rng = Random(157)
r = rng.randint
pick = rng.choice
im = Image.new('RGB', (W, H))
d = ImageDraw.Draw(im)
ink, plum, wine, wood, honey = '#292237', '#483044', '#763f42', '#a65339', '#e99851'
cream, light, gold, red = '#ffe3a2', '#fff4cc', '#ffbc42', '#d83c36'
blue, teal, mint = '#24405a', '#21747a', '#71c9b0'
leaf, moss, lime, grass = '#195153', '#468045', '#d4db56', '#8eb638'


def mix(a, b, t):
    if isinstance(a, str):
        a = ImageColor.getrgb(a)
    if isinstance(b, str):
        b = ImageColor.getrgb(b)
    return tuple(round(x+(y-x)*t) for x, y in zip(a, b))


def box(x, y, a, b, c, edge=None):
    d.rectangle((x, y, a, b), c, edge)


def oval(x, y, a, b, c, edge=None):
    d.ellipse((x-a, y-b, x+a, y+b), c, edge)


def poly(c, *p, edge=None):
    d.polygon(p, c, edge)


def line(c, *p, w=1):
    d.line(p, c, w)


def bands(stops):
    for (a, c), (b, e) in zip(stops, stops[1:]):
        for y in range(a, b):
            line(mix(c, e, int(16*(y-a)/(b-a))/16), (0,y), (W,y))


def cloud(x, y, s):
    # Flat cloud shelves with a warm rim and small detached wisps.
    bulbs = [(x,y,s*2,s//3)]
    for i in range(-5,6):
        a = r(s//4, s*2//3)
        bulbs.append((x+i*s//3,y-r(0,s//3)-s*(5-abs(i))//9,a,a))
    for dy,col in [(0,'#fff6ca'),(5,'#ffdea4'),(14,'#fdb991'),(24,'#ed9a87')]:
        for u,v,a,b in bulbs:
            if v+dy-b < y:
                oval(u,v+dy,a,b,col)


def windmill(x, y, s, angle, far=False):
    # Local coordinates around the axle; the gallery sits well above the quay.
    def p(i,j):
        return x+round(s*i), y+round(s*j)
    def shape(c,*pts,edge=None):
        poly(c,*(p(*q) for q in pts),edge=edge)
    def stroke(c,*pts,w=1):
        line(c,*(p(*q) for q in pts),w=w)
    if far:
        shape('#856477',(-5,-21),(10,-12),(22,119),(-24,119),(-14,-13))
        shape('#bf7c71',(-14,-12),(-4,-18),(-10,118),(-22,118))
    else:
        shape(wine,(-22,53),(22,53),(35,132),(-35,132),edge=ink)
        shape('#ca6441',(-21,62),(3,62),(4,131),(-23,131))
        shape('#ef955b',(-22,62),(-14,62),(-23,131),(-33,131))
        for i in range(60):
            u,v = r(-22,20),r(76,127)
            stroke(pick([wine,'#ed8752']), (u,v),(u+3,v))
        for u in (-15,9):
            shape(blue,(u,92),(u+6,92),(u+6,103),(u,103),edge=cream)
        shape(ink,(-10,133),(-9,113),(-5,109),(5,109),(9,113),(10,133))
        shape(plum,(-17,-8),(15,-8),(26,60),(0,66),(-26,60),edge=ink)
        shape('#25616b',(-15,-4),(0,-2),(0,64),(-19,60))
        shape('#439488',(-15,-4),(-10,0),(-14,61),(-25,58))
        for j in range(7,61,4):
            stroke(blue,(-16-j//7,j),(0,j+3),(16+j//7,j))
        for j in (20,42):
            shape(cream,(-5,j),(4,j),(4,j+10),(-5,j+10),edge=ink)
            for i in (-3,0):
                stroke(blue,(i,j+2),(i,j+8),w=2)
        for i in range(-39,40,9):
            stroke(ink,(i,61-abs(i)//8),(int(i*.58),84-abs(i)//6),w=3)
        for i in range(-39,40,6):
            stroke(plum,(i,48-abs(i)//8),(i,61-abs(i)//8),w=2)
            stroke(cream,(i-1,48-abs(i)//8),(i-1,59-abs(i)//8))
        for j in (48,54,60,63):
            stroke(ink,(-40,j-5),(0,j),(40,j-5),w=3)
            stroke(cream if j!=63 else wood,(-40,j-6),(0,j-1),(40,j-6))
        shape(blue,(-23,-4),(-18,-11),(-14,-20),(-4,-25),(7,-23),(16,-16),(20,-7),(24,-4),(17,1),(-16,1),edge=ink)
        shape('#459093',(-21,-6),(-16,-11),(-13,-19),(-4,-24),(4,-22),(-4,-17),(-10,-8))
        stroke(honey,(-23,-5),(0,-1),(23,-5),w=2)
    for i in range(4):
        a=angle+i*pi/2
        def vane(u,v):
            return p(u*cos(a)-v*sin(a),u*sin(a)+v*cos(a))
        frame = '#926273' if far else ink
        cloth = '#ffe1a3' if not far else '#d18477'
        poly(cloth,vane(19,-4),vane(94,-4),vane(94,10),vane(30,10),edge=frame)
        if not far:
            for lo,hi in [(76,82),(86,93),(28,32)]:
                poly('#ce4c31',vane(lo,0),vane(hi,0),vane(hi,9),vane(lo,9))
            for j in range(21,95,5):
                line(wine,vane(j,-5),vane(j,0))
            for j in range(34,90,8):
                line('#e59b5c',vane(j,2),vane(j,9))
            line(frame,vane(30,10),vane(94,10),w=2)
        line(frame,(x,y),vane(96,0),w=max(1,round(4*s)))
        if not far:
            line(honey,vane(3,-1),vane(95,-1))
    oval(x,y,int(9*s),int(9*s),wine,ink if not far else wine)
    if not far:
        oval(x,y,5,5,gold,plum)
        oval(x,y,2,2,ink)


def sky_and_dyke():
    bands([(0,'#4499ba'),(62,'#89cdcc'),(104,'#ffe7a7'),(153,'#fda36b'),(H,teal)])
    for x,y,s in [(32,90,48),(205,96,24),(300,112,14),(481,84,29),(732,100,65),(860,69,34)]:
        saved=im.crop((0,y,W,H))
        cloud(x,y,s)
        im.paste(saved,(0,y))
        for _ in range(12):
            u=x+r(-2*s,2*s)
            v=y+r(0,7)
            line(pick([cream,'#fdb591']), (u,v),(u+r(3,36),v))
    oval(374,93,35,35,'#ffefaa')
    oval(374,93,32,32,'#fffbd1')
    for _ in range(42):
        x,y=r(0,W),r(96,134)
        line(pick(['#ffdc9b','#fff5bc']),(x,y),(x+r(4,44),y))
    for x,y,s in [(270,48,6),(288,40,4),(307,59,3),(414,74,5),(436,60,3),(447,62,2),(198,81,3),(341,104,4)]:
        line(plum,(x-s,y-2),(x-2,y-1),(x,y+1),(x+2,y-2),(x+s,y-3))
    box(0,139,W,164,'#d78473')
    for i in range(140):
        x,y=r(0,W),r(140,160)
        line(pick([cream,honey,'#af6970']),(x,y),(x+r(3,29),y))
    for x,s in [(307,10),(347,5),(410,9),(509,6),(45,7)]:
        poly('#ac6570',(x,137),(x,137-s*2),(x-s,137))
        poly(cream,(x+1,137),(x+1,141-s*2),(x+s,137))
        line(wine,(x-s,138),(x+s,138))
    box(0,150,W,201,'#756779')
    box(0,151,W,154,'#fbb767')
    box(0,155,W,161,'#a38551')
    for x,y,s in [(36,125,.22),(241,117,.28),(279,135,.14),(443,123,.25),(532,113,.31),(816,110,.37)]:
        windmill(x,y,s,r(1,14)*.1,True)
    for x in range(0,W,7):
        if 437 < x < 513:
            continue
        y=r(143,169)
        poly(pick(['#ae6562','#c37861','#805873']),(x-6,195),(x-6,y),(x,y-r(2,14)),(x+6,y),(x+6,195))
        for v in range(y+2,182,6):
            line(pick([cream,'#79496a']),(x,v),(x,v+2))
    # Lock gates, flanked by tide gauges and two onion caps.
    for x in (446,506):
        box(x-8,144,x+8,196,wine,plum)
        box(x-6,144,x+1,193,'#dc7a4e')
        for y in (144,156,182):
            box(x-10,y,x+10,y+2,honey,plum)
        poly(blue,(x-12,144),(x-6,138),(x-8,131),(x,117),(x+8,131),(x+6,138),(x+12,144),edge=plum)
        line(gold,(x,119),(x,112))
        line(cream,(x-3,161),(x-3,173),w=2)
    box(454,169,498,191,plum)
    for x in range(456,499,4):
        line(wood,(x,170),(x,190))
    line(honey,(454,170),(476,188),(498,170),w=2)
    for y in (151,159):
        line(plum,(452,y),(498,y),w=2)
    for x in range(454,496,8):
        line(wine,(x,159),(x+4,151),(x+8,159))


def flag(x,y,s):
    line(ink,(x,y),(x,y+s*2))
    oval(x,y,2,2,gold)
    poly('#24346a',(x+1,y+2),(x+s,y),(x+2*s,y+4),(x+2*s-4,y+s//2),(x+2*s,y+s+3),(x+s,y+s),(x+1,y+s+2))
    poly(gold,(x+4,y+s-1),(x+4+s//2,y+3),(x+5+s,y+s-1))


def lamp(x,y):
    box(x-2,y-5,x+2,y,ink)
    line(ink,(x,y),(x,y-27),w=3)
    line(honey,(x-1,y-7),(x-1,y-23))
    poly(gold,(x-5,y-34),(x+5,y-34),(x+3,y-25),(x-3,y-25),edge=ink)
    box(x-2,y-32,x,y-27,light)
    poly(ink,(x-6,y-34),(x,y-39),(x+6,y-34))
    oval(x,y-39,1,1,gold)


def flowers(x,y,n,palette=(red,'#ff7151',gold,light)):
    for _ in range(n):
        u,v=x+r(-n,n),y+r(-2,2)
        oval(u,v,2,2,pick([leaf,moss,grass]))
        oval(u,v-2,1,1,pick(palette))


def window(x,y,w,h,lit=False,trim=cream):
    box(x-w-1,y-2,x+w+1,y+h+2,plum)
    box(x-w,y-1,x+w,y+h,light if lit else trim)
    box(x-w+1,y,x+w-1,y+h-1,'#ffad38' if lit else blue)
    box(x-w+1,y+1,x+w-1,y+h//3,light if lit else '#579396')
    line(trim,(x,y),(x,y+h))
    line(trim,(x-w,y+h//3+1),(x+w,y+h//3+1))
    if h>40:
        for j in (h//3,2*h//3):
            line(wine,(x-w,y+j),(x+w,y+j),w=2)
        line(wine,(x,y),(x,y+h),w=2)
        for i in (-w+2,2):
            line(cream,(x+i,y+2),(x+i,y+h-3))
    line(trim,(x-w-1,y+h+1),(x+w+1,y+h+1))


def arch(x,y,a,h,c,edge):
    oval(x,y-h,a,a,c,edge)
    box(x-a,y-h,x+a,y,c,edge)
    line(c,(x-a+1,y-h),(x+a-1,y-h))


def awning(x,y,w,col):
    for i in range(-4,5):
        u,v=x+(i-.5)*w,x+(i+.5)*w
        shade,top=(wood,col) if i%2==0 else ('#eaa569',light)
        poly(top,(u+1,y),(v-1,y),(v,y+w),(u,y+w))
        oval(int((u+v)/2),y+w,w//2,w//2,shade)
        line(cream,(u,y+w),(v,y+w))
    line(wine,(x-w*4,y-1),(x+w*4,y-1),w=2)


def house(x,y,w,floors,style,brick,roof):
    # Each gable has a different profile, coping and attic; roofs run away to the right.
    base=y-floors*21-5
    top=base-w-6
    side=w//2+6
    box(x-w,base,x+w,y,brick,plum)
    poly(mix(brick,ink,.48),(x+w,base),(x+w+side,base-10),(x+w+side,y-8),(x+w,y),edge=plum)
    poly(roof,(x,top),(x+side,top-5),(x+w+side+2,base-9),(x+w,base+2),edge=ink)
    for j in range(3,side,4):
        line(mix(roof,honey,.3),(x+j,top-j//3),(x+w+j,base-j//2))
    if style==0:
        points=[(-w,0)]
        for i in range(4):
            a=-w+i*w//4
            points.extend([(a,-i*6-4),(a+w//4,-i*6-4)])
        points.append((0,-28))
    elif style==1:
        points=[(-w,0),(-w,-4),(-w+4,-4),(-8,-10),(-6,-19),(-8,-21),(-5,-23),(0,-25)]
    elif style==2:
        points=[(-w,0),(-w,-4),(-w+7,-7),(-5,-11),(-5,-24),(0,-24)]
    else:
        points=[(-w,0),(-w,-3),(-3,-w-6),(0,-w-6)]
    outline=[(x+i,base+j) for i,j in points]+[(x-i,base+j) for i,j in reversed(points[:-1])]
    poly(brick,*outline)
    line(plum,*outline,w=4)
    line(cream,*outline,w=2)
    for _ in range(34):
        u,v=r(x-w+1,x+w-4),r(base+1,y-2)
        line(mix(brick,pick([ink,honey]),.25),(u,v),(u+3,v))
    for j in (x-w+1,x+w-1):
        line(mix(brick,cream,.5),(j,base),(j,y))
    for j in range(floors):
        v=base+3+21*j
        line(cream,(x-w,v-3),(x+w,v-3))
        for i in (-w//2,w//2):
            if j==floors-1 and i>0:
                arch(x+i,y,5,13,blue,cream)
                line(gold,(x+i-2,y-10),(x+i-2,y-9))
            else:
                window(x+i,v+1,4,12,r(0,4)==1)
                if j==floors-2 and r(0,1):
                    flowers(x+i,v+16,5)
        line(ink,(x+w+5,v-1),(x+w+5,v+10),w=3)
    window(x,base-13,3,8,True)
    line(ink,(x,base-18),(x-6,base-16),w=2)
    if style==1:
        awning(x,y-24,4,red)
    line(plum,(x-w,y),(x+w,y),w=3)


def hall(x,y):
    # Republic clock hall: twin curved wings and a tiered verdigris lantern.
    for i in (-1,1):
        house(x+i*39,y,21,3,1,'#bd5939',teal)
        flag(x+i*40-6,y-119,12)
    box(x-21,y-103,x+21,y,'#b34c37',plum)
    for i in (-20,-15,15,20):
        box(x+i-1,y-101,x+i+1,y,cream)
    for i in (-11,0,11):
        arch(x+i,y,5,19,plum,honey)
        window(x+i,y-55,4,16,True)
    for j in (31,60,99):
        box(x-23,y-j-2,x+23,y-j+2,cream,plum)
    oval(x,y-80,16,16,gold,ink)
    oval(x,y-80,13,13,blue,cream)
    for i in range(12):
        oval(x+round(10*cos(i*pi/6)),y-80+round(10*sin(i*pi/6)),1,1,cream)
    line(light,(x-6,y-85),(x,y-80),(x+6,y-88),w=2)
    for v,a in [(y-103,25),(y-136,16),(y-161,11)]:
        box(x-a//2,v-22,x+a//2,v,wood,ink)
        for i in (-a//3,0,a//3):
            arch(x+i,v-9,2,8,ink,cream)
        poly(teal,(x-a,v),(x-a//2,v-7),(x,v-14),(x+a//2,v-7),(x+a,v),edge=ink)
        line(mint,(x-a+2,v-1),(x,v-13))
        line(gold,(x-a,v),(x+a,v))
    poly(teal,(x-10,y-182),(x-5,y-187),(x-7,y-195),(x,y-211),(x+7,y-195),(x+5,y-187),(x+10,y-182),edge=ink)
    line(mint,(x-5,y-195),(x,y-209))
    oval(x,y-212,3,3,gold,plum)
    flag(x,y-235,12)


def tree(x,y,s,willow=False):
    oval(x,y,s,s//4,'#965547')
    line(plum,(x,y),(x-3,y-s),(x+3,y-s*2),w=max(4,s//3))
    line(wood,(x-2,y),(x-5,y-s),(x+2,y-s*2),w=2)
    for i in (-1,1):
        line(plum,(x,y-s//2),(x+i*s//2,y-s),(x+i*s*2//3,y-2*s),w=3)
    for i,j,z in [(0,0,1),(-.58,.15,.68),(.62,.2,.7),(-.28,-.48,.65),(.3,-.35,.64)]:
        u,v,a=x+int(i*s),y-2*s+int(j*s),round(s*z*.86)
        oval(u,v,a,a,leaf)
        if willow:
            for k in range(u-a,u+a,2):
                b=r(a//2,a*2)
                line(pick([leaf,leaf,moss,grass]),(k,v),(k,v+b),w=2)
                line(moss,(k,v+b+2),(k,v+b+4))
        for k in range(25):
            b=r(2,max(3,a//2))
            m,n=r(-a+b,a-b),r(-a+b,a-b)
            col=leaf if n>0 else moss
            if m+n < -a//3:
                col=grass
            oval(u+m,v+n,b,b,col)
            if col!=leaf:
                for _ in range(4):
                    q,t=u+m+r(-b,0),v+n-r(0,b)
                    line(lime if col==grass else grass,(q,t),(q+r(1,3),t))


def person(x,y,coat,hat=None,face=1):
    scale = 1.55 if y > 360 else 1
    def rect(i,j,u,v,c):
        box(x+round(i*scale),y+round(j*scale),x+round((u+1)*scale)-1,y+round((v+1)*scale)-1,c)
    oval(x+2,y,round(7*scale),round(2*scale),'#723b39')
    for i in (-2,2):
        rect(i-1,-6,i+1,-1,ink)
    rect(-4,-13,4,-6,ink)
    rect(-3,-12,3,-7,coat)
    rect(-3,-11,-3,-9,mix(coat,light,.4))
    rect(-2,-12,1,-12,cream)
    rect(0,-11,0,-10,cream)
    rect(-4,-8,-3,-7,honey)
    rect(3,-8,4,-7,honey)
    rect(-4,-20,4,-13,ink)
    rect(-3,-19,3,-14,plum)
    rect(-2+face,-18,2+face,-14,'#ffb174')
    for i in (-1,2):
        rect(face+i,-17,face+i,-16,ink)
    if hat:
        rect(-4,-22,3,-19,ink)
        rect(-3,-21,2,-20,hat)
        rect(-5,-19,5,-19,hat)


def bunting(x,y,b,v,dip,n):
    pts=[]
    for i in range(n+1):
        t=i/n
        pts.append((round(x+(b-x)*t),round(y+(v-y)*t+4*t*(1-t)*dip)))
    for i,((u,h),(a,k)) in enumerate(zip(pts,pts[1:])):
        poly([red,cream,teal,gold][i%4],(u+1,h),(a-1,k),((a+u)//2-2,(h+k)//2+9))
    line(plum,*pts)


water = '#0a2941'


def quay(path,top,tint='#eab475',height=16):
    # The upper polygon is the pavement. Brick courses follow its waterline.
    poly(tint,*(top+path[::-1]))
    for (x,y),(u,v) in zip(path,path[1:]):
        for i in range(x,u):
            j=round(y+(v-y)*(i-x)/(u-x))
            line(plum,(i,j),(i,j+height))
            for h in range(1,height-3,5):
                if (i+h)%12:
                    line('#925044' if h<height-7 else '#673d43',(i,j+h),(i,j+h+3))
            if not r(0,4):
                a,b=i,j-r(5,35)
                if 0<=a<W and im.getpixel((a,b))==ImageColor.getrgb(tint):
                    line(pick(['#f8ce85','#ca865c']),(a,b),(a+4,b))
    for h,col,w in [(0,plum,6),(-2,'#c58157',4),(-4,cream,2)]:
        line(col,*[(i,j+h) for i,j in path],w=w)


def stall(x,y,c):
    oval(x,y,24,4,'#a85b47')
    box(x-19,y-27,x+19,y-8,plum,ink)
    box(x-20,y-9,x+20,y,wood,ink)
    for i in range(-18,20,6):
        line(honey,(x+i,y-8),(x+i,y-2))
    for i in (-18,18):
        line(cream,(x+i,y-26),(x+i,y-10))
    for i in range(-15,19,7):
        if c==red:
            flowers(x+i,y-11,4)
        else:
            for j in range(r(1,3)):
                oval(x+i,y-11-j*3,4,2,gold,wood)
                line(cream,(x+i-2,y-12-j*3),(x+i+1,y-12-j*3))
    awning(x,y-34,5,c)


def banks():
    box(0,191,W,H,water)
    quay([(0,298),(67,313),(129,316),(190,307),(257,289),(322,262),(366,245),(395,217),(423,195)],[(0,186),(423,186)])
    quay([(528,191),(541,215),(560,249),(640,278),(757,288),(880,287)],[(528,185),(880,185)])
    for x,y,a,f,k,c in [(402,197,10,1,1,wood),(378,205,13,2,2,'#ad5240'),(352,211,12,2,0,'#ce6944'),(325,216,15,2,3,'#467677'),(292,222,16,3,1,'#963e39'),(256,231,17,3,0,'#d67539'),(220,237,17,2,2,'#486479'),(183,244,18,3,1,'#b03932'),(42,257,19,3,0,'#b64431'),(0,265,20,2,1,'#e69049')]:
        house(x,y,a,f,k,c,blue if k%2 else red)
    windmill(115,103,1.08,-.63)
    for i in range(6):
        house(862-i*40,227+i*3,18,2+i%3,i%4,[wood,teal,wine][i%3],blue)
    hall(592,246)
    tree(543,225,12)
    tree(649,254,21)
    tree(392,212,11)
    tree(206,254,17)
    tree(22,282,24,True)
    for x,y in [(54,297),(95,305),(198,293),(265,275),(310,255),(569,256)]:
        lamp(x,y)
    bunting(25,232,95,266,10,8)
    bunting(95,266,198,254,12,10)
    bunting(198,254,265,236,10,8)
    bunting(265,236,310,216,6,6)
    stall(65,278,teal)
    stall(150,284,red)
    stall(237,257,'#428576')
    for x,y,c,h in [(109,287,blue,gold),(122,290,red,None),(173,302,teal,cream),(190,282,red,plum),(245,270,blue,None),(284,256,red,cream),(297,257,teal,None),(344,231,blue,red),(569,241,blue,blue)]:
        person(x,y,c,h,pick([-1,1]))
    for x,y in [(8,302),(73,315),(155,311),(225,296),(287,276),(336,255)]:
        flowers(x,y-4,9)
        box(x-2,y-5,x+2,y+21,wood,ink)
        oval(x,y-5,3,2,cream,plum)


def bridge():
    # The arch frames the distant lock. Use the same curve to build its voussoirs.
    def crown(i):
        return round(213+41*(i/123)**2)
    def soffit(i):
        return round(239+42*(1-sqrt(max(0,1-(i/81)**2))))
    for i in range(-123,124):
        x=440+i
        a,b=crown(i),soffit(i)
        line(plum,(x,a),(x,b+7))
        for j in range(a,b):
            col=('#a04f3e','#b95b40','#ca6b44')[(j//5+i//12)%3]
            if j%5==0 or (i+j//5*6)%12==0:
                col='#91463d'
            if j>b-9:
                col=cream if int(25*asin(max(-1,min(1,i/81))))%6 else wood
            d.point((x,j),col)
    for j,c,w in [(0,plum,7),(-2,honey,5),(-4,cream,2),(-14,plum,2),(-17,ink,2)]:
        line(c,*[(440+i,crown(i)+j) for i in range(-123,124)],w=w)
    for i in range(-120,121,5):
        line(ink,(440+i,crown(i)-17),(440+i,crown(i)-5))
    for i in (-108,-61,61,108):
        x,y=440+i,crown(i)
        box(x-5,y-19,x+5,y,wood,ink)
        box(x-6,y-21,x+6,y-17,cream,plum)
        lamp(x,y-20)
        flowers(x,y,11)
    for x in (342,538):
        box(x-9,248,x+9,282,wine,plum)
        for y in range(249,281,8):
            line(wood,(x-8,y),(x+8,y))
        box(x-11,246,x+11,250,cream,plum)
        box(x-11,278,x+11,283,plum)
    for i in (-29,18,33):
        person(440+i,crown(i)-5,teal if i>0 else red,gold if i==18 else None)
    poly(blue,(430,214),(450,214),(449,230),(440,237),(431,230),edge=gold)
    poly(gold,(434,229),(440,217),(446,229))


def reflect():
    # Displace each reflected scan line, preserving the holes beneath the bridge.
    pixels=im.load()
    key=ImageColor.getrgb(water)
    cols=[mix('#83d9bb','#16647b',min(1,max(0,(j-195)/245))) for j in range(H)]
    surface = im.copy()
    for x in range(W):
        bottom=max(j for j in range(180,H) if pixels[x,j]!=key)
        for j in range(190,H):
            if pixels[x,j]!=key:
                continue
            depth=j-bottom
            glow=exp(-((x-398-12*sin(j*.1))/(28+j*.08))**2)
            c=mix(cols[j],'#ffda78',glow*.84)
            if 0<depth<150:
                u=min(W-1,max(0,x+round(4*sin(j*.9)+3*cos(x*.1+j))))
                v=bottom-1-round(depth*1.1)
                source = surface.getpixel((u,v))
                if source != key:
                    c=mix(c,source,.58*(1-depth/150))
                if depth < 6:
                    c=mix(c,blue,.58)
            pixels[x,j]=c
    for _ in range(3300):
        x,y=r(2,W-16),r(194,H-1)
        c=pixels[x,y]
        if surface.getpixel((x,y)) == key:
            source=pick([blue,teal,mint,'#93efd2',cream] if not 348<x<451 else [cream,light,gold,light,teal])
            line(mix(c,source,pick([.25,.4,.7])),(x,y),(x+r(2,14),y))
    for _ in range(66):
        x,y=r(354,444),r(255,510)
        if surface.getpixel((x,y)) != key:
            continue
        line(light,(x-2,y),(x+3,y))
        if r(0,4)==1:
            line(light,(x,y-2),(x,y+2))


def mallard(x,y,s):
    def p(i,j):
        return x+s*i,y+s*j
    poly(gold,p(-9,-4),p(-13,-3),p(-10,0),p(-7,0),edge=ink)
    oval(*p(-6,-3),4*s,4*s,teal,ink)
    oval(*p(-7,-4),1,1,light)
    poly(cream,p(-9,-1),p(-4,-1),p(-2,3),p(5,3),p(10,0),p(9,5),p(5,8),p(-5,8),p(-9,5),edge=ink)
    oval(*p(1,4),5*s,2*s,'#df843f',wine)
    line(gold,p(-2,3),p(4,3))


def round_window(x,y,a):
    for i,c in [(0,ink),(2,wood),(5,gold),(7,plum),(10,'#ff912a')]:
        oval(x,y,a-i,a-i,c)
    b=a-10
    oval(x,y,b-4,b-4,'#ffe175')
    for i in range(-b,b,8):
        h=int(sqrt(b*b-i*i))
        line(wine,(x+i,y-h),(x+i,y+h))
        line(wine,(x-h,y+i),(x+h,y+i))
    line(ink,(x,y-b),(x,y+b),w=3)
    line(ink,(x-b,y),(x+b,y),w=3)
    for j in range(8):
        oval(x+round((a-4)*cos(pi*j/4)),y+round((a-4)*sin(pi*j/4)),1,1,light)


def sign(x,y):
    # Hand-lettered pub fascia.
    letters={'D':('1110','1001','1001','1001','1001','1001','1110'),
             'E':('1111','1000','1000','1110','1000','1000','1111'),
             'N':('10001','11001','11001','10101','10011','10011','10001'),
             'A':('0110','1001','1001','1111','1001','1001','1001'),
             'T':('11111','00100','00100','00100','00100','00100','00100')}
    box(x-80,y-5,x+80,y+20,wood,ink)
    box(x-78,y-3,x+78,y+18,blue,gold)
    u=x-70
    for ch in 'DE NATTE EEND':
        if ch==' ':
            u+=6
            continue
        for j,row in enumerate(letters[ch]):
            for i,b in enumerate(row):
                if b=='1':
                    box(u+i*2,y+j*2,u+i*2+1,y+j*2+1,cream)
        u+=len(row)*2+3


def inn():
    # An upturned ship's hull turned into a roof. A little lookout overhangs the bank.
    for i in range(15):
        x,y=840-i*3+round(sin(i*.58)*6),98-6*i
        oval(x,y,5+i,4+i//2,'#ffdda6' if i%3 else '#fff0bd')
    box(821,94,849,194,wood,ink)
    for y in range(99,191,6):
        line(wine,(822,y),(848,y))
        line(wine,(830+y%12,y),(830+y%12,y+6))
    for j in (92,100,124):
        box(817,j,853,j+5,'#c45b39',plum)
        line(honey,(818,j+1),(852,j+1))
    poly(plum,(645,225),(742,99),(795,128),(869,224),(883,228),(883,354),(798,369),(646,369),edge=ink)
    poly('#24516a',(731,101),(796,120),(821,172),(858,209),(883,222),(883,256),(803,233),edge=ink)
    for i in range(13):
        u,v=746+i*5,109+i*2
        line('#357f84',(u,v),(u+25,v+57),(u+47,v+89),(u+87,v+119),w=2)
    # Red brick, oak braces, bowed gable and copper trim.
    box(643,224,809,369,'#bd5234',ink)
    for j in range(229,369,6):
        for i in range(644+j%12,795,14):
            box(i,j,i+11,j+3,pick(['#ca6036','#da723b','#984338']))
    profile=[(0,83),(9,103),(25,120),(42,132),(54,148),(58,166),(60,186),(68,203),(83,214),(102,219)]
    bow=[(726-a,b) for a,b in profile[::-1]]+[(726+a,b) for a,b in profile[1:]]
    poly('#823d32',*bow,(804,257),(642,257))
    for j in range(110,249,6):
        width=next((x for x,v in profile if v>=j),80)
        if j>214:
            width=78
        line('#a14a31',(726-width,j),(726+width,j),w=3)
    for i in (648,683,726,769,804):
        line(plum,(i,222 if i in (648,804) else 169 if i!=726 else 104),(i,362),w=9)
        line(wood,(i-2,222 if i in (648,804) else 169 if i!=726 else 104),(i-2,362),w=2)
    for i in (-1,1):
        line(plum,(726+i*15,250),(726+i*70,204),w=7)
        line(honey,(726+i*15,247),(726+i*70,201),w=2)
    for width,col,dy in [(20,ink,3),(16,teal,1),(10,'#368f87',-1),(5,mint,-5),(2,cream,-8),(3,gold,7)]:
        line(col,*[(x,y+dy) for x,y in bow],w=width)
    for i in (-1,1):
        x=726+i*98
        oval(x,216,12,12,teal,ink)
        oval(x,216,9,9,blue,gold)
        oval(x,216,4,4,gold)
    line(ink,(726,100),(726,39),w=3)
    line(gold,(706,69),(746,69),w=3)
    poly(gold,(700,69),(710,64),(710,74))
    oval(726,82,6,6,gold,wine)
    mallard(728,49,2)
    round_window(726,178,34)
    flowers(727,216,26)
    box(697,217,756,223,wood,plum)
    for i in (655,674,778,797):
        window(i,285,8,47,True)
        flowers(i,338,10)
        box(i-10,339,i+9,344,wood,ink)
    for i in (647,777):
        awning(i+11,269,6,red)
    arch(726,365,28,60,plum,ink)
    arch(726,365,23,60,wood,honey)
    arch(726,365,19,60,ink,gold)
    arch(726,360,16,55,'#ff972b',wine)
    line(plum,(726,288),(726,361),w=3)
    for i in (-1,1):
        box(726+i*10-6,315,726+i*10+6,359,wine,ink)
        box(726+i*10-4,318,726+i*10+4,354,wood,plum)
        oval(726+i*5,333,2,2,gold)
    for v in (304,312):
        line(plum,(709,v),(743,v),w=2)
    for i in (718,734):
        line(wine,(i,292),(i,314),w=2)
    for i in range(3):
        box(698-i*4,361+i*5,754+i*4,365+i*5,'#b9653f',ink)
        line(cream,(699-i*4,362+i*5),(753+i*4,362+i*5))
    # Hanging sign with a carved duck, suspended on two chains.
    line(ink,(649,267),(619,239),(573,239),w=5)
    line(gold,(649,266),(619,238),(573,238))
    for i in (584,616):
        line(ink,(i,239),(i,271),w=2)
    oval(600,280,34,29,wood,ink)
    oval(600,280,31,26,blue,gold)
    oval(600,280,28,23,blue,'#4e9e9c')
    mallard(602,277,2)
    for i in range(3):
        line(mint,(584+i*11,295),(591+i*11,295))
    # Copper cupola and half-round bay at the corner.
    poly(wine,(801,246),(875,246),(875,348),(861,362),(825,362),(801,350),edge=ink)
    for i,j in [(812,0),(832,6),(851,6),(869,0)]:
        window(i,259+j,8,56,True)
        flowers(i,320+j,9)
        box(i-9,322+j,i+8,329+j,wood,ink)
    for j in (249,344,349):
        line(ink,(797,j),(824,j+10),(855,j+10),(880,j),w=6)
        line(honey,(797,j-1),(824,j+9),(855,j+9),(880,j-1),w=2)
    poly(blue,(792,244),(803,230),(809,195),(825,178),(840,155),(854,178),(869,195),(875,230),(887,244),(855,254),(823,254),edge=ink)
    for i,c in [(0,teal),(1,'#39998c'),(2,'#216879')]:
        a=795+21*i
        poly(c,(a,243+4*i),(a+10-i*3,230),(a+17-i*5,195),(840,157),(a+30-i*5,195),(a+24,233),(a+21,249),edge=blue)
    for j in (200,217,231,245):
        w=30+(j-200)//3
        line('#6cbaa0' if j!=245 else gold,(840-w,j),(825,j+6),(854,j+6),(840+w,j),w=2)
    line(ink,(840,161),(840,133),w=3)
    oval(840,150,5,5,gold,plum)
    sign(724,244)


def table(x,y):
    oval(x,y,23,5,'#87453a')
    for i in (-17,17):
        line(ink,(x+i,y-11),(x+i,y),w=3)
        oval(x+i,y-10,6,3,honey,ink)
    box(x-3,y-17,x+3,y,wood,plum)
    oval(x,y-16,16,7,wine,ink)
    oval(x,y-19,16,7,honey,ink)
    for i in (-7,3):
        box(x+i-1,y-26,x+i+5,y-21,cream,plum)
        box(x+i,y-27,x+i+3,y-20,gold,plum)
        line(light,(x+i,y-27),(x+i+4,y-27),w=2)


def barrel(x,y):
    oval(x,y,12,4,plum)
    poly(wood,(x-8,y),(x-11,y-15),(x-9,y-25),(x+9,y-25),(x+11,y-15),(x+8,y),edge=ink)
    for i in (-6,0,6):
        line(honey,(x+i,y-24),(x+i*1.3,y-13),(x+i,y-2))
    for j in (5,19):
        line(ink,(x-10,y-j),(x,y-j+2),(x+10,y-j),w=3)
    oval(x,y-25,9,4,honey,ink)
    oval(x,y-25,6,2,wood)


def terrace():
    path=[(474,393),(485,418),(517,442),(570,461),(657,482),(775,508),(880,520)]
    back=[(474,393),(489,366),(521,342),(580,317),(671,286),(880,276)]
    for dy,col in [(31,blue),(26,ink),(22,wine),(14,plum),(5,ink),(0,'#bf693e')]:
        poly(col,*[(i,j+dy) for i,j in back+path[:0:-1]])
    for j in range(300,521,8):
        # Clip plank courses to the deck.
        for i in range(474,W):
            if im.getpixel((i,j))==(191,105,62):
                d.point((i,j),wine)
                d.point((i,j+1),honey)
        for _ in range(12):
            i=r(474,W-1)
            if im.getpixel((i,j-4))==(191,105,62):
                line(pick([honey,wood]),(i,j-4),(i+r(4,16),j-4))
    line(ink,*back,w=4)
    line(cream,*back,w=2)
    for x,y in back[1:4]:
        lamp(x,y)
    tree(876,301,37,True)
    inn()
    barrel(635,367)
    barrel(619,372)
    flowers(619,347,10)
    barrel(864,380)
    person(685,382,red,cream)
    person(742,397,blue,gold,-1)
    person(759,399,teal,None)
    table(552,401)
    table(664,430)
    table(814,448)
    for x,y,c in [(534,396,wine),(569,397,teal),(646,424,red),(682,425,blue),(799,442,teal),(830,441,plum)]:
        person(x,y,c,cream if c==plum else None,1 if x in (534,646,799) else -1)
    for x,y in [(551,379),(815,424)]:
        line(plum,(x,y),(x,y-54),w=4)
        line(honey,(x-1,y),(x-1,y-54))
        for i in range(-3,3):
            col,shade=(red,'#952b34') if i%2 else (light,'#f2a961')
            poly(col,(x,y-58),(x+i*12,y-39),(x+i*12+12,y-39))
            oval(x+i*12+6,y-39,6,4,shade)
        oval(x,y-59,2,2,gold,plum)
    line(cream,*path,w=3)
    for (x,y),(u,v) in zip(path,path[1:]):
        for j in range(7,22,6):
            line(wood,(x,y+j),(u,v+j),w=2)
    posts=path[:4]+[(614,472),(657,482),(716,495),(775,508),(837,516)]
    for (x,y),(u,v) in zip(posts,posts[1:]):
        if x>486:
            line(ink,(x,y-15),((x+u)//2,(y+v)//2-6),(u,v-15),w=3)
            line(honey,(x,y-16),((x+u)//2,(y+v)//2-7),(u,v-16))
    for x,y in posts:
        box(x-5,y-17,x+5,y+31,wood,ink)
        line(honey,(x-3,y-16),(x-3,y+28),w=2)
        oval(x,y-17,5,3,honey,ink)
        for j in (-11,-8,19):
            line(plum,(x-5,y+j),(x+5,y+j),w=2)
        if x in (517,614,775):
            lamp(x,y-19)
        elif x in (570,657,837):
            flowers(x,y-17,16)
    bunting(517,384,614,414,10,9)
    bunting(614,414,775,450,18,14)


def wake(x,y,w):
    for _ in range(w*2):
        u,v=r(-w,w),r(0,20)
        if abs(u)+v<w:
            line(pick([blue,teal,'#19536a',blue]),(x+u,y+v),(x+u+6,y+v))
    for i in (-1,1):
        for _ in range(10):
            v=r(1,10)
            u=x+i*(w-v)+r(-4,6)
            line(pick([light,mint,mint]),(u,y+v),(u+r(1,10),y+v))


def barge():
    # Flower scow with a curved cabin and a leeboard, heading to market.
    wake(258,411,85)
    for i in range(50):
        x,y=r(189,311),r(414,457)
        line(pick(['#2b5361','#23697a','#47625e','#85614a']),(x,y),(x+r(3,17),y))
    for i in range(30):
        x,y=r(122,201),r(403,434)
        line(pick([mint,'#98e6ca',teal]),(x,y),(x+r(3,24),y))
    poly(wine,(158,376),(201,386),(279,384),(344,366),(326,397),(198,404),edge=ink)
    # Pennant and mooring tackle.
    line(plum,(269,390),(269,306),w=4)
    line(honey,(268,390),(268,306))
    line(wine,(204,378),(269,316),(328,375))
    poly(red,(268,307),(257,304),(242,308),(223,304),(231,312),(218,317),(244,319),(257,315),(268,318),edge=wine)
    line(cream,(266,310),(255,308),(242,312),(231,310),w=2)
    oval(269,305,3,3,gold,plum)
    person(180,382,red,blue)
    line(wood,(163,395),(194,365),w=3)
    # Low wooden cabin with a barrel roof and bright round windows.
    box(198,358,248,389,'#bf593b',ink)
    box(204,339,212,361,plum,ink)
    box(202,336,214,340,blue,ink)
    poly(teal,(189,359),(195,350),(209,346),(238,346),(248,350),(256,360),edge=ink)
    line(mint,(193,356),(206,349),(237,349),(249,354),w=2)
    line(gold,(191,359),(255,359),w=2)
    for i in (208,225,241):
        oval(i,373,7,7,blue,plum)
        oval(i,373,5,5,blue,cream)
        line(mint,(i-3,373),(i,370))
    for i in range(258,321,14):
        box(i-7,371,i+7,387,wood,ink)
        flowers(i,369,8,pick([(red,'#ff7381'),('#ffeb92',gold),('#f476a2','#ffbc9b')]))
    rim=[(156,374),(177,382),(218,388),(284,386),(319,379),(341,367),(347,368)]
    poly(blue,*rim,(335,395),(311,409),(273,414),(211,414),(182,406),(163,391),edge=ink)
    for j,c,w in [(0,ink,6),(-1,honey,3),(4,teal,3),(8,mint,1)]:
        line(c,*[(x,y+j) for x,y in rim],w=w)
    line(red,(171,395),(203,406),(272,407),(311,402),(338,388),w=4)
    for x,y in [(186,389),(290,392),(317,384)]:
        oval(x,y+5,5,7,plum,ink)
        oval(x,y+4,3,4,wine,honey)
    poly(wood,(237,387),(255,387),(239,409),(228,411),(224,405),edge=ink)
    line(honey,(238,389),(228,406),(232,407))
    for x in (161,342):
        oval(x,373,4,4,gold,plum)
    for _ in range(32):
        x=r(300,358)
        y=round(414-(x-300)*.3)+r(0,8)
        line(pick([mint,cream,light]),(x,y),(x+r(1,6),y))


def ducks():
    for i,(x,y) in enumerate([(366,466),(395,477),(416,469),(436,480),(462,472)]):
        for j in range(5):
            a=x+r(-7,16)
            line(mint,(a,y+r(4,9)),(a+5,y+7))
        oval(x,y+5,10,2,blue)
        if not i:
            mallard(x,y-2,1)
        else:
            oval(x,y+2,5,3,gold,wine)
            oval(x-4,y-1,3,3,'#ffda57',wine)
            line(honey,(x-8,y),(x-6,y))
            d.point((x-5,y-2),ink)
            line(cream,(x-1,y+1),(x+2,y+1))


def tulip(x,y,s,c):
    line(leaf,(x,y+3),(x,y+5*s),w=s)
    side=pick([-1,1])
    poly(pick([moss,grass]),(x,y+4*s),(x+side*3*s,y+s),(x+side*2*s,y+4*s),(x,y+5*s))
    oval(x,y,s*2,s*2,mix(c,plum,.35),ink)
    poly(c,(x-s*2+1,y-s*3),(x-s,y-s),(x,y-3*s),(x+s,y-s),(x+s*2-1,y-s*3),(x+s*2-1,y),(x,y+s),(x-s*2+1,y))
    line(mix(c,light,.55),(x-s,y-s),(x-s,y+1),w=max(1,s-1))


def bank():
    # Willow and a little fishing stage frame the opposite side of the water.
    for j in range(8):
        x,y=59+9*j,420+5*j
        poly(wood,(x,y),(x+89,y+7),(x+103,y+16),(x+12,y+10),edge=ink)
        line(honey,(x+6,y+2),(x+88,y+9))
    for x,y in [(146,427),(210,466),(115,453)]:
        box(x-5,y-16,x+5,y+21,wood,ink)
        line(honey,(x-3,y-14),(x-3,y+19),w=2)
        oval(x,y-16,5,3,honey,ink)
        for j in range(3):
            line(cream,(x-4,y+j*2-9),(x+4,y+j*2-8))
    barrel(116,443)
    person(177,456,blue,honey)
    line(plum,(177,448),(203,432),(221,425),(242,422),w=2)
    line(cream,(242,422),(274,478))
    oval(274,478,7,2,teal,cream)
    oval(274,476,2,3,red,plum)
    tree(6,456,50,True)
    poly(leaf,(0,406),(64,422),(152,464),(205,497),(266,501),(325,540),(0,540))
    for _ in range(900):
        x,y=r(0,328),r(400,545)
        if y>407+int(.41*x+6*sin(x/28)):
            oval(x,y,r(2,7),r(2,6),pick([moss,grass,leaf,leaf]))
    for x in range(270,351,8):
        y=512+(x-270)//3
        line(leaf,(x,y+11),(x+r(0,13),y-r(8,19)),w=3)
    for j,palette in enumerate([('#ffb212','#ffdb27'),('#f43b3b','#ff6844'),('#fff3bc','#ffc995'),('#ce3678','#ff78a1'),('#f34924','#e92d3c'),(gold,'#ff8b16')]):
        for row in range(2):
            for i in range(0,325,10):
                x=i+r(-4,4)
                y=405+j*24+row*10+int(x*.40+9*sin(x/47))+r(-4,4)
                if y<H+10:
                    tulip(x,y,2 if j<2 else 3,pick(palette))


def main():
    rng.seed(157)
    sky_and_dyke()
    banks()
    bridge()
    reflect()
    terrace()
    barge()
    ducks()
    bank()
    im.resize((W*2,H*2),Image.Resampling.NEAREST).save(OUT)
    print(OUT)


if __name__ == '__main__':
    main()
