"""Extract stride-aligned motion from Ian Mason's 100STYLE BVHs (CC BY 4.0)."""
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.signal import find_peaks
from scipy.ndimage import gaussian_filter1d

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT/'.build-tools'/'hd5'

def read_bvh(action, style='Neutral'):
    header, raw = (SOURCE/(style+'_'+action+'.bvh')).read_text().split('MOTION')
    stack, hierarchy = [], {}
    for line in map(str.strip, header.splitlines()):
        if line.startswith(('ROOT ', 'JOINT ')):
            name = line.split()[1]
        if line.startswith('End Site'):
            name = None
        if line == '{':
            stack.append(name)
        if line == '}':
            stack.pop()
        if line.startswith('OFFSET') and stack[-1]:
            parent = stack[-2] if len(stack)>1 else None
            hierarchy[name] = parent, np.array(line.split()[1:],float)*.01
    assert all(x.endswith('Yrotation Xrotation Zrotation') for x in header.splitlines() if 'CHANNELS' in x)
    rows = raw.strip().splitlines()
    assert abs(float(rows[1].split(':')[1])-1/60)<1e-6
    data = np.loadtxt(rows[2:])
    orient = Rotation.from_euler('YXZ', data[:,3:].reshape(-1,3), degrees=True).as_matrix()
    orient = orient.reshape(len(data), len(hierarchy), 3, 3)
    points, axes = {}, {}
    for i,(name,(parent,offset)) in enumerate(hierarchy.items()):
        points[name] = data[:,:3]*.01 if parent is None else points[parent]+axes[parent]@offset
        axes[name] = orient[:,i] if parent is None else axes[parent]@orient[:,i]
    return points,axes

def frame(points, axes):
    root = points['Hips']
    heading = gaussian_filter1d(axes['Hips'][:,:,2], 23, axis=0)
    yaw = np.unwrap(np.arctan2(heading[:,0],heading[:,2]))
    level = Rotation.from_euler('y',np.pi-yaw).as_matrix()
    pos = {k:np.einsum('nij,nj->ni',level,v-root) for k,v in points.items()}
    mat = {k:level@v@np.diag([-1.,1.,-1.]) for k,v in axes.items()}
    return pos,mat,yaw

def steps(points, pose, yaw, running):
    reach = -pose['LeftAnkle'][:,2]
    land = find_peaks(gaussian_filter1d(reach,1.),distance=28,prominence=.225)[0]
    data = []
    for lo,hi in zip(land,land[1:]):
        if not ((32<hi-lo<58) if running else (54<hi-lo<90)):continue
        delta = points['Hips'][hi]-points['Hips'][lo]
        turn = np.ptp(yaw[lo:hi])
        speed = np.linalg.norm(delta)*60/(hi-lo)
        data.append((speed-turn*2.,lo,hi,speed,turn))
    return sorted(data,reverse=True)

def extract(action, style='Neutral'):
    points,axes = read_bvh(action,style)
    p,mat,yaw = frame(points,axes)
    if action == 'ID':
        lo,hi = 496,1096
    else:
        _,lo,hi,_,_ = steps(points,p,yaw,action=='FR')[0]
        # Shift the apex of the leading foot to the beginning of support.
        lo += 3
        hi += 3
    def euler(j):
        return Rotation.from_matrix(mat[j]).as_euler('YXZ')[:,[1,0,2]]
    def direction(a,b):
        arm = p[b]-p[a]
        return arm/np.linalg.norm(arm,axis=1,keepdims=True)
    root = points['Hips']
    straight = root[lo]+(root[hi]-root[lo])*((np.arange(len(root))-lo)/(hi-lo))[:,None]
    drift = Rotation.from_euler('y',np.pi-yaw).apply(root-straight)
    fields = [euler('Hips'),euler('Chest4'),euler('Head'),drift]
    for name in ['Left','Right']:
        upper = direction(name+'Shoulder',name+'Elbow')
        fore = direction(name+'Elbow',name+'Wrist')
        pitch = np.arctan2(-upper[:,2],-upper[:,1])
        flex = np.arccos(np.clip((upper*fore).sum(1),-1.,1.))
        fields += [np.stack([pitch,flex,np.arcsin(upper[:,0])],axis=1),
                   p[name+'Shoulder'], p[name+'Ankle']]
    # Crossfade the ends using actual neighboring samples. Both position and
    # angular velocity are continuous across the wrap, including breathing.
    n = 96 if action=='ID' else 48
    grid = np.arange(n)/n
    fade = np.clip((grid-.79)/.21,0.,1.)
    blend = (fade**2*(3-2*fade))[:,None,None]
    raw = gaussian_filter1d(np.stack(fields,1),1.15,axis=0)
    def sample(t):
        at = lo+t*(hi-lo)
        base = np.floor(at).astype(int)
        return raw[base]+(raw[base+1]-raw[base])*(at-base)[:,None,None]
    take = sample(grid)*(1-blend)+sample(grid-1)*blend
    # The target poses supply posture, arm clearance, and average eye line.
    # Preserve measured rotations, swing timing and left/right asymmetry.
    take -= take.mean(0)
    print(action, lo,hi, 'peak change', np.max(abs(take),axis=0).round(3).T)
    assert np.isfinite(take).all()
    return ', '.join('%.7f'%x for x in take.ravel())

if __name__ == '__main__':
    lines = ['[gd_resource type="Resource" format=3]', '', '[resource]']
    for key,code in [('walk','FW'),('run','FR'),('idle','ID')]:
        lines.append('metadata/'+key+' = PackedVector3Array('+extract(code)+')')
    (ROOT/'assets'/'performers'/'neutral.tres').write_text('\n'.join(lines)+'\n')
