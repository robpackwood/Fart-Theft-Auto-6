"""Assemble an offline gallery from matching Godot viewport captures."""
from pathlib import Path
import re, shutil, sys

here = Path(__file__).resolve().parent
root = here.parents[1]
runs = root/'.build-tools/native/qa/.build-tools/test-runs'
output = root/'dist/Gas City - Blender Details'
views = output/'Views'
views.mkdir(parents=True,exist_ok=True)
template = (here/'gallery.html').read_text()
names = re.findall(r'^\["(?:Players|Garage|City)","(\w+)"',template,re.M)
assert len(names) == len(set(names)) > 10
def run(name):
    base = root/'.build-tools/native/detail-control/.build-tools/test-runs' if name=='control' else runs
    return base/('atelier-'+name)

def frames(tag):
    assert 'PASS views' in (run(tag)/'details.txt').read_text()
    return run(tag)/'Library/Application Support/Godot/app_userdata/Gas City'

players = set(re.findall(r'^\["Players","(\w+)"',template,re.M))
# The latest pass changes the players. Keep the original city and vehicle
# comparisons, and use the immediately previous build for the characters.
prior = frames(sys.argv[3])
for suffix,tag in [('old','control'),('new',sys.argv[1])]:
    folder = frames(tag)
    for label in names:
        source = prior if suffix=='old' and label in players else folder
        src = source/(label+'.png')
        with src.open('rb') as f:
            header = f.read(24)
        assert header[16:24] == bytes.fromhex('0000064000000384'),src
        shutil.copyfile(src,views/(label+'-'+suffix+'.png'))
shutil.copyfile(frames(sys.argv[1])/'default.png',views/'default.png')
shutil.copyfile(root/'assets/who-dealt-it.png',views/'title.png')
for file in ('BarlowCondensed-BlackItalic.ttf','barlow-OFL.txt'):
    shutil.copyfile(root/'assets/type'/file,views/file)

def read(tag,dim):
    lines = (run(tag)/(dim+'.log')).read_text()
    assert 'High + RT' in lines and 'scale 1.00' in lines and 'VSync On' in lines
    assert 'ERROR:' not in lines
    return dict(re.findall(r'^(Daylight|Sunset|Rain at night) +\d+ frames +([.\d]+) FPS',lines,re.M))

rows = []
for dim in ('1440p','900p'):
    old,new = read('control',dim),read(sys.argv[2],dim)
    for label in ('Daylight','Sunset','Rain at night'):
        rows.append(f'<tr><td>{label}</td><td>{dim}</td><td>{old[label]}</td><td>{new[label]}</td></tr>')
(output/'index.html').write_text(template.replace('<!--BENCH-->','\n'.join(rows)))
print(len(names),'matched pairs',len(rows),'runs')
