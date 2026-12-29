"""Render three previews, or all tracks with game loops: music_preview.py WAV_DIR [OGG_DIR]."""
from pathlib import Path
import sys
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import fftconvolve

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
rate = 44100
rng = np.random.default_rng(77)
sin = np.sin

def start(bpm, beats):
    global beat, mix
    beat = 60 / bpm
    mix = np.zeros((int((beats * beat + 3) * rate), 2))

def note(at, pitch, length, voice, volume, pan=0, bend=0):
    d = length * beat
    t = np.arange(int(rate * d)) / rate
    f = 440 * 2 ** ((pitch - 69) / 12)
    x = 2*np.pi*f*t*(1 + bend*t/d)
    env = np.minimum(1, (d-t)/.032) * np.minimum(1,t/.004)
    if voice == 'synth':
        # Two slightly detuned saws and a soft square centre.
        phase = x + .24*sin(31*t)*np.minimum(1, t*3)
        y = sin(phase) + .27*sin(3*phase)
        for h in range(1, 10):
            y += .42*(sin(h*phase*.996)+sin(h*phase*1.004))/h*np.exp(-h*t*.95)
        y *= .56+.2*np.exp(-14*t)
    elif voice == 'fm':
        y = sin(x + 2.8*sin(2*x)*np.exp(-22*t))*np.exp(-8*t)
    elif voice == 'sub':
        y = np.tanh(1.5*sin(x)+(.6*sin(2*x)+.43*sin(3*x)+.24*sin(5*x))*np.exp(-11*t))
        y *= (1-np.exp(-55*t))*np.exp(-2*t)
    elif voice == 'clap':
        noise = rng.normal(size=len(t))
        y = .42*sin(2*np.pi*178*t)*np.exp(-28*t)
        for lag in (0,.011,.024):
            y += .22*noise*(t>=lag)*np.exp(-32*(t-lag))
    elif voice == 'reed':
        x += .24*sin(32*t)*np.minimum(1,t*3)
        y = (.68*sin(x)+.24*sin(2*x)+.17*sin(3*x)+.32*sin(x*1.004)) * (1-np.exp(-65*t)) * (.65+.35*np.exp(-6*t))
    elif voice == 'pipe':
        x += .22*sin(34*t)*np.minimum(1,t*2)
        y = (sin(x)+.24*sin(3*x)+.09*sin(5*x))*(1-np.exp(-80*t))*(.7+.3*np.exp(-9*t))
    elif voice == 'pluck':
        y = (sin(x)+.45*sin(2*x+.2)*np.exp(-7*t)+.25*sin(3*x)*np.exp(-9*t)+.16*sin(x*4.01))*np.exp(-4.4*t)
    elif voice == 'bass':
        y = (sin(x)+.33*sin(2*x)+.18*sin(3*x)*np.exp(-10*t))*np.exp(-2*t)
    elif voice == 'bell':
        y = sin(x)*np.exp(-2.6*t)+.37*sin(x*2.003)*np.exp(-5*t)+.23*sin(x*4.13)*np.exp(-16*t)+.12*sin(x*6.8)*np.exp(-36*t)
    elif voice == 'pad':
        y = (sin(x)+.55*sin(x*.996)+.24*sin(2*x))*np.sin(np.pi*t/d)**.65
    elif voice == 'kick':
        y = sin(2*np.pi*(56*t+2.6*(1-np.exp(-42*t))))*np.exp(-15*t)
    else:
        noise = rng.normal(size=len(t))
        y = (.28*np.diff(noise,prepend=0)+(.7*sin(x) if voice=='tick' else 0))*np.exp(-55*t)
    i = int(at*beat*rate)
    mix[i:i+len(t)] += (volume*y*env)[:,None]*np.sqrt([1-pan,1+pan])

def finish(name, wet):
    t = np.arange(rate*2)/rate
    for channel in mix.T:
        ir = rng.normal(size=len(t))*np.exp(-4*t)*(t>.025)
        channel += wet*fftconvolve(channel,ir/np.linalg.norm(ir))[:len(channel)]
    mix[-rate:] *= np.linspace(1,0,rate)[:,None]
    audio = np.tanh(mix * (.15/np.sqrt(np.mean(mix**2))))
    print(name, round(len(audio)/rate,1), 'seconds, peak', round(abs(audio).max(),3))
    write(out/(name+'.wav'),rate,(audio*30000).astype('<i2'))

# Title, lilting 6/8. A plucked pickup, then a whistle answered by bells.
start(154,72)
chords = [(38,57,62,66),(33,57,61,64),(35,54,59,62),(31,55,59,62),
          (38,54,57,62),(40,55,59,64),(31,55,59,62),(33,57,61,64),
          (35,54,59,62),(31,55,59,62),(33,52,57,61),(38,54,57,62)]
