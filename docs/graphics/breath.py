"""Bake a short exhaust pulse in Blender coordinates for a 3D game texture.

Simulate in metres. Field indices are (rearward, up, right), so X increases
first in the voxel stream. The local game axes are (right, up, rearward).
"""
from pathlib import Path

import bpy
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.fft import rfftn, irfftn, fftfreq, rfftfreq

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'.build-tools/graphics/breath'
OUT.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.render.fps=30
scene.frame_end=24
# The animated Blender reference shows the 3D density contour, one
# sample per frame. The game renders the complete voxel fields.
N=72
H=.011
DT=1./90.
FRAMES=24
PACK=40

bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.046,depth=.16,
                                    location=(0,.08,0),rotation=(np.pi/2,0.,0.))
nozzle=bpy.context.object
nozzle.name='Feed • 92 mm'
nozzle.display_type='WIRE'
radius=nozzle.dimensions.x*.5
tip=-nozzle.location.y+.5*nozzle.dimensions.y
coord=np.indices((N,N,N),dtype=np.float32)
z,y,x=(coord-(N-1)*.5)*H
z+=.179
y+=.102
z-=tip
# Start with still air. The gas enters through a circular aperture.
# Vary the shear along the lip so the vortex rolls up unevenly.
radial=np.sqrt(x*x+y*y)
rim=radius+.0038*np.sin(3.*np.arctan2(y,x)+.74)
throat=np.clip(.5+(rim-radial)/.017,.0,1.)*np.exp(-((z-.001)/.018)**4)
hot=np.zeros(x.shape,dtype=np.float32)
velocity=np.zeros((3,N,N,N),np.float32)
random=np.random.default_rng(1154)
turbulence=random.normal(size=velocity.shape).astype(np.float32)
turbulence=gaussian_filter(turbulence,(0,1.35,1.35,1.35))
turbulence/=turbulence.std()

# Helmholtz projection on a padded, periodic air box. A sponge region
# round the outside damps return flow before it reaches the nozzle.
k=fftfreq(N).astype(np.float32)
r=rfftfreq(N).astype(np.float32)
freq=np.array(np.meshgrid(k,k,r,indexing='ij'))
mag=np.sum(freq*freq,axis=0)
mag[0,0,0]=1.
sponge=np.clip((N*.5-np.max(abs(coord-(N-1)*.5),axis=0))/6.,0.,1.)
viscosity=np.exp(-mag*.25)
viscosity[0,0,0]=1.

def project(u):
    spectrum=rfftn(u,axes=(1,2,3),workers=4)
    pressure=np.sum(spectrum*freq,axis=0)/mag
    spectrum-=freq*pressure
    spectrum*=viscosity
    return irfftn(spectrum,axes=(1,2,3),workers=4)*sponge

def at(field,where):
    return map_coordinates(field,where,order=1,mode='constant',prefilter=False)

def advect(u,d,step):
    if step<6:
        speed=(1.97,2.63,2.82,2.37,1.54,.78)[step]
        v=turbulence*.486
        v[0]+=speed
        v[1]+=.046-.42*x/radius
        v[2]+=.42*y/radius
        u+=(v-u)*throat
        d=np.maximum(d,throat)
    # Warm vapour rises. The jet carries its own momentum after cutoff.
    u[1]+=DT*4.87*d
    u=project(u)
    back=coord-u*(DT/H)
    moved=np.stack([at(f,back) for f in u])
    first=at(d,back)
    # A limited backward correction keeps the core from disappearing
    # after repeated trilinear resampling. Edges cannot go negative.
    reverse=at(first,coord+u*(DT/H))
    corrected=first+.38*(d-reverse)
    d=np.clip(corrected,0.,np.minimum(1.,first*1.29))*sponge
    return moved,d

