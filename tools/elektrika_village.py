"""Alderstream's tramway, river works and market gardens."""
from math import hypot, sin
from PIL import Image, ImageDraw
import create_elektrika_concept as a
from create_elektrika_concept import INK, WOOD, OAK, COPPER, BRASS, CREAM, JADE, LEAF, SKY, put
from build_flagship_world import Area

MILLS=[(268,90),(403,97),(519,89),(604,98),(727,97),(73,695),(861,698)]
TRACK=[(350,605),(92,605),(52,565),(52,316),(85,283),(196,283),(590,283),(872,283),(910,321),(910,418),(910,568),(873,605),(720,605),(350,605)]
STOPS=[0,5,6,9,12]


def car(vertical=False):
    w=26 if vertical else 54
    im=Image.new('RGBA',(w,46));d=ImageDraw.Draw(im)
    m=w//2
    for x in [6,w-8]:d.ellipse((x-4,38,x+4,45),INK);d.ellipse((x-2,40,x+2,43),BRASS)
    d.rounded_rectangle((1,15,w-2,41),4,WOOD,INK,2)
    d.rectangle((3,29,w-4,38),JADE,INK)
    for y in (16,30,38):d.line((3,y,w-4,y),BRASS)
    for x in range(4,w-7,9):
        d.rectangle((x,18,x+7,28),SKY,INK);d.line((x+1,25,x+6,20),CREAM,2)
    d.rectangle((m-4,18,m+4,40),OAK,INK);d.rectangle((m-3,19,m+3,28),a.DEEP,BRASS)
    for x in [6,w-7]:d.ellipse((x-2,32,x+2,36),CREAM,BRASS)
    d.rounded_rectangle((0,10,w-1,16),3,COPPER,INK);d.line((2,12,w-3,12),BRASS)
    d.line((m,10,m-7,5,m,1,m+7,5,m,10),INK,2);d.line((m-5,1,m+5,1),OAK,2)
    return im


def wagon():
    im=Image.new('RGBA',(54,34));d=ImageDraw.Draw(im)
    d.line((0,28,5,22,32,22),INK,3)
    for x in (2,6,10):d.line((x,23,x-2,31),WOOD,2)
    d.rectangle((12,14,49,26),LEAF,INK,2);d.rectangle((33,11,47,21),COPPER,INK)
    for x in range(35,47,3):d.line((x,13,x,18),WOOD)
    d.line((13,17,13,4,30,4,30,17),WOOD,2);d.rectangle((10,1,33,5),JADE,INK)
    d.rectangle((15,6,28,15),SKY,INK);d.line((16,12,22,7),CREAM,2)
    for x,r in [(19,8),(43,6)]:
        y=33-r
        for k,c in [(r,INK),(r-2,BRASS),(r-3,WOOD),(2,COPPER)]:d.ellipse((x-k,y-k,x+k,y+k),c)
    return im


