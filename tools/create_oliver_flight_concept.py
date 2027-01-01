"""Oliver's entrance and attacks on the level boarding deck."""
from PIL import Image, ImageDraw, ImageFont
from random import Random
import math
from create_oliver_boarding_concept import (OUT, sky, floor, local, stolen, oliver, dragging, sword,
    mc, opto, don, veki, crew, gantry, tug, panel_wires, put, actor, sparks, ink, white, gold,
    ice, steel, orange, dark, gray)


def debris(im, x, y, w, h, count):
    r = Random(87+x)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        a, b = x+r.randrange(-w,w), y+r.randrange(-h,h)
        size = r.randrange(1,6)
        d.polygon([(a,b),(a+size,b-2),(a+size+2,b),(a+1,b+size//2)],r.choice([gray,steel,dark,orange,ink]))


def armed(im, x, y, angle, crouch=False):
    body = oliver.crop((0,0,24,32)) if crouch else oliver
    put(im,body,x,y-body.height//2)
    pivot = Image.new('RGBA',(84,84))
    pivot.alpha_composite(sword,(36,34))
    put(im,pivot,x+(6 if -90<angle<90 else -6),y-(6 if crouch else 10),angle)


def edge(im, x, top, height, sign):
    d = ImageDraw.Draw(im); r = Random(432+x)
    for y in range(top,top+height):
        j = r.randint(0,3)
        for k,c in [(12,'#713542'),(7,'#c24b20'),(4,orange),(2,r.choice([gold,white]))]:
            d.line((x+sign*(j+k),y,x,y),c)
    for y in range(top+15,top+height,47):
        for k in (0,5):
            d.line((x,y+k,x-8*sign,y+k+4,x-12*sign,y+k+2,x-17*sign,y+k+12),dark if k else gray,2)
        sparks(im,x-13*sign,y+14,12,10,12)
    for y in (top+46,top+height-60): put(im,panel_wires,x+sign*11,y)


def panorama():
    im = sky(768,350); d=ImageDraw.Draw(im)
    for j,c in enumerate(['#ffedb9','#dfaa65','#b67346','#8b513e','#613547']):
        d.ellipse((392+j*4,-204+j,702+j*4,74-j*5),c)
    debris(im,460,175,82,168,114)
    deck=floor.copy()
    for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]:
        put(deck,stolen if (x,y)==(456,268) else local,x,y)
    for obj,x,y in [(gantry,170,102),(tug,206,228),(tug,482,139),(gantry,374,284)]: actor(deck,obj,x,y)
    for who,x,y in [(don,186,191),(crew,91,136),(crew,284,116)]:put(deck,who,x,y,90)
    actor(deck,mc,235,174);actor(deck,opto,296,235);actor(deck,veki,450,207)
    for a,b,x in [(0,350,18),(350,550,550)]:
        im.alpha_composite(deck.crop((a,0,b,320)),(x,12))
        for j in range(x,x+b-a-10,12):d.line((j,333,j+5,340,j+10,333),gray,2)
        d.line((x,341,x+b-a-1,341),dark,3)
    edge(im,367,12,320,-1);edge(im,550,12,320,1)
    put(im,stolen,470,94)
    for y in (80,106):d.line((528,y,545,y),gold,2)
    armed(im,416,164,-48)
    return im


def arrival(stage):
    im=sky(166,112)
    debris(im,83,56,82,56,22)
    if stage==0:
        put(im,stolen,84,78);armed(im,76,45,-28)
    elif stage==1:
        put(im,stolen,165,33); im.alpha_composite(floor.crop((320,83,350,195)),(0,0));edge(im,29,0,112,-1)
        armed(im,83,59,-48)
    else:
        im.alpha_composite(floor.crop((210,110,350,222)),(0,0));edge(im,139,0,112,-1)
        actor(im,mc,21,76); put(im,dragging,90,57);sparks(im,118,76,11,4,14)
        ImageDraw.Draw(im).line((119,77,132,77),orange)
    return im


def flames(im,x,y):
    d=ImageDraw.Draw(im);r=Random(x)
    for k in range(7):
        a=x+r.randint(-11,11);h=r.randint(6,23)
        for c,b in [('#bc391c',1),(orange,.7),(gold,.42)]:
            d.polygon([(a-4,y),(a-2,y-h*b*.6),(a+3,y-h*b),(a+5,y)],c)


def attacks(wave):
    im=sky(376,180);im.alpha_composite(floor.crop((0,0,350,180)));edge(im,349,0,180,-1)
    d=ImageDraw.Draw(im)
    if not wave:
        put(im,local,86,76);actor(im,gantry,168,102)
        put(im,local.crop((0,0,59,64)),212,80,-9);put(im,local.crop((59,0,118,64)),292,71,13)
        for width,c in [(18,'#943d2a'),(11,orange),(6,gold),(3,white)]:d.line((251,0,251,156),c,width)
        sparks(im,251,76,20,37,44);sparks(im,251,151,15,12,26)
        actor(im,mc,211,137);armed(im,269,157,167,True)
    else:
        for x in (86,251):
            put(im,local.crop((0,31,118,64)),x,94)
            put(im,local.crop((0,0,118,31)),x-6,50,-7 if x==86 else 9)
            for k,c in enumerate([orange,gold,white]):d.line((x-51,75+k,x+50,75+k),c)
            sparks(im,x,74,45,9,38);flames(im,x+22,73)
        put(im,gantry.crop((0,16,36,32)),170,91);put(im,gantry.crop((0,0,36,16)),158,58,27)
        debris(im,168,74,23,16,15)
        for col,w in [('#e88b26',10),(gold,6),(white,3)]:d.arc((26,-196,570,348),159,201,col,w)
        for j in range(7):
            part=mc.crop((0,j*3,16,j*3+3));part.putalpha(part.getchannel('A').point(lambda p:p//2))
            put(im,part,198+(-2 if j%2 else 2),93+j*3)
            d.line((183+j%3,93+j*3,191+j%3,93+j*3),'#66f8ff' if j%2 else '#ff66dd',2)
        armed(im,320,106,108)
    return im


def leap(stage):
    im=floor.crop((90,107,256,239));d=ImageDraw.Draw(im)
    put(im,tug,141,121)
    if stage<2:
        x,y=(129,102) if not stage else (80,95)
        d.ellipse((x-13,y-4,x+13,y+4),'#262a40')
        if stage==0:
            for i in range(4):d.line((117+7*i,86,115+7*i,97),steel)
            debris(im,128,102,17,5,10);armed(im,126,83,117);actor(im,mc,60,101)
        else:
            d.ellipse((38,74,118,116),outline='#ff7650',width=2)
            d.ellipse((48,79,108,111),outline='#e3a057')
            armed(im,80,60,112);actor(im,mc,26,99)
            for j in (0,5,9):d.line((36,91+j,46,91+j),ice)
    else:
        r=Random(76)
        for j in range(14):
            a=j*math.tau/14
            pts=[(79+math.cos(a)*u,95+math.sin(a)*u*.6+r.randint(-3,3)) for u in (14,33,45,55)]
            d.line(pts,ink,3);d.line(pts[:3],orange)
        crater=[(78+math.cos(a*.34)*r.randrange(29,40),94+math.sin(a*.34)*r.randrange(13,20)) for a in range(19)]
        mask=Image.new('L',im.size);ImageDraw.Draw(mask).polygon(crater,255);im.paste(sky(*im.size),(0,0),mask)
        d.line(crater+[crater[0]],orange,3);d.line(crater+[crater[0]],gold)
        d.polygon([(78,78),(105,67),(116,86),(104,104),(80,94)],dark,gray)
        debris(im,78,87,52,22,32);sparks(im,77,98,36,16,37)
        actor(im,mc,25,103);armed(im,97,88,228,True)
    return im


board=Image.new('RGB',(1600,2352),'#14192b');pen=ImageDraw.Draw(board)
def text(x,y,s,n=21,c=white):
    f=ImageFont.truetype('/usr/share/fonts/truetype/lato/Lato-Bold.ttf',n)
    assert f.getlength(s)+x<1590,s
    pen.text((x,y),s,font=f,anchor='lt',fill=c)

def frame(im,x,y,k):
    w,h=im.width*k,im.height*k
    board.paste(im.resize((w,h),0),(x,y));pen.rectangle((x-1,y-1,x+w,y+h),outline='#52617a')

text(32,23,'OLIVER    /    FLIGHT AND THE JUMP STRIKE',38,gold)
text(1138,34,'ENGINEERIA     /     BOARDING DECK',22,ice)
pen.line((32,82,1568,82),'#576686',2)
text(32,106,'01    Across the breach',26,gold);text(932,111,'“It’s First Istrator Oliver. We’re doomed.”   —   Engineerian officer',20)
frame(panorama(),32,150,2)
for i,(title,caption) in enumerate([('Lift off','Oliver rises from his own escort.'),('Flight','He crosses the gap upright, sword down.'),('Landing','The tip scrapes the deck as he walks.')]):
    x=32+i*519;text(x,880,title,24,ice);frame(arrival(i),x,918,3);text(x,1274,caption)
text(32,1340,'02    Horizontal wave',26,gold);text(816,1340,'03    Vertical cut',26,gold)
frame(attacks(True),32,1384,2);frame(attacks(False),816,1384,2)
text(32,1765,'The MC phases through the wave. It cuts two escorts and a crane.',20)
text(816,1765,'The MC sidesteps. The blade splits the escort in bay 02.',20)
text(32,1824,'04    Jump strike',26,gold);text(933,1829,'Watch the shadow. Leave the landing area. Then close in.',20,ice)
for i,caption in enumerate(['Oliver springs off the deck.','His shadow marks the impact point.','The sword sticks in the broken floor.']):
    x=32+i*519;frame(leap(i),x,1872,3);text(x,2289,caption)
board.save(OUT/'oliver_flight_concept.png')