melody = ['- - - - 69 73','76 . 73 69 . 66','71 . . 78 76 74','71 . 69 67 . .',
          '66 69 74 78 . 76','79 . 78 76 . 71','74 . 71 69 67 71','73 . . - 69 73',
          '78 . 76 74 . 69','71 74 79 83 . 81','76 . 73 69 73 76','74 . . . . .']
for b,(root,*c) in enumerate(chords):
    a = 6*b
    note(a,root,4,'bass',.6)
    for j,p in enumerate(c): note(a,p,6.2,'pad',.115,(j-1)*.52)
    for j,k in enumerate([0,1,2,1,2,1]): note(a+j,c[k],1.7,'pluck',.4,-.36)
    if 3<=b<11:
        for j in (0,3): note(a+j,0,.65,'kick',.4)
        for j in (2,4,5): note(a+j,0,.3,'hat',.14,.4)
    row = melody[b].split()
    for j,p in enumerate(row):
        if p in ('-','.'): continue
        n = 1
        while j+n<6 and row[j+n]=='.': n+=1
        note(a+j,int(p),n-.12,'pipe' if b else 'pluck',.58,.1)
        if b in (2,4,7,9,11): note(a+j+.045,int(p)+12,2,'bell',.18,.44)
finish('01 - Paprika - A sky full of islands',.21)

# Dijkhaven, swung quavers. Accordion over bass and offbeat guitar.
start(111,48)
port = [(38,53,57,60),(43,53,59,62),(36,52,55,60),(33,52,55,61),
        (38,53,57,60),(31,53,59,62),(36,52,55,59),(45,55,61,64),
        (41,57,60,64),(40,55,59,62),(33,55,58,61),(38,53,57,62)]
tune = ['69 - 72 74 - 77 76 -','71 - - 69 67 - 62 -','64 67 - 72 71 - 67 -','- 64 67 69 73 - 76 -',
        '77 - 76 74 - 72 69 -','71 74 - 77 76 - 74 -','72 - - - 67 64 62 -','61 - 64 67 69 - - 73',
        '72 - 69 65 - 69 72 -','71 - 67 64 62 - - 64','67 70 - 73 76 - 73 -','74 - - - - - - -']
for b,(root,*c) in enumerate(port):
    a=4*b
    for j in range(4):
        note(a+j,0,.25,'hat',.19,.4)
        note(a+j+.61,0,.24,'hat',.11,.4)
        if j%2==0:
            note(a+j,root+(7 if j else 0),.88,'bass',.72)
            note(a+j,0,.5,'kick',.41)
        else: note(a+j,48.5,.25,'tick',.27,-.32)
        for k,p in enumerate(c): note(a+j+.59+k*.018,p,.36,'pluck',.29,-.45)
    row=tune[b].split()
    for j,p in enumerate(row):
        if p=='-': continue
        pos=j//2+.61*(j%2)
        note(a+pos,int(p),1.95 if b==11 else (.34 if j%2 else (.52 if row[j+1]!='-' else .81)),'reed',.54,.12)
        if b in (1,3,6,8,11): note(a+pos+.02,int(p)-12,.5,'pluck',.32,.56)
finish('02 - Dijkhaven - Morning at the quay',.14)

# Mašnica, clockwork waltz. The mechanism starts missing teeth.
start(101,48)
box = [[81,84,88,83,84,76],[80,83,88,86,83,80],[81,84,89,88,84,81],[83,80,76,71,76,80]]
for b in range(16):
    a=b*3
    fault=max(0,(b-5)/10)
    root,c1,c2 = [(45,60,64),(40,59,62),(41,60,65),(40,56,62)][b%4]
    if b==15: root,c1,c2=45,60,64
    for j,p in enumerate((root,c1,c2)):
        note(a+j,85+5*(j%2),.2,'tick',.105,(-1)**j*.48)
        if b<15 or j==0: note(a+j,p,1.8,'pluck',.44,-.3)
    for j,p in enumerate(box[b%4]):
        if b==15 and j>0: break
        if (b,j) in ((9,3),(12,4),(14,1),(14,2)): continue
        if b==15: p=81
        elif b in (6,10,14) and j==2: p-=1
        elif b==13 and j>=3: p=86
        at=a+j*.5+fault*.11*sin(b*3+j)
        note(at,p,2.4,'bell',.52 if j%2==0 else .34,.29*sin(j+1),-.013*fault)
        if b>=8 and j in (0,3): note(at+.09,p-12,2,'bell',.28,-.43,.017*fault)
        if (b,j) in ((7,5),(11,4),(13,5)): note(at+.17,p,.42,'bell',.32,.54)
finish('03 - Mašnica - One turn too many',.31)

