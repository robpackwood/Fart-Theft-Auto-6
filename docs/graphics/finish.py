"""Sample raised surface detail in millimetres and bake RG normals, roughness,
and pigment variation. Linear data, no colour correction. Repeatable seed."""
import numpy as np
from scipy.ndimage import gaussian_filter
from pathlib import Path
out=Path(__file__).resolve().parents[2]/'.build-tools/graphics/models'
out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(82711)
def bake(name,h,w):
    y,x=np.mgrid[0:h,0:w]
    def noise(blur):
        a=gaussian_filter(rng.normal(size=(h,w)).astype('f'),blur,mode='wrap')
        return a/a.std()
    def gouge(u,v,length,tilt,width):
        a=(x-u)*np.cos(tilt)+(y-v)*np.sin(tilt)
        b=(x-u)*np.sin(tilt)-(y-v)*np.cos(tilt)
        return np.exp(-np.square(a/length)-np.square((b-.018*a*a/length)/width))
    grain=noise(.62)
    if name=='Dermis':
        fine=noise((1.7,5.6))
        tide=noise((7,16))
        scar=np.zeros_like(grain)
        # Faded tooth rake lines and small patches of healed tissue.
        for u,v,d in [(388,153,.31),(594,281,-.77),(490,195,.71),(711,242,-.27)]:
            for i in range(rng.integers(2,5)):
                scar+=gouge(u+i*1.7,v+i*3.6,rng.uniform(7,21),d,.69)
        mm=.009*grain+.047*fine+.074*tide-.127*scar
        scale=2.4
        rough=.257+.021*fine+.027*tide+.04*scar
        tint=.48+.074*tide+.042*fine+.025*grain+.41*scar
    else:
        mold=noise(6)
        wear=np.zeros_like(grain)
        for i in range(72):
            u,v=rng.uniform(0,w),rng.uniform(0,h)
            a,b=np.s_[max(0,int(v-68)):int(v+69)],np.s_[max(0,int(u-68)):int(u+69)]
            angle=rng.uniform(-3,3)
            for j in range(1+i%4):
                xx=x[a,b]-u
                yy=y[a,b]-v-3.1*j
                along=xx*np.cos(angle)-yy*np.sin(angle)
                cross=xx*np.sin(angle)+yy*np.cos(angle)
                wear[a,b]+=np.exp(-np.square(along/rng.uniform(4,27))-np.square((cross+.0013*along**2)/rng.uniform(.35,.91)))
        mm=.027*grain+.041*mold-.061*wear
        scale=.48
        rough=.461+.067*mold+.048*grain+.189*wear
        tint=.49+.053*mold+.072*grain+.396*wear
    dx,dy=[(np.roll(mm,-1,i)-np.roll(mm,1,i))/(-2*scale) for i in (1,0)]
    normal=np.sqrt(1+dx*dx+dy*dy)
    np.uint8(np.clip(np.stack([.5+.5*dx/normal,.5+.5*dy/normal,rough,tint],axis=-1),0,1)*255.+.5).tofile(out/(name+'.rgba'))
bake('Dermis',512,1024)
bake('Scuffs',512,512)
