#!/usr/bin/python3
"""Proposed independent transfer station: overview, connected rooms and boarding sequence.

Concept art only. No station name, new owner design, interior of Sevina's ship or boss fight
is settled here. Uses the approved character/ship PNGs. Run with /usr/bin/python3.
"""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'art/concepts'
BG = '#211c31'
PANEL = '#302b40'
INK = '#141421'
TEXT = '#f0e8d5'
MUTED = '#beb5ce'
GOLD = '#efc451'
TEAL = '#6dd9c4'
RED = '#f08c86'
STEEL = '#697784'
RUST = '#a5684c'
FLOOR = '#a59c88'
FONTS = '/usr/share/fonts/truetype/dejavu/DejaVuSans'

def font(n, bold=False):
    return ImageFont.truetype(FONTS + ('-Bold' if bold else '') + '.ttf', n)


def text(im, xy, value, size=20, color=TEXT, bold=False):
    ImageDraw.Draw(im).text(xy, value, font=font(size, bold), fill=color)


def paragraph(im, xy, value, width, size=19, color=MUTED):
    d = ImageDraw.Draw(im)
    x,y = xy
    line = ''
    for word in value.split():
        test = (line + ' ' + word).strip()
        if d.textlength(test, font=font(size)) > width:
            text(im, (x,y), line, size, color)
            y += size + 9
            line = word
        else:
            line = test
    if line:
        text(im, (x,y), line, size, color)
    return y + size + 9


def heading(im, title, subtitle, number):
    text(im,(32,22), 'PAPRIKA / CHAPTER CONCEPT',16,GOLD,True)
    text(im,(32,52), title,34,TEXT,True)
    text(im,(32,102),subtitle,18,MUTED)
    text(im,(1480,24),number,32,GOLD,True)


def tag(im, xy, value, color=GOLD, size=16):
    d=ImageDraw.Draw(im)
    f=font(size,True)
    b=d.textbbox((0,0),value,font=f)
    x,y=xy
    d.rectangle((x-5,y-3,x+b[2]+6,y+b[3]+4),fill=INK)
    d.text((x,y),value,font=f,fill=color)


def number(im, xy, n, scale=1):
    d=ImageDraw.Draw(im); x,y=xy; r=11*scale
    d.ellipse((x-r,y-r,x+r,y+r),fill=GOLD,outline=INK,width=2)
    f=font(13*scale,True); t=str(n)
    box=d.textbbox((0,0),t,font=f)
    d.text((x-(box[2]-box[0])/2,y-(box[3]-box[1])/2-box[1]),t,font=f,fill=INK)


def arrow(im, pts, color=TEAL, width=3, dashed=False):
    d=ImageDraw.Draw(im)
    for a,b in zip(pts,pts[1:]):
        if dashed:
            dx,dy=b[0]-a[0],b[1]-a[1]; dist=math.hypot(dx,dy)
            for start in range(0,int(dist),12):
                stop=min(start+6,dist)
                d.line((a[0]+dx*start/dist,a[1]+dy*start/dist,a[0]+dx*stop/dist,a[1]+dy*stop/dist),fill=color,width=width)
        else:
            d.line((a,b),fill=color,width=width)
    a,b=pts[-2:]; ang=math.atan2(b[1]-a[1],b[0]-a[0])
    d.polygon([b,(b[0]-12*math.cos(ang-.4),b[1]-12*math.sin(ang-.4)),(b[0]-12*math.cos(ang+.4),b[1]-12*math.sin(ang+.4))],fill=color)


def sprite(im, path, foot, scale=1):
    s=Image.open(ROOT/path).convert('RGBA')
    if scale != 1:
        s=s.resize((round(s.width*scale),round(s.height*scale)),Image.Resampling.NEAREST)
    im.alpha_composite(s,(round(foot[0]-s.width/2),round(foot[1]-s.height)))


def ship(im, kind, xy, scale=1):
    paths={'lasta':'assets/art/otpornik/lasta.png','republic':'assets/art/smokva/kizaru_ship_side.png','sokoli':'assets/art/rock77/sokoli_ship.png'}
    sprite(im,paths[kind],xy,scale)