# HeeMob's record: 120 to the minute, so that the stage's lights fall on the beat (HeemobStage.BEAT).
# A walking bass that jumps octaves, claps on two and four, and brass-like stabs in the gaps.
start(120,64)
roots = [40,40,43,45, 40,40,36,38, 45,45,40,40, 36,38,40,40]
groove = [(0,0,.45),(.75,12,.2),(1.5,0,.3),(2,7,.3),(2.5,10,.2),(3.25,12,.2),(3.5,10,.3)]
stabs = {40:(64,67,71,74),43:(62,67,71,74),45:(64,67,69,72),36:(64,67,71,72),38:(62,66,69,72)}
hook = ['76 - - 74 - 76 - -','- 71 - 74 - - 69 -','74 - - 71 - 74 - 76','- - 79 - 76 74 71 -',
        '76 - - 74 - 76 - -','- 71 - 74 - - 79 -','78 - 76 - 74 - 71 -','- 69 71 - 74 - - -']
for b,root in enumerate(roots):
    a=4*b
    middle = 8<=b<12
    for j in range(4):
        if not middle or j in (0,2): note(a+j,0,.5,'kick',.62)
        note(a+j+.5,0,.22,'hat',.3,.35)
        note(a+j+.25,0,.12,'hat',.1,-.35)
        note(a+j+.75,0,.12,'hat',.12,-.35)
        if j%2: note(a+j,0,.4,'clap',.5,.05)
    for at,up,n in groove: note(a+at,root+up-(0 if root<43 else 12),n+.1,'sub',.62)
    for at in ((.5,2.25,3.75) if b%2 else (1.25,2.75)):
        for k,p in enumerate(stabs[root]): note(a+at,p,.22,'synth',.075,(k-1.5)*.4)
    if middle:
        for k,p in enumerate(stabs[root]): note(a,p,3.9,'pad',.13,(k-1.5)*.4)
        for j,k in enumerate((0,2,1,3,2,1,3,2)): note(a+j*.5,stabs[root][k]+12,.4,'fm',.26,.4 if j%2 else -.4)
    else:
        for j,p in enumerate(hook[b%8].split()):
            if p!='-':
                note(a+j*.5,int(p),.42,'fm',.42,.12)
                note(a+j*.5,int(p)-12,.34,'synth',.16,-.12)
    if b%4==3:
        for j in range(4): note(a+3+j*.25,0,.2,'clap',.22+.08*j,-.3+.2*j)
finish('04 - HeeMob - Needle down',.09)

# For Godot, let the reverb ring over the first beat of the next pass.
if len(sys.argv) > 2:
    import subprocess
    from scipy.io.wavfile import read
    music = Path(sys.argv[2])
    music.mkdir(parents=True, exist_ok=True)
    def encode(path, name):
        _, samples = read(path)
        size = len(samples) - 3 * rate
        loop = samples[:size].astype(np.int32)
        loop[:3 * rate] += samples[size:]
        # Vorbis can pad the last packet. Bring both ends to zero over 8 ms.
        edge = np.linspace(0, 1, int(rate*.008))[:,None]
        loop[:len(edge)] = loop[:len(edge)] * edge
        loop[-len(edge):] = loop[-len(edge):] * edge[::-1]
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 's16le', '-ar', str(rate),
                        '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6',
                        str(music / (name + '.ogg'))], check=True,
                       input=loop.clip(-32768, 32767).astype('<i2').tobytes())

    for number, name in enumerate(('title', 'dijkhaven', 'masnica', 'heemob'), 1):
        encode(next(out.glob(f'{number:02} - *.wav')), name)

def iskra_bar(a, bar, row, chord, bass, pitch, lead):
    quiet = 8 <= bar < 16
    for k,p in enumerate(chord):
        note(a,p,4.2,'pad',.19 if quiet else .12,(k-1)*.68)
    if quiet:
        note(a,bass,3.8,'sub',.49)
        if bar >= 12:
            for j in (0, 2): note(a+j,0,.7,'kick',.52)
    else:
        for j in range(4):
            note(a+j,0,.75,'kick',.86)
            note(a+j+.5,bass,.46,'sub',.7)
            note(a+j+.5,0,.27,'hat',.29,.34)
            if j%2: note(a+j,0,.4,'clap',.61,-.12)
            if bar>=16: note(a+j+.25,bass+12,.22,'sub',.29)
    arp = chord+[chord[0]+12, chord[1]+12]
    pattern = '0--2--4-3--1--2-' if quiet else '0-213-124-213-12'
    for i,k in enumerate(pattern):
        if k=='-': continue
        note(a+i/4,arp[int(k)],.62,'fm',.22 if i%4 else .31,.58 if i%2 else -.58)
    for i,s in enumerate(row):
        if not s.isdigit(): continue
        end=i+1
        while end<len(row) and row[end]=='.': end+=1
        n=pitch(int(s))
        note(a+i/2,n,1.35 if quiet else (end-i)/2-.045,'fm' if quiet else lead,.67,0)
        note(a+i/2+.75,n,.86,'fm',.24,.56)
        note(a+i/2+1.5,n,.8,'fm',.12,-.56)
        if bar>=16 and i%2==0: note(a+i/2,n+12,.7,'fm',.18,-.21)

