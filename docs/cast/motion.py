"""Retarget 100STYLE excerpts. See assets/ART-CREDITS.txt for CC BY 4.0."""
from pathlib import Path
import sys
import numpy as np
from scipy.ndimage import gaussian_filter1d

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'motion'))
from extract import ROOT, extract, frame, read_bvh

def reach(style,kind,lo,hi):
    p,_,_=frame(*read_bvh(kind,style))
    def direction(a,b):
        v=p['Right'+b]-p['Right'+a]
        v=gaussian_filter1d(v,1.4,axis=0)[lo:hi:2]
        return v/np.linalg.norm(v,axis=1)[:,None]
    clip=np.stack([direction('Shoulder','Elbow'),direction('Elbow','Wrist')],1)
    assert np.isfinite(clip).all()
    print(style,kind,lo,hi,clip.shape)
    return ', '.join('%.7f'%x for x in clip.ravel())

if __name__=='__main__':
    lines = ['[gd_resource type="Resource" format=3]', '', '[resource]']
    clips = dict(proud=extract('FW','Proud'),rushed=extract('FR','Rushed'),
                 greet=reach('Waving','ID',548,650),
                 passing=reach('Waving','FW',6292,6394),
                 phone=reach('OnPhoneRight','ID',490,806))
    for key,values in clips.items():
        lines.append('metadata/'+key+' = PackedVector3Array('+values+')')
    (ROOT/'assets/performers/cast.tres').write_text('\n'.join(lines)+'\n')