def stars(w,h,seed=77):
    im=Image.new('RGBA',(w,h),INK); d=ImageDraw.Draw(im); r=random.Random(seed)
    for i in range(w*h//1900):
        x,y=r.randrange(w),r.randrange(h)
        d.point((x,y),fill=r.choice(['#43405b','#6f6581','#b5a9c1']))
    return im


def octagon(box,cut=12):
    x,y,X,Y=box
    return [(x+cut,y),(X-cut,y),(X,y+cut),(X,Y-cut),(X-cut,Y),(x+cut,Y),(x,Y-cut),(x,y+cut)]


# The same room coordinates and doors are used on the overview and cutaway.
ROOMS = [
 ('Service workshop',(75,305,195,395),'#8d998c'),
 ('Dock office',(200,305,290,374),'#c2af8b'),
 ('Canteen',(215,212,315,290),'#bfa28b'),
 ('Bunks',(115,203,203,279),'#aca597'),
 ('Cargo court',(330,262,452,380),'#a5a38b'),
 ('Pump room',(322,397,429,466),'#8eaa9e'),
 ('Owner office',(346,177,439,239),'#bc9d81'),
 ('Control loft',(457,162,547,235),'#879eac'),
 ('Sokoli lock',(349,61,453,139),'#8faaa3'),
 ('Holding rooms',(471,67,577,143),'#b1a18e'),
 ('Inspection',(479,272,595,364),'#baaa88'),
 ('Crane bay',(615,230,733,383),'#8497a2'),
 ('Republic lock',(616,124,716,200),'#929cb0'),
]
# Door pair names are explicit in the legend below.
DOORS = {
 1:((75,350),(58,350)),
 2:((195,338),(200,338)),
 3:((243,305),(243,290)),
 4:((203,244),(215,244)),
 5:((290,345),(330,345)),
 6:((315,254),(330,280)),
 7:((384,380),(384,397)),
 8:((384,239),(384,262)),
 9:((439,208),(457,208)),
 10:((402,139),(402,177)),
 11:((453,103),(471,103)),
 12:((526,143),(526,162)),
 13:((526,235),(526,272)),
 14:((595,318),(615,318)),
 15:((665,230),(665,200)),
 16:((716,160),(747,160)),
 17:((142,395),(142,429)),
 18:((465,249),(465,235)),
}
LEGEND=[
 '1  Lasta service berth ↔ workshop',
 '2  Workshop ↔ dock office',
 '3  Dock office ↔ canteen',
 '4  Canteen ↔ crew bunks',
 '5  Dock office ↔ cargo court',
 '6  Canteen ↔ cargo court (back stairs)',
 '7  Cargo court ↔ pump room',
 '8  Cargo court ↔ owner office',
 '9  Owner office ↔ control loft',
 '10 Owner office ↔ Sokoli lock',
 '11 Sokoli lock ↔ holding rooms',
 '12 Holding rooms ↔ control loft (ladder)',
 '13 Control loft ↔ inspection (stairs)',
 '14 Inspection ↔ crane bay (sealed tube)',
 '15 Crane bay ↔ Republic lock',
 '16 Republic lock ↔ ship docking collar',
 '17 Workshop ↔ pumps (service tunnel)',
 '18 Pumps ↔ control loft (maintenance stair)',
]


def crate(d,x,y,w=14,h=13):
    d.rectangle((x,y,x+w,y+h),fill=RUST,outline=INK)
    d.line((x+2,y+2,x+w-2,y+h-2),fill='#d19965',width=2)
    d.line((x+w-2,y+2,x+2,y+h-2),fill='#714b42')


def plant(d,x,y):
    d.rectangle((x-3,y,x+4,y+5),fill=RUST,outline=INK)
    for dx,dy in [(-4,-5),(3,-7),(-1,-10)]:
        d.ellipse((x+dx-3,y+dy-3,x+dx+4,y+dy+4),fill='#647e5e')


def station(cutaway=False):
    im=stars(800,520); d=ImageDraw.Draw(im)
    # Branching utility pipes and trusses follow an irregular chain of modules.
    for a,b in [((142,370),(376,435)),((376,435),(673,336)),((142,238),(399,99)),((399,99),(665,165))]:
        d.line((a,b),fill='#34424d',width=12)
        d.line((a,b),fill='#62757b',width=3)
    # Service walk under the public rooms; it has a second entrance from pumps.
    tunnel=[(142,382),(142,429),(288,429),(288,435),(330,435)]
    d.line(tunnel,fill='#3b414b',width=22)
    d.line(tunnel,fill='#9eaa9f',width=12)
    # A narrow enclosed maintenance passage bypasses the owner's office.
    bypass=[(425,435),(465,435),(465,249),(465,235)]
    d.line(bypass,fill='#3b414b',width=22)
    d.line(bypass,fill='#9eaa9f',width=12)
    for yy in range(243,270,5):
        d.line((459,yy,471,yy),fill='#5d747a',width=2)
    for a,b in DOORS.values():
        d.line((a,b),fill=INK,width=26)
        d.line((a,b),fill='#596773',width=20)
        d.line((a,b),fill='#a0a89e',width=12)
    for idx,(name,box,floor) in enumerate(ROOMS):
        x,y,X,Y=box
        shadow=[(a,b+8) for a,b in octagon(box)]
        d.polygon(shadow,fill='#202637')
        d.polygon(octagon(box),fill='#414e5b',outline=INK,width=2)
        inner=(x+5,y+5,X-5,Y-5)
        d.polygon(octagon(inner,8),fill=floor,outline='#d0c6ab')
        # Floor tile seams.
        for tx in range(x+16,X-10,16):
            d.line((tx,y+12,tx,Y-12),fill='#8b887e')
        for ty in range(y+16,Y-10,16):
            d.line((x+12,ty,X-12,ty),fill='#8b887e')
        # Conduits, lamps and rivets.
        d.line((x+14,y+7,X-14,y+7),fill='#d8bb70',width=2)
        for tx in range(x+18,X-12,22):
            d.rectangle((tx,y+1,tx+3,y+3),fill='#c1c6c4')
        for xx in [x+10,X-14]:
            d.rectangle((xx,Y-8,xx+4,Y-5),fill='#d8e3b4')
        if not cutaway:
            # Raised weathered roofs with ducts, skylights, patch repairs.
            roof=(x+9,y+11,X-9,Y-17)
            d.polygon(octagon(roof,7),fill=['#678b82','#876b5d','#747e91'][idx%3],outline='#c0b99e')
            for ty in range(y+19,Y-20,10):
                d.line((x+18,ty,X-18,ty),fill='#4a5f63')
            d.rectangle((x+22,y+18,x+42,y+30),fill='#263c50',outline='#c6beaa')
            for xx in range(x+25,x+42,5):
                d.line((xx,y+19,xx,y+29),fill='#8aa8b7')
            d.rectangle((X-34,Y-36,X-17,Y-24),fill='#626a70',outline=INK)
            for tx in range(X-32,X-18,3):d.line((tx,Y-34,tx,Y-26),fill='#b6b5a5')
            if idx%2==0: d.rectangle((x+15,Y-32,x+28,Y-20),fill=RUST)
        else:
            furnish(d,name,box)
    # Courtyard remains open on the overview: containers and cloth awnings.
    if not cutaway:
        d.rectangle((342,279,437,361),fill='#999682')
        for x,y in [(347,284),(365,284),(419,291),(417,310),(347,342),(368,342)]:crate(d,x,y)
        d.polygon([(346,273),(387,273),(383,289),(344,289)],fill='#b3aa71',outline=INK)
    # Open thresholds show where the numbered passages actually enter rooms.
    for n,(a,b) in DOORS.items():
        if n in (16,18):
            continue
        for px,py in (a,b):
            d.rectangle((px-5,py-5,px+5,py+5),fill='#b6af98')
    # Lived-in station details: laundry, stacked drums, hanging lamps and cable reels.
    d.line((130,285,192,286),fill='#9aa49a')
    for xx,col in [(135,'#ac7158'),(152,'#c6bda2'),(172,'#73948c')]:
        d.polygon([(xx,286),(xx+10,286),(xx+12,297),(xx+3,297)],fill=col,outline=INK)
    for xx,yy in [(205,391),(219,394),(298,187),(309,190),(742,329),(743,345)]:
        d.rectangle((xx,yy,xx+8,yy+12),fill='#6d8a85',outline=INK)
        d.ellipse((xx,yy-3,xx+8,yy+3),fill='#9aaca0',outline=INK)
        d.line((xx+1,yy+7,xx+7,yy+7),fill='#c4b48a')
    for xx,yy in [(306,308),(445,241),(605,371),(99,401)]:
        d.line((xx,yy,xx,yy-17),fill='#7b8584',width=2)
        d.line((xx,yy-17,xx+9,yy-17),fill='#7b8584',width=2)
        d.rectangle((xx+6,yy-16,xx+12,yy-12),fill='#f0cf78',outline=INK)
    for xx,yy in [(95,292),(297,400)]:
        d.ellipse((xx,yy,xx+13,yy+9),fill='#6d665c',outline=INK)
        d.arc((xx+3,yy+2,xx+10,yy+7),0,300,fill='#bfa26e',width=2)
    # Props outside, separate tanks, dish, cooling radiators, battered signage.
    for x,y in [(92,167),(116,163),(140,169)]:
        d.ellipse((x,y,x+17,y+30),fill='#889b9a',outline=INK)
        d.line((x+4,y+7,x+13,y+7),fill='#d6ccb1',width=2)
    d.line((492,161,486,139),fill=STEEL,width=4)
    d.pieslice((468,121,499,143),0,180,fill='#b3bab5',outline=INK)
    for x,y in [(300,155),(750,270),(450,440)]:
        d.line((x,y,x+15,y+35),fill='#8b9b99',width=3)
        d.rectangle((x-20,y-12,x+22,y+6),fill='#294d66',outline=STEEL)
        for dx in range(-16,22,6):d.line((x+dx,y-10,x+dx,y+4),fill='#518296')
    # Crane rails; sealed compartment runs only between inspection and ship.
    for yy in [297,339]:d.line((578,yy,769,yy),fill='#293646',width=6)
    d.line((627,270,627,352),fill='#d3a54d',width=5)
    d.line((627,270,724,270),fill='#d3a54d',width=5)
    for xx in range(633,720,12):d.line((xx,270,xx+10,281),fill='#765a39',width=2)
    d.line((702,272,702,298),fill='#a8b6ba',width=2)
    # Docking collars.
    for box in [(25,332,75,368),(380,24,423,65),(715,143,778,178)]:
        d.rectangle(box,fill='#596a78',outline=INK,width=2)
        x,y,X,Y=box
        for xx in range(x+4,X,8):d.line((xx,y+3,xx,Y-3),fill='#9aa8a7')
    # Worker life remains visible even on the roof sheet.
    for x,y in [(211,383),(306,294),(441,382),(89,399)]:plant(d,x,y)
    for x,y in [(286,390),(304,391),(457,384),(465,394)]:crate(d,x,y,10,9)
    return im


def furnish(d,name,box):
    x,y,X,Y=box
    if name=='Service workshop':
        d.rectangle((x+12,y+14,X-12,y+25),fill='#685845',outline=INK)
        for xx in range(x+17,X-15,13):d.line((xx,y+16,xx+6,y+22),fill='#d2c7a9',width=2)
        d.ellipse((x+18,Y-32,x+39,Y-12),fill='#4d5964',outline=INK)
        crate(d,X-32,Y-33);crate(d,X-32,Y-18)
    elif name=='Dock office':
        d.rectangle((x+15,y+20,X-17,y+29),fill='#79614d',outline=INK)
        d.rectangle((x+18,y+15,x+29,y+22),fill='#b9cdd2',outline=INK)
        d.rectangle((X-24,Y-27,X-13,Y-12),fill='#6a7b79',outline=INK)
    elif name=='Canteen':
        for xx in [x+20,x+61]:
            d.rectangle((xx,y+29,xx+22,y+42),fill='#977154',outline=INK)
            for yy in [y+23,y+46]:d.rectangle((xx+6,yy,xx+16,yy+4),fill='#594f4e')
        d.rectangle((x+13,y+10,X-12,y+18),fill='#a5aaa2',outline=INK)
        for xx in range(x+18,X-13,16):d.ellipse((xx,y+11,xx+5,y+16),fill='#d2c9ae')
    elif name=='Bunks':
        for xx in [x+13,X-29]:
            for yy in [y+14,y+43]:
                d.rectangle((xx,yy,xx+18,yy+23),fill='#496765',outline=INK)
                d.rectangle((xx+2,yy+2,xx+16,yy+7),fill='#dfd6b8')
    elif name=='Cargo court':
        for xx,yy in [(x+12,y+15),(x+32,y+15),(X-29,y+15),(X-29,y+35),(x+14,Y-26),(x+34,Y-26)]:crate(d,xx,yy)
        d.rectangle((X-40,Y-32,X-14,Y-17),fill='#6b7f8a',outline=INK)
        d.line((x+52,y+14,x+52,Y-14),fill='#d6bd6e',width=2)
    elif name=='Pump room':
        for xx in [x+13,X-35]:
            d.ellipse((xx,y+13,xx+22,Y-13),fill='#597679',outline=INK)
            d.line((xx+11,y+13,xx+11,Y-13),fill='#b4c5b6',width=3)
        d.line((x+13,Y-15,X-12,Y-15),fill='#c19c5a',width=3)
    elif name=='Owner office':
        d.rectangle((x+20,y+15,X-20,y+29),fill='#8b6149',outline=INK)
        d.rectangle((X-31,Y-25,X-13,Y-12),fill='#4e5a6b',outline=INK)
        for xx in range(x+12,x+38,8):d.rectangle((xx,Y-23,xx+5,Y-13),fill='#c8a963')
    elif name=='Control loft':
        d.line([(x+14,y+22),(x+14,y+13),(X-14,y+13),(X-14,y+35)],fill='#465b69',width=9)
        for xx in range(x+18,X-12,14):d.rectangle((xx,y+10,xx+8,y+15),fill='#8fd6b9')
        d.rectangle((x+35,Y-28,x+49,Y-14),fill='#5e5149',outline=INK)
    elif name=='Holding rooms':
        d.line((x+51,y+7,x+51,Y-7),fill='#495561',width=3)
        for xx in [x+12,x+64]:
            for yy in [y+15,y+43]:d.rectangle((xx,yy,xx+24,yy+12),fill='#7b726c',outline=INK)
        d.rectangle((x+43,y+32,x+58,y+44),fill=FLOOR)
    elif name=='Inspection':
        # The detachable compartment contains benches and two separate doors.
        d.rounded_rectangle((x+17,y+16,X-17,Y-16),radius=8,fill='#b8bca7',outline=INK,width=2)
        for yy in [y+22,Y-29]:d.rectangle((x+28,yy,X-27,yy+6),fill='#6b7b75',outline=INK)
        d.rectangle((x+18,y+40,x+24,y+53),fill=TEAL)
        d.rectangle((X-24,y+40,X-18,y+53),fill=RED)
    elif name=='Crane bay':
        for xx in [x+12,X-28]:
            for yy in [y+16,Y-30]:crate(d,xx,yy)
        d.rectangle((x+40,y+17,x+60,y+30),fill='#465a69',outline=INK)
    else:
        for xx in [x+12,X-27]:crate(d,xx,Y-27)
        d.line((x+15,y+15,X-15,y+15),fill='#d4bd74',width=3)


def overview():
    im=Image.new('RGBA',(1600,1510),BG)
    heading(im,'THE INDEPENDENT TRANSFER STATION','Proposed location / no final station name / Sokoli first, Republic arrives during the investigation','01')
    m=station(False).resize((1600,1040),Image.Resampling.NEAREST)
    im.alpha_composite(m,(0,155))
    # Ship locations outside the module cluster.
    ship(im,'lasta',(133,1145),.9)
    ship(im,'sokoli',(804,295),1.1)
    ship(im,'republic',(1390,285),1.05)
    labels=[((110,720),'A  LASTA SERVICE BERTH'),((235,905),'WORKSHOP'),((400,750),'DOCK OFFICE'),((420,560),'CANTEEN'),((220,505),'CREW BUNKS'),((660,925),'PUMPS / LOWER ROUTE'),((680,685),'CARGO COURT'),((687,485),'OWNER OFFICE'),((914,440),'CONTROL LOFT'),((930,315),'HOLDING ROOMS'),((670,365),'SOKOLI PRIVATE BERTH'),((970,820),'SEALED INSPECTION MODULE'),((1230,935),'CRANE / LOADING BAY'),((1200,555),'REPUBLIC BERTH')]
    for xy,t in labels:tag(im,xy,t,size=15)
    arrow(im,[(170,1030),(100,940),(100,865)],TEAL,4,True)
    arrow(im,[(1240,220),(1395,220),(1495,425)],GOLD,4,True)
    tag(im,(1080,150),'B  REPUBLIC ARRIVES LATER',GOLD,16)
    arrow(im,[(1110,790),(1300,790),(1495,790),(1495,490)],RED,4,True)
    tag(im,(1200,835),'C  COMPARTMENT TAKEN',RED,15)
    for n in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18]:
        a,b=DOORS[n]; number(im,(int((a[0]+b[0])),int((a[1]+b[1])+155)),n)
    # Narrative footer, three balanced columns.
    y=1230
    for x,title,body in [
      (32,'A / EXPLORE','Veki stays aboard. MC, Opto and Olgra enter through the service berth. Workers, a canteen and cargo offices remain in ordinary use.'),
      (565,'B / THE FALSE DEAL','The owner has sold Sevina control of the doors and crane. Her payment is bait: the Republic intends to kill the Sokoli and the children.'),
      (1090,'C / TAKE THEM ALIVE, FOR NOW','A small group reaches Veki. Sevina takes the rest aboard as shields against the Lasta, then attempts to leave. Pursuit ends at boarding.')]:
        text(im,(x,y),title,19,GOLD,True)
        paragraph(im,(x,y+38),body,475,19)
    text(im,(32,1466),'Concept only • Ship positions illustrate successive moments, not simultaneous arrivals • Door numbers match sheet 02',16,MUTED)
    return im


