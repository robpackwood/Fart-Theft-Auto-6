"""Transfer local skin relief from Infinite, 3D Head Scan by Lee Perry-Smith.
See assets/ART-CREDITS.txt for source and CC BY 3.0 attribution. Decode the
displacement using decode.gd, then compile with surfaces/compile.gd --detail relief.
"""
from pathlib import Path
import hashlib, json, struct
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.interpolate import LinearNDInterpolator

work = Path(__file__).resolve().parents[2]/'.build-tools'
src = work/'cast/scan'
model = (src/'LeePerrySmith.glb').read_bytes()
assert hashlib.sha256(model).hexdigest() == '402b8a8ac9f03232e6d64b5962929703a069daf99d3c49ac8eb0e48bedc9c576'
length = struct.unpack('<I',model[12:16])[0]
scene = json.loads(model[20:20+length])
def read(index, n):
    attr = scene['accessors'][index]
    view = scene['bufferViews'][attr['bufferView']]
    return np.frombuffer(model,'<f4',n*attr['count'],length+28+view['byteOffset']).reshape(-1,n)

p, normals, uv = read(1,3), read(2,3), read(3,2)
# Restrict registration to the continuous facial island. Only take the
# front surface, keeping ear folds, nostril interiors and neck out of the fit.
keep = (p[:,2]>1.18) & (normals[:,2]>.23) & (p[:,1]>-.6) & (np.abs(p[:,0])<1.92)
project = LinearNDInterpolator(p[keep,:2],uv[keep],fill_value=0)
size=1024
y,x=np.mgrid[0:size,0:size]/(size-1)*192
x-=96
v=np.interp(y,[0,18,45,74,110,135,192],[-.58,-.21,.36,1.08,1.88,2.36,3.52])
u=x/46.-.078+.024*(v-1.1)
coords=project(u,v)
img=np.fromfile(src/'displacement.raw',np.uint8).reshape(4096,4096)
height=map_coordinates(img.astype(float),coords[:,:,::-1].transpose(2,0,1)*4095,order=1)
# Remove underlying anatomy and baked broad folds. Two octave bands carry
# fine highlights and softer creases, with pore density in the third channel.
valid=gaussian_filter((coords[:,:,0]>0).astype(float),9.)
mask=np.clip((valid-.985)*72.,0.,1.)
def filtered(s): return gaussian_filter(height,s)
soft=filtered(2.3)
fine=filtered(.64)-soft
ridge=soft-filtered(7.8)
def pack(data):
    scale=np.std(data[mask>.99])
    assert scale>.05
    print('RMS',scale,flush=True)
    return np.clip(.5+mask*data/(6.*scale),0,1)
out=np.stack([pack(fine),pack(ridge),pack(gaussian_filter(abs(fine),4)-np.median(abs(fine)[mask>.99]))],axis=2)
dest=work/'detail/tiles'
dest.mkdir(exist_ok=True,parents=True)
np.rint(out*255).astype(np.uint8).tofile(dest/'relief.rgb')
print('coverage',mask.mean())
