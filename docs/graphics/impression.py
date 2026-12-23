"""Measure the unloaded and compressed contact patches on the actual shoe."""
from pathlib import Path
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
SIZE = 256
PITCH, WIDTH = .201, .818


def bake():
    # Blender +Z is game up. Trace vertically from the pavement. The
    # nearest hit determines whether the steel or rubber touches first.
    bpy.ops.wm.open_mainfile(filepath=str(ROOT/'docs/graphics/sources/TrackShoe.blend'),
                             load_ui=False, use_scripts=False)
    scene = bpy.context.scene
    graph = bpy.context.evaluated_depsgraph_get()
    points, triangles = [], []
    for item in scene.objects:
        if item.type!='MESH':continue
        placed = item.evaluated_get(graph)
        mesh = placed.to_mesh()
        start = len(points)
        points.extend(placed.matrix_world@vertex.co for vertex in mesh.vertices)
        mesh.calc_loop_triangles()
        triangles.extend([start+i for i in tri.vertices] for tri in mesh.loop_triangles)
        placed.to_mesh_clear()
    tree = BVHTree.FromPolygons(points, triangles, all_triangles=True)
    floor = min(p.z for p in points)
    assert abs(floor+.078)<.0001
    level = np.zeros((SIZE,SIZE),dtype=np.float32)
    for row in range(SIZE):
        y = (.5-(row+.5)/SIZE)*PITCH
        for column in range(SIZE):
            x = ((column+.5)/SIZE-.5)*WIDTH
            hit = tree.ray_cast((x,y,floor-.03),(0,0,1),.037)[0]
            if hit is not None:
                level[row,column] = max(0.,1.-(hit.z-floor)/.0049)
    assert .22 < level.mean() < .61
    def diffuse(metres):
        return gaussian_filter(level,(metres*SIZE/PITCH,metres*SIZE/WIDTH),mode='constant')
    # First contact, scrub during a turn, and damp dirt transfer.
    channels = np.stack([diffuse(r) for r in (.0013,.0058,.015)],axis=2)
    target = ROOT/'.build-tools/detail/tiles'
    target.mkdir(parents=True,exist_ok=True)
    np.round(channels*255).astype('uint8').tofile(target/'impression.rgb')
    print('Measured contact',level.mean(),'width',WIDTH,'pitch',PITCH)


if __name__ == '__main__':
    bake()
