"""Oliver's boarding deck, drawn in Paprika pixels."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import random

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / 'assets/art'
OUT = ROOT / 'art/concepts'
ink, steel, gray, dark, orange, gold, ice, blue, white = '#15182d','#acb0b8','#80848c','#343f55','#e8802c','#ffda64','#8cc8fa','#284682','#fffbe1'

def sprite(name):
    return Image.open(ART / (name+'.png')).convert('RGBA')

mc, don, opto, veki, crew, boxes, ship, sword, oliver, dragging = map(sprite, ['player_armor','smokva/donat','skamp/opto','iskra/npcs/veki','engineeria/port_dispatcher','engineeria/supply_crates','oliver/engineerian_warship','oliver/light_sword_b','oliver/oliver','oliver/oliver_dragging'])

def put(im, s, x, y, angle=0, scale=1):
    if scale != 1:
        s = s.resize((s.width*scale,s.height*scale),0)
    if angle:
        s = s.rotate(angle,expand=True,resample=0)
    im.alpha_composite(s,(x-s.width//2,y-s.height//2))

def actor(im, s, x, y):
    ImageDraw.Draw(im).ellipse((x-9,y-3,x+9,y+1),'#293348')
    put(im,s,x,y-s.height//2)

def sky(w,h):
    im = Image.new('RGBA',(w,h),'#0c1024')
    d = ImageDraw.Draw(im)
    r = random.Random(312)
    for _ in range(w*h//145):
        x,y = r.randrange(w),r.randrange(h)
        d.point((x,y),r.choice(['#49598b','#69749a','#515d85',steel,ice]))
        if r.random()<0.03:
            d.line((x-1,y,x+1,y),ice); d.line((x,y-1,x,y+1),white)
    return im

def escort(republic=False):
    im = Image.new('RGBA',(118,64)); d = ImageDraw.Draw(im)
    stripe,body,shade,trim = (gold,'#374472','#242945','#6672a0') if republic else (orange,steel,'#545862','#dee0dc')
    for x in (24,87):
        d.rectangle((x,40,x+6,60),gray,ink); d.rectangle((x-5,58,x+11,62),dark,ink)
    for y in (8,34):
        d.rectangle((83,y,115,y+16),shade,ink); d.rectangle((108,y+2,116,y+14),ink); d.rectangle((112,y+4,114,y+12),stripe)
        for x in range(90,107,4): d.line((x,y+2,x,y+14),gray)
    d.polygon([(25,23),(61,2),(103,2),(83,27)],shade,ink)
    d.polygon([(38,19),(64,5),(95,5),(88,10),(63,10)],stripe)
    d.polygon([(1,34),(14,23),(43,16),(90,16),(103,24),(103,45),(83,54),(27,54),(10,46)],shade,ink)
    d.polygon([(2,33),(15,23),(43,16),(90,16),(101,24),(96,40),(17,40)],body,ink)
    d.line((7,32,18,24,44,18,88,18),trim,2)
    d.polygon([(12,34),(22,26),(43,21),(40,34)],blue,ink)
    for x in (23,30,37): d.line((x,28,x-3,32),ice,2)
    d.line((14,38,95,38),stripe,3)
    for x in range(48,88,8): d.rectangle((x,25,x+5,30),ice,ink)
    d.rectangle((59,32,74,52),shade,ink); d.rectangle((62,34,71,49),ink,stripe)
    d.polygon([(62,50),(71,50),(80,62),(54,62)],gray,ink)
    for y in range(52,62,3): d.line((61-(y-52)//2,y,72+(y-52)//2,y),dark)
    if republic:
        d.polygon([(0,17),(12,26),(12,42),(0,51),(5,34)],stripe,ink)
        d.rectangle((83,17,88,49),stripe,ink)
    return im

local, stolen = escort(), escort(True)

def sparks(im,x,y,w,h,n):
    d = ImageDraw.Draw(im); r = random.Random(x+y)
    for _ in range(n):
        a,b = r.randint(-w,w),r.randint(-h,h)
        d.line((x+a,y+b,x+a+a//8,y+b+b//10),r.choice([orange,gold,white,steel,'#ff7541']),r.choice([1,1,2]))

def tear(im,x,y,big=False):
    d=ImageDraw.Draw(im); r=random.Random(x*9+y); points=[(x,y)]
    for k in range(13):
        x+=r.randrange(-5,5); y+=r.randrange(3,8); points.append((x,y))
    for width,c in [(12,'#793532'),(7,orange),(4,ink)]: d.line(points,c,width if big else max(1,width//3))
    for a,b in points[::3]: d.line((a,b,a-7,b+5,a-13,b+5),ink,2)
    sparks(im,x,y,10,14,18)

def prop(rows):
    colors=dict(zip('KDGSWORYBCL',[ink,dark,gray,steel,white,orange,'#ac4c24',gold,blue,'#4682d2',ice]))
    rows=rows.strip().splitlines()
    im=Image.new('RGBA',(max(map(len,rows)),len(rows)))
    d=ImageDraw.Draw(im)
    for y,row in enumerate(rows):
        for x,c in enumerate(row):
            if c!='.':d.point((x,y),colors[c])
    return im

gantry=prop("""
.KKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKKK.
KYYYKOYYOOOOOOOOOOOOOOOOOOOOYYOKYYYK
KOYOKOOOYOOOOOOYOOOOYOOOOOOYOOOKOYOK
KORRKKKKRRRRRRRRRRRRRRRRRRRRKKKKRROK
KOYRKORK.....KORK..KORK.....KROKORRK
KOYRK.KORK..KORK....KORK..KORK.KORRK
KOYRK..KORKKORK.KKKK.KORKKORK..KORRK
KOYRK...KOOOK..KWWWWK..KOOOK...KORRK
KOYRK....KOK.KKWSSSSWKK.KOK....KORRK
KOYRKKKKKKKKKKSGGGGGGSKKKKKKKKKKORRK
KOOYOOOOOOOOOKWSSDDSSWKOOOOOOOOOORRK
KORRRRRRRRRRRKGGDDDDGGKRRRRRRRRRRROK
KOYRKKKKKKKKKKYYKYYKYYKKKKKKKKKKORRK
KOYRK...KORK.KOYYOOYROK.KROK...KORRK
KOYRK..KORK..KORRRRRROK..KROK..KORRK
KOYRK.KORK....KKKKKKKK....KROK.KORRK
KOYRKKORK......KWKKWK......KROKKORRK
KOYRKORK.......KSKKSK.......KROKORRK
KOYRKK.........KGKKGK.........KKORRK
KODGK..........KWKKWK..........KGDGK
KOYRK.........KKKKKKKK.........KORRK
KOYRK........KYYKYYKYYK........KORRK
KODGK........KOOGWWGOOK........KGDGK
KOYRK........KRRGDDGRRK........KORRK
KOYRK.........KKKSSKKK.........KORRK
KOOOKKK.........KWSK.........KKKOOOK
KYYKYOKK........KGSKK.......KKOYKYYK
KOOORROK.....KKK..KWSK......KORRROOK
KKGDDGKK.....KWSK.KGSK......KKGDDGKK
KWSKKWSK......KWSGGSK.......KSWKKWSK
KDGKKDGK.......KKKKKK.......KGDKKGDK
.KK..KK......................KK..KK.
""")

tug=prop("""
.............KKKK...............
..........KKKOYWYKK.............
.........KLLLLLLCCKK............
........KLLCCCCCCCBKK...........
...KKKKKKCKKKKKKKCWWKK..........
..KSSGGSKCKBLLWWKCWWLKK.........
..KGGDDGKCKBBLWCKCWWLLKK........
..KCCCCCKCKBBBBCKCLLCCKKKKK.....
..KLLLLLKCKKKKKKKCKKKKLLLLLLKK..
..KOCCCCCCCCCCCCCCCCCCCCCCCBBK..
..KRCCCCCCBLLLLLLBCCCCCCCCCWWK..
KKKCCCCCCCBCCCCCCBCCCCCCCCKYYWK.
KSGKKBBBBBBBBBBBBBBBBBBBBBKSSGK.
KKDKBBKKKKKKKBBBBBBBKKKKKKKYKYK.
...KKBKKGGGKKBBBBBBBKKGGGKKKYKK.
....KKKGGSGGKKDDDDDKKGGSGGKKK...
......KGSWSGK.KKKKK.KGSWSGK.....
......KGGDGGK.......KGGDGGK.....
.......KDDDK.........KDDDK......
........KKK...........KKK.......
""")

panel_wires=prop("""
......KKKK.....KKKK.........
......KWSK.....KWSK.........
...KKKKGGKKKKKKKGGKK........
..KWWSSSSSSSSSSSSGGK..KKKK..
..KSGKKKYYKYYKKKKGDK.KSSSK..
..KSGKBBCCKDDKRRDKGKKKGGSSK.
..KSGKBCLKDDYWDDRKGKKSSGGSK.
..KSGKBBKKYLWWLYKKGKKSGYYGSK
..KDGKDDKYYWLLWYKKGKKSYKYGSK
..KDRKRRDKDDLYKDDKGKKSGYYGDK
..KDGKKORKDDDKCKDKGKKGGDDGDK
..KDGKOORKDDKKCLKKGKKGRDDGDK
.KKORKRKDDKOOKCLKKDKKGGGDGDK
KOORKKKDDKOORKCLKKDKKGGDDGDK
KORKDKDDKORKDKCLKKGKKKGDDGDK
KORKGKGGKORKGKCLKGGK.KKGDGDK
.KORKKKKKORKKKCLKKKK..KKDDDK
..KOYK..KORK..KCLK.....KKKK.
..YKWY...KOYK.KCLKK.........
.YWWWY...KWWYLLKWWCK........
..YOY....LYWWLLWWLY.........
.O..Y.....Y.LWWY.L..........
............Y..L............
..............W.............
""")

def deck():
    im = Image.new('RGBA',(550,320),ink); d = ImageDraw.Draw(im)
    for y in range(34,310,14):
        for x in range(-14 if y%28 else 0,550,28):
            d.rectangle((x,y,x+27,y+13),'#4b596e' if (x+y)%5 else '#505f72','#3c495e'); d.point((x+2,y+2),gray)
    for y in (119,224):
        d.line((0,y,550,y),dark,7); d.line((0,y,550,y),gray)
        for x in range(4,550,18): d.line((x,y,x+7,y),ice,2)
    for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]:
        d.rounded_rectangle((x-69,y-37,x+69,y+37),8,'#364357',steel,2)
        for a in range(x-60,x+62,9): d.line((a,y+36,a+4,y+32),orange,3)
        d.ellipse((x-62,y-15,x+63,y+29),'#232b40')
    for x in (22,318,397,524):
        for y in range(131,215,13): d.line((x,y,x,y+6),steel,2)
    for x in (177,351):
        for y in (148,172,196): d.line((x-6,y+4,x,y-2,x+6,y+4),gray,3)
    for y,c in [(0,ink),(3,orange),(6,steel),(8,'#545862'),(28,ink),(30,orange),(33,ink)]: d.rectangle((0,y,549,35),c)
    for x in range(6,535,41):
        d.rectangle((x,10,x+34,25),blue,ink,2); d.rectangle((x+3,12,x+31,20),'#4682d2'); d.line((x+4,13,x+30,13),ice,2)
        d.line((x+9,21,x+16,14),ice); d.line((x+17,10,x+17,24),ink,2)
    for x in (8,162,326,383,536):
        d.rectangle((x-6,1,x+6,52),gray,ink); d.rectangle((x-3,6,x+3,45),blue,ink); d.rectangle((x-8,43,x+8,54),steel,ink); d.line((x-6,48,x+6,48),orange,3)
    for x in (0,540):
        d.rectangle((x,36,x+9,311),gray,ink); d.rectangle((x,139,x+9,201),blue,ink); d.line((x+5,144,x+5,196),ice,2)
    d.rectangle((0,308,549,319),dark,ink); d.line((0,310,549,310),orange,3)
    for x in range(7,540,19): d.rectangle((x,314,x+10,316),steel)
    for x,y in [(26,272),(32,297),(205,279),(228,291),(512,207),(520,182),(364,82),(166,77)]: put(im,boxes,x,y)
    for x in (148,498):
        d.line((x,5,x,25,x-16,25),ink,6); d.line((x,5,x,25,x-16,25),orange,3); d.line((x-16,25,x-16,53),ink,2); d.arc((x-20,48,x-12,57),0,255,gold,2)
    for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]:
        for i in (-1,1):
            for j in (-1,1):
                a=x+i*68; b=y+j*36
                d.line((a-i*14,b,a,b,a,b-j*12),orange,3); d.rectangle((a-2,b-2,a+2,b+2),ice,ink)
    for x in (11,333,388,528):
        for y in (124,212):
            d.rectangle((x-5,y-3,x+5,y+5),dark,ink); d.line((x-3,y,x+3,y),ice,2)
    for x in (8,228,396):
        d.rectangle((x,311,x+138,319),ink)
        for i in range(x,x+130,12): d.line((i,318,i+6,312,i+12,318),gray,2)
    for x in (109,228,446):
        d.rectangle((x,0,x+46,27),dark,ink); d.line((x+1,2,x+45,2),orange,2)
        d.text((x+8,4),{109:'01',228:'02',446:'03'}[x],font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',21),fill=white)
    for x,y in [(22,190),(191,242),(383,126),(298,273)]:
        d.rectangle((x,y,x+28,y+13),gray,ink); d.rectangle((x+2,y+2,x+25,y+9),blue,ink)
        for k in range(5):d.line((x+4+k*4,y+7,x+4+k*4,y+3+k%3),ice if k<4 else gold,2)
        d.line((x+2,y+11,x+26,y+11),orange)
    return im

floor = deck()
def parked(im, broken=False):
    for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]:
        if broken and x==251:
            put(im,local.crop((0,0,59,64)),212,79,-10); put(im,local.crop((59,0,118,64)),292,71,14)
            sparks(im,251,73,21,34,65)
        else: put(im,stolen if (x,y)==(456,268) else local,x,y)

    for tex,x,y in [(gantry,170,102),(gantry,357,81),(tug,206,228),(tug,482,139),(gantry,366,288)]:actor(im,tex,x,y)

def calm():
    im = floor.copy(); parked(im)
    for who,x,y in [(crew,301,126),(crew,488,100),(veki,381,206),(opto,323,218),(don,284,190),(mc,325,175),(crew,510,290)]: actor(im,who,x,y)
    return im.crop((174,126,550,316))

import math
import numpy as np

class View:
    def __init__(self, im, center, distance, focal, elevation):
        self.im=im
        self.d=ImageDraw.Draw(im)
        self.cx,self.cy=center
        self.dist,self.f=distance,focal
        a=math.radians(elevation)
        self.c,self.s=math.cos(a),math.sin(a)

    def half(self,side,x0,y0,gap,pitch,yaw=0):
        a=math.radians(pitch)*side
        b=math.radians(yaw)*side
        def project(x,y,z=0):
            x,y=x-x0,y0-y
            u,v=x*math.cos(b)-y*math.sin(b),y*math.cos(b)+x*math.sin(b)
            X=side*gap+u*math.cos(a)-z*math.sin(a)
            Z=z*math.cos(a)+u*math.sin(a)
            k=self.f/(self.dist+v*self.c-Z*self.s)
            return self.cx+X*k,self.cy-(v*self.s+Z*self.c)*k
        self.p=project

    def polygon(self,pts,col,edge=None):
        self.d.polygon([self.p(*p) for p in pts],col,edge)

    def line(self,pts,col,w=1):
        self.d.line([self.p(*p) for p in pts],col,w)

    def texture(self,tex,pts):
        corners=[self.p(*p) for p in pts]
        l=max(0,int(min(x for x,y in corners))); t=max(0,int(min(y for x,y in corners)))
        r=min(self.im.width,math.ceil(max(x for x,y in corners))); b=min(self.im.height,math.ceil(max(y for x,y in corners)))
        if r<=l or b<=t:return
        mat=[]; target=[]
        for (u,v),(a,c) in zip(corners,[(0,0),(tex.width,0),tex.size,(0,tex.height)]):
            x,y=u-l,v-t
            mat.extend([[x,y,1,0,0,0,-a*x,-a*y],[0,0,0,x,y,1,-c*x,-c*y]])
            target.extend([a,c])
        warp=np.linalg.solve(mat,target)
        self.im.alpha_composite(tex.transform((r-l,b-t),Image.Transform.PERSPECTIVE,warp,0),(l,t))

    def person(self,tex,x,y,scale=1):
        w,h=tex.width*scale/2,tex.height*scale*1.22
        self.texture(tex,[(x-w,y,h),(x+w,y,h),(x+w,y,0),(x-w,y,0)])

    def weapon(self,x,y,angle):
        a=math.radians(angle)
        def point(u,v):
            return (x+u*math.cos(a)-v*math.sin(a),y,12+u*math.sin(a)+v*math.cos(a))
        self.texture(sword,[point(-6,8),point(40,8),point(40,-9),point(-6,-9)])

    def section(self,x,y1,y2,depth):
        self.polygon([(x,y1,0),(x,y2,0),(x,y2,-depth),(x,y1,-depth)],'#512e38',orange)
        step=depth*.46
        for k in range(2):
            z=-depth*.04-step*k
            for j in range(0,y2-y1-1,12):
                y=y1+j; e=min(y+12,y2)
                self.polygon([(x,y,z),(x,e,z),(x,e,z-step),(x,y,z-step)],ink,'#a04c2d')
                self.line([(x,y,z-step),(x,(y+e)/2,z),(x,e,z-step)],'#ec8036')
                if j%48==0:self.line([(x,y+1,z-step*.55),(x,e-1,z-step*.55)],ice,2)
        for z,col,w in [(0,'#e8491e',6),(0,gold,3),(0,white,1),(-depth,orange,2)]:self.line([(x,y1,z),(x,y2,z)],col,w)

    def shuttle(self,x,y,rep=False,split=False):
        body,shade,trim=('#394677','#202946',gold) if rep else (steel,'#525e74',orange)
        for sign in (-1,1):
            def pt(u,v,z):
                if not split:return x+u,y+v,z
                a=math.radians(14*sign)
                return x+sign*10+u*math.cos(a)-z*math.sin(a),y+v+sign*4, z*math.cos(a)+u*math.sin(a)-3
            def poly(points,c,edge=ink):self.polygon([pt(*q) for q in points],c,edge)
            def line(points,c,w=1):self.line([pt(*q) for q in points],c,w)
            if sign<0:
                outline=[(-59,0),(-38,-16),(0,-18),(0,18),(-38,16)]
            else:
                outline=[(0,-18),(31,-18),(51,-11),(51,11),(31,18),(0,18)]
                for v in [-1,1]:
                    poly([(0,v*13,13),(27,v*30,12),(52,v*30,12),(39,v*9,13)],shade)
                    line([(5,v*14,14),(29,v*27,14),(48,v*27,14)],trim,2)
                    poly([(29,v*20-5,16),(55,v*20-5,16),(55,v*20+5,16),(29,v*20+5,16)],body)
                    line([(54,v*20-4,15),(54,v*20+4,15)],trim,3)
            for i,(u,v) in enumerate(outline):
                a,b=outline[(i+1)%len(outline)]
                if v+b>=0 or u==a==0:
                    poly([(u,v,4),(a,b,4),(a,b,22),(u,v,22)],shade)
                    line([(u,v,9),(a,b,9)],trim,2)
            poly([(u,v,22) for u,v in outline],body)
            line([(u,v,22) for u,v in outline[:3]],'#e0e6ea' if not rep else '#7384b2',1)
            if sign<0:
                poly([(-52,0,22),(-35,-11,22),(-25,-11,22),(-25,11,22),(-35,11,22)],blue)
                for j in range(-8,10,5):line([(-39+abs(j)*.7,j,23),(-28,j,23)],ice,2)
                line([(-20,-14,23),(-20,14,23)],trim,4)
                for j in range(-31,0,7):line([(j,17,16),(j+3,17,16)],ice,2)
            else:
                for j in range(10,32,5):line([(j,-10,23),(j,10,23)],shade,2)
                poly([(9,18,4),(19,18,4),(19,18,18),(9,18,18)],ink,trim)
                poly([(9,18,4),(19,18,4),(23,29,0),(5,29,0)],gray)
                for j in (20,23,26):line([(8,j,2),(20,j,2)],dark)
            if split:
                poly([(0,-18,4),(0,18,4),(0,18,22),(0,-18,22)],'#6a2823',gold)
                for v in range(-16,17,6):line([(0,v,5),(0,v,20)],orange,2)
                line([(0,-18,22),(0,18,22)],white,2)

def outside():
    im=sky(376,190); view=View(im,(181,113),300,424,39)
    for i,c in enumerate(['#ffedb9','#dfaa65','#b67346','#8b513e','#613547']):
        view.d.ellipse((227+i*4,-171-i*2,471+i*4,63-i*4),c)
    for side,a,b in [(-1,0,86),(1,86,182)]:
        view.half(side,86,44,23,24,-8)
        half=ship.crop((a,0,b,88))
        for z in range(-20,1):
            tex=half if not z else Image.new('RGBA',half.size,orange if z==-16 else dark if z%6 else ink)
            if z:tex.putalpha(half.getchannel('A'))
            view.texture(tex,[(a,0,z),(b,0,z),(b,88,z),(a,88,z)])
        view.section(86,14,74,20)
        for z in (-6,-12):
            for i in range(7):
                x=86+side*(12+i*7)
                y=next((j for j in range(87,-1,-1) if ship.getpixel((x,j))[3]),44)
                view.line([(x,y,z),(x+side*3,y,z)],ice if z==-6 else gray,2)
    sparks(im,181,125,23,37,43)
    return im

def wreck(late=False):
    im=sky(768,412); view=View(im,(457,211),980,879,42)
    r=random.Random(44)
    for _ in range(110):
        x,y=r.randrange(353,540),r.randrange(90,380)
        view.d.rectangle((x,y,x+r.randint(1,6),y+r.randint(1,3)),r.choice([dark,gray,steel,orange,ink]))
    if late:
        put(im,local,68,322,-27);put(im,local,76,45,24)
    for side,a,b in [(-1,0,350),(1,350,550)]:
        view.half(side,350,160,61,19,3)
        tile=floor.copy(); d=ImageDraw.Draw(tile)
        if late and side<0:
            for x,y in [(205,34),(171,191),(264,240),(325,37)]:tear(tile,x,y,True)
            for path in [[(0,0),(110,0),(98,59),(119,106),(72,124),(0,96)],[(0,222),(83,210),(131,257),(154,320),(0,320)],[(241,0),(263,0),(256,110),(246,200),(240,124)],[(350,221),(334,232),(321,272),(288,320),(350,320)]]:
                d.line(path,orange,6);d.line(path,white,3);d.polygon(path,'#00000000')
        tile=tile.crop((a,0,b,320))
        for z in range(-41,1,2):
            shade=Image.new('RGBA',tile.size,orange if z==-33 else dark if z%8!=7 else ink)
            shade.putalpha(tile.getchannel('A'))
            view.texture(shade,[(a,0,z),(b,0,z),(b,320,z),(a,320,z)])
        view.texture(tile,[(a,0),(b,0),(b,320),(a,320)])
        u=154 if late and side<0 else a; v=288 if late and side<0 else b
        for x in range(u,v-14,15):
            view.line([(x,320,-30),(x+7,320,-6),(x+14,320,-30)],gray,2)
            view.line([(x+3,320,-36),(x+11,320,-36)],ice,2)
        view.section(350,0,221 if late and side<0 else 320,41)
        lo=111 if late and side<0 else a
        view.texture(floor.crop((lo,0,b,36)),[(lo,36,36),(b,36,36),(b,36,0),(lo,36,0)])
        for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]:
            if a<x<b and not (late and x<150):view.shuttle(x,y,x==456 and y==268,late and x==251)
        if side<0:
            view.person(gantry,166,100,1.3);view.person(panel_wires,332,105)
            if not late:view.person(tug,205,235)
            if late:
                view.person(oliver,284,184);view.weapon(289,184,39);view.person(opto,326,192)
            else:
                for s,x,y in [(don,155,192),(crew,288,118),(crew,95,145)]:view.person(s.rotate(90,expand=True),x,y)
                view.person(mc,201,178);view.person(dragging,299,178);view.person(opto,319,261)
        else:
            view.person(veki,449,222);view.person(tug,481,141);view.person(gantry,370,287,1.15);view.person(panel_wires,367,67)
        for y in (22,98,165,216 if late else 298):
            x1,y1=view.p(350,y);sparks(im,int(x1),int(y1),15,21,21)
    return im

def strike(stage=1):
    wide=stage==1
    im=sky(376 if wide else 166,190 if wide else 204)
    view=View(im,(192 if wide else 82,98 if wide else 110),482,485 if wide else 524,51)
    view.half(-1,251,123,0,19,3)
    tile=floor.crop((0,0,350,320));d=ImageDraw.Draw(tile)
    if stage==0:
        d.rectangle((237,0,265,211),'#92413e');d.line((251,0,251,210),'#ff8360',2)
    else:
        d.polygon([(237,0),(265,0),(256,110),(246,200),(240,124)],ink,orange,3)
        d.line((238,0,243,122,246,196),gold,2)
    view.texture(tile,[(0,0),(350,0),(350,320),(0,320)])
    view.texture(floor.crop((0,0,350,36)),[(0,36,36),(350,36,36),(350,36,0),(0,36,0)])
    view.section(350,0,320,41)
    view.shuttle(86,76);view.person(gantry,166,100,1.3);view.shuttle(251,76,split=stage>0)
    view.person(panel_wires,332,105)
    if stage==0:
        view.person(mc,251,145);view.person(oliver,269,199);view.weapon(263,199,112)
    else:
        if stage!=2:
            for w,c in [(15,'#763539'),(10,orange),(6,gold),(3,white)]:view.line([(251,4,0),(251,201,0)],c,w)
        for y in [76,195]:
            x1,y1=view.p(251,y,18 if y==76 else 0);sparks(im,int(x1),int(y1),16,14,24)
        view.person(mc,223,181 if stage==2 else 148);view.person(oliver,269,198);view.weapon(263,198,219 if stage==2 else 155)
    return im

def rescue(im):
    im=im.crop((256,141,632,331)); d=ImageDraw.Draw(im)
    for y,l in [(-10,65),(-5,96),(3,80),(9,45)]: d.line((209-l,79+y+10,209,79+y),'#e2bb4d',2)
    actor(im,mc,221,90)
    tint=Image.new('RGBA',im.size); ImageDraw.Draw(tint).ellipse((199,56,243,100),(255,219,64,76)); im.alpha_composite(tint)
    d.line((206,70,236,86),white,2)
    for radius,c in [(23,'#e6aa36'),(21,'#ffec66')]: d.ellipse((221-radius,78-radius,221+radius,78+radius),outline=c,width=2)
    d.arc((204,61,238,95),193,259,white,3)
    return im

if __name__ == '__main__':
    board=Image.new('RGB',(1600,2050),'#181c30'); pen=ImageDraw.Draw(board)
    def text(x,y,s,size=21,c=white):
        font=ImageFont.truetype('/usr/share/fonts/truetype/lato/Lato-Bold.ttf',size)
        pen.text((x,y),s,font=font,fill=c,anchor='lt')

    def panel(im,x,y):
        board.paste(im.resize((im.width*2,im.height*2),0),(x,y)); pen.rectangle((x-1,y-1,x+im.width*2,y+im.height*2),None,'#586581')

    text(32,23,'OLIVER    /    THE BOARDING DECK',36,gold)
    text(1130,33,'ENGINEERIA     •     WARSHIP     /     550 × 320',20,ice)
    pen.line((32,79,1568,79),'#495570',2)
    text(32,104,'01    After the meeting',25,gold); text(816,104,'02    The first cut',25,gold)
    panel(calm(),32,145); panel(outside(),816,145)
    text(32,544,'Veki: “We actually made it.”     Donat: “You sound surprised.”')
    text(816,544,'The bow and stern dip toward each other at the break.')
    text(32,601,'03    The broken hangar',25,gold); text(1044,605,'Y AXIS    /    19° down at each cut       •       3° of turn in plan',17,ice)
    scene=wreck(); panel(scene,32,644)
    text(32,1485,'Oliver walks in from the breach. The MC stands between him and Donat.'); text(975,1485,'Veki reaches the stolen escort on the stern.')
    text(32,1544,'04    Through the escort',25,gold); text(816,1544,'05    Across the gap',25,gold)
    panel(strike(),32,1585); panel(rescue(wreck(True)),816,1585)
    text(32,1985,'The MC steps aside. Oliver’s vertical strike slices the ship behind them.')
    text(816,1985,'Opto sends the MC to Veki in a shield bubble. He stays with Oliver.')
    board.save(OUT/'oliver_boarding_concept.png')


    def overview():
        im=floor.copy(); parked(im)
        for who,x,y in [(crew,97,128),(crew,488,100),(veki,381,206),(opto,323,218),(don,284,190),(mc,325,175),(crew,510,290),(crew,64,298),(crew,212,106)]:actor(im,who,x,y)
        return im

    board=Image.new('RGB',(1600,2474),'#181c30'); pen=ImageDraw.Draw(board)
    text(32,23,'OLIVER    /    WHAT THE SWORD LEAVES BEHIND',35,gold)
    text(1260,34,'BOARDING DECK     /     02',20,ice)
    pen.line((32,79,1568,79),'#495570',2)
    panel(overview(),32,108)
    for i,(x,y,title,desc) in enumerate([(18,165,'From the assembly hall',['The Lastans return through','the port door after meeting','the commander.']),(355,166,'The first cut',['The sword passes between','bays 02 and 03. Veki is on','the far side of the break.']),(251,76,'Bay 02',['The parked escort stands','directly behind the MC when','Oliver lifts his sword.']),(456,268,'The way out',['The stolen Republic escort','stays on the engine half.'])]):
        a,b=32+x*2,108+y*2; yy=113+i*162
        pen.ellipse((a-17,b-17,a+17,b+17),ink,gold,2); text(a-6,b-8,str(i+1),20,gold)
        text(1174,yy,str(i+1)+'   '+title,24,gold)
        for j,line in enumerate(desc): text(1174,yy+40+j*28,line,21)
    for y in range(110,742,21):pen.line((732,y,732,y+10),'#ff9369',3)
    for i,(title,stage,line) in enumerate([('01    Oliver takes aim',0,'The MC stands in the red lane.'),('02    One step to the left',3,'The blade passes straight through bay 02.'),('03    The opening',2,'The MC closes in while the blade is stuck.')]):
        x=32+519*i
        text(x,796,title,24,gold); im=strike(stage); board.paste(im.resize((498,612),0),(x,842)); text(x,1476,line,21)
    text(32,1544,'04    The last patch of floor',26,gold)
    text(879,1549,'Bays 01 and 02 are gone or split. The stolen escort is still in reach.',21,ice)
    panel(wreck(True),32,1590)
    text(32,2434,'Oliver: “Do you understand what you’ve just done?”',21,white)
    text(1010,2434,'Opto: “Yeah. Saved my friend.”',21,gold)
    board.save(OUT/'oliver_boarding_damage.png')
