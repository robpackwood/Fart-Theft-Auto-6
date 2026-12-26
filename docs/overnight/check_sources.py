"""Open each Blender source in the local model environment without executing text blocks."""
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[2]
source = root / 'dist/Gas City - Street Details/Source'
if not source.is_dir():
    source = root / 'Production/Gas City - Street Details/Source'
files = sorted(source.glob('*.blend'))
assert files, 'No Blender files'
failed = []
for scene in files:
    bpy.ops.wm.open_mainfile(filepath=str(scene), load_ui=False, use_scripts=False)
    data = bpy.data
    meshes = [m for m in data.meshes if len(m.polygons)]
    shapes = sum(len(c.splines) for c in data.curves)
    if not (meshes or shapes or any(o.type == 'FONT' for o in data.objects)):
        failed.append(f'{scene.name} has no geometry')
    paths = bpy.utils.blend_paths(absolute=True, packed=False, local=False)
    for path in paths:
        print(f'LINK {scene.name} {path}')
    missing = [p for p in set(paths) if p and not Path(p).exists() and p != '<builtin>']
    for item in missing:
        failed.append(f'{scene.name} missing {item}')
    print(f'OPEN {scene.name}  {len(data.objects)} objects  {len(meshes)} meshes  {shapes} splines  {len(paths)} unpacked paths', flush=True)
if failed:
    raise RuntimeError('\n'.join(failed))
print('PASS', len(files), 'Blender files with geometry and no missing dependencies', flush=True)
