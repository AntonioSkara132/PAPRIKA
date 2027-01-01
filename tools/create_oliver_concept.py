"""Oliver: sprites, Engineeria interception and deck plans, all drawn at game scale."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import random,math
from create_sevina_admins_concept import PAL,put
ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'assets/art'; OUT=ROOT/'art/concepts'; PART=OUT/'oliver'; PART.mkdir(exist_ok=True)
PAL.update({'a':(239,93,35),'A':(186,47,19),'j':(121,33,23),'z':(255,230,124)})
bg='#242538';panel='#303249';ink='#1c1730';navy='#2c345c';gold='#f6c840';cream='#fffade';lt='#8cc8fa';steel='#acb0b8';orange='#e8802c';wall='#545862';blue='#4682d2';deep='#284682';grey='#80848c';dark='#162438';red='#ff7644'
def img(n):return Image.open(ART/(n+'.png')).convert('RGBA')
def putat(dst,s,x,y,k=1):
 if k!=1:s=s.resize((s.width*k,s.height*k),0)
 dst.paste(s,(x,y),s if s.mode=='RGBA' else None)
def foot(dst,s,x,y):putat(dst,s,x-s.width//2,y-s.height)
def label(i,x,y,s,n=18,c=cream,center=False):
 f=ImageFont.truetype('/usr/share/fonts/truetype/lato/Lato-Bold.ttf',n);ImageDraw.Draw(i).text((x,y),s,font=f,anchor='ma' if center else 'la',fill=c)
def sheet(w,h,title,sub):
 i=Image.new('RGB',(w,h),bg);label(i,30,18,title,29,gold);label(i,30,57,sub,18);return i
def enlarged(dst,s,x,y,k):dst.paste(s.resize((s.width*k,s.height*k),0),(x,y))
def oliver():
 i=Image.new('RGBA',(24,36));put(i,2,11,[
 '.......oooooo.......',
 '......oaaaaaAo......',
 '......oAaAaAAo......',
 '......ojAAAAjo......',
 '......osssssSo......',
 '......oSjssjSo......',
 '......oseSseSo......',
 '......osssssSo......',
 '.....ooSSssSSoo.....',
 '...oogNonSSnoNgooo..',
 '.oohzggoNggNoggzhoo.',
 'ohzzggggohhoGgggggGo',
 'ozggGGzzggggzzGGggGo',
 'oGGGoghhzgggzzGoGGGo',
 '.onNogggzggggGGoNno.',
 '.olNogGGGzzGGGGoNno.',
 '.oggolnnnggnnnnoggo.',
 '.ozGogzggggggGGogGo.',
 '.oNNNooooghgoooNNNo.',
 '.oooNonngggggnNoooo.',
 '...NnogGgoognGoNn...',
 '...Nnozgg oogGoNn...',
 '...NnogGgooggGoNn...',
 '...ggoNNNooNNNogg...',
 '...ooohggoogGgooo...'])
 # The same head as Donat and the MC, including the single visible eye.
 head=img('player_plain').crop((0,0,16,10))
 # Two rows of close red stubble, no wider than the face. Expose the temples.
 put(head,4,1,['________','__aAAa__','_jAAAAj_','_oSsssS_','_oSssso_','_osseso_','_oSssso_','_oSSsSo_'])
 i.paste((0,0,0,0),(0,10,24,21));putat(i,head,4,12)
 return i
O=oliver(); O.save(PART/'oliver.png')
def sword(length,width):
 # Horizontal, grip centre (7, centre row). The blunt shoulder and clipped tip stay readable at 1x.
 i=Image.new('RGBA',(length+17,width+8));d=ImageDraw.Draw(i);y=i.height//2;t=i.width-1
 d.rectangle((0,y-1,18,y+1),ink);d.line((1,y,14,y),'#975332');d.rectangle((0,y-2,2,y+2),gold)
 for a in range(4,13,3):d.point((a,y),gold)
 for k,c in enumerate([ink,'#bb7926',gold,cream]):
  b=width//2-k;d.polygon([(15, y-b),(t-7,y-b),(t-k,y-2),(t-k,y+2),(t-7,y+b),(15,y+b)],c)
 d.polygon([(14,y-2),(t-14,y),(14,y+2)],'#ffda5a');d.line((15,y,24,y),'#b28022')
 for m in (-1,1):
  d.line((13,y,13,y+m*(y-1)),ink,4);d.line((13,y,13,y+m*(y-2)),gold,2);d.line((14,y+m*(y-2),17,y+m*(y-2)),cream)
 d.rectangle((11,y-2,16,y+2),ink);d.rectangle((12,y-1,15,y+1),gold);d.point((14,y),cream);return i
blades=[sword(24,7),sword(29,9),sword(34,11)]
for j,s in enumerate(blades):s.save(PART/('light_sword_'+chr(97+j)+'.png'))
HEAVY = 1
def armed(i,x,y,j=HEAVY):
 foot(i,O,x,y);s=blades[j];putat(i,s,x+1,y-8-s.height//2)
def shoulder(j=HEAVY):
 i=Image.new('RGBA',(72,40));s=blades[j].transpose(Image.Transpose.FLIP_LEFT_RIGHT)
 s=s.crop((0,4,s.width,s.height-4));putat(i,s,52-s.width,24-s.height//2);putat(i,O,29,4)
 # The right gauntlet hooks over the grip, beside his shoulder.
 put(i,47,21,['.ooo.','ogzgo','oGGGo','onnno','ozgGo','ogGGo','oooo.'])
 return i
rest=shoulder();rest.save(PART/'oliver_shoulder.png')
def resting(i,x,y):putat(i,rest,x-41,y-40)
def dragging(i,x,y):
 blade=blades[HEAVY].rotate(-10,expand=True,resample=0)
 blade=blade.crop(blade.getbbox())
 putat(i,blade,x+1,y-blade.height);foot(i,O,x,y)
 d=ImageDraw.Draw(i);d.rectangle((x+5,y-11,x+9,y-8),ink);d.rectangle((x+6,y-10,x+8,y-9),gold);d.point((x+6,y-10),cream)
 tip=x+1+max(t for t in range(blade.width) if blade.getpixel((t,blade.height-1))[3])
 d.line((tip,y,tip+6,y),'#ed9953');d.point((tip+3,y-2),gold);d.point((tip+7,y-3),cream);d.point((tip+9,y-1),gold)
pose=Image.new('RGBA',(72,40));dragging(pose,12,39);pose.save(PART/'oliver_dragging.png')
def cast():
 i=sheet(1570,830,'OLIVER    /    THE FIRST ISTRATOR','Republic Elite Armor   •   red military buzz cut   •   three Light Sword sizes on the same 24 × 36 body')
 for j,(s,desc) in enumerate(zip(blades,['A    Broad','B    Heavy    ·    Selected','C    Greatsword'])):
  x=30+j*510;f=Image.new('RGB',(98,50),panel);putat(f,shoulder(j),7,0);ImageDraw.Draw(f).line((0,40,97,40),steel);enlarged(i,f,x,104,5)
  label(i,x,367,desc,23,gold);label(i,x,402,f'{s.width-17} × {2*((s.height-8)//2)+1} px blade    /    22 px body',16)
 f=Image.new('RGB',(370,57),panel);d=ImageDraw.Draw(f)
 for a in range(0,370,10):d.rectangle((a,46,a+9,49),'#4b5369',outline=bg)
 for x,n in [(25,'dvornik/dvornik'),(75,'republic/sevina'),(234,'smokva/donat'),(283,'player_armor'),(335,'skamp/opto')]:foot(f,img(n),x,46)
 armed(f,119,46);enlarged(i,f,45,464,4)
 for x,n in [(25,'Dvornik'),(75,'Sevina'),(119,'Oliver'),(234,'Donat'),(283,'MC'),(335,'Opto')]:label(i,45+x*4,690,n,19,cream,True)
 label(i,45,764,'1×   /   game size',17,gold);resting(i,225,784);foot(i,img('player_armor'),326,784);label(i,500,763,'Resting across his shoulders above. Drawn with blade B beside the other Istrators.',18,steel);i.save(OUT/'oliver_cast_concept.png')
cast()
import create_escort_interior_concept as escort
mc=img('player_armor');don=img('smokva/donat');veki=img('iskra/npcs/veki');opto=img('skamp/opto');capt=img('engineeria/port_captain');crew=img('engineeria/port_dispatcher');boat=img('ship_battle/kizaru_escort')
def sky(w,h):
 i=Image.new('RGB',(w,h),'#181c34');d=ImageDraw.Draw(i);r=random.Random(67)
 for _ in range(w*h//95):
  x,y=r.randrange(w),r.randrange(h);d.point((x,y),r.choice([steel,navy,'#637693',cream]))
 return i
def warship():
 i=Image.new('RGBA',(182,88));d=ImageDraw.Draw(i)
 def hull(p,c):d.polygon(p,c,ink)
 for t in (0,1):
  def wing(p,c):hull([(x,87-y if t else y) for x,y in p],c)
  wing([(30,42),(57,17),(90,13),(113,2),(165,3),(142,30),(150,42)],wall)
  wing([(62,26),(86,17),(120,5),(163,5),(134,22)],orange)
  wing([(100,14),(113,9),(157,8),(152,12)],steel)
  y=18 if not t else 57
  for x in range(104,166,14):d.rectangle((x,y,x+12,y+12),steel,ink);d.line((x+1,y+2,x+10,y+2),cream)
  d.rectangle((158,y-3,175,y+13),wall,ink);d.rectangle((171,y-1,177,y+11),orange,ink);d.rectangle((174,y+1,176,y+9),lt)
 hull([(2,43),(26,26),(72,21),(100,26),(164,31),(174,44),(164,57),(100,62),(72,67),(26,62)],steel)
 hull([(7,43),(29,30),(69,25),(93,34),(148,35),(159,44),(148,53),(93,54),(69,63),(29,58)],wall)
 hull([(8,43),(30,31),(64,28),(45,38),(45,49),(64,60),(30,57)],orange)
 for x in (37,45,53,61):d.rectangle((x,40,x+6,47),lt,ink)
 for x in range(103,159,9):d.rectangle((x,37,x+5,51),dark,ink);d.line((x+2,38,x+2,49),steel)
 d.ellipse((66,28,97,59),dark,ink);d.ellipse((69,31,94,56),blue,lt);d.ellipse((75,37,88,50),navy,ink)
 for a in range(0,360,45):
  u=math.radians(a);x,y=82+int(10*math.cos(u)),44+int(10*math.sin(u));d.rectangle((x-1,y-1,x+1,y+1),cream)
 return i
ship=warship();ship.save(PART/'engineerian_warship.png')
def intercept(cut=False):
 i=sky(248,130);d=ImageDraw.Draw(i)
 for k,c in enumerate(['#ffd499','#dfaa65','#a86746','#714437']):d.ellipse((145+3*k,-133-2*k,347+3*k,60-3*k),c)
 if not cut:
  putat(i,ship,60,21);putat(i,boat,8,79);d.line((5,91,16,91),gold);d.line((0,95,16,95),gold)
 else:
  putat(i,ship.crop((0,0,85,88)).rotate(5,expand=True,resample=0),25,36);putat(i,ship.crop((85,0,182,88)).rotate(-6,expand=True,resample=0),137,15);putat(i,boat,161,96);putat(i,boat,37,0)
  for w,c in [(8,'#a95727'),(5,gold),(3,cream),(1,'white')]:d.line((145,0,104,129),c,w)
  r=random.Random(51)
  for _ in range(90):
   y=r.randint(25,106);x=145-y//3+r.randint(-15,15);d.point((x,y),r.choice([steel,red,cream,gold]))
 return i
def room(w,h):
 i=Image.new('RGB',(w,h),ink);d=ImageDraw.Draw(i)
 for y in range(26,h-3,12):
  for x in range(-12 if y%24==2 else 0,w,24):d.rectangle((x,y,x+23,y+11),'#4a5669' if (x+y)%5 else '#515f71','#39475b');d.point((x+2,y+2),steel)
 for y,c in [(0,ink),(2,orange),(5,steel),(6,wall),(21,orange),(23,ink)]:d.rectangle((0,y,w-1,25),c)
 for x in range(7,w-22,33):
  d.rectangle((x,8,x+22,18),dark,ink);d.rectangle((x+2,10,x+20,15),blue);d.line((x+2,10,x+18,10),lt);d.line((x+8,15,x+13,10),steel);d.line((x+11,8,x+11,18),ink)
 for x in [0,w-5]:d.rectangle((x,0,x+4,h-1),wall,ink)
 d.rectangle((0,h-5,w-1,h-1),orange,ink);return i
def console(i,x,y,w=30):
 d=ImageDraw.Draw(i);d.rectangle((x,y,x+w,y+13),dark,ink);d.rectangle((x+1,y+1,x+w-1,y+9),steel,ink);d.rectangle((x+3,y+2,x+w-4,y+7),deep,ink)
 for a in range(x+4,x+w-5,4):d.line((a,y+4,a+1,y+5),lt if a%3 else gold)
def hall(wreck=False, actors=True):
 i=room(372,195);d=ImageDraw.Draw(i)
 # The floor gear lines up with the hub on the hull.
 for radius,c in [(56,wall),(54,grey),(52,wall),(43,grey),(41,wall),(24,grey),(22,wall)]:
  d.ellipse((186-radius,110-radius,186+radius,110+radius),c)
 for angle in range(0,360,30):
  a=math.radians(angle)
  d.line([(186+round(t*math.cos(a)),110+round(t*math.sin(a))) for t in (35,46)],grey,8)
 for x in (11,289):
  console(i,x,30,71)
  for y in (67,148):
   d.rectangle((x,y,x+71,y+11),dark,ink)
   for b in range(x+2,x+70,14):
    d.rectangle((b,y-4,b+11,y+7),deep,ink);d.line((b+1,y-2,b+10,y-2),blue,2)
 for x in (8,330):
  d.rectangle((x,86,x+33,132),ink);d.rectangle((x+3,89,x+30,128),grey)
  for a in range(x+4,x+29,6):d.line((a,127,a+4,123),orange,3)
  d.rectangle((x+5,91,x+28,121),deep,ink);d.line((x+16,92,x+16,120),dark)
 for x in (56,105,267,316):
  for y in (52,185):
   d.polygon([(x-11,y-6),(x+11,y-6),(x+7,y),(x-7,y)],dark,ink)
   for w,t,h,c in [(10,38,7,grey),(7,34,25,steel),(9,14,9,grey)]:
    d.rectangle((x-w,y-t,x+w,y-t+h),c,ink)
   d.rectangle((x-4,y-30,x+4,y-16),deep);d.line((x-6,y-11,x+6,y-11),orange,2)
 for x in (130,220):
  d.polygon([(x,3),(x+22,3),(x+22,43),(x+11,36),(x,43)],deep,ink)
  d.rectangle((x+2,4,x+20,7),orange);d.ellipse((x+4,13,x+18,27),steel);d.ellipse((x+8,17,x+14,23),deep)
 d.rectangle((151,1,219,38),dark,ink);d.rectangle((154,4,216,34),deep,blue)
 putat(i,ship.resize((60,29),0),156,5)
 for x in (15,281):
  d.line((x,174,x+75,174),orange,2)
  for b in range(x,x+76,8):d.line((b,176,b+3,172),ink,2)
 if not wreck:
  if not actors:return i
  for who,x,y in [(crew,81,57),(crew,302,58),(capt,158,91),(crew,194,88),(veki,101,119),(mc,159,137),(don,130,148),(opto,187,154)]:foot(i,who,x,y)
  return i
 i=Image.blend(i,Image.new('RGB',i.size,'#180f2d'),.42);d=ImageDraw.Draw(i);stars=sky(*i.size);r=random.Random(90)
 for y in range(i.height):
  x=259-y//4+r.randint(-2,2);end=x+46+y//14
  i.paste(stars.crop((x,y,end,y+1)),(x,y))
  for edge,sign in [(x,-1),(end,1)]:
   for width,c in [(8,'#643340'),(5,'#bc4a23'),(2,r.choice([gold,red,cream]))]:
    d.line((edge,y,edge+sign*(width+r.randrange(2)),y),c)
 for _ in range(160):
  y=r.randrange(8,191);x=259-y//4+r.randrange(-86,91)
  d.rectangle((x,y,x+r.randint(0,5),y+r.randint(0,2)),r.choice([steel,ink,wall,gold,orange]))
 for x,y in [(235,41),(222,80),(267,165),(290,99)]:
  d.line((x,y,x+10,y+6,x+16,y+5,x+20,y+13),ink,2);d.point((x+21,y+14),gold)
 for who,x,y in [(don,98,149),(crew,186,81),(capt,120,88)]:foot(i,who.crop(who.getbbox()).transpose(Image.Transpose.ROTATE_90),x,y)
 if actors:
  foot(i,mc,124,131);dragging(i,168,130)
 return i
def lock():
 board=room(248,130);d=ImageDraw.Draw(board);console(board,15,32,55);console(board,178,32,55)
 d.rectangle((95,0,151,35),dark,ink);d.rectangle((101,2,145,35),steel,ink);d.rectangle((106,4,140,35),deep,ink)
 for x in range(104,145,8):d.line((x,34,x+4,30),orange,3)
 d.rectangle((5,69,32,104),deep,ink)
 for y in range(71,104,6):d.line((6,y,10,y+3),orange,2)
 d.line([(24,78),(15,86),(24,94)],lt,3)
 return board
def chapter():
 i=sheet(1570,1500,'THE FIRST ISTRATOR    /    APPROACH TO ENGINEERIA','After Touch    •    The Lastans are still flying the stolen Republic escort.    /    Hall at 2×    /    Other scenes at 3×')
 e=escort.interior();foot(e,veki,411,122);foot(e,mc,390,133);foot(e,don,312,110);e=e.crop((215,41,463,171)).convert('RGB')
 board=lock()
 for x,y,who in [(121,40,veki),(101,57,don),(136,60,opto),(119,79,mc),(118,111,capt),(73,104,crew),(161,104,crew)]:foot(board,who,x,y)
 for j,(frame,title,s) in enumerate([(e,'01    Leaving Touch','Veki: “An escort followed us out of Touch. Took a few turns, but I lost it.”'),(intercept(),'02    Interception','Engineeria sees a Republic escort. The commander orders Veki to stop.'),(board,'03    Permission to board','The MC explains how they stole the escort. The commander meets them at the lock.'),(hall(),'04    Assembly hall','The Lastans meet the commander. Their escort stays docked.'),(intercept(True),'05    One cut','Oliver’s Light Sword splits the military ship. The docked escort survives.'),(hall(True),'06    Oliver enters the wreck','Oliver drags the Light Sword across the deck. Donat is down.  “Can they walk?”')]):
  x=29+767*(j%2);y=94+465*(j//2);label(i,x,y,title,21,gold);enlarged(i,frame,x,y+30,744//frame.width);label(i,x,y+429,s,17);frame.save(PART/('scene_%02d.png'%(j+1)))
 i.save(OUT/'oliver_concept.png')
def levels():
 i=sheet(1570,1080,'ENGINEERIAN WARSHIP    /    DECKS & CONNECTIONS','Follow the numbered route from the stolen escort to the assembly hall. The cut misses the lock.')
 s=sky(752,330);d=ImageDraw.Draw(s)
 d.polygon([(7,139),(74,72),(160,57),(220,16),(510,16),(573,53),(718,56),(741,137),(720,258),(570,266),(511,305),(237,305),(164,262),(63,251)],wall,orange)
 for a in range(11):
  for y in (28,278):d.rectangle((230+24*a,y,248+24*a,y+9),grey,ink);d.line((232+24*a,y+3,246+24*a,y+3),orange,2)
 rooms=[(40,112,71,90,'Bridge'),(123,75,77,74,'Charts'),(123,169,77,82,'Infirmary'),(213,55,372,195,'Assembly hall'),(598,72,70,77,'Crew mess'),(598,169,70,87,'Docking lock'),(680,93,45,138,'Engines')]
 for x,y,w,h,n in rooms:
  a=room(w,h);ad=ImageDraw.Draw(a);console(a,9,29,min(w-22,48))
  if n=='Assembly hall':a=hall()
  elif n=='Engines':
   for b in [55,88,120]:ad.rectangle((5,b-7,39,b+7),dark,ink);ad.rectangle((8,b-4,36,b+4),blue,lt)
  elif n=='Infirmary':
   for u in [7,41]:ad.rectangle((u,48,u+27,62),cream,ink);ad.rectangle((u+2,49,u+8,61),steel)
  elif n=='Crew mess':
   for u in [8,37]:ad.rectangle((u,48,u+24,60),'#956844',ink)
  else:foot(a,crew,w//2,h-12)
  s.paste(a,(x,y))
 for x,y,w,h in [(105,145,24,17),(151,141,19,37),(194,146,36,17),(565,146,39,17),(623,143,20,36),(663,112,22,17),(663,198,22,17),(619,250,27,54)]:
  d.rectangle((x,y,x+w,y+h),'#657586');d.line((x+1,y+1,x+w-1,y+1),lt)
 foot(s,boat,633,325)
 for y in range(12,304,7):
  x=486-y//4;d.line((x,y,x-1,y+4),red,2)
 route=[(633,301),(633,211),(633,155),(573,155),(387,155)];d.line(route,gold,2)
 for x,y in route:d.ellipse((x-7,y-7,x+7,y+7),gold,ink)
 enlarged(i,s,33,96,2)
 for j,(x,y) in enumerate(route):label(i,33+x*2,96+y*2-10,str(j+1),16,ink,True)
 for x,y,w,h,n in rooms:
  cy=96+2*y-25 if n not in ("Docking lock","Infirmary") else 96+2*(y+h)-27;cx=33+2*x+w
  if n=="Docking lock":cx+=102;cy+=44
  ImageDraw.Draw(i).rectangle((cx-w,cy-2,cx+w,cy+21),bg);label(i,cx,cy,n,16,cream,True)
 label(i,35,779,'1    Escort      →      2    Docking lock      →      3    Passage      →      4    Hall entrance      →      5    Commander',22,gold)
 label(i,35,827,'SIDE VIEW    /    RED LINE MARKS THE CUT',18,red)
 a=sky(493,89);d=ImageDraw.Draw(a);d.polygon([(5,51),(33,29),(110,23),(144,9),(360,9),(391,25),(473,25),(485,67),(74,72)],wall,orange)
 for x,w in [(48,42),(96,40),(382,54),(441,32)]:a.paste(room(w,38),(x,29))
 a.paste(room(234,54),(142,13));foot(a,capt,241,61);foot(a,mc,258,61)
 d.line((307,2,287,83),red,3);foot(a,boat,409,89);enlarged(i,a,34,866,2)
 label(i,1050,866,'The wreck',23,gold);label(i,1050,909,'Oliver enters through the split in the assembly hall.',18);label(i,1050,943,'The bridge and infirmary drift apart from the engines.',18);label(i,1050,977,'The stolen escort stays on the engine side.',18);i.save(OUT/'oliver_concept_levels.png')

def hall_sheet():
 i=sheet(1548,1760,'ENGINEERIA    /    ASSEMBLY HALL','372 × 195 pixels at game scale    •    Both views at 4×')
 for j,title in enumerate(['Before the cut    /    The commander meets the Lastans','After the cut    /    “Can they walk?”']):
  label(i,30,91+j*828,title,22,gold);enlarged(i,hall(bool(j)),30,125+j*828,4)
 i.save(OUT/'oliver_hall_concept.png')
chapter();levels();hall_sheet()
