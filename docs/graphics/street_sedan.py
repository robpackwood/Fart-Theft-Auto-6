"""Reduce the two worn sedans from the actual donor in Blender 4.5.

Run in a standalone bpy environment, then run pack_street_sedan.gd. Both
damage variants bend the same vertices in fleet.gd at load time.
"""
from pathlib import Path
import struct

import bpy

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / '.build-tools/graphics/street_sedan'
SLOTS = ('paint', 'glass.001', 'black.001', 'clearlens', 'redlens', 'chrome')
SKIP = ('Brake caliper', 'Ventilated brake rotor', 'Brake rotor hat', 'Rotor drill recess',
        '107 reused', 'Siped tread blocks', 'Steering', 'Rear registration', 'Front license',
        'Wiper ', 'Rear parking sensor', 'Fuel filler seam', 'Hood shut', 'Door panel shut', 'Distinct trunk lid shut',
        'Rear bumper corner joint', 'Rear bumper joint', 'Tail lamp optical separator')


def budget(name, count):
    if name.startswith('Watertight'):
        return 1120
    if name.startswith('Crowned'):
        return 116
    if name.startswith(('Rolled fender', 'Wheelhouse inner')):
        return 68
    if name.startswith(('Recessed grille blade', 'Satin door pull', 'Recessed handle')):
        return 12
    if name.startswith(('Sloping rear', 'Front side', 'Rear side', 'Raked laminated')):
        return 38
    return min(86, max(16, round(count * .087)))


def outside_glass(obj, output):
    # The donor has six laminated panes. Keep a regular sample of the
    # 13 x 13 outer grid on each. A flat-plane decimator would leave
    # long diagonals that buckle when fleet.gd raises the two roofs.
    mesh = obj.data
    assert len(mesh.vertices) == 338 and len(mesh.polygons) == 672
    first = tuple(mesh.polygons[0].vertices)
    assert first in ((0, 13, 14), (0, 1, 14)), first
    basis = obj.matrix_world
    normal = basis.to_3x3().inverted().transposed()
    data = {}
    for tri in mesh.loop_triangles:
        if max(tri.vertices) >= 169:
            continue
        for loop in tri.loops:
            i = mesh.loops[loop].vertex_index
            point = basis @ mesh.vertices[i].co
            n = (normal @ mesh.corner_normals[loop].vector).normalized()
            data[i] = struct.pack('<8f', point.x, point.z, -point.y, n.x, n.z, -n.y, 0., 0.)
    for x in range(0, 12, 2):
        for y in range(0, 12, 2):
            i = x * 13 + y
            face = [i, i+2, i+28, i, i+28, i+26]
            if first[1] == 1:
                face.reverse()
            for k in face:
                output.extend(data[k])


def build():
    DEST.mkdir(exist_ok=True, parents=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(ROOT / 'assets/sedan.glb'))
    rows = {slot: bytearray() for slot in SLOTS}
    graph = bpy.context.evaluated_depsgraph_get()
    for obj in sorted(bpy.context.scene.objects, key=lambda x: x.name):
        if obj.type != 'MESH' or obj.name.startswith(SKIP):
            continue
        if not any(slot.material and slot.material.name in rows for slot in obj.material_slots):
            continue
        if obj.active_material and obj.active_material.name == 'glass.001':
            outside_glass(obj, rows['glass.001'])
            continue
        # Each lens and grille element has its own budget. A single
        # reduction of the whole body can erase the pillars and light covers.
        count = len(obj.data.polygons)
        mod = obj.modifiers.new('Street', 'DECIMATE')
        mod.ratio = min(1., budget(obj.name, count) / count)
        mod.use_collapse_triangulate = True
    bpy.context.view_layer.update()
    for obj in sorted(bpy.context.scene.objects, key=lambda x: x.name):
        if 'Street' not in obj.modifiers:
            continue
        result = obj.evaluated_get(graph)
        mesh = result.data
        basis = result.matrix_world
        normal = basis.to_3x3().inverted().transposed()
        normals = mesh.corner_normals
        uv = mesh.uv_layers.active
        for tri in mesh.loop_triangles:
            slot = mesh.materials[tri.material_index].name
            if slot not in rows:
                continue
            # glTF and Blender use opposite V origins. Godot's front face
            # winds clockwise. Restore the donor's +Y up and -X forward.
            for i in reversed(tri.loops):
                point = basis @ mesh.vertices[mesh.loops[i].vertex_index].co
                n = (normal @ normals[i].vector).normalized()
                u, v = uv.data[i].uv if uv else (.5, .5)
                rows[slot].extend(struct.pack('<8f', point.x, point.z, -point.y, n.x, n.z, -n.y, u, 1.-v))

    total = 0
    for name, data in rows.items():
        assert data and len(data) % 96 == 0, name
        print(name, len(data) // 96, 'triangles')
        total += len(data) // 96
        (DEST / (name + '.bin')).write_bytes(data)
    print('Street sedan', total, 'triangles')


if __name__ == '__main__':
    build()
