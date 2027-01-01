"""Engineerian warship, from the docking lock to the landing on Elektrika."""
from PIL import Image, ImageDraw
from build_flagship_world import Area, build_map, ROOT
from build_dijkhaven_world import stolen_escort
import create_oliver_concept as art
import create_oliver_boarding_concept as bay
from tempfile import TemporaryDirectory
from pathlib import Path


def deck(image, bounds, obstacles, points):
    mask = Image.new('L', image.size)
    draw = ImageDraw.Draw(mask)
    draw.rectangle(bounds, fill=255)
    for box in obstacles:
        draw.rectangle(box, fill=0)
    return Area(image.convert('RGBA'), mask, points, [])


def lock():
    return deck(art.lock(), (8, 36, 239, 121), [(8, 35, 72, 46), (176, 35, 240, 46), (0, 68, 32, 104)],
                {'boarding': (124, 54), 'passage': (38, 86), 'watch': (85, 95), 'radio': (200, 52)})


def hall():
    obstacles = [(0, 85, 42, 133), (330, 85, 371, 133)]
    for x in (11, 289):
        for y in (67, 148):
            obstacles.append((x, 0 if y == 67 else y, x + 71, 194 if y == 148 else y + 12))
    for x in (56, 105, 267, 316):
        obstacles.extend([(x - 11, 40, x + 11, 53), (x - 11, 171, x + 11, 187)])
    return deck(art.hall(False, False), (8, 47, 363, 182), obstacles,
                {'to_bay': (46, 110), 'entry': (295, 110), 'back': (323, 110), 'commander': (158, 91), 'meeting': (159, 137),
                 'donat': (130, 148), 'opto': (187, 154), 'veki': (101, 119), 'officer': (194, 88)})



PROPS = {'escort_local': bay.local, 'gantry': bay.gantry, 'tug': bay.tug, 'crates': bay.boxes,
         'panel': bay.panel_wires, 'escort_stolen': bay.stolen}
ITEMS = [('escort_local', 86, 76), ('escort_local', 251, 76), ('escort_local', 106, 268),
         ('gantry', 170, 86), ('gantry', 314, 273), ('tug', 206, 218), ('crates', 278, 235),
         ('panel', 336, 67), ('panel', 336, 277), ('crates', 38, 133)]


def boarding():
    image = bay.floor.copy()
    bay.parked(image)
    bay.actor(image, art.crew, 103, 134)
    bay.actor(image, art.crew, 486, 106)
    return deck(image, (14, 60, 535, 302),
                [(x-56, y-18, x+56, y+28) for x,y in [(86,76),(251,76),(456,76),(106,268),(456,268)]] +
                [(191,213,220,227),(154,74,185,101),(341,54,373,81),(350,266,382,288),(467,126,497,139)],
                {'bay_entry':(33,171),'bay_donat':(277,178),'bay_opto':(312,210),'bay_veki':(388,192),
                 'bay_officer':(450,144),'bay_chat':(326,170)})


def broken(arrival):
    im = bay.sky(768,352)
    d = ImageDraw.Draw(im)
    for i in range(90):
        x,y = 387+(i*83%142),15+(i*59%306)
        d.line((x,y,x+i%6,y+i%3),[bay.gray,bay.steel,bay.dark,bay.orange][i%4],1+i%2)
    for a,b,x in [(0,350,16),(350,550,550)]:
        im.alpha_composite(bay.floor.crop((a,0,b,320)),(x,12))
        d.rectangle((x,332,x+b-a-1,346),bay.dark,bay.ink)
        for j in range(x,x+b-a-12,12):
            d.line((j,343,j+5,333,j+11,343),bay.gray,2)
            d.line((j,345,j+6,345),bay.ice)
        edge=x if a else x+b-1
        sign=1 if a else -1
        for y in range(12,346):
            for k,c in [(8,'#853332'),(5,bay.orange),(2,bay.gold),(0,bay.white)]:
                d.line((edge,y,edge+sign*(k+y%3),y),c)
        for y in range(35,325,59):
            d.line((edge,y,edge-sign*8,y+5,edge-sign*13,y+3,edge-sign*19,y+14),bay.gray,2)
            bay.sparks(im,edge-sign*12,y+6,10,8,10)
    for obj,x,y in [(bay.local,656,88),(bay.stolen,656,280),(bay.tug,680,142),(bay.gantry,577,278),
                    (bay.panel_wires,560,94),(bay.stolen,469,90)]:bay.put(im,obj,x,y)
    if arrival:
        for name,x,y in ITEMS:bay.put(im,PROPS[name],x+16,y+12)
        for x,y in [(114,140),(280,125)]:bay.put(im,art.crew,x,y,90)
    points = {'rise':(232,176),'istrator':(310,176)} if arrival else {'stand':(232,176),'oliver':(310,176)}
    return deck(im,(24,50,357,312),[],points)


def elektrika():
    image=Image.open(ROOT/'assets/art/elektrika/landing.png').convert('RGBA')
    assert image.size==(560,320)
    return deck(image,(80,180,455,284),[(118,180,222,219)],
                {'town_bridge':(260,188),'land':(180,235),'field_donat':(236,238),'field_veki':(131,248),'field_keeper':(385,209)})


if __name__ == '__main__':
    import elektrika_village as ev
    assets = ROOT / 'assets/art/oliver'
    with TemporaryDirectory() as work:
        generated=Path(work)/'oliver'
        build_map({'lock':lock,'hall':hall,'wreck':lambda:broken(True),'duel':lambda:broken(False),
                   'escort':stolen_escort,'bay':boarding,'elektrika':elektrika,
                   'town':ev.alderstream,'lab':lambda:ev.workshop(True),'smith':lambda:ev.workshop(False)},
                  generated,'oliver',gap=256,beside={'town':('wreck',320),'lab':('escort',480),'smith':('bay',520)})
        ev.export(generated)
        for img in generated.iterdir():
            (assets/img.name).write_bytes(img.read_bytes())
    for name in ('engineerian_warship', 'oliver_dragging', 'oliver', 'light_sword_b'):
        (assets / (name + '.png')).write_bytes((art.PART / (name + '.png')).read_bytes())
    for name,img in PROPS.items():img.save(assets/(name+'.png'))
    bay.sky(768,352).save(assets/'void.png')
    props = ['extends RefCounted', '', 'const ITEMS := [']
    props.extend(f'\t["{name}", Vector2({x+16}, {y+12})],' for name,x,y in ITEMS)
    (ROOT/'scripts/world/oliver_props.gd').write_text('\n'.join(props+[']','']))
