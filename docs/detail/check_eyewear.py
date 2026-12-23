"""Check the fit of Heartbreaker's actual aviators against her Blender mesh.

Run eyewear.gd after changes to the outfit, then run this in the Blender
Python environment with the raw player meshes from players.py available.
The expression samples use the authored key before the live eyelid and
small jaw corrections. Review turns and speech in likeness_fit.gd as well.
"""
from pathlib import Path
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree

DATA=Path(__file__).resolve().parents[2]/'.build-tools'/'detail'/'players'


def main():
    with (DATA/'aviators.bin').open('rb') as stream:
        count=int.from_bytes(stream.read(4),'little')
        frame=np.fromfile(stream,'<f4',3*count).reshape(-1,3)
        triangles=np.fromfile(stream,'<i4').reshape(-1,3)
    assembly=BVHTree.FromPolygons(frame.tolist(),triangles.tolist(),all_triangles=True)
    head=np.fromfile(DATA/'singer.vertices','<f4').reshape(-1,10)
    faces=np.fromfile(DATA/'singer.elements','<i4').reshape(-1,3)
    faces=faces[(head[faces,8]==0).all(axis=1),::-1]
    smile=np.fromfile(DATA/'singer.channel1','<f4').reshape(-1,4)
    x,y,z=np.abs(frame.T)
    rim=(x>.017)&(y<.098)&(z>.075)
    pads=(x<.015)&(y<.110)
    for weight in [0.,.33,.66,1.]:
        skin=head[:,:3]+weight*smile[:,:3]
        tree=BVHTree.FromPolygons(skin.tolist(),faces.tolist(),all_triangles=True)
        # The eye openings have an inside lip. Its nearest normal can
        # point backwards even with a clear gap in front of the cheek.
        # Test actual triangle pairs, then measure the separation in mm.
        assert not assembly.overlap(tree), 'Glasses intersect the authored head'
        gap=np.array([1000*tree.find_nearest(point)[3] for point in frame])
        print('Smile %.2f   min rim %.2f   pad %.2f   stem %.2f mm' %
              (weight,gap[rim].min(),gap[pads].min(),gap[z<.07].min()))
        assert gap[rim].min()>1., 'Reserve clearance for the runtime cheek lift'
        for side in [-1,1]:
            assert gap[pads & (frame[:,0]*side>0)].min()<1., 'Floating pad'
    print('PASS aviator clearance')


if __name__=='__main__':
    main()
