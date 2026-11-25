#!/usr/bin/python3
"""Playable station from the approved transfer-station sheet, at three-times scale.

Keeps its thirteen irregular rooms and eighteen connections. Furniture collision is
separate from the floor; corridors are widened to admit the party. The final area is
only the two ship roofs and the existing hook chain, not Sevina's ship interior.
"""
from pathlib import Path
from collections import deque
import json
from PIL import Image, ImageDraw
import create_transfer_station_concept as c

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / 'assets/art/transfer_station'
MAPS = ROOT / 'maps'
SCALE, CELL = 3, 8
W, H = 2400, 2112
IDS = ['workshop','office','canteen','bunks','court','pumps','owner','loft','sokoli','holding','inspection','crane','republic']
# Room-local furniture footprints, matched to furnish() in the approved sheet.
BLOCKS = {
 'workshop': [(12,14,108,25),(18,58,39,78),(88,57,105,87)],
 'office':[(15,20,73,29),(66,42,77,57)],
 'canteen':[(13,10,88,18),(20,29,42,42),(61,29,83,42)],
 'bunks':[(13,14,31,37),(59,14,77,37),(13,43,31,66),(59,43,77,66)],
 'court':[(12,15,46,28),(93,15,107,48),(14,92,48,105),(82,86,108,101)],
 'pumps':[(13,13,35,56),(72,13,94,56)],
 'owner':[(20,15,73,29),(62,37,80,50)],
 # The console stops short of the ladder (door 12) so the long route reaches the holding rooms.
 'loft':[(10,9,56,19),(10,19,18,28),(78,24,83,35),(35,45,49,59)],
 'holding':[(12,15,36,27),(64,15,88,27),(12,43,36,55),(64,43,88,55)],
 'inspection':[(28,22,89,28),(28,63,89,69)],
 'crane':[(12,16,26,29),(90,16,104,29),(12,123,26,136),(90,123,104,136),(40,17,60,30)],
 'sokoli':[(12,51,26,64),(77,51,91,64)],
 'republic':[(12,49,26,62),(73,49,87,62)],
}
MARKERS = {
 'arrival':(100,350),'veki':(94,365),'clerk':(259,348),'worker':(272,265),
 'listen':(505,221),'console':(505,195),'manifest':(365,218),'children':(505,120),
 'release':(492,324),'depart':(90,350),'crane_view':(658,316),
 'flasta':(395,115),'pjeskers':(425,119),'cena':(374,113),
 'sevina':(661,164),'misko':(684,177),'dvornik':(639,177),'zvonko':(646,151),'mladen':(687,151),
 'guard_a':(395,294),'guard_b':(416,335),'guard_c':(490,102),'guard_d':(553,120),
 'guard_e':(528,296),'guard_f':(568,335),'guard_g':(359,330),'guard_h':(278,345),
}

