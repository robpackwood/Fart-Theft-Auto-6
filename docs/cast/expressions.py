"""Collect the raw Metal views, motion clip and Blender source in a local viewer."""
from pathlib import Path
from hashlib import sha256
import json
import shutil
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'cinema'))
from showcase import checked, copy_png, result, ROOT, DATA

OUT=ROOT/'dist/Gas City - Expressions'
PAIRED={'Front':'Straight on','':'Three-quarter','Profile':'Profile','DayTalk':'Dialogue',
        'Sun':'Sunset','Night':'Night rain','DayDrive':'In the car','NightDrive':'Night drive'}
POSES={'Smile':'Smile','Glance':'Glance','Focus':'Focus','Blink':'Blink','Voice':'Speaking'}

BODY={'Angle':'Outfit','Side':'Side view','Rear':'Rear view','Stride':'Walking','Waist':'Waistband',
      'Seat':'Back pockets','Step':'Side seam','Back':'Street view'}

def assemble(tag,first_fit='look4',eyewear='body371c',body_tag='body371c'):
    src=result('current',tag)
    checked(src,'PASS views')
    old=ROOT/'dist/Gas City - Cast/After'
    if not old.is_dir():
        old=ROOT/'Production/Gas City - Cast/After'
    smile=result('current',first_fit)
    checked(smile,'PASS views')
    (OUT/'After').mkdir(parents=True,exist_ok=True)
    (OUT/'Before').mkdir(exist_ok=True)
    views={}
    for lead,label in [('hearts','Heartbreaker'),('finger','The Finger')]:
        for group in [PAIRED, POSES]:
            for suffix,title in group.items():
                views[lead+suffix]=[label,title,group is PAIRED or lead+suffix=='heartsSmile']
    glasses=result('current',eyewear)
    checked(glasses,'PASS views')
    for suffix,label in [('','Aviators'),('Turn','Aviators at an angle'),('Sun','Aviators at sunset'),('Night','Aviators at night')]:
        views['heartsAviators'+suffix]=['Heartbreaker',label,False]
    body=result('current',body_tag)
    baseline=result('current','beforeFit')
    for capture in [body,baseline]:
        checked(capture,'PASS views')
    outfits=set()
    for lead,label in [('hearts','Heartbreaker'),('finger','The Finger')]:
        for suffix,title in BODY.items():
            views[lead+suffix]=[label,title,True]
            outfits.add(lead+suffix)
    views['cover']=['Together','Back to back',True]
    for key,(_,_,paired) in views.items():
        file=key+'.png'
        source=glasses if key.startswith('heartsAviators') else src
        if key in outfits or key=='cover' or key.endswith('DayDrive'):
            source=body
        copy_png(source/DATA/file,OUT/'After'/file)
        if paired:
            before=smile/DATA if key=='heartsSmile' else old
            if key in outfits: before=baseline/DATA
            copy_png(before/file,OUT/'Before'/file)
    shutil.copy2(ROOT/'assets/who-dealt-it.png',OUT/'Title.png')
    shutil.copy2(ROOT/'assets/ART-CREDITS.txt',OUT/'Credits.txt')
    shutil.copy2(ROOT/'.build-tools/detail/players/Leads.blend',OUT/'Leads.blend')
    shutil.copy2(ROOT/'.build-tools/performers/Gas City - Body Rigs.blend',OUT/'Bodies.blend')
    shutil.copy2(ROOT/'.build-tools/detail/pattern/Cotton.blend',OUT/'Cotton.blend')
    for movie in ['Expressions.mp4','Walk.mp4']:
        assert (OUT/movie).stat().st_size>500000
    page=Path(__file__).with_suffix('.html').read_text()
    (OUT/'index.html').write_text(page.replace('__SHOTS__',json.dumps(views)))
    files=[p for p in sorted(OUT.rglob('*')) if p.is_file() and p.name not in ['.DS_Store','SHA256.txt']]
    (OUT/'SHA256.txt').write_text(''.join(sha256(p.read_bytes()).hexdigest()+'  '+str(p.relative_to(OUT.parent))+'\n' for p in files))
    print(len(views),'captures,',sum(v[2] for v in views.values()),'before and after pairs')

if __name__=='__main__':
    assemble(*sys.argv[1:])
