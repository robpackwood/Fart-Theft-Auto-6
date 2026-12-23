"""Build the 97.3 shows from the local voice booth and sound-effects library.
Usage: python transmission.py [--voices] [show numbers...]
A dry cache outside the export keeps direction changes cheap. Timing
metadata comes from the recorded lines, with no text-length estimates.
"""
import hashlib
import json
import math
import re
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly, sosfilt, butter

from voice import ROOT, booth, take, level

FORMAT = 2
SR = 24000
DRY = ROOT/'.build-tools/afterhours/booth'
DEST = ROOT/'assets/speech/draft'
CAST = {
    'K': ('KIT', 'af_heart', 1.071),
    'G': ('GUS', 'bm_george', 1.113),
    'B': ('BILL', 'am_puck', 1.062),
    'Q': ('JEAN', 'bf_lily', 1.055),
    'C': ('CLIVE', 'bm_fable', 1.047),
    'D': ('DR. WIND', 'bf_isabella', 1.073),
    'V': ('ANN', 'af_aoede', 1.079),
    'I': ('RITA', 'af_kore', 1.041),
    'M': ('ED', 'am_michael', 1.056),
    'S': ('BEA', 'af_sarah', 1.049),
    'P': ('PHIL', 'am_eric', 1.052),
    'A': ('BEV', 'bf_emma', 1.061),
    'J': ('JUNE', 'af_nova', 1.054),
    'F': ('SUE', 'af_bella', 1.033),
    'L': ('SAL', 'am_fenrir', 1.013),
    'R': ('ROY', 'am_onyx', 1.082),
}
DIRECTION = {
    'So how’d the date go?': "So, how'd the date go?",
    'No. He rolled over and said, don’t pick up. That’s work.': "No. He rolled over and said, don't pick up... that's work.",
    'Where are you calling from?': 'Where are you calling from?!',
    'The ferry.': 'The ferry!',
    'Lady, I won last year. I need a new roof.': 'Lady. I won last year... I need a new roof!',
    'You’re going to need a longer cough.': "You're going to need... a longer cough.",
    'Gary! Use the machine.': 'Gary! ... Use the machine!',
    'All the way to Z?': 'All the way to zee?',
    'Well. He gets a little wet around P.': 'Well... he gets a little wet around pee.',
    'Oh. Len’s still here.': "Oh... Len's still here.",
    'The swimmer tested positive for three kinds of beans.': 'The swimmer tested positive for three kinds of beans!',
    'I can’t hear you over the customers.': "I can't hear you over the customers!",
    'Last night’s curry left at nine.': "Last night's curry left at nine.",
}


# For gags carried by a sound alone. Keep each sequence in one caption.
SOUNDS = {
    0:['Elevator dings'], 2:['Fart rattles the desk'], 3:['Door spins'],
    4:['Parrot squawks, then farts'], 6:['Tuba blast'], 8:['Three little farts'],
    9:['Seat squeaks'], 12:['A lone toot'], 13:['Long squeak'], 14:['Whistle'],
    16:['Fart, then a golf ball drops'], 19:['Two coughs, one long fart'],
    23:['Short toot'], 24:['Slicer farts'], 26:['Paper rustles'], 27:['Fan starts'],
    28:['Drumroll fart'], 29:['Fart cuts out'], 30:['Chimes ring'], 31:['Door opens'],
    33:['Loud flatulence'], 34:['Tiny toot'], 35:['Low brass'], 38:['Whistle'],
    48:['Crickets'], 50:['Bride farts'], 51:['Bells'], 52:['Fart','Lower fart'],
    59:['Doors close']
}


def script():
    rows = {}
    for line in Path(__file__).with_name('programs.txt').read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        number, program, title, room, *lines = line.split('|')
        assert lines and int(number) not in rows
        rows[int(number)] = program, title, room, lines
        for item in lines:
            assert item[0] in '*~+' or (item[0] in CAST and item[1]==' '), item
    assert list(rows)==list(range(len(rows)))
    return rows


def record(model, item):
    character, voice, speed = CAST[item[0]]
    words = item[2:]
    spoken = DIRECTION.get(words, words)
    key = json.dumps([FORMAT, voice, speed, spoken])
    wav = DRY/(hashlib.sha256(key.encode()).hexdigest()[:18]+'.wav')
    if not wav.exists():
        print(character, words, flush=True)
        result = take(model, spoken, voice, speed)
        sf.write(wav, result, SR, subtype='FLOAT')
    x, rate = sf.read(wav)
    assert rate==SR
    return x


def run():
    DRY.mkdir(parents=True, exist_ok=True)
    DEST.mkdir(parents=True, exist_ok=True)
    scripts = script()
    ids = [int(s) for s in sys.argv[1:] if s.isdigit()] or list(scripts)
    model = booth()
    for i in ids:
        for item in scripts[i][-1]:
            if item[0] not in '*~+':
                record(model, item)
    if '--voices' in sys.argv:
        print('Takes ready', len(ids))
        return
    render(model, scripts, ids)



