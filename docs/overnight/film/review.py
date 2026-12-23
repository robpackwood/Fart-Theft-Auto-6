"""Compare opening frames in both encodes to the recorded take.
Run with the audio environment, in the staged production directory.
"""
from edit import WORK, FF, out, edl
from pathlib import Path
import subprocess
import numpy as np
from scipy.ndimage import gaussian_filter, maximum_filter, minimum_filter, uniform_filter

def frames(path, at, n):
    data=subprocess.check_output([FF,'-nostdin','-v','error','-ss',str(at),'-i',str(path),
        '-an','-frames:v',str(n),'-vf','scale=640:360:flags=area,format=gray','-f','rawvideo','-'])
    return np.frombuffer(data,'u1').reshape(n,360,640)

def peaks(a):
    # Ignore the expected travel of a window between adjacent frames.
    z=gaussian_filter(a.astype('f'),(0,1.45,1.45))
    low=minimum_filter(z,(1,9,11))
    high=maximum_filter(z,(1,9,11))
    score=[]
    for other in (slice(None,-2),slice(2,None)):
        outside=np.maximum(0.,np.maximum(z[1:-1]-high[other],low[other]-z[1:-1]))
        score.append(uniform_filter(outside,(1,10,10))[:,10:-10,10:-10])
    flash=np.minimum(*score)
    k,y,x=np.unravel_index(flash.argmax(),flash.shape)
    return k+1, x+10, y+10, float(flash[k,y,x])

phone=out.with_name(out.stem+' - iPhone.mp4')
for i in range(4):
    first,tag,at,*_=edl[i]
    count=edl[i+1][0]-first
    source=frames(WORK/'negatives'/(tag+'.avi'),at,count)
    master=frames(out,first/30,count)
    mobile=frames(phone,first/30,count)
    print('Shot',i+1,tag,'start',first,'length',count,'frames')
    skip=21 if i==0 else 0
    # Individual shot boundaries and the fade from black are intentional.
    for label,data in [('game',source),('master',master),('phone',mobile)]:
        k,x,y,v=peaks(data[skip:])
        print('%7s  largest local flash at %3d, (%3d,%3d)  %.2f levels'%(label,first+k+skip,x,y,v))
    a=master[skip:].astype('f')
    b=mobile[skip:].astype('f')
    # Compare high-frequency frame changes and address a one-frame shift.
    errors=np.mean(abs(a-b),axis=(1,2))
    rmse=np.mean((np.diff(a,axis=0)-np.diff(b,axis=0))**2,axis=(1,2))**.5
    print('Phone mean absolute difference %.2f, peak frame-difference RMS %.2f'%(errors.mean(),rmse.max()))
    for pos in ([45,81] if i==0 else [count//2]):
        sl=source[pos-2:pos+3].astype('f')
        sl-=sl.mean(axis=(1,2),keepdims=True)
        offsets=[]
        for stack in (master,mobile):
            candidate=stack[pos].astype('f')
            offsets.append(np.mean(abs(sl-(candidate-candidate.mean())),axis=(1,2)).argmin()-2)
        print('Frame',pos+first,'closest source offsets',*offsets)
        assert offsets[0]==offsets[1] and abs(offsets[0])<=1
print('PASS opening alignment')
