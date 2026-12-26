"""Publish the original game captures and measured frame times locally."""
from pathlib import Path
import json
import re
import shutil
import struct
import sys

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT/'.build-tools'/'cinema'
DIST = ROOT/'dist'/'Gas City - Street Light'
DATA = Path('Library/Application Support/Godot/app_userdata/Gas City')
VIEWS = {
    'Players': {
        'cover':'Back to back', 'hearts':'Heartbreaker', 'finger':'The Finger',
        'heartsFront':'Her expression', 'fingerFront':'His expression',
        'heartsProfile':'Part and waves', 'fingerProfile':'Hair and stubble',
        'together':'Midday', 'duo':'Photo Mode', 'default':'Street portrait'
    },
    'Free roam': {'play_day':'On foot', 'play_sunset':'Sunset run', 'play_rain':'Rain at night'},
    'Wardrobe': {
        'heartsWaist':'Fitted hem', 'fingerWaist':'Waistband',
        'heartsWalk':'Her stride', 'fingerWalk':'His stride', 'heartsBack':'Long hair',
        'fingerBack':'Back panel', 'heartsShirt':'Her shirt', 'fingerShirt':'His shirt',
        'heartsStep':'Hip and hem', 'fingerStep':'Arm swing',
        'heartsSeat':'Seated fit', 'fingerSeat':'Seated drape'
    },
    'City': {
        'wall':'Upper windows', 'shops':'Storefronts', 'stone':'Kiln-fired brick',
        'brick':'Warehouse', 'gold':'Low sun', 'corner':'Intersection',
        'boulevard':'Golden hour', 'midnight':'After dark',
        'night':'Night skyline', 'avenue':'Long view'
    },
    'Surfaces': {
        'road':'Aggregate', 'wetroad':'Standing water', 'ring':'Street repairs',
        'lane':'Wheel tracks', 'crosswalk':'Road markings', 'sidewalk':'Curb',
        'crown':'Palm canopy', 'grass':'Ground cover', 'park':'Park', 'lawn':'Median'
    },
    'Garage': {
        'car':'Daylight paint', 'wet':'Wet clearcoat', 'wheel':'Rim and valve',
        'lamp':'Front fascia', 'stack':'Instruments', 'cabin':'Rear seat'
    }
}

def result(base, tag):
    return WORK/base/'.build-tools/test-runs'/tag

def checked(folder, expect):
    log = (folder/'results.txt').read_text()
    assert 'ERROR:' not in log and expect in log,folder
    return log

def data(base, tag):
    log = checked(result(base,tag),'3D scale 1.00')
    assert 'Window     (2560, 1440)' in log and 'High + RT' in log
    lines = re.findall(r'^(Daylight|Sunset|Rain at night)\s+(\d+) frames\s+([\d.]+) FPS\s+([\d.]+) ms average\s+([\d.]+) ms p95\s+([\d.]+) FPS 1% low',log,re.M)
    assert len(lines)==3,log
    return [dict(light=t[0],frames=int(t[1]),fps=float(t[2]),avg=float(t[3]),
                 p95=float(t[4]),low=float(t[5])) for t in lines]

def copy_png(src,dst):
    with src.open('rb') as f:
        header=f.read(24)
        assert header[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',header[16:24])==(2560,1440),src
    if not dst.exists() or src.stat().st_mtime_ns!=dst.stat().st_mtime_ns:
        shutil.copy2(src,dst)

def build(before, after):
    for base,name,tag in [('control','Before','before'),('current','After','final')]:
        folder=DIST/name
        folder.mkdir(parents=True,exist_ok=True)
        checked(result(base,tag),'PASS views')
        checked(result(base,'live'),'PASS play')
        for entries in VIEWS.values():
            for file in entries:
                source=result(base,'live' if file.startswith('play_') else tag)
                copy_png(source/DATA/(file+'.png'),folder/(file+'.png'))
    release=ROOT/'.build-tools/test-runs/cinema-display'
    packaged = (release/'app.log').read_text()
    assert '3D target  2560 × 1440    Output  3840 × 2160' in packaged and 'ERROR:' not in packaged
    target=DIST/'Fullscreen'
    target.mkdir(exist_ok=True)
    for light in ('day','sunset','rain'):
        src = release/DATA/('Gust-'+light+'.png')
        with src.open('rb') as f:
            assert struct.unpack('>II',f.read(24)[16:24])==(3840,2160)
        shutil.copy2(src,target/src.name)
    report = (release/DATA/'render-report.txt').read_text()
    (target/'Report.txt').write_text(report)
    installed = re.findall(r'(?:Daylight|Sunset|Rain at night)\s+\d+ frames\s+([\d.]+) FPS', report)
    assert len(installed)==3
    shutil.copy2(ROOT/'assets/who-dealt-it.png',DIST/'Title.png')
    for file in ['Leads','Boulevard','Garage']:
        folder=DIST/'Blender'
        folder.mkdir(exist_ok=True)
        shutil.copy2(ROOT/'.build-tools/detail'/('players' if file=='Leads' else 'parts')/(file+'.blend'),folder)
    for file in ['Cotton','Materials']:
        path = Path('Gas City - Blender Details/Source') / (file + '.blend')
        source = ROOT / 'dist' / path
        shutil.copy2(source if source.is_file() else ROOT / 'Production' / path, DIST/'Blender')
    assert (DIST/'Stride.mp4').stat().st_size>500000
    series={key:[data(base,tag) for tag in tags.split(',')]
            for key,base,tags in [('3.5.4','control',before),('3.6.0','current',after)]}
    for version,runs in series.items():
        print(version,len(runs),'runs',[[x['fps'] for x in run] for run in runs])
    template=Path(__file__).with_name('showcase.html').read_text()
    page=template.replace('__VIEWS__',json.dumps(VIEWS)).replace('__METRICS__',json.dumps(series))
    (DIST/'index.html').write_text(page.replace('__PACKAGED__',json.dumps(installed)))
    print(sum(map(len,VIEWS.values())),'pairs')

if __name__=='__main__':
    build(*sys.argv[1:])