def studio(clip, room, item):
    import booth_fx as fx
    role = item[0]
    remote = (room in ['line','garage','clinic'] and role in 'MPSJIAF') or (room=='room' and role=='M')
    lo, hi = (303,4350) if remote else (123,8730)
    clip = sosfilt(butter(2,[lo,hi],btype='band',output='sos',fs=SR),clip)
    if remote:
        clip = np.tanh(level(clip,.347))
        clip += fx.noise(np.arange(len(clip)),523.,3990.)*.003
    wide = room in ['hall','pool','field'] or item=='P The ferry.'
    result = np.pad(level(clip,.149 if remote else .155), (0,round(.143*SR)))
    dry = result.copy()
    reflections = [(23,.121),(56,.129),(91,-.073),(129,.049)] if wide else [(12,.063),(28,-.039),(57,.018)]
    for lag, r in reflections:
        fx.mix(result,lag*.001,dry,r*.47 if remote else r)
    if role=='C' and room=='green':
        result=level(sosfilt(butter(1,4960,fs=SR,output='sos'),result),.129)
    return result


def bed(room, t):
    import booth_fx as fx
    if room=='field':
        return level(fx.crowd(t.size/SR),.0143)
    if room=='green':
        return fx.noise(t,977.,3903.)*.0026+fx.noise(t,367.,691.)*.0017
    if room=='line':
        return fx.noise(t,281,4883)*.0016
    if room=='pool':
        return fx.noise(t,470.,941.)*.0064*(1.+.61*np.cos(t*12.12))+fx.noise(t,67.,421.)*.0038
    if room=='garage':
        return (fx.wave(63.+5.*np.sin(6.*t))*.0091+fx.noise(t,58.,313.)*.0071)*(.69+.21*np.cos(3*t))
    if room=='deli':
        sizzle=fx.noise(t,771.,4533.)*.0068+fx.noise(t,168.,549.)*.0053
        for i in range(int(t[-1])//2):
            fx.mix(sizzle,i*2+.637,fx.hit(860.,.311,.47),.026)
            fx.mix(sizzle,i*2+.831,fx.hit(1200.,.218,.22),.018)
        return sizzle
    return fx.noise(t,110.,847.)*.0013


def render(model, scripts, ids):
    import booth_fx as fx
    metadata={}
    for i,(program,title,room,lines) in scripts.items():
        fx.rng=np.random.default_rng(9730+i)
        blocks=[]
        captions=[]
        clock=.045
        effects=iter(SOUNDS.get(i,[]))
        ambient=[]
        for j,item in enumerate(lines):
            if item[0]=='~':
                clock+=float(item[1:])
                continue
            if item[0] in '*+':
                prefix=item[0]
                name,_,alter=item[1:].partition('/')
                x=fx.effect(name)
                if alter:
                    x=resample_poly(x,1000,round(1000*float(alter)))
                underneath=prefix=='+'
                level_fx=.050 if underneath else .128
                if name in ('drumroll','gavel','bell','peep','cricket','chimes','squawk','swing'):
                    level_fx*=.674
                x=level(x,level_fx)
                if name in ('win','tune','cheer'):
                    x*=.674
                blocks.append((clock,x))
                if not underneath:
                    if ambient and (not captions or ambient[-1][0]>captions[-1][0]):
                        ambient[-1][1]=round(clock+len(x)/SR,3)
                    else:
                        ambient.append([round(clock,3),round(clock+len(x)/SR,3),next(effects)])
                    clock+=len(x)/SR+(.025 if j+1<len(lines) and lines[j+1][0]=='*' else .114)
                else:
                    clock+=.036
            else:
                x=studio(record(model,item),room,item)
                blocks.append((clock,x))
                end=clock+len(x)/SR-.131
                captions.append([round(clock,3),round(end,3),CAST[item[0]][0],item[2:]])
                clock=end+.086
                if j+1<len(lines) and lines[j+1][0] in '*+':
                    clock-=.052
        finish=max([clock+.284]+[pos+len(x)/SR for pos,x in blocks])
        t=fx.axis(finish)
        for k,line in enumerate(captions):
            following=captions[k+1][0]-.026 if k+1<len(captions) else finish
            line[1]=round(min(following,line[1]+.419),3)
        filename=DEST/('call_%02d.ogg'%i)
        if i in ids:
            y=bed(room,t)
            for start,x in blocks:
                fx.mix(y,start,x)
            # Even out transient clanks and leave room for the game mix.
            y=.914*np.tanh(.956*y)*fx.fade(t,.011,.082)
            assert np.isfinite(y).all() and len(y)>SR*1.05
            sf.write(filename,y,SR,format='OGG',subtype='VORBIS',compression_level=.6)
        recorded,rate=sf.read(filename)
        assert rate==SR and abs(len(recorded)-len(t))<17, 'Rebuild show '+str(i)
        assert next(effects, None) is None, i
        metadata[i]=[program,title,captions,ambient]
        if i in ids:
            print(f'{i:02d} {title}  {finish:.2f}s  {20*np.log10(np.std(recorded)):.1f}dB',flush=True)
    contents=['extends RefCounted','','# Generated from docs/afterhours/programs.txt by transmission.py.',
              '# Program, episode title, then speech and effects cues in seconds from the recorded audio.',
              'const TRACKS:=[']
    for i,row in metadata.items():
        contents.append('\t'+json.dumps(row,ensure_ascii=False,separators=(',',':'))+',  # %02d'%i)
    contents+= [']','']
    (ROOT/'scripts/draft_reel.gd').write_text('\n'.join(contents),encoding='utf-8')
    print('READY',len(metadata),'programs and replies')


if __name__ == '__main__':
    run()