def levels():
    im=Image.new('RGBA',(1600,2030),BG)
    heading(im,'ROOMS, ROUTES & THE LOADING TRICK','Roofs removed / numbered links match the overview / room shapes and route details proposed for approval','02')
    m=station(True).resize((1600,1040),Image.Resampling.NEAREST)
    im.alpha_composite(m,(0,140))
    for name,box,col in ROOMS:
        x,y,X,Y=box
        tag(im,(x*2+13,y*2+147),name.upper(),size=13)
    for n,(a,b) in DOORS.items():number(im,(int(a[0]+b[0]),int(a[1]+b[1])+140),n)
    # Lower bypass line is a physically drawn service tunnel, not an extra floor.
    arrow(im,[(275,932),(275,1000),(575,1000),(575,1010),(662,1010)],TEAL,3,True)
    tag(im,(290,1035),'SERVICE TUNNEL: WORKSHOP ↔ PUMPS',TEAL,14)
    tag(im,(53,1110),'SHORT ROUTE: office → court → owner → holding rooms',GOLD,16)
    tag(im,(53,1140),'LONG ROUTE: workshop → pumps → maintenance stair → loft → holding rooms',TEAL,16)
    arrow(im,[(865,1010),(930,1010),(930,650)],TEAL,3,True)
    # Connection list.
    for i,line in enumerate(LEGEND):
        col=i//9; row=i%9
        text(im,(32+col*780,1205+row*30),line,18,TEXT)
    # Cut-through drawings at larger readable scale.
    text(im,(32,1480),'CUT-THROUGH A / THE CONTROL LOFT',20,GOLD,True)
    d=ImageDraw.Draw(im)
    d.rectangle((32,1522,766,1780),fill=PANEL)
    d.polygon([(60,1630),(175,1600),(375,1600),(420,1640),(420,1738),(60,1738)],fill='#6c746f',outline=INK,width=3)
    d.rectangle((92,1624,373,1730),fill='#c2b498')
    d.rectangle((405,1550,710,1638),fill='#737e8b',outline=INK,width=4)
    d.rectangle((422,1565,694,1623),fill='#bcb49c')
    d.line((370,1727,433,1634),fill='#a8b8bb',width=5)
    for yy in range(1640,1725,14):d.line((405-(yy-1640)*.65,yy,425-(yy-1640)*.65,yy),fill='#e1d5ba',width=3)
    for xx in [448,495,542]:d.rectangle((xx,1580,xx+25,1595),fill='#75c3b6',outline=INK)
    sprite(im,'assets/art/rock77/olgra.png',(240,1728),2)
    tag(im,(105,1650),'HOLDING ROOMS',size=16)
    tag(im,(440,1530),'DOOR + CRANE CONTROLS',size=15)
    number(im,(389,1662),12)
    paragraph(im,(42,1794),'Olgra hears spoken voices through the wall. A ladder reaches the loft; the console gives the owner control of the transfer doors.',710,18)
    text(im,(814,1480),'CUT-THROUGH B / DETACHABLE COMPARTMENT',20,GOLD,True)
    d.rectangle((812,1522,1568,1780),fill=PANEL)
    d.line((840,1730,1540,1730),fill='#697c8a',width=12)
    for xx in range(840,1540,30):d.line((xx,1720,xx+15,1744),fill='#b29151',width=3)
    d.rectangle((850,1590,1100,1718),fill='#59747b',outline=INK,width=4)
    d.rectangle((868,1605,1082,1699),fill='#bdb9a3')
    for xx in range(895,1060,44):
        d.ellipse((xx,1640,xx+12,1653),fill='#d7a884',outline=INK)
        d.rectangle((xx,1653,xx+12,1677),fill='#697c9d',outline=INK)
    d.rectangle((1065,1580,1107,1720),fill='#4f5d6a')
    d.line((865,1558,1410,1558),fill='#d3ae59',width=7)
    d.line((978,1558,978,1587),fill='#bdc4be',width=4)
    arrow(im,[(1130,1660),(1260,1660)],RED,5)
    ship(im,'republic',(1410,1723),.95)
    tag(im,(861,1530),'INSPECTION ROOM',size=15)
    tag(im,(1260,1750),'REPUBLIC DOCK',size=15)
    number(im,(1150,1710),14)
    paragraph(im,(822,1794),'The room itself travels along sealed loading rails. The crew saves a small group through its service door before the other door shuts.',710,18)
    text(im,(32,1940),'Two viable routes; narrow doors are deliberate encounter points, not accidental collision traps.',18,TEXT)
    text(im,(32,1974),'Owner appearance, exact child count per group, final station name and room dimensions remain unapproved.',17,MUTED)
    return im