def landscape(im):
    d=ImageDraw.Draw(im)
    for x,end in [(105,297),(410,810)]:
        d.rounded_rectangle((x-9,632,end+9,720),9,'#7fa44e',JADE)
        for y in range(644,717,16):
            d.line((x,y,end,y),WOOD,11);d.line((x,y-3,end,y-3),OAK,5)
            if x==410 and y==676:continue
            for u in range(x,end,9):
                v=y+int(2*sin(u))
                d.polygon([(u,v),(u-4,v-6),(u,v-4),(u+3,v-8),(u+3,v-2)],LEAF,JADE)
                d.line((u,v-2,u+2,v-5),a.LIME,2);d.ellipse((u-2,v-3,u,v),a.PINK if x==105 else BRASS)
    for x in (310,398,826):
        d.line((x,634,x,721),WOOD,7);d.line((x,634,x,721),SKY,3)
    for x,y in [(120,84),(124,64)]:
        d.line((x,y,149,y,149,79,213,79),INK,9);d.line((x,y,149,y,149,79,213,79),COPPER,6);d.line((x,y-2,149,y-2),BRASS,2)
    d.rectangle((142,39,227,86),'#ab5840',INK,2)
    for y in range(43,85,5):
        d.line((145,y,224,y),WOOD)
        for x in range(146+y%2*5,225,10):d.line((x,y,x,y-4),WOOD)
    for x in [162,203]:
        d.rounded_rectangle((x-15,44,x+15,84),10,INK,BRASS,2)
        a.wheel(d,x,66,12,True)
        d.ellipse((x-5,45,x+5,54),CREAM,INK);d.line((x,51,x+3,47),WOOD)
    d.polygon([(136,41),(149,23),(216,23),(232,41)],JADE,INK);d.line((137,40,230,40),BRASS,3)
    for x in range(149,217,7):d.line((x,24,x-5,38),LEAF,2)
    for x in (150,213):d.line((x,23,x,12),WOOD,3);d.line((x-4,15,x+4,15),BRASS,3)
    for x,y in [(164,89),(198,91),(421,714),(829,737),(230,740)]:a.flowers(d,x,y,32,28)
    for (x,y),(u,v) in zip(TRACK,TRACK[1:]):
        n=hypot(u-x,v-y);dx,dy=(u-x)/n,(v-y)/n
        for k in range(0,int(n),8):
            p,q=x+k*dx,y+k*dy
            d.line((p-7*dy,q+7*dx,p+7*dy,q-7*dx),'#a78459',3)
        for t in [-4,4]:
            line=(x-t*dy,y+t*dx,u-t*dy,v+t*dx)
            d.line(line,WOOD,3);d.line(line,'#e1d7ae')
        for k in range(0,int(n),100):
            p,q=x+k*dx,y+k*dy
            d.line((p-12,q+3,p-12,q-43,p,q-43),WOOD,2);d.line((p-14,q-38,p-10,q-38),BRASS,3)
        d.line((x,y-43,u,v-43),WOOD)
    for i in STOPS:
        x,y=TRACK[i];x+=16 if i!=9 else -16
        d.line((x,y,x,y-31),INK,3);d.rounded_rectangle((x-7,y-32,x+7,y-18),3,JADE,BRASS,2)
        d.line((x-3,y-28,x+3,y-28),CREAM,2);d.line((x,y-28,x,y-22),CREAM,2)


def finish(im,live):
    if live:return
    for x in (162,203):a.wheel(ImageDraw.Draw(im),x,66,11)
    put(im,car(),498,609);put(im,wagon(),575,681)
    for i,(x,y) in enumerate(LOCALS.values()):put(im,a.village.villagers()[i%6],x,y)


LOCALS={'farmer':(394,661),'botanist':(197,407),'mechanic':(782,398),'keeper':(235,84),'baker':(715,556),'tailor':(176,562),'swimmer':(797,207),'gardener':(300,411),'pupil':(477,427),'driver':(612,552)}


def alderstream():
    scenery=[];blocks=[]
    im=a.town(scenery,blocks)
    mask=Image.new('L',im.size);d=ImageDraw.Draw(mask)
    d.rectangle((40,72,920,739),255)
    d.line([(97,-12),(100,87),(155,110),(252,123),(353,138),(482,123),(550,117),(634,126),(716,150),(767,160)],0,48,joint='curve')
    d.line([(170,115),(168,145),(135,166),(131,208)],0,20)
    d.ellipse((700,94,910,254),0);d.rectangle((788,188,808,262),255);d.rectangle((336,90,365,182),255)
    for rect in blocks+[(411,381,478,416),(478,122,530,171),(92,634,305,719),(407,634,817,719),(109,539,147,554),(648,530,684,546)]:d.rectangle(rect,0)
    points={'town_entry':(350,709),'meadow':(350,733),'lab_door':(198,246),'west_door':(110,247),'smith_door':(581,224),'drink':(444,423),**LOCALS}
    for i in STOPS:
        x,y=TRACK[i];points['tram_'+str(i)]=(x+16 if i!=9 else x-16,y+5)
    # Leave tree cover behind the HUD so the player can see the falls and generators.
    ridge=96
    forest=a.field(im.width,im.height+ridge)
    brush=ImageDraw.Draw(forest)
    for y in range(10,110,16):
        for x in range(-5,980,19):a.tree(brush,x+y%13,y,1,(x+y)%11==0)
    a.water(brush,[(134,-6),(111,40),(97,96)],46,120)
    forest.alpha_composite(im,(0,ridge))
    floor=Image.new('L',forest.size);floor.paste(mask,(0,ridge))
    return Area(forest,floor,{key:(x,y+ridge) for key,(x,y) in points.items()},
                [(y+ridge,x,img) for y,x,img in scenery])


