"""Assemble the local 3.7 comparison from game renders and benchmark logs."""
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'cinema'))
from showcase import checked, copy_png, data, result, ROOT, DATA

OUT=ROOT/'dist/Gas City - Cast'
STUDIES={
    'Portraits':{'cover':'Back to back','hearts':'Heartbreaker','finger':'The Finger',
                 'heartsDayTalk':'Her speaking pose','fingerDayTalk':'His speaking pose',
                 'heartsFront':'Her expression','fingerFront':'His expression',
                 'heartsProfile':'Temple and waves','fingerProfile':'Crest and jaw'},
    'Free roam':{'play_day':'On foot','play_sunset':'Sunset run','play_rain':'Rain at night'},
    'Clothes':{},'In motion':{},'Lighting':{},'Weather':{},
    'Pedestrians':{'resident'+str(i):'Walker '+str(i) for i in [7,9,11,12,16]}
}
skies=['Trade winds','Clear','High cloud','Sea fog','Drizzle','Sunshower','Squall','Storm','After rain']
for key,role in [('hearts','Her'),('finger','His')]:
    for suffix,label in [('Shirt','shirt'),('Waist','waistband'),('Step','hem in stride'),('Back','back')]:
        STUDIES['Clothes'][key+suffix]=role+' '+label
    for suffix,label in [('DayWalk','walk'),('SunWalk','sunset walk'),('NightWalk','rain walk'),
                         ('DayDrive','day drive'),('SunDrive','sunset drive'),('NightDrive','night drive')]:
        STUDIES['In motion'][key+suffix]=role+' '+label
    for suffix,label in [('Sun','sunset portrait'),('SunTalk','sunset speech'),('Night','rain portrait'),('NightTalk','rain speech')]:
        STUDIES['Lighting'][key+suffix]=role+' '+label
    for i,name in enumerate(skies):
        STUDIES['Weather'][key+'Sky'+str(i)]=name+' · '+('H' if key=='hearts' else 'F')

def build(before,after):
    for base,name,tag in [('control360','Before','orig'),('current','After','cast37')]:
        target=OUT/name
        target.mkdir(parents=True,exist_ok=True)
        for group,entries in STUDIES.items():
            run=tag
            if group=='Free roam':run='live37'
            elif group=='Pedestrians' and name=='Before':run='extras'
            src=result(base,run)
            checked(src,'PASS play' if group=='Free roam' else 'PASS views')
            for key in entries:
                copy_png(src/DATA/(key+'.png'),target/(key+'.png'))
    release=ROOT/'.build-tools/test-runs/cinema-cast-canvas'
    report=(release/DATA/'render-report.txt').read_text()
    installed=re.findall(r'(?:Daylight|Sunset|Rain at night)\s+\d+ frames\s+([\d.]+) FPS',report)
    sizes=re.search(r'3D target\s+(\d+ × \d+)\s+Output\s+(\d+ × \d+)',report)
    assert len(installed)==3 and sizes
    scene_size,screen_size=sizes.groups()
    assert scene_size=='2560 × 1440',scene_size
    (OUT/'Fullscreen').mkdir(exist_ok=True)
    for name in ['Gust-day.png','Gust-sunset.png','Gust-rain.png','render-report.txt']:
        src=release/DATA/name
        if name.endswith('.png'):
            with src.open('rb') as f:
                assert struct.unpack('>II',f.read(24)[16:24])==tuple(map(int,screen_size.split(' × ')))
        shutil.copy2(src, OUT/'Fullscreen'/name)
    shutil.copy2(ROOT/'assets/who-dealt-it.png',OUT/'Title.png')
    shutil.copy2(ROOT/'assets/ART-CREDITS.txt',OUT/'Credits.txt')
    shutil.copy2(ROOT/'.build-tools/detail/players/Leads.blend',OUT/'Leads.blend')
    assert (OUT/'Stride.mp4').stat().st_size>500000
    metrics={k:[data(base,tag) for tag in tags.split(',')] for k,base,tags in
             [('3.6.0','control360',before),('3.7.0','current',after)]}
    html=(Path(__file__).parent.parent/'cinema/showcase.html').read_text()
    html=html.replace('3.6.0','3.7.0').replace('3.5.4','3.6.0').replace('Street Light','The cast')
    html=html.replace('at 2560 × 1440 and scaled it to the fullscreen 3840 × 2160 output',
                      f'at {scene_size} for the fullscreen {screen_size} output')
    html=html.replace('Fullscreen/Report.txt','Fullscreen/render-report.txt')
    html=html.replace('Watch both walks','Play motion study').replace('Sunset walk','Motion study')
    html=html.replace('The walk video follows each animated player at sunset.',
                      'The motion study stages a run, walk, greeting and speech with the two playable rigs.')
    html=html[:html.index('<footer>')]+"""<footer><strong>Gas City · After Hours 3.7</strong>
    <div class="buttons"><a href="Leads.blend">Blender heads and hair</a> ·
    <a href="Fullscreen/render-report.txt">Mac app report</a> ·
    <a href="Credits.txt">Credits and licences</a></div></footer>
    <p>Facial relief adapted from Infinite by Lee Perry-Smith (CC BY 3.0).
    Retargeted motion from 100STYLE by Ian Mason (CC BY 4.0).</p>"""+html[html.index('</main>'):]
    html=html.replace('__VIEWS__',json.dumps(STUDIES)).replace('__METRICS__',json.dumps(metrics))
    (OUT/'index.html').write_text(html.replace('__PACKAGED__',json.dumps(installed)))
    files=[p for p in sorted(OUT.rglob('*')) if p.is_file() and p.name not in ['.DS_Store','SHA256.txt']]
    hashes=[hashlib.sha256(p.read_bytes()).hexdigest()+'  '+str(p.relative_to(OUT.parent)) for p in files]
    (OUT/'SHA256.txt').write_text('\n'.join(hashes)+'\n')
    print(sum(map(len,STUDIES.values())),'comparisons',len(files),'verified files')

if __name__=='__main__':
    build(*sys.argv[1:])
