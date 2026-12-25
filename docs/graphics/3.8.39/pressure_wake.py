"""Steady pressure response for the two evaluated Blender hulls."""
from pathlib import Path
import struct

import numpy as np
from scipy import fft
from scipy.ndimage import gaussian_filter

ROOT=Path(__file__).resolve().parents[3]
DIR=ROOT/'.build-tools/graphics/models'
STEP=.125
G=9.81
H,W=768,1536
z,x=np.mgrid[-H//2:H//2,-W//2:W//2]
x=(x+.5)*STEP
z=(z+.5)*STEP
kx=fft.rfftfreq(W,STEP)[None,:]*(2*np.pi)
kz=fft.fftfreq(H,STEP)[:,None]*(2*np.pi)
k=np.hypot(kx,kz)


def waterline(key):
    hull=np.fromfile(DIR/(key+'2.tri'),'<f4').reshape(-1,3,20)
    # Slice the topsides above the antifouling stripe. Remove the
    # corner duplicates at the stern and sort the starboard samples.
    p=hull[:,:,0:3][hull[:,:,9]==2]
    p=np.unique(p[(p[:,2]>0.)&(abs(p[:,1]-.31)<.0002)],axis=0)
    p=p[p[:,0].argsort()]
    assert len(p)>40
    return np.interp(x[0],p[:,0],p[:,2],left=0.,right=0.)


def solve(key, speed):
    radius=waterline(key)
    forcing=gaussian_filter((abs(z)<radius)*1.,.48/STEP)
    # Evaluate the linear gravity wave response in the translating
    # frame. Weak damping radiates the wake aft and stops wraparound.
    frequency=speed*kx
    drag=.214+.069*k*k
    elev=fft.irfft2(-fft.rfft2(forcing)*k*G/(G*k-(frequency+1j*drag)**2))
    outside=(abs(z)>radius+.13)&(x>-35.)
    peak=elev[outside].max()
    elev*=(.512 if speed<8. else .443)/peak
    print(key,len(radius[radius>0.]),radius.max(),np.min(elev),np.max(elev))
    dz,dx=np.gradient(elev,STEP)
    horizontal=fft.irfft2(fft.rfft2(elev)*k)
    steep=np.hypot(dx,dz)
    force=np.maximum(.0,horizontal*.72+steep*.73)
    print('off-body',np.percentile(steep[outside & (abs(z)<10.) & (x<10.)],[50,90,99,100]))
    # Keep the slope of the linear solution but limit the steepest
    # near-field values. Track entrained bubbles back along the flow.
    breaking=np.clip((force-.070)*2.17,0.,1.)**1.61
    breaking*=np.clip((radius.max()*3.91-x)*.3,0.,1.)
    run=-(x+(10.4 if speed<8. else 6.18))
    screw=.521*(2.88 if speed<8. else 1.94)
    wake=np.exp(-((abs(z)-screw)/(.357+.066*np.maximum(run,0.)))**2)
    wash=wake*np.clip((run+.421)*1.33,0.,1.)*np.exp(-np.maximum(.0,run)*.095)
    # March from bow to stern, following lateral drift, with increasing
    # diffusion downstream of both screws.
    back=np.zeros_like(elev)
    line=np.arange(H)
    current=np.zeros(H)
    for i in range(W//2+144,W//2-625,-1):
        cross=-.327*dz[:,i]+.047*np.tanh(z[:,i])*wash[:,i]
        foam=np.interp(line-cross,line,current)
        diffusion=.213+.184*wash[:,i]
        foam+=diffusion*(np.roll(foam,-1)+np.roll(foam,1)-2*foam)
        source=breaking[:,i]/.526+wash[:,i]/.40
        current=1.-(1.-foam*np.exp(-STEP/(speed*1.46)))*np.exp(-STEP*source)
        back[:,i]=current
    gate=np.clip((x+78.)/14.,0.,1.)*np.clip((17.-x)/5.,0.,1.)
    gate*=np.clip((28.-abs(z))/6.,0.,1.)
    # The low-density propeller filaments stay separate at the stern,
    # then combine in the wash while still carrying curved wave crests.
    atlas=np.stack([.50196+.49*np.tanh(1.49*dx)*gate,
                    .50196+.49*np.tanh(1.49*dz)*gate,
                    (breaking+.209*wash)*gate,back*gate],axis=-1)
    data=atlas[H//2-224:H//2+224,W//2-624:W//2+144]
    print('mean crest, tail',np.mean(data[...,-2:],axis=(0,1)))
    assert np.isfinite(data).all()
    return np.rint(255.*np.clip(data,0.,1.)).astype('u1')


if __name__=='__main__':
    atlas=np.stack([solve('CoastLaunch',10.4),solve('IslandFerry',6.85)])
    assert atlas.shape==(2,448,768,4)
    with (DIR/'ship_wake.field').open('wb') as out:
        out.write(struct.pack('<III',768,448,2))
        atlas.tofile(out)