def frame(im,x,y,n,title,body):
    d=ImageDraw.Draw(im)
    d.rectangle((x,y,x+744,y+474),fill=PANEL)
    text(im,(x+16,y+13),f'{n:02d} / {title}',21,GOLD,True)
    paragraph(im,(x+16,y+340),body,709,18)
    return (x+16,y+56,x+728,y+320)


def scene_floor(im,box):
    d=ImageDraw.Draw(im); x,y,X,Y=box
    d.rectangle(box,fill='#222536')
    d.rectangle((x,y+160,X,Y),fill='#8d9285')
    for xx in range(x,X,28):d.line((xx,y+160,xx,Y),fill='#727e79')
    d.line((x,y+160,X,y+160),fill='#c4b994',width=4)


def sequence():
    im=Image.new('RGBA',(1600,1720),BG)
    heading(im,'THE DOUBLE-CROSS & BOARDING','Chapter beats through first contact with Sevina’s ship / no ship interior or boss encounter designed here','03')
    # 1 explore
    b=frame(im,32,155,1,'FIND THE CHILDREN','The Sokoli are already docked. Olgra hears real speech through walls; the player follows clues. Republic arrival follows investigation progress, not a hidden timer.')
    scene_floor(im,b); x,y,X,Y=b; d=ImageDraw.Draw(im)
    d.rectangle((x+400,y+45,x+420,Y),fill='#566676')
    for path,xx in [('art/concepts/source/player.png',x+100),('assets/art/skamp/opto.png',x+180),('assets/art/rock77/olgra.png',x+260)]:sprite(im,path,(xx,Y-15),2)
    for xx in [x+485,x+535]:
        d.ellipse((xx,y+130,xx+16,y+146),fill='#caa17f')
        d.rectangle((xx,y+146,xx+16,y+174),fill='#9b7c94')
    tag(im,(x+450,y+60),'“When can we go?”',TEAL,16)
    for off in [0,12,24]:d.arc((x+340-off,y+105-off,x+400+off,y+166+off),110,250,fill=TEAL,width=2)
    tag(im,(x+32,y+20),'MC + OPTO + OLGRA',size=16)
    # 2 inspection
    b=frame(im,824,155,2,'SEVINA ARRIVES WITH A PLAN','Miško presents the inspection and final payment. Sevina has secretly bought the doors and crane controls. She intends to kill the sellers and children, not recruit them.')
    scene_floor(im,b); x,y,X,Y=b
    for path,xx in [('assets/art/ambar/flasta.png',x+95),('assets/art/ambar/pjeskers.png',x+175),('assets/art/republic/sevina.png',x+405),('assets/art/republic/clerk_admin.png',x+490),('assets/art/dvornik/dvornik_plain.png',x+570)]:sprite(im,path,(xx,Y-15),2)
    for xx in [x+265,x+300]:crate(d,xx,Y-42,28,24)
    tag(im,(x+20,y+20),'DISPLAYED GOLD ≠ COMPLETED PAYMENT',size=15)
    tag(im,(x+385,y+85),'REPUBLIC ADMIN ESCORT',size=14)
    # 3 split
    b=frame(im,32,652,3,'SOME CHILDREN REACH VEKI','The rescue opens a service exit. A small group gets away before the doors close. The compartment carrying the remaining children is loaded into the Republic ship.')
    scene_floor(im,b); x,y,X,Y=b
    ship(im,'lasta',(x+110,Y-8),.8)
    d.rectangle((x+370,y+80,x+650,Y-12),fill='#627c82',outline=INK,width=4)
    for xx in range(x+390,x+640,52):d.rectangle((xx,y+96,xx+29,y+120),fill='#c1c7ae',outline=INK)
    arrow(im,[(x+345,y+196),(x+240,y+196)],TEAL,4)
    for xx,yy in [(x+235,Y-16),(x+275,Y-24),(x+315,Y-17)]:
        d.ellipse((xx-5,yy-31,xx+5,yy-21),fill='#d4a184',outline=INK)
        d.rectangle((xx-5,yy-20,xx+5,yy-6),fill='#8b87ab',outline=INK)
        d.line((xx-3,yy-6,xx-3,yy),fill='#334153',width=3)
        d.line((xx+3,yy-6,xx+3,yy),fill='#334153',width=3)
    arrow(im,[(x+450,y+50),(x+650,y+50)],RED,4)
    tag(im,(x+350,y+15),'REMAINING CHILDREN → REPUBLIC',RED,14)
    tag(im,(x+20,y+20),'RESCUED GROUP',TEAL,15)
    # 4 betrayal
    b=frame(im,824,652,4,'SELLERS TRAPPED; HOSTAGES TAKEN','Republic Admins attack the Sokoli as the ship departs. The Sokoli fight for themselves. Sevina keeps the children alive only while they deter the Lasta’s cannons.')
    scene_floor(im,b); x,y,X,Y=b
    d.rectangle((x+280,y+40,x+308,Y),fill='#525e6d')
    for yy in range(y+50,Y,19):d.line((x+283,yy,x+305,yy),fill='#b58367',width=4)
    sprite(im,'assets/art/ambar/flasta.png',(x+135,Y-12),2)
    sprite(im,'assets/art/kizaru/mladen.png',(x+365,Y-12),2)
    ship(im,'republic',(x+545,Y-12),.85)
    tag(im,(x+14,y+10),'SOKOLI STILL HOSTILE',RED,14)
    tag(im,(x+333,y+20),'CHILDREN = TEMPORARY SHIELDS',RED,14)
    # 5 chase
    b=frame(im,32,1149,5,'CATCH THE REPUBLIC SHIP','Veki pursues. Turbo closes the gap; armour protects the approach. Cannons disable clearly identified external weapons or propulsion. Never fire into the hostage section.')
    x,y,X,Y=b; im.alpha_composite(stars(X-x,Y-y,14),(x,y)); d=ImageDraw.Draw(im)
    ship(im,'lasta',(x+145,Y-25),.85)
    ship(im,'republic',(x+515,Y-43),1.1)
    d.polygon([(x+32,Y-82),(x-2,Y-94),(x+14,Y-77),(x-3,Y-59),(x+34,Y-67)],fill=TEAL)
    d.rectangle((x+505,Y-116,x+565,Y-83),outline=RED,width=3)
    tag(im,(x+430,y+18),'HOSTAGE SECTION: DO NOT FIRE',RED,14)
    arrow(im,[(x+230,Y-115),(x+360,Y-115),(x+399,Y-97)],TEAL,3,True)
    tag(im,(x+25,y+22),'TURBO / PLAYER STEERS',TEAL,15)
    # 6 boarding
    b=frame(im,824,1149,6,'BOARDING: CHAPTER DESIGN STOPS HERE','Disable escape, match speed and connect to an external service entry away from the children. MC, Opto and Olgra cross; Veki stays with the rescued group on the Lasta.')
    x,y,X,Y=b; im.alpha_composite(stars(X-x,Y-y,18),(x,y)); d=ImageDraw.Draw(im)
    ship(im,'lasta',(x+140,Y-12),1)
    ship(im,'republic',(x+520,Y-12),1)
    d.line((x+245,Y-50,x+399,Y-50),fill='#798b91',width=13)
    d.line((x+245,Y-57,x+399,Y-57),fill=TEAL,width=2)
    for path,xx in [('art/concepts/source/player.png',x+285),('assets/art/skamp/opto.png',x+323),('assets/art/rock77/olgra.png',x+362)]:sprite(im,path,(xx,Y-48),1)
    tag(im,(x+186,y+18),'EXTERNAL BOARDING CONNECTION',TEAL,15)
    tag(im,(x+335,y+65),'NO INTERIOR / BOSS DESIGN YET',size=14)
    text(im,(32,1666),'Proposed staging: inspection module, partial rescue, station betrayal, pursuit and safe boarding. No gameplay files changed.',17,MUTED)
    return im


def main():
    for name,make in [('transfer_station_concept',overview),('transfer_station_concept_levels',levels),('transfer_station_concept_sequence',sequence)]:
        image=make().convert('RGB')
        path=OUT/(name+'.png')
        image.save(path)
        print(path.relative_to(ROOT),image.size)


if __name__=='__main__':
    main()
