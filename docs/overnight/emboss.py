"""Bake orthographic PBR maps from the Blender castings, no rendered light or sky."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter as blur, uniform_filter as mean

out=Path(__file__).resolve().parents[2]/'.build-tools'/'overnight'/'foundry'

def project(obj,width,depth,side):
    raw=np.fromfile(out/(obj+'_master.tri'),dtype='<f4').reshape(-1,3,9)
    return project_mesh(raw,width,depth,side)

def project_mesh(raw,width,depth,side):
    # Godot +Z is down the map. Keep the highest sample including the sloping
    # walls of the glyphs and the rolled outside edge of every stud.
    points=raw[:,:,[0,2,1]].copy()
    points[:,:,:2]=(points[:,:,:2]/[width,depth]+.5)*side-.5
    u,v=(points[:,i]-points[:,0] for i in (1,2))
    det=u[:,0]*v[:,1]-u[:,1]*v[:,0]
    low=np.maximum(0,np.ceil(points[:,:,:2].min(1)).astype(int))
    high=np.minimum(side,1+np.floor(points[:,:,:2].max(1)).astype(int))
    w,h=side if isinstance(side,tuple) else (side,side)
    y=np.full((h,w),-.005,'f')
    paint=np.zeros((h,w,3),'f')
    grid=np.arange(max(w,h),dtype='f')
    for i in np.flatnonzero((abs(det)>.0001)&(low<high).all(1)):
        (a,b),(c,d)=low[i],high[i]
        x=(grid[None,a:c]-points[i,0,0])/det[i]
        z=(grid[b:d,None]-points[i,0,1])/det[i]
        l=v[i,1]*x-v[i,0]*z
        m=u[i,0]*z-u[i,1]*x
        road=y[b:d,a:c]
        h=points[i,0,2]+u[i,2]*l+v[i,2]*m
        keep=(l>=-.00002)&(m>=-.00002)&(l+m<=1.00002)&(h>road)
        road[keep]=h[keep]
        paint[b:d,a:c][keep]=raw[i,0,6:9]
    return y,paint

def pack(data,side,filename):
    x=data.shape[0]//side
    reduced=data.reshape(side,x,side,x,4).mean(axis=(1,3))
    (np.clip(reduced,0,1)*255+.5).astype('u1').tofile(out/filename)

def cast(obj,width,depth,pixels,seed):
    size=2*pixels
    rng=np.random.default_rng(seed)
    h,c=project(obj,width,depth,size)
    dust=rng.standard_normal(h.shape,dtype='f')
    pepper=blur(dust,1.32)*4.6
    clump=mean(pepper,46)*10
    dome=mean(h,9)
    dish=mean(h,35)
    # Grime at contact seams and rubbed high edges, before downsampling.
    convex=np.clip((h-dome)*285+(h-dish)*126,0,1)
    ao=np.clip(1.-np.maximum(0.,dome-h)*115-np.maximum(0.,dish-h)*86-
                 np.maximum(0.,mean(h,92)-h)*33,.26,1.)
    grain=.55*dust+.58*pepper+.26*clump
    pores=np.clip((pepper+clump*.32-1.53)*.63,0,1)
    exposed=np.clip((h-.006)*145,0,1) if obj!='tactile' else np.clip(h*100,0,1)
    c*=((.78+.22*ao)*(1.+.13*grain-.43*pores+.15*convex))[:,:,None]
    finish=np.clip(.806-.193*exposed-.215*convex+pores*.22-.07*grain,.23,.95)
    if obj!='tactile':
        oxide=np.clip((clump+pepper*.45-.69)*.49,0,.85)*(.48+.52*(1.-exposed))
        c+=oxide[:,:,None]*[.10,-.027,-.097]
        finish+=oxide*.21
    under=np.maximum(0.,np.minimum(.00024,.000062*grain))
    h+=under-.00025*pores
    slope=blur(h,1.28)
    z,x=np.gradient(slope,depth/size,width/size)
    k=-.5/np.sqrt(x*x+z*z+1.)
    shade=np.dstack((c,finish))
    surface=np.dstack((.5+x*k,.5+z*k,ao,np.clip((h+.003)/.023,0.,1.)))
    assert np.isfinite(surface).all() and np.isfinite(shade).all()
    pack(shade,pixels,obj+'_cast.rgba')
    pack(surface,pixels,obj+'_relief.rgba')
    print(obj,pixels,'mean coating',np.round(c.mean(axis=(0,1)),3),
          'range (mm)',np.round([h.min()*1000,h.max()*1000],2),flush=True)

if __name__=='__main__':
    cast('inlet',.54,.71,768,123)
    cast('hatch',.844,.844,1024,124)
    cast('tactile',.87,.68,768,125)
