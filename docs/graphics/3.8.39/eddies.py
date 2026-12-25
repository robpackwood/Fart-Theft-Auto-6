"""Periodic curl flow and smoke filaments, small enough for near-camera sampling."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter

DIR=Path(__file__).resolve().parents[3]/'.build-tools/graphics/models'
random=np.random.default_rng(239030)
shape=(64,64,64)


def field(sigmas):
    data=random.standard_normal(shape)
    result=np.zeros(shape)
    for scale,weight in sigmas:
        f=gaussian_filter(data,scale,mode='wrap')
        result+=weight*(f-f.mean())/f.std()
    return result/result.std()


def derivative(f,k):
    return .5*(np.roll(f,1,2-k)-np.roll(f,-1,2-k))


x,y,z=[field([(4.,1.),(1.8,.3),(.9,.083)]) for _ in range(3)]
curl=np.stack((derivative(z,1)-derivative(y,2),derivative(x,2)-derivative(z,0),
               derivative(y,0)-derivative(x,1)),axis=-1)
curl/=curl.std()
divergence=sum(derivative(curl[...,k],k) for k in range(3))
assert abs(divergence).max()<1e-9
fibre=field([(2.8,.54),(1.4,.65),(.66,.47),(.31,.28)])
output=np.concatenate((curl,fibre[...,None]),axis=-1)
print('Curl and texture deviation',output.std((0,1,2)))
np.rint(np.clip(127.5+output*51.,0.,255.)).astype('u1').tofile(DIR/'eddies.volume')