def workshop(lab):
    name='lab' if lab else 'smith'
    im=Image.new('RGBA',(336,248),'#172e36');d=ImageDraw.Draw(im)
    for y in (38,148):
        room,_=a.village.room(304,85,'wood' if y==38 else 'stone');im.alpha_composite(room,(16,y))
        for x in range(25,312,43):
            d.rectangle((x,y-14,x+29,y+7),SKY,WOOD,3);d.line((x+14,y-13,x+14,y+6),BRASS,2)
        d.line((18,y-16,317,y-16),COPPER,4);d.line((18,y-17,317,y-17),BRASS)
        for x in (23,309):d.line((x,y-14,x,y+79),OAK,3)
        if lab:
            for i,x in enumerate((42,120,199)):
                d.rectangle((x,y+13,x+57,y+30),WOOD,INK);d.rectangle((x+2,y+15,x+55,y+23),a.RIVER,SKY)
                for k in (10,29,46):put(im,a.PLANTS[i],x+k,y+20)
        elif y==38:
            for x in (43,118,193):
                a.village.tbl(d,x,y+14,60,14,False);a.wheel(d,x+14,y+8,12);d.rectangle((x+30,y+6,x+50,y+19),CREAM,INK);d.line((x+32,y+16,x+41,y+8,x+48,y+15),JADE)
        else:
            a.wheel(d,59,157,25,True);d.line((59,157,134,157),WOOD,6)
            d.rectangle((101,167,154,183),INK,BRASS,2);d.line((107,168,149,168),COPPER,3)
            d.rectangle((206,153,254,182),WOOD,INK);d.rectangle((209,156,251,173),a.RIVER,SKY)
    d.rectangle((276,96,294,194),WOOD,INK)
    for x in (277,293):d.line((x,96,x,195),COPPER,2)
    for y in range(98,196,6):d.line((278,y,293,y),BRASS,2)
    d.rectangle((143,222,193,232),JADE,BRASS,2);d.polygon([(161,225),(175,225),(168,230)],CREAM)
    mask=Image.new('L',im.size);m=ImageDraw.Draw(mask)
    for y in (70,184):m.rectangle((27,y,306,y+39),255)
    m.rectangle((273,98,297,193),255)
    pts={name+'_exit':(168,218),name+'_entry':(168,200),name+'_loft':(155,84)}
    if lab:pts.update({'plant_'+str(i):(70+i*78,190) for i in range(3)})
    else:pts['smith_shop']=(197,192)
    return Area(im,mask,pts,[])


def export(folder):
    for name,pic in [('tram',car()),('tram_end',car(True)),('cultivator',wagon())]+[('local_'+str(i),pic) for i,pic in enumerate(a.village.villagers())]:pic.save(folder/(name+'.png'))
    import wave, math, struct
    with wave.open(str(folder/'tram_bell.wav'),'wb') as sound:
        sound.setparams((1,2,22050,0,'NONE',''))
        samples=[]
        for i in range(16537):
            t=i/22050
            value=sum(math.sin(math.tau*f*t)*math.exp(-t*k) for f,k in [(1073,7),(2729,10),(4117,19)])
            samples.append(int(8000*value*min(1,t*500)))
        sound.writeframes(struct.pack('<%dh'%len(samples),*samples))
    def vectors(points):return ', '.join('Vector2(%s, %s)'%p for p in points)
    (a.ROOT/'scripts/world/elektrika_route.gd').write_text(f'extends RefCounted\n\nconst TRACK := [{vectors(TRACK)}]\nconst STOPS := {STOPS}\nconst MILLS := [{vectors(MILLS)}]\n')
