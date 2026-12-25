"""Contact, sediment, oxide and dampness on 9.6 m roof decks.
Read the final Blender assemblies, including the feet and pipes.
"""
import struct
from math import sin, cos, sqrt
from pathlib import Path

import bpy
from mathutils.bvhtree import BVHTree
import numpy as np
from scipy.ndimage import gaussian_filter, distance_transform_edt

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'.build-tools/graphics/models'
N = 384
STEP = 9.6/N
AXIS = np.arange(N)*STEP - 4.8 + STEP*.5
X,Z = np.meshgrid(AXIS, AXIS)
SAMPLES = 64
FALL = .94
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'docs/graphics/sources/Roof Plant.blend'))


def contact(name, base):
    # Each object has a separate preview translation. Its vertices are
    # already relative to the origin used by city.gd on the actual lot.
    mesh = bpy.data.objects[name+'2'].data
    x,y,z = base
    points = [(v.co.x+x, v.co.z+y, -v.co.y+z) for v in mesh.vertices]
    mesh.calc_loop_triangles()
    faces = [tuple(t.vertices) for t in mesh.loop_triangles]
    tree = BVHTree.FromPolygons(points,faces,all_triangles=True)
    lower = np.min(points,axis=0)-FALL
    upper = np.max(points,axis=0)+FALL
    xz = np.where((X>=lower[0])&(X<=upper[0])&(Z>=lower[2])&(Z<=upper[2]))
    rng = np.random.default_rng(195+len(name))
    # Cosine-weighted hemisphere, independently rotated on each texel.
    rays = []
    for k in range(32):
        directions = []
        for i in range(SAMPLES):
            r = sqrt((i+.5)/SAMPLES)
            a = i*2.39996322972865 + k*.19634954
            directions.append((r*cos(a),sqrt(1.-r*r),r*sin(a)))
        rays.append(directions)
    blocked = np.zeros_like(X)
    cover = blocked.copy()
    foot = blocked.copy()
    for j,i in zip(*xz):
        at = (AXIS[i],.003,AXIS[j])
        # Some mounting pads overlap the slab slightly. Probe from
        # below their soles to include the underside, not just the lid.
        hit = tree.ray_cast((AXIS[i],-.1,AXIS[j]),(0.,1.,0.),2.3)
        if hit[0] is not None:
            cover[j,i] = 1.
            if hit[3]-.1<.021:
                foot[j,i] = 1.
                blocked[j,i] = 1.
                continue
        amount = .0
        for v in rays[rng.integers(0,32)]:
            t = tree.ray_cast(at,v,FALL)[3]
            if t is not None:
                amount += 1.-t/FALL
        blocked[j,i] = amount/SAMPLES
    print(name, len(faces), 'triangles', len(xz[0]), 'samples', int(foot.sum()), 'feet')
    assert foot.any() and cover.sum()>=foot.sum() and blocked.max()>.95
    return np.stack([blocked,cover,foot])


def bake(t,seed):
    blocked,cover,foot = t
    noise = np.random.default_rng(seed)
    def terrain(w):
        v = gaussian_filter(noise.standard_normal(X.shape), w)
        return v/v.std()
    def blur(v,w):
        return gaussian_filter(v,w,mode='constant')
    pores = terrain(.75)
    grit = .39*terrain(1.8)+.37*terrain(6)+.24*pores
    # Wind and periodic washes carry iron and dirt away from each lip.
    # Bias drainage to the lower outside edges of the felt.
    stain = np.maximum(blur(cover,.96)-cover,0.)*np.maximum(0.,1.+.65*grit)
    bed = -.72*(np.abs(X)+.63*np.abs(Z))+.061*terrain(4.)+.029*grit
    residue = np.zeros_like(stain)
    dirs = [(0,1),(1,0),(0,-1),(-1,0)]
    weights = [np.exp(np.clip(29*(bed-np.roll(bed,d,axis=(0,1))),-4.,3.)) for d in dirs]
    total = sum(weights)
    for _ in range(48):
        residue += stain
        stain = .916*sum(np.roll(stain*(w/total), d, axis=(0,1)) for d,w in zip(dirs,weights))
        stain[0]=stain[-1]=stain[:,0]=stain[:,-1]=0.
    close = np.exp(-distance_transform_edt(foot<.5)*STEP/.142)
    ao = blur(blocked,.74)*.91 + blur(blocked,2.7)*.09
    sediment = close*(.84+.17*grit+.093*pores)+.12*blur(residue,6)
    oxide = np.maximum(0.,.25+grit)*(.66*blur(residue,1.4)+.21*close)
    damp = (.72*close+.42*blur(residue,3.8))*(1.-.46*cover)
    sheet = np.clip(np.stack([ao,sediment,oxide,damp],axis=-1),0.,1.)
    assert np.isfinite(sheet).all()
    return np.rint(sheet*255).astype('uint8')


def main():
    banks = contact('Chillers',(0.,0.,0.))
    tank = contact('Tank',(2.75,0.,2.16))
    hood = contact('Extractor',(2.55,-.005,2.58))
    hall = contact('NorthLights',(0.,0.,0.))
    layers = [banks,np.maximum(banks,tank),np.maximum(banks,hood),hall]
    OUT.mkdir(exist_ok=True,parents=True)
    with (OUT/'roof_marks.field').open('wb') as f:
        f.write(struct.pack('<III',N,N,len(layers)))
        for i,layer in enumerate(layers):
            data = bake(layer,2571+i)
            print(i,data.mean(axis=(0,1)).round(2))
            f.write(data.tobytes())


if __name__=='__main__':
    main()
