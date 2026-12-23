"""Build an editable studio with one copy of each packed material and room."""
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / '.build-tools' / 'surfaces'
FILE = ROOT / 'dist' / 'Gas City - Surface Studio.blend'
RECIPES = {
    'complexion_field': 'Pigment and capillaries',
    'jersey': 'Ring spun cotton',
    'boucle': 'Handwoven upholstery',
    'walnut': 'Black walnut',
    'terrazzo': 'Hand poured terrazzo',
    'mineral': 'Stone •',
    'weathering': 'Masonry •',
    'slate': 'Split slate',
    'glazing': 'Glazing •',
    'lawn': 'Garden •',
    'concrete': 'Sidewalk •',
    'macadam': 'Road metal',
    'fissures': 'Street distress',
    'enamel': 'Struck metal',
    'patina': 'Living metal',
    'linoleum': 'Linoleum •',
    'spindrift': 'Spindrift •',
    'tideline': 'Tideline •',
    'shoal': 'Shoal •',
    'vapor': 'Backdraft •',
    'down': 'Down •',
    'catseye': 'Cats eyes •',
    'pressed': 'Roll formed •',
    'clinker': 'Fire clay •',
    'awning': 'Awning •',
    'griddle': 'Griddle •',
    'rumple': 'Rumple •',
}


def assemble():
    bpy.ops.wm.open_mainfile(filepath=str(WORK / 'window_sets.blend'))
    bpy.context.preferences.filepaths.save_version = 0
    scene = bpy.context.scene
    banks = list(scene.collection.children)
    assert len(banks) == 20
    notes = bpy.data.texts.new('Start here')
    notes.write("""GAS CITY    /    SURFACE STUDIO

Start in the camera view of the Reading room. The sixteen sets share
one projection camera. Enable a single collection at a time in the
Outliner, using both the monitor and camera icons. The quilt, pillow,
chair and palm collections are the actual furniture source meshes.

The material assets in Current File are linear data bakes. Each one
contains an editable node graph and its packed output image. The RGB
channels represent separate controls for the game shaders. The hidden
sample board holds one square of each so you can inspect it in Shading.
The drivers for the game export are in docs/surfaces in the project.

The two After Hours collections hold the deli sign, sandwich, counter
props, pond family and fountain pedestal in real metres. The vertex
animation is in the game's shaders. The editable meshes retain their
part identifiers under the finish and role custom properties.

WINDOW SETS

""")
    for index, group in enumerate(banks[4:]):
        group.name = '%02d   %s' % (index+1, group.name)
        notes.write(group.name + '\n')
    notes.write('\nMATERIAL ASSETS\n\n')
    samples = bpy.data.collections.new('Baked material samples')
    scene.collection.children.link(samples)
    samples.hide_viewport = samples.hide_render = True
    for index, (key, prefix) in enumerate(RECIPES.items()):
        # A bake session may contain more than one node tree. Append
        # only the target recipe so every source image is packed once.
        with bpy.data.libraries.load(str(WORK / (key+'.blend')),link=False) as (src,dst):
            dst.materials = [name for name in src.materials if name.startswith(prefix)]
        mat, = dst.materials
        assert mat.use_nodes
        image = mat.node_tree.nodes.active.image
        assert image.name == key and image.packed_file, (key, image.name)
        mat.use_fake_user = True
        mat['game_tile'] = key
        mat.asset_mark()
        mat.asset_data.author = 'Gas City'
        mat.asset_data.description = mat.name + '  /  packed linear RGB'
        mat.asset_data.tags.new('Cycles')
        mat.asset_data.tags.new(key)
        notes.write(key.ljust(20) + mat.name + '\n')
        mesh = bpy.data.meshes.new(key)
        mesh.from_pydata([(-.41,0.,-.41),(.41,0.,-.41),(.41,0.,.41),(-.41,0.,.41)],[],[(0,1,2,3)])
        mesh.update()
        uv = mesh.uv_layers.new()
        for loop, coord in zip(uv.data, [(0,0),(1,0),(1,1),(0,1)]):
            loop.uv = coord
        mesh.materials.append(mat)
        sample = bpy.data.objects.new(key,mesh)
        sample.location = (index%4-1.5,0.,3.-(index//4))
        samples.objects.link(sample)
    notes.write('\nAFTER HOURS\n\n')
    for source,label in [('deli','Silent But Deli'),('ducks','Duck Garden')]:
        display = bpy.data.collections.new('After Hours  /  '+label)
        scene.collection.children.link(display)
        display.hide_viewport = display.hide_render = True
        with bpy.data.libraries.load(str(WORK/(source+'.blend')),link=False) as (src,dst):
            dst.collections = list(src.collections)
        for group in dst.collections:
            display.children.link(group)
            notes.write(label.ljust(20)+group.name+'\n')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == 'VIEW_3D':
                view = area.spaces.active
                view.region_3d.view_perspective = 'CAMERA'
                view.overlay.show_overlays = False
                view.shading.color_type = 'MATERIAL'
            elif area.type == 'TEXT_EDITOR':
                area.spaces.active.text = notes
    FILE.parent.mkdir(exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(FILE), compress=True)


def verify():
    bpy.ops.wm.open_mainfile(filepath=str(FILE))
    found = set()
    for material in bpy.data.materials:
        key = material.get('game_tile')
        if not key:
            continue
        img = material.node_tree.nodes.active.image
        assert img.packed_file and img.size[0] in (1536,2048)
        assert img.size[0] == img.size[1] and material.asset_data
        found.add(key)
    assert found == RECIPES.keys()
    children = bpy.context.scene.collection.children
    assert len(children) == 23 and len([g for g in children if not g.hide_render]) == 1
    assert all(len(c.all_objects)>0 for c in children)
    assert all(len(children[i].children)==3 for i in (21,22))
    assert all(obj.get('finish') is not None and obj.get('role') is not None
               for c in (children[21],children[22]) for obj in c.all_objects)
    assert not bpy.data.libraries
    print('Verified %d packed node graphs, 16 rooms, 4 furniture collections and 6 After Hours models' % len(found))


if __name__ == '__main__':
    assemble()
    verify()