# Store a tight moving box for each frame. A shader can then march the
# entire plume with the same number of samples as it expands and rises.
samples=(np.indices((PACK,PACK,PACK),dtype=np.float32)+.5)/PACK-.5
fields=[]
poses=[]
capture=[]
def pack(density,frame):
    mass=np.sum(density)
    center=np.array([np.sum(density*a)/mass for a in (z,y,x)])
    width=.224+.389*(frame/FRAMES)**.819
    lookup=samples*width/H+(center[:,None,None,None]-np.array(
        [z[0,0,0],y[0,0,0],x[0,0,0]])[:,None,None,None])/H
    rho=at(density,lookup)
    band=np.max(np.abs(samples),axis=0)
    fade=np.clip((.495-band)/.073,.0,1.)
    rho*=fade
    assert np.isfinite(rho).all() and rho.max()>.01 and mass>5.
    fields.append(np.round(np.sqrt(np.minimum(rho,1.))*255).astype(np.uint8))
    poses.append((*center[::-1],width))
    coverage=rho.sum()*(width/(PACK*H))**3/mass
    capture.append(coverage)
    print('Pulse',frame,'mass',round(float(mass),1),'peak',round(float(rho.max()),3),
          'position',center[::-1].round(3),'coverage',round(coverage,3),flush=True)

for step in range(FRAMES*3):
    velocity,hot=advect(velocity,hot,step)
    if step%3==2:pack(hot,step//3+1)
np.stack(fields).tofile(OUT/'pulse.r8')
np.asarray(poses,dtype='<f4').tofile(OUT/'bounds.f32')
assert .93<min(capture) and max(capture)<1.04
print('PASS pressure projection and density export')

# Generate an editable density contour from the actual samples used by the
# game. Place one vertex near each cell crossed by the .104 isosurface
# and join the four cells meeting each sign-changing edge.
def contour(field,bounds,index):
    inside=field>np.sqrt(.104)*255
    mask=inside[:-1,:-1,:-1]
    active=np.zeros_like(mask)
    for off in np.ndindex((2,2,2)):
        piece=tuple(slice(i,i+PACK-1) for i in off)
        active|=mask!=inside[piece]
    points=np.transpose(np.nonzero(active))
    ids=np.zeros_like(active,dtype=np.int32)
    ids[active]=np.arange(len(points))
    faces=[]
    for axis in range(3):
        crossing=np.diff(inside,axis=axis)
        origin=np.transpose(np.nonzero(crossing))
        offset=np.eye(3,dtype=int)
        a,b=offset[(axis+1)%3],offset[(axis+2)%3]
        cells=[origin,origin-a,origin-a-b,origin-b]
        corners=np.stack([ids[tuple(cell.T)] for cell in cells],axis=1)
        for quad,reverse in zip(corners.tolist(),inside[tuple(origin.T)]):
            faces.append(quad[::-1] if reverse else quad)
    cloud=(points[:,::-1]+1.-PACK/2.)*(bounds[3]/PACK)+np.array(bounds[:3])
    cloud[:,2]*=-1.
    name='Pulse %02d'%(index+1)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(cloud[:,[0,2,1]].tolist(),[],faces)
    assert not mesh.validate()
    mesh.update()
    mesh.materials.append(vapor)
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    for poly in mesh.polygons:
        poly.use_smooth=True
    mod=obj.modifiers.new('Relax grid','SMOOTH')
    mod.factor=.72
    mod.iterations=3
    obj['peak_density']=(float(field.max())/255.)**2
    obj['age_seconds']=(index+1)/30.
    for tick,on in ((0,False),(index+1,True),(index+2,False)):
        obj.hide_viewport=obj.hide_render=not on
        obj.keyframe_insert(data_path='hide_viewport',frame=tick)
        obj.keyframe_insert(data_path='hide_render',frame=tick)

vapor=bpy.data.materials.new('Condensation contour')
vapor.diffuse_color=(.57,.69,.82,1.)
for i,(p,b) in enumerate(zip(fields,poses)):
    contour(p,b,i)
scene.frame_set(14)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active
        space.region_3d.view_distance=.86
        space.region_3d.view_location=(0,-.11,.08)
        space.clip_start=.002
        space.overlay.show_floor=False
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'docs/graphics/sources/Manifold.blend'),compress=True)
print('PASS',len(fields),'volume samples')
