"""Non-looping 100STYLE movement changes. Ian Mason, CC BY 4.0.
See assets/ART-CREDITS.txt and docs/motion/README.md.
"""
from pathlib import Path
import sys

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'docs/motion'))
from extract import read_bvh, frame

# Windows within the same two licensed clips as the existing gait cycles.
# The two corners are opposite directions, normalized to a left bend.
WINDOWS = {
    'FW':[(574,654),(239,301),(162,233),(2786,2882)],
    'FR':[(498,545),(281,346),(161,244),(1390,1494)]
}


def fields(action):
    positions,axes = read_bvh(action)
    local,mat,yaw = frame(positions,axes)

    def angles(joint):
        return Rotation.from_matrix(mat[joint]).as_euler('YXZ')[:,[1,0,2]]

    def arm(side):
        upper = local[side+'Elbow']-local[side+'Shoulder']
        lower = local[side+'Wrist']-local[side+'Elbow']
        upper /= np.linalg.norm(upper,axis=1,keepdims=True)
        lower /= np.linalg.norm(lower,axis=1,keepdims=True)
        pitch = np.arctan2(-upper[:,2],-upper[:,1])
        bend = np.arccos(np.clip((upper*lower).sum(1),-1.,1.))
        return np.stack([pitch,bend,np.arcsin(upper[:,0])],axis=1)

    chest = angles('Chest4')
    samples = np.stack([angles('Hips'),chest,angles('Head')-chest,arm('Left'),arm('Right')],axis=1)
    return gaussian_filter1d(samples,3.1,axis=0),yaw


def export():
    text = ['[gd_resource type="Resource" format=3]', '', '[resource]']
    for action,(cycle,*clips) in WINDOWS.items():
        raw,yaw = fields(action)
        neutral = raw[cycle[0]:cycle[1]].mean(axis=0)
        for label,(lo,hi) in zip(['drive','brake','turn'],clips):
            samples = raw[lo:hi+1].copy()
            if label=='turn':
                samples -= neutral
                if yaw[hi]<yaw[lo]:
                    samples[:,0:3,1:] *= -1
                    samples[:,3:] = samples[:,[4,3]]*[1.,1.,-1.]
            else:
                # The gait already handles the sustained change in posture.
                # Retain how each joint leads, overshoots or settles late.
                t = np.linspace(0.,1.,len(samples))[:,None,None]
                samples -= samples[0]*(1.-t)+samples[-1]*t
            # Bound individual corrections and ease out of the measured
            # gaze nods so a scene partner can still hold eye contact.
            limit = np.array([[.16,.18,.19],[.19,.21,.24],[.18,.33,.16],
                              [.40,.32,.17],[.40,.32,.17]])
            samples = limit*np.tanh(samples/limit)
            times = np.linspace(0.,hi-lo,32)
            i = np.floor(times).astype(int).clip(0,hi-lo-1)
            data = samples[i]+(samples[i+1]-samples[i])*(times-i)[:,None,None]
            assert np.isfinite(data).all()
            key = action.lower()+'_'+label
            print(key,lo,hi,'maximum radians',np.max(abs(data),axis=(0,2)).round(3))
            text.append('metadata/'+key+' = PackedVector3Array('+', '.join('%.7f'%v for v in data.ravel())+')')
    (ROOT/'assets/performers/transitions.tres').write_text('\n'.join(text)+'\n')


if __name__=='__main__':
    export()