# World arrangements. Each score has a second strain and an embellished reprise.
def render_world(name, key, mode, bpm, lead, style, roots, melody):
    scale = {'major': [0,2,4,5,7,9,11], 'minor': [0,2,3,5,7,8,10],
             'dorian': [0,2,3,5,7,9,10], 'mix': [0,2,4,5,7,9,10],
             'harmonic': [0,2,3,5,7,8,11], 'phrygian': [0,1,3,5,7,8,10],
             'east': [0,1,4,5,7,8,10]}[mode]
    def pitch(degree):
        octave, step = divmod(degree-1, 7)
        return key + octave*12 + scale[step]
    rows = melody.split()
    beats = len(rows[0]) // 2
    assert len(roots) == len(rows) == 16 and all(len(r)==beats*2 for r in rows)
    start(bpm, 24*beats)
    for bar,row in enumerate(rows + rows[:8]):
        a = bar*beats
        middle = 8 <= bar < 16
        reprise = bar >= 16
        degree = int(roots[bar%16])
        bass = pitch(degree) - 24
        if bass < 32: bass += 12
        chord = sorted(pitch(degree+j) - (12 if degree+j>3 else 0) for j in (0,2,4))
        if style == 'electro':
            iskra_bar(a,bar,row,chord,bass,pitch,lead)
            continue
        if style in ('air','tide','pulse','folk') or middle:
            for k,p in enumerate(chord):
                note(a,p,beats+.45,'pad',.17 if style=='air' else .105,(k-1)*.52)
        note(a,bass,beats*.83 if style in ('air','tide') else 1.25,'bass',.52)
        if style in ('court','swing'):
            for j in range(1,beats):
                if j==2 and beats==4:
                    note(a+j,bass+7,.87,'bass',.44)
                    continue
                for k,p in enumerate(chord): note(a+j+.021*k,p,.62,'pluck',.24,-.36)
                note(a+j,0,.24,'hat',.14,.42)
        if style in ('iron','march','pulse'):
            for j in ([0,1.5,2.5,3] if style=='iron' else [0,2]):
                note(a+j,0,.42,'kick',.4 if not middle else .21)
                if j: note(a+j,bass+(7 if j==2.5 else 0),.42,'bass',.38)
            if not middle:
                for j in [1,3]: note(a+j,51,.34,'tick',.27,.23)
                for j in range(beats*2): note(a+j*.5,0,.2,'hat',.09 if j%2 else .16,-.48)
        patterns = {'folk':'012132','tide':'0-213-','air':'0---2---','march':'0-12--20',
                    'pulse':'02123212','iron':'0-10-2-1','swing':'-1-2-1-2','court':'0---2-'}
        for j,k in enumerate(patterns[style][:beats*2]):
            if k=='-' or (middle and j%2 and style!='air'): continue
            p=(chord+[chord[0]+12])[int(k)]
            at=a+j*.5+(.105 if style=='swing' and j%2 else 0)
            note(at,p,1.36,'bell' if style in ('tide','air') else 'pluck',.245,-.4)
        voice = lead if not middle else {'bell':'pipe','pipe':'pluck','pluck':'reed','reed':'pipe'}[lead]
        for j,s in enumerate(row):
            if not s.isdigit(): continue
            end=j+1
            while end<len(row) and row[end]=='.': end+=1
            delay=.105 if style=='swing' and j%2 else 0
            at=a+j*.5+delay
            duration=(end-j)*.5-delay
            n=pitch(int(s))
            note(at,n,max(duration-.06,1.65 if voice in ('bell','pluck') else .24),voice,.52 if j%2 else .6,.18)
            if reprise and (j==0 or end==len(row)):
                note(at+.025,n+12,1.67,'bell',.155,.47)
            if middle and duration>=1.5:
                note(at+.65,n-12,1.2,'pluck',.33,-.46)
    finish(name,.31 if style in ('air','tide') else .17)

if len(sys.argv)>2:
    from world_scores import scores
    for name,score in scores.items():
        if len(sys.argv)>3 and name not in sys.argv[3:]: continue
        previous_rng = rng
        if name == 'iskra': rng = np.random.default_rng(119)
        render_world(name,*score)
        rng = previous_rng
        encode(out/(name+'.wav'),name)