def main():
 ART.mkdir(parents=True,exist_ok=True)
 ground=Image.new('RGBA',(W,H),'#141421')
 ground.alpha_composite(c.station(True).resize((2400,1560),Image.Resampling.NEAREST),(0,0))
 # The sheet draws the loft console across the top of the ladder; the playable loft
 # shortens it and shows the ladder coming down from the holding rooms.
 gd0=ImageDraw.Draw(ground)
 gd0.rectangle((517*3,166*3,536*3,186*3),fill='#879eac')
 gd0.rectangle((533*3,170*3,537*3,198*3),fill='#465b69')
 for yy in range(160,186,4):
  gd0.rectangle((519*3,yy*3,533*3,yy*3+5),fill='#5d747a')
 gd0.line((519*3,158*3,519*3,186*3),fill='#3b4652',width=5)
 gd0.line((533*3,158*3,533*3,186*3),fill='#3b4652',width=5)
 mask=Image.new('L',(800,520),0); d=ImageDraw.Draw(mask)
 rooms={}
 for id,(name,box,col) in zip(IDS,c.ROOMS):
  x,y,X,Y=box
  d.polygon(c.octagon((x+6,y+6,X-6,Y-6),7),fill=255)
  rooms[id]={'name':name,'rect':[x*3,y*3,(X-x)*3,(Y-y)*3]}
 # Corridors have a 36px clear width. At the corners use joined rectangles.
 paths=[]
 for n,(a,b) in c.DOORS.items():
  if n in (17,18):continue
  paths.append((str(n),[a,b]))
 paths += [('17',[(142,382),(142,429),(288,429),(288,435),(338,435)]),('18',[(420,435),(465,435),(465,225)])]
 for id,pts in paths:
  d.line(pts,fill=255,width=14)
  for x,y in pts:d.rectangle((x-7,y-7,x+7,y+7),fill=255)
 # Public door gaps; holding partition has a single proper doorway.
 d.rectangle((521,74,524,136),fill=0); d.rectangle((517,99,529,113),fill=255)
 for id,boxes in BLOCKS.items():
  x,y=rooms[id]['rect'][:2];x//=3;y//=3
  for a,b,A,B in boxes:d.rectangle((x+a,y+b,x+A,y+B),fill=0)
 walk=Image.new('L',(W,H),0);walk.paste(mask.resize((2400,1560),Image.Resampling.NEAREST),(0,0))
 gd=ImageDraw.Draw(ground); wd=ImageDraw.Draw(walk)
 # Boarding roofs are outside-only, linked by the grappling chain.
 for box,col in [((240,1776,720,1984),'#657d87'),((1080,1744,1776,1984),'#a78e54')]:
  gd.polygon(c.octagon(box,40),fill=col,outline='#e1c46e',width=5)
  wd.polygon(c.octagon((box[0]+8,box[1]+8,box[2]-8,box[3]-8),40),fill=255)
  for x in range(box[0]+40,box[2]-30,32):gd.line((x,box[1]+30,x,box[3]-30),fill='#45545f',width=2)
 gd.line((680,1880,1120,1880),fill='#aeb4aa',width=20)
 gd.line((680,1870,1120,1870),fill='#ddce8a',width=3)
 for x in range(700,1100,18):gd.ellipse((x,1872,x+21,1888),outline='#353b46',width=3)
 wd.rectangle((680,1864,1120,1896),fill=255)
 gd.rectangle((1620,1816,1736,1904),fill='#343a4d',outline='#e2c763',width=4)
 gd.line((1620,1856,1736,1856),fill='#d89b7d',width=4)
 # A separate protected compartment, away from the chain.
 gd.rectangle((1200,1752,1424,1808),fill='#8b7271',outline='#f08c86',width=3)
 wd.rectangle((1200,1752,1424,1808),fill=0)
 # The approved sealed inspection compartment, now aboard: same benches and doors,
 # not a new ship interior. Only Opto is playable here.
 gd.rounded_rectangle((1952,1752,2368,2024),radius=24,fill='#809793',outline='#d3bc7c',width=5)
 wd.rounded_rectangle((1968,1768,2352,2008),radius=16,fill=255)
 for box in [(1992,1784,2328,1808),(1992,1960,2328,1984)]:
  gd.rectangle(box,fill='#4f6567',outline='#ded4b1',width=3);wd.rectangle(box,fill=0)
 gd.rectangle((2336,1856,2360,1912),fill='#353f4d',outline='#dfb27c',width=3)
 gd.rectangle((2064,1756,2208,1772),fill='#adcfcb',outline='#374c5b',width=3)
 ground.save(ART/'ground.png')
 Image.new('RGBA',(8,8),(0,0,0,0)).save(ART/'collision.png')
 cols,rows=W//8,H//8
 grid=[[all(walk.getpixel((x*8+dx,y*8+dy)) for dx,dy in [(1,1),(6,1),(1,6),(6,6)]) for x in range(cols)] for y in range(rows)]
 # Navigation keeps body-sized clearance from walls; collision itself is unchanged.
 nav=[[grid[y][x] and all(0<=x+dx<cols and 0<=y+dy<rows and grid[y+dy][x+dx] for dx,dy in [(-1,0),(1,0),(0,-1),(0,1)]) for x in range(cols)] for y in range(rows)]
 clearance=[[x,y] for y in range(rows) for x in range(cols) if grid[y][x] and not nav[y][x]]
 (ART/'clearance.json').write_text(json.dumps(clearance))
 def nearest(p):
  cx,cy=int(p[0])//8,int(p[1])//8
  for radius in range(20):
   pts=[(x,y) for y in range(max(0,cy-radius),min(rows,cy+radius+1)) for x in range(max(0,cx-radius),min(cols,cx+radius+1)) if nav[y][x]]
   if pts:
    x,y=min(pts,key=lambda a:(a[0]*8+4-p[0])**2+(a[1]*8+4-p[1])**2);return (x*8+4,y*8+4)
  raise ValueError(p)
 marks={k:nearest((x*3,y*3)) for k,(x,y) in MARKERS.items()}
 marks.update(board_start=nearest((550,1880)),board_end=nearest((1560,1880)),opto_start=nearest((2150,1890)),opto_children=nearest((2040,1900)),opto_window=nearest((2140,1824)),opto_speak=nearest((2300,1890)))
 for n,(a,b) in c.DOORS.items():
  marks['link_%s_a'%n]=nearest((a[0]*3,a[1]*3));marks['link_%s_b'%n]=nearest((b[0]*3,b[1]*3))
 # Validate connected walking grid for every station marker.
 todo=deque([tuple(v//8 for v in marks['arrival'])]);seen=set(todo)
 while todo:
  x,y=todo.popleft()
  for q in [(x+1,y),(x-1,y),(x,y+1),(x,y-1)]:
   a,b=q
   if 0<=a<cols and 0<=b<rows and nav[b][a] and q not in seen:seen.add(q);todo.append(q)
 for k,v in marks.items():
  if k.startswith(('board','opto_')):continue
  assert tuple(a//8 for a in v) in seen, ('unreachable',k,v)
 markers=[dict(id=i+2,name=k,x=v[0],y=v[1],point=True) for i,(k,v) in enumerate(marks.items())]
 terrain=dict(type='tileset',name='transfer_collision',tilewidth=8,tileheight=8,tilecount=1,columns=1,image='../assets/art/transfer_station/collision.png',imagewidth=8,imageheight=8)
 objects=dict(type='tileset',name='transfer_art',tilewidth=W,tileheight=H,tilecount=1,columns=0,tiles=[dict(id=0,image='../assets/art/transfer_station/ground.png',imagewidth=W,imageheight=H)])
 layers=[dict(id=1,name='Background',type='objectgroup',objects=[dict(id=1,name='ground_backdrop',gid=100,x=0,y=H,width=W,height=H)]),dict(id=2,name='Walls',type='tilelayer',width=cols,height=rows,data=[0 if v else 1 for row in grid for v in row]),dict(id=3,name='Markers',type='objectgroup',objects=markers)]
 world=dict(type='map',orientation='orthogonal',infinite=False,width=cols,height=rows,tilewidth=8,tileheight=8,layers=layers,tilesets=[dict(firstgid=1,source='transfer_station_terrain.tsj'),dict(firstgid=100,source='transfer_station_objects.tsj')])
 for name,obj in [('transfer_station_terrain.tsj',terrain),('transfer_station_objects.tsj',objects),('transfer_station.tmj',world)]:
  (MAPS/name).write_text(json.dumps(obj,indent=2)+'\n')
 # Region polygons include corridors so unexplored passage segments can be masked too.
 regions=dict(rooms)
 for id,pts in paths:
  xs=[p[0]*3 for p in pts];ys=[p[1]*3 for p in pts]
  regions['passage_'+id]={'name':'Passage '+id,'rect':[min(xs)-24,min(ys)-24,max(xs)-min(xs)+48,max(ys)-min(ys)+48]}
 (ART/'regions.json').write_text(json.dumps(regions,indent=2)+'\n')
 print('Transfer station:',len(rooms),'rooms,',len(c.DOORS),'connections,',len(seen),'reachable cells;',len(marks),'markers')

if __name__=='__main__':main()
